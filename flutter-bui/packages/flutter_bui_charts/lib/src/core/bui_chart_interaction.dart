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
import 'package:flutter_bui/flutter_bui.dart';

import 'bui_chart_scales.dart';
import 'bui_chart_theme.dart';

/// Drag brush / marquee selection axis mode (`SelectionMode` in `plot/select.rs`).
enum BuiSelectionMode { x, y, xy }

/// Scroll wheel zoom activation mode (`ZoomMode` in `node_graph` & `scene`).
enum BuiZoomMode { off, cooperative, greedy }

/// Visibility rule for in-cell or point value labels (`VisibilityMode`).
enum BuiVisibilityMode { auto, always, never }

/// Tooltip display mode (`TooltipMode` in `plot/tooltip.rs`).
enum BuiTooltipMode { single, multi, hidden }

/// Row sort order (`SortOrder` in `plot/tooltip.rs`).
enum BuiSortOrder { none, ascending, descending }

/// Selected domain range emitted by marquee drag-zoom (`SelectedRange`).
@immutable
class BuiSelectedRange {
  const BuiSelectedRange({required this.x, this.y});

  final (double, double) x;
  final (double, double)? y;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiSelectedRange && other.x == x && other.y == y);

  @override
  int get hashCode => Object.hash(x, y);
}

/// Shared tooltip configuration (`Tooltip` in `addons/bui-charts/src/plot/tooltip.rs`).
@immutable
class BuiTooltipConfig {
  const BuiTooltipConfig({
    this.mode = BuiTooltipMode.single,
    this.sort = BuiSortOrder.none,
    this.hideZeros = false,
    this.maxWidth,
    this.maxHeight,
  });

  const BuiTooltipConfig.single({this.maxWidth, this.maxHeight})
    : mode = BuiTooltipMode.single,
      sort = BuiSortOrder.none,
      hideZeros = false;

  const BuiTooltipConfig.multi({
    this.sort = BuiSortOrder.none,
    this.hideZeros = false,
    this.maxWidth,
    this.maxHeight,
  }) : mode = BuiTooltipMode.multi;

  const BuiTooltipConfig.hidden()
    : mode = BuiTooltipMode.hidden,
      sort = BuiSortOrder.none,
      hideZeros = false,
      maxWidth = null,
      maxHeight = null;

  final BuiTooltipMode mode;
  final BuiSortOrder sort;
  final bool hideZeros;
  final double? maxWidth;
  final double? maxHeight;

  bool get isVisible => mode != BuiTooltipMode.hidden;
}

/// Single row inside a hover tooltip card.
@immutable
class BuiTooltipRow {
  const BuiTooltipRow({
    this.color,
    required this.label,
    required this.value,
    this.numericValue,
    this.highlighted = false,
  });

  final Color? color;
  final String label;
  final String value;
  final double? numericValue;
  final bool highlighted;
}

/// Active tooltip payload anchored at [localAnchor] within [viewportSize].
@immutable
class BuiTooltipPayload {
  const BuiTooltipPayload({
    required this.localAnchor,
    required this.viewportSize,
    required this.title,
    this.accentColor,
    required this.rows,
    this.crosshairX,
    this.crosshairY,
  });

  final Offset localAnchor;
  final Size viewportSize;
  final String title;
  final Color? accentColor;
  final List<BuiTooltipRow> rows;
  final double? crosshairX;
  final double? crosshairY;
}

/// 2D normalized camera pose for `BuiSceneView` (`View` in `derived/scene.rs`).
@immutable
class BuiSceneCameraView {
  const BuiSceneCameraView({
    this.x0 = 0.0,
    this.y0 = 0.0,
    this.sx = 1.0,
    this.sy = 1.0,
  });

  static const double maxZoom = 12.0;
  static const BuiSceneCameraView home = BuiSceneCameraView();

  final double x0;
  final double y0;
  final double sx;
  final double sy;

  bool get isHome =>
      (x0.abs() < 1e-6) &&
      (y0.abs() < 1e-6) &&
      ((sx - 1.0).abs() < 1e-6) &&
      ((sy - 1.0).abs() < 1e-6);

  BuiSceneCameraView _fitted() {
    const least = 1.0 / maxZoom;
    final clampedSx = sx.clamp(least, 1.0);
    final clampedSy = sy.clamp(least, 1.0);
    return BuiSceneCameraView(
      x0: x0.clamp(0.0, 1.0 - clampedSx),
      y0: y0.clamp(0.0, 1.0 - clampedSy),
      sx: clampedSx,
      sy: clampedSy,
    );
  }

  /// Zooms around normalized `(fx, fy)` (`0..1`) by [factor] (`< 1` zooms in).
  BuiSceneCameraView zoomed((double, double) anchorFrac, double factor) {
    const least = 1.0 / maxZoom;
    final nextSx = (sx * factor).clamp(least, 1.0);
    final nextSy = (sy * factor).clamp(least, 1.0);
    return BuiSceneCameraView(
      x0: x0 + anchorFrac.$1 * (sx - nextSx),
      y0: y0 + anchorFrac.$2 * (sy - nextSy),
      sx: nextSx,
      sy: nextSy,
    )._fitted();
  }

  /// Pans normalized viewport by `(dxFrac, dyFrac)`.
  BuiSceneCameraView panned(double dxFrac, double dyFrac) {
    return BuiSceneCameraView(
      x0: x0 - dxFrac * sx,
      y0: y0 - dyFrac * sy,
      sx: sx,
      sy: sy,
    )._fitted();
  }

  /// Frames normalized box `(left, top, right, bottom)`.
  BuiSceneCameraView framed(
    (double, double, double, double) boxFrac, {
    bool uniform = true,
  }) {
    var nextSx = (boxFrac.$3 - boxFrac.$1) * sx;
    var nextSy = (boxFrac.$4 - boxFrac.$2) * sy;
    if (uniform) {
      final m = math.max(nextSx, nextSy);
      nextSx = m;
      nextSy = m;
    }
    const least = 1.0 / maxZoom;
    nextSx = nextSx.clamp(least, 1.0);
    nextSy = nextSy.clamp(least, 1.0);
    final midX = (boxFrac.$1 + boxFrac.$3) * 0.5;
    final midY = (boxFrac.$2 + boxFrac.$4) * 0.5;
    return BuiSceneCameraView(
      x0: x0 + midX * sx - nextSx * 0.5,
      y0: y0 + midY * sy - nextSy * 0.5,
      sx: nextSx,
      sy: nextSy,
    )._fitted();
  }

  Offset mapPoint(Offset pt, Size canvasSize) {
    final kx = 1.0 / sx;
    final ky = 1.0 / sy;
    final ox = -x0 * canvasSize.width / sx;
    final oy = -y0 * canvasSize.height / sy;
    return Offset(pt.dx * kx + ox, pt.dy * ky + oy);
  }

  Offset unmapPoint(Offset localPt, Size canvasSize) {
    final kx = 1.0 / sx;
    final ky = 1.0 / sy;
    final ox = -x0 * canvasSize.width / sx;
    final oy = -y0 * canvasSize.height / sy;
    return Offset((localPt.dx - ox) / kx, (localPt.dy - oy) / ky);
  }
}

/// Shared interaction state controller for BUI charts (`hover`, `tooltip`,
/// `crosshair`, `legend hiddenSeries`, `zoom/pan/brush`, and keyboard stepping).
class BuiChartInteractionController extends ChangeNotifier {
  BuiChartInteractionController({
    this.selectionMode = BuiSelectionMode.x,
    this.zoomMode = BuiZoomMode.cooperative,
    this.lockedAspect = false,
  });

  static const double minDragPixels = 4.0;

  final BuiSelectionMode selectionMode;
  final BuiZoomMode zoomMode;
  final bool lockedAspect;

  final Set<int> _hiddenSeries = <int>{};
  Offset? _hoverLocalPosition;
  int? _hoveredSeriesIndex;
  int? _hoveredPointIndex;
  int? _focusedIndex;
  BuiTooltipPayload? _tooltipPayload;

  (double, double)? _zoomX;
  (double, double)? _zoomY;
  (double, double)? _homeX;
  (double, double)? _homeY;

  BuiSceneCameraView _camera = BuiSceneCameraView.home;

  Offset? _dragStart;
  Offset? _dragCurrent;
  bool _isPanning = false;

  Set<int> get hiddenSeries => Set<int>.unmodifiable(_hiddenSeries);
  Offset? get hoverLocalPosition => _hoverLocalPosition;
  int? get hoveredSeriesIndex => _hoveredSeriesIndex;
  int? get hoveredPointIndex => _hoveredPointIndex;
  int? get focusedIndex => _focusedIndex;
  BuiTooltipPayload? get tooltipPayload => _tooltipPayload;

  (double, double)? get zoomX => _zoomX;
  (double, double)? get zoomY => _zoomY;
  bool get isZoomed => _zoomX != null || _zoomY != null || !_camera.isHome;
  BuiSceneCameraView get camera => _camera;

  bool get isDragging => _dragStart != null && _dragCurrent != null;
  bool get isPanning => _isPanning;

  bool isSeriesHidden(int index) => _hiddenSeries.contains(index);

  /// Implements exact Grafana/BUI legend click semantics (`legend::toggle`):
  /// - Plain click isolates [index] (or restores all if already isolated).
  /// - `Ctrl`/`Cmd` click (`append == true`) toggles [index] individually.
  void toggleLegendSeries(int index, int totalCount, {bool append = false}) {
    if (totalCount <= 0) return;
    if (append) {
      if (!_hiddenSeries.remove(index)) {
        _hiddenSeries.add(index);
      }
    } else if (_hiddenSeries.length + 1 == totalCount &&
        !_hiddenSeries.contains(index)) {
      _hiddenSeries.clear();
    } else {
      _hiddenSeries
        ..clear()
        ..addAll(
          Iterable<int>.generate(totalCount).where((int i) => i != index),
        );
    }
    notifyListeners();
  }

  void setHover({
    Offset? localPosition,
    int? seriesIndex,
    int? pointIndex,
    BuiTooltipPayload? tooltip,
  }) {
    if (_hoverLocalPosition == localPosition &&
        _hoveredSeriesIndex == seriesIndex &&
        _hoveredPointIndex == pointIndex &&
        _tooltipPayload == tooltip) {
      return;
    }
    _hoverLocalPosition = localPosition;
    _hoveredSeriesIndex = seriesIndex;
    _hoveredPointIndex = pointIndex;
    _tooltipPayload = tooltip;
    notifyListeners();
  }

  void clearHover() {
    if (_hoverLocalPosition == null &&
        _hoveredSeriesIndex == null &&
        _hoveredPointIndex == null &&
        _tooltipPayload == null) {
      return;
    }
    _hoverLocalPosition = null;
    _hoveredSeriesIndex = null;
    _hoveredPointIndex = null;
    _tooltipPayload = null;
    notifyListeners();
  }

  void setFocusedIndex(int? nextFocus) {
    if (_focusedIndex == nextFocus) return;
    _focusedIndex = nextFocus;
    notifyListeners();
  }

  /// Resets Cartesian X/Y zoom and Scene camera back to home bounds.
  void resetZoom() {
    if (!isZoomed && !isDragging) return;
    _zoomX = null;
    _zoomY = null;
    _homeX = null;
    _homeY = null;
    _camera = BuiSceneCameraView.home;
    _dragStart = null;
    _dragCurrent = null;
    _isPanning = false;
    notifyListeners();
  }

  /// Applies wheel zoom on Cartesian scales (`plot/select.rs` `wheel_zoom`).
  bool handleCartesianWheelZoom({
    required PointerScrollEvent event,
    required Rect plotRect,
    BuiNumericScale? xScale,
    BuiNumericScale? yScale,
  }) {
    if (zoomMode == BuiZoomMode.off) return false;
    final hw = HardwareKeyboard.instance;
    final ctrlOrMeta = hw.isControlPressed || hw.isMetaPressed;
    if (zoomMode == BuiZoomMode.cooperative && !ctrlOrMeta) {
      return false;
    }
    final at = event.localPosition;
    if (!plotRect.contains(at)) return false;

    final rise = event.scrollDelta.dy;
    final factor = math.exp((-rise * 0.004).clamp(-0.5, 0.5));
    if ((factor - 1.0).abs() <= 1e-6) return true;

    if (xScale != null && selectionMode != BuiSelectionMode.y) {
      final fx = plotRect.width > 0
          ? ((at.dx - plotRect.left) / plotRect.width).clamp(0.0, 1.0)
          : 0.5;
      final res = _zoomSpan(_zoomX, _homeX, xScale, fx, factor);
      _zoomX = res.$1;
      _homeX = res.$2;
    }
    if (yScale != null && selectionMode != BuiSelectionMode.x) {
      final fy = plotRect.height > 0
          ? (1.0 - (at.dy - plotRect.top) / plotRect.height).clamp(0.0, 1.0)
          : 0.5;
      final res = _zoomSpan(_zoomY, _homeY, yScale, fy, factor);
      _zoomY = res.$1;
      _homeY = res.$2;
    }
    notifyListeners();
    return true;
  }

  /// Applies wheel zoom on a 2D [BuiSceneCameraView] (`Camera::wheel`).
  bool handleSceneWheelZoom({
    required PointerScrollEvent event,
    required Rect canvasBounds,
  }) {
    if (zoomMode == BuiZoomMode.off) return false;
    final hw = HardwareKeyboard.instance;
    final ctrlOrMeta = hw.isControlPressed || hw.isMetaPressed;
    if (zoomMode == BuiZoomMode.cooperative && !ctrlOrMeta) {
      return false;
    }
    final at = event.localPosition;
    if (!canvasBounds.contains(at)) return false;

    final rise = event.scrollDelta.dy;
    final factor = math.exp((-rise * 0.004).clamp(-0.5, 0.5));
    if ((factor - 1.0).abs() > 1e-6) {
      final fx = canvasBounds.width > 0
          ? ((at.dx - canvasBounds.left) / canvasBounds.width).clamp(0.0, 1.0)
          : 0.5;
      final fy = canvasBounds.height > 0
          ? ((at.dy - canvasBounds.top) / canvasBounds.height).clamp(0.0, 1.0)
          : 0.5;
      _camera = _camera.zoomed((fx, fy), factor);
      notifyListeners();
    }
    return true;
  }

  void beginDrag(Offset localPosition, {bool pan = false}) {
    _dragStart = localPosition;
    _dragCurrent = localPosition;
    _isPanning = pan;
    notifyListeners();
  }

  void updateDrag(
    Offset localPosition, {
    Rect? plotRect,
    BuiNumericScale? xScale,
    BuiNumericScale? yScale,
    bool sceneMode = false,
  }) {
    if (_dragStart == null || _dragCurrent == null) return;
    if (_isPanning && plotRect != null) {
      final delta = localPosition - _dragCurrent!;
      _dragCurrent = localPosition;
      if (sceneMode) {
        final w = math.max(1.0, plotRect.width);
        final h = math.max(1.0, plotRect.height);
        _camera = _camera.panned(delta.dx / w, delta.dy / h);
      } else {
        if (xScale != null && _zoomX != null && plotRect.width > 0) {
          final span = _zoomX!.$2 - _zoomX!.$1;
          final shift = -(delta.dx / plotRect.width) * span;
          _zoomX = _clampPan((_zoomX!.$1 + shift, _zoomX!.$2 + shift), _homeX);
        }
        if (yScale != null && _zoomY != null && plotRect.height > 0) {
          final span = _zoomY!.$2 - _zoomY!.$1;
          final shift = (delta.dy / plotRect.height) * span;
          _zoomY = _clampPan((_zoomY!.$1 + shift, _zoomY!.$2 + shift), _homeY);
        }
      }
      notifyListeners();
      return;
    }
    _dragCurrent = localPosition;
    notifyListeners();
  }

  /// Completes a Cartesian marquee drag, updating `zoomX`/`zoomY` and returning
  /// the selected [BuiSelectedRange] (`null` if smaller than `minDragPixels`).
  BuiSelectedRange? endCartesianDrag({
    required Rect plotRect,
    required BuiNumericScale xScale,
    required BuiNumericScale yScale,
    ValueChanged<BuiSelectedRange>? onSelect,
  }) {
    final start = _dragStart;
    final end = _dragCurrent;
    final wasPan = _isPanning;
    _dragStart = null;
    _dragCurrent = null;
    _isPanning = false;
    if (start == null || end == null || wasPan) {
      notifyListeners();
      return null;
    }

    final marquee = computeSelectionRect(plotRect, start: start, end: end);
    final wide = marquee.width >= minDragPixels;
    final tall = marquee.height >= minDragPixels;
    final usable = switch (selectionMode) {
      BuiSelectionMode.x => wide,
      BuiSelectionMode.y => tall,
      BuiSelectionMode.xy => wide && tall,
    };
    if (!usable) {
      notifyListeners();
      return null;
    }

    double alongX(double px) => xScale.invert(
      plotRect.width > 0
          ? ((px - plotRect.left) / plotRect.width).clamp(0.0, 1.0)
          : 0.0,
    );
    double alongY(double py) => yScale.invert(
      plotRect.height > 0
          ? ((plotRect.bottom - py) / plotRect.height).clamp(0.0, 1.0)
          : 0.0,
    );
    (double, double) sortPair(double a, double b) => a <= b ? (a, b) : (b, a);

    final xRange = sortPair(alongX(marquee.left), alongX(marquee.right));
    final yRange = selectionMode != BuiSelectionMode.x
        ? sortPair(alongY(marquee.bottom), alongY(marquee.top))
        : null;

    if (selectionMode != BuiSelectionMode.y) {
      _homeX ??= xScale.range;
      _zoomX = xRange;
    }
    if (yRange != null) {
      _homeY ??= yScale.range;
      _zoomY = yRange;
    }

    final selected = BuiSelectedRange(x: xRange, y: yRange);
    notifyListeners();
    onSelect?.call(selected);
    return selected;
  }

  /// Completes a Scene marquee drag (`Camera::up`).
  void endSceneDrag(Rect canvasBounds, {bool uniform = true}) {
    final start = _dragStart;
    final end = _dragCurrent;
    final wasPan = _isPanning;
    _dragStart = null;
    _dragCurrent = null;
    _isPanning = false;
    if (start == null || end == null || wasPan) {
      notifyListeners();
      return;
    }
    final w = math.max(1.0, canvasBounds.width);
    final h = math.max(1.0, canvasBounds.height);
    final fx0 = ((start.dx - canvasBounds.left) / w).clamp(0.0, 1.0);
    final fy0 = ((start.dy - canvasBounds.top) / h).clamp(0.0, 1.0);
    final fx1 = ((end.dx - canvasBounds.left) / w).clamp(0.0, 1.0);
    final fy1 = ((end.dy - canvasBounds.top) / h).clamp(0.0, 1.0);
    final left = math.min(fx0, fx1);
    final right = math.max(fx0, fx1);
    final top = math.min(fy0, fy1);
    final bottom = math.max(fy0, fy1);
    final wide = (right - left) * w;
    final tall = (bottom - top) * h;
    final usable = uniform
        ? math.max(wide, tall) >= minDragPixels
        : (wide >= minDragPixels && tall >= minDragPixels);
    if (usable) {
      _camera = _camera.framed((left, top, right, bottom), uniform: uniform);
    }
    notifyListeners();
  }

  /// Computes the active marquee selection [Rect] clamped to [plotRect].
  Rect? activeSelectionRect(Rect plotRect) {
    if (_dragStart == null || _dragCurrent == null || _isPanning) return null;
    return computeSelectionRect(
      plotRect,
      start: _dragStart!,
      end: _dragCurrent!,
    );
  }

  Rect computeSelectionRect(
    Rect plotRect, {
    required Offset start,
    required Offset end,
  }) {
    var left = math.min(start.dx, end.dx);
    var right = math.max(start.dx, end.dx);
    var top = math.min(start.dy, end.dy);
    var bottom = math.max(start.dy, end.dy);

    if (selectionMode == BuiSelectionMode.y) {
      left = plotRect.left;
      right = plotRect.right;
    } else {
      left = left.clamp(plotRect.left, plotRect.right);
      right = right.clamp(plotRect.left, plotRect.right);
    }

    if (selectionMode == BuiSelectionMode.x) {
      top = plotRect.top;
      bottom = plotRect.bottom;
    } else {
      top = top.clamp(plotRect.top, plotRect.bottom);
      bottom = bottom.clamp(plotRect.top, plotRect.bottom);
    }

    final raw = Rect.fromLTRB(left, top, right, bottom);
    if (!lockedAspect || selectionMode != BuiSelectionMode.xy) return raw;

    if (raw.width < minDragPixels ||
        raw.height < minDragPixels ||
        plotRect.width <= 0 ||
        plotRect.height <= 0) {
      return raw;
    }
    final ratio = math.max(
      raw.width / plotRect.width,
      raw.height / plotRect.height,
    );
    final fittedW = math.min(plotRect.width, plotRect.width * ratio);
    final fittedH = math.min(plotRect.height, plotRect.height * ratio);
    final fittedLeft = (raw.center.dx - fittedW * 0.5).clamp(
      plotRect.left,
      plotRect.right - fittedW,
    );
    final fittedTop = (raw.center.dy - fittedH * 0.5).clamp(
      plotRect.top,
      plotRect.bottom - fittedH,
    );
    return Rect.fromLTWH(fittedLeft, fittedTop, fittedW, fittedH);
  }

  /// Handles keyboard point stepping (`ArrowLeft`/`Up` `-1`, `ArrowRight`/`Down`
  /// `+1`, `Shift` `×10`, `Escape` clears hover/zoom).
  KeyEventResult handlePointStepKey(
    KeyEvent event, {
    required int pointCount,
    required void Function(int nextIndex) onActivateIndex,
  }) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      if (_hoverLocalPosition != null || _hoveredPointIndex != null) {
        clearHover();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (pointCount <= 0) return KeyEventResult.ignored;

    int delta;
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowUp) {
      delta = -1;
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowDown) {
      delta = 1;
    } else {
      return KeyEventResult.ignored;
    }

    if (HardwareKeyboard.instance.isShiftPressed) {
      delta *= 10;
    }
    final nextIdx = _hoveredPointIndex == null
        ? 0
        : (_hoveredPointIndex! + delta).clamp(0, pointCount - 1);
    onActivateIndex(nextIdx);
    return KeyEventResult.handled;
  }

  static ((double, double)?, (double, double)?) _zoomSpan(
    (double, double)? current,
    (double, double)? home,
    BuiNumericScale scale,
    double fraction,
    double factor,
  ) {
    final resolvedHome = home ?? current ?? scale.range;
    final a = scale.invert(fraction - fraction * factor);
    final b = scale.invert(fraction + (1.0 - fraction) * factor);
    final low = math.min(a, b);
    final high = math.max(a, b);
    final width = high - low;
    if (!width.isFinite ||
        width <= 0.0 ||
        width >= (resolvedHome.$2 - resolvedHome.$1)) {
      return (null, null);
    }
    final shift =
        math.max(0.0, resolvedHome.$1 - low) -
        math.max(0.0, high - resolvedHome.$2);
    return ((low + shift, high + shift), resolvedHome);
  }

  static (double, double) _clampPan(
    (double, double) candidate,
    (double, double)? home,
  ) {
    if (home == null) return candidate;
    final shift =
        math.max(0.0, home.$1 - candidate.$1) -
        math.max(0.0, candidate.$2 - home.$2);
    return (candidate.$1 + shift, candidate.$2 + shift);
  }
}

/// Non-interactive overlay rendering crosshairs, drag marquee selection, and
/// quadrant-aware Blender popover tooltips (`plot/tooltip.rs` `corner()`).
class BuiChartCrosshairAndTooltipOverlay extends StatelessWidget {
  const BuiChartCrosshairAndTooltipOverlay({
    super.key,
    required this.controller,
    required this.plotRect,
    this.tooltipConfig = const BuiTooltipConfig.single(),
  });

  static const double pointerOffset = 12.0;

  final BuiChartInteractionController controller;
  final Rect plotRect;
  final BuiTooltipConfig tooltipConfig;

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final payload = controller.tooltipPayload;
        final selectionRect = controller.activeSelectionRect(plotRect);

        final children = <Widget>[
          if ((payload != null &&
                  (payload.crosshairX != null || payload.crosshairY != null)) ||
              selectionRect != null)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _CrosshairAndMarqueePainter(
                    plotRect: plotRect,
                    crosshairX: payload?.crosshairX,
                    crosshairY: payload?.crosshairY,
                    selectionRect: selectionRect,
                    chartTheme: chartTheme,
                  ),
                ),
              ),
            ),
          if (payload != null && tooltipConfig.isVisible)
            _buildPositionedTooltipCard(payload, chartTheme),
        ];

        if (children.isEmpty) return const SizedBox.shrink();
        return Stack(fit: StackFit.passthrough, children: children);
      },
    );
  }

  Widget _buildPositionedTooltipCard(
    BuiTooltipPayload payload,
    BuiChartTheme chartTheme,
  ) {
    final metrics = chartTheme.metrics;
    final offset = pointerOffset * metrics.scale;
    final at = payload.localAnchor;
    final area = payload.viewportSize;
    final placeLeft = at.dx > area.width * 0.5;
    final placeAbove = at.dy > area.height * 0.5;

    var rows = payload.rows;
    if (tooltipConfig.hideZeros) {
      rows = <BuiTooltipRow>[
        for (final r in rows)
          if (r.numericValue == null || r.numericValue!.abs() > 1e-12) r,
      ];
    }
    if (tooltipConfig.sort != BuiSortOrder.none && rows.length > 1) {
      rows = List<BuiTooltipRow>.of(rows)
        ..sort((BuiTooltipRow a, BuiTooltipRow b) {
          final av = a.numericValue;
          final bv = b.numericValue;
          final cmp = (av != null && bv != null)
              ? av.compareTo(bv)
              : a.label.compareTo(b.label);
          return tooltipConfig.sort == BuiSortOrder.descending ? -cmp : cmp;
        });
    }

    final fontSize = 11.0 * metrics.scale * metrics.textScale;
    final textStyle =
        BuiTypography.style(
          metrics: metrics,
          color: chartTheme.frame.popoverForeground,
          fontSizeOverride: fontSize,
        ).copyWith(
          fontFeatures: const <FontFeature>[
            FontFeature.tabularFigures(),
            FontFeature.disable('kern'),
          ],
        );
    final mutedStyle = textStyle.copyWith(color: chartTheme.frame.popoverMuted);
    final boldStyle = textStyle.copyWith(fontWeight: FontWeight.w600);

    return Positioned(
      left: placeLeft ? null : at.dx + offset,
      right: placeLeft ? math.max(4.0, area.width - at.dx + offset) : null,
      top: placeAbove ? null : at.dy + offset,
      bottom: placeAbove ? math.max(4.0, area.height - at.dy + offset) : null,
      child: IgnorePointer(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: (tooltipConfig.maxWidth ?? 280.0) * metrics.scale,
            maxHeight: (tooltipConfig.maxHeight ?? 320.0) * metrics.scale,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: chartTheme.frame.popover,
              borderRadius: BorderRadius.circular(5.0 * metrics.scale),
              border: Border.all(
                color: chartTheme.frame.border,
                width: metrics.px,
              ),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 8.0,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(8.0 * metrics.scale),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (payload.title.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: rows.isNotEmpty ? 4.0 * metrics.scale : 0.0,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (payload.accentColor != null) ...<Widget>[
                            _buildSwatch(payload.accentColor!, metrics.scale),
                            SizedBox(width: 6.0 * metrics.scale),
                          ],
                          Flexible(
                            child: Text(
                              payload.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: boldStyle.copyWith(
                                color: payload.accentColor == null
                                    ? chartTheme.frame.popoverMuted
                                    : chartTheme.frame.popoverForeground,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final row in rows)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 1.5 * metrics.scale,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (row.color != null) ...<Widget>[
                            _buildSwatch(row.color!, metrics.scale),
                            SizedBox(width: 6.0 * metrics.scale),
                          ],
                          Flexible(
                            child: Text(
                              row.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: row.highlighted ? boldStyle : mutedStyle,
                            ),
                          ),
                          SizedBox(width: 14.0 * metrics.scale),
                          Text(row.value, style: boldStyle),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSwatch(Color color, double scale) {
    final s = (9.0 * scale).roundToDouble();
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _CrosshairAndMarqueePainter extends CustomPainter {
  const _CrosshairAndMarqueePainter({
    required this.plotRect,
    this.crosshairX,
    this.crosshairY,
    this.selectionRect,
    required this.chartTheme,
  });

  final Rect plotRect;
  final double? crosshairX;
  final double? crosshairY;
  final Rect? selectionRect;
  final BuiChartTheme chartTheme;

  @override
  void paint(Canvas canvas, Size size) {
    final cursorPaint = Paint()
      ..color = chartTheme.frame.mutedForeground.withValues(alpha: 0.5)
      ..strokeWidth = chartTheme.metrics.px;

    if (crosshairX != null &&
        crosshairX! >= plotRect.left &&
        crosshairX! <= plotRect.right) {
      canvas.drawLine(
        Offset(crosshairX!, plotRect.top),
        Offset(crosshairX!, plotRect.bottom),
        cursorPaint,
      );
    }
    if (crosshairY != null &&
        crosshairY! >= plotRect.top &&
        crosshairY! <= plotRect.bottom) {
      canvas.drawLine(
        Offset(plotRect.left, crosshairY!),
        Offset(plotRect.right, crosshairY!),
        cursorPaint,
      );
    }
    if (selectionRect != null) {
      canvas.drawRect(
        selectionRect!,
        Paint()..color = chartTheme.colors.hover.withValues(alpha: 0.20),
      );
      canvas.drawRect(
        selectionRect!,
        Paint()
          ..color = chartTheme.frame.primary.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = chartTheme.metrics.px,
      );
    }
  }

  @override
  bool shouldRepaint(_CrosshairAndMarqueePainter oldDelegate) =>
      oldDelegate.plotRect != plotRect ||
      oldDelegate.crosshairX != crosshairX ||
      oldDelegate.crosshairY != crosshairY ||
      oldDelegate.selectionRect != selectionRect ||
      oldDelegate.chartTheme != chartTheme;
}
