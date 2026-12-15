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

/// Inverse-variance pooled meta-analysis summary produced by
/// [BuiForest.poolInverseVariance].
@immutable
class BuiForestPooledSummary {
  const BuiForestPooledSummary({
    required this.estimate,
    required this.low,
    required this.high,
    required this.totalWeight,
  });

  final double estimate;
  final double low;
  final double high;
  final double totalWeight;
}

/// Meta-analysis / confidence-interval forest plot (`<Forest>`, chart `#33`).
///
/// Ported from `addons/bui-charts/src/derived/category.rs` (`forest`).
/// Renders one study row per item from top to bottom with a dashed vertical
/// line of no effect at [nullValue], horizontal confidence-interval whiskers
/// `[low, high]`, and weighted squares (`[6..20]px`) at [estimate] (or pooled
/// diamonds when [isSummary] returns `true`). Supports linear and logarithmic
/// (`BuiScaleKind.log(base: 10)`) value axes.
class BuiForest<T> extends StatelessWidget {
  const BuiForest({
    super.key,
    required this.data,
    required this.name,
    required this.estimate,
    required this.low,
    required this.high,
    this.weight,
    this.nullValue = 0.0,
    this.color,
    this.valueAxis = const BuiAxisConfig(),
    this.isSummary,
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Forest plot',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) estimate;
  final double Function(T row) low;
  final double Function(T row) high;
  final double Function(T row)? weight;
  final double nullValue;
  final Color? color;
  final BuiAxisConfig valueAxis;
  final bool Function(T row)? isSummary;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Computes fixed-effect inverse-variance pooled summary (`z = 1.96`) on
  /// either linear scale (`logScale: false`) or log-ratio scale (`logScale: true`).
  static BuiForestPooledSummary? poolInverseVariance<T>({
    required List<T> rows,
    required double Function(T row) estimate,
    required double Function(T row) low,
    required double Function(T row) high,
    bool logScale = false,
  }) {
    var sumW = 0.0;
    var sumWY = 0.0;
    for (final r in rows) {
      final est = estimate(r);
      final lo = low(r);
      final hi = high(r);
      if (!est.isFinite || !lo.isFinite || !hi.isFinite || hi <= lo) continue;
      if (logScale && (est <= 0.0 || lo <= 0.0 || hi <= 0.0)) continue;
      final y = logScale ? math.log(est) : est;
      final se = logScale
          ? (math.log(hi) - math.log(lo)) / (2.0 * 1.96)
          : (hi - lo) / (2.0 * 1.96);
      if (se <= 1e-12) continue;
      final w = 1.0 / (se * se);
      sumW += w;
      sumWY += w * y;
    }
    if (sumW <= 0.0) return null;
    final pooledY = sumWY / sumW;
    final pooledSe = math.sqrt(1.0 / sumW);
    final loY = pooledY - 1.96 * pooledSe;
    final hiY = pooledY + 1.96 * pooledSe;
    return BuiForestPooledSummary(
      estimate: logScale ? math.exp(pooledY) : pooledY,
      low: logScale ? math.exp(loY) : loY,
      high: logScale ? math.exp(hiY) : hiY,
      totalWeight: sumW,
    );
  }

  int? _slotAt(Offset localPos, BuiCartesianPlotLayout layout, int count) {
    if (count <= 0 || !layout.plotRect.contains(localPos)) return null;
    final rawY = layout.unmapLocal(localPos).$2;
    final idx = rawY.round();
    return (idx >= 0 && idx < count) ? idx : null;
  }

  Widget _buildChart(BuildContext context) {
    final rows = data.rows;
    if (rows.isEmpty) {
      return BuiCartesianChartScaffold(
        isEmpty: true,
        semanticLabel: semanticLabel,
        paintPlot: (_, _, _) {},
      );
    }

    final names = <String>[for (final r in rows) name(r)];
    final estimates = <double>[for (final r in rows) estimate(r)];
    final lows = <double>[for (final r in rows) low(r)];
    final highs = <double>[for (final r in rows) high(r)];
    final weights = <double>[
      for (final r in rows) weight != null ? weight!(r) : 1.0,
    ];
    final summaries = <bool>[
      for (var i = 0; i < rows.length; i++)
        isSummary != null
            ? isSummary!(rows[i])
            : (names[i].toLowerCase() == 'overall' ||
                  names[i].toLowerCase() == 'pooled'),
    ];
    final count = names.length;

    var minW = double.infinity;
    var maxW = double.negativeInfinity;
    for (final w in weights) {
      if (w.isFinite) {
        if (w < minW) minW = w;
        if (w > maxW) maxW = w;
      }
    }

    double squareSizeFor(int index) {
      if (weight == null || !maxW.isFinite || (maxW - minW).abs() < 1e-12) {
        return 9.0;
      }
      final w = weights[index];
      if (!w.isFinite) return 9.0;
      final t = ((w - minW) / (maxW - minW)).clamp(0.0, 1.0);
      return 6.0 + 14.0 * t;
    }

    final xExt = BuiExtent.of(
      estimates,
    ).merge(BuiExtent.of(lows)).merge(BuiExtent.of(highs)).add(nullValue);

    final yAxis = BuiAxisConfig.categorical(names, reverse: true);

    BuiTooltipPayload? buildTooltip(
      int slot,
      Offset anchor,
      BuiCartesianPlotLayout layout,
    ) {
      if (slot < 0 || slot >= count) return null;
      final est = estimates[slot];
      final lo = lows[slot];
      final hi = highs[slot];
      if (!est.isFinite) return null;
      final tint = color ?? layout.chartTheme.colors.series(0);
      final span = layout.xScale.max - layout.xScale.min;
      final step = layout.xLabels.step;

      String fmt(double v) => valueAxis.formatValue(v, step: step, span: span);

      final pt = layout.mapDomain(est, slot.toDouble());
      return BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: layout.canvasBounds.size,
        title: names[slot],
        accentColor: tint,
        crosshairY: pt.dy,
        rows: <BuiTooltipRow>[
          BuiTooltipRow(
            color: tint,
            label: 'Estimate',
            value: fmt(est),
            numericValue: est,
          ),
          if (lo.isFinite && hi.isFinite)
            BuiTooltipRow(label: 'Interval', value: '[${fmt(lo)}, ${fmt(hi)}]'),
          if (weight != null && weights[slot].isFinite)
            BuiTooltipRow(
              label: 'Weight',
              value: BuiChartFormat.trimmed(weights[slot]),
              numericValue: weights[slot],
            ),
        ],
      );
    }

    return BuiCartesianChartScaffold(
      semanticLabel: semanticLabel,
      semanticSummary: '$count studies',
      xAxis: valueAxis,
      yAxis: yAxis,
      xExtent: xExt.forScale(valueAxis.scale),
      yExtent: (-0.5, count - 0.5),
      exactY: true,
      legendConfig: const BuiLegendConfig.hidden(),
      tooltipConfig: tooltip,
      selectionMode: BuiSelectionMode.x,
      controller: controller,
      pointCount: count,
      onActivatePointIndex:
          (
            int idx,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            if (!estimates[idx].isFinite) return;
            final pt = layout.mapDomain(estimates[idx], idx.toDouble());
            ctrl.setHover(
              localPosition: pt,
              pointIndex: idx,
              tooltip: buildTooltip(idx, pt, layout),
            );
          },
      semanticMarksBuilder:
          (BuiCartesianPlotLayout layout, BuiChartInteractionController _) {
            if (count > 64) return const <BuiSemanticMark>[];
            final marks = <BuiSemanticMark>[];
            for (var i = 0; i < count; i++) {
              final est = estimates[i];
              final lo = lows[i];
              final hi = highs[i];
              if (!est.isFinite || !lo.isFinite || !hi.isFinite) continue;
              final pLo = layout.mapDomain(lo, i.toDouble());
              final pHi = layout.mapDomain(hi, i.toDouble());
              if (!pLo.dx.isFinite || !pHi.dx.isFinite) continue;
              marks.add(
                BuiSemanticMark(
                  bounds: Rect.fromLTRB(
                    math.min(pLo.dx, pHi.dx),
                    pLo.dy - 8.0,
                    math.max(pLo.dx, pHi.dx),
                    pLo.dy + 8.0,
                  ).intersect(layout.plotRect),
                  label: names[i],
                  value:
                      '${BuiChartFormat.trimmed(est)} [${BuiChartFormat.trimmed(lo)}, ${BuiChartFormat.trimmed(hi)}]',
                ),
              );
            }
            return marks;
          },
      resolveHover:
          (
            Offset localPos,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController _,
          ) {
            final slot = _slotAt(localPos, layout, count);
            if (slot == null) return null;
            return buildTooltip(slot, localPos, layout);
          },
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final scale = layout.chartTheme.metrics.scale;
            final tint = color ?? layout.chartTheme.colors.series(0);
            final activeSlot =
                ctrl.hoveredPointIndex ??
                (ctrl.hoverLocalPosition != null
                    ? _slotAt(ctrl.hoverLocalPosition!, layout, count)
                    : null);

            // Dashed vertical reference line of no effect.
            final nullPt = layout.mapDomain(nullValue, 0.0);
            if (nullPt.dx.isFinite &&
                nullPt.dx >= layout.plotRect.left - 1.0 &&
                nullPt.dx <= layout.plotRect.right + 1.0) {
              final refPath = Path()
                ..moveTo(nullPt.dx, layout.plotRect.top)
                ..lineTo(nullPt.dx, layout.plotRect.bottom);
              BuiAxesAndGridPainter.paintStyledPath(
                canvas,
                refPath,
                color: layout.chartTheme.colors.neutral,
                strokeWidth: 1.0 * scale,
                lineStyle: const BuiLineStyle.dash(<double>[4.0, 4.0]),
              );
            }

            final whiskerPaint = Paint()
              ..color = tint
              ..strokeWidth = 1.5 * scale
              ..strokeCap = StrokeCap.round;

            for (var i = 0; i < count; i++) {
              final est = estimates[i];
              final lo = lows[i];
              final hi = highs[i];
              if (!est.isFinite) continue;
              final ptEst = layout.mapDomain(est, i.toDouble());
              if (!ptEst.dx.isFinite || !ptEst.dy.isFinite) continue;

              if (summaries[i] && lo.isFinite && hi.isFinite) {
                final ptLo = layout.mapDomain(lo, i.toDouble());
                final ptHi = layout.mapDomain(hi, i.toDouble());
                if (ptLo.dx.isFinite && ptHi.dx.isFinite) {
                  final halfH = 6.5 * scale;
                  final diamond = Path()
                    ..moveTo(ptLo.dx, ptEst.dy)
                    ..lineTo(ptEst.dx, ptEst.dy - halfH)
                    ..lineTo(ptHi.dx, ptEst.dy)
                    ..lineTo(ptEst.dx, ptEst.dy + halfH)
                    ..close();
                  canvas.drawPath(
                    diamond,
                    Paint()
                      ..color = activeSlot == i
                          ? BuiChartColorMath.lighter(tint, 0.14)
                          : tint,
                  );
                  continue;
                }
              }

              if (lo.isFinite && hi.isFinite) {
                final ptLo = layout.mapDomain(lo, i.toDouble());
                final ptHi = layout.mapDomain(hi, i.toDouble());
                if (ptLo.dx.isFinite && ptHi.dx.isFinite) {
                  canvas.drawLine(ptLo, ptHi, whiskerPaint);
                }
              }

              final side = squareSizeFor(i) * scale;
              if (activeSlot == i) {
                BuiAxesAndGridPainter.paintPointMarker(
                  canvas,
                  ptEst,
                  diameter: side + 5.0 * scale,
                  fill: tint.withValues(alpha: 0.28),
                  strokeColor: tint,
                  strokeWidth: 1.2 * scale,
                  shape: BuiPointShape.square,
                );
              }
              BuiAxesAndGridPainter.paintPointMarker(
                canvas,
                ptEst,
                diameter: side,
                fill: tint,
                shape: BuiPointShape.square,
              );
            }
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) {
      return _buildChart(context);
    }
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, _) => _buildChart(context),
    );
  }
}
