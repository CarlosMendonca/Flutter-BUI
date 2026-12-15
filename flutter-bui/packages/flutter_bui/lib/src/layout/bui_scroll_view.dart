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

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../theme/bui_theme_data.dart';

/// Scrollable viewport with Blender's custom View2D overlay scrollbar
/// (`UI_view2d_scrollers_draw` / `bk_cls_scroll` in `kit_widgets.c`).
///
/// Features:
/// - Suppresses default platform scrollbars.
/// - Renders a `theme.scroll` pill thumb (`5px * scale` wide when idle),
///   smoothly expanding to `9px * scale` when the pointer is within
///   `14px * scale` of the scrollbar track or while dragging the thumb.
/// - Supports direct thumb dragging and track click page-jumping.
/// - Falls back to `rows * metrics.unitDouble` when [height] is omitted and
///   incoming scroll-axis constraints are unbounded.
class BuiScrollView extends StatefulWidget {
  const BuiScrollView({
    super.key,
    required this.child,
    this.height,
    this.rows = 8.0,
    this.horizontal = false,
    this.controller,
    this.padding,
    this.physics,
  });

  final Widget child;

  /// Explicit viewport extent along the scroll axis (height when vertical,
  /// width when [horizontal] is `true`), or cross-axis height when [horizontal]
  /// is `true` and width is bounded.
  final double? height;

  /// Fallback row count (`rows * metrics.unitDouble`) used when [height] is
  /// `null` and constraints along the scroll axis are unbounded.
  final double rows;

  /// Scrolls horizontally when `true`, vertically when `false`.
  final bool horizontal;

  /// Optional external [ScrollController].
  final ScrollController? controller;

  /// Optional inner content padding.
  final EdgeInsetsGeometry? padding;

  /// Optional scroll physics (defaults to [ClampingScrollPhysics]).
  final ScrollPhysics? physics;

  @override
  State<BuiScrollView> createState() => _BuiScrollViewState();
}

class _BuiScrollViewState extends State<BuiScrollView>
    with SingleTickerProviderStateMixin {
  ScrollController? _ownedController;
  late final AnimationController _expandController;
  late final Animation<double> _expandAnimation;

  double _minExtent = 0.0;
  double _maxExtent = 0.0;
  double _pixels = 0.0;
  double _viewport = 0.0;

  Offset? _pointerLocalPos;
  bool _nearTrack = false;
  bool _hoveringThumb = false;
  bool _draggingThumb = false;
  double _dragStartPointerMain = 0.0;
  double _dragStartPixels = 0.0;

  ScrollController get _effectiveController =>
      widget.controller ?? (_ownedController ??= ScrollController());

  bool get _hasScrollRange =>
      _viewport > 0.0 && (_maxExtent - _minExtent) > 0.5;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _expandAnimation = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeOutCubic,
    );
    _effectiveController.addListener(_syncFromController);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncFromController();
      }
    });
  }

  @override
  void didUpdateWidget(BuiScrollView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_syncFromController);
      if (oldWidget.controller == null && widget.controller != null) {
        _ownedController?.removeListener(_syncFromController);
        _ownedController?.dispose();
        _ownedController = null;
      }
      _effectiveController.addListener(_syncFromController);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _syncFromController();
        }
      });
    }
  }

  bool _animationsEnabled = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animationsEnabled = BuiScope.animationsEnabledOf(context);
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_syncFromController);
    _ownedController?.removeListener(_syncFromController);
    _ownedController?.dispose();
    _expandController.dispose();
    super.dispose();
  }

  void _syncFromController() {
    final ctrl = _effectiveController;
    if (!ctrl.hasClients) return;
    final pos = ctrl.positions.first;
    if (!pos.hasContentDimensions || !pos.hasViewportDimension) return;
    _updateMetrics(
      minExtent: pos.minScrollExtent,
      maxExtent: pos.maxScrollExtent,
      pixels: pos.pixels,
      viewport: pos.viewportDimension,
    );
  }

  void _updateMetrics({
    required double minExtent,
    required double maxExtent,
    required double pixels,
    required double viewport,
  }) {
    final safeMin = minExtent.isFinite ? minExtent : 0.0;
    final safeMax = maxExtent.isFinite ? math.max(safeMin, maxExtent) : safeMin;
    final safePixels = pixels.isFinite
        ? pixels.clamp(safeMin, safeMax)
        : safeMin;
    final safeViewport = viewport.isFinite ? math.max(0.0, viewport) : 0.0;

    if ((_minExtent - safeMin).abs() < 0.05 &&
        (_maxExtent - safeMax).abs() < 0.05 &&
        (_pixels - safePixels).abs() < 0.05 &&
        (_viewport - safeViewport).abs() < 0.05) {
      return;
    }

    setState(() {
      _minExtent = safeMin;
      _maxExtent = safeMax;
      _pixels = safePixels;
      _viewport = safeViewport;
    });
    _recomputePointerProximity();
  }

  _ScrollbarGeometry? _computeGeometry(Size size, BuiMetrics metrics) {
    if (!_hasScrollRange || size.width <= 0 || size.height <= 0) {
      return null;
    }

    final scale = metrics.scale;
    final edgeMargin = (2.0 * scale).roundToDouble();
    final idleThickness = 5.0 * scale;
    final expandedThickness = 9.0 * scale;
    final currentThickness =
        idleThickness +
        (expandedThickness - idleThickness) * _expandAnimation.value;

    final mainExtent = widget.horizontal ? size.width : size.height;
    final trackLen = math.max(0.0, mainExtent - edgeMargin * 2.0);
    if (trackLen <= 4.0) return null;

    final scrollRange = _maxExtent - _minExtent;
    final minThumbLen = math.min(trackLen, 18.0 * scale);
    final rawThumbLen = trackLen * (_viewport / (_viewport + scrollRange));
    final thumbLen = rawThumbLen.clamp(minThumbLen, trackLen);
    final scrollableTrack = math.max(0.0, trackLen - thumbLen);
    final fraction = scrollRange > 0
        ? ((_pixels - _minExtent) / scrollRange).clamp(0.0, 1.0)
        : 0.0;
    final thumbStart = edgeMargin + fraction * scrollableTrack;

    if (widget.horizontal) {
      final top = size.height - edgeMargin - currentThickness;
      final maxTop = size.height - edgeMargin - expandedThickness;
      return _ScrollbarGeometry(
        trackRect: Rect.fromLTWH(edgeMargin, top, trackLen, currentThickness),
        expandedTrackRect: Rect.fromLTWH(
          edgeMargin,
          maxTop,
          trackLen,
          expandedThickness,
        ),
        thumbRect: Rect.fromLTWH(thumbStart, top, thumbLen, currentThickness),
        expandedThumbRect: Rect.fromLTWH(
          thumbStart,
          maxTop,
          thumbLen,
          expandedThickness,
        ),
        trackLen: trackLen,
        thumbLen: thumbLen,
        thumbStart: thumbStart,
        edgeMargin: edgeMargin,
        thickness: currentThickness,
      );
    } else {
      final left = size.width - edgeMargin - currentThickness;
      final maxLeft = size.width - edgeMargin - expandedThickness;
      return _ScrollbarGeometry(
        trackRect: Rect.fromLTWH(left, edgeMargin, currentThickness, trackLen),
        expandedTrackRect: Rect.fromLTWH(
          maxLeft,
          edgeMargin,
          expandedThickness,
          trackLen,
        ),
        thumbRect: Rect.fromLTWH(left, thumbStart, currentThickness, thumbLen),
        expandedThumbRect: Rect.fromLTWH(
          maxLeft,
          thumbStart,
          expandedThickness,
          thumbLen,
        ),
        trackLen: trackLen,
        thumbLen: thumbLen,
        thumbStart: thumbStart,
        edgeMargin: edgeMargin,
        thickness: currentThickness,
      );
    }
  }

  void _setTargetExpanded(bool expanded) {
    if (!mounted) return;
    final animationsEnabled = BuiScope.animationsEnabledOf(context);
    final target = expanded ? 1.0 : 0.0;
    if (!animationsEnabled) {
      if (_expandController.value != target) {
        _expandController.value = target;
      }
      return;
    }
    if (expanded) {
      unawaited(_expandController.forward());
    } else {
      unawaited(_expandController.reverse());
    }
  }

  void _recomputePointerProximity() {
    if (!mounted) return;
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return;

    final metrics = BuiScope.metricsOf(context);
    final geom = _computeGeometry(ro.size, metrics);
    final pos = _pointerLocalPos;

    if (geom == null || pos == null) {
      final nextExpanded = _draggingThumb;
      if (_nearTrack || _hoveringThumb) {
        setState(() {
          _nearTrack = false;
          _hoveringThumb = false;
        });
      }
      _setTargetExpanded(nextExpanded);
      return;
    }

    final proximityRadius = 14.0 * metrics.scale;
    final distanceToTrack = _distanceToRect(pos, geom.expandedTrackRect);
    final isNear = distanceToTrack <= proximityRadius;
    final isOverThumb = geom.expandedThumbRect
        .inflate(2.0 * metrics.scale)
        .contains(pos);

    if (isNear != _nearTrack || isOverThumb != _hoveringThumb) {
      setState(() {
        _nearTrack = isNear;
        _hoveringThumb = isOverThumb;
      });
    }
    _setTargetExpanded(isNear || _draggingThumb);
  }

  static double _distanceToRect(Offset p, Rect r) {
    final dx = p.dx < r.left
        ? r.left - p.dx
        : (p.dx > r.right ? p.dx - r.right : 0.0);
    final dy = p.dy < r.top
        ? r.top - p.dy
        : (p.dy > r.bottom ? p.dy - r.bottom : 0.0);
    return math.sqrt(dx * dx + dy * dy);
  }

  void _handleTrackPointerDown(
    PointerDownEvent event,
    Size viewportSize,
    BuiMetrics metrics,
  ) {
    if (event.buttons != kPrimaryButton) return;
    final ctrl = _effectiveController;
    if (!ctrl.hasClients) return;
    final geom = _computeGeometry(viewportSize, metrics);
    if (geom == null) return;

    final ro = context.findRenderObject() as RenderBox?;
    final localInViewport = ro != null
        ? ro.globalToLocal(event.position)
        : event.localPosition;
    final mainCoord = widget.horizontal
        ? localInViewport.dx
        : localInViewport.dy;

    final hitThumb =
        localInViewport.dx >= geom.expandedThumbRect.left - 4.0 &&
        localInViewport.dx <= geom.expandedThumbRect.right + 4.0 &&
        localInViewport.dy >= geom.expandedThumbRect.top - 4.0 &&
        localInViewport.dy <= geom.expandedThumbRect.bottom + 4.0;

    if (hitThumb) {
      setState(() {
        _draggingThumb = true;
        _dragStartPointerMain = mainCoord;
        _dragStartPixels = ctrl.positions.first.pixels;
      });
      _setTargetExpanded(true);
      return;
    }

    // Track click outside thumb: page jump toward click coordinate!
    final pos = ctrl.positions.first;
    final pageDelta = _viewport * 0.85;
    final targetPixels = mainCoord < geom.thumbStart
        ? (pos.pixels - pageDelta).clamp(_minExtent, _maxExtent)
        : (pos.pixels + pageDelta).clamp(_minExtent, _maxExtent);

    if (_animationsEnabled) {
      unawaited(
        pos.animateTo(
          targetPixels,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      pos.jumpTo(targetPixels);
    }
  }

  void _handleTrackPointerMove(
    PointerMoveEvent event,
    Size viewportSize,
    BuiMetrics metrics,
  ) {
    if (!_draggingThumb) return;
    final ctrl = _effectiveController;
    if (!ctrl.hasClients) return;
    final geom = _computeGeometry(viewportSize, metrics);
    if (geom == null) return;

    final scrollableTrack = geom.trackLen - geom.thumbLen;
    if (scrollableTrack <= 0.5) return;

    final ro = context.findRenderObject() as RenderBox?;
    final localInViewport = ro != null
        ? ro.globalToLocal(event.position)
        : event.localPosition;
    final mainCoord = widget.horizontal
        ? localInViewport.dx
        : localInViewport.dy;
    final deltaMain = mainCoord - _dragStartPointerMain;
    final scrollRange = _maxExtent - _minExtent;
    final deltaPixels = (deltaMain / scrollableTrack) * scrollRange;
    final nextPixels = (_dragStartPixels + deltaPixels).clamp(
      _minExtent,
      _maxExtent,
    );
    ctrl.positions.first.jumpTo(nextPixels);
  }

  void _endThumbDrag() {
    if (!_draggingThumb) return;
    setState(() => _draggingThumb = false);
    _recomputePointerProximity();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final fallbackExtent = (widget.rows * metrics.unitDouble).roundToDouble();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        double? boxWidth;
        double? boxHeight = widget.height;

        if (!widget.horizontal) {
          if (boxHeight == null && !constraints.hasBoundedHeight) {
            boxHeight = fallbackExtent;
          }
        } else {
          if (!constraints.hasBoundedWidth) {
            boxWidth = widget.height ?? fallbackExtent;
            boxHeight = null;
          }
        }

        final noPlatformScrollbarBehavior = ScrollConfiguration.of(
          context,
        ).copyWith(scrollbars: false);

        Widget scrollChild = widget.child;
        if (!widget.horizontal && constraints.hasBoundedWidth) {
          final resolvedPadding =
              widget.padding?.resolve(
                Directionality.maybeOf(context) ?? TextDirection.ltr,
              ) ??
              EdgeInsets.zero;
          final innerWidth = math.max(
            0.0,
            constraints.maxWidth - resolvedPadding.horizontal,
          );
          scrollChild = SizedBox(width: innerWidth, child: scrollChild);
        }

        final scrollable = ScrollConfiguration(
          behavior: noPlatformScrollbarBehavior,
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (ScrollMetricsNotification notification) {
              if (notification.depth == 0 &&
                  notification.metrics.axis ==
                      (widget.horizontal ? Axis.horizontal : Axis.vertical)) {
                final m = notification.metrics;
                _updateMetrics(
                  minExtent: m.minScrollExtent,
                  maxExtent: m.maxScrollExtent,
                  pixels: m.pixels,
                  viewport: m.viewportDimension,
                );
              }
              return false;
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification notification) {
                if (notification.depth == 0 &&
                    notification.metrics.axis ==
                        (widget.horizontal ? Axis.horizontal : Axis.vertical)) {
                  final m = notification.metrics;
                  _updateMetrics(
                    minExtent: m.minScrollExtent,
                    maxExtent: m.maxScrollExtent,
                    pixels: m.pixels,
                    viewport: m.viewportDimension,
                  );
                }
                return false;
              },
              child: SingleChildScrollView(
                controller: _effectiveController,
                scrollDirection: widget.horizontal
                    ? Axis.horizontal
                    : Axis.vertical,
                padding: widget.padding,
                physics: widget.physics ?? const ClampingScrollPhysics(),
                child: scrollChild,
              ),
            ),
          ),
        );

        final hitStripExtent = 14.0 * metrics.scale;

        final viewportStack = MouseRegion(
          onHover: (PointerHoverEvent ev) {
            _pointerLocalPos = ev.localPosition;
            _recomputePointerProximity();
          },
          onExit: (_) {
            _pointerLocalPos = null;
            _recomputePointerProximity();
          },
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints innerConstraints) {
              return Stack(
                fit: StackFit.passthrough,
                children: <Widget>[
                  scrollable,
                  if (_hasScrollRange)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _expandAnimation,
                          builder: (BuildContext context, _) {
                            return CustomPaint(
                              painter: _BuiScrollbarPainter(
                                theme: theme,
                                metrics: metrics,
                                expandFactor: _expandAnimation.value,
                                horizontal: widget.horizontal,
                                minExtent: _minExtent,
                                maxExtent: _maxExtent,
                                pixels: _pixels,
                                viewport: _viewport,
                                hovered: _hoveringThumb,
                                dragging: _draggingThumb,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  if (_hasScrollRange)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      top: widget.horizontal ? null : 0,
                      left: widget.horizontal ? 0 : null,
                      width: widget.horizontal ? null : hitStripExtent,
                      height: widget.horizontal ? hitStripExtent : null,
                      child: Listener(
                        behavior: HitTestBehavior.translucent,
                        onPointerDown: (PointerDownEvent ev) {
                          final ro = context.findRenderObject() as RenderBox?;
                          if (ro != null && ro.hasSize) {
                            _handleTrackPointerDown(ev, ro.size, metrics);
                          }
                        },
                        onPointerMove: (PointerMoveEvent ev) {
                          final ro = context.findRenderObject() as RenderBox?;
                          if (ro != null && ro.hasSize) {
                            _handleTrackPointerMove(ev, ro.size, metrics);
                          }
                        },
                        onPointerUp: (_) => _endThumbDrag(),
                        onPointerCancel: (_) => _endThumbDrag(),
                      ),
                    ),
                ],
              );
            },
          ),
        );

        if (boxWidth != null || boxHeight != null) {
          return SizedBox(
            width: boxWidth,
            height: boxHeight,
            child: viewportStack,
          );
        }
        return viewportStack;
      },
    );
  }
}

class _ScrollbarGeometry {
  const _ScrollbarGeometry({
    required this.trackRect,
    required this.expandedTrackRect,
    required this.thumbRect,
    required this.expandedThumbRect,
    required this.trackLen,
    required this.thumbLen,
    required this.thumbStart,
    required this.edgeMargin,
    required this.thickness,
  });

  final Rect trackRect;
  final Rect expandedTrackRect;
  final Rect thumbRect;
  final Rect expandedThumbRect;
  final double trackLen;
  final double thumbLen;
  final double thumbStart;
  final double edgeMargin;
  final double thickness;
}

class _BuiScrollbarPainter extends CustomPainter {
  const _BuiScrollbarPainter({
    required this.theme,
    required this.metrics,
    required this.expandFactor,
    required this.horizontal,
    required this.minExtent,
    required this.maxExtent,
    required this.pixels,
    required this.viewport,
    required this.hovered,
    required this.dragging,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final double expandFactor;
  final bool horizontal;
  final double minExtent;
  final double maxExtent;
  final double pixels;
  final double viewport;
  final bool hovered;
  final bool dragging;

  @override
  void paint(Canvas canvas, Size size) {
    final scrollRange = maxExtent - minExtent;
    if (viewport <= 0 || scrollRange <= 0.5) return;
    if (size.width <= 0 || size.height <= 0) return;

    final scale = metrics.scale;
    final edgeMargin = (2.0 * scale).roundToDouble();
    final idleThickness = 5.0 * scale;
    final expandedThickness = 9.0 * scale;
    final thickness =
        idleThickness + (expandedThickness - idleThickness) * expandFactor;

    final mainExtent = horizontal ? size.width : size.height;
    final trackLen = math.max(0.0, mainExtent - edgeMargin * 2.0);
    if (trackLen <= 4.0) return;

    final minThumbLen = math.min(trackLen, 18.0 * scale);
    final rawThumbLen = trackLen * (viewport / (viewport + scrollRange));
    final thumbLen = rawThumbLen.clamp(minThumbLen, trackLen);
    final scrollableTrack = math.max(0.0, trackLen - thumbLen);
    final fraction = ((pixels - minExtent) / scrollRange).clamp(0.0, 1.0);
    final thumbStart = edgeMargin + fraction * scrollableTrack;

    final Rect trackRect;
    final Rect thumbRect;
    if (horizontal) {
      final top = size.height - edgeMargin - thickness;
      trackRect = Rect.fromLTWH(edgeMargin, top, trackLen, thickness);
      thumbRect = Rect.fromLTWH(thumbStart, top, thumbLen, thickness);
    } else {
      final left = size.width - edgeMargin - thickness;
      trackRect = Rect.fromLTWH(left, edgeMargin, thickness, trackLen);
      thumbRect = Rect.fromLTWH(left, thumbStart, thickness, thumbLen);
    }

    final wcol = theme.scroll;
    final radius = Radius.circular(wcol.roundness * thickness);

    // Subtle track trough when expanded
    if (expandFactor > 0.02) {
      final trackBase = wcol.inner.a > 0 ? wcol.inner : const Color(0x40181818);
      final trackAlpha = (trackBase.a * expandFactor).clamp(0.0, 1.0);
      if (trackAlpha > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(trackRect, radius),
          Paint()..color = trackBase.withValues(alpha: trackAlpha),
        );
      }
    }

    // Pill thumb fill
    var thumbColor = wcol.item;
    if (dragging) {
      thumbColor = Color.lerp(thumbColor, wcol.innerSelected, 0.35)!;
    } else if (hovered || expandFactor > 0.5) {
      thumbColor = Color.lerp(thumbColor, wcol.innerSelected, 0.18)!;
    }

    final outerThumb = RRect.fromRectAndRadius(thumbRect, radius);
    canvas.drawRRect(outerThumb, Paint()..color = thumbColor);

    if (wcol.outline.a > 0 && thickness >= 4.0) {
      final px = metrics.px;
      final innerRect = thumbRect.deflate(px);
      if (innerRect.width > 0 && innerRect.height > 0) {
        final innerThumb = RRect.fromRectAndRadius(
          innerRect,
          Radius.circular(math.max(0.0, wcol.roundness * thickness - px)),
        );
        canvas.drawDRRect(
          outerThumb,
          innerThumb,
          Paint()
            ..color = wcol.outline.withValues(alpha: wcol.outline.a * 0.75),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BuiScrollbarPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.expandFactor != expandFactor ||
      oldDelegate.horizontal != horizontal ||
      oldDelegate.minExtent != minExtent ||
      oldDelegate.maxExtent != maxExtent ||
      oldDelegate.pixels != pixels ||
      oldDelegate.viewport != viewport ||
      oldDelegate.hovered != hovered ||
      oldDelegate.dragging != dragging;
}
