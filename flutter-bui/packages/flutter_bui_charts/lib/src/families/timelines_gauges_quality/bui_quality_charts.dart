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

import 'package:flutter/widgets.dart';

import '../../core/core.dart';

BuiLegendConfig _normalizeLegend(BuiLegendConfig cfg) {
  if (!cfg.isOnRight || cfg.width != null) return cfg;
  return BuiLegendConfig(
    mode: cfg.mode,
    placement: cfg.placement,
    calcs: cfg.calcs,
    sortBy: cfg.sortBy,
    sortDesc: cfg.sortDesc,
    width: cfg.mode == BuiLegendMode.table ? 216.0 : 140.0,
    limit: cfg.limit,
    wrap: cfg.wrap,
  );
}

/// `#20` `pareto` (`<Pareto>`) — descending sorted category bars on the left
/// axis paired with a `0..100%` cumulative share curve and vital-few cutoff line
/// on the right axis.
///
/// Ported 1:1 from `addons/bui-charts/src/derived/category.rs` (`pareto`).
class BuiPareto<T> extends StatefulWidget {
  const BuiPareto({
    super.key,
    required this.data,
    required this.name,
    required this.value,
    this.threshold = 80.0,
    this.color,
    this.lineColor,
    this.showValues = false,
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.multi(),
    this.controller,
    this.semanticLabel = 'Pareto chart',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) value;
  final double threshold;
  final Color? color;
  final Color? lineColor;
  final bool showValues;
  final BuiAxisConfig yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  State<BuiPareto<T>> createState() => _BuiParetoState<T>();
}

class _BuiParetoState<T> extends State<BuiPareto<T>> {
  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiPareto<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.listenable != widget.data.listenable) {
      oldWidget.data.listenable?.removeListener(_onDataChanged);
      widget.data.listenable?.addListener(_onDataChanged);
    }
  }

  @override
  void dispose() {
    widget.data.listenable?.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.data.rows;
    if (rows.isEmpty) {
      return const BuiChartEmptyState();
    }

    final rawValues = <double>[for (final r in rows) widget.value(r)];
    final indices = List<int>.generate(rows.length, (int i) => i)
      ..sort((int a, int b) {
        final av = rawValues[a].isFinite
            ? rawValues[a]
            : double.negativeInfinity;
        final bv = rawValues[b].isFinite
            ? rawValues[b]
            : double.negativeInfinity;
        final cmp = bv.compareTo(av);
        return cmp != 0 ? cmp : a.compareTo(b);
      });

    var total = 0.0;
    for (final v in rawValues) {
      if (v.isFinite) total += v;
    }

    final names = <String>[];
    final sortedValues = <double>[];
    final cumulativePct = <double>[];
    var running = 0.0;
    var maxBar = 0.0;

    for (final idx in indices) {
      final v = rawValues[idx];
      names.add(widget.name(rows[idx]));
      sortedValues.add(v);
      if (v.isFinite) {
        running += math.max(0.0, v);
        if (v > maxBar) maxBar = v;
      }
      cumulativePct.add(total > 0.0 ? (running / total) * 100.0 : 0.0);
    }

    final chartTheme = BuiChartTheme.of(context);
    final colors = chartTheme.colors;
    final barColor = widget.color ?? colors.series(0);
    final cumColor = widget.lineColor ?? colors.series(1);
    final threshLabel = '${BuiChartFormat.trimmed(widget.threshold)} %';
    final scale = chartTheme.metrics.scale;

    final effYAxis = widget.yAxis.copyWith(
      softMin: widget.yAxis.softMin ?? 0.0,
    );
    final xAxis = BuiAxisConfig.categorical(names);
    final yUpper = maxBar > 0.0
        ? maxBar * (widget.showValues ? 1.12 : 1.02)
        : 1.0;

    BuiTooltipPayload buildSlotTooltip(
      int slotIdx,
      Offset anchor,
      BuiCartesianPlotLayout layout,
      BuiChartInteractionController ctrl,
    ) {
      final cx = layout.mapDomain(slotIdx.toDouble(), 0.0).dx;
      return BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: layout.canvasBounds.size,
        title: names[slotIdx],
        crosshairX: cx,
        rows: <BuiTooltipRow>[
          if (!ctrl.isSeriesHidden(0))
            BuiTooltipRow(
              color: barColor,
              label: 'Value',
              value: effYAxis.formatValue(sortedValues[slotIdx]),
              numericValue: sortedValues[slotIdx],
            ),
          if (!ctrl.isSeriesHidden(1))
            BuiTooltipRow(
              color: cumColor,
              label: 'Cumulative %',
              value: BuiChartFormat.percent(cumulativePct[slotIdx]),
              numericValue: cumulativePct[slotIdx],
            ),
          BuiTooltipRow(
            color: colors.bad,
            label: threshLabel,
            value: BuiChartFormat.percent(widget.threshold),
            numericValue: widget.threshold,
          ),
        ],
      );
    }

    return BuiCartesianChartScaffold(
      xAxis: xAxis,
      yAxis: effYAxis,
      xExtent: (-0.5, names.length - 0.5),
      yExtent: (0.0, yUpper),
      exactX: true,
      legendConfig: _normalizeLegend(widget.legend),
      seriesCount: 2,
      tooltipConfig: widget.tooltip,
      controller: widget.controller,
      rightAxisExtraWidth: 42.0 * scale,
      semanticLabel: widget.semanticLabel,
      semanticSummary:
          '${names.length} categories, top cause ${names.first} (${BuiChartFormat.percent(cumulativePct.first)})',
      pointCount: names.length,
      onActivatePointIndex:
          (
            int idx,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final pt = layout.mapDomain(idx.toDouble(), sortedValues[idx]);
            ctrl.setHover(
              localPosition: pt,
              pointIndex: idx,
              tooltip: buildSlotTooltip(idx, pt, layout, ctrl),
            );
          },
      legendEntriesBuilder: (BuiChartTheme t, Set<int> hidden) =>
          <BuiLegendSeriesEntry>[
            BuiLegendSeriesEntry(
              index: 0,
              name: 'Value',
              color: barColor,
              hidden: hidden.contains(0),
              values: sortedValues,
            ),
            BuiLegendSeriesEntry(
              index: 1,
              name: 'Cumulative %',
              color: cumColor,
              hidden: hidden.contains(1),
              values: cumulativePct,
              formatValue: BuiChartFormat.percent,
            ),
          ],
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final plot = layout.plotRect;
            final metrics = layout.chartTheme.metrics;
            final s = metrics.scale;
            double mapPctY(double pct) =>
                plot.bottom - plot.height * (pct / 100.0).clamp(0.0, 1.0);

            // 1. Bars on left axis.
            if (!ctrl.isSeriesHidden(0)) {
              final unitSpan =
                  (layout.mapDomain(1.0, 0.0).dx -
                          layout.mapDomain(0.0, 0.0).dx)
                      .abs();
              final barW = math.max(2.0, unitSpan * 0.7);
              final baseY = layout.mapDomain(0.0, layout.yScale.baseline).dy;
              final fontSize = 10.0 * s * metrics.textScale;

              for (var i = 0; i < sortedValues.length; i++) {
                final v = sortedValues[i];
                if (!v.isFinite) continue;
                final cx = layout.mapDomain(i.toDouble(), v).dx;
                final topY = layout.mapDomain(i.toDouble(), v).dy;
                final rect = Rect.fromLTRB(
                  cx - barW * 0.5,
                  math.min(topY, baseY),
                  cx + barW * 0.5,
                  math.max(topY, baseY),
                );
                canvas.drawRect(rect, Paint()..color = barColor);

                if (widget.showValues) {
                  final lblY = math.max(
                    plot.top + 2.0 * s,
                    rect.top - fontSize * 1.25 - 2.0 * s,
                  );
                  BuiAxesAndGridPainter.paintChartText(
                    canvas,
                    BuiChartFormat.trimmed(v),
                    Offset(cx, lblY),
                    metrics: metrics,
                    color: layout.chartTheme.frame.foreground,
                    fontSize: fontSize,
                    align: TextAlign.center,
                  );
                }
              }
            }

            // 2. Dashed threshold reference line on right % axis.
            final threshY = mapPctY(widget.threshold);
            final threshPath = Path()
              ..moveTo(plot.left, threshY)
              ..lineTo(plot.right, threshY);
            BuiAxesAndGridPainter.paintStyledPath(
              canvas,
              threshPath,
              color: layout.chartTheme.colors.bad,
              strokeWidth: 1.2 * s,
              lineStyle: BuiLineStyle.dash(<double>[6.0 * s, 4.0 * s]),
            );

            // 3. Cumulative % polyline + markers on right % axis.
            if (!ctrl.isSeriesHidden(1) && cumulativePct.isNotEmpty) {
              final linePath = Path();
              final pts = <Offset>[];
              for (var i = 0; i < cumulativePct.length; i++) {
                final pt = Offset(
                  layout.mapDomain(i.toDouble(), 0.0).dx,
                  mapPctY(cumulativePct[i]),
                );
                pts.add(pt);
                if (i == 0) {
                  linePath.moveTo(pt.dx, pt.dy);
                } else {
                  linePath.lineTo(pt.dx, pt.dy);
                }
              }
              BuiAxesAndGridPainter.paintStyledPath(
                canvas,
                linePath,
                color: cumColor,
                strokeWidth: 2.0 * s,
              );
              for (final pt in pts) {
                BuiAxesAndGridPainter.paintPointMarker(
                  canvas,
                  pt,
                  diameter: 6.0 * s,
                  fill: cumColor,
                );
              }
            }
          },
      paintForeground: (Canvas canvas, BuiCartesianPlotLayout layout, _) {
        final plot = layout.plotRect;
        final metrics = layout.chartTheme.metrics;
        final s = metrics.scale;
        final fontSize = BuiAxisLabelsLayout.textSize * s * metrics.textScale;
        final gap = BuiAxisLabelsLayout.textGap * s;
        final muted = layout.chartTheme.frame.mutedForeground;

        const pctTicks = <double>[0.0, 20.0, 40.0, 60.0, 80.0, 100.0];
        for (final t in pctTicks) {
          final py = plot.bottom - plot.height * (t / 100.0) - fontSize * 0.62;
          BuiAxesAndGridPainter.paintChartText(
            canvas,
            BuiChartFormat.percent(t),
            Offset(plot.right + gap * 2.0, py),
            metrics: metrics,
            color: muted,
            fontSize: fontSize,
          );
        }
      },
      resolveHover:
          (
            Offset localPos,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            if (names.isEmpty) return null;
            final (domX, _) = layout.unmapLocal(localPos);
            final idx = domX.round().clamp(0, names.length - 1);
            return buildSlotTooltip(idx, localPos, layout, ctrl);
          },
      semanticMarksBuilder:
          (BuiCartesianPlotLayout layout, BuiChartInteractionController ctrl) {
            if (names.length > 32) return const <BuiSemanticMark>[];
            final unitSpan =
                (layout.mapDomain(1.0, 0.0).dx - layout.mapDomain(0.0, 0.0).dx)
                    .abs();
            final barW = math.max(8.0, unitSpan * 0.7);
            final baseY = layout.mapDomain(0.0, layout.yScale.baseline).dy;
            return <BuiSemanticMark>[
              for (var i = 0; i < names.length; i++)
                () {
                  final idx = i;
                  final v = sortedValues[idx].isFinite
                      ? sortedValues[idx]
                      : 0.0;
                  final pt = layout.mapDomain(idx.toDouble(), v);
                  final rect = Rect.fromLTRB(
                    pt.dx - barW * 0.5,
                    math.min(pt.dy, baseY) - 4.0,
                    pt.dx + barW * 0.5,
                    math.max(pt.dy, baseY),
                  ).intersect(layout.plotRect);
                  return BuiSemanticMark(
                    bounds: rect,
                    label: names[idx],
                    value:
                        '${BuiChartFormat.trimmed(v)} (${BuiChartFormat.percent(cumulativePct[idx])} cumulative)',
                    onTap: () => ctrl.setHover(
                      localPosition: pt,
                      pointIndex: idx,
                      tooltip: buildSlotTooltip(idx, pt, layout, ctrl),
                    ),
                  );
                }(),
            ];
          },
    );
  }
}

/// `#22` `control-chart` (`<ControlChart>`) — Shewhart Individuals SPC chart
/// with moving-range `σ = MR̄ / 1.128`, `±Lσ` control limits, optional `±1σ`/`±2σ`
/// zones, and red out-of-control markers.
///
/// Ported 1:1 from `addons/bui-charts/src/derived/quality.rs` (`control_chart`).
class BuiControlChart<T> extends StatefulWidget {
  const BuiControlChart({
    super.key,
    required this.data,
    required this.x,
    required this.value,
    this.center,
    this.sigma,
    this.limit = 3.0,
    this.zones = false,
    this.color,
    this.xAxis,
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.multi(),
    this.onSelect,
    this.controller,
    this.semanticLabel = 'Control chart',
  });

  /// Expected moving-range divisor `d_2 = 1.128` for subgroup size `n = 2`.
  static const double d2Constant = 1.128;

  /// Estimates process `σ` from average consecutive moving range (`moving_sigma`).
  static double movingSigma(Iterable<double> values) {
    final finite = <double>[
      for (final v in values)
        if (v.isFinite) v,
    ];
    if (finite.length < 2) return 0.0;
    var sumRanges = 0.0;
    for (var i = 1; i < finite.length; i++) {
      sumRanges += (finite[i] - finite[i - 1]).abs();
    }
    return (sumRanges / (finite.length - 1)) / d2Constant;
  }

  final BuiDataset<T> data;
  final double Function(T row) x;
  final double Function(T row) value;
  final double? center;
  final double? sigma;
  final double limit;
  final bool zones;
  final Color? color;
  final BuiAxisConfig? xAxis;
  final BuiAxisConfig yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final ValueChanged<BuiSelectedRange>? onSelect;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  State<BuiControlChart<T>> createState() => _BuiControlChartState<T>();
}

class _BuiControlChartState<T> extends State<BuiControlChart<T>> {
  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiControlChart<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.listenable != widget.data.listenable) {
      oldWidget.data.listenable?.removeListener(_onDataChanged);
      widget.data.listenable?.addListener(_onDataChanged);
    }
  }

  @override
  void dispose() {
    widget.data.listenable?.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.data.rows;
    if (rows.isEmpty) {
      return const BuiChartEmptyState();
    }

    final xs = <double>[];
    final ys = <double>[];
    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (final r in rows) {
      final xv = widget.x(r);
      final yv = widget.value(r);
      xs.add(xv);
      ys.add(yv);
      if (xv.isFinite) {
        if (xv < minX) minX = xv;
        if (xv > maxX) maxX = xv;
      }
      if (yv.isFinite) {
        if (yv < minY) minY = yv;
        if (yv > maxY) maxY = yv;
      }
    }

    if (!minX.isFinite || !minY.isFinite) {
      return const BuiChartEmptyState();
    }

    final middle = widget.center ?? (BuiCalc.mean.apply(ys) ?? 0.0);
    final spread = widget.sigma ?? BuiControlChart.movingSigma(ys);
    final ucl = middle + widget.limit * spread;
    final lcl = middle - widget.limit * spread;

    minY = math.min(minY, lcl);
    maxY = math.max(maxY, ucl);
    if (widget.zones) {
      minY = math.min(minY, middle - 2.0 * spread);
      maxY = math.max(maxY, middle + 2.0 * spread);
    }
    final padY = (maxY - minY) > 0.0 ? (maxY - minY) * 0.08 : 1.0;

    final outIndices = <int>[
      for (var i = 0; i < ys.length; i++)
        if (ys[i].isFinite && (ys[i] > ucl || ys[i] < lcl)) i,
    ];

    final chartTheme = BuiChartTheme.of(context);
    final colors = chartTheme.colors;
    final lineColor = widget.color ?? colors.series(0);
    final effXAxis = widget.xAxis ?? BuiAxisConfig.time();

    BuiTooltipPayload buildSampleTooltip(
      int sampleIdx,
      Offset anchor,
      BuiCartesianPlotLayout layout,
      BuiChartInteractionController ctrl,
    ) {
      final xv = xs[sampleIdx];
      final yv = ys[sampleIdx];
      final isOut = yv.isFinite && (yv > ucl || yv < lcl);
      return BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: layout.canvasBounds.size,
        title: effXAxis.formatValue(xv),
        crosshairX: layout.mapDomain(xv, middle).dx,
        rows: <BuiTooltipRow>[
          if (!ctrl.isSeriesHidden(0))
            BuiTooltipRow(
              color: lineColor,
              label: 'Value',
              value: widget.yAxis.formatValue(yv),
              numericValue: yv,
              highlighted: isOut,
            ),
          if (!ctrl.isSeriesHidden(1))
            BuiTooltipRow(
              color: colors.neutral,
              label: 'Centre',
              value: widget.yAxis.formatValue(middle),
              numericValue: middle,
            ),
          if (!ctrl.isSeriesHidden(2))
            BuiTooltipRow(
              color: colors.bad,
              label: 'UCL',
              value: widget.yAxis.formatValue(ucl),
              numericValue: ucl,
            ),
          if (!ctrl.isSeriesHidden(3))
            BuiTooltipRow(
              color: colors.bad,
              label: 'LCL',
              value: widget.yAxis.formatValue(lcl),
              numericValue: lcl,
            ),
          if (isOut && !ctrl.isSeriesHidden(4))
            BuiTooltipRow(
              color: colors.bad,
              label: 'Out of control',
              value: widget.yAxis.formatValue(yv),
              numericValue: yv,
              highlighted: true,
            ),
        ],
      );
    }

    return BuiCartesianChartScaffold(
      xAxis: effXAxis,
      yAxis: widget.yAxis,
      xExtent: (minX, maxX),
      yExtent: (minY - padY, maxY + padY),
      exactX: true,
      legendConfig: _normalizeLegend(widget.legend),
      seriesCount: 5,
      tooltipConfig: widget.tooltip,
      onSelect: widget.onSelect,
      controller: widget.controller,
      semanticLabel: widget.semanticLabel,
      semanticSummary:
          '${ys.length} samples, centre ${BuiChartFormat.trimmed(middle)}, ${outIndices.length} out of control',
      pointCount: ys.length,
      onActivatePointIndex:
          (
            int idx,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final pt = layout.mapDomain(xs[idx], ys[idx]);
            ctrl.setHover(
              localPosition: pt,
              pointIndex: idx,
              tooltip: buildSampleTooltip(idx, pt, layout, ctrl),
            );
          },
      legendEntriesBuilder: (BuiChartTheme t, Set<int> hidden) =>
          <BuiLegendSeriesEntry>[
            BuiLegendSeriesEntry(
              index: 0,
              name: 'Value',
              color: lineColor,
              hidden: hidden.contains(0),
              values: ys,
            ),
            BuiLegendSeriesEntry(
              index: 1,
              name: 'Centre',
              color: t.colors.neutral,
              hidden: hidden.contains(1),
              values: <double>[middle],
            ),
            BuiLegendSeriesEntry(
              index: 2,
              name: 'UCL',
              color: t.colors.bad,
              hidden: hidden.contains(2),
              values: <double>[ucl],
            ),
            BuiLegendSeriesEntry(
              index: 3,
              name: 'LCL',
              color: t.colors.bad,
              hidden: hidden.contains(3),
              values: <double>[lcl],
            ),
            BuiLegendSeriesEntry(
              index: 4,
              name: 'Out of control',
              color: t.colors.bad,
              hidden: hidden.contains(4),
              values: <double>[for (final idx in outIndices) ys[idx]],
            ),
          ],
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final plot = layout.plotRect;
            final s = layout.chartTheme.metrics.scale;
            final tColors = layout.chartTheme.colors;

            void drawHorizontal(
              double yVal,
              Color c,
              BuiLineStyle style,
              double widthPx,
            ) {
              final py = layout.mapDomain(minX, yVal).dy;
              final p = Path()
                ..moveTo(plot.left, py)
                ..lineTo(plot.right, py);
              BuiAxesAndGridPainter.paintStyledPath(
                canvas,
                p,
                color: c,
                strokeWidth: widthPx,
                lineStyle: style,
              );
            }

            // 1. Optional ±1σ and ±2σ zones.
            if (widget.zones && spread > 0.0) {
              final zoneCol = tColors.neutral.withValues(alpha: 0.6);
              final dotStyle = BuiLineStyle.dot(4.0 * s);
              for (final mult in const <double>[1.0, -1.0, 2.0, -2.0]) {
                drawHorizontal(
                  middle + mult * spread,
                  zoneCol,
                  dotStyle,
                  1.1 * s,
                );
              }
            }

            // 2. Centre, UCL, LCL lines.
            if (!ctrl.isSeriesHidden(1)) {
              drawHorizontal(
                middle,
                tColors.neutral,
                const BuiLineStyle.solid(),
                1.5 * s,
              );
            }
            final dashStyle = BuiLineStyle.dash(<double>[6.0 * s, 4.0 * s]);
            if (!ctrl.isSeriesHidden(2)) {
              drawHorizontal(ucl, tColors.bad, dashStyle, 1.5 * s);
            }
            if (!ctrl.isSeriesHidden(3)) {
              drawHorizontal(lcl, tColors.bad, dashStyle, 1.5 * s);
            }

            // 3. Process measurements polyline.
            if (!ctrl.isSeriesHidden(0)) {
              final path = Path();
              var penDown = false;
              for (var i = 0; i < xs.length; i++) {
                if (!xs[i].isFinite || !ys[i].isFinite) {
                  penDown = false;
                  continue;
                }
                final pt = layout.mapDomain(xs[i], ys[i]);
                if (!penDown) {
                  path.moveTo(pt.dx, pt.dy);
                  penDown = true;
                } else {
                  path.lineTo(pt.dx, pt.dy);
                }
              }
              BuiAxesAndGridPainter.paintStyledPath(
                canvas,
                path,
                color: lineColor,
                strokeWidth: 1.5 * s,
              );
            }

            // 4. Out-of-control violation dots.
            if (!ctrl.isSeriesHidden(4)) {
              for (final idx in outIndices) {
                final pt = layout.mapDomain(xs[idx], ys[idx]);
                BuiAxesAndGridPainter.paintPointMarker(
                  canvas,
                  pt,
                  diameter: 9.0 * s,
                  fill: tColors.bad,
                  strokeColor: layout.chartTheme.frame.background,
                  strokeWidth: 1.2 * s,
                );
              }
            }
          },
      resolveHover:
          (
            Offset localPos,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final (domX, _) = layout.unmapLocal(localPos);
            int? bestIdx;
            var bestDist = double.infinity;
            for (var i = 0; i < xs.length; i++) {
              if (!xs[i].isFinite || !ys[i].isFinite) continue;
              final d = (xs[i] - domX).abs();
              if (d < bestDist) {
                bestDist = d;
                bestIdx = i;
              }
            }
            if (bestIdx == null) return null;
            return buildSampleTooltip(bestIdx, localPos, layout, ctrl);
          },
    );
  }
}

/// `#23` `bland-altman` (`<BlandAltman>`) — method-agreement difference vs.
/// mean scatter plot with bias line and `±z·SD` limits of agreement.
///
/// Ported 1:1 from `addons/bui-charts/src/derived/quality.rs` (`bland_altman`).
class BuiBlandAltman<T> extends StatefulWidget {
  const BuiBlandAltman({
    super.key,
    required this.data,
    required this.a,
    required this.b,
    this.agreement = 1.96,
    this.aLabel = 'A',
    this.bLabel = 'B',
    this.color,
    this.xAxis,
    this.yAxis,
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.onSelect,
    this.controller,
    this.semanticLabel = 'Bland-Altman plot',
  });

  final BuiDataset<T> data;
  final double Function(T row) a;
  final double Function(T row) b;
  final double agreement;
  final String aLabel;
  final String bLabel;
  final Color? color;
  final BuiAxisConfig? xAxis;
  final BuiAxisConfig? yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final ValueChanged<BuiSelectedRange>? onSelect;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  State<BuiBlandAltman<T>> createState() => _BuiBlandAltmanState<T>();
}

class _BuiBlandAltmanState<T> extends State<BuiBlandAltman<T>> {
  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiBlandAltman<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.listenable != widget.data.listenable) {
      oldWidget.data.listenable?.removeListener(_onDataChanged);
      widget.data.listenable?.addListener(_onDataChanged);
    }
  }

  @override
  void dispose() {
    widget.data.listenable?.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  static double _sampleStdDev(List<double> values, double meanVal) {
    if (values.length < 2 || !meanVal.isFinite) return 0.0;
    var sq = 0.0;
    for (final v in values) {
      final d = v - meanVal;
      sq += d * d;
    }
    return math.sqrt(sq / (values.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.data.rows;
    if (rows.isEmpty) {
      return const BuiChartEmptyState();
    }

    final means = <double>[];
    final diffs = <double>[];
    var minMean = double.infinity;
    var maxMean = double.negativeInfinity;
    var minDiff = double.infinity;
    var maxDiff = double.negativeInfinity;

    for (final r in rows) {
      final av = widget.a(r);
      final bv = widget.b(r);
      if (!av.isFinite || !bv.isFinite) continue;
      final m = (av + bv) * 0.5;
      final d = av - bv;
      means.add(m);
      diffs.add(d);
      if (m < minMean) minMean = m;
      if (m > maxMean) maxMean = m;
      if (d < minDiff) minDiff = d;
      if (d > maxDiff) maxDiff = d;
    }

    if (means.isEmpty) {
      return const BuiChartEmptyState();
    }

    final bias = BuiCalc.mean.apply(diffs) ?? 0.0;
    final sd = _sampleStdDev(diffs, bias);
    final upperLoa = bias + widget.agreement * sd;
    final lowerLoa = bias - widget.agreement * sd;

    minDiff = math.min(minDiff, lowerLoa);
    maxDiff = math.max(maxDiff, upperLoa);
    final padY = (maxDiff - minDiff) > 0.0 ? (maxDiff - minDiff) * 0.08 : 1.0;

    final chartTheme = BuiChartTheme.of(context);
    final colors = chartTheme.colors;
    final dotColor = widget.color ?? colors.series(0);
    final zStr = BuiChartFormat.trimmed(widget.agreement);
    final upperLabel = '+$zStr SD';
    final lowerLabel = '−$zStr SD';

    final effXAxis =
        widget.xAxis ??
        BuiAxisConfig(label: 'Mean of ${widget.aLabel} and ${widget.bLabel}');
    final effYAxis =
        widget.yAxis ??
        BuiAxisConfig(label: '${widget.aLabel} − ${widget.bLabel}');

    BuiTooltipPayload buildPairTooltip(
      int pairIdx,
      Offset anchor,
      BuiCartesianPlotLayout layout,
    ) {
      final m = means[pairIdx];
      final d = diffs[pairIdx];
      return BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: layout.canvasBounds.size,
        title: 'Pair ${pairIdx + 1}',
        accentColor: dotColor,
        rows: <BuiTooltipRow>[
          BuiTooltipRow(
            color: dotColor,
            label: 'Mean',
            value: BuiChartFormat.trimmed(m),
            numericValue: m,
          ),
          BuiTooltipRow(
            color: dotColor,
            label: '${widget.aLabel} − ${widget.bLabel}',
            value: BuiChartFormat.trimmed(d),
            numericValue: d,
          ),
          BuiTooltipRow(
            color: colors.neutral,
            label: 'Bias',
            value: BuiChartFormat.trimmed(bias),
            numericValue: bias,
          ),
          BuiTooltipRow(
            color: colors.bad,
            label: 'Limits',
            value:
                '${BuiChartFormat.trimmed(lowerLoa)} .. ${BuiChartFormat.trimmed(upperLoa)}',
          ),
        ],
      );
    }

    return BuiCartesianChartScaffold(
      xAxis: effXAxis,
      yAxis: effYAxis,
      xExtent: (minMean, maxMean),
      yExtent: (minDiff - padY, maxDiff + padY),
      selectionMode: BuiSelectionMode.xy,
      legendConfig: _normalizeLegend(widget.legend),
      seriesCount: 4,
      tooltipConfig: widget.tooltip,
      onSelect: widget.onSelect,
      controller: widget.controller,
      semanticLabel: widget.semanticLabel,
      semanticSummary:
          '${means.length} pairs, bias ${BuiChartFormat.trimmed(bias)}, limits ${BuiChartFormat.trimmed(lowerLoa)} to ${BuiChartFormat.trimmed(upperLoa)}',
      pointCount: means.length,
      onActivatePointIndex:
          (
            int idx,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final pt = layout.mapDomain(means[idx], diffs[idx]);
            ctrl.setHover(
              localPosition: pt,
              pointIndex: idx,
              tooltip: buildPairTooltip(idx, pt, layout),
            );
          },
      legendEntriesBuilder: (BuiChartTheme t, Set<int> hidden) =>
          <BuiLegendSeriesEntry>[
            BuiLegendSeriesEntry(
              index: 0,
              name: 'Differences',
              color: dotColor,
              hidden: hidden.contains(0),
              values: diffs,
            ),
            BuiLegendSeriesEntry(
              index: 1,
              name: 'Bias',
              color: t.colors.neutral,
              hidden: hidden.contains(1),
              values: <double>[bias],
            ),
            BuiLegendSeriesEntry(
              index: 2,
              name: upperLabel,
              color: t.colors.bad,
              hidden: hidden.contains(2),
              values: <double>[upperLoa],
            ),
            BuiLegendSeriesEntry(
              index: 3,
              name: lowerLabel,
              color: t.colors.bad,
              hidden: hidden.contains(3),
              values: <double>[lowerLoa],
            ),
          ],
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final s = layout.chartTheme.metrics.scale;
            final tColors = layout.chartTheme.colors;

            void drawSegment(double yVal, Color c, BuiLineStyle style) {
              final p0 = layout.mapDomain(minMean, yVal);
              final p1 = layout.mapDomain(maxMean, yVal);
              final p = Path()
                ..moveTo(p0.dx, p0.dy)
                ..lineTo(p1.dx, p1.dy);
              BuiAxesAndGridPainter.paintStyledPath(
                canvas,
                p,
                color: c,
                strokeWidth: 1.5 * s,
                lineStyle: style,
              );
            }

            if (!ctrl.isSeriesHidden(1)) {
              drawSegment(bias, tColors.neutral, const BuiLineStyle.solid());
            }
            final dashStyle = BuiLineStyle.dash(<double>[6.0 * s, 4.0 * s]);
            if (!ctrl.isSeriesHidden(2)) {
              drawSegment(upperLoa, tColors.bad, dashStyle);
            }
            if (!ctrl.isSeriesHidden(3)) {
              drawSegment(lowerLoa, tColors.bad, dashStyle);
            }

            if (!ctrl.isSeriesHidden(0)) {
              final hoveredIdx = ctrl.hoveredPointIndex;
              for (var i = 0; i < means.length; i++) {
                final pt = layout.mapDomain(means[i], diffs[i]);
                final isHovered = hoveredIdx == i;
                BuiAxesAndGridPainter.paintPointMarker(
                  canvas,
                  pt,
                  diameter: (isHovered ? 8.5 : 6.0) * s,
                  fill: dotColor.withValues(alpha: 0.88),
                  strokeColor: isHovered
                      ? layout.chartTheme.frame.foreground
                      : null,
                  strokeWidth: 1.4 * s,
                );
              }
            }
          },
      resolveHover:
          (
            Offset localPos,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            if (ctrl.isSeriesHidden(0)) return null;
            int? bestIdx;
            var bestDist = 36.0 * layout.chartTheme.metrics.scale;
            for (var i = 0; i < means.length; i++) {
              final pt = layout.mapDomain(means[i], diffs[i]);
              final dist = (pt - localPos).distance;
              if (dist < bestDist) {
                bestDist = dist;
                bestIdx = i;
              }
            }
            if (bestIdx == null) return null;
            return buildPairTooltip(bestIdx, localPos, layout);
          },
    );
  }
}
