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

import 'package:flutter/widgets.dart';

import '../../core/core.dart';
import 'category_legend_layout.dart';

/// Two-period slopegraph (`<Slope>`, chart `#26`).
///
/// Ported from `addons/bui-charts/src/derived/category.rs` (`slope`).
/// Connects `before` at `x = 0` to `after` at `x = 1` over domain `[-0.25, 1.25]`,
/// coloring rising lines in `colors.good` and falling lines in `colors.bad`
/// when [colorByChange] is `true` (or per-item palette colors when `false`).
class BuiSlope<T> extends StatefulWidget {
  const BuiSlope({
    super.key,
    required this.data,
    required this.name,
    required this.before,
    required this.after,
    this.beforeLabel = 'Before',
    this.afterLabel = 'After',
    this.colorByChange = true,
    this.showValues = true,
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(
      placement: BuiLegendPlacement.right,
    ),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Slope chart',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) before;
  final double Function(T row) after;
  final String beforeLabel;
  final String afterLabel;
  final bool colorByChange;
  final bool showValues;
  final BuiAxisConfig yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  State<BuiSlope<T>> createState() => _BuiSlopeState<T>();
}

class _BuiSlopeState<T> extends State<BuiSlope<T>> {
  BuiChartInteractionController? _ownedController;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController());

  @override
  void didUpdateWidget(BuiSlope<T> oldWidget) {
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

  Color _itemColor(int index, double delta, BuiChartColors colors) {
    if (widget.colorByChange) {
      return delta >= 0.0 ? colors.good : colors.bad;
    }
    return colors.series(index);
  }

  int? _nearestItem(
    Offset localPos,
    BuiCartesianPlotLayout layout,
    List<double> befores,
    List<double> afters,
    Set<int> hidden,
  ) {
    if (!layout.plotRect.contains(localPos)) return null;
    var bestIdx = -1;
    var bestDist = double.infinity;
    for (var i = 0; i < befores.length; i++) {
      if (hidden.contains(i)) continue;
      final a = befores[i];
      final b = afters[i];
      if (!a.isFinite || !b.isFinite) continue;
      final p0 = layout.mapDomain(0.0, a);
      final p1 = layout.mapDomain(1.0, b);
      final d = BuiSceneGeom.distanceToSegment(p0, p1, localPos);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx >= 0 ? bestIdx : null;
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
    final befores = <double>[for (final r in rows) widget.before(r)];
    final afters = <double>[for (final r in rows) widget.after(r)];
    final count = names.length;

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final hidden = _controller.hiddenSeries;
        var yExt = const BuiExtent();
        for (var i = 0; i < count; i++) {
          if (hidden.contains(i)) continue;
          yExt = yExt.add(befores[i]).add(afters[i]);
        }

        final xAxis = BuiAxisConfig(
          categories: <String>[widget.beforeLabel, widget.afterLabel],
          min: -0.25,
          max: 1.25,
          grid: true,
        );

        BuiTooltipPayload? buildTooltip(
          int idx,
          Offset anchor,
          BuiCartesianPlotLayout layout,
        ) {
          if (idx < 0 || idx >= count) return null;
          final a = befores[idx];
          final b = afters[idx];
          if (!a.isFinite || !b.isFinite) return null;
          final delta = b - a;
          final c = _itemColor(idx, delta, layout.chartTheme.colors);
          final span = layout.yScale.max - layout.yScale.min;
          final step = layout.yLabels.step;
          return BuiTooltipPayload(
            localAnchor: anchor,
            viewportSize: layout.canvasBounds.size,
            title: names[idx],
            accentColor: c,
            rows: <BuiTooltipRow>[
              BuiTooltipRow(
                color: c,
                label: widget.beforeLabel,
                value: widget.yAxis.formatValue(a, step: step, span: span),
                numericValue: a,
              ),
              BuiTooltipRow(
                color: c,
                label: widget.afterLabel,
                value: widget.yAxis.formatValue(b, step: step, span: span),
                numericValue: b,
              ),
              BuiTooltipRow(
                label: 'Change',
                value:
                    '${delta >= 0 ? '+' : ''}${BuiChartFormat.trimmed(delta)}',
                numericValue: delta,
              ),
            ],
          );
        }

        return BuiCartesianChartScaffold(
          semanticLabel: widget.semanticLabel,
          semanticSummary:
              '$count items from ${widget.beforeLabel} to ${widget.afterLabel}',
          xAxis: xAxis,
          yAxis: widget.yAxis,
          xExtent: const (-0.25, 1.25),
          yExtent: yExt.forScale(widget.yAxis.scale),
          exactX: true,
          legendConfig: resolveRightLegendWidth(
            context,
            widget.legend,
            constraints,
          ),
          seriesCount: count,
          legendEntriesBuilder: (BuiChartTheme t, Set<int> hiddenSet) =>
              <BuiLegendSeriesEntry>[
                for (var i = 0; i < count; i++)
                  BuiLegendSeriesEntry(
                    index: i,
                    name: names[i],
                    color: _itemColor(i, afters[i] - befores[i], t.colors),
                    hidden: hiddenSet.contains(i),
                    values: <double>[befores[i], afters[i]],
                  ),
              ],
          tooltipConfig: widget.tooltip,
          enableZoomAndSelect: false,
          controller: _controller,
          pointCount: count,
          onActivatePointIndex:
              (
                int idx,
                BuiCartesianPlotLayout layout,
                BuiChartInteractionController ctrl,
              ) {
                if (hidden.contains(idx)) return;
                final a = befores[idx];
                final b = afters[idx];
                if (!a.isFinite || !b.isFinite) return;
                final mid = layout.mapDomain(0.5, (a + b) * 0.5);
                ctrl.setHover(
                  localPosition: mid,
                  pointIndex: idx,
                  tooltip: buildTooltip(idx, mid, layout),
                );
              },
          semanticMarksBuilder:
              (BuiCartesianPlotLayout layout, BuiChartInteractionController _) {
                if (count > 64) return const <BuiSemanticMark>[];
                final marks = <BuiSemanticMark>[];
                for (var i = 0; i < count; i++) {
                  if (hidden.contains(i)) continue;
                  final a = befores[i];
                  final b = afters[i];
                  if (!a.isFinite || !b.isFinite) continue;
                  final p0 = layout.mapDomain(0.0, a);
                  final p1 = layout.mapDomain(1.0, b);
                  marks.add(
                    BuiSemanticMark(
                      bounds: Rect.fromPoints(p0, p1).inflate(6.0),
                      label: names[i],
                      value:
                          '${widget.beforeLabel}: ${BuiChartFormat.trimmed(a)}, ${widget.afterLabel}: ${BuiChartFormat.trimmed(b)}',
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
                final idx = _nearestItem(
                  localPos,
                  layout,
                  befores,
                  afters,
                  hidden,
                );
                if (idx == null) return null;
                return buildTooltip(idx, localPos, layout);
              },
          paintPlot:
              (
                Canvas canvas,
                BuiCartesianPlotLayout layout,
                BuiChartInteractionController ctrl,
              ) {
                final scale = layout.chartTheme.metrics.scale;
                final activeIdx =
                    ctrl.hoveredPointIndex ??
                    (ctrl.hoverLocalPosition != null
                        ? _nearestItem(
                            ctrl.hoverLocalPosition!,
                            layout,
                            befores,
                            afters,
                            hidden,
                          )
                        : null);

                for (var i = 0; i < count; i++) {
                  if (hidden.contains(i)) continue;
                  final a = befores[i];
                  final b = afters[i];
                  if (!a.isFinite || !b.isFinite) continue;
                  final baseColor = _itemColor(
                    i,
                    b - a,
                    layout.chartTheme.colors,
                  );
                  final dim = activeIdx != null && activeIdx != i;
                  final effColor = dim
                      ? baseColor.withValues(alpha: 0.32)
                      : baseColor;
                  final strokeW = (activeIdx == i ? 3.0 : 2.0) * scale;

                  final p0 = layout.mapDomain(0.0, a);
                  final p1 = layout.mapDomain(1.0, b);
                  canvas.drawLine(
                    p0,
                    p1,
                    Paint()
                      ..color = effColor
                      ..strokeWidth = strokeW
                      ..strokeCap = StrokeCap.round
                      ..isAntiAlias = true,
                  );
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
                final diam = 8.0 * scale;
                final fontSize =
                    BuiAxisLabelsLayout.textSize * scale * metrics.textScale;
                final activeIdx =
                    ctrl.hoveredPointIndex ??
                    (ctrl.hoverLocalPosition != null
                        ? _nearestItem(
                            ctrl.hoverLocalPosition!,
                            layout,
                            befores,
                            afters,
                            hidden,
                          )
                        : null);

                final leftCandidates = <(int, Offset, Color, String)>[];
                final rightCandidates = <(int, Offset, Color, String)>[];
                final span = layout.yScale.max - layout.yScale.min;
                final step = layout.yLabels.step;

                for (var i = 0; i < count; i++) {
                  if (hidden.contains(i)) continue;
                  final a = befores[i];
                  final b = afters[i];
                  if (!a.isFinite || !b.isFinite) continue;
                  final baseColor = _itemColor(
                    i,
                    b - a,
                    layout.chartTheme.colors,
                  );
                  final dim = activeIdx != null && activeIdx != i;
                  final effColor = dim
                      ? baseColor.withValues(alpha: 0.35)
                      : baseColor;

                  final p0 = layout.mapDomain(0.0, a);
                  final p1 = layout.mapDomain(1.0, b);
                  if (layout.plotRect.inflate(2.0).contains(p0)) {
                    BuiAxesAndGridPainter.paintPointMarker(
                      canvas,
                      p0,
                      diameter: activeIdx == i ? diam * 1.35 : diam,
                      fill: effColor,
                    );
                  }
                  if (layout.plotRect.inflate(2.0).contains(p1)) {
                    BuiAxesAndGridPainter.paintPointMarker(
                      canvas,
                      p1,
                      diameter: activeIdx == i ? diam * 1.35 : diam,
                      fill: effColor,
                    );
                  }

                  if (widget.showValues) {
                    leftCandidates.add((
                      i,
                      p0,
                      dim
                          ? layout.chartTheme.frame.mutedForeground.withValues(
                              alpha: 0.45,
                            )
                          : layout.chartTheme.frame.foreground,
                      widget.yAxis.formatValue(a, step: step, span: span),
                    ));
                    rightCandidates.add((
                      i,
                      p1,
                      dim
                          ? layout.chartTheme.frame.mutedForeground.withValues(
                              alpha: 0.45,
                            )
                          : layout.chartTheme.frame.foreground,
                      widget.yAxis.formatValue(b, step: step, span: span),
                    ));
                  }
                }

                if (widget.showValues) {
                  void drawColumnLabels(
                    List<(int, Offset, Color, String)> items, {
                    required bool onLeft,
                  }) {
                    items.sort((a, b) => a.$2.dy.compareTo(b.$2.dy));
                    double? lastY;
                    final dxOffset = diam * 0.5 + 5.0 * scale;
                    for (final entry in items) {
                      final rawY = entry.$2.dy - fontSize * 0.58;
                      if (lastY == null || rawY - lastY >= fontSize * 1.02) {
                        lastY = rawY;
                        BuiAxesAndGridPainter.paintChartText(
                          canvas,
                          entry.$4,
                          Offset(
                            onLeft
                                ? entry.$2.dx - dxOffset
                                : entry.$2.dx + dxOffset,
                            rawY,
                          ),
                          metrics: metrics,
                          color: entry.$3,
                          fontSize: fontSize,
                          align: onLeft ? TextAlign.right : TextAlign.left,
                          clampHorizontalBounds: (
                            layout.plotRect.left + 2.0,
                            layout.plotRect.right - 2.0,
                          ),
                        );
                      }
                    }
                  }

                  drawColumnLabels(leftCandidates, onLeft: true);
                  drawColumnLabels(rightCandidates, onLeft: false);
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
