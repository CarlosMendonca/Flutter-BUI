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

/// Centered conversion-stage funnel chart (`<Funnel>`, chart `#31`).
///
/// Ported from `addons/bui-charts/src/derived/category.rs` (`funnel`).
/// Centers each stage bar around `widest / 2` (`offset_i = (widest - v_i) / 2`)
/// at `85%` slot thickness, hiding the numeric value axis while keeping stage
/// category labels and optional value callouts.
class BuiFunnel<T> extends StatelessWidget {
  const BuiFunnel({
    super.key,
    required this.data,
    required this.name,
    required this.value,
    this.showValues = true,
    this.horizontal = true,
    this.color,
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Funnel chart',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) value;
  final bool showValues;
  final bool horizontal;
  final Color? color;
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
    final count = names.length;
    var widest = 0.0;
    for (final v in values) {
      if (v.isFinite && v > widest) widest = v;
    }
    if (widest <= 0.0) widest = 1.0;

    final hiddenValAxis = BuiAxisConfig(
      placement: BuiAxisPlacement.hidden,
      min: 0.0,
      max: widest,
      grid: false,
    );
    final catAxis = BuiAxisConfig.categorical(names, reverse: horizontal);

    final xAxis = horizontal ? hiddenValAxis : catAxis;
    final yAxis = horizontal ? catAxis : hiddenValAxis;
    final valExtent = (0.0, widest);
    final catExtent = (-0.5, count - 0.5);

    BuiTooltipPayload? buildTooltip(
      int slot,
      Offset anchor,
      BuiCartesianPlotLayout layout,
    ) {
      if (slot < 0 || slot >= count) return null;
      final val = values[slot];
      if (!val.isFinite) return null;
      final stageColor = color ?? layout.chartTheme.colors.series(slot);
      final topVal = values.first.isFinite && values.first > 0
          ? values.first
          : widest;
      final prevVal =
          (slot > 0 && values[slot - 1].isFinite && values[slot - 1] > 0)
          ? values[slot - 1]
          : null;

      return BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: layout.canvasBounds.size,
        title: names[slot],
        accentColor: stageColor,
        rows: <BuiTooltipRow>[
          BuiTooltipRow(
            color: stageColor,
            label: 'Count',
            value: BuiChartFormat.grouped(val),
            numericValue: val,
          ),
          BuiTooltipRow(
            label: 'Of start',
            value: '${BuiChartFormat.fixed(val / topVal * 100.0, 1)}%',
            numericValue: val / topVal * 100.0,
          ),
          if (prevVal != null)
            BuiTooltipRow(
              label: 'Step conversion',
              value: '${BuiChartFormat.fixed(val / prevVal * 100.0, 1)}%',
              numericValue: val / prevVal * 100.0,
            ),
        ],
      );
    }

    Rect stageRect(int slot, BuiCartesianPlotLayout layout) {
      final val = values[slot].isFinite ? math.max(0.0, values[slot]) : 0.0;
      final offset = (widest - val) * 0.5;
      final slotPx =
          (horizontal ? layout.plotRect.height : layout.plotRect.width) /
          math.max(1, count);
      final barThick = math.max(2.0, slotPx * 0.85);
      if (horizontal) {
        final p0 = layout.mapDomain(offset, slot.toDouble());
        final p1 = layout.mapDomain(offset + val, slot.toDouble());
        return Rect.fromLTRB(
          math.min(p0.dx, p1.dx),
          p0.dy - barThick * 0.5,
          math.max(math.min(p0.dx, p1.dx) + 2.0, math.max(p0.dx, p1.dx)),
          p0.dy + barThick * 0.5,
        );
      } else {
        final p0 = layout.mapDomain(slot.toDouble(), offset);
        final p1 = layout.mapDomain(slot.toDouble(), offset + val);
        return Rect.fromLTRB(
          p0.dx - barThick * 0.5,
          math.min(p0.dy, p1.dy),
          p0.dx + barThick * 0.5,
          math.max(math.min(p0.dy, p1.dy) + 2.0, math.max(p0.dy, p1.dy)),
        );
      }
    }

    return BuiCartesianChartScaffold(
      semanticLabel: semanticLabel,
      semanticSummary: '$count funnel stages',
      xAxis: xAxis,
      yAxis: yAxis,
      xExtent: horizontal ? valExtent : catExtent,
      yExtent: horizontal ? catExtent : valExtent,
      exactX: true,
      exactY: true,
      legendConfig: const BuiLegendConfig.hidden(),
      tooltipConfig: tooltip,
      enableZoomAndSelect: false,
      controller: controller,
      pointCount: count,
      onActivatePointIndex:
          (
            int idx,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final r = stageRect(idx, layout);
            ctrl.setHover(
              localPosition: r.center,
              pointIndex: idx,
              tooltip: buildTooltip(idx, r.center, layout),
            );
          },
      semanticMarksBuilder:
          (BuiCartesianPlotLayout layout, BuiChartInteractionController _) {
            if (count > 64) return const <BuiSemanticMark>[];
            return <BuiSemanticMark>[
              for (var i = 0; i < count; i++)
                if (values[i].isFinite)
                  BuiSemanticMark(
                    bounds: stageRect(i, layout).intersect(layout.plotRect),
                    label: names[i],
                    value: BuiChartFormat.grouped(values[i]),
                  ),
            ];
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
            final activeSlot =
                ctrl.hoveredPointIndex ??
                (ctrl.hoverLocalPosition != null
                    ? _slotAt(ctrl.hoverLocalPosition!, layout, count)
                    : null);

            for (var i = 0; i < count; i++) {
              if (!values[i].isFinite) continue;
              final baseColor = color ?? layout.chartTheme.colors.series(i);
              final fillColor = activeSlot == i
                  ? BuiChartColorMath.lighter(baseColor, 0.12)
                  : baseColor;
              canvas.drawRect(stageRect(i, layout), Paint()..color = fillColor);
            }
          },
      paintForeground: !showValues
          ? null
          : (
              Canvas canvas,
              BuiCartesianPlotLayout layout,
              BuiChartInteractionController _,
            ) {
              final metrics = layout.chartTheme.metrics;
              final scale = metrics.scale;
              final fontSize =
                  BuiAxisLabelsLayout.textSize * scale * metrics.textScale;

              for (var i = 0; i < count; i++) {
                final val = values[i];
                if (!val.isFinite) continue;
                final r = stageRect(i, layout);
                final baseColor = color ?? layout.chartTheme.colors.series(i);
                final text = BuiChartFormat.trimmed(val);
                final textW = BuiSceneGeom.textWidth(
                  text,
                  BuiAxisLabelsLayout.textSize,
                  metrics: metrics,
                );

                if (horizontal) {
                  if (r.width >= textW + 10.0 * scale &&
                      r.height >= fontSize + 2.0 * scale) {
                    BuiAxesAndGridPainter.paintChartText(
                      canvas,
                      text,
                      Offset(r.center.dx, r.center.dy - fontSize * 0.58),
                      metrics: metrics,
                      color: BuiChartColorMath.contrastingText(baseColor),
                      fontSize: fontSize,
                      align: TextAlign.center,
                      bold: true,
                    );
                  } else if (r.height >= fontSize) {
                    BuiAxesAndGridPainter.paintChartText(
                      canvas,
                      text,
                      Offset(
                        r.right + 5.0 * scale,
                        r.center.dy - fontSize * 0.58,
                      ),
                      metrics: metrics,
                      color: layout.chartTheme.frame.foreground,
                      fontSize: fontSize,
                      align: TextAlign.left,
                      clampHorizontalBounds: (
                        layout.plotRect.left,
                        layout.canvasBounds.right - 2.0,
                      ),
                    );
                  }
                } else {
                  if (r.height >= fontSize + 8.0 * scale &&
                      r.width >= textW + 6.0 * scale) {
                    BuiAxesAndGridPainter.paintChartText(
                      canvas,
                      text,
                      Offset(r.center.dx, r.center.dy - fontSize * 0.58),
                      metrics: metrics,
                      color: BuiChartColorMath.contrastingText(baseColor),
                      fontSize: fontSize,
                      align: TextAlign.center,
                      bold: true,
                    );
                  } else if (r.width >= textW * 0.6) {
                    BuiAxesAndGridPainter.paintChartText(
                      canvas,
                      text,
                      Offset(
                        r.center.dx,
                        math.max(
                          layout.canvasBounds.top + 2.0,
                          r.top - fontSize - 3.0 * scale,
                        ),
                      ),
                      metrics: metrics,
                      color: layout.chartTheme.frame.foreground,
                      fontSize: fontSize,
                      align: TextAlign.center,
                    );
                  }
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
