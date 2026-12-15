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

/// Step classification inside a [BuiWaterfall] chart.
enum BuiWaterfallStepKind { increase, decrease, total }

/// Resolved floating step in [BuiWaterfall].
@immutable
class BuiWaterfallStep {
  const BuiWaterfallStep({
    required this.name,
    required this.delta,
    required this.from,
    required this.to,
    required this.kind,
  });

  final String name;
  final double delta;
  final double from;
  final double to;
  final BuiWaterfallStepKind kind;

  int get seriesIndex => switch (kind) {
    BuiWaterfallStepKind.increase => 0,
    BuiWaterfallStepKind.decrease => 1,
    BuiWaterfallStepKind.total => 2,
  };
}

/// Cumulative running-sum bridge chart (`<Waterfall>`, chart `#29`).
///
/// Ported from `addons/bui-charts/src/derived/category.rs` (`waterfall`).
/// Floats signed changes from a zero baseline (`S_i = S_{i-1} + delta_i`),
/// optionally closing with a baseline-anchored [totalLabel] bar (`total: true`).
class BuiWaterfall<T> extends StatefulWidget {
  const BuiWaterfall({
    super.key,
    required this.data,
    required this.name,
    required this.value,
    this.total = true,
    this.totalLabel = 'Total',
    this.increase,
    this.decrease,
    this.totalColor,
    this.horizontal = false,
    this.showValues = true,
    this.valueAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Waterfall chart',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) value;
  final bool total;
  final String totalLabel;
  final Color? increase;
  final Color? decrease;
  final Color? totalColor;
  final bool horizontal;
  final bool showValues;
  final BuiAxisConfig valueAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Computes floating waterfall bars matching `waterfall` in `category.rs`.
  static List<BuiWaterfallStep> computeSteps<T>({
    required List<T> rows,
    required String Function(T row) name,
    required double Function(T row) value,
    bool includeTotal = true,
    String totalLabel = 'Total',
  }) {
    if (rows.isEmpty) return const <BuiWaterfallStep>[];
    var running = 0.0;
    final out = <BuiWaterfallStep>[];
    for (final row in rows) {
      final raw = value(row);
      final delta = raw.isFinite ? raw : 0.0;
      final before = running;
      running += delta;
      out.add(
        BuiWaterfallStep(
          name: name(row),
          delta: delta,
          from: before,
          to: running,
          kind: delta >= 0.0
              ? BuiWaterfallStepKind.increase
              : BuiWaterfallStepKind.decrease,
        ),
      );
    }
    if (includeTotal) {
      out.add(
        BuiWaterfallStep(
          name: totalLabel,
          delta: running,
          from: 0.0,
          to: running,
          kind: BuiWaterfallStepKind.total,
        ),
      );
    }
    return out;
  }

  @override
  State<BuiWaterfall<T>> createState() => _BuiWaterfallState<T>();
}

class _BuiWaterfallState<T> extends State<BuiWaterfall<T>> {
  BuiChartInteractionController? _ownedController;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController(
        selectionMode: widget.horizontal
            ? BuiSelectionMode.x
            : BuiSelectionMode.y,
      ));

  @override
  void didUpdateWidget(BuiWaterfall<T> oldWidget) {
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

  Color _colorForKind(BuiWaterfallStepKind kind, BuiChartColors colors) {
    return switch (kind) {
      BuiWaterfallStepKind.increase => widget.increase ?? colors.good,
      BuiWaterfallStepKind.decrease => widget.decrease ?? colors.bad,
      BuiWaterfallStepKind.total => widget.totalColor ?? colors.series(0),
    };
  }

  int? _slotAt(Offset localPos, BuiCartesianPlotLayout layout, int count) {
    if (count <= 0 || !layout.plotRect.contains(localPos)) return null;
    final domain = layout.unmapLocal(localPos);
    final raw = widget.horizontal ? domain.$2 : domain.$1;
    final idx = raw.round();
    return (idx >= 0 && idx < count) ? idx : null;
  }

  Widget _buildChart(BuildContext context, BoxConstraints constraints) {
    final steps = BuiWaterfall.computeSteps(
      rows: widget.data.rows,
      name: widget.name,
      value: widget.value,
      includeTotal: widget.total,
      totalLabel: widget.totalLabel,
    );
    if (steps.isEmpty) {
      return BuiCartesianChartScaffold(
        isEmpty: true,
        semanticLabel: widget.semanticLabel,
        paintPlot: (_, _, _) {},
      );
    }

    final names = <String>[for (final s in steps) s.name];
    final count = steps.length;
    final seriesTotal = widget.total ? 3 : 2;

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final hidden = _controller.hiddenSeries;
        var valExt = const BuiExtent().add(0.0);
        for (final s in steps) {
          if (hidden.contains(s.seriesIndex)) continue;
          valExt = valExt.add(s.from).add(s.to);
        }

        final xAxis = widget.horizontal
            ? widget.valueAxis
            : BuiAxisConfig.categorical(names);
        final yAxis = widget.horizontal
            ? BuiAxisConfig.categorical(names, reverse: true)
            : widget.valueAxis;
        final catExtent = (-0.5, count - 0.5);
        final resolvedValExtent = valExt.forScale(widget.valueAxis.scale);

        BuiTooltipPayload? buildTooltip(
          int slot,
          Offset anchor,
          BuiCartesianPlotLayout layout,
        ) {
          if (slot < 0 || slot >= count) return null;
          final s = steps[slot];
          if (hidden.contains(s.seriesIndex)) return null;
          final c = _colorForKind(s.kind, layout.chartTheme.colors);
          final valLabels = widget.horizontal ? layout.xLabels : layout.yLabels;
          final valScale = widget.horizontal ? layout.xScale : layout.yScale;
          final span = valScale.max - valScale.min;
          final pt = widget.horizontal
              ? layout.mapDomain(s.to, slot.toDouble())
              : layout.mapDomain(slot.toDouble(), s.to);

          final labelKind = switch (s.kind) {
            BuiWaterfallStepKind.increase => 'Increase',
            BuiWaterfallStepKind.decrease => 'Decrease',
            BuiWaterfallStepKind.total => widget.totalLabel,
          };
          final signedVal = s.kind == BuiWaterfallStepKind.total
              ? widget.valueAxis.formatValue(
                  s.delta,
                  step: valLabels.step,
                  span: span,
                )
              : '${s.delta >= 0 ? '+' : ''}${widget.valueAxis.formatValue(s.delta, step: valLabels.step, span: span)}';

          return BuiTooltipPayload(
            localAnchor: anchor,
            viewportSize: layout.canvasBounds.size,
            title: s.name,
            accentColor: c,
            crosshairX: widget.horizontal ? null : pt.dx,
            crosshairY: widget.horizontal ? pt.dy : null,
            rows: <BuiTooltipRow>[
              BuiTooltipRow(
                color: c,
                label: labelKind,
                value: signedVal,
                numericValue: s.delta,
              ),
              if (s.kind != BuiWaterfallStepKind.total)
                BuiTooltipRow(
                  label: 'Running total',
                  value: widget.valueAxis.formatValue(
                    s.to,
                    step: valLabels.step,
                    span: span,
                  ),
                  numericValue: s.to,
                ),
            ],
          );
        }

        return BuiCartesianChartScaffold(
          semanticLabel: widget.semanticLabel,
          semanticSummary: '$count steps',
          xAxis: xAxis,
          yAxis: yAxis,
          xExtent: widget.horizontal ? resolvedValExtent : catExtent,
          yExtent: widget.horizontal ? catExtent : resolvedValExtent,
          exactX: !widget.horizontal,
          exactY: widget.horizontal,
          legendConfig: resolveRightLegendWidth(
            context,
            widget.legend,
            constraints,
          ),
          seriesCount: seriesTotal,
          legendEntriesBuilder: (BuiChartTheme t, Set<int> hiddenSet) =>
              <BuiLegendSeriesEntry>[
                BuiLegendSeriesEntry(
                  index: 0,
                  name: 'Increase',
                  color: _colorForKind(BuiWaterfallStepKind.increase, t.colors),
                  hidden: hiddenSet.contains(0),
                ),
                BuiLegendSeriesEntry(
                  index: 1,
                  name: 'Decrease',
                  color: _colorForKind(BuiWaterfallStepKind.decrease, t.colors),
                  hidden: hiddenSet.contains(1),
                ),
                if (widget.total)
                  BuiLegendSeriesEntry(
                    index: 2,
                    name: widget.totalLabel,
                    color: _colorForKind(BuiWaterfallStepKind.total, t.colors),
                    hidden: hiddenSet.contains(2),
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
                final s = steps[idx];
                final pt = widget.horizontal
                    ? layout.mapDomain(s.to, idx.toDouble())
                    : layout.mapDomain(idx.toDouble(), s.to);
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
                    (widget.horizontal
                        ? layout.plotRect.height
                        : layout.plotRect.width) /
                    math.max(1, count);
                final barThick = math.max(2.0, slotPx * 0.7);
                for (var i = 0; i < count; i++) {
                  final s = steps[i];
                  if (hidden.contains(s.seriesIndex)) continue;
                  final pFrom = widget.horizontal
                      ? layout.mapDomain(s.from, i.toDouble())
                      : layout.mapDomain(i.toDouble(), s.from);
                  final pTo = widget.horizontal
                      ? layout.mapDomain(s.to, i.toDouble())
                      : layout.mapDomain(i.toDouble(), s.to);
                  final rect = widget.horizontal
                      ? Rect.fromLTRB(
                          math.min(pFrom.dx, pTo.dx),
                          pFrom.dy - barThick * 0.5,
                          math.max(pFrom.dx, pTo.dx),
                          pFrom.dy + barThick * 0.5,
                        )
                      : Rect.fromLTRB(
                          pFrom.dx - barThick * 0.5,
                          math.min(pFrom.dy, pTo.dy),
                          pFrom.dx + barThick * 0.5,
                          math.max(pFrom.dy, pTo.dy),
                        );
                  marks.add(
                    BuiSemanticMark(
                      bounds: rect.inflate(1.0).intersect(layout.plotRect),
                      label: s.name,
                      value: BuiChartFormat.trimmed(s.delta),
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
                    (widget.horizontal
                        ? layout.plotRect.height
                        : layout.plotRect.width) /
                    math.max(1, count);
                final barThick = math.max(
                  2.0,
                  math.min(200.0 * scale, slotPx * 0.7),
                );
                final activeSlot =
                    ctrl.hoveredPointIndex ??
                    (ctrl.hoverLocalPosition != null
                        ? _slotAt(ctrl.hoverLocalPosition!, layout, count)
                        : null);

                // Zero baseline reference hairline.
                final valScale = widget.horizontal
                    ? layout.xScale
                    : layout.yScale;
                if (valScale.min <= 0.0 && valScale.max >= 0.0) {
                  final zeroPt = layout.mapDomain(0.0, 0.0);
                  final baselinePaint = Paint()
                    ..color = layout.chartTheme.frame.border
                    ..strokeWidth = layout.chartTheme.metrics.px;
                  if (widget.horizontal) {
                    canvas.drawLine(
                      Offset(zeroPt.dx.roundToDouble(), layout.plotRect.top),
                      Offset(zeroPt.dx.roundToDouble(), layout.plotRect.bottom),
                      baselinePaint,
                    );
                  } else {
                    canvas.drawLine(
                      Offset(layout.plotRect.left, zeroPt.dy.roundToDouble()),
                      Offset(layout.plotRect.right, zeroPt.dy.roundToDouble()),
                      baselinePaint,
                    );
                  }
                }

                // Step connector hairlines between consecutive bars.
                final connectorPaint = Paint()
                  ..color = layout.chartTheme.colors.neutral.withValues(
                    alpha: 0.45,
                  )
                  ..strokeWidth = layout.chartTheme.metrics.px;
                for (var i = 0; i < count - 1; i++) {
                  final cur = steps[i];
                  final next = steps[i + 1];
                  if (hidden.contains(cur.seriesIndex) ||
                      hidden.contains(next.seriesIndex)) {
                    continue;
                  }
                  final pCur = widget.horizontal
                      ? layout.mapDomain(cur.to, i.toDouble())
                      : layout.mapDomain(i.toDouble(), cur.to);
                  final pNext = widget.horizontal
                      ? layout.mapDomain(cur.to, (i + 1).toDouble())
                      : layout.mapDomain((i + 1).toDouble(), cur.to);
                  if (widget.horizontal) {
                    canvas.drawLine(
                      Offset(pCur.dx, pCur.dy + barThick * 0.5),
                      Offset(pNext.dx, pNext.dy - barThick * 0.5),
                      connectorPaint,
                    );
                  } else {
                    canvas.drawLine(
                      Offset(pCur.dx + barThick * 0.5, pCur.dy),
                      Offset(pNext.dx - barThick * 0.5, pNext.dy),
                      connectorPaint,
                    );
                  }
                }

                for (var i = 0; i < count; i++) {
                  final s = steps[i];
                  if (hidden.contains(s.seriesIndex)) continue;
                  final baseColor = _colorForKind(
                    s.kind,
                    layout.chartTheme.colors,
                  );
                  final fillColor = activeSlot == i
                      ? BuiChartColorMath.lighter(baseColor, 0.12)
                      : baseColor;
                  final pFrom = widget.horizontal
                      ? layout.mapDomain(s.from, i.toDouble())
                      : layout.mapDomain(i.toDouble(), s.from);
                  final pTo = widget.horizontal
                      ? layout.mapDomain(s.to, i.toDouble())
                      : layout.mapDomain(i.toDouble(), s.to);

                  final Rect barRect;
                  if (widget.horizontal) {
                    final left = math.min(pFrom.dx, pTo.dx);
                    final right = math.max(
                      left + 1.5 * scale,
                      math.max(pFrom.dx, pTo.dx),
                    );
                    barRect = Rect.fromLTRB(
                      left,
                      pFrom.dy - barThick * 0.5,
                      right,
                      pFrom.dy + barThick * 0.5,
                    );
                  } else {
                    final top = math.min(pFrom.dy, pTo.dy);
                    final bottom = math.max(
                      top + 1.5 * scale,
                      math.max(pFrom.dy, pTo.dy),
                    );
                    barRect = Rect.fromLTRB(
                      pFrom.dx - barThick * 0.5,
                      top,
                      pFrom.dx + barThick * 0.5,
                      bottom,
                    );
                  }
                  canvas.drawRect(barRect, Paint()..color = fillColor);
                }
              },
          paintForeground: !widget.showValues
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
                  final valLabels = widget.horizontal
                      ? layout.xLabels
                      : layout.yLabels;
                  final valScale = widget.horizontal
                      ? layout.xScale
                      : layout.yScale;
                  final span = valScale.max - valScale.min;
                  double? lastEdge;

                  for (var i = 0; i < count; i++) {
                    final s = steps[i];
                    if (hidden.contains(s.seriesIndex)) continue;
                    final label = widget.valueAxis.formatValue(
                      s.delta.abs(),
                      step: valLabels.step,
                      span: span,
                    );
                    final display =
                        (s.kind == BuiWaterfallStepKind.decrease && s.delta < 0)
                        ? '-$label'
                        : label;

                    final topVal = s.delta >= 0
                        ? math.max(s.from, s.to)
                        : math.min(s.from, s.to);
                    final pt = widget.horizontal
                        ? layout.mapDomain(topVal, i.toDouble())
                        : layout.mapDomain(i.toDouble(), topVal);
                    if (!layout.plotRect.inflate(6.0).contains(pt)) continue;

                    if (widget.horizontal) {
                      final positive = s.delta >= 0;
                      final yTop = pt.dy - fontSize * 0.58;
                      if (lastEdge == null ||
                          (pt.dy - lastEdge).abs() >= fontSize * 1.02) {
                        lastEdge = pt.dy;
                        BuiAxesAndGridPainter.paintChartText(
                          canvas,
                          display,
                          Offset(
                            positive
                                ? pt.dx + 4.0 * scale
                                : pt.dx - 4.0 * scale,
                            yTop,
                          ),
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
                      final halfW =
                          BuiSceneGeom.textWidth(
                            display,
                            BuiAxisLabelsLayout.textSize,
                            metrics: metrics,
                          ) *
                          0.5;
                      if (lastEdge == null ||
                          pt.dx - halfW >= lastEdge + 3.0 * scale) {
                        lastEdge = pt.dx + halfW;
                        final positive = s.delta >= 0;
                        final rawY = positive
                            ? math.max(
                                layout.canvasBounds.top + 2.0,
                                pt.dy - fontSize - 3.0 * scale,
                              )
                            : math.min(
                                layout.plotRect.bottom - fontSize,
                                pt.dy + 3.0 * scale,
                              );
                        BuiAxesAndGridPainter.paintChartText(
                          canvas,
                          display,
                          Offset(pt.dx, rawY),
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
