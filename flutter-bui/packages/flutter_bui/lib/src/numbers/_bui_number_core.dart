// Copyright 2026 Carlos Mendonça
//
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_hover_registry.dart';
import '../core/bui_hover_tooltip_mixin.dart';
import '../core/bui_metrics.dart';
import '../core/bui_pointer_sweep_arena.dart';
import '../core/bui_scope.dart';
import '../core/pointer_lock/bui_pointer_lock_delegate.dart';
import '../math_eval/bui_expr_evaluator.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_float_precision.dart';
import '../typography/bui_typography.dart';

/// Internal coordination scope supplied by `BuiVectorField` to its component
/// `BuiNumberField` / `BuiNumberSlider` children for `Alt`-linked editing and
/// `Ctrl+Alt+C` / `Ctrl+Alt+V` vector tuple clipboard shortcuts.
class BuiVectorLinkScope extends InheritedWidget {
  const BuiVectorLinkScope({
    super.key,
    required this.onCaptureSnapshot,
    required this.onApplyLinkedDelta,
    required this.onRestoreSnapshot,
    required this.onCommitLinkedUndo,
    required this.onCopyVector,
    required this.onPasteVector,
    required super.child,
  });

  final VoidCallback onCaptureSnapshot;
  final ValueChanged<double> onApplyLinkedDelta;
  final VoidCallback onRestoreSnapshot;
  final ValueChanged<String> onCommitLinkedUndo;
  final String? Function() onCopyVector;
  final bool Function(String text) onPasteVector;

  static BuiVectorLinkScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BuiVectorLinkScope>();

  @override
  bool updateShouldNotify(BuiVectorLinkScope oldWidget) =>
      oldWidget.onCaptureSnapshot != onCaptureSnapshot ||
      oldWidget.onApplyLinkedDelta != onApplyLinkedDelta ||
      oldWidget.onRestoreSnapshot != onRestoreSnapshot ||
      oldWidget.onCommitLinkedUndo != onCommitLinkedUndo ||
      oldWidget.onCopyVector != onCopyVector ||
      oldWidget.onPasteVector != onPasteVector;
}

/// Shared Blender numeric control engine backing both `BuiNumberField`
/// (`isSlider: false`) and `BuiNumberSlider` (`isSlider: true`).
class BuiNumberControlCore extends StatefulWidget {
  const BuiNumberControlCore({
    super.key,
    required this.isSlider,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.min,
    required this.max,
    required this.softMin,
    required this.softMax,
    required this.step,
    required this.precision,
    required this.isInt,
    required this.suffix,
    required this.defaultValue,
    required this.enabled,
    required this.tooltip,
    required this.onAltLinkedDelta,
  });

  final bool isSlider;
  final String label;
  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final double? softMin;
  final double? softMax;
  final double step;
  final int precision;
  final bool isInt;
  final String suffix;
  final double? defaultValue;
  final bool enabled;
  final String? tooltip;
  final ValueChanged<double>? onAltLinkedDelta;

  @override
  State<BuiNumberControlCore> createState() => _BuiNumberControlCoreState();
}

class _BuiNumberControlCoreState extends State<BuiNumberControlCore>
    with BuiHoverTooltipMixin<BuiNumberControlCore>
    implements BuiHoveredValueTarget, BuiMultiNumberTarget {
  static const CustomSemanticsAction _resetSemanticsAction =
      CustomSemanticsAction(label: 'Reset to default');
  static const CustomSemanticsAction _negateSemanticsAction =
      CustomSemanticsAction(label: 'Negate value');

  late final FocusNode _outerFocusNode;
  late final FocusNode _editFocusNode;
  late final TextEditingController _textController;

  BuiScopeController? _registeredScope;

  bool _hovered = false;
  int _hoverArrow = 0; // -1 left, 0 center, 1 right
  bool _focused = false;
  bool _isEditing = false;
  bool _cancelEditOnBlur = false;
  double _preEditValue = 0.0;

  // Multi-number vertical sweep state
  bool _multiSelected = false;

  // Pointer / scrub state:
  // -1 = cancelled/ignored, 0 = pressed awaiting threshold, 1 = horizontal scrub,
  // 2 = vertical multi-number collection/scrub.
  int _dragMode = -1;
  int? _activePointer;
  PointerDeviceKind _activeDeviceKind = PointerDeviceKind.mouse;
  Offset _pressGlobalPos = Offset.zero;
  Offset _virtualGlobalPos = Offset.zero;
  double _dragOrigValue = 0.0;
  double _anchorX = 0.0;
  double _anchorVal = 0.0;
  double _anchorFactor = 0.0;
  bool _lastShiftPressed = false;
  bool _altWasUsedDuringDrag = false;
  double _lastAppliedDelta = 0.0;
  BuiContinuousGrabSession? _grabSession;
  bool _keyboardHookActive = false;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;

  double get _hardMin => math.min(widget.min, widget.max);
  double get _hardMax => math.max(widget.min, widget.max);

  double get _scrubMin {
    final lo =
        widget.softMin ??
        (widget.isSlider ? (_hardMin.isFinite ? _hardMin : 0.0) : _hardMin);
    return math.max(_hardMin, lo);
  }

  double get _scrubMax {
    final hi =
        widget.softMax ??
        (widget.isSlider ? (_hardMax.isFinite ? _hardMax : 1.0) : _hardMax);
    return math.min(_hardMax, hi);
  }

  double get _effectiveClickStep {
    if (widget.isInt) {
      return math.max(1.0, widget.step.abs().roundToDouble());
    }
    if (widget.isSlider) {
      final raw = widget.step > 0 ? widget.step * 0.01 : 0.01;
      return raw > 0 ? raw : 0.01;
    }
    final raw = widget.step > 0 ? widget.step * 0.1 : 0.1;
    return raw > 0 ? raw : 0.1;
  }

  double get _sliderFillFactor {
    final lo = _scrubMin.isFinite ? _scrubMin : 0.0;
    final hi = _scrubMax.isFinite ? _scrubMax : 1.0;
    final span = hi - lo;
    if (span <= 0.0) return 0.0;
    return ((widget.value - lo) / span).clamp(0.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
    _outerFocusNode = FocusNode(
      debugLabel: 'BuiNumber(${widget.label})',
      onKeyEvent: _handleOuterKeyEvent,
    )..addListener(_handleOuterFocusChange);
    _editFocusNode = FocusNode(
      debugLabel: 'BuiNumberEdit(${widget.label})',
      skipTraversal: true,
      onKeyEvent: _handleEditKeyEvent,
    )..addListener(_handleEditFocusChange);
  }

  BuiFocusMode _effectiveFocusMode = BuiFocusMode.blenderClassic;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _effectiveFocusMode = BuiScope.effectiveFocusModeOf(context);
    final scope = BuiScope.read(context);
    if (!identical(_registeredScope, scope)) {
      _registeredScope?.sweepArena.unregisterNumberTarget(this);
      _registeredScope?.hoverRegistry.exit(this);
      _registeredScope = scope;
      if (_isInteractive) {
        scope.sweepArena.registerNumberTarget(this);
      }
    }
  }

  @override
  void didUpdateWidget(BuiNumberControlCore oldWidget) {
    super.didUpdateWidget(oldWidget);
    final scope = _registeredScope;
    if (scope != null) {
      if (_isInteractive) {
        scope.sweepArena.registerNumberTarget(this);
      } else {
        scope.sweepArena.unregisterNumberTarget(this);
        if (_isEditing) {
          _finishInlineEdit(commit: false);
        }
      }
    }
  }

  @override
  void dispose() {
    _detachKeyboardHook();
    _grabSession?.end();
    _grabSession = null;
    if (_isEditing) {
      _registeredScope?.endInlineEdit();
      _isEditing = false;
    }
    _registeredScope?.cancelTooltip(this);
    _registeredScope?.hoverRegistry.exit(this);
    _registeredScope?.sweepArena.unregisterNumberTarget(this);
    _outerFocusNode
      ..removeListener(_handleOuterFocusChange)
      ..dispose();
    _editFocusNode
      ..removeListener(_handleEditFocusChange)
      ..dispose();
    _textController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Value Normalization, Snapping & Undo Helpers
  // ---------------------------------------------------------------------------

  double _normalizeValue(double raw, {required bool hardBoundsOnly}) {
    if (!raw.isFinite) return widget.value;
    final lo = hardBoundsOnly ? _hardMin : _scrubMin;
    final hi = hardBoundsOnly ? _hardMax : _scrubMax;
    var clamped = raw.clamp(lo, hi);
    if (widget.isInt) {
      clamped = clamped.roundToDouble().clamp(lo, hi);
    } else {
      clamped = double.parse(clamped.toStringAsPrecision(12));
      if (clamped.abs() < 1e-12) clamped = 0.0;
    }
    return clamped;
  }

  double _snapValue(double raw, {required bool ctrl, required bool shift}) {
    if (!ctrl) return raw;
    if (raw == _scrubMin || raw == _scrubMax) return raw;

    if (widget.isInt) {
      final increment = shift ? 1.0 : 10.0;
      return (raw / increment).roundToDouble() * increment;
    }
    if (widget.suffix.contains('°')) {
      final increment = shift ? 1.0 : 10.0;
      return (raw / increment).roundToDouble() * increment;
    }
    final range = _scrubMax - _scrubMin;
    if (widget.isSlider || (range.isFinite && range < 2.10)) {
      final increment = shift ? 0.01 : 0.1;
      return (raw / increment).roundToDouble() * increment;
    }
    final increment = shift ? 0.1 : 1.0;
    return (raw / increment).roundToDouble() * increment;
  }

  void _emitWithUndo(
    double nextRaw, {
    required String actionLabel,
    required bool hardBoundsOnly,
    Object? coalesceKey,
  }) {
    if (!_isInteractive) return;
    final next = _normalizeValue(nextRaw, hardBoundsOnly: hardBoundsOnly);
    final before = widget.value;
    if (next == before) return;

    final callback = widget.onChanged!;
    final scope = BuiScope.read(context);
    scope.undoStack.recordChange<double>(
      label: widget.label.isNotEmpty
          ? '$actionLabel ${widget.label}'
          : actionLabel,
      before: before,
      after: next,
      apply: callback,
      coalesceKey: coalesceKey,
    );
    callback(next);
  }

  // ---------------------------------------------------------------------------
  // BuiMultiNumberTarget Implementation
  // ---------------------------------------------------------------------------

  @override
  Rect? get globalBounds => _isInteractive ? computeGlobalRect() : null;

  @override
  double get currentNumericValue => widget.value;

  @override
  bool get isMultiSelected => _multiSelected;

  @override
  set isMultiSelected(bool value) {
    if (_multiSelected == value) return;
    if (mounted) {
      setState(() => _multiSelected = value);
    } else {
      _multiSelected = value;
    }
  }

  @override
  void applyMultiScrub({
    required double baseValue,
    required double dx,
    required bool shiftPressed,
    required bool ctrlPressed,
  }) {
    if (!_isInteractive) return;
    double candidate;
    if (widget.isSlider) {
      final rect = computeGlobalRect();
      final w = math.max(1.0, rect?.width ?? 100.0);
      final lo = _scrubMin.isFinite ? _scrubMin : 0.0;
      final hi = _scrubMax.isFinite ? _scrubMax : 1.0;
      final span = hi - lo;
      final baseFactor = span > 0 ? ((baseValue - lo) / span) : 0.0;
      final scale = shiftPressed ? 0.05 : 1.0;
      final f = (baseFactor + (dx * scale) / w).clamp(0.0, 1.0);
      candidate = lo + f * span;
    } else if (widget.isInt) {
      final range = _scrubMax - _scrubMin;
      final baseFac = range > 256.0 ? 1.0 : (range > 32.0 ? 0.5 : 1.0 / 16.0);
      final fac = baseFac * (shiftPressed ? 0.1 : 1.0);
      candidate = (baseValue + dx * fac).truncateToDouble();
    } else {
      final baseFac = widget.step > 0 ? widget.step * 0.01 : 0.01;
      final fac = baseFac * (shiftPressed ? 0.1 : 1.0);
      candidate = baseValue + dx * fac;
    }

    candidate = _snapValue(candidate, ctrl: ctrlPressed, shift: shiftPressed);
    final next = _normalizeValue(candidate, hardBoundsOnly: false);
    if (next != widget.value) {
      widget.onChanged?.call(next);
    }
  }

  @override
  void restoreMultiValue(double value) {
    if (!_isInteractive) return;
    final next = _normalizeValue(value, hardBoundsOnly: true);
    if (next != widget.value) {
      widget.onChanged?.call(next);
    }
  }

  // ---------------------------------------------------------------------------
  // BuiHoveredValueTarget Implementation
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() => BuiFloatPrecision.formatForEdit(
    widget.value,
    precision: widget.precision,
    isInt: widget.isInt,
  );

  @override
  bool onHoverPaste(String text) {
    if (!_isInteractive) return false;
    final evaluated = BuiExprEvaluator.tryEvaluate(
      text,
      parameters: <String, double>{'x': widget.value, 'value': widget.value},
      unitSuffix: widget.suffix,
    );
    if (evaluated == null) return false;
    _emitWithUndo(evaluated, actionLabel: 'Paste', hardBoundsOnly: true);
    return true;
  }

  @override
  String? onHoverCopyVector() =>
      BuiVectorLinkScope.maybeOf(context)?.onCopyVector();

  @override
  bool onHoverPasteVector(String text) =>
      BuiVectorLinkScope.maybeOf(context)?.onPasteVector(text) ?? false;

  @override
  bool get canResetToDefault => _isInteractive;

  @override
  bool onHoverResetToDefault() {
    if (!_isInteractive) return false;
    final target = widget.defaultValue ?? 0.0;
    _emitWithUndo(target, actionLabel: 'Reset', hardBoundsOnly: true);
    return true;
  }

  @override
  bool onHoverNegate() {
    if (!_isInteractive) return false;
    _emitWithUndo(-widget.value, actionLabel: 'Negate', hardBoundsOnly: true);
    return true;
  }

  @override
  bool onHoverWheelStep(int steps) {
    if (!_isInteractive || _isEditing || steps == 0) return false;
    _emitWithUndo(
      widget.value + steps * _effectiveClickStep,
      actionLabel: 'Step',
      hardBoundsOnly: false,
      coalesceKey: this,
    );
    return true;
  }

  // ---------------------------------------------------------------------------
  // Focus & Inline Expression Editing
  // ---------------------------------------------------------------------------

  void _handleOuterFocusChange() {
    if (!mounted) return;
    final hasFocus = _outerFocusNode.hasPrimaryFocus;
    if (_focused != hasFocus) {
      setState(() => _focused = hasFocus);
    }
    if (hasFocus && !_isEditing && _isInteractive && _dragMode < 0) {
      if (_effectiveFocusMode == BuiFocusMode.blenderClassic) {
        // In Blender classic mode, Tab traversal directly opens inline editing.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _outerFocusNode.hasPrimaryFocus && !_isEditing) {
            _beginInlineEdit();
          }
        });
      }
    }
  }

  void _handleEditFocusChange() {
    if (!mounted) return;
    if (!_editFocusNode.hasFocus && _isEditing) {
      _finishInlineEdit(commit: !_cancelEditOnBlur);
    }
  }

  KeyEventResult _handleOuterKeyEvent(FocusNode node, KeyEvent event) {
    if (!_isInteractive || _isEditing) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) {
        _beginInlineEdit();
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _emitWithUndo(
        widget.value - _effectiveClickStep,
        actionLabel: 'Step',
        hardBoundsOnly: false,
        coalesceKey: this,
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _emitWithUndo(
        widget.value + _effectiveClickStep,
        actionLabel: 'Step',
        hardBoundsOnly: false,
        coalesceKey: this,
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _handleEditKeyEvent(FocusNode node, KeyEvent event) {
    if (!_isEditing || event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      _cancelEditOnBlur = true;
      _finishInlineEdit(commit: false);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _finishInlineEdit(commit: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab) {
      final shift = HardwareKeyboard.instance.isShiftPressed;
      _finishInlineEdit(commit: true);
      if (shift) {
        _outerFocusNode.previousFocus();
      } else {
        _outerFocusNode.nextFocus();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _beginInlineEdit() {
    if (!_isInteractive || _isEditing) return;
    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);
    final rawText = BuiFloatPrecision.formatForEdit(
      widget.value,
      precision: widget.precision,
      isInt: widget.isInt,
    );
    _preEditValue = widget.value;
    _cancelEditOnBlur = false;
    _textController.value = TextEditingValue(
      text: rawText,
      selection: TextSelection(baseOffset: 0, extentOffset: rawText.length),
    );
    scope.beginInlineEdit();
    setState(() => _isEditing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isEditing) {
        _editFocusNode.requestFocus();
        _textController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _textController.text.length,
        );
      }
    });
  }

  void _finishInlineEdit({required bool commit}) {
    if (!_isEditing) return;
    final submittedText = _textController.text;
    final scope = BuiScope.read(context);
    _isEditing = false;
    _cancelEditOnBlur = false;
    scope.endInlineEdit();
    if (mounted) {
      setState(() {});
    }
    if (_editFocusNode.hasFocus) {
      _editFocusNode.unfocus();
    }

    if (!commit || !_isInteractive) return;

    final evaluated = BuiExprEvaluator.tryEvaluate(
      submittedText,
      parameters: <String, double>{'x': _preEditValue, 'value': _preEditValue},
      unitSuffix: widget.suffix,
    );
    if (evaluated == null) {
      // Invalid expression restores original value without firing onChanged.
      return;
    }

    final next = _normalizeValue(evaluated, hardBoundsOnly: true);
    if (next == _preEditValue) return;

    final altHeld = HardwareKeyboard.instance.isAltPressed;
    final vecScope = mounted ? BuiVectorLinkScope.maybeOf(context) : null;
    if (altHeld && (vecScope != null || widget.onAltLinkedDelta != null)) {
      final delta = next - _preEditValue;
      if (vecScope != null) {
        vecScope.onCaptureSnapshot();
        vecScope.onApplyLinkedDelta(delta);
        vecScope.onCommitLinkedUndo('Edit Vector');
      } else {
        _emitWithUndo(next, actionLabel: 'Edit', hardBoundsOnly: true);
        widget.onAltLinkedDelta?.call(delta);
      }
      return;
    }

    _emitWithUndo(next, actionLabel: 'Edit', hardBoundsOnly: true);
  }

  // ---------------------------------------------------------------------------
  // Scrubbing, Step Arrows, Multi-Number Drag & Cursor Warp
  // ---------------------------------------------------------------------------

  void _attachKeyboardHook() {
    if (_keyboardHookActive) return;
    HardwareKeyboard.instance.addHandler(_handleGlobalScrubKey);
    _keyboardHookActive = true;
  }

  void _detachKeyboardHook() {
    if (!_keyboardHookActive) return;
    HardwareKeyboard.instance.removeHandler(_handleGlobalScrubKey);
    _keyboardHookActive = false;
  }

  bool _handleGlobalScrubKey(KeyEvent event) {
    if (_dragMode < 0 || event is! KeyDownEvent) return false;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _cancelActiveDrag();
      return true;
    }
    return false;
  }

  void _cancelActiveDrag() {
    if (_dragMode < 0) return;
    final mode = _dragMode;
    final scope = BuiScope.read(context);
    final vecScope = BuiVectorLinkScope.maybeOf(context);

    _dragMode = -1;
    _activePointer = null;
    _detachKeyboardHook();
    _grabSession?.end(releaseWindowPosition: _pressGlobalPos);
    _grabSession = null;

    if (mode >= 2) {
      scope.sweepArena.endMultiNumberDrag(scope.undoStack, cancel: true);
    } else if (mode == 1) {
      if (_altWasUsedDuringDrag && vecScope != null) {
        vecScope.onRestoreSnapshot();
      } else if (widget.value != _dragOrigValue) {
        widget.onChanged?.call(_dragOrigValue);
        if (_altWasUsedDuringDrag && _lastAppliedDelta != 0.0) {
          widget.onAltLinkedDelta?.call(-_lastAppliedDelta);
        }
      }
    }
    if (mounted) setState(() {});
  }

  void _handlePointerDown(PointerDownEvent event) {
    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);

    if (event.buttons == kSecondaryMouseButton) {
      if (_isInteractive) {
        scope.showValueContextMenu(
          context: context,
          globalPosition: event.position,
          target: this,
        );
      }
      return;
    }

    if (event.buttons != kPrimaryMouseButton || !_isInteractive || _isEditing) {
      return;
    }

    final hw = HardwareKeyboard.instance;
    final ctrlOrMeta = hw.isControlPressed || hw.isMetaPressed;
    if (ctrlOrMeta) {
      _beginInlineEdit();
      return;
    }

    _activePointer = event.pointer;
    _activeDeviceKind = event.kind;
    _pressGlobalPos = event.position;
    _virtualGlobalPos = event.position;
    _dragOrigValue = widget.value;
    _lastShiftPressed = hw.isShiftPressed;
    _altWasUsedDuringDrag = false;
    _lastAppliedDelta = 0.0;
    _dragMode = 0;

    BuiVectorLinkScope.maybeOf(context)?.onCaptureSnapshot();
    _attachKeyboardHook();
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer || _dragMode < 0 || !_isInteractive) {
      return;
    }

    final scope = BuiScope.read(context);
    final metrics = scope.metrics;
    final hw = HardwareKeyboard.instance;
    final shift = hw.isShiftPressed;
    final ctrl = hw.isControlPressed || hw.isMetaPressed;
    final alt = hw.isAltPressed;

    if (_dragMode == 0) {
      final offsetFromPress = event.position - _pressGlobalPos;
      final dist = offsetFromPress.distance;
      final multiMargin = 0.25 * metrics.unitDouble;
      final dragThresh = metrics.dragThreshold;

      // Check vertical multi-drag initiation (`dy.abs() / dist > 0.75` past `0.25 * unit`)
      if (dist > multiMargin && (offsetFromPress.dy.abs() / dist) > 0.75) {
        _dragMode = 2;
        scope.sweepArena.beginMultiNumberCollection(
          initiator: this,
          globalPosition: _pressGlobalPos,
        );
        scope.sweepArena.updateMultiNumberDrag(
          event.position,
          shiftPressed: shift,
          ctrlPressed: ctrl,
          unitSize: metrics.unitDouble,
        );
        setState(() {});
        return;
      }

      if (offsetFromPress.dx.abs() < dragThresh) {
        return;
      }

      // Origin compensation (`but_dragedit_update_mval`): zero initial jump!
      final compensatedStartX =
          _pressGlobalPos.dx +
          (offsetFromPress.dx > 0 ? dragThresh : -dragThresh);
      _anchorX = compensatedStartX;
      _anchorVal = _dragOrigValue;
      _anchorFactor = _sliderFillFactor;
      _lastShiftPressed = shift;
      _virtualGlobalPos = event.position;

      if (_activeDeviceKind == PointerDeviceKind.mouse) {
        _grabSession = BuiContinuousGrabSession(
          delegate: scope.pointerLockDelegate,
          pressWindowPosition: event.position,
        );
      }
      _dragMode = 1;
      setState(() {});
    }

    if (_dragMode >= 2) {
      scope.sweepArena.updateMultiNumberDrag(
        event.position,
        shiftPressed: shift,
        ctrlPressed: ctrl,
        unitSize: metrics.unitDouble,
      );
      return;
    }

    // Horizontal single/Alt-linked scrub (`_dragMode == 1`)
    if (_grabSession != null) {
      final logicalDelta = _grabSession!.consumeMove(event.position);
      _virtualGlobalPos += logicalDelta;
    } else {
      _virtualGlobalPos = event.position;
    }

    final mx = _virtualGlobalPos.dx;

    // Mid-drag Shift re-anchoring so value NEVER jumps!
    if (shift != _lastShiftPressed) {
      _lastShiftPressed = shift;
      _anchorX = mx;
      _anchorVal = widget.value;
      _anchorFactor = _sliderFillFactor;
    }

    double nextVal;
    if (widget.isSlider) {
      final rect = computeGlobalRect();
      final boxWidth = math.max(1.0, rect?.width ?? 100.0);
      final lo = _scrubMin.isFinite ? _scrubMin : 0.0;
      final hi = _scrubMax.isFinite ? _scrubMax : 1.0;
      final span = hi - lo;
      final fac = shift ? 0.05 : 1.0;
      final rawF = _anchorFactor + ((mx - _anchorX) * fac) / boxWidth;

      // Clamp-debt prevention past [0.0, 1.0]
      var f = rawF;
      if (rawF < 0.0) {
        _anchorX += (rawF * boxWidth) / fac;
        f = 0.0;
      } else if (rawF > 1.0) {
        _anchorX += ((rawF - 1.0) * boxWidth) / fac;
        f = 1.0;
      }

      var candidate = lo + f * span;
      if (widget.isInt) {
        candidate = candidate.roundToDouble();
      }
      candidate = _snapValue(candidate, ctrl: ctrl, shift: shift);
      nextVal = _normalizeValue(candidate, hardBoundsOnly: false);
    } else if (widget.isInt) {
      final range = _scrubMax - _scrubMin;
      final baseFac = range > 256.0 ? 1.0 : (range > 32.0 ? 0.5 : 1.0 / 16.0);
      final fac = baseFac * (shift ? 0.1 : 1.0);
      var t = (_anchorVal + (mx - _anchorX) * fac).truncateToDouble();
      t = _snapValue(t, ctrl: ctrl, shift: shift);

      // Clamp-debt prevention
      if (t < _scrubMin) {
        _anchorX -= (_scrubMin - t) / fac;
        t = _scrubMin;
      } else if (t > _scrubMax) {
        _anchorX += (t - _scrubMax) / fac;
        t = _scrubMax;
      }
      nextVal = _normalizeValue(t, hardBoundsOnly: false);
    } else {
      final baseFac = widget.step > 0 ? widget.step * 0.01 : 0.01;
      final fac = baseFac * (shift ? 0.1 : 1.0);
      var t = _snapValue(
        _anchorVal + (mx - _anchorX) * fac,
        ctrl: ctrl,
        shift: shift,
      );

      // Clamp-debt prevention
      if (t < _scrubMin) {
        _anchorX -= (_scrubMin - t) / fac;
        t = _scrubMin;
      } else if (t > _scrubMax) {
        _anchorX += (t - _scrubMax) / fac;
        t = _scrubMax;
      }
      nextVal = _normalizeValue(t, hardBoundsOnly: false);
    }

    final totalDelta = nextVal - _dragOrigValue;
    final vecScope = BuiVectorLinkScope.maybeOf(context);

    if (alt && (vecScope != null || widget.onAltLinkedDelta != null)) {
      _altWasUsedDuringDrag = true;
      if (vecScope != null) {
        vecScope.onApplyLinkedDelta(totalDelta);
      } else {
        if (nextVal != widget.value) {
          widget.onChanged?.call(nextVal);
        }
        final inc = totalDelta - _lastAppliedDelta;
        if (inc != 0.0) {
          widget.onAltLinkedDelta?.call(inc);
        }
      }
      _lastAppliedDelta = totalDelta;
      return;
    }

    if (_altWasUsedDuringDrag && vecScope != null) {
      // Released Alt mid-drag: restore sibling components to drag-start snapshot
      // and update only this component.
      vecScope.onRestoreSnapshot();
      _altWasUsedDuringDrag = false;
    }

    if (nextVal != widget.value) {
      widget.onChanged?.call(nextVal);
    }
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (event.pointer != _activePointer) return;
    final mode = _dragMode;
    _dragMode = -1;
    _activePointer = null;
    _detachKeyboardHook();

    final scope = BuiScope.read(context);
    final metrics = scope.metrics;
    final rect = computeGlobalRect();

    if (mode >= 2) {
      _grabSession?.end();
      _grabSession = null;
      scope.sweepArena.endMultiNumberDrag(scope.undoStack);
      if (mounted) setState(() {});
      return;
    }

    if (mode == 1) {
      // End continuous grab session with exact Blender cursor warp!
      if (_grabSession != null) {
        if (widget.isSlider && rect != null) {
          final px = metrics.px;
          final factor = _sliderFillFactor;
          final newFillGlobalX =
              rect.left + px + factor * math.max(0.0, rect.width - 2.0 * px);
          _grabSession!.end(
            releaseWindowPosition: Offset(newFillGlobalX, _pressGlobalPos.dy),
          );
        } else {
          _grabSession!.end(releaseWindowPosition: _pressGlobalPos);
        }
        _grabSession = null;
      }

      // Record undo for the completed scrub
      final vecScope = BuiVectorLinkScope.maybeOf(context);
      if (_altWasUsedDuringDrag && vecScope != null) {
        vecScope.onCommitLinkedUndo('Scrub Vector');
      } else if (widget.value != _dragOrigValue && widget.onChanged != null) {
        final before = _dragOrigValue;
        final after = widget.value;
        final cb = widget.onChanged!;
        scope.undoStack.recordChange<double>(
          label: widget.label.isNotEmpty ? 'Scrub ${widget.label}' : 'Scrub',
          before: before,
          after: after,
          apply: cb,
        );
      }

      if (mounted) setState(() {});
      return;
    }

    // mode == 0: Click without dragging!
    _grabSession?.end();
    _grabSession = null;

    if (!_isInteractive || rect == null || !rect.contains(event.position)) {
      return;
    }

    if (!widget.isSlider) {
      final localX = event.position.dx - rect.left;
      final arrowZone = math.min(rect.width / 3.0, rect.height * 0.7);
      if (localX < arrowZone) {
        _emitWithUndo(
          widget.value - _effectiveClickStep,
          actionLabel: 'Step',
          hardBoundsOnly: false,
        );
        return;
      }
      if (localX > rect.width - arrowZone) {
        _emitWithUndo(
          widget.value + _effectiveClickStep,
          actionLabel: 'Step',
          hardBoundsOnly: false,
        );
        return;
      }
    }

    _beginInlineEdit();
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (event.pointer != _activePointer) return;
    _cancelActiveDrag();
  }

  // ---------------------------------------------------------------------------
  // Hover & Tooltip
  // ---------------------------------------------------------------------------

  void _updateHoverArrow(Offset localPosition, double width, double height) {
    if (widget.isSlider) return;
    final aw = math.min(width / 3.0, height * 0.7);
    final nextArrow = localPosition.dx < aw
        ? -1
        : (localPosition.dx > width - aw ? 1 : 0);
    if (nextArrow != _hoverArrow) {
      setState(() => _hoverArrow = nextArrow);
    }
  }

  void _handleMouseEnter(PointerEnterEvent event) {
    final scope = BuiScope.read(context);
    if (_isInteractive) {
      scope.hoverRegistry.enter(this);
    }
    setState(() => _hovered = true);
    if (!_isEditing) {
      scheduleWidgetTooltip(widget.tooltip, scope: scope);
    }
  }

  void _handleMouseHover(PointerHoverEvent event, double width, double height) {
    _updateHoverArrow(event.localPosition, width, height);
  }

  void _handleMouseExit(PointerExitEvent event) {
    final scope = BuiScope.read(context);
    scope.hoverRegistry.exit(this);
    cancelWidgetTooltip(scope);
    if (_hovered || _hoverArrow != 0) {
      setState(() {
        _hovered = false;
        _hoverArrow = 0;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final scope = BuiScope.of(context);
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final corners = BuiStitchScope.cornersOf(context);
    final suppressBottomEmboss = BuiStitchScope.suppressBottomEmbossOf(context);

    final formattedDisplay = BuiFloatPrecision.formatValue(
      widget.value,
      precision: widget.precision,
      isInt: widget.isInt,
      suffix: widget.suffix,
    );

    final labelWidth = widget.label.isNotEmpty
        ? BuiTypography.measureWidth('${widget.label}: ', metrics: metrics)
        : 0.0;
    final valWidth = BuiTypography.measureWidth(
      formattedDisplay,
      metrics: metrics,
    );
    final naturalWidth = math.max(
      labelWidth + valWidth + 2.0 * metrics.unitDouble,
      5.0 * metrics.unitDouble,
    );
    final visualHeight = metrics.unitDouble;

    var stateBits = BuiWidgetState.none;
    if (!widget.enabled) {
      stateBits |= BuiWidgetState.disabled;
    } else {
      if (_hovered && !_isEditing) {
        stateBits |= BuiWidgetState.hovered;
      }
      if (_isEditing || _dragMode == 1 || _multiSelected) {
        stateBits |= BuiWidgetState.selected;
      }
    }
    if (suppressBottomEmboss) {
      stateBits |= BuiWidgetState.suppressBottomEmboss;
    }

    final showFocusRing =
        !_isEditing &&
        _focused &&
        focusMode == BuiFocusMode.fullAccessible &&
        widget.enabled;

    MouseCursor activeCursor;
    if (!widget.enabled) {
      activeCursor = SystemMouseCursors.basic;
    } else if (_isEditing) {
      activeCursor = SystemMouseCursors.text;
    } else if (_dragMode == 1 && _activeDeviceKind == PointerDeviceKind.mouse) {
      activeCursor = SystemMouseCursors.none;
    } else {
      activeCursor = SystemMouseCursors.resizeLeftRight;
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final effectiveWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : naturalWidth;

        Widget content;
        if (_isEditing) {
          final editColors = BuiWidgetPainter.resolveColors(
            theme.textfield,
            theme,
            BuiWidgetState.selected |
                (suppressBottomEmboss
                    ? BuiWidgetState.suppressBottomEmboss
                    : 0),
            keepShadeOrderOnSelect: true,
          );
          content = CustomPaint(
            painter: _BuiNumberBoxPainter(
              isSlider: false,
              isEditing: true,
              factor: 0.0,
              label: '',
              formattedValue: '',
              theme: theme,
              metrics: metrics,
              state:
                  BuiWidgetState.selected |
                  (suppressBottomEmboss
                      ? BuiWidgetState.suppressBottomEmboss
                      : 0),
              corners: corners,
              showArrows: false,
              hoverArrow: 0,
              showFocusRing: false,
            ),
            child: SizedBox(
              width: effectiveWidth,
              height: visualHeight,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: metrics.padX),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: EditableText(
                    controller: _textController,
                    focusNode: _editFocusNode,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: editColors.text,
                    ),
                    cursorColor: theme.cursor,
                    backgroundCursorColor: const Color(0x00000000),
                    selectionColor: theme.selection,
                    maxLines: 1,
                    autocorrect: false,
                    enableSuggestions: false,
                  ),
                ),
              ),
            ),
          );
        } else {
          final showArrows =
              !widget.isSlider &&
              widget.enabled &&
              _hovered &&
              _dragMode < 1 &&
              effectiveWidth > metrics.unitDouble * 2.2;
          content = CustomPaint(
            size: Size(effectiveWidth, visualHeight),
            painter: _BuiNumberBoxPainter(
              isSlider: widget.isSlider,
              isEditing: false,
              factor: _sliderFillFactor,
              label: widget.label,
              formattedValue: formattedDisplay,
              theme: theme,
              metrics: metrics,
              state: stateBits,
              corners: corners,
              showArrows: showArrows,
              hoverArrow: _hoverArrow,
              showFocusRing: showFocusRing,
            ),
          );
        }

        Widget interactive = MouseRegion(
          cursor: activeCursor,
          onEnter: _handleMouseEnter,
          onHover: (PointerHoverEvent e) =>
              _handleMouseHover(e, effectiveWidth, visualHeight),
          onExit: _handleMouseExit,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _handlePointerDown,
            onPointerMove: _handlePointerMove,
            onPointerUp: _handlePointerUp,
            onPointerCancel: _handlePointerCancel,
            child: content,
          ),
        );

        if (scope.touchConfig.longPressContextMenu &&
            _isInteractive &&
            !_isEditing) {
          interactive = GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPressStart: (LongPressStartDetails details) {
              if (_activeDeviceKind == PointerDeviceKind.touch) {
                _cancelActiveDrag();
                scope.showValueContextMenu(
                  context: context,
                  globalPosition: details.globalPosition,
                  target: this,
                );
              }
            },
            child: interactive,
          );
        }

        interactive = Focus(
          focusNode: _outerFocusNode,
          canRequestFocus: _isInteractive,
          skipTraversal: !_isInteractive,
          child: interactive,
        );

        if (_isEditing) {
          return Semantics(
            textField: true,
            enabled: widget.enabled,
            label: widget.label,
            value: _textController.text,
            child: interactive,
          );
        }

        final incVal = _normalizeValue(
          widget.value + _effectiveClickStep,
          hardBoundsOnly: false,
        );
        final decVal = _normalizeValue(
          widget.value - _effectiveClickStep,
          hardBoundsOnly: false,
        );

        return Semantics(
          slider: true,
          enabled: widget.enabled,
          label: widget.label,
          value: formattedDisplay,
          increasedValue: BuiFloatPrecision.formatValue(
            incVal,
            precision: widget.precision,
            isInt: widget.isInt,
            suffix: widget.suffix,
          ),
          decreasedValue: BuiFloatPrecision.formatValue(
            decVal,
            precision: widget.precision,
            isInt: widget.isInt,
            suffix: widget.suffix,
          ),
          onIncrease: _isInteractive
              ? () => _emitWithUndo(
                  widget.value + _effectiveClickStep,
                  actionLabel: 'Step',
                  hardBoundsOnly: false,
                )
              : null,
          onDecrease: _isInteractive
              ? () => _emitWithUndo(
                  widget.value - _effectiveClickStep,
                  actionLabel: 'Step',
                  hardBoundsOnly: false,
                )
              : null,
          onTap: _isInteractive ? _beginInlineEdit : null,
          customSemanticsActions: _isInteractive
              ? <CustomSemanticsAction, VoidCallback>{
                  _resetSemanticsAction: () {
                    onHoverResetToDefault();
                  },
                  _negateSemanticsAction: () {
                    onHoverNegate();
                  },
                }
              : null,
          child: interactive,
        );
      },
    );
  }
}

class _BuiNumberBoxPainter extends CustomPainter {
  const _BuiNumberBoxPainter({
    required this.isSlider,
    required this.isEditing,
    required this.factor,
    required this.label,
    required this.formattedValue,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
    required this.showArrows,
    required this.hoverArrow,
    required this.showFocusRing,
  });

  final bool isSlider;
  final bool isEditing;
  final double factor;
  final String label;
  final String formattedValue;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;
  final bool showArrows;
  final int hoverArrow;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    if (isEditing) {
      BuiWidgetPainter.paintWidgetBase(
        canvas,
        rect,
        wcol: theme.textfield,
        theme: theme,
        metrics: metrics,
        state: state,
        corners: corners,
        keepShadeOrderOnSelect: true,
      );
      return;
    }

    final BuiResolvedWidgetColors resolved;
    final double baseRoundness;
    if (isSlider) {
      baseRoundness = theme.numslider.roundness;
      resolved = BuiWidgetPainter.paintSliderWithFill(
        canvas,
        rect,
        factor: factor,
        wcol: theme.numslider,
        theme: theme,
        metrics: metrics,
        state: state,
        corners: corners,
      );
    } else {
      baseRoundness = theme.num.roundness;
      resolved = BuiWidgetPainter.paintWidgetBase(
        canvas,
        rect,
        wcol: theme.num,
        theme: theme,
        metrics: metrics,
        state: state,
        corners: corners,
      );
    }

    if (showArrows) {
      BuiWidgetPainter.paintNumberStepArrows(
        canvas,
        rect,
        resolved.text,
        highlightLeft: hoverArrow == -1,
        highlightRight: hoverArrow == 1,
      );
    }

    final horizInset = showArrows
        ? math.max(metrics.numPadX, rect.height * 0.62)
        : metrics.numPadX;
    final textBounds = Rect.fromLTRB(
      rect.left + horizInset,
      rect.top,
      rect.right - horizInset,
      rect.bottom,
    );

    if (textBounds.width > 0) {
      if (label.isNotEmpty) {
        final valW = BuiTypography.measureWidth(
          formattedValue,
          metrics: metrics,
        );
        final labelRight = math.max(
          textBounds.left,
          textBounds.right - valW - metrics.padX,
        );
        if (labelRight > textBounds.left) {
          BuiTypography.paintText(
            canvas,
            label,
            Rect.fromLTRB(
              textBounds.left,
              textBounds.top,
              labelRight,
              textBounds.bottom,
            ),
            metrics: metrics,
            color: resolved.text,
            align: TextAlign.left,
          );
        }
        BuiTypography.paintText(
          canvas,
          formattedValue,
          textBounds,
          metrics: metrics,
          color: resolved.text,
          align: TextAlign.right,
        );
      } else {
        BuiTypography.paintText(
          canvas,
          formattedValue,
          textBounds,
          metrics: metrics,
          color: resolved.text,
          align: TextAlign.center,
        );
      }
    }

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: baseRoundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiNumberBoxPainter oldDelegate) =>
      oldDelegate.isSlider != isSlider ||
      oldDelegate.isEditing != isEditing ||
      oldDelegate.factor != factor ||
      oldDelegate.label != label ||
      oldDelegate.formattedValue != formattedValue ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.showArrows != showArrows ||
      oldDelegate.hoverArrow != hoverArrow ||
      oldDelegate.showFocusRing != showFocusRing;
}
