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

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/core.dart';

/// Resolved series specification for [ScienceXyCanvas].
@immutable
class ScienceXySeries {
  const ScienceXySeries({
    required this.name,
    required this.xs,
    required this.ys,
    this.color,
    this.tintValues,
    this.tintRamp,
    this.tintDomain,
    this.sizes,
    this.sizeRange = const (3.0, 24.0),
    this.show = BuiXyShowMode.points,
    this.pointSize = 5.0,
    this.pointShape = BuiPointShape.circle,
    this.pointStrokeWidth = 0.0,
    this.fillOpacity = 0.85,
    this.lineWidth = 2.0,
    this.lineStyle = const BuiLineStyle.solid(),
    this.hideFrom = BuiHideFrom.none,
    this.allowLineHover = false,
    this.tooltipRowsBuilder,
  });

  final String name;
  final List<double> xs;
  final List<double> ys;
  final Color? color;
  final List<double>? tintValues;
  final BuiChartColorRamp? tintRamp;
  final (double, double)? tintDomain;
  final List<double>? sizes;
  final (double, double) sizeRange;
  final BuiXyShowMode show;
  final double pointSize;
  final BuiPointShape pointShape;
  final double pointStrokeWidth;
  final double fillOpacity;
  final double lineWidth;
  final BuiLineStyle lineStyle;
  final BuiHideFrom hideFrom;
  final bool allowLineHover;
  final (String title, List<BuiTooltipRow> rows)? Function(
    int pointIndex,
    double x,
    double y,
    Color resolvedColor,
  )?
  tooltipRowsBuilder;

  bool get showsPoints =>
      show == BuiXyShowMode.points || show == BuiXyShowMode.pointsAndLines;

  bool get showsLines =>
      show == BuiXyShowMode.lines || show == BuiXyShowMode.pointsAndLines;
}

/// Polylines & arrows sketch builder matching `Sketch` in `src/derived/mod.rs`.
class ScienceSketch {
  final List<double> xs = <double>[];
  final List<double> ys = <double>[];

  void addPoint(double x, double y) {
    xs.add(x);
    ys.add(y);
  }

  void lift() {
    if (xs.isNotEmpty && !xs.last.isNaN) {
      xs.add(double.nan);
      ys.add(double.nan);
    }
  }

  void addTrace(Iterable<(double, double)> points) {
    var added = false;
    for (final pt in points) {
      addPoint(pt.$1, pt.$2);
      added = true;
    }
    if (added) {
      lift();
    }
  }

  void addArrow((double, double) from, (double, double) to, double head) {
    final dx = to.$1 - from.$1;
    final dy = to.$2 - from.$2;
    final len = math.sqrt(dx * dx + dy * dy);
    if (!len.isFinite || len <= 0.0) return;
    final ux = dx / len * head;
    final uy = dy / len * head;
    (double, double) barb(double sign) =>
        (to.$1 - ux - sign * uy * 0.6, to.$2 - uy + sign * ux * 0.6);
    addTrace(<(double, double)>[from, to]);
    addTrace(<(double, double)>[barb(1.0), to, barb(-1.0)]);
  }

  void addArrowHead((double, double) from, (double, double) to, double head) {
    final dx = to.$1 - from.$1;
    final dy = to.$2 - from.$2;
    final len = math.sqrt(dx * dx + dy * dy);
    if (!len.isFinite || len <= 0.0) return;
    final ux = dx / len * head;
    final uy = dy / len * head;
    (double, double) barb(double sign) =>
        (to.$1 - ux - sign * uy * 0.6, to.$2 - uy + sign * ux * 0.6);
    addTrace(<(double, double)>[barb(1.0), to, barb(-1.0)]);
  }

  void addEllipse(
    (double, double) center,
    (double, double) radii, [
    int steps = 96,
    double rotationRadians = 0.0,
  ]) {
    final effSteps = math.max(8, steps);
    final cosR = math.cos(rotationRadians);
    final sinR = math.sin(rotationRadians);
    addTrace(
      Iterable<(double, double)>.generate(effSteps + 1, (int step) {
        final angle = (math.pi * 2.0 * step) / effSteps;
        final lx = radii.$1 * math.cos(angle);
        final ly = radii.$2 * math.sin(angle);
        return (
          center.$1 + lx * cosR - ly * sinR,
          center.$2 + lx * sinR + ly * cosR,
        );
      }),
    );
  }

  void addClipped(
    Iterable<(double, double)> points,
    bool Function((double, double) pt) keep,
  ) {
    var open = false;
    for (final at in points) {
      if (keep(at)) {
        addPoint(at.$1, at.$2);
        open = true;
      } else if (open) {
        lift();
        open = false;
      }
    }
    if (open) {
      lift();
    }
  }
}

/// Shared Cartesian & equal-aspect XY plot engine for Slice 7 (`science_earth`),
/// built 100% on `core.dart` primitives (`BuiAxisLabelsLayout`,
/// `BuiAxesAndGridPainter`, `BuiChartInteractionController`, `BuiChartLegend`,
/// `BuiChartCrosshairAndTooltipOverlay`, and `BuiChartSemantics`).
class ScienceXyCanvas extends StatefulWidget {
  const ScienceXyCanvas({
    super.key,
    required this.seriesBuilder,
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.equalAspect,
    this.legend = const BuiLegendConfig.hidden(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.enableZoom = true,
    this.controller,
    this.paintUnderlay,
    this.paintOverlay,
    this.semanticLabel = 'Science Chart',
    this.semanticSummary,
    this.isEmpty = false,
    this.emptyMessage = 'No data',
  });

  final List<ScienceXySeries> Function(BuiChartTheme chartTheme) seriesBuilder;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final double? equalAspect;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final bool enableZoom;
  final BuiChartInteractionController? controller;
  final void Function(Canvas canvas, BuiCartesianPlotLayout layout)?
  paintUnderlay;
  final void Function(Canvas canvas, BuiCartesianPlotLayout layout)?
  paintOverlay;
  final String semanticLabel;
  final String? semanticSummary;
  final bool isEmpty;
  final String emptyMessage;

  @override
  State<ScienceXyCanvas> createState() => _ScienceXyCanvasState();
}

@immutable
class _InteractiveRef {
  const _InteractiveRef({required this.seriesIndex, required this.pointIndex});

  final int seriesIndex;
  final int pointIndex;
}

class _ScienceXyCanvasState extends State<ScienceXyCanvas> {
  BuiChartInteractionController? _ownedController;
  DateTime? _lastPrimaryDownTime;
  Offset? _lastPrimaryDownPos;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: BuiSelectionMode.xy,
        zoomMode: BuiZoomMode.cooperative,
        lockedAspect: widget.equalAspect != null,
      ));

  @override
  void didUpdateWidget(ScienceXyCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    } else if (widget.controller == null &&
        (oldWidget.equalAspect != null) != (widget.equalAspect != null)) {
      _ownedController?.dispose();
      _ownedController = BuiChartInteractionController(
        selectionMode: BuiSelectionMode.xy,
        zoomMode: BuiZoomMode.cooperative,
        lockedAspect: widget.equalAspect != null,
      );
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  BuiNumericScale _buildScale({
    required BuiAxisConfig axis,
    required (double, double)? extent,
    required (double, double)? zoomOverride,
  }) {
    if (zoomOverride != null) {
      return BuiNumericScale.exact(
        kind: axis.scale,
        extent: zoomOverride,
        hardMin: zoomOverride.$1,
        hardMax: zoomOverride.$2,
        isTime: axis.isTime,
        utcOffsetMinutes: axis.utcOffsetMinutes,
        reverse: axis.reverse,
      );
    }
    return BuiNumericScale.nice(
      kind: axis.scale,
      extent: extent,
      softMin: axis.softMin,
      softMax: axis.softMax,
      hardMin: axis.min,
      hardMax: axis.max,
      centeredZero: axis.centeredZero,
      isTime: axis.isTime,
      utcOffsetMinutes: axis.utcOffsetMinutes,
      reverse: axis.reverse,
    );
  }

  BuiCartesianPlotLayout _computeLayout({
    required Size canvasSize,
    required BuiNumericScale xScale,
    required BuiNumericScale yScale,
    required BuiChartTheme chartTheme,
  }) {
    final canvasBounds = Offset.zero & canvasSize;
    final arranged = BuiAxisLabelsLayout.layoutCartesianPlot(
      canvasBounds: canvasBounds,
      xScale: xScale,
      yScale: yScale,
      xAxis: widget.xAxis,
      yAxis: widget.yAxis,
      metrics: chartTheme.metrics,
    );

    if (widget.equalAspect == null || widget.equalAspect! <= 0.0) {
      return BuiCartesianPlotLayout(
        canvasBounds: canvasBounds,
        plotRect: arranged.plotRect,
        xScale: xScale,
        yScale: yScale,
        xLabels: arranged.xLabels,
        yLabels: arranged.yLabels,
        chartTheme: chartTheme,
      );
    }

    final xSpan = (xScale.max - xScale.min).abs();
    final ySpan = (yScale.max - yScale.min).abs() / widget.equalAspect!;
    final availW = arranged.plotRect.width;
    final availH = arranged.plotRect.height;
    if (xSpan <= 0.0 || ySpan <= 0.0 || availW <= 0.0 || availH <= 0.0) {
      return BuiCartesianPlotLayout(
        canvasBounds: canvasBounds,
        plotRect: arranged.plotRect,
        xScale: xScale,
        yScale: yScale,
        xLabels: arranged.xLabels,
        yLabels: arranged.yLabels,
        chartTheme: chartTheme,
      );
    }

    final unit = math.max(xSpan / availW, ySpan / availH);
    final fittedW = math.max(8.0, xSpan / unit);
    final fittedH = math.max(8.0, ySpan / unit);
    final fittedLeft = arranged.plotRect.left + (availW - fittedW) * 0.5;
    final fittedTop = arranged.plotRect.top + (availH - fittedH) * 0.5;
    final fittedRect = Rect.fromLTWH(fittedLeft, fittedTop, fittedW, fittedH);

    final xLabels = BuiAxisLabelsLayout.compute(
      scale: xScale,
      axis: widget.xAxis,
      metrics: chartTheme.metrics,
      lengthPx: fittedW,
      spacingPx: BuiAxisLabelsLayout.xTickSpacing,
      toLocalPx: (double f) => fittedLeft - canvasBounds.left + fittedW * f,
    );
    final yLabels = BuiAxisLabelsLayout.compute(
      scale: yScale,
      axis: widget.yAxis,
      metrics: chartTheme.metrics,
      lengthPx: fittedH,
      spacingPx: BuiAxisLabelsLayout.yTickSpacing,
      toLocalPx: (double f) =>
          fittedTop - canvasBounds.top + fittedH * (1.0 - f),
    );

    return BuiCartesianPlotLayout(
      canvasBounds: canvasBounds,
      plotRect: fittedRect,
      xScale: xScale,
      yScale: yScale,
      xLabels: xLabels,
      yLabels: yLabels,
      chartTheme: chartTheme,
    );
  }

  static Color _resolvePointColor(
    ScienceXySeries s,
    int seriesIndex,
    int pointIndex,
    (double, double)? globalTintExtent,
    BuiChartTheme chartTheme,
  ) {
    final base = s.color ?? chartTheme.colors.series(seriesIndex);
    if (s.tintRamp != null &&
        s.tintValues != null &&
        pointIndex < s.tintValues!.length) {
      final v = s.tintValues![pointIndex];
      final domain = s.tintDomain ?? globalTintExtent ?? const (0.0, 1.0);
      return s.tintRamp!.resolve(v, domain, chartTheme.colors);
    }
    return base;
  }

  static double _resolvePointDiameter(
    ScienceXySeries s,
    int pointIndex,
    (double, double)? globalSizeExtent,
  ) {
    if (s.sizes != null &&
        pointIndex < s.sizes!.length &&
        globalSizeExtent != null &&
        globalSizeExtent.$2 > globalSizeExtent.$1) {
      final v = s.sizes![pointIndex];
      final t = v.isFinite
          ? ((v - globalSizeExtent.$1) /
                    (globalSizeExtent.$2 - globalSizeExtent.$1))
                .clamp(0.0, 1.0)
          : 0.0;
      final minSq = s.sizeRange.$1 * s.sizeRange.$1;
      final maxSq = s.sizeRange.$2 * s.sizeRange.$2;
      return math.sqrt(minSq + t * (maxSq - minSq));
    }
    return s.pointSize;
  }

  BuiTooltipPayload _buildTooltipForHit({
    required List<ScienceXySeries> seriesList,
    required int seriesIndex,
    required int pointIndex,
    required Offset anchor,
    required BuiCartesianPlotLayout layout,
    required (double, double)? globalTintExtent,
  }) {
    final s = seriesList[seriesIndex];
    final x = s.xs[pointIndex];
    final y = s.ys[pointIndex];
    final color = _resolvePointColor(
      s,
      seriesIndex,
      pointIndex,
      globalTintExtent,
      layout.chartTheme,
    );
    if (s.tooltipRowsBuilder != null) {
      final custom = s.tooltipRowsBuilder!(pointIndex, x, y, color);
      if (custom != null) {
        return BuiTooltipPayload(
          localAnchor: anchor,
          viewportSize: layout.canvasBounds.size,
          title: custom.$1,
          accentColor: color.withValues(alpha: 1.0),
          rows: custom.$2,
        );
      }
    }
    final xSpan = layout.xScale.max - layout.xScale.min;
    final ySpan = layout.yScale.max - layout.yScale.min;
    final xName = (widget.xAxis.label != null && widget.xAxis.label!.isNotEmpty)
        ? widget.xAxis.label!
        : 'x';
    final yName = (widget.yAxis.label != null && widget.yAxis.label!.isNotEmpty)
        ? widget.yAxis.label!
        : 'y';
    return BuiTooltipPayload(
      localAnchor: anchor,
      viewportSize: layout.canvasBounds.size,
      title: s.name,
      accentColor: color.withValues(alpha: 1.0),
      rows: <BuiTooltipRow>[
        BuiTooltipRow(
          label: xName,
          value: widget.xAxis.formatValue(
            x,
            step: layout.xLabels.step,
            span: xSpan,
          ),
          numericValue: x,
        ),
        BuiTooltipRow(
          label: yName,
          value: widget.yAxis.formatValue(
            y,
            step: layout.yLabels.step,
            span: ySpan,
          ),
          numericValue: y,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEmpty) {
      return BuiChartEmptyState(message: widget.emptyMessage);
    }

    final chartTheme = BuiChartTheme.of(context);
    final allSeries = widget.seriesBuilder(chartTheme);
    if (allSeries.isEmpty) {
      return BuiChartEmptyState(message: widget.emptyMessage);
    }

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final legendIndices = <int>[
          for (var i = 0; i < allSeries.length; i++)
            if (!allSeries[i].hideFrom.viz && !allSeries[i].hideFrom.legend) i,
        ];
        final legendEntries = <BuiLegendSeriesEntry>[
          if (widget.legend.isVisible)
            for (var pos = 0; pos < legendIndices.length; pos++)
              () {
                final sIdx = legendIndices[pos];
                final s = allSeries[sIdx];
                return BuiLegendSeriesEntry(
                  index: pos,
                  name: s.name,
                  color: (s.color ?? chartTheme.colors.series(sIdx)).withValues(
                    alpha: 1.0,
                  ),
                  hidden: _controller.isSeriesHidden(pos),
                  values: s.ys,
                );
              }(),
        ];

        bool isSeriesHiddenAt(int sIdx) {
          final pos = legendIndices.indexOf(sIdx);
          return pos >= 0 && _controller.isSeriesHidden(pos);
        }

        var xExt = const BuiExtent();
        var yExt = const BuiExtent();
        var tintExt = const BuiExtent();
        var sizeExt = const BuiExtent();
        for (var i = 0; i < allSeries.length; i++) {
          final s = allSeries[i];
          if (s.hideFrom.viz || isSeriesHiddenAt(i)) continue;
          final n = math.min(s.xs.length, s.ys.length);
          for (var k = 0; k < n; k++) {
            final x = s.xs[k];
            final y = s.ys[k];
            if (x.isFinite && y.isFinite) {
              xExt = xExt.add(x);
              yExt = yExt.add(y);
            }
          }
          if (s.tintValues != null) {
            for (final tv in s.tintValues!) {
              tintExt = tintExt.add(tv);
            }
          }
          if (s.sizes != null) {
            for (final sv in s.sizes!) {
              sizeExt = sizeExt.add(sv);
            }
          }
        }

        final effectiveLegend =
            (widget.legend.isOnRight && widget.legend.width == null)
            ? BuiLegendConfig(
                mode: widget.legend.mode,
                placement: widget.legend.placement,
                calcs: widget.legend.calcs,
                sortBy: widget.legend.sortBy,
                sortDesc: widget.legend.sortDesc,
                width: 144.0,
                limit: widget.legend.limit,
                wrap: widget.legend.wrap,
              )
            : widget.legend;

        final legendWidget = legendEntries.isEmpty
            ? null
            : BuiChartLegend(
                config: effectiveLegend,
                entries: legendEntries,
                onToggleSeries: legendIndices.isNotEmpty
                    ? (int idx, {required bool append}) =>
                          _controller.toggleLegendSeries(
                            idx,
                            legendIndices.length,
                            append: append,
                          )
                    : null,
              );

        final canvasPane = Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final width = math.max(
                1.0,
                constraints.maxWidth.isFinite ? constraints.maxWidth : 320.0,
              );
              final height = math.max(
                1.0,
                constraints.maxHeight.isFinite ? constraints.maxHeight : 220.0,
              );
              final canvasSize = Size(width, height);

              final xScale = _buildScale(
                axis: widget.xAxis,
                extent: xExt.forScale(widget.xAxis.scale),
                zoomOverride: _controller.zoomX,
              );
              final yScale = _buildScale(
                axis: widget.yAxis,
                extent: yExt.forScale(widget.yAxis.scale),
                zoomOverride: _controller.zoomY,
              );

              final layout = _computeLayout(
                canvasSize: canvasSize,
                xScale: xScale,
                yScale: yScale,
                chartTheme: chartTheme,
              );

              final interactiveRefs = <_InteractiveRef>[];
              for (var sIdx = 0; sIdx < allSeries.length; sIdx++) {
                final s = allSeries[sIdx];
                if (s.hideFrom.viz ||
                    s.hideFrom.tooltip ||
                    isSeriesHiddenAt(sIdx)) {
                  continue;
                }
                if (!s.showsPoints && !s.allowLineHover) continue;
                final n = math.min(s.xs.length, s.ys.length);
                final stride = n > 64 ? (n ~/ 64) : 1;
                for (var pIdx = 0; pIdx < n; pIdx += stride) {
                  if (s.xs[pIdx].isFinite && s.ys[pIdx].isFinite) {
                    interactiveRefs.add(
                      _InteractiveRef(seriesIndex: sIdx, pointIndex: pIdx),
                    );
                  }
                }
              }

              final semanticMarks = <BuiSemanticMark>[];
              final markLimit = math.min(32, interactiveRefs.length);
              for (var m = 0; m < markLimit; m++) {
                final ref =
                    interactiveRefs[(m * interactiveRefs.length) ~/ markLimit];
                final s = allSeries[ref.seriesIndex];
                final pt = layout.mapDomain(
                  s.xs[ref.pointIndex],
                  s.ys[ref.pointIndex],
                );
                if (!layout.plotRect.contains(pt)) continue;
                final hitRect = Rect.fromCenter(
                  center: pt,
                  width: 12.0,
                  height: 12.0,
                ).intersect(layout.canvasBounds);
                if (hitRect.width <= 0 || hitRect.height <= 0) continue;
                final payload = _buildTooltipForHit(
                  seriesList: allSeries,
                  seriesIndex: ref.seriesIndex,
                  pointIndex: ref.pointIndex,
                  anchor: pt,
                  layout: layout,
                  globalTintExtent: tintExt.finite,
                );
                final summary = payload.rows
                    .map((BuiTooltipRow r) => '${r.label}: ${r.value}')
                    .join(', ');
                semanticMarks.add(
                  BuiSemanticMark(
                    bounds: hitRect,
                    label: payload.title,
                    value: summary,
                    onTap: () {
                      _controller.setHover(
                        localPosition: pt,
                        seriesIndex: ref.seriesIndex,
                        pointIndex: ref.pointIndex,
                        tooltip: payload,
                      );
                    },
                  ),
                );
              }

              Widget surface = CustomPaint(
                size: canvasSize,
                painter: _ScienceXyPainter(
                  layout: layout,
                  xAxis: widget.xAxis,
                  yAxis: widget.yAxis,
                  seriesList: allSeries,
                  isSeriesHiddenAt: isSeriesHiddenAt,
                  globalTintExtent: tintExt.finite,
                  globalSizeExtent: sizeExt.finite,
                  hoveredSeries: _controller.hoveredSeriesIndex,
                  hoveredPoint: _controller.hoveredPointIndex,
                  paintUnderlay: widget.paintUnderlay,
                  paintOverlay: widget.paintOverlay,
                ),
              );

              surface = Stack(
                fit: StackFit.passthrough,
                children: <Widget>[
                  surface,
                  BuiChartCrosshairAndTooltipOverlay(
                    controller: _controller,
                    plotRect: layout.plotRect,
                    tooltipConfig: widget.tooltip,
                  ),
                ],
              );

              surface = MouseRegion(
                onHover: (PointerHoverEvent e) {
                  if (_controller.isDragging || !widget.tooltip.isVisible) {
                    return;
                  }
                  if (!layout.plotRect.contains(e.localPosition)) {
                    _controller.clearHover();
                    return;
                  }
                  int? bestS;
                  int? bestP;
                  Offset? bestAnchor;
                  var bestDist = double.infinity;

                  final scale = chartTheme.metrics.scale;
                  for (var sIdx = 0; sIdx < allSeries.length; sIdx++) {
                    final s = allSeries[sIdx];
                    if (s.hideFrom.viz ||
                        s.hideFrom.tooltip ||
                        isSeriesHiddenAt(sIdx)) {
                      continue;
                    }
                    if (!s.showsPoints && !s.allowLineHover) continue;
                    final n = math.min(s.xs.length, s.ys.length);
                    for (var pIdx = 0; pIdx < n; pIdx++) {
                      final x = s.xs[pIdx];
                      final y = s.ys[pIdx];
                      if (!x.isFinite || !y.isFinite) continue;
                      final pt = layout.mapDomain(x, y);
                      if (!layout.plotRect.inflate(6.0).contains(pt)) continue;
                      final d = (pt - e.localPosition).distance;
                      final radius = s.showsPoints
                          ? math.max(
                              8.0 * scale,
                              (_resolvePointDiameter(s, pIdx, sizeExt.finite) *
                                          0.5 +
                                      4.0) *
                                  scale,
                            )
                          : 10.0 * scale;
                      if (d <= radius && d < bestDist) {
                        bestDist = d;
                        bestS = sIdx;
                        bestP = pIdx;
                        bestAnchor = pt;
                      }
                    }
                  }

                  if (bestS == null || bestP == null || bestAnchor == null) {
                    _controller.clearHover();
                  } else {
                    final payload = _buildTooltipForHit(
                      seriesList: allSeries,
                      seriesIndex: bestS,
                      pointIndex: bestP,
                      anchor: bestAnchor,
                      layout: layout,
                      globalTintExtent: tintExt.finite,
                    );
                    _controller.setHover(
                      localPosition: bestAnchor,
                      seriesIndex: bestS,
                      pointIndex: bestP,
                      tooltip: payload,
                    );
                  }
                },
                onExit: (_) => _controller.clearHover(),
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (PointerDownEvent e) {
                    if (widget.enableZoom &&
                        e.buttons == kPrimaryMouseButton &&
                        layout.plotRect.contains(e.localPosition)) {
                      final now = DateTime.now();
                      if (_lastPrimaryDownTime != null &&
                          _lastPrimaryDownPos != null &&
                          now
                                  .difference(_lastPrimaryDownTime!)
                                  .inMilliseconds <=
                              300 &&
                          (e.localPosition - _lastPrimaryDownPos!).distance <=
                              12.0) {
                        _lastPrimaryDownTime = null;
                        _lastPrimaryDownPos = null;
                        _controller.resetZoom();
                        return;
                      }
                      _lastPrimaryDownTime = now;
                      _lastPrimaryDownPos = e.localPosition;
                    }
                  },
                  onPointerSignal: (PointerSignalEvent signal) {
                    if (widget.enableZoom && signal is PointerScrollEvent) {
                      _controller.handleCartesianWheelZoom(
                        event: signal,
                        plotRect: layout.plotRect,
                        xScale: xScale,
                        yScale: yScale,
                      );
                    }
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: widget.enableZoom
                        ? (DragStartDetails d) {
                            if (!layout.plotRect.contains(d.localPosition)) {
                              return;
                            }
                            final pan =
                                HardwareKeyboard.instance.isShiftPressed &&
                                _controller.isZoomed;
                            _controller.beginDrag(d.localPosition, pan: pan);
                          }
                        : null,
                    onPanUpdate: widget.enableZoom
                        ? (DragUpdateDetails d) => _controller.updateDrag(
                            d.localPosition,
                            plotRect: layout.plotRect,
                            xScale: xScale,
                            yScale: yScale,
                          )
                        : null,
                    onPanEnd: widget.enableZoom
                        ? (_) => _controller.endCartesianDrag(
                            plotRect: layout.plotRect,
                            xScale: xScale,
                            yScale: yScale,
                          )
                        : null,
                    child: surface,
                  ),
                ),
              );

              return BuiChartSemantics.wrapChart(
                context: context,
                chartLabel: widget.semanticLabel,
                summaryValue: widget.semanticSummary,
                onResetZoom: _controller.isZoomed
                    ? _controller.resetZoom
                    : null,
                marks: semanticMarks,
                onKeyEvent: interactiveRefs.isEmpty
                    ? null
                    : (FocusNode _, KeyEvent event) =>
                          _controller.handlePointStepKey(
                            event,
                            pointCount: interactiveRefs.length,
                            onActivateIndex: (int idx) {
                              final ref = interactiveRefs[idx];
                              final s = allSeries[ref.seriesIndex];
                              final pt = layout.mapDomain(
                                s.xs[ref.pointIndex],
                                s.ys[ref.pointIndex],
                              );
                              final payload = _buildTooltipForHit(
                                seriesList: allSeries,
                                seriesIndex: ref.seriesIndex,
                                pointIndex: ref.pointIndex,
                                anchor: pt,
                                layout: layout,
                                globalTintExtent: tintExt.finite,
                              );
                              _controller.setHover(
                                localPosition: pt,
                                seriesIndex: ref.seriesIndex,
                                pointIndex: ref.pointIndex,
                                tooltip: payload,
                              );
                            },
                          ),
                child: surface,
              );
            },
          ),
        );

        if (legendWidget == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[canvasPane],
          );
        }
        if (widget.legend.isOnRight) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[canvasPane, legendWidget],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[canvasPane, legendWidget],
        );
      },
    );
  }
}

class _ScienceXyPainter extends CustomPainter {
  const _ScienceXyPainter({
    required this.layout,
    required this.xAxis,
    required this.yAxis,
    required this.seriesList,
    required this.isSeriesHiddenAt,
    required this.globalTintExtent,
    required this.globalSizeExtent,
    required this.hoveredSeries,
    required this.hoveredPoint,
    this.paintUnderlay,
    this.paintOverlay,
  });

  final BuiCartesianPlotLayout layout;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final List<ScienceXySeries> seriesList;
  final bool Function(int seriesIndex) isSeriesHiddenAt;
  final (double, double)? globalTintExtent;
  final (double, double)? globalSizeExtent;
  final int? hoveredSeries;
  final int? hoveredPoint;
  final void Function(Canvas canvas, BuiCartesianPlotLayout layout)?
  paintUnderlay;
  final void Function(Canvas canvas, BuiCartesianPlotLayout layout)?
  paintOverlay;

  @override
  void paint(Canvas canvas, Size size) {
    BuiAxesAndGridPainter.paintCartesianGrid(
      canvas,
      canvasBounds: layout.canvasBounds,
      plotRect: layout.plotRect,
      xAxis: xAxis,
      yAxis: yAxis,
      xLabels: layout.xLabels,
      yLabels: layout.yLabels,
      chartTheme: layout.chartTheme,
    );

    final scale = layout.chartTheme.metrics.scale;
    canvas
      ..save()
      ..clipRect(layout.plotRect);

    paintUnderlay?.call(canvas, layout);

    for (var sIdx = 0; sIdx < seriesList.length; sIdx++) {
      final s = seriesList[sIdx];
      if (s.hideFrom.viz || isSeriesHiddenAt(sIdx)) continue;
      final baseColor = s.color ?? layout.chartTheme.colors.series(sIdx);
      final n = math.min(s.xs.length, s.ys.length);

      if (s.showsLines && s.lineWidth > 0.0 && n > 1) {
        final path = Path();
        var open = false;
        var anySegment = false;
        for (var i = 0; i < n; i++) {
          final x = s.xs[i];
          final y = s.ys[i];
          if (!x.isFinite || !y.isFinite) {
            open = false;
            continue;
          }
          final pt = layout.mapDomain(x, y);
          if (!pt.dx.isFinite || !pt.dy.isFinite) {
            open = false;
            continue;
          }
          if (open) {
            path.lineTo(pt.dx, pt.dy);
            anySegment = true;
          } else {
            path.moveTo(pt.dx, pt.dy);
            open = true;
          }
        }
        if (anySegment) {
          BuiAxesAndGridPainter.paintStyledPath(
            canvas,
            path,
            color: baseColor,
            strokeWidth: s.lineWidth * scale,
            lineStyle: s.lineStyle,
          );
        }
      }

      if (s.showsPoints && n > 0) {
        final strokeW = s.pointStrokeWidth * scale;
        for (var i = 0; i < n; i++) {
          final x = s.xs[i];
          final y = s.ys[i];
          if (!x.isFinite || !y.isFinite) continue;
          final pt = layout.mapDomain(x, y);
          final diam =
              _ScienceXyCanvasState._resolvePointDiameter(
                s,
                i,
                globalSizeExtent,
              ) *
              scale;
          if (!layout.plotRect.inflate(diam).contains(pt)) continue;
          final rawColor = _ScienceXyCanvasState._resolvePointColor(
            s,
            sIdx,
            i,
            globalTintExtent,
            layout.chartTheme,
          );
          final fillColor = rawColor.a < 1.0
              ? rawColor
              : rawColor.withValues(alpha: s.fillOpacity.clamp(0.0, 1.0));
          final borderColor = strokeW > 0.0
              ? rawColor.withValues(alpha: 1.0)
              : null;
          BuiAxesAndGridPainter.paintPointMarker(
            canvas,
            pt,
            diameter: diam + strokeW,
            fill: fillColor,
            strokeColor: borderColor,
            strokeWidth: strokeW,
            shape: s.pointShape,
          );
        }
      }
    }

    if (hoveredSeries != null &&
        hoveredPoint != null &&
        hoveredSeries! < seriesList.length) {
      final hs = seriesList[hoveredSeries!];
      final pIdx = hoveredPoint!;
      if (pIdx < hs.xs.length && pIdx < hs.ys.length) {
        final hx = hs.xs[pIdx];
        final hy = hs.ys[pIdx];
        if (hx.isFinite && hy.isFinite) {
          final hPt = layout.mapDomain(hx, hy);
          final hDiam =
              (_ScienceXyCanvasState._resolvePointDiameter(
                    hs,
                    pIdx,
                    globalSizeExtent,
                  ) +
                  4.0) *
              scale;
          BuiAxesAndGridPainter.paintPointMarker(
            canvas,
            hPt,
            diameter: hDiam,
            fill: layout.chartTheme.colors.hover.withValues(alpha: 0.4),
            shape: hs.pointShape == BuiPointShape.square
                ? BuiPointShape.square
                : BuiPointShape.circle,
          );
        }
      }
    }

    paintOverlay?.call(canvas, layout);
    canvas.restore();

    BuiAxesAndGridPainter.paintCartesianAxesLabels(
      canvas,
      canvasBounds: layout.canvasBounds,
      plotRect: layout.plotRect,
      xAxis: xAxis,
      yAxis: yAxis,
      xLabels: layout.xLabels,
      yLabels: layout.yLabels,
      chartTheme: layout.chartTheme,
    );
  }

  @override
  bool shouldRepaint(_ScienceXyPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.xAxis != xAxis ||
      oldDelegate.yAxis != yAxis ||
      !listEquals(oldDelegate.seriesList, seriesList) ||
      oldDelegate.isSeriesHiddenAt != isSeriesHiddenAt ||
      oldDelegate.globalTintExtent != globalTintExtent ||
      oldDelegate.globalSizeExtent != globalSizeExtent ||
      oldDelegate.hoveredSeries != hoveredSeries ||
      oldDelegate.hoveredPoint != hoveredPoint ||
      oldDelegate.paintUnderlay != paintUnderlay ||
      oldDelegate.paintOverlay != paintOverlay;
}
