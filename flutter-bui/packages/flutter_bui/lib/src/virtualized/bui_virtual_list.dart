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
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../theme/bui_theme_data.dart';
import 'bui_fenwick_height_index.dart';

/// Imperative scroll & anchor controller for [BuiVirtualList].
class BuiVirtualListController extends ChangeNotifier {
  _BuiVirtualListState? _state;

  bool get isAttached => _state != null;
  double get scrollOffset => _state?._scrollOffset ?? 0.0;
  double get maxScrollExtent => _state?._maxScrollExtent ?? 0.0;
  double get viewportExtent => _state?._viewportHeight ?? 0.0;
  bool get isAtBottom => _state?._isNearBottom ?? true;
  (int index, double offsetWithinItem) get anchor =>
      (_state?._anchorIndex ?? 0, _state?._anchorPixelOffset ?? 0.0);

  void jumpTo(double pixelOffset) {
    _state?._jumpToOffset(pixelOffset, userInitiated: false);
  }

  void jumpToIndex(int index, {double alignment = 0.0}) {
    _state?._jumpToIndex(index, alignment: alignment);
  }

  void jumpToBottom() {
    _state?._jumpToBottom();
  }

  void _attach(_BuiVirtualListState state) {
    _state = state;
  }

  void _detach(_BuiVirtualListState state) {
    if (identical(_state, state)) {
      _state = null;
    }
  }

  void _notifyStateChanged() {
    notifyListeners();
  }
}

/// 10,000,000+ row variable-height virtualized list powered by
/// [BuiFenwickHeightIndex] (`blenderui-vlist` parity).
///
/// Features:
/// - `O(log N)` Fenwick-tree offset lookup and `O(visibleItems)` DOM/element
///   footprint per frame.
/// - Automatic post-layout child height measurement preserving exact
///   item-anchored scroll `(anchorIndex, anchorPixelOffset)` with zero visual
///   jumping when heights update dynamically.
/// - Optional `stickyBottom` mode for live logs and streaming chat transcripts.
/// - Grabbable Blender View2D scrollbar with `minThumb = 24px`.
class BuiVirtualList extends StatefulWidget {
  const BuiVirtualList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.estimatedItemHeight = 28.0,
    this.itemHeightEstimate,
    this.overscanPixels = 160.0,
    this.stickyBottom = false,
    this.padding = EdgeInsets.zero,
    this.semanticLabel,
    this.onScrollChanged,
    this.onAtBottomChanged,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final BuiVirtualListController? controller;
  final double estimatedItemHeight;
  final double Function(int index)? itemHeightEstimate;
  final double overscanPixels;
  final bool stickyBottom;
  final EdgeInsets padding;
  final String? semanticLabel;
  final ValueChanged<double>? onScrollChanged;
  final ValueChanged<bool>? onAtBottomChanged;

  @override
  State<BuiVirtualList> createState() => _BuiVirtualListState();
}

class _BuiVirtualListState extends State<BuiVirtualList>
    with SingleTickerProviderStateMixin {
  late BuiFenwickHeightIndex _fenwick;
  double _scrollOffset = 0.0;
  double _viewportHeight = 0.0;

  // Item-anchored scroll state `(anchorIndex, anchorPixelOffset)`
  int _anchorIndex = 0;
  double _anchorPixelOffset = 0.0;
  bool _pinnedToBottom = false;

  // Batched post-layout height updates
  final Map<int, double> _pendingMeasuredHeights = <int, double>{};
  bool _measureFlushScheduled = false;

  // Kinetic touch/drag fling ticker
  Ticker? _ballisticTicker;
  Simulation? _ballisticSim;

  // Scrollbar drag state
  bool _scrollbarHovered = false;
  bool _scrollbarDragging = false;
  double _scrollbarDragStartY = 0.0;
  double _scrollbarDragStartOffset = 0.0;

  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiVirtualList');

  static const double _bottomSnapTolerance = 18.0;

  @override
  void initState() {
    super.initState();
    _fenwick = BuiFenwickHeightIndex(
      itemCount: widget.itemCount,
      defaultHeight: widget.estimatedItemHeight,
    );
    _pinnedToBottom = widget.stickyBottom;
    widget.controller?._attach(this);
  }

  bool _animationsEnabled = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animationsEnabled = BuiScope.animationsEnabledOf(context);
  }

  @override
  void didUpdateWidget(BuiVirtualList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
    }

    if ((widget.estimatedItemHeight - oldWidget.estimatedItemHeight).abs() >
        0.5) {
      _fenwick.reset(
        itemCount: widget.itemCount,
        defaultHeight: widget.estimatedItemHeight,
      );
    } else if (widget.itemCount != oldWidget.itemCount) {
      _fenwick.setItemCount(widget.itemCount);
    }

    if (widget.stickyBottom && _pinnedToBottom && _viewportHeight > 0) {
      _scrollOffset = _maxScrollExtent;
      _syncAnchorFromOffset();
    } else {
      _restoreOffsetFromAnchor();
    }
  }

  @override
  void dispose() {
    _stopBallistic();
    _ballisticTicker?.dispose();
    widget.controller?._detach(this);
    _focusNode.dispose();
    super.dispose();
  }

  double get _totalContentHeight =>
      _fenwick.totalHeight + widget.padding.vertical;

  double get _maxScrollExtent =>
      math.max(0.0, _totalContentHeight - _viewportHeight);

  bool get _isNearBottom =>
      (_maxScrollExtent - _scrollOffset) <= _bottomSnapTolerance;

  void _syncAnchorFromOffset() {
    if (widget.itemCount <= 0) {
      _anchorIndex = 0;
      _anchorPixelOffset = 0.0;
      return;
    }
    final contentY = math.max(0.0, _scrollOffset - widget.padding.top);
    final located = _fenwick.locateOffset(contentY);
    _anchorIndex = located.$1;
    _anchorPixelOffset = located.$2;
  }

  void _restoreOffsetFromAnchor() {
    if (widget.itemCount <= 0) {
      _scrollOffset = 0.0;
      _anchorIndex = 0;
      _anchorPixelOffset = 0.0;
      return;
    }
    _anchorIndex = _anchorIndex.clamp(0, widget.itemCount - 1);
    final restored =
        widget.padding.top +
        _fenwick.offsetOf(_anchorIndex) +
        _anchorPixelOffset;
    _scrollOffset = restored.clamp(0.0, _maxScrollExtent);
  }

  void _jumpToOffset(double target, {required bool userInitiated}) {
    _stopBallistic();
    final wasAtBottom = _isNearBottom;
    final clamped = target.isFinite ? target.clamp(0.0, _maxScrollExtent) : 0.0;
    setState(() {
      _scrollOffset = clamped;
      _syncAnchorFromOffset();
      if (userInitiated && widget.stickyBottom) {
        _pinnedToBottom = _isNearBottom;
      }
    });
    _notifyScrollListeners(wasAtBottom: wasAtBottom);
  }

  void _jumpToIndex(int index, {double alignment = 0.0}) {
    if (widget.itemCount <= 0) return;
    _stopBallistic();
    final wasAtBottom = _isNearBottom;
    final clampedIdx = index.clamp(0, widget.itemCount - 1);
    final itemTop = widget.padding.top + _fenwick.offsetOf(clampedIdx);
    final itemH = _fenwick.heightOf(clampedIdx);
    final aligned =
        itemTop -
        alignment.clamp(0.0, 1.0) * math.max(0.0, _viewportHeight - itemH);
    setState(() {
      _scrollOffset = aligned.clamp(0.0, _maxScrollExtent);
      _anchorIndex = clampedIdx;
      _anchorPixelOffset = 0.0;
      if (widget.stickyBottom) {
        _pinnedToBottom = _isNearBottom;
      }
    });
    _notifyScrollListeners(wasAtBottom: wasAtBottom);
  }

  void _jumpToBottom() {
    _stopBallistic();
    final wasAtBottom = _isNearBottom;
    setState(() {
      _pinnedToBottom = true;
      _scrollOffset = _maxScrollExtent;
      _syncAnchorFromOffset();
    });
    _notifyScrollListeners(wasAtBottom: wasAtBottom);
  }

  void _notifyScrollListeners({required bool wasAtBottom}) {
    widget.onScrollChanged?.call(_scrollOffset);
    final nowAtBottom = _isNearBottom;
    if (nowAtBottom != wasAtBottom) {
      widget.onAtBottomChanged?.call(nowAtBottom);
    }
    widget.controller?._notifyStateChanged();
  }

  void _recordMeasuredHeight(int index, double height) {
    if (index < 0 || index >= widget.itemCount || height <= 0) return;
    final current = _fenwick.heightOf(index);
    if ((current - height).abs() < 0.25) return;
    _pendingMeasuredHeights[index] = height;
    if (!_measureFlushScheduled) {
      _measureFlushScheduled = true;
      SchedulerBinding.instance.addPostFrameCallback(_flushMeasuredHeights);
    }
  }

  void _flushMeasuredHeights(Duration _) {
    _measureFlushScheduled = false;
    if (!mounted || _pendingMeasuredHeights.isEmpty) return;

    var anyChanged = false;
    for (final entry in _pendingMeasuredHeights.entries) {
      if (_fenwick.setHeight(entry.key, entry.value)) {
        anyChanged = true;
      }
    }
    _pendingMeasuredHeights.clear();
    if (!anyChanged) return;

    final wasAtBottom = _isNearBottom;
    setState(() {
      if (widget.stickyBottom && _pinnedToBottom) {
        _scrollOffset = _maxScrollExtent;
        _syncAnchorFromOffset();
      } else {
        // Preserve exact `(anchorIndex, anchorPixelOffset)` across dynamic height updates!
        _restoreOffsetFromAnchor();
      }
    });
    _notifyScrollListeners(wasAtBottom: wasAtBottom);
  }

  void _startBallistic(double velocityPixelsPerSecond) {
    _stopBallistic();
    if (!_animationsEnabled) return;
    if (velocityPixelsPerSecond.abs() < 40.0) return;

    _ballisticSim = ClampingScrollSimulation(
      position: _scrollOffset,
      velocity: velocityPixelsPerSecond,
    );
    _ballisticTicker ??= createTicker(_onBallisticTick);
    _ballisticTicker!.start();
  }

  void _onBallisticTick(Duration elapsed) {
    final sim = _ballisticSim;
    if (sim == null) {
      _stopBallistic();
      return;
    }
    final t = elapsed.inMicroseconds / 1e6;
    final nextPos = sim.x(t).clamp(0.0, _maxScrollExtent);
    final wasAtBottom = _isNearBottom;
    setState(() {
      _scrollOffset = nextPos;
      _syncAnchorFromOffset();
      if (widget.stickyBottom) {
        _pinnedToBottom = _isNearBottom;
      }
    });
    _notifyScrollListeners(wasAtBottom: wasAtBottom);

    if (sim.isDone(t) || nextPos <= 0.0 || nextPos >= _maxScrollExtent) {
      _stopBallistic();
    }
  }

  void _stopBallistic() {
    _ballisticSim = null;
    if (_ballisticTicker != null && _ballisticTicker!.isActive) {
      _ballisticTicker!.stop();
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (BuiScope.read(context).activeInlineEditorCount > 0) {
      return KeyEventResult.ignored;
    }
    final step = widget.estimatedItemHeight;
    final page = math.max(step * 4.0, _viewportHeight * 0.85);
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _jumpToOffset(_scrollOffset + step, userInitiated: true);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowUp:
        _jumpToOffset(_scrollOffset - step, userInitiated: true);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.pageDown:
        _jumpToOffset(_scrollOffset + page, userInitiated: true);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.pageUp:
        _jumpToOffset(_scrollOffset - page, userInitiated: true);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.home:
        _jumpToOffset(0.0, userInitiated: true);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.end:
        _jumpToBottom();
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    return Semantics(
      container: true,
      label: widget.semanticLabel ?? 'Virtualized List',
      child: Focus(
        focusNode: _focusNode,
        onKeyEvent: _handleKeyEvent,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final nextViewportH = constraints.hasBoundedHeight
                ? constraints.maxHeight
                : 320.0;
            if ((nextViewportH - _viewportHeight).abs() > 0.5) {
              final firstLayout = _viewportHeight == 0.0;
              _viewportHeight = nextViewportH;
              if (widget.stickyBottom && (_pinnedToBottom || firstLayout)) {
                _scrollOffset = _maxScrollExtent;
                _syncAnchorFromOffset();
              } else {
                _scrollOffset = _scrollOffset.clamp(0.0, _maxScrollExtent);
              }
            }

            final visibleChildren = <Widget>[];
            if (widget.itemCount > 0 && _viewportHeight > 0) {
              final queryStart = math.max(
                0.0,
                _scrollOffset - widget.padding.top - widget.overscanPixels,
              );
              final queryEnd = math.max(
                0.0,
                _scrollOffset -
                    widget.padding.top +
                    _viewportHeight +
                    widget.overscanPixels,
              );
              final firstIdx = _fenwick.locateOffset(queryStart).$1;
              final lastIdx = _fenwick.locateOffset(queryEnd).$1;

              // Pre-seed custom estimates only for the ~30 visible items if provided.
              if (widget.itemHeightEstimate != null) {
                for (var i = firstIdx; i <= lastIdx; i++) {
                  if (_fenwick.heightOf(i) == widget.estimatedItemHeight) {
                    _fenwick.setHeight(i, widget.itemHeightEstimate!(i));
                  }
                }
              }

              final scrollbarGap = _maxScrollExtent > 0.5
                  ? (10.0 * metrics.scale).roundToDouble()
                  : 0.0;

              var runningTop =
                  widget.padding.top +
                  _fenwick.offsetOf(firstIdx) -
                  _scrollOffset;
              for (var i = firstIdx; i <= lastIdx; i++) {
                final itemTop = runningTop;
                final h = _fenwick.heightOf(i);
                runningTop += h;

                visibleChildren.add(
                  Positioned(
                    key: ValueKey<int>(i),
                    left: widget.padding.left,
                    right: widget.padding.right + scrollbarGap,
                    top: itemTop,
                    child: _MeasuredChild(
                      index: i,
                      onHeightMeasured: _recordMeasuredHeight,
                      child: widget.itemBuilder(context, i),
                    ),
                  ),
                );
              }
            }

            return Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) {
                _stopBallistic();
              },
              onPointerSignal: (PointerSignalEvent event) {
                if (event is PointerScrollEvent && event.scrollDelta.dy != 0) {
                  GestureBinding.instance.pointerSignalResolver.register(
                    event,
                    (PointerSignalEvent resolved) {
                      final scrollEv = resolved as PointerScrollEvent;
                      _jumpToOffset(
                        _scrollOffset + scrollEv.scrollDelta.dy,
                        userInitiated: true,
                      );
                    },
                  );
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapDown: (_) => _focusNode.requestFocus(),
                onVerticalDragUpdate: (DragUpdateDetails details) {
                  _jumpToOffset(
                    _scrollOffset - details.delta.dy,
                    userInitiated: true,
                  );
                },
                onVerticalDragEnd: (DragEndDetails details) {
                  _startBallistic(-details.velocity.pixelsPerSecond.dy);
                },
                child: ClipRect(
                  child: SizedBox(
                    width: constraints.maxWidth,
                    height: _viewportHeight,
                    child: Stack(
                      clipBehavior: Clip.hardEdge,
                      children: <Widget>[
                        ...visibleChildren,
                        if (_maxScrollExtent > 0.5)
                          Positioned(
                            top: 2.0,
                            bottom: 2.0,
                            right: 2.0,
                            width: (7.0 * metrics.scale).roundToDouble(),
                            child: _buildView2dScrollbar(theme, metrics),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildView2dScrollbar(BuiThemeData theme, BuiMetrics metrics) {
    final trackH = math.max(1.0, _viewportHeight - 4.0);
    final totalH = math.max(_viewportHeight, _totalContentHeight);
    final minThumb = math.min(24.0 * metrics.scale, trackH * 0.5);
    final thumbH = math.max(minThumb, trackH * (_viewportHeight / totalH));
    final availTrack = math.max(1.0, trackH - thumbH);
    final maxScroll = _maxScrollExtent;
    final frac = maxScroll > 0
        ? (_scrollOffset / maxScroll).clamp(0.0, 1.0)
        : 0.0;
    final thumbTop = availTrack * frac;

    return Semantics(
      slider: true,
      label: 'Vertical Scrollbar',
      child: MouseRegion(
        onEnter: (_) => setState(() => _scrollbarHovered = true),
        onExit: (_) => setState(() => _scrollbarHovered = false),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (PointerDownEvent ev) {
            final y = ev.localPosition.dy;
            if (y < thumbTop || y > thumbTop + thumbH) {
              final jumpFrac = ((y - thumbH * 0.5) / availTrack).clamp(
                0.0,
                1.0,
              );
              _jumpToOffset(jumpFrac * maxScroll, userInitiated: true);
            }
            setState(() {
              _scrollbarDragging = true;
              _scrollbarDragStartY = y;
              _scrollbarDragStartOffset = _scrollOffset;
            });
          },
          onPointerMove: (PointerMoveEvent ev) {
            if (!_scrollbarDragging) return;
            final dy = ev.localPosition.dy - _scrollbarDragStartY;
            final target =
                _scrollbarDragStartOffset + (dy / availTrack) * maxScroll;
            _jumpToOffset(target, userInitiated: true);
          },
          onPointerUp: (_) => setState(() => _scrollbarDragging = false),
          onPointerCancel: (_) => setState(() => _scrollbarDragging = false),
          child: CustomPaint(
            painter: _VirtualScrollbarPainter(
              thumbTop: thumbTop,
              thumbHeight: thumbH,
              active: _scrollbarHovered || _scrollbarDragging,
              theme: theme,
            ),
          ),
        ),
      ),
    );
  }
}

class _MeasuredChild extends SingleChildRenderObjectWidget {
  const _MeasuredChild({
    required this.index,
    required this.onHeightMeasured,
    required super.child,
  });

  final int index;
  final void Function(int index, double height) onHeightMeasured;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderMeasuredChild(
      index: index,
      onHeightMeasured: onHeightMeasured,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderMeasuredChild renderObject,
  ) {
    renderObject
      ..index = index
      ..onHeightMeasured = onHeightMeasured;
  }
}

class _RenderMeasuredChild extends RenderProxyBox {
  _RenderMeasuredChild({required this.index, required this.onHeightMeasured});

  int index;
  void Function(int index, double height) onHeightMeasured;
  double _lastReportedHeight = -1.0;

  @override
  void performLayout() {
    super.performLayout();
    final h = size.height;
    if ((h - _lastReportedHeight).abs() > 0.25) {
      _lastReportedHeight = h;
      onHeightMeasured(index, h);
    }
  }
}

class _VirtualScrollbarPainter extends CustomPainter {
  const _VirtualScrollbarPainter({
    required this.thumbTop,
    required this.thumbHeight,
    required this.active,
    required this.theme,
  });

  final double thumbTop;
  final double thumbHeight;
  final bool active;
  final BuiThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final rad = Radius.circular(size.width * 0.5);
    if (active && theme.scroll.inner.a > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, rad),
        Paint()..color = theme.scroll.inner,
      );
    }
    final thumbRect = Rect.fromLTWH(0, thumbTop, size.width, thumbHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(thumbRect, rad),
      Paint()..color = active ? theme.scroll.innerSelected : theme.scroll.item,
    );
  }

  @override
  bool shouldRepaint(_VirtualScrollbarPainter oldDelegate) =>
      oldDelegate.thumbTop != thumbTop ||
      oldDelegate.thumbHeight != thumbHeight ||
      oldDelegate.active != active ||
      oldDelegate.theme != theme;
}
