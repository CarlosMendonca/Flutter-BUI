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
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_hover_registry.dart';
import '../core/bui_hover_tooltip_mixin.dart';
import '../core/bui_metrics.dart';
import '../core/bui_pointer_sweep_arena.dart';
import '../core/bui_scope.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Blender boolean / tristate checkbox (`theme.option`).
///
/// Toggles immediately on primary pointer press and initiates a `2px`-sampled
/// drag-toggle sweep (`sweepGroup: 'checkbox'`) so dragging across sibling
/// checkboxes sets them all to the same state in one undoable gesture.
class BuiCheckbox extends StatefulWidget {
  const BuiCheckbox({
    super.key,
    required this.value,
    this.onChanged,
    this.label = '',
    this.mixed = false,
    this.defaultValue = false,
    this.enabled = true,
    this.tooltip,
  }) : tristate = false,
       triValue = value,
       onTriChanged = null;

  /// Tristate constructor where `triValue == null` renders the indeterminate dash.
  const BuiCheckbox.tristate({
    super.key,
    required this.triValue,
    ValueChanged<bool?>? onChanged,
    this.label = '',
    this.defaultValue = false,
    this.enabled = true,
    this.tooltip,
  }) : tristate = true,
       value = triValue ?? false,
       mixed = triValue == null,
       onChanged = null,
       onTriChanged = onChanged;

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;
  final bool mixed;
  final bool defaultValue;
  final bool enabled;
  final String? tooltip;

  final bool tristate;
  final bool? triValue;
  final ValueChanged<bool?>? onTriChanged;

  bool get isIndeterminate => mixed || (tristate && triValue == null);

  @override
  State<BuiCheckbox> createState() => _BuiCheckboxState();
}

class _BuiCheckboxState extends State<BuiCheckbox>
    with BuiHoverTooltipMixin<BuiCheckbox>
    implements BuiSweepToggleTarget, BuiHoveredValueTarget {
  late final FocusNode _focusNode;
  BuiScopeController? _registeredScope;
  bool _hovered = false;
  bool _focused = false;

  bool get _hasCallback =>
      widget.onChanged != null || widget.onTriChanged != null;
  bool get _isInteractive => widget.enabled && _hasCallback;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: 'BuiCheckbox(${widget.label})',
      onKeyEvent: _handleKeyEvent,
    )..addListener(_handleFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = BuiScope.read(context);
    if (!identical(_registeredScope, scope)) {
      _registeredScope?.sweepArena.unregisterToggleTarget(this);
      _registeredScope?.hoverRegistry.exit(this);
      _registeredScope = scope;
      if (_isInteractive) {
        scope.sweepArena.registerToggleTarget(this);
      }
    }
  }

  @override
  void didUpdateWidget(BuiCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    final scope = _registeredScope;
    if (scope != null) {
      if (_isInteractive) {
        scope.sweepArena.registerToggleTarget(this);
      } else {
        scope.sweepArena.unregisterToggleTarget(this);
      }
    }
  }

  @override
  void dispose() {
    _registeredScope?.cancelTooltip(this);
    _registeredScope?.hoverRegistry.exit(this);
    _registeredScope?.sweepArena.unregisterToggleTarget(this);
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _applyDirectBool(bool next) {
    if (widget.tristate) {
      widget.onTriChanged?.call(next);
    } else {
      widget.onChanged?.call(next);
    }
  }

  void _emitWithUndo(bool next, {String actionLabel = 'Toggle'}) {
    if (!_isInteractive) return;
    final wasIndeterminate = widget.isIndeterminate;
    final prevBool = widget.value;
    if (!wasIndeterminate && prevBool == next) return;

    final scope = BuiScope.read(context);
    if (widget.tristate && widget.onTriChanged != null) {
      final beforeTri = widget.triValue;
      final cb = widget.onTriChanged!;
      scope.undoStack.recordChange<bool?>(
        label: widget.label.isNotEmpty
            ? '$actionLabel ${widget.label}'
            : actionLabel,
        before: beforeTri,
        after: next,
        apply: cb,
      );
      cb(next);
    } else if (widget.onChanged != null) {
      final cb = widget.onChanged!;
      scope.undoStack.recordChange<bool>(
        label: widget.label.isNotEmpty
            ? '$actionLabel ${widget.label}'
            : actionLabel,
        before: prevBool,
        after: next,
        apply: cb,
      );
      cb(next);
    }
  }

  // ---------------------------------------------------------------------------
  // BuiSweepToggleTarget
  // ---------------------------------------------------------------------------

  @override
  String get sweepGroup => 'checkbox';

  @override
  Rect? get globalSweepBounds => _isInteractive ? computeGlobalRect() : null;

  @override
  bool get sweepValue => !widget.isIndeterminate && widget.value;

  @override
  void applySweepValue(bool newValue) {
    if (!_isInteractive) return;
    _applyDirectBool(newValue);
  }

  // ---------------------------------------------------------------------------
  // BuiHoveredValueTarget
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() => widget.value ? 'true' : 'false';

  @override
  bool onHoverPaste(String text) {
    if (!_isInteractive) return false;
    final norm = text.trim().toLowerCase();
    bool? parsed;
    if (norm == 'true' || norm == '1' || norm == 'yes' || norm == 'on') {
      parsed = true;
    } else if (norm == 'false' ||
        norm == '0' ||
        norm == 'no' ||
        norm == 'off') {
      parsed = false;
    }
    if (parsed == null) return false;
    _emitWithUndo(parsed, actionLabel: 'Paste');
    return true;
  }

  @override
  String? onHoverCopyVector() => null;

  @override
  bool onHoverPasteVector(String text) => false;

  @override
  bool get canResetToDefault => _isInteractive;

  @override
  bool onHoverResetToDefault() {
    if (!_isInteractive) return false;
    _emitWithUndo(widget.defaultValue, actionLabel: 'Reset');
    return true;
  }

  @override
  bool onHoverNegate() {
    if (!_isInteractive) return false;
    final next = widget.isIndeterminate ? true : !widget.value;
    _emitWithUndo(next);
    return true;
  }

  @override
  bool onHoverWheelStep(int steps) {
    if (!_isInteractive || steps == 0) return false;
    _emitWithUndo(steps > 0);
    return true;
  }

  // ---------------------------------------------------------------------------
  // Focus & Pointer
  // ---------------------------------------------------------------------------

  void _handleFocusChange() {
    if (!mounted) return;
    final hasFocus = _focusNode.hasPrimaryFocus;
    if (_focused != hasFocus) {
      setState(() => _focused = hasFocus);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!_isInteractive || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.space ||
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      final next = widget.isIndeterminate ? true : !widget.value;
      _emitWithUndo(next);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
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

    if (event.buttons == kPrimaryMouseButton && _isInteractive) {
      final next = widget.isIndeterminate ? true : !widget.value;
      scope.sweepArena.beginToggleSweep(
        initiator: this,
        newState: next,
        globalPosition: event.position,
      );
    }
  }

  void _handleMouseEnter(PointerEnterEvent event) {
    final scope = BuiScope.read(context);
    if (_isInteractive) {
      scope.hoverRegistry.enter(this);
    }
    setState(() => _hovered = true);
    scheduleWidgetTooltip(widget.tooltip, scope: scope);
  }

  void _handleMouseExit(PointerExitEvent event) {
    final scope = BuiScope.read(context);
    scope.hoverRegistry.exit(this);
    cancelWidgetTooltip(scope);
    if (_hovered) {
      setState(() => _hovered = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = BuiScope.of(context);
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);

    final isIndet = widget.isIndeterminate;
    var stateBits = BuiWidgetState.none;
    if (!widget.enabled) {
      stateBits |= BuiWidgetState.disabled;
    } else {
      if (_hovered) stateBits |= BuiWidgetState.hovered;
      if (isIndet) {
        stateBits |= BuiWidgetState.indeterminate;
      } else if (widget.value) {
        stateBits |= BuiWidgetState.selected;
      }
    }

    final boxSize = (14.0 * metrics.scale).roundToDouble();
    final boxInset = ((metrics.unitDouble - boxSize) * 0.5).roundToDouble();
    final labelGap = (6.0 * metrics.scale).roundToDouble();
    final labelWidth = widget.label.isNotEmpty
        ? BuiTypography.measureWidth(widget.label, metrics: metrics) +
              labelGap +
              metrics.spaceX
        : 0.0;
    final naturalWidth = boxInset * 2.0 + boxSize + labelWidth;
    final visualHeight = metrics.unitDouble;

    final showFocusRing =
        _focused && focusMode == BuiFocusMode.fullAccessible && widget.enabled;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final effectiveWidth = constraints.hasBoundedWidth
            ? math.max(boxSize, constraints.maxWidth)
            : naturalWidth;

        Widget control = CustomPaint(
          size: Size(effectiveWidth, visualHeight),
          painter: _BuiCheckboxPainter(
            label: widget.label,
            checked: widget.value,
            indeterminate: isIndet,
            boxSize: boxSize,
            boxInset: boxInset,
            labelGap: labelGap,
            theme: theme,
            metrics: metrics,
            state: stateBits,
            showFocusRing: showFocusRing,
          ),
        );

        control = MouseRegion(
          cursor: _isInteractive
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: _handleMouseEnter,
          onExit: _handleMouseExit,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _handlePointerDown,
            child: control,
          ),
        );

        if (scope.touchConfig.longPressContextMenu && _isInteractive) {
          control = GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPressStart: (LongPressStartDetails details) {
              scope.showValueContextMenu(
                context: context,
                globalPosition: details.globalPosition,
                target: this,
              );
            },
            child: control,
          );
        }

        final canTraverse =
            _isInteractive && focusMode == BuiFocusMode.fullAccessible;
        control = Focus(
          focusNode: _focusNode,
          canRequestFocus: canTraverse,
          skipTraversal: !canTraverse,
          child: control,
        );

        return Semantics(
          checked: isIndet ? null : widget.value,
          mixed: isIndet,
          enabled: widget.enabled,
          label: widget.label,
          onTap: _isInteractive
              ? () => _emitWithUndo(isIndet ? true : !widget.value)
              : null,
          child: control,
        );
      },
    );
  }
}

class _BuiCheckboxPainter extends CustomPainter {
  const _BuiCheckboxPainter({
    required this.label,
    required this.checked,
    required this.indeterminate,
    required this.boxSize,
    required this.boxInset,
    required this.labelGap,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.showFocusRing,
  });

  final String label;
  final bool checked;
  final bool indeterminate;
  final double boxSize;
  final double boxInset;
  final double labelGap;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final boxTop = ((size.height - boxSize) * 0.5).roundToDouble();
    final boxRect = Rect.fromLTWH(boxInset, boxTop, boxSize, boxSize);

    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      boxRect,
      wcol: theme.option,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: BuiCorners.all,
    );

    final glyphColor = resolved.item.a > 0 ? resolved.item : resolved.text;
    if (indeterminate) {
      BuiWidgetPainter.paintIndeterminateDash(
        canvas,
        boxRect,
        glyphColor,
        metrics.scale,
      );
    } else if (checked) {
      BuiWidgetPainter.paintCheckmark(
        canvas,
        boxRect,
        glyphColor,
        metrics.scale,
      );
    }

    if (label.isNotEmpty) {
      final textLeft = boxRect.right + labelGap;
      if (textLeft < size.width) {
        final textColor = (state & BuiWidgetState.disabled) != 0
            ? theme.option.text.withValues(alpha: theme.option.text.a * 0.5)
            : ((state & BuiWidgetState.hovered) != 0
                  ? theme.textHi
                  : theme.option.text);
        BuiTypography.paintText(
          canvas,
          label,
          Rect.fromLTRB(textLeft, 0, size.width, size.height),
          metrics: metrics,
          color: textColor,
          align: TextAlign.left,
        );
      }
    }

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        boxRect,
        corners: BuiCorners.all,
        radius: theme.option.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiCheckboxPainter oldDelegate) =>
      oldDelegate.label != label ||
      oldDelegate.checked != checked ||
      oldDelegate.indeterminate != indeterminate ||
      oldDelegate.boxSize != boxSize ||
      oldDelegate.boxInset != boxInset ||
      oldDelegate.labelGap != labelGap ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.showFocusRing != showFocusRing;
}
