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
import 'bui_lollipop.dart';
import 'category_legend_layout.dart';

/// Paired start/end dot-and-span chart (`<Dumbbell>`, chart `#25`).
///
/// Ported from `addons/bui-charts/src/derived/category.rs` (`dumbbell`).
/// Draws two endpoint dots (`start` and `end`) connected by a thin neutral
/// span bar per category item, sorting by `end` when [sort] is specified.
class BuiDumbbell<T> extends StatefulWidget {
  const BuiDumbbell({
    super.key,
    required this.data,
    required this.name,
    required this.start,
    required this.end,
    this.startLabel = 'Start',
    this.endLabel = 'End',
    this.startColor,
    this.endColor,
    this.horizontal = true,
    this.sort = BuiSortOrder.none,
    this.pointSize = 12.0,
    this.valueAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.multi(),
    this.controller,
    this.semanticLabel = 'Dumbbell chart',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) start;
  final double Function(T row) end;
  final String startLabel;
  final String endLabel;
  final Color? startColor;
  final Color? endColor;
  final bool horizontal;
  final BuiSortOrder sort;
  final double pointSize;
  final BuiAxisConfig valueAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  State<BuiDumbbell<T>> createState() => _BuiDumbbellState<T>();
}

class _BuiDumbbellState<T> extends State<BuiDumbbell<T>> {
  BuiChartInteractionController? _ownedController;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: widget.horizontal
            ? BuiSelectionMode.x
            : BuiSelectionMode.y,
      ));

  @override
  void didUpdateWidget(BuiDumbbell<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    } else if (widget.controller == null &&
        oldWidget.horizontal != widget.horizontal) {
      _ownedController?.dispose();
      _ownedController = BuiChartInteractionController(
        selectionMode: widget.horizontal
            ? BuiSelectionMode.x
            : BuiSelectionMode.y,
      );
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  int? _slotAt(Offset local, BuiCartesianPlotLayout layout, int count) {
    if (count <= 0 || !layout.plotRect.contains(local)) return null;
    final domain = layout.unmapLocal(local);
    final raw = widget.horizontal ? domain.$2 : domain.$1;
    final idx = raw.round();
    if (idx < 0 || idx >= count) return null;
    return idx;
  }

  Widget _buildChart(BuildContext context, BoxConstraints constraints) {
    final rows = widget.data.rows;
    if (rows.isEmpty) {
      return BuiCartesianChartScaffold(
        isEmpty: true,
        semanticLabel: widget.semanticLabel,
        paintPlot: (_, _, _) {},
      );
    }

    final rawStarts = <double>[for (final r in rows) widget.start(r)];
    final rawEnds = <double>[for (final r in rows) widget.end(r)];
    final order = BuiLollipop.orderedIndices(rawEnds, widget.sort);

    final names = <String>[for (final idx in order) widget.name(rows[idx])];
    final starts = <double>[for (final idx in order) rawStarts[idx]];
    final ends = <double>[for (final idx in order) rawEnds[idx]];
    final count = names.length;

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final showStart = !_controller.isSeriesHidden(0);
        final showEnd = !_controller.isSeriesHidden(1);
        var extentAcc = const BuiExtent();
        if (showStart) {
          extentAcc = extentAcc.merge(BuiExtent.of(starts));
        }
        if (showEnd) {
          extentAcc = extentAcc.merge(BuiExtent.of(ends));
        }
        final valExtent = extentAcc.forScale(widget.valueAxis.scale);
        final catExtent = (-0.5, count - 0.5);

        final xAxis = widget.horizontal
            ? widget.valueAxis
            : BuiAxisConfig.categorical(names);
        final yAxis = widget.horizontal
            ? BuiAxisConfig.categorical(names, reverse: true)
            : widget.valueAxis;

        BuiTooltipPayload? buildTooltip(
          int slot,
          Offset anchor,
          BuiCartesianPlotLayout layout,
        ) {
          if (slot < 0 || slot >= count) return null;
          final a = starts[slot];
          final b = ends[slot];
          if (!a.isFinite && !b.isFinite) return null;
          final c0 = widget.startColor ?? layout.chartTheme.colors.series(0);
          final c1 = widget.endColor ?? layout.chartTheme.colors.series(1);
          final valLabels = widget.horizontal ? layout.xLabels : layout.yLabels;
          final valScale = widget.horizontal ? layout.xScale : layout.yScale;
          final span = valScale.max - valScale.min;

          final midVal = (a.isFinite && b.isFinite)
              ? (a + b) * 0.5
              : (b.isFinite ? b : a);
          final pt = widget.horizontal
              ? layout.mapDomain(midVal, slot.toDouble())
              : layout.mapDomain(slot.toDouble(), midVal);

          final tipRows = <BuiTooltipRow>[
            if (showStart && a.isFinite)
              BuiTooltipRow(
                color: c0,
                label: widget.startLabel,
                value: widget.valueAxis.formatValue(
                  a,
                  step: valLabels.step,
                  span: span,
                ),
                numericValue: a,
              ),
            if (showEnd && b.isFinite)
              BuiTooltipRow(
                color: c1,
                label: widget.endLabel,
                value: widget.valueAxis.formatValue(
                  b,
                  step: valLabels.step,
                  span: span,
                ),
                numericValue: b,
              ),
            if (showStart && showEnd && a.isFinite && b.isFinite)
              BuiTooltipRow(
                label: 'Change',
                value:
                    '${(b - a) >= 0 ? '+' : ''}${BuiChartFormat.trimmed(b - a)}',
                numericValue: b - a,
              ),
          ];
          if (tipRows.isEmpty) return null;
          return BuiTooltipPayload(
            localAnchor: anchor,
            viewportSize: layout.canvasBounds.size,
            title: names[slot],
            accentColor: c1,
            crosshairX: widget.horizontal ? null : pt.dx,
            crosshairY: widget.horizontal ? pt.dy : null,
            rows: tipRows,
          );
        }

        return BuiCartesianChartScaffold(
          semanticLabel: widget.semanticLabel,
          semanticSummary:
              '$count items comparing ${widget.startLabel} and ${widget.endLabel}',
          xAxis: xAxis,
          yAxis: yAxis,
          xExtent: widget.horizontal ? valExtent : catExtent,
          yExtent: widget.horizontal ? catExtent : valExtent,
          exactX: !widget.horizontal,
          exactY: widget.horizontal,
          legendConfig: resolveRightLegendWidth(
            context,
            widget.legend,
            constraints,
          ),
          seriesCount: 2,
          legendEntriesBuilder: (BuiChartTheme t, Set<int> hidden) =>
              <BuiLegendSeriesEntry>[
                BuiLegendSeriesEntry(
                  index: 0,
                  name: widget.startLabel,
                  color: widget.startColor ?? t.colors.series(0),
                  hidden: hidden.contains(0),
                  values: starts,
                ),
                BuiLegendSeriesEntry(
                  index: 1,
                  name: widget.endLabel,
                  color: widget.endColor ?? t.colors.series(1),
                  hidden: hidden.contains(1),
                  values: ends,
                ),
              ],
          tooltipConfig: widget.tooltip,
          selectionMode: widget.horizontal
              ? BuiSelectionMode.x
              : BuiSelectionMode.y,
          controller: _controller,
          pointCount: count,
          onActivatePointIndex:
              (
                int idx,
                BuiCartesianPlotLayout layout,
                BuiChartInteractionController ctrl,
              ) {
                final b = ends[idx].isFinite ? ends[idx] : starts[idx];
                if (!b.isFinite) return;
                final pt = widget.horizontal
                    ? layout.mapDomain(b, idx.toDouble())
                    : layout.mapDomain(idx.toDouble(), b);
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
                final pad = math.max(
                  8.0,
                  widget.pointSize * layout.chartTheme.metrics.scale * 0.6,
                );
                for (var i = 0; i < count; i++) {
                  final a = starts[i];
                  final b = ends[i];
                  if (!a.isFinite || !b.isFinite) continue;
                  final p0 = widget.horizontal
                      ? layout.mapDomain(a, i.toDouble())
                      : layout.mapDomain(i.toDouble(), a);
                  final p1 = widget.horizontal
                      ? layout.mapDomain(b, i.toDouble())
                      : layout.mapDomain(i.toDouble(), b);
                  marks.add(
                    BuiSemanticMark(
                      bounds: Rect.fromPoints(p0, p1).inflate(pad),
                      label: names[i],
                      value:
                          '${widget.startLabel}: ${BuiChartFormat.trimmed(a)}, ${widget.endLabel}: ${BuiChartFormat.trimmed(b)}',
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
                BuiChartInteractionController _,
              ) {
                if (!showStart || !showEnd) return;
                final scale = layout.chartTheme.metrics.scale;
                final spanPaint = Paint()
                  ..color = layout.chartTheme.colors.neutral
                  ..strokeWidth = 3.0 * scale
                  ..strokeCap = StrokeCap.round;

                for (var i = 0; i < count; i++) {
                  final a = starts[i];
                  final b = ends[i];
                  if (!a.isFinite || !b.isFinite) continue;
                  final p0 = widget.horizontal
                      ? layout.mapDomain(a, i.toDouble())
                      : layout.mapDomain(i.toDouble(), a);
                  final p1 = widget.horizontal
                      ? layout.mapDomain(b, i.toDouble())
                      : layout.mapDomain(i.toDouble(), b);
                  canvas.drawLine(p0, p1, spanPaint);
                }
              },
          paintForeground:
              (
                Canvas canvas,
                BuiCartesianPlotLayout layout,
                BuiChartInteractionController ctrl,
              ) {
                final scale = layout.chartTheme.metrics.scale;
                final c0 =
                    widget.startColor ?? layout.chartTheme.colors.series(0);
                final c1 =
                    widget.endColor ?? layout.chartTheme.colors.series(1);
                final diam = widget.pointSize * scale;
                final boundsCheck = layout.plotRect.inflate(2.0);
                final activeSlot =
                    ctrl.hoveredPointIndex ??
                    (ctrl.hoverLocalPosition != null
                        ? _slotAt(ctrl.hoverLocalPosition!, layout, count)
                        : null);

                for (var i = 0; i < count; i++) {
                  final isHovered = activeSlot == i;
                  if (showStart && starts[i].isFinite) {
                    final p0 = widget.horizontal
                        ? layout.mapDomain(starts[i], i.toDouble())
                        : layout.mapDomain(i.toDouble(), starts[i]);
                    if (boundsCheck.contains(p0)) {
                      if (isHovered) {
                        BuiAxesAndGridPainter.paintPointMarker(
                          canvas,
                          p0,
                          diameter: diam * 1.6,
                          fill: c0.withValues(alpha: 0.30),
                          strokeColor: c0,
                          strokeWidth: 1.2 * scale,
                        );
                      }
                      BuiAxesAndGridPainter.paintPointMarker(
                        canvas,
                        p0,
                        diameter: diam,
                        fill: c0,
                      );
                    }
                  }
                  if (showEnd && ends[i].isFinite) {
                    final p1 = widget.horizontal
                        ? layout.mapDomain(ends[i], i.toDouble())
                        : layout.mapDomain(i.toDouble(), ends[i]);
                    if (boundsCheck.contains(p1)) {
                      if (isHovered) {
                        BuiAxesAndGridPainter.paintPointMarker(
                          canvas,
                          p1,
                          diameter: diam * 1.6,
                          fill: c1.withValues(alpha: 0.30),
                          strokeColor: c1,
                          strokeWidth: 1.2 * scale,
                        );
                      }
                      BuiAxesAndGridPainter.paintPointMarker(
                        canvas,
                        p1,
                        diameter: diam,
                        fill: c1,
                      );
                    }
                  }
                }
              },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final listenable = widget.data.listenable;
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
