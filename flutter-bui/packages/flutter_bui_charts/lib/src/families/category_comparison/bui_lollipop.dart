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

/// Stem-and-dot category ranking chart (`<Lollipop>`, chart `#24`).
///
/// Ported from `addons/bui-charts/src/derived/category.rs` (`lollipop`).
/// Draws one thin baseline-anchored stem (`<= 2px`) and circular dot (`pointSize`)
/// per category item, optionally sorted (`ascending` / `descending`), in
/// horizontal (`horizontal: true`, default) or vertical orientation.
class BuiLollipop<T> extends StatelessWidget {
  const BuiLollipop({
    super.key,
    required this.data,
    required this.name,
    required this.value,
    this.horizontal = true,
    this.sort = BuiSortOrder.none,
    this.color,
    this.pointSize = 12.0,
    this.showValues = false,
    this.valueAxis = const BuiAxisConfig(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Lollipop chart',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) value;
  final bool horizontal;
  final BuiSortOrder sort;
  final Color? color;
  final double pointSize;
  final bool showValues;
  final BuiAxisConfig valueAxis;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  static int _compareValues(double a, double b, {required bool descending}) {
    if (a.isNaN && b.isNaN) return 0;
    if (a.isNaN) return 1;
    if (b.isNaN) return -1;
    return descending ? b.compareTo(a) : a.compareTo(b);
  }

  static List<int> orderedIndices(List<double> values, BuiSortOrder sort) {
    final order = List<int>.generate(values.length, (int i) => i);
    switch (sort) {
      case BuiSortOrder.ascending:
        order.sort(
          (int a, int b) =>
              _compareValues(values[a], values[b], descending: false),
        );
      case BuiSortOrder.descending:
        order.sort(
          (int a, int b) =>
              _compareValues(values[a], values[b], descending: true),
        );
      case BuiSortOrder.none:
        break;
    }
    return order;
  }

  int? _slotAt(Offset local, BuiCartesianPlotLayout layout, int count) {
    if (count <= 0 || !layout.plotRect.contains(local)) return null;
    final domain = layout.unmapLocal(local);
    final raw = horizontal ? domain.$2 : domain.$1;
    final idx = raw.round();
    if (idx < 0 || idx >= count) return null;
    return idx;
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

    final rawValues = <double>[for (final r in rows) value(r)];
    final order = orderedIndices(rawValues, sort);
    final names = <String>[for (final idx in order) name(rows[idx])];
    final values = <double>[for (final idx in order) rawValues[idx]];
    final count = names.length;

    final valExtent = BuiExtent.of(values).add(0.0).forScale(valueAxis.scale);
    final catExtent = (-0.5, count - 0.5);

    final xAxis = horizontal ? valueAxis : BuiAxisConfig.categorical(names);
    final yAxis = horizontal
        ? BuiAxisConfig.categorical(names, reverse: true)
        : valueAxis;

    BuiTooltipPayload? buildTooltipForSlot(
      int slot,
      Offset anchor,
      BuiCartesianPlotLayout layout,
    ) {
      if (slot < 0 || slot >= count) return null;
      final val = values[slot];
      if (!val.isFinite) return null;
      final resolvedColor = color ?? layout.chartTheme.colors.series(0);
      final valLabels = horizontal ? layout.xLabels : layout.yLabels;
      final valScale = horizontal ? layout.xScale : layout.yScale;
      final formatted = valueAxis.formatValue(
        val,
        step: valLabels.step,
        span: valScale.max - valScale.min,
      );
      final pt = horizontal
          ? layout.mapDomain(val, slot.toDouble())
          : layout.mapDomain(slot.toDouble(), val);
      return BuiTooltipPayload(
        localAnchor: anchor,
        viewportSize: layout.canvasBounds.size,
        title: names[slot],
        accentColor: resolvedColor,
        crosshairX: horizontal ? null : pt.dx,
        crosshairY: horizontal ? pt.dy : null,
        rows: <BuiTooltipRow>[
          BuiTooltipRow(
            color: resolvedColor,
            label: 'Value',
            value: formatted,
            numericValue: val,
          ),
        ],
      );
    }

    return BuiCartesianChartScaffold(
      semanticLabel: semanticLabel,
      semanticSummary: '$count categories',
      xAxis: xAxis,
      yAxis: yAxis,
      xExtent: horizontal ? valExtent : catExtent,
      yExtent: horizontal ? catExtent : valExtent,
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
            final val = values[idx];
            if (!val.isFinite) return;
            final pt = horizontal
                ? layout.mapDomain(val, idx.toDouble())
                : layout.mapDomain(idx.toDouble(), val);
            final payload = buildTooltipForSlot(idx, pt, layout);
            ctrl.setHover(localPosition: pt, pointIndex: idx, tooltip: payload);
          },
      semanticMarksBuilder:
          (BuiCartesianPlotLayout layout, BuiChartInteractionController _) {
            if (count > 64) return const <BuiSemanticMark>[];
            final marks = <BuiSemanticMark>[];
            final r = math.max(
              8.0,
              pointSize * layout.chartTheme.metrics.scale * 0.6,
            );
            for (var i = 0; i < count; i++) {
              final val = values[i];
              if (!val.isFinite) continue;
              final pt = horizontal
                  ? layout.mapDomain(val, i.toDouble())
                  : layout.mapDomain(i.toDouble(), val);
              marks.add(
                BuiSemanticMark(
                  bounds: Rect.fromCircle(center: pt, radius: r),
                  label: names[i],
                  value: BuiChartFormat.trimmed(val),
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
            return buildTooltipForSlot(slot, localPos, layout);
          },
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController _,
          ) {
            final scale = layout.chartTheme.metrics.scale;
            final resolvedColor = color ?? layout.chartTheme.colors.series(0);
            final stemPaint = Paint()
              ..color = resolvedColor
              ..strokeWidth = 2.0 * scale
              ..strokeCap = StrokeCap.round;

            final baseline =
                (horizontal ? layout.xScale : layout.yScale).baseline;

            for (var i = 0; i < count; i++) {
              final val = values[i];
              if (!val.isFinite) continue;
              final p0 = horizontal
                  ? layout.mapDomain(baseline, i.toDouble())
                  : layout.mapDomain(i.toDouble(), baseline);
              final p1 = horizontal
                  ? layout.mapDomain(val, i.toDouble())
                  : layout.mapDomain(i.toDouble(), val);
              canvas.drawLine(p0, p1, stemPaint);
            }
          },
      paintForeground:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final metrics = layout.chartTheme.metrics;
            final scale = metrics.scale;
            final resolvedColor = color ?? layout.chartTheme.colors.series(0);
            final diam = pointSize * scale;
            final activeSlot =
                ctrl.hoveredPointIndex ??
                (ctrl.hoverLocalPosition != null
                    ? _slotAt(ctrl.hoverLocalPosition!, layout, count)
                    : null);

            final baseline =
                (horizontal ? layout.xScale : layout.yScale).baseline;
            final valLabels = horizontal ? layout.xLabels : layout.yLabels;
            final valScale = horizontal ? layout.xScale : layout.yScale;
            final fontSize =
                BuiAxisLabelsLayout.textSize * scale * metrics.textScale;
            final boundsCheck = layout.plotRect.inflate(2.0);
            double? lastLabelEdge;

            for (var i = 0; i < count; i++) {
              final val = values[i];
              if (!val.isFinite) continue;
              final pt = horizontal
                  ? layout.mapDomain(val, i.toDouble())
                  : layout.mapDomain(i.toDouble(), val);
              if (!boundsCheck.contains(pt)) continue;

              if (activeSlot == i) {
                BuiAxesAndGridPainter.paintPointMarker(
                  canvas,
                  pt,
                  diameter: diam * 1.65,
                  fill: resolvedColor.withValues(alpha: 0.32),
                  strokeColor: resolvedColor,
                  strokeWidth: 1.2 * scale,
                );
              }
              BuiAxesAndGridPainter.paintPointMarker(
                canvas,
                pt,
                diameter: diam,
                fill: resolvedColor,
              );

              if (showValues) {
                final text = valueAxis.formatValue(
                  val,
                  step: valLabels.step,
                  span: valScale.max - valScale.min,
                );
                final offset = diam * 0.5 + 4.0 * scale;
                if (horizontal) {
                  final positive = val >= baseline;
                  final yTop = pt.dy - fontSize * 0.58;
                  if (lastLabelEdge == null ||
                      (pt.dy - lastLabelEdge).abs() >= fontSize * 1.05) {
                    lastLabelEdge = pt.dy;
                    BuiAxesAndGridPainter.paintChartText(
                      canvas,
                      text,
                      Offset(positive ? pt.dx + offset : pt.dx - offset, yTop),
                      metrics: metrics,
                      color: layout.chartTheme.frame.foreground,
                      fontSize: fontSize,
                      align: positive ? TextAlign.left : TextAlign.right,
                      clampHorizontalBounds: (
                        layout.canvasBounds.left + 2.0,
                        layout.canvasBounds.right - 2.0,
                      ),
                    );
                  }
                } else {
                  final textW = BuiSceneGeom.textWidth(
                    text,
                    BuiAxisLabelsLayout.textSize,
                    metrics: metrics,
                  );
                  final halfW = textW * 0.5;
                  if (lastLabelEdge == null ||
                      pt.dx - halfW >= lastLabelEdge + 3.0 * scale) {
                    lastLabelEdge = pt.dx + halfW;
                    final positive = val >= baseline;
                    BuiAxesAndGridPainter.paintChartText(
                      canvas,
                      text,
                      Offset(
                        pt.dx,
                        positive ? pt.dy - offset - fontSize : pt.dy + offset,
                      ),
                      metrics: metrics,
                      color: layout.chartTheme.frame.foreground,
                      fontSize: fontSize,
                      align: TextAlign.center,
                      clampHorizontalBounds: (
                        layout.canvasBounds.left + 2.0,
                        layout.canvasBounds.right - 2.0,
                      ),
                    );
                  }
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
