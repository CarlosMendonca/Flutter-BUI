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
import 'category_legend_layout.dart';

/// Resolved rank matrix produced by [BuiBump.computeRanks].
@immutable
class BuiBumpRankTable {
  const BuiBumpRankTable({
    required this.items,
    required this.periods,
    required this.ranks,
    required this.scores,
  });

  /// Distinct item names in first-appearance order.
  final List<String> items;

  /// Sorted ascending period X values.
  final List<double> periods;

  /// `ranks[periodIdx][itemIdx]` (`1.0 .. items.length`, or `double.nan` if missing).
  final List<List<double>> ranks;

  /// Raw `scores[periodIdx][itemIdx]` (`double.nan` if missing).
  final List<List<double>> scores;
}

/// Multi-period rank evolution chart (`<Bump>`, chart `#27`).
///
/// Ported from `addons/bui-charts/src/derived/category.rs` (`bump`) and
/// Fritsch-Carlson monotone cubic smoothing (`trend/paint.rs` `smooth`).
/// Ranks items within each period (`1` at top via reversed Y axis) with
/// first-appearance tie-breaking, smooth S-curve crossings, and interactive
/// legend filtering that preserves underlying rank positions.
class BuiBump<T> extends StatelessWidget {
  const BuiBump({
    super.key,
    required this.data,
    required this.x,
    required this.name,
    required this.value,
    this.highestFirst = true,
    this.smooth = true,
    this.xAxis,
    this.legend = const BuiLegendConfig.list(
      placement: BuiLegendPlacement.right,
    ),
    this.tooltip = const BuiTooltipConfig.multi(sort: BuiSortOrder.ascending),
    this.controller,
    this.semanticLabel = 'Bump chart',
  });

  final BuiDataset<T> data;
  final double Function(T row) x;
  final String Function(T row) name;
  final double Function(T row) value;
  final bool highestFirst;
  final bool smooth;
  final BuiAxisConfig? xAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Computes per-period 1-based ranks matching `bump` in `derived/category.rs`.
  static BuiBumpRankTable computeRanks<T>({
    required List<T> rows,
    required double Function(T row) x,
    required String Function(T row) name,
    required double Function(T row) value,
    bool highestFirst = true,
  }) {
    final items = <String>[];
    final itemIndex = <String, int>{};
    final periods = <double>[];

    for (final row in rows) {
      final label = name(row);
      itemIndex.putIfAbsent(label, () {
        items.add(label);
        return items.length - 1;
      });
      final at = x(row);
      if (at.isFinite && !periods.any((double p) => (p - at).abs() < 1e-9)) {
        periods.add(at);
      }
    }
    periods.sort();

    final scores = <List<double>>[
      for (var p = 0; p < periods.length; p++)
        List<double>.filled(items.length, double.nan),
    ];
    for (final row in rows) {
      final col = itemIndex[name(row)];
      final at = x(row);
      if (col == null || !at.isFinite) continue;
      final pIdx = periods.indexWhere((double p) => (p - at).abs() < 1e-9);
      if (pIdx >= 0) {
        scores[pIdx][col] = value(row);
      }
    }

    final ranks = <List<double>>[];
    for (var p = 0; p < periods.length; p++) {
      final rowScores = scores[p];
      final present = <int>[
        for (var i = 0; i < items.length; i++)
          if (rowScores[i].isFinite) i,
      ];
      present.sort((int a, int b) {
        final cmp = rowScores[a].compareTo(rowScores[b]);
        final ordered = highestFirst ? -cmp : cmp;
        return ordered != 0 ? ordered : a.compareTo(b);
      });
      final periodRanks = List<double>.filled(items.length, double.nan);
      for (var r = 0; r < present.length; r++) {
        periodRanks[present[r]] = (r + 1).toDouble();
      }
      ranks.add(periodRanks);
    }

    return BuiBumpRankTable(
      items: items,
      periods: periods,
      ranks: ranks,
      scores: scores,
    );
  }

  /// Builds a Fritsch-Carlson monotone cubic Hermite path matching `smooth()`
  /// in `addons/bui-charts/src/trend/paint.rs`.
  static Path _buildRunPath(List<Offset> pts, {required bool smooth}) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (!smooth || pts.length < 2) {
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      return path;
    }
    if (pts.length == 2) {
      final a = pts[0];
      final b = pts[1];
      final midX = (a.dx + b.dx) * 0.5;
      path.cubicTo(midX, a.dy, midX, b.dy, b.dx, b.dy);
      return path;
    }

    (double, double) delta(int k) {
      final a = pts[k];
      final b = pts[k + 1];
      final dx = b.dx - a.dx;
      final slope = dx == 0.0 ? 0.0 : (b.dy - a.dy) / dx;
      return (dx, slope);
    }

    double tangent(int k) {
      if (k == 0) return delta(0).$2;
      if (k == pts.length - 1) return delta(pts.length - 2).$2;
      final (h0, d0) = delta(k - 1);
      final (h1, d1) = delta(k);
      if (d0 * d1 <= 0.0) return 0.0;
      return 3.0 * (h0 + h1) / ((2.0 * h1 + h0) / d0 + (h1 + 2.0 * h0) / d1);
    }

    var prevTan = tangent(0);
    for (var k = 0; k < pts.length - 1; k++) {
      final nextTan = tangent(k + 1);
      final a = pts[k];
      final b = pts[k + 1];
      final third = (b.dx - a.dx) / 3.0;
      path.cubicTo(
        a.dx + third,
        a.dy + prevTan * third,
        b.dx - third,
        b.dy - nextTan * third,
        b.dx,
        b.dy,
      );
      prevTan = nextTan;
    }
    return path;
  }

  int? _nearestPeriodIndex(
    Offset localPos,
    BuiCartesianPlotLayout layout,
    List<double> periods,
  ) {
    if (periods.isEmpty || !layout.plotRect.contains(localPos)) return null;
    var best = 0;
    var bestDist = double.infinity;
    for (var p = 0; p < periods.length; p++) {
      final px = layout.mapDomain(periods[p], 1.0).dx;
      final d = (px - localPos.dx).abs();
      if (d < bestDist) {
        bestDist = d;
        best = p;
      }
    }
    return best;
  }

  Widget _buildChart(BuildContext context, BoxConstraints constraints) {
    final rows = data.rows;
    final table = computeRanks(
      rows: rows,
      x: x,
      name: name,
      value: value,
      highestFirst: highestFirst,
    );

    if (table.items.isEmpty || table.periods.isEmpty) {
      return BuiCartesianChartScaffold(
        isEmpty: true,
        semanticLabel: semanticLabel,
        paintPlot: (_, _, _) {},
      );
    }

    final itemCount = table.items.length;
    final periodCount = table.periods.length;
    final resolvedXAxis = xAxis ?? const BuiAxisConfig(decimals: 0);
    final resolvedYAxis = BuiAxisConfig(
      reverse: true,
      min: 0.5,
      max: itemCount + 0.5,
      decimals: 0,
      label: 'Rank',
    );

    final xExtent = periodCount == 1
        ? (table.periods.first - 0.5, table.periods.first + 0.5)
        : (table.periods.first, table.periods.last);

    BuiTooltipPayload? buildTooltip(
      int pIdx,
      Offset anchor,
      BuiCartesianPlotLayout layout,
      Set<int> hidden,
    ) {
      if (pIdx < 0 || pIdx >= periodCount) return null;
      final periodVal = table.periods[pIdx];
      final periodPx = layout.mapDomain(periodVal, 1.0).dx;
      final title = resolvedXAxis.formatValue(
        periodVal,
        step: layout.xLabels.step,
        span: layout.xScale.max - layout.xScale.min,
      );
      final tipRows = <BuiTooltipRow>[];
      for (var i = 0; i < itemCount; i++) {
        if (hidden.contains(i)) continue;
        final rk = table.ranks[pIdx][i];
        if (!rk.isFinite) continue;
        final sc = table.scores[pIdx][i];
        tipRows.add(
          BuiTooltipRow(
            color: layout.chartTheme.colors.series(i),
            label: table.items[i],
            value: sc.isFinite
                ? '#${rk.round()} (${BuiChartFormat.trimmed(sc)})'
                : '#${rk.round()}',
            numericValue: rk,
          ),
        );
      }
      if (tipRows.isEmpty) return null;
      return BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: layout.canvasBounds.size,
        title: title,
        crosshairX: periodPx,
        rows: tipRows,
      );
    }

    return BuiCartesianChartScaffold(
      semanticLabel: semanticLabel,
      semanticSummary: '$itemCount contenders over $periodCount periods',
      xAxis: resolvedXAxis,
      yAxis: resolvedYAxis,
      xExtent: xExtent,
      yExtent: (0.5, itemCount + 0.5),
      exactX: true,
      exactY: true,
      legendConfig: resolveRightLegendWidth(context, legend, constraints),
      seriesCount: itemCount,
      legendEntriesBuilder: (BuiChartTheme t, Set<int> hidden) =>
          <BuiLegendSeriesEntry>[
            for (var i = 0; i < itemCount; i++)
              BuiLegendSeriesEntry(
                index: i,
                name: table.items[i],
                color: t.colors.series(i),
                hidden: hidden.contains(i),
                values: <double>[
                  for (var p = 0; p < periodCount; p++) table.ranks[p][i],
                ],
              ),
          ],
      tooltipConfig: tooltip,
      selectionMode: BuiSelectionMode.x,
      controller: controller,
      pointCount: periodCount,
      onActivatePointIndex:
          (
            int pIdx,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final anchor = Offset(
              layout.mapDomain(table.periods[pIdx], 1.0).dx,
              layout.plotRect.center.dy,
            );
            ctrl.setHover(
              localPosition: anchor,
              pointIndex: pIdx,
              tooltip: buildTooltip(pIdx, anchor, layout, ctrl.hiddenSeries),
            );
          },
      semanticMarksBuilder:
          (BuiCartesianPlotLayout layout, BuiChartInteractionController ctrl) {
            if (periodCount > 64) return const <BuiSemanticMark>[];
            final marks = <BuiSemanticMark>[];
            final bandW = math.max(
              10.0,
              layout.plotRect.width / math.max(1, periodCount),
            );
            for (var p = 0; p < periodCount; p++) {
              final px = layout.mapDomain(table.periods[p], 1.0).dx;
              final leaderIdx = table.ranks[p].indexWhere(
                (double r) => (r - 1.0).abs() < 1e-6,
              );
              final leader = leaderIdx >= 0 ? table.items[leaderIdx] : '';
              marks.add(
                BuiSemanticMark(
                  bounds: Rect.fromCenter(
                    center: Offset(px, layout.plotRect.center.dy),
                    width: bandW,
                    height: layout.plotRect.height,
                  ).intersect(layout.plotRect),
                  label:
                      'Period ${resolvedXAxis.formatValue(table.periods[p], step: layout.xLabels.step)}',
                  value: leader.isNotEmpty ? '#1 $leader' : null,
                ),
              );
            }
            return marks;
          },
      resolveHover:
          (
            Offset localPos,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final pIdx = _nearestPeriodIndex(localPos, layout, table.periods);
            if (pIdx == null) return null;
            return buildTooltip(pIdx, localPos, layout, ctrl.hiddenSeries);
          },
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final scale = layout.chartTheme.metrics.scale;
            final hidden = ctrl.hiddenSeries;

            for (var i = 0; i < itemCount; i++) {
              if (hidden.contains(i)) continue;
              final seriesColor = layout.chartTheme.colors.series(i);
              var currentRun = <Offset>[];

              void flushRun() {
                if (currentRun.length >= 2) {
                  final path = _buildRunPath(currentRun, smooth: smooth);
                  BuiAxesAndGridPainter.paintStyledPath(
                    canvas,
                    path,
                    color: seriesColor,
                    strokeWidth: 3.0 * scale,
                  );
                }
                currentRun = <Offset>[];
              }

              for (var p = 0; p < periodCount; p++) {
                final rk = table.ranks[p][i];
                if (rk.isFinite) {
                  currentRun.add(layout.mapDomain(table.periods[p], rk));
                } else {
                  flushRun();
                }
              }
              flushRun();
            }
          },
      paintForeground:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final scale = layout.chartTheme.metrics.scale;
            final diam = 11.0 * scale;
            final hidden = ctrl.hiddenSeries;
            final activePeriod =
                ctrl.hoveredPointIndex ??
                (ctrl.hoverLocalPosition != null
                    ? _nearestPeriodIndex(
                        ctrl.hoverLocalPosition!,
                        layout,
                        table.periods,
                      )
                    : null);
            final boundsCheck = layout.plotRect.inflate(2.0);

            for (var i = 0; i < itemCount; i++) {
              if (hidden.contains(i)) continue;
              final seriesColor = layout.chartTheme.colors.series(i);
              for (var p = 0; p < periodCount; p++) {
                final rk = table.ranks[p][i];
                if (!rk.isFinite) continue;
                final pt = layout.mapDomain(table.periods[p], rk);
                if (!boundsCheck.contains(pt)) continue;
                if (activePeriod == p) {
                  BuiAxesAndGridPainter.paintPointMarker(
                    canvas,
                    pt,
                    diameter: diam * 1.6,
                    fill: seriesColor.withValues(alpha: 0.30),
                    strokeColor: seriesColor,
                    strokeWidth: 1.2 * scale,
                  );
                }
                BuiAxesAndGridPainter.paintPointMarker(
                  canvas,
                  pt,
                  diameter: diam,
                  fill: seriesColor,
                );
              }
            }
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final listenable = data.listenable;
        if (listenable == null) {
          return _buildChart(context, constraints);
        }
        return ListenableBuilder(
          listenable: listenable,
          builder: (BuildContext context, _) =>
              _buildChart(context, constraints),
        );
      },
    );
  }
}
