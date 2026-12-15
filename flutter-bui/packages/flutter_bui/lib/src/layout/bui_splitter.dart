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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import 'bui_weight.dart';

/// Resizable 2-pane horizontal or vertical workspace split view matching
/// Blender's screen area divider (`ED_screen_draw_edges`).
///
/// - When `axis == Axis.horizontal`: lays out [first] on the left and [second]
///   on the right, separated by a vertical `2px` dark border with
///   [SystemMouseCursors.resizeLeftRight].
/// - When `axis == Axis.vertical`: lays out [first] on top and [second] on the
///   bottom, separated by a horizontal `2px` dark border with
///   [SystemMouseCursors.resizeUpDown].
class BuiSplitter extends StatefulWidget {
  const BuiSplitter({
    super.key,
    this.axis = Axis.horizontal,
    required this.first,
    required this.second,
    this.initialRatio = 0.5,
    this.ratio,
    this.minExtent = 64.0,
    this.onRatioChanged,
    this.enabled = true,
  });

  final Axis axis;
  final Widget first;
  final Widget second;

  /// Initial split ratio (`0.0..1.0`) when uncontrolled ([ratio] is `null`).
  final double initialRatio;

  /// Optional controlled split ratio (`0.0..1.0`).
  final double? ratio;

  /// Minimum logical pixel extent for both [first] and [second] panes.
  final double minExtent;

  /// Invoked whenever the user drags or keyboard-nudges the split divider.
  final ValueChanged<double>? onRatioChanged;

  final bool enabled;

  @override
  State<BuiSplitter> createState() => _BuiSplitterState();
}

class _BuiSplitterState extends State<BuiSplitter> {
  late double _internalRatio;
  bool _hovered = false;
  bool _dragging = false;
  bool _focused = false;
  double _dragStartCoord = 0.0;
  double _dragStartFirstExtent = 0.0;

  double get _rawRatio => (widget.ratio ?? _internalRatio).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _internalRatio = widget.initialRatio.isFinite
        ? widget.initialRatio.clamp(0.0, 1.0)
        : 0.5;
  }

  @override
  void didUpdateWidget(BuiSplitter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ratio != null && widget.ratio != oldWidget.ratio) {
      _internalRatio = widget.ratio!.clamp(0.0, 1.0);
    }
  }

  double _clampFirstExtent(double desiredFirst, double availableForPanes) {
    if (availableForPanes <= 0.0) return 0.0;
    final effectiveMin = math.min(
      math.max(0.0, widget.minExtent),
      availableForPanes * 0.5,
    );
    final maxFirst = math.max(effectiveMin, availableForPanes - effectiveMin);
    return desiredFirst.clamp(effectiveMin, maxFirst).roundToDouble();
  }

  void _commitRatio(double nextRatio) {
    final clamped = nextRatio.isFinite ? nextRatio.clamp(0.0, 1.0) : 0.5;
    if (widget.ratio == null) {
      setState(() => _internalRatio = clamped);
    }
    widget.onRatioChanged?.call(clamped);
  }

  KeyEventResult _handleDividerKey(
    FocusNode node,
    KeyEvent event,
    double availableForPanes,
  ) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (availableForPanes <= 0.0) return KeyEventResult.ignored;

    final stepPx = HardwareKeyboard.instance.isShiftPressed ? 32.0 : 12.0;
    final currentFirst = _clampFirstExtent(
      _rawRatio * availableForPanes,
      availableForPanes,
    );

    final key = event.logicalKey;
    final decKey = widget.axis == Axis.horizontal
        ? LogicalKeyboardKey.arrowLeft
        : LogicalKeyboardKey.arrowUp;
    final incKey = widget.axis == Axis.horizontal
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowDown;

    if (key == decKey) {
      final nextFirst = _clampFirstExtent(
        currentFirst - stepPx,
        availableForPanes,
      );
      _commitRatio(nextFirst / availableForPanes);
      return KeyEventResult.handled;
    }
    if (key == incKey) {
      final nextFirst = _clampFirstExtent(
        currentFirst + stepPx,
        availableForPanes,
      );
      _commitRatio(nextFirst / availableForPanes);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final parentEnabled = BuiDisabledScope.isEnabled(context);
    final isInteractive = widget.enabled && parentEnabled;

    final isHorizontal = widget.axis == Axis.horizontal;
    final borderThickness = math.max(2.0, 2.0 * metrics.px);
    final hitSlop = math.max(4.0, (4.0 * metrics.scale).roundToDouble());
    final cursor = isHorizontal
        ? SystemMouseCursors.resizeLeftRight
        : SystemMouseCursors.resizeUpDown;

    final content = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final totalMain = isHorizontal
            ? (constraints.hasBoundedWidth ? constraints.maxWidth : 400.0)
            : (constraints.hasBoundedHeight ? constraints.maxHeight : 300.0);

        final availableForPanes = math.max(0.0, totalMain - borderThickness);
        final firstExtent = _clampFirstExtent(
          _rawRatio * availableForPanes,
          availableForPanes,
        );
        final secondExtent = math.max(0.0, availableForPanes - firstExtent);

        final dividerVisual = CustomPaint(
          size: isHorizontal
              ? Size(borderThickness, double.infinity)
              : Size(double.infinity, borderThickness),
          painter: _BuiSplitterBorderPainter(
            axis: widget.axis,
            theme: theme,
            metrics: metrics,
            hovered: _hovered,
            dragging: _dragging,
            focused: _focused && focusMode == BuiFocusMode.fullAccessible,
          ),
        );

        final panesLayout = isHorizontal
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(width: firstExtent, child: widget.first),
                  SizedBox(width: borderThickness, child: dividerVisual),
                  SizedBox(width: secondExtent, child: widget.second),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(height: firstExtent, child: widget.first),
                  SizedBox(height: borderThickness, child: dividerVisual),
                  SizedBox(height: secondExtent, child: widget.second),
                ],
              );

        final handleLeft = isHorizontal ? firstExtent - hitSlop : 0.0;
        final handleTop = isHorizontal ? 0.0 : firstExtent - hitSlop;
        final handleWidth = isHorizontal
            ? borderThickness + hitSlop * 2.0
            : null;
        final handleHeight = isHorizontal
            ? null
            : borderThickness + hitSlop * 2.0;

        final dragHandle = Positioned(
          left: handleLeft,
          top: handleTop,
          right: isHorizontal ? null : 0.0,
          bottom: isHorizontal ? 0.0 : null,
          width: handleWidth,
          height: handleHeight,
          child: Semantics(
            label: isHorizontal
                ? 'Horizontal split divider'
                : 'Vertical split divider',
            value:
                '${((firstExtent / math.max(1.0, availableForPanes)) * 100).round()}%',
            enabled: isInteractive,
            child: Focus(
              canRequestFocus:
                  isInteractive && focusMode == BuiFocusMode.fullAccessible,
              onFocusChange: (bool f) => setState(() => _focused = f),
              onKeyEvent: isInteractive
                  ? (FocusNode node, KeyEvent ev) =>
                        _handleDividerKey(node, ev, availableForPanes)
                  : null,
              child: MouseRegion(
                cursor: isInteractive ? cursor : SystemMouseCursors.basic,
                onEnter: isInteractive
                    ? (_) => setState(() => _hovered = true)
                    : null,
                onExit: isInteractive
                    ? (_) => setState(() => _hovered = false)
                    : null,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: isInteractive && isHorizontal
                      ? (DragStartDetails details) {
                          setState(() {
                            _dragging = true;
                            _dragStartCoord = details.globalPosition.dx;
                            _dragStartFirstExtent = firstExtent;
                          });
                        }
                      : null,
                  onHorizontalDragUpdate: isInteractive && isHorizontal
                      ? (DragUpdateDetails details) {
                          if (availableForPanes <= 0.0) return;
                          final delta =
                              details.globalPosition.dx - _dragStartCoord;
                          final nextFirst = _clampFirstExtent(
                            _dragStartFirstExtent + delta,
                            availableForPanes,
                          );
                          _commitRatio(nextFirst / availableForPanes);
                        }
                      : null,
                  onHorizontalDragEnd: isInteractive && isHorizontal
                      ? (_) => setState(() => _dragging = false)
                      : null,
                  onHorizontalDragCancel: isInteractive && isHorizontal
                      ? () => setState(() => _dragging = false)
                      : null,
                  onVerticalDragStart: isInteractive && !isHorizontal
                      ? (DragStartDetails details) {
                          setState(() {
                            _dragging = true;
                            _dragStartCoord = details.globalPosition.dy;
                            _dragStartFirstExtent = firstExtent;
                          });
                        }
                      : null,
                  onVerticalDragUpdate: isInteractive && !isHorizontal
                      ? (DragUpdateDetails details) {
                          if (availableForPanes <= 0.0) return;
                          final delta =
                              details.globalPosition.dy - _dragStartCoord;
                          final nextFirst = _clampFirstExtent(
                            _dragStartFirstExtent + delta,
                            availableForPanes,
                          );
                          _commitRatio(nextFirst / availableForPanes);
                        }
                      : null,
                  onVerticalDragEnd: isInteractive && !isHorizontal
                      ? (_) => setState(() => _dragging = false)
                      : null,
                  onVerticalDragCancel: isInteractive && !isHorizontal
                      ? () => setState(() => _dragging = false)
                      : null,
                ),
              ),
            ),
          ),
        );

        Widget stack = Stack(
          fit: StackFit.passthrough,
          children: <Widget>[panesLayout, dragHandle],
        );

        if (isHorizontal && !constraints.hasBoundedWidth) {
          stack = SizedBox(width: totalMain, child: stack);
        } else if (!isHorizontal && !constraints.hasBoundedHeight) {
          stack = SizedBox(height: totalMain, child: stack);
        }

        if (isHorizontal && !constraints.hasBoundedHeight) {
          stack = IntrinsicHeight(child: stack);
        } else if (!isHorizontal && !constraints.hasBoundedWidth) {
          stack = IntrinsicWidth(child: stack);
        }

        return stack;
      },
    );

    return BuiDisabledScope.wrap(
      context: context,
      enabled: widget.enabled,
      child: content,
    );
  }
}

class _BuiSplitterBorderPainter extends CustomPainter {
  const _BuiSplitterBorderPainter({
    required this.axis,
    required this.theme,
    required this.metrics,
    required this.hovered,
    required this.dragging,
    required this.focused,
  });

  final Axis axis;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final bool hovered;
  final bool dragging;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final rect = Offset.zero & size;

    // Blender's dark `2px` screen border (`#161616` in Dark theme).
    final baseBorder = Color.lerp(
      theme.headerBg,
      const Color(0xFF000000),
      theme.isDark ? 0.45 : 0.60,
    )!;

    Color fill = baseBorder;
    if (dragging) {
      fill = Color.lerp(baseBorder, theme.radio.innerSelected, 0.70)!;
    } else if (hovered) {
      fill = Color.lerp(baseBorder, theme.text, 0.22)!;
    }

    canvas.drawRect(rect, Paint()..color = fill);

    if (focused) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: BuiCorners.none,
        radius: 0,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiSplitterBorderPainter oldDelegate) =>
      oldDelegate.axis != axis ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.hovered != hovered ||
      oldDelegate.dragging != dragging ||
      oldDelegate.focused != focused;
}
