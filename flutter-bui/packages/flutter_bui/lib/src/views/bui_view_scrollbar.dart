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

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Blender View2D proximity-expanding vertical scrollbar (`5px` idle -> `9px`
/// hover/drag, scaled by [BuiMetrics.scale]).
///
/// Shared across `BuiListView`, `BuiTreeView`, and `BuiGridView` (`kit_views.c`).
class BuiViewScrollbar extends StatefulWidget {
  const BuiViewScrollbar({
    super.key,
    required this.scrollOffset,
    required this.viewportExtent,
    required this.contentExtent,
    required this.onScrollChanged,
    this.topInset = 0.0,
    this.bottomInset = 0.0,
  });

  final double scrollOffset;
  final double viewportExtent;
  final double contentExtent;
  final ValueChanged<double> onScrollChanged;
  final double topInset;
  final double bottomInset;

  /// Width of the interactive proximity hit zone on the right edge (`14px * scale`).
  static double hitZoneWidth(BuiMetrics metrics) =>
      (14.0 * metrics.scale).roundToDouble();

  /// Reserved layout gutter when scrollable (`10px * scale`).
  static double reservedGutter(BuiMetrics metrics) =>
      (10.0 * metrics.scale).roundToDouble();

  @override
  State<BuiViewScrollbar> createState() => _BuiViewScrollbarState();
}

class _BuiViewScrollbarState extends State<BuiViewScrollbar> {
  bool _hovered = false;
  bool _dragging = false;
  double _dragStartDy = 0.0;
  double _dragStartScroll = 0.0;

  double get _maxScroll =>
      math.max(0.0, widget.contentExtent - widget.viewportExtent);

  (double thumbTop, double thumbHeight, double trackHeight) _computeThumb(
    double totalHeight,
    BuiMetrics metrics,
  ) {
    final trackH = math.max(
      0.0,
      totalHeight - widget.topInset - widget.bottomInset,
    );
    if (trackH <= 0.0 || widget.contentExtent <= widget.viewportExtent) {
      return (widget.topInset, trackH, trackH);
    }
    final minThumb = metrics.unitDouble * 0.6;
    final rawThumb = trackH * (widget.viewportExtent / widget.contentExtent);
    final thumbH = rawThumb
        .clamp(math.min(minThumb, trackH), trackH)
        .toDouble();
    final maxScroll = _maxScroll;
    final ratio = maxScroll > 0.0
        ? (widget.scrollOffset / maxScroll).clamp(0.0, 1.0)
        : 0.0;
    final thumbTop = widget.topInset + (trackH - thumbH) * ratio;
    return (thumbTop, thumbH, trackH);
  }

  void _handlePointerDown(
    PointerDownEvent event,
    double totalHeight,
    BuiMetrics metrics,
  ) {
    if (event.buttons != kPrimaryMouseButton) return;
    final (thumbTop, thumbH, trackH) = _computeThumb(totalHeight, metrics);
    if (trackH <= thumbH) return;

    final localY = event.localPosition.dy;
    if (localY >= thumbTop && localY <= thumbTop + thumbH) {
      setState(() {
        _dragging = true;
        _dragStartDy = event.position.dy;
        _dragStartScroll = widget.scrollOffset;
      });
    } else {
      // Jump thumb center toward clicked track position.
      final targetThumbTop = (localY - thumbH * 0.5 - widget.topInset).clamp(
        0.0,
        trackH - thumbH,
      );
      final nextRatio = targetThumbTop / (trackH - thumbH);
      final nextScroll = (nextRatio * _maxScroll).clamp(0.0, _maxScroll);
      widget.onScrollChanged(nextScroll);
      setState(() {
        _dragging = true;
        _dragStartDy = event.position.dy;
        _dragStartScroll = nextScroll;
      });
    }
  }

  void _handlePointerMove(
    PointerMoveEvent event,
    double totalHeight,
    BuiMetrics metrics,
  ) {
    if (!_dragging) return;
    final (_, thumbH, trackH) = _computeThumb(totalHeight, metrics);
    final travel = trackH - thumbH;
    if (travel <= 0.0) return;
    final dy = event.position.dy - _dragStartDy;
    final deltaScroll = (dy / travel) * _maxScroll;
    widget.onScrollChanged(
      (_dragStartScroll + deltaScroll).clamp(0.0, _maxScroll),
    );
  }

  void _handlePointerUp([PointerEvent? _]) {
    if (_dragging) {
      setState(() => _dragging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.contentExtent <= widget.viewportExtent + 0.5) {
      return const SizedBox.shrink();
    }

    final metrics = BuiScope.metricsOf(context);
    final theme = BuiScope.themeOf(context);
    final animationsEnabled = BuiScope.animationsEnabledOf(context);
    final expanded = _hovered || _dragging;
    final targetWidth = (expanded ? 9.0 : 5.0) * metrics.scale;
    final zoneWidth = BuiViewScrollbar.hitZoneWidth(metrics);

    return Positioned(
      top: 0,
      right: 0,
      bottom: 0,
      width: zoneWidth,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final totalH = constraints.maxHeight;
          return MouseRegion(
            onEnter: (PointerEnterEvent _) => setState(() => _hovered = true),
            onExit: (PointerExitEvent _) => setState(() => _hovered = false),
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (PointerDownEvent e) =>
                  _handlePointerDown(e, totalH, metrics),
              onPointerMove: (PointerMoveEvent e) =>
                  _handlePointerMove(e, totalH, metrics),
              onPointerUp: _handlePointerUp,
              onPointerCancel: _handlePointerUp,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: targetWidth),
                duration: animationsEnabled
                    ? const Duration(milliseconds: 120)
                    : Duration.zero,
                curve: Curves.easeOutCubic,
                builder: (BuildContext context, double animatedWidth, _) {
                  final (thumbTop, thumbH, _) = _computeThumb(totalH, metrics);
                  return CustomPaint(
                    size: Size(zoneWidth, totalH),
                    painter: _BuiViewScrollbarPainter(
                      theme: theme,
                      metrics: metrics,
                      thumbTop: thumbTop,
                      thumbHeight: thumbH,
                      thumbWidth: animatedWidth,
                      topInset: widget.topInset,
                      bottomInset: widget.bottomInset,
                      expanded: expanded,
                      dragging: _dragging,
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BuiViewScrollbarPainter extends CustomPainter {
  const _BuiViewScrollbarPainter({
    required this.theme,
    required this.metrics,
    required this.thumbTop,
    required this.thumbHeight,
    required this.thumbWidth,
    required this.topInset,
    required this.bottomInset,
    required this.expanded,
    required this.dragging,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final double thumbTop;
  final double thumbHeight;
  final double thumbWidth;
  final double topInset;
  final double bottomInset;
  final bool expanded;
  final bool dragging;

  @override
  void paint(Canvas canvas, Size size) {
    if (thumbHeight <= 0.0 || size.height <= 0.0) return;

    final rightMargin = math.max(2.0, 2.0 * metrics.scale);
    final left = size.width - rightMargin - thumbWidth;

    if (expanded && theme.scroll.inner.a > 0) {
      final trackRect = Rect.fromLTWH(
        left,
        topInset,
        thumbWidth,
        math.max(0.0, size.height - topInset - bottomInset),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(trackRect, Radius.circular(thumbWidth * 0.5)),
        Paint()..color = theme.scroll.inner.withValues(alpha: 0.45),
      );
    }

    final baseItem = theme.scroll.item;
    final thumbColor = dragging
        ? Color.lerp(baseItem, theme.textHi, 0.25)!
        : (expanded ? Color.lerp(baseItem, theme.textHi, 0.12)! : baseItem);

    final thumbRect = Rect.fromLTWH(left, thumbTop, thumbWidth, thumbHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(thumbRect, Radius.circular(thumbWidth * 0.5)),
      Paint()..color = thumbColor,
    );
  }

  @override
  bool shouldRepaint(_BuiViewScrollbarPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.thumbTop != thumbTop ||
      oldDelegate.thumbHeight != thumbHeight ||
      oldDelegate.thumbWidth != thumbWidth ||
      oldDelegate.expanded != expanded ||
      oldDelegate.dragging != dragging;
}

/// Shared inline `EditableText` rename box used across `BuiListView`,
/// `BuiTreeView`, and `BuiNodeEditor` unlinked socket editing (`kit_views.c`).
///
/// Automatically brackets its lifetime with [BuiScopeController.beginInlineEdit]
/// and [BuiScopeController.endInlineEdit] so hover shortcuts never steal keys.
class BuiInlineRenameField extends StatefulWidget {
  const BuiInlineRenameField({
    super.key,
    required this.initialText,
    required this.onCommit,
    required this.onCancel,
    this.fontSizeOverride,
    this.textAlign = TextAlign.left,
  });

  final String initialText;
  final ValueChanged<String> onCommit;
  final VoidCallback onCancel;
  final double? fontSizeOverride;
  final TextAlign textAlign;

  @override
  State<BuiInlineRenameField> createState() => _BuiInlineRenameFieldState();
}

class _BuiInlineRenameFieldState extends State<BuiInlineRenameField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  BuiScopeController? _scope;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initialText.length,
    );
    _focusNode = FocusNode(onKeyEvent: _handleKeyEvent);
    _focusNode.addListener(_handleFocusChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_finished) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scope == null) {
      _scope = BuiScope.read(context);
      _scope!.beginInlineEdit();
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    _scope?.endInlineEdit();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus && !_finished) {
      _commit();
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _cancel();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _commit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _commit() {
    if (_finished) return;
    _finished = true;
    widget.onCommit(_controller.text);
  }

  void _cancel() {
    if (_finished) return;
    _finished = true;
    widget.onCancel();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final textStyle = BuiTypography.style(
      metrics: metrics,
      color: theme.textfield.textSelected,
      fontSizeOverride: widget.fontSizeOverride,
    );

    return CustomPaint(
      painter: _BuiInlineFieldBoxPainter(theme: theme, metrics: metrics),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: metrics.padX * 0.6),
        child: Center(
          child: EditableText(
            controller: _controller,
            focusNode: _focusNode,
            style: textStyle,
            cursorColor: theme.cursor,
            backgroundCursorColor: theme.textfield.innerSelected,
            selectionColor: theme.selection,
            textAlign: widget.textAlign,
            maxLines: 1,
            onSubmitted: (_) => _commit(),
          ),
        ),
      ),
    );
  }
}

class _BuiInlineFieldBoxPainter extends CustomPainter {
  const _BuiInlineFieldBoxPainter({required this.theme, required this.metrics});

  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      Offset.zero & size,
      wcol: theme.textfield,
      theme: theme,
      metrics: metrics,
      state: BuiWidgetState.selected | BuiWidgetState.suppressBottomEmboss,
      corners: BuiCorners.all,
    );
  }

  @override
  bool shouldRepaint(_BuiInlineFieldBoxPainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.metrics != metrics;
}

/// Shared row background painter matching `bk_widget_list_itembut` (`kit_draw.c`).
abstract final class BuiRowItemPainter {
  static Color paintRowHighlight(
    Canvas canvas,
    Rect rowRect, {
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required bool selected,
    required bool hovered,
    required bool enabled,
  }) {
    final rad = theme.listItem.roundness * metrics.unit;
    if (selected) {
      var fill = theme.listItem.innerSelected;
      if (hovered && enabled) {
        fill = Color.lerp(fill, theme.listItem.textSelected, 0.14)!;
      }
      if (!enabled) {
        fill = fill.withValues(alpha: fill.a * 0.5);
      }
      canvas.drawRRect(
        BuiCorners.toRRect(rowRect, BuiCorners.all, rad),
        Paint()..color = fill,
      );
      final textCol = theme.listItem.textSelected;
      return enabled ? textCol : textCol.withValues(alpha: textCol.a * 0.5);
    }

    if (hovered && enabled) {
      final hoverFill = Color.lerp(
        theme.listItem.inner,
        theme.listItem.text,
        0.20,
      )!.withValues(alpha: 20.0 / 255.0);
      canvas.drawRRect(
        BuiCorners.toRRect(rowRect, BuiCorners.all, rad),
        Paint()..color = hoverFill,
      );
    }

    final textCol = theme.listItem.text;
    return enabled ? textCol : textCol.withValues(alpha: textCol.a * 0.5);
  }
}
