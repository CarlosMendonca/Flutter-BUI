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
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Blender single-line text input (`theme.textfield`).
///
/// By default (`live == false`), `onChanged` fires on `Enter` or focus loss,
/// while `Esc` cancels and restores the pre-edit value. When `live == true`,
/// `onChanged` fires on every keystroke (coalesced in `BuiUndoStack`) and `Esc`
/// still restores the pre-focus value.
class BuiTextField extends StatefulWidget {
  const BuiTextField({
    super.key,
    this.label = '',
    this.value = '',
    this.placeholder = '',
    this.icon,
    this.password = false,
    this.live = false,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.tooltip,
    this.clearable = false,
  });

  final String label;
  final String value;
  final String placeholder;

  /// Optional leading icon (`BuiIconData` or Blender icon name string).
  final Object? icon;

  /// Masks characters with [BuiTypography.passwordBullet], disables `Ctrl+C`
  /// hover copy, and marks `Semantics(obscured: true)`.
  final bool password;

  /// Fires [onChanged] on every keystroke when `true`, or on `Enter`/blur when `false`.
  final bool live;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? tooltip;

  /// Displays a trailing clickable `BuiIcons.x` clear button when non-empty
  /// (used by `BuiSearchField`).
  final bool clearable;

  @override
  State<BuiTextField> createState() => _BuiTextFieldState();
}

class _BuiTextFieldState extends State<BuiTextField>
    with BuiHoverTooltipMixin<BuiTextField>
    implements BuiHoveredValueTarget {
  late final FocusNode _outerFocusNode;
  late final FocusNode _editFocusNode;
  late final TextEditingController _controller;

  BuiScopeController? _registeredScope;
  bool _hovered = false;
  bool _hoverClear = false;
  bool _focused = false;
  bool _isEditing = false;
  bool _cancelOnBlur = false;
  String _preFocusValue = '';
  String _lastLiveEmitted = '';

  bool get _isInteractive => widget.enabled;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _outerFocusNode = FocusNode(
      debugLabel: 'BuiTextField(${widget.label})',
      onKeyEvent: _handleOuterKeyEvent,
    )..addListener(_handleOuterFocusChange);
    _editFocusNode = FocusNode(
      debugLabel: 'BuiTextFieldEdit(${widget.label})',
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
      _registeredScope?.hoverRegistry.exit(this);
      _registeredScope = scope;
    }
  }

  @override
  void didUpdateWidget(BuiTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditing && widget.value != _controller.text) {
      _controller.text = widget.value;
    } else if (_isEditing &&
        widget.value != oldWidget.value &&
        widget.value != _controller.text &&
        widget.value != _lastLiveEmitted) {
      final sel = _controller.selection;
      final clampedOffset = sel.isValid
          ? sel.extentOffset.clamp(0, widget.value.length)
          : widget.value.length;
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: clampedOffset),
      );
    }
    if (!widget.enabled && _isEditing) {
      _finishEditing(commit: false, restoreOnCancel: false);
    }
  }

  @override
  void dispose() {
    if (_isEditing) {
      _registeredScope?.endInlineEdit();
      _isEditing = false;
    }
    _registeredScope?.cancelTooltip(this);
    _registeredScope?.hoverRegistry.exit(this);
    _outerFocusNode
      ..removeListener(_handleOuterFocusChange)
      ..dispose();
    _editFocusNode
      ..removeListener(_handleEditFocusChange)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _emitCommittedChange(
    String before,
    String after, {
    Object? coalesceKey,
  }) {
    final cb = widget.onChanged;
    if (cb == null || before == after) return;
    final scope = BuiScope.read(context);
    scope.undoStack.recordChange<String>(
      label: widget.label.isNotEmpty ? 'Edit ${widget.label}' : 'Edit Text',
      before: before,
      after: after,
      apply: cb,
      coalesceKey: coalesceKey,
    );
    cb(after);
  }

  // ---------------------------------------------------------------------------
  // BuiHoveredValueTarget
  // ---------------------------------------------------------------------------

  @override
  String? onHoverCopy() {
    if (widget.password) return null;
    return widget.value;
  }

  @override
  bool onHoverPaste(String text) {
    if (!_isInteractive || widget.onChanged == null) return false;
    final singleLine = text.replaceAll(RegExp(r'[\r\n]+'), ' ');
    _emitCommittedChange(widget.value, singleLine);
    return true;
  }

  @override
  String? onHoverCopyVector() => null;

  @override
  bool onHoverPasteVector(String text) => false;

  @override
  bool get canResetToDefault => _isInteractive && widget.onChanged != null;

  @override
  bool onHoverResetToDefault() {
    if (!_isInteractive || widget.onChanged == null) return false;
    if (widget.value.isEmpty) return true;
    _emitCommittedChange(widget.value, '');
    return true;
  }

  @override
  bool onHoverNegate() => false;

  @override
  bool onHoverWheelStep(int steps) => false;

  // ---------------------------------------------------------------------------
  // Focus & Inline Editing
  // ---------------------------------------------------------------------------

  void _handleOuterFocusChange() {
    if (!mounted) return;
    final hasFocus = _outerFocusNode.hasPrimaryFocus;
    if (_focused != hasFocus) {
      setState(() => _focused = hasFocus);
    }
    if (hasFocus && !_isEditing && _isInteractive) {
      if (_effectiveFocusMode == BuiFocusMode.blenderClassic) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _outerFocusNode.hasPrimaryFocus && !_isEditing) {
            _beginEditing(selectAll: true);
          }
        });
      }
    }
  }

  void _handleEditFocusChange() {
    if (!mounted) return;
    if (!_editFocusNode.hasFocus && _isEditing) {
      _finishEditing(commit: !_cancelOnBlur, restoreOnCancel: _cancelOnBlur);
    }
  }

  KeyEventResult _handleOuterKeyEvent(FocusNode node, KeyEvent event) {
    if (!_isInteractive || _isEditing || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      _beginEditing(selectAll: true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _handleEditKeyEvent(FocusNode node, KeyEvent event) {
    if (!_isEditing || event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      _cancelOnBlur = true;
      _finishEditing(commit: false, restoreOnCancel: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      final submitted = _controller.text;
      _finishEditing(commit: true, restoreOnCancel: false);
      widget.onSubmitted?.call(submitted);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab) {
      final shift = HardwareKeyboard.instance.isShiftPressed;
      _finishEditing(commit: true, restoreOnCancel: false);
      if (shift) {
        _outerFocusNode.previousFocus();
      } else {
        _outerFocusNode.nextFocus();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _beginEditing({required bool selectAll}) {
    if (!_isInteractive || _isEditing) return;
    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);
    _preFocusValue = widget.value;
    _lastLiveEmitted = widget.value;
    _cancelOnBlur = false;
    _controller.value = TextEditingValue(
      text: widget.value,
      selection: selectAll
          ? TextSelection(baseOffset: 0, extentOffset: widget.value.length)
          : TextSelection.collapsed(offset: widget.value.length),
    );
    scope.beginInlineEdit();
    setState(() => _isEditing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isEditing) {
        _editFocusNode.requestFocus();
        if (selectAll) {
          _controller.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _controller.text.length,
          );
        }
      }
    });
  }

  void _handleTextChanged(String nextText) {
    if (!_isEditing) return;
    if (widget.clearable) {
      setState(() {});
    }
    if (widget.live && widget.onChanged != null) {
      final prev = _lastLiveEmitted;
      if (nextText != prev) {
        _lastLiveEmitted = nextText;
        _emitCommittedChange(prev, nextText, coalesceKey: this);
      }
    }
  }

  void _finishEditing({required bool commit, required bool restoreOnCancel}) {
    if (!_isEditing) return;
    final finalText = _controller.text;
    final scope = BuiScope.read(context);
    _isEditing = false;
    _cancelOnBlur = false;
    scope.endInlineEdit();

    if (_editFocusNode.hasFocus) {
      _editFocusNode.unfocus();
    }

    if (commit) {
      if (!widget.live) {
        _emitCommittedChange(_preFocusValue, finalText);
      }
    } else if (restoreOnCancel) {
      _controller.text = _preFocusValue;
      if (widget.live && _lastLiveEmitted != _preFocusValue) {
        _emitCommittedChange(
          _lastLiveEmitted,
          _preFocusValue,
          coalesceKey: this,
        );
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _handleClearPressed() {
    if (!_isInteractive) return;
    final current = _isEditing ? _controller.text : widget.value;
    if (current.isEmpty) return;
    _controller.clear();
    if (_isEditing) {
      _lastLiveEmitted = '';
      setState(() {});
    }
    _emitCommittedChange(current, '');
  }

  // ---------------------------------------------------------------------------
  // Pointer & Hover
  // ---------------------------------------------------------------------------

  void _handlePointerDown(PointerDownEvent event, double width) {
    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);

    if (event.buttons == kSecondaryMouseButton) {
      if (_isInteractive && !_isEditing) {
        scope.showValueContextMenu(
          context: context,
          globalPosition: event.position,
          target: this,
        );
      }
      return;
    }

    if (event.buttons != kPrimaryMouseButton || !_isInteractive) return;

    final currentText = _isEditing ? _controller.text : widget.value;
    if (widget.clearable && currentText.isNotEmpty) {
      final clearZoneLeft = width - scope.metrics.unitDouble;
      if (event.localPosition.dx >= clearZoneLeft) {
        _handleClearPressed();
        return;
      }
    }

    if (!_isEditing) {
      _beginEditing(selectAll: true);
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

  void _handleMouseHover(PointerHoverEvent event, double width) {
    if (!widget.clearable) return;
    final metrics = BuiScope.read(context).metrics;
    final currentText = _isEditing ? _controller.text : widget.value;
    final overClear =
        currentText.isNotEmpty &&
        event.localPosition.dx >= width - metrics.unitDouble;
    if (overClear != _hoverClear) {
      setState(() => _hoverClear = overClear);
    }
  }

  void _handleMouseExit(PointerExitEvent event) {
    final scope = BuiScope.read(context);
    scope.hoverRegistry.exit(this);
    cancelWidgetTooltip(scope);
    if (_hovered || _hoverClear) {
      setState(() {
        _hovered = false;
        _hoverClear = false;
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

    final resolvedIcon = resolveBuiIcon(widget.icon);
    final activeText = _isEditing ? _controller.text : widget.value;
    final showClear =
        widget.clearable && activeText.isNotEmpty && widget.enabled;

    var stateBits = BuiWidgetState.none;
    if (!widget.enabled) {
      stateBits |= BuiWidgetState.disabled;
    } else {
      if (_hovered && !_isEditing) {
        stateBits |= BuiWidgetState.hovered;
      }
      if (_isEditing) {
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

    final naturalWidth = 7.0 * metrics.unitDouble;
    final visualHeight = metrics.unitDouble;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final effectiveWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : naturalWidth;

        final resolvedColors = BuiWidgetPainter.resolveColors(
          theme.textfield,
          theme,
          stateBits,
          keepShadeOrderOnSelect: true,
        );

        final leftInset = resolvedIcon != null
            ? (0.2 * metrics.unitDouble +
                  metrics.iconSize +
                  0.25 * metrics.unitDouble)
            : metrics.padX;
        final rightInset = showClear ? metrics.unitDouble : metrics.padX;

        Widget inner;
        if (_isEditing) {
          inner = SizedBox(
            width: effectiveWidth,
            height: visualHeight,
            child: Padding(
              padding: EdgeInsets.only(left: leftInset, right: rightInset),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  if (_controller.text.isEmpty && widget.placeholder.isNotEmpty)
                    IgnorePointer(
                      child: Text(
                        widget.placeholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: resolvedColors.text.withValues(
                            alpha: resolvedColors.text.a * 0.45,
                          ),
                        ),
                      ),
                    ),
                  EditableText(
                    controller: _controller,
                    focusNode: _editFocusNode,
                    onChanged: _handleTextChanged,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: resolvedColors.text,
                    ),
                    cursorColor: theme.cursor,
                    backgroundCursorColor: const Color(0x00000000),
                    selectionColor: theme.selection,
                    obscureText: widget.password,
                    obscuringCharacter: BuiTypography.passwordBullet,
                    maxLines: 1,
                    autocorrect: !widget.password,
                    enableSuggestions: !widget.password,
                  ),
                ],
              ),
            ),
          );
        } else {
          inner = SizedBox(width: effectiveWidth, height: visualHeight);
        }

        final painted = CustomPaint(
          painter: _BuiTextFieldPainter(
            isEditing: _isEditing,
            label: widget.label,
            value: widget.value,
            placeholder: widget.placeholder,
            password: widget.password,
            leadingIcon: resolvedIcon,
            showClear: showClear,
            hoverClear: _hoverClear,
            leftInset: leftInset,
            rightInset: rightInset,
            theme: theme,
            metrics: metrics,
            state: stateBits,
            corners: corners,
            showFocusRing: showFocusRing,
          ),
          child: inner,
        );

        Widget interactive = MouseRegion(
          cursor: !widget.enabled
              ? SystemMouseCursors.basic
              : (_hoverClear && showClear
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.text),
          onEnter: _handleMouseEnter,
          onHover: (PointerHoverEvent e) =>
              _handleMouseHover(e, effectiveWidth),
          onExit: _handleMouseExit,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (PointerDownEvent e) =>
                _handlePointerDown(e, effectiveWidth),
            child: painted,
          ),
        );

        if (scope.touchConfig.longPressContextMenu &&
            _isInteractive &&
            !_isEditing &&
            !widget.password) {
          interactive = GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPressStart: (LongPressStartDetails details) {
              scope.showValueContextMenu(
                context: context,
                globalPosition: details.globalPosition,
                target: this,
              );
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

        final semanticVal = widget.password
            ? BuiTypography.maskPassword(activeText)
            : activeText;

        return Semantics(
          textField: true,
          obscured: widget.password,
          enabled: widget.enabled,
          label: widget.label.isNotEmpty ? widget.label : widget.placeholder,
          value: semanticVal,
          onTap: _isInteractive && !_isEditing
              ? () => _beginEditing(selectAll: true)
              : null,
          child: interactive,
        );
      },
    );
  }
}

class _BuiTextFieldPainter extends CustomPainter {
  _BuiTextFieldPainter({
    required this.isEditing,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.password,
    required this.leadingIcon,
    required this.showClear,
    required this.hoverClear,
    required this.leftInset,
    required this.rightInset,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
    required this.showFocusRing,
  }) : super(repaint: BuiIconCache.instance);

  final bool isEditing;
  final String label;
  final String value;
  final String placeholder;
  final bool password;
  final BuiIconData? leadingIcon;
  final bool showClear;
  final bool hoverClear;
  final double leftInset;
  final double rightInset;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (rect.isEmpty) return;

    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.textfield,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
      keepShadeOrderOnSelect: true,
    );

    if (leadingIcon != null) {
      final iconCenter = Offset(
        rect.left + 0.2 * metrics.unitDouble + metrics.iconSize * 0.5,
        rect.center.dy,
      );
      BuiIconPainter.paint(
        canvas,
        icon: leadingIcon!,
        center: iconCenter,
        size: metrics.iconSize,
        themeTextColor: resolved.text,
        colorOverride: resolved.text,
        opacity: 0.7,
      );
    }

    if (showClear) {
      final clearCenter = Offset(
        rect.right - metrics.unitDouble * 0.5,
        rect.center.dy,
      );
      BuiIconPainter.paint(
        canvas,
        icon: BuiIcons.x,
        center: clearCenter,
        size: math.min(metrics.iconSize, metrics.unitDouble * 0.75),
        themeTextColor: resolved.text,
        colorOverride: resolved.text,
        opacity: hoverClear ? 0.95 : 0.65,
      );
    }

    if (!isEditing) {
      final textBounds = Rect.fromLTRB(
        rect.left + leftInset,
        rect.top,
        rect.right - rightInset,
        rect.bottom,
      );
      if (textBounds.width > 0) {
        final hasVal = value.isNotEmpty;
        final shownVal = hasVal
            ? (password ? BuiTypography.maskPassword(value) : value)
            : placeholder;
        final fullText = label.isNotEmpty
            ? (shownVal.isNotEmpty ? '$label: $shownVal' : '$label:')
            : shownVal;
        final textColor = hasVal || label.isNotEmpty
            ? resolved.text
            : resolved.text.withValues(alpha: resolved.text.a * 0.45);
        BuiTypography.paintText(
          canvas,
          fullText,
          textBounds,
          metrics: metrics,
          color: textColor,
          align: TextAlign.left,
        );
      }
    }

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: corners,
        radius: theme.textfield.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiTextFieldPainter oldDelegate) =>
      oldDelegate.isEditing != isEditing ||
      oldDelegate.label != label ||
      oldDelegate.value != value ||
      oldDelegate.placeholder != placeholder ||
      oldDelegate.password != password ||
      oldDelegate.leadingIcon != leadingIcon ||
      oldDelegate.showClear != showClear ||
      oldDelegate.hoverClear != hoverClear ||
      oldDelegate.leftInset != leftInset ||
      oldDelegate.rightInset != rightInset ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.corners != corners ||
      oldDelegate.showFocusRing != showFocusRing;
}
