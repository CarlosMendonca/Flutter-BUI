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

import '../core/bui_hover_tooltip_mixin.dart';
import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Circular Blender radio button (`theme.radio`) displaying a filled inner dot
/// when `value == groupValue`.
class BuiRadio<T> extends StatefulWidget {
  const BuiRadio({
    super.key,
    required this.value,
    required this.groupValue,
    this.onChanged,
    this.label = '',
    this.enabled = true,
    this.tooltip,
  });

  final T value;
  final T? groupValue;
  final ValueChanged<T>? onChanged;
  final String label;
  final bool enabled;
  final String? tooltip;

  bool get isSelected => value == groupValue;

  @override
  State<BuiRadio<T>> createState() => _BuiRadioState<T>();
}

class _BuiRadioState<T> extends State<BuiRadio<T>>
    with BuiHoverTooltipMixin<BuiRadio<T>> {
  late final FocusNode _focusNode;
  BuiScopeController? _registeredScope;
  bool _hovered = false;
  bool _focused = false;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: 'BuiRadio(${widget.label})',
      onKeyEvent: _handleKeyEvent,
    )..addListener(_handleFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _registeredScope = BuiScope.read(context);
  }

  @override
  void dispose() {
    _registeredScope?.cancelTooltip(this);
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _selectRadio() {
    if (!_isInteractive || widget.isSelected) return;
    final cb = widget.onChanged!;
    final prev = widget.groupValue;
    final next = widget.value;
    if (prev is T && prev != next) {
      BuiScope.read(context).undoStack.recordChange<T>(
        label: widget.label.isNotEmpty
            ? 'Select ${widget.label}'
            : 'Select Radio',
        before: prev,
        after: next,
        apply: cb,
      );
    }
    cb(next);
  }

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
      _selectRadio();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handlePointerDown(PointerDownEvent event) {
    BuiScope.read(context).cancelTooltip(this);
    if (event.buttons == kPrimaryMouseButton && _isInteractive) {
      _selectRadio();
    }
  }

  void _handleMouseEnter(PointerEnterEvent event) {
    setState(() => _hovered = true);
    scheduleWidgetTooltip(widget.tooltip);
  }

  void _handleMouseExit(PointerExitEvent event) {
    cancelWidgetTooltip();
    if (_hovered) {
      setState(() => _hovered = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final selected = widget.isSelected;

    var stateBits = BuiWidgetState.none;
    if (!widget.enabled) {
      stateBits |= BuiWidgetState.disabled;
    } else {
      if (_hovered) stateBits |= BuiWidgetState.hovered;
      if (selected) stateBits |= BuiWidgetState.selected;
    }

    final circleSize = (14.0 * metrics.scale).roundToDouble();
    final circleInset = ((metrics.unitDouble - circleSize) * 0.5)
        .roundToDouble();
    final labelGap = (6.0 * metrics.scale).roundToDouble();
    final labelWidth = widget.label.isNotEmpty
        ? BuiTypography.measureWidth(widget.label, metrics: metrics) +
              labelGap +
              metrics.spaceX
        : 0.0;
    final naturalWidth = circleInset * 2.0 + circleSize + labelWidth;
    final visualHeight = metrics.unitDouble;

    final showFocusRing =
        _focused && focusMode == BuiFocusMode.fullAccessible && widget.enabled;
    final canTraverse =
        _isInteractive && focusMode == BuiFocusMode.fullAccessible;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final effectiveWidth = constraints.hasBoundedWidth
            ? math.max(circleSize, constraints.maxWidth)
            : naturalWidth;

        final control = Focus(
          focusNode: _focusNode,
          canRequestFocus: canTraverse,
          skipTraversal: !canTraverse,
          child: MouseRegion(
            cursor: _isInteractive
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: _handleMouseEnter,
            onExit: _handleMouseExit,
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _handlePointerDown,
              child: CustomPaint(
                size: Size(effectiveWidth, visualHeight),
                painter: _BuiRadioPainter(
                  label: widget.label,
                  selected: selected,
                  circleSize: circleSize,
                  circleInset: circleInset,
                  labelGap: labelGap,
                  theme: theme,
                  metrics: metrics,
                  state: stateBits,
                  showFocusRing: showFocusRing,
                ),
              ),
            ),
          ),
        );

        return Semantics(
          inMutuallyExclusiveGroup: true,
          checked: selected,
          selected: selected,
          enabled: widget.enabled,
          label: widget.label,
          onTap: _isInteractive ? _selectRadio : null,
          child: control,
        );
      },
    );
  }
}

class _BuiRadioPainter extends CustomPainter {
  const _BuiRadioPainter({
    required this.label,
    required this.selected,
    required this.circleSize,
    required this.circleInset,
    required this.labelGap,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.showFocusRing,
  });

  final String label;
  final bool selected;
  final double circleSize;
  final double circleInset;
  final double labelGap;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final circleTop = ((size.height - circleSize) * 0.5).roundToDouble();
    final circleRect = Rect.fromLTWH(
      circleInset,
      circleTop,
      circleSize,
      circleSize,
    );

    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      circleRect,
      wcol: theme.radio,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: BuiCorners.all,
      roundnessOverride: 0.5,
    );

    if (selected) {
      final dotColor = resolved.item.a > 0 ? resolved.item : resolved.text;
      canvas.drawCircle(
        circleRect.center,
        circleSize * 0.24,
        Paint()..color = dotColor,
      );
    }

    if (label.isNotEmpty) {
      final textLeft = circleRect.right + labelGap;
      if (textLeft < size.width) {
        final textColor = (state & BuiWidgetState.disabled) != 0
            ? theme.text.withValues(alpha: theme.text.a * 0.5)
            : ((state & BuiWidgetState.hovered) != 0
                  ? theme.textHi
                  : theme.text);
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
        circleRect,
        corners: BuiCorners.all,
        radius: circleSize * 0.5,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiRadioPainter oldDelegate) =>
      oldDelegate.label != label ||
      oldDelegate.selected != selected ||
      oldDelegate.circleSize != circleSize ||
      oldDelegate.circleInset != circleInset ||
      oldDelegate.labelGap != labelGap ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.state != state ||
      oldDelegate.showFocusRing != showFocusRing;
}
