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

/// Stephen Few KPI bullet graph (`<Bullet>`, chart `#30`).
///
/// Ported from `addons/bui-charts/src/derived/category.rs` (`bullet`).
/// Layers up to 3 nested neutral qualitative bands (`[poor, fair, satisfactory]`),
/// a central actual [value] bar (`0.3` slot thickness), and a perpendicular
/// [target] marker tick (`0.6` slot thickness).
class BuiBullet<T> extends StatelessWidget {
  const BuiBullet({
    super.key,
    required this.data,
    required this.name,
    required this.value,
    this.target,
    this.ranges,
    this.color,
    this.targetColor,
    this.horizontal = true,
    this.valueAxis,
    this.tooltip = const BuiTooltipConfig.multi(),
    this.controller,
    this.semanticLabel = 'Bullet chart',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) value;
  final double Function(T row)? target;
  final List<double> Function(T row)? ranges;
  final Color? color;
  final Color? targetColor;
  final bool horizontal;
  final BuiAxisConfig? valueAxis;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  int? _slotAt(Offset localPos, BuiCartesianPlotLayout layout, int count) {
    if (count <= 0 || !layout.plotRect.contains(localPos)) return null;
    final domain = layout.unmapLocal(localPos);
    final raw = horizontal ? domain.$2 : domain.$1;
    final idx = raw.round();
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
    final values = <double>[for (final r in rows) value(r)];
    final targets = <double>[
      for (final r in rows) target != null ? target!(r) : double.nan,
    ];
    final bandLists = <List<double>>[
      for (final r in rows)
        if (ranges != null)
          () {
            final b = ranges!(r);
            return <double>[
              b.isNotEmpty ? b[0] : double.nan,
              b.length > 1 ? b[1] : double.nan,
              b.length > 2 ? b[2] : double.nan,
            ];
          }()
        else
          const <double>[double.nan, double.nan, double.nan],
    ];
    final count = names.length;
    final resolvedValueAxis = valueAxis ?? const BuiAxisConfig(min: 0.0);

    var valExt = BuiExtent.of(values).merge(BuiExtent.of(targets));
    for (final b in bandLists) {
      valExt = valExt.merge(BuiExtent.of(b));
    }
    if (resolvedValueAxis.min == null) {
      valExt = valExt.add(0.0);
    }

    final catExtent = (-0.5, count - 0.5);
    final resolvedValExtent = valExt.forScale(resolvedValueAxis.scale);
    final xAxis = horizontal
        ? resolvedValueAxis
        : BuiAxisConfig.categorical(names);
    final yAxis = horizontal
        ? BuiAxisConfig.categorical(names, reverse: true)
        : resolvedValueAxis;

    BuiTooltipPayload? buildTooltip(
      int slot,
      Offset anchor,
      BuiCartesianPlotLayout layout,
    ) {
      if (slot < 0 || slot >= count) return null;
      final val = values[slot];
      final goal = targets[slot];
      final b = bandLists[slot];
      final barColor = color ?? layout.chartTheme.colors.series(0);
      final tickColor = targetColor ?? layout.chartTheme.colors.bad;
      final valLabels = horizontal ? layout.xLabels : layout.yLabels;
      final valScale = horizontal ? layout.xScale : layout.yScale;
      final span = valScale.max - valScale.min;

      String fmt(double v) =>
          resolvedValueAxis.formatValue(v, step: valLabels.step, span: span);

      final pt = horizontal
          ? layout.mapDomain(
              val.isFinite ? val : valScale.baseline,
              slot.toDouble(),
            )
          : layout.mapDomain(
              slot.toDouble(),
              val.isFinite ? val : valScale.baseline,
            );

      return BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: layout.canvasBounds.size,
        title: names[slot],
        accentColor: barColor,
        crosshairX: horizontal ? null : pt.dx,
        crosshairY: horizontal ? pt.dy : null,
        rows: <BuiTooltipRow>[
          if (val.isFinite)
            BuiTooltipRow(
              color: barColor,
              label: 'Value',
              value: fmt(val),
              numericValue: val,
            ),
          if (goal.isFinite)
            BuiTooltipRow(
              color: tickColor,
              label: 'Target',
              value: fmt(goal),
              numericValue: goal,
            ),
          if (b[0].isFinite)
            BuiTooltipRow(
              color: layout.chartTheme.colors.neutral.withValues(alpha: 0.70),
              label: 'Poor',
              value: fmt(b[0]),
              numericValue: b[0],
            ),
          if (b[1].isFinite)
            BuiTooltipRow(
              color: layout.chartTheme.colors.neutral.withValues(alpha: 0.45),
              label: 'Fair',
              value: fmt(b[1]),
              numericValue: b[1],
            ),
          if (b[2].isFinite)
            BuiTooltipRow(
              color: layout.chartTheme.colors.neutral.withValues(alpha: 0.25),
              label: 'Satisfactory',
              value: fmt(b[2]),
              numericValue: b[2],
            ),
        ],
      );
    }

    return BuiCartesianChartScaffold(
      semanticLabel: semanticLabel,
      semanticSummary: '$count KPIs',
      xAxis: xAxis,
      yAxis: yAxis,
      xExtent: horizontal ? resolvedValExtent : catExtent,
      yExtent: horizontal ? catExtent : resolvedValExtent,
      exactX: !horizontal,
      exactY: horizontal,
      legendConfig: const BuiLegendConfig.hidden(),
      tooltipConfig: tooltip,
      selectionMode: horizontal ? BuiSelectionMode.x : BuiSelectionMode.y,
      controller: controller,
      pointCount: count,
      onActivatePointIndex:
          (
            int idx,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final v = values[idx].isFinite
                ? values[idx]
                : (horizontal ? layout.xScale : layout.yScale).baseline;
            final pt = horizontal
                ? layout.mapDomain(v, idx.toDouble())
                : layout.mapDomain(idx.toDouble(), v);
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
            final slotPx =
                (horizontal ? layout.plotRect.height : layout.plotRect.width) /
                math.max(1, count);
            final bandThick = math.max(4.0, slotPx * 0.75);
            final base = (horizontal ? layout.xScale : layout.yScale).min;
            for (var i = 0; i < count; i++) {
              final val = values[i];
              final goal = targets[i];
              final maxEdge = <double>[
                if (val.isFinite) val,
                if (goal.isFinite) goal,
                if (bandLists[i][2].isFinite) bandLists[i][2],
              ].fold<double>(base, math.max);
              final p0 = horizontal
                  ? layout.mapDomain(base, i.toDouble())
                  : layout.mapDomain(i.toDouble(), base);
              final p1 = horizontal
                  ? layout.mapDomain(maxEdge, i.toDouble())
                  : layout.mapDomain(i.toDouble(), maxEdge);
              final rect = horizontal
                  ? Rect.fromLTRB(
                      math.min(p0.dx, p1.dx),
                      p0.dy - bandThick * 0.5,
                      math.max(p0.dx, p1.dx),
                      p0.dy + bandThick * 0.5,
                    )
                  : Rect.fromLTRB(
                      p0.dx - bandThick * 0.5,
                      math.min(p0.dy, p1.dy),
                      p0.dx + bandThick * 0.5,
                      math.max(p0.dy, p1.dy),
                    );
              marks.add(
                BuiSemanticMark(
                  bounds: rect.intersect(layout.plotRect),
                  label: names[i],
                  value: goal.isFinite
                      ? 'Value: ${BuiChartFormat.trimmed(val)}, Target: ${BuiChartFormat.trimmed(goal)}'
                      : 'Value: ${BuiChartFormat.trimmed(val)}',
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
            final slotPx =
                (horizontal ? layout.plotRect.height : layout.plotRect.width) /
                math.max(1, count);
            final bandThick = math.min(
              200.0 * scale,
              math.max(4.0, slotPx * 0.75),
            );
            final barThick = math.min(
              200.0 * scale,
              math.max(2.0, slotPx * 0.30),
            );
            final tickSpan = math.min(
              200.0 * scale,
              math.max(4.0, slotPx * 0.60),
            );
            final tickThick = math.max(
              2.5 * scale,
              0.012 *
                  (horizontal ? layout.plotRect.width : layout.plotRect.height),
            );

            final neutral = layout.chartTheme.colors.neutral;
            final barColor = color ?? layout.chartTheme.colors.series(0);
            final tickColor = targetColor ?? layout.chartTheme.colors.bad;
            final valScale = horizontal ? layout.xScale : layout.yScale;
            final anchorVal = math.max(valScale.min, valScale.baseline);
            final activeSlot =
                ctrl.hoveredPointIndex ??
                (ctrl.hoverLocalPosition != null
                    ? _slotAt(ctrl.hoverLocalPosition!, layout, count)
                    : null);

            void drawBar(
              int slot,
              double fromVal,
              double toVal,
              double thick,
              Color c,
            ) {
              if (!toVal.isFinite) return;
              final p0 = horizontal
                  ? layout.mapDomain(fromVal, slot.toDouble())
                  : layout.mapDomain(slot.toDouble(), fromVal);
              final p1 = horizontal
                  ? layout.mapDomain(toVal, slot.toDouble())
                  : layout.mapDomain(slot.toDouble(), toVal);
              final rect = horizontal
                  ? Rect.fromLTRB(
                      math.min(p0.dx, p1.dx),
                      p0.dy - thick * 0.5,
                      math.max(p0.dx, p1.dx),
                      p0.dy + thick * 0.5,
                    )
                  : Rect.fromLTRB(
                      p0.dx - thick * 0.5,
                      math.min(p0.dy, p1.dy),
                      p0.dx + thick * 0.5,
                      math.max(p0.dy, p1.dy),
                    );
              canvas.drawRect(rect, Paint()..color = c);
            }

            for (var i = 0; i < count; i++) {
              final b = bandLists[i];
              // Nested qualitative bands: Satisfactory (lightest) -> Fair -> Poor (darkest).
              drawBar(
                i,
                anchorVal,
                b[2],
                bandThick,
                neutral.withValues(alpha: 0.25),
              );
              drawBar(
                i,
                anchorVal,
                b[1],
                bandThick,
                neutral.withValues(alpha: 0.45),
              );
              drawBar(
                i,
                anchorVal,
                b[0],
                bandThick,
                neutral.withValues(alpha: 0.70),
              );

              // Value bar.
              final effBarColor = activeSlot == i
                  ? BuiChartColorMath.lighter(barColor, 0.12)
                  : barColor;
              drawBar(i, anchorVal, values[i], barThick, effBarColor);

              // Target tick.
              final goal = targets[i];
              if (goal.isFinite) {
                final pt = horizontal
                    ? layout.mapDomain(goal, i.toDouble())
                    : layout.mapDomain(i.toDouble(), goal);
                final tickRect = horizontal
                    ? Rect.fromCenter(
                        center: pt,
                        width: tickThick,
                        height: tickSpan,
                      )
                    : Rect.fromCenter(
                        center: pt,
                        width: tickSpan,
                        height: tickThick,
                      );
                canvas.drawRect(tickRect, Paint()..color = tickColor);
              }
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
