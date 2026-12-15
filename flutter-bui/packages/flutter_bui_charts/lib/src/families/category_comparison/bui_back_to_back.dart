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

/// Diverging mirrored horizontal bar chart / population pyramid
/// (`<BackToBack>`, chart `#28`).
///
/// Ported from `addons/bui-charts/src/derived/category.rs` (`back_to_back`).
/// Negates [left] values onto the left side of a zero-centered symmetric X axis,
/// grows [right] values to the right, and prints positive magnitudes on both
/// sides via [BuiChartFormat.magnitude].
class BuiBackToBack<T> extends StatefulWidget {
  const BuiBackToBack({
    super.key,
    required this.data,
    required this.name,
    required this.left,
    required this.right,
    this.leftLabel = 'Left',
    this.rightLabel = 'Right',
    this.leftColor,
    this.rightColor,
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.multi(),
    this.controller,
    this.semanticLabel = 'Back-to-Back chart',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) left;
  final double Function(T row) right;
  final String leftLabel;
  final String rightLabel;
  final Color? leftColor;
  final Color? rightColor;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  State<BuiBackToBack<T>> createState() => _BuiBackToBackState<T>();
}

class _BuiBackToBackState<T> extends State<BuiBackToBack<T>> {
  BuiChartInteractionController? _ownedController;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: BuiSelectionMode.x,
      ));

  @override
  void didUpdateWidget(BuiBackToBack<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  int? _slotAt(Offset localPos, BuiCartesianPlotLayout layout, int count) {
    if (count <= 0 || !layout.plotRect.contains(localPos)) return null;
    final rawY = layout.unmapLocal(localPos).$2;
    final idx = rawY.round();
    return (idx >= 0 && idx < count) ? idx : null;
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

    final names = <String>[for (final r in rows) widget.name(r)];
    final leftVals = <double>[for (final r in rows) widget.left(r)];
    final rightVals = <double>[for (final r in rows) widget.right(r)];
    final count = names.length;

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final showLeft = !_controller.isSeriesHidden(0);
        final showRight = !_controller.isSeriesHidden(1);

        var maxMag = 1.0;
        for (var i = 0; i < count; i++) {
          if (showLeft && leftVals[i].isFinite) {
            maxMag = math.max(maxMag, leftVals[i].abs());
          }
          if (showRight && rightVals[i].isFinite) {
            maxMag = math.max(maxMag, rightVals[i].abs());
          }
        }

        const xAxis = BuiAxisConfig(
          centeredZero: true,
          format: BuiChartFormat.magnitude,
          grid: true,
        );
        final yAxis = BuiAxisConfig.categorical(names, reverse: true);

        BuiTooltipPayload? buildTooltip(
          int slot,
          Offset anchor,
          BuiCartesianPlotLayout layout,
        ) {
          if (slot < 0 || slot >= count) return null;
          final cLeft = widget.leftColor ?? layout.chartTheme.colors.series(0);
          final cRight =
              widget.rightColor ?? layout.chartTheme.colors.series(1);
          final rowCenterY = layout.mapDomain(0.0, slot.toDouble()).dy;
          final tipRows = <BuiTooltipRow>[
            if (showLeft && leftVals[slot].isFinite)
              BuiTooltipRow(
                color: cLeft,
                label: widget.leftLabel,
                value: BuiChartFormat.magnitude(leftVals[slot]),
                numericValue: leftVals[slot].abs(),
              ),
            if (showRight && rightVals[slot].isFinite)
              BuiTooltipRow(
                color: cRight,
                label: widget.rightLabel,
                value: BuiChartFormat.magnitude(rightVals[slot]),
                numericValue: rightVals[slot].abs(),
              ),
          ];
          if (tipRows.isEmpty) return null;
          return BuiTooltipPayload(
            localAnchor: anchor,
            viewportSize: layout.canvasBounds.size,
            title: names[slot],
            crosshairY: rowCenterY,
            rows: tipRows,
          );
        }

        return BuiCartesianChartScaffold(
          semanticLabel: widget.semanticLabel,
          semanticSummary:
              '$count rows comparing ${widget.leftLabel} and ${widget.rightLabel}',
          xAxis: xAxis,
          yAxis: yAxis,
          xExtent: (-maxMag, maxMag),
          yExtent: (-0.5, count - 0.5),
          exactY: true,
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
                  name: widget.leftLabel,
                  color: widget.leftColor ?? t.colors.series(0),
                  hidden: hidden.contains(0),
                  values: leftVals,
                ),
                BuiLegendSeriesEntry(
                  index: 1,
                  name: widget.rightLabel,
                  color: widget.rightColor ?? t.colors.series(1),
                  hidden: hidden.contains(1),
                  values: rightVals,
                ),
              ],
          tooltipConfig: widget.tooltip,
          selectionMode: BuiSelectionMode.x,
          controller: _controller,
          pointCount: count,
          onActivatePointIndex:
              (
                int idx,
                BuiCartesianPlotLayout layout,
                BuiChartInteractionController ctrl,
              ) {
                final pt = layout.mapDomain(0.0, idx.toDouble());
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
                final slotH = layout.plotRect.height / math.max(1, count);
                final barH = math.max(2.0, slotH * 0.8);
                for (var i = 0; i < count; i++) {
                  final l = leftVals[i].isFinite ? leftVals[i].abs() : 0.0;
                  final r = rightVals[i].isFinite ? rightVals[i].abs() : 0.0;
                  final pLeft = layout.mapDomain(-l, i.toDouble());
                  final pRight = layout.mapDomain(r, i.toDouble());
                  marks.add(
                    BuiSemanticMark(
                      bounds: Rect.fromLTRB(
                        math.min(pLeft.dx, pRight.dx),
                        pLeft.dy - barH * 0.5,
                        math.max(pLeft.dx, pRight.dx),
                        pLeft.dy + barH * 0.5,
                      ).intersect(layout.plotRect),
                      label: names[i],
                      value:
                          '${widget.leftLabel}: ${BuiChartFormat.magnitude(l)}, ${widget.rightLabel}: ${BuiChartFormat.magnitude(r)}',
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
                final cLeft =
                    widget.leftColor ?? layout.chartTheme.colors.series(0);
                final cRight =
                    widget.rightColor ?? layout.chartTheme.colors.series(1);
                final slotH = layout.plotRect.height / math.max(1, count);
                final barH = math.max(1.5, slotH * 0.8);
                final zeroX = layout.mapDomain(0.0, 0.0).dx;
                final activeSlot =
                    ctrl.hoveredPointIndex ??
                    (ctrl.hoverLocalPosition != null
                        ? _slotAt(ctrl.hoverLocalPosition!, layout, count)
                        : null);

                for (var i = 0; i < count; i++) {
                  final centerY = layout.mapDomain(0.0, i.toDouble()).dy;
                  final isHovered = activeSlot == i;
                  if (showLeft && leftVals[i].isFinite) {
                    final xEdge = layout
                        .mapDomain(-leftVals[i], i.toDouble())
                        .dx;
                    final rect = Rect.fromLTRB(
                      math.min(xEdge, zeroX),
                      centerY - barH * 0.5,
                      math.max(xEdge, zeroX),
                      centerY + barH * 0.5,
                    );
                    canvas.drawRect(
                      rect,
                      Paint()
                        ..color = isHovered
                            ? BuiChartColorMath.lighter(cLeft, 0.12)
                            : cLeft,
                    );
                  }
                  if (showRight && rightVals[i].isFinite) {
                    final xEdge = layout
                        .mapDomain(rightVals[i], i.toDouble())
                        .dx;
                    final rect = Rect.fromLTRB(
                      math.min(zeroX, xEdge),
                      centerY - barH * 0.5,
                      math.max(zeroX, xEdge),
                      centerY + barH * 0.5,
                    );
                    canvas.drawRect(
                      rect,
                      Paint()
                        ..color = isHovered
                            ? BuiChartColorMath.lighter(cRight, 0.12)
                            : cRight,
                    );
                  }
                }

                // Crisp center divider at x = 0.
                canvas.drawLine(
                  Offset(zeroX.roundToDouble(), layout.plotRect.top),
                  Offset(zeroX.roundToDouble(), layout.plotRect.bottom),
                  Paint()
                    ..color = layout.chartTheme.frame.border
                    ..strokeWidth = layout.chartTheme.metrics.px,
                );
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
