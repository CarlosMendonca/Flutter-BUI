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

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../../core/core.dart';
import 'xy_chart.dart';

(List<int>, List<String>) _assignGroups<T>(
  List<T> rows,
  String Function(T row)? groupFn,
) {
  final names = <String>[];
  final indexMap = <String, int>{};
  final assigned = <int>[];
  for (final item in rows) {
    final label = groupFn != null ? groupFn(item) : '';
    final slot = indexMap.putIfAbsent(label, () {
      names.add(label);
      return names.length - 1;
    });
    assigned.add(slot);
  }
  return (assigned, names);
}

BuiAxisConfig _buildCategoryAxis(List<String> names) {
  if (names.length == 1 && names.first.isEmpty) {
    return const BuiAxisConfig(
      placement: BuiAxisPlacement.hidden,
      min: -0.5,
      max: 0.5,
      grid: false,
    );
  }
  return BuiAxisConfig.categorical(names, grid: false);
}

/// Native 100% Dart/Flutter port of `<Barcode>` (`src/derived/distribution.rs`).
///
/// Draws every individual observation as a crisp vertical tick along `x`,
/// stacked into horizontal lanes when [group] is provided.
class BuiBarcode<T> extends StatefulWidget {
  const BuiBarcode({
    super.key,
    required this.data,
    required this.value,
    this.group,
    this.tickWidth = 1.5,
    this.color,
    this.xAxis = const BuiAxisConfig(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Barcode',
  });

  final BuiDataset<T> data;
  final double Function(T row) value;
  final String Function(T row)? group;
  final double tickWidth;
  final Color? color;
  final BuiAxisConfig xAxis;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  State<BuiBarcode<T>> createState() => _BuiBarcodeState<T>();
}

class _BuiBarcodeState<T> extends State<BuiBarcode<T>> {
  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiBarcode<T> oldWidget) {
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
      return const BuiChartEmptyState(message: 'No data');
    }

    final (assigned, names) = _assignGroups(rows, widget.group);
    final ticks = <(double, int)>[];
    for (var i = 0; i < rows.length; i++) {
      final v = widget.value(rows[i]);
      if (v.isFinite) {
        ticks.add((v, assigned[i]));
      }
    }
    if (ticks.isEmpty) {
      return const BuiChartEmptyState(message: 'No data');
    }
    ticks.sort((a, b) => a.$1.compareTo(b.$1));

    final xExtent = BuiExtent.of(
      ticks.map((e) => e.$1),
    ).forScale(widget.xAxis.scale);
    final yAxis = _buildCategoryAxis(names);

    return BuiCartesianChartScaffold(
      controller: widget.controller,
      xAxis: widget.xAxis,
      yAxis: yAxis,
      xExtent: xExtent,
      yExtent: (-0.5, names.length - 0.5),
      exactY: true,
      selectionMode: BuiSelectionMode.x,
      legendConfig: const BuiLegendConfig.hidden(),
      tooltipConfig: widget.tooltip,
      semanticLabel: widget.semanticLabel,
      semanticSummary:
          '${ticks.length} observations across ${names.length} groups',
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final scale = layout.chartTheme.metrics.scale;
            final strokeW = math.max(0.75, widget.tickWidth * scale);
            for (final (val, slot) in ticks) {
              final px = layout.mapDomain(val, slot.toDouble()).dx;
              if (px < layout.plotRect.left - strokeW ||
                  px > layout.plotRect.right + strokeW) {
                continue;
              }
              final topY = layout.mapDomain(val, slot + 0.35).dy;
              final bottomY = layout.mapDomain(val, slot - 0.35).dy;
              final baseColor =
                  widget.color ?? layout.chartTheme.colors.series(slot);
              canvas.drawLine(
                Offset(px, topY),
                Offset(px, bottomY),
                Paint()
                  ..color = baseColor.withValues(alpha: 0.8)
                  ..strokeWidth = strokeW
                  ..strokeCap = StrokeCap.butt,
              );
            }
          },
      resolveHover: !widget.tooltip.isVisible
          ? null
          : (
              Offset localPos,
              BuiCartesianPlotLayout layout,
              BuiChartInteractionController ctrl,
            ) {
              final scale = layout.chartTheme.metrics.scale;
              final (_, domY) = layout.unmapLocal(localPos);
              final targetSlot = domY.round().clamp(0, names.length - 1);
              int? bestIdx;
              var bestDx = double.infinity;
              for (var i = 0; i < ticks.length; i++) {
                final (val, slot) = ticks[i];
                if (names.length > 1 && slot != targetSlot) continue;
                final px = layout.mapDomain(val, slot.toDouble()).dx;
                final dx = (px - localPos.dx).abs();
                if (dx <= 10.0 * scale && dx < bestDx) {
                  bestDx = dx;
                  bestIdx = i;
                }
              }
              if (bestIdx == null) return null;
              final (hitVal, hitSlot) = ticks[bestIdx];
              final anchor = layout.mapDomain(hitVal, hitSlot.toDouble());
              final baseColor =
                  widget.color ?? layout.chartTheme.colors.series(hitSlot);
              final groupTitle = names[hitSlot].isEmpty
                  ? 'Observation'
                  : names[hitSlot];
              return BuiTooltipPayload(
                localAnchor: anchor,
                viewportSize: layout.canvasBounds.size,
                title: groupTitle,
                accentColor: baseColor,
                crosshairX: anchor.dx,
                rows: <BuiTooltipRow>[
                  BuiTooltipRow(
                    color: baseColor,
                    label: widget.xAxis.label ?? 'Value',
                    value: widget.xAxis.formatValue(
                      hitVal,
                      span: layout.xScale.max - layout.xScale.min,
                    ),
                    numericValue: hitVal,
                  ),
                ],
              );
            },
    );
  }
}

/// Native 100% Dart/Flutter port of `<Beeswarm>` (`src/derived/distribution.rs`).
///
/// Places every individual point at its exact `x` value and symmetrically offsets
/// overlapping neighbours vertically so zero circles collide within each group.
class BuiBeeswarm<T> extends StatefulWidget {
  const BuiBeeswarm({
    super.key,
    required this.data,
    required this.value,
    this.group,
    this.pointSize = 5.0,
    this.xAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.hidden(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Beeswarm',
  });

  final BuiDataset<T> data;
  final double Function(T row) value;
  final String Function(T row)? group;
  final double pointSize;
  final BuiAxisConfig xAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Exact port of `swarm()` in `addons/bui-charts/src/derived/distribution.rs`.
  static List<double> computeSwarmOffsets(
    List<double> values, {
    required double spread,
    double step = 0.045,
    double limit = 0.45,
  }) {
    final n = values.length;
    if (n == 0) return const <double>[];
    final order = List<int>.generate(n, (int i) => i)
      ..sort((int a, int b) => values[a].compareTo(values[b]));
    final placed = <(double, double)>[];
    final offsets = List<double>.filled(n, 0.0);
    final safeSpread = spread > 0.0 ? spread : 1.0;
    final safeStep = step > 0.0 ? step : 0.045;

    for (final index in order) {
      final val = values[index];
      var chosen = 0.0;
      for (var attempt = 0; attempt < 200; attempt++) {
        final level = ((attempt + 1) ~/ 2) * safeStep;
        final offset = attempt.isEven ? level : -level;
        if (offset.abs() > limit) {
          chosen = 0.0;
          break;
        }
        var clear = true;
        for (var p = placed.length - 1; p >= 0; p--) {
          final (otherVal, otherAt) = placed[p];
          if (val - otherVal >= safeSpread) break;
          final dx = (val - otherVal) / safeSpread;
          final dy = (offset - otherAt) / safeStep;
          if (math.sqrt(dx * dx + dy * dy) < 1.0) {
            clear = false;
            break;
          }
        }
        if (clear) {
          chosen = offset;
          break;
        }
      }
      placed.add((val, chosen));
      offsets[index] = chosen;
    }
    return offsets;
  }

  @override
  State<BuiBeeswarm<T>> createState() => _BuiBeeswarmState<T>();
}

class _BuiBeeswarmState<T> extends State<BuiBeeswarm<T>> {
  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiBeeswarm<T> oldWidget) {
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
      return const BuiChartEmptyState(message: 'No data');
    }

    final (assigned, names) = _assignGroups(rows, widget.group);
    final rawValues = List<double>.generate(
      rows.length,
      (int i) => widget.value(rows[i]),
    );

    double? minV;
    double? maxV;
    for (final v in rawValues) {
      if (!v.isFinite) continue;
      minV = minV == null ? v : math.min(minV, v);
      maxV = maxV == null ? v : math.max(maxV, v);
    }
    if (minV == null || maxV == null) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final span = maxV - minV;
    final spread = span > 0.0 ? span / 90.0 : 1.0;
    final count = names.length;
    final packedRows = <List<double>>[];

    for (var slot = 0; slot < count; slot++) {
      final picked = <double>[];
      for (var i = 0; i < rawValues.length; i++) {
        if (assigned[i] == slot && rawValues[i].isFinite) {
          picked.add(rawValues[i]);
        }
      }
      final offsets = BuiBeeswarm.computeSwarmOffsets(
        picked,
        spread: spread,
        step: 0.045,
        limit: 0.45,
      );
      for (var k = 0; k < picked.length; k++) {
        final cells = List<double>.filled(1 + count, double.nan);
        cells[0] = picked[k];
        cells[1 + slot] = slot + offsets[k];
        packedRows.add(cells);
      }
    }

    final seriesList = <BuiXySeriesSpec<List<double>>>[
      for (var slot = 0; slot < count; slot++)
        BuiXySeriesSpec<List<double>>(
          name: names[slot].isEmpty ? 'Values' : names[slot],
          x: (List<double> r) => r[0],
          y: (List<double> r) => r[1 + slot],
          pointSize: widget.pointSize,
        ),
    ];

    return BuiXyChart<List<double>>(
      data: BuiDataset.list(packedRows),
      series: seriesList,
      xAxis: widget.xAxis,
      yAxis: _buildCategoryAxis(names),
      legend: widget.legend,
      tooltip: widget.tooltip,
      controller: widget.controller,
      semanticLabel: widget.semanticLabel,
    );
  }
}

/// Native 100% Dart/Flutter port of `<Ridgeline>` (`src/derived/distribution.rs`).
///
/// Computes Silverman Gaussian kernel density curves per group and paints
/// overlapping mountain ridges in painter's order (`Jan .. Dec` top to bottom).
class BuiRidgeline<T> extends StatefulWidget {
  const BuiRidgeline({
    super.key,
    required this.data,
    required this.value,
    required this.group,
    this.bandwidth,
    this.overlap = 1.6,
    this.fillOpacity = 0.75,
    this.xAxis = const BuiAxisConfig(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Ridgeline',
  });

  static const int _densityPoints = 128;

  final BuiDataset<T> data;
  final double Function(T row) value;
  final String Function(T row) group;
  final double? bandwidth;
  final double overlap;
  final double fillOpacity;
  final BuiAxisConfig xAxis;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Evaluates Gaussian KDE over [grid] with [bandwidth] (`density` in `distribution.rs`).
  static List<double> computeGaussianKde(
    List<double> values,
    List<double> grid,
    double bandwidth,
  ) {
    final safeBw = bandwidth > 0.0 ? bandwidth : 1.0;
    final n = math.max(1, values.length);
    final norm = 1.0 / (n * safeBw * math.sqrt(2.0 * math.pi));
    return <double>[
      for (final at in grid)
        () {
          var sum = 0.0;
          for (final v in values) {
            final z = (at - v) / safeBw;
            sum += math.exp(-0.5 * z * z);
          }
          return sum * norm;
        }(),
    ];
  }

  /// Silverman's rule-of-thumb bandwidth `1.06 * sigma * n^(-0.2)`.
  static double silvermanBandwidth(List<double> values) {
    final sd = BuiCalc.stdDev.apply(values) ?? 0.0;
    final n = math.max(1, values.length);
    final bw = 1.06 * sd * math.pow(n, -0.2);
    return (bw.isFinite && bw > 0.0) ? bw : 1.0;
  }

  @override
  State<BuiRidgeline<T>> createState() => _BuiRidgelineState<T>();
}

class _BuiRidgelineState<T> extends State<BuiRidgeline<T>> {
  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiRidgeline<T> oldWidget) {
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
      return const BuiChartEmptyState(message: 'No data');
    }

    final (assigned, names) = _assignGroups(rows, widget.group);
    final values = List<double>.generate(
      rows.length,
      (int i) => widget.value(rows[i]),
    );
    final count = names.length;
    if (count == 0) {
      return const BuiChartEmptyState(message: 'No data');
    }

    double? minVal;
    double? maxVal;
    final sets = List<List<double>>.generate(count, (_) => <double>[]);
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (!v.isFinite) continue;
      sets[assigned[i]].add(v);
      minVal = minVal == null ? v : math.min(minVal, v);
      maxVal = maxVal == null ? v : math.max(maxVal, v);
    }
    if (minVal == null || maxVal == null) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final widths = <double>[
      for (final s in sets)
        widget.bandwidth ?? BuiRidgeline.silvermanBandwidth(s),
    ];
    final widest = widths.fold<double>(0.0, math.max);
    final low = minVal - widest * 3.0;
    final high = maxVal + widest * 3.0;

    const pts = BuiRidgeline._densityPoints;
    final grid = List<double>.generate(
      pts,
      (int step) => low + (high - low) * (step / (pts - 1)),
    );
    final curves = <List<double>>[
      for (var slot = 0; slot < count; slot++)
        BuiRidgeline.computeGaussianKde(sets[slot], grid, widths[slot]),
    ];

    var peak = 0.0;
    for (final curve in curves) {
      for (final d in curve) {
        if (d.isFinite && d > peak) peak = d;
      }
    }

    final heightFactor = math.max(0.05, widget.overlap);
    final reversedNames = names.reversed.toList(growable: false);
    final yAxis = BuiAxisConfig(
      categories: reversedNames,
      min: -0.2,
      max: (count - 1) + heightFactor,
      grid: false,
    );

    return BuiCartesianChartScaffold(
      controller: widget.controller,
      xAxis: widget.xAxis,
      yAxis: yAxis,
      xExtent: (low, high),
      yExtent: (-0.2, (count - 1) + heightFactor),
      exactX: true,
      exactY: true,
      selectionMode: BuiSelectionMode.x,
      legendConfig: const BuiLegendConfig.hidden(),
      tooltipConfig: widget.tooltip,
      semanticLabel: widget.semanticLabel,
      semanticSummary: '$count density ridges',
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController ctrl,
          ) {
            final scale = layout.chartTheme.metrics.scale;
            final alpha = widget.fillOpacity.clamp(0.0, 1.0);

            for (var slot = 0; slot < count; slot++) {
              final floorYVal = (count - 1 - slot).toDouble();
              final curve = curves[slot];
              final seriesColor = layout.chartTheme.colors.series(slot);

              final areaPath = Path();
              final crestPath = Path();
              final firstBase = layout.mapDomain(grid.first, floorYVal);
              final lastBase = layout.mapDomain(grid.last, floorYVal);
              areaPath.moveTo(firstBase.dx, firstBase.dy);

              for (var step = 0; step < pts; step++) {
                final scaledH = peak > 0.0
                    ? (curve[step] / peak) * heightFactor
                    : 0.0;
                final pt = layout.mapDomain(grid[step], floorYVal + scaledH);
                areaPath.lineTo(pt.dx, pt.dy);
                if (step == 0) {
                  crestPath.moveTo(pt.dx, pt.dy);
                } else {
                  crestPath.lineTo(pt.dx, pt.dy);
                }
              }
              areaPath
                ..lineTo(lastBase.dx, lastBase.dy)
                ..close();

              canvas.drawPath(
                areaPath,
                Paint()
                  ..color = seriesColor.withValues(alpha: alpha)
                  ..style = PaintingStyle.fill,
              );
              canvas.drawPath(
                crestPath,
                Paint()
                  ..color = seriesColor
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 1.5 * scale
                  ..strokeJoin = StrokeJoin.round,
              );
            }
          },
      resolveHover: !widget.tooltip.isVisible
          ? null
          : (
              Offset localPos,
              BuiCartesianPlotLayout layout,
              BuiChartInteractionController ctrl,
            ) {
              final (domX, domY) = layout.unmapLocal(localPos);
              if (domX < grid.first || domX > grid.last) return null;
              final stepIdx = (((domX - low) / (high - low)) * (pts - 1))
                  .round()
                  .clamp(0, pts - 1);
              final xAt = grid[stepIdx];
              final px = layout.mapDomain(xAt, 0.0).dx;

              // Find hovered ridge slot closest to cursor Y.
              final revSlot = domY.floor().clamp(0, count - 1);
              final hoveredSlot = (count - 1 - revSlot).clamp(0, count - 1);

              final tipRows = <BuiTooltipRow>[
                for (var slot = 0; slot < math.min(count, 8); slot++)
                  BuiTooltipRow(
                    color: layout.chartTheme.colors.series(slot),
                    label: names[slot],
                    value: BuiChartFormat.fixed(curves[slot][stepIdx], 3),
                    numericValue: curves[slot][stepIdx],
                    highlighted: slot == hoveredSlot,
                  ),
              ];

              return BuiTooltipPayload(
                localAnchor: localPos,
                viewportSize: layout.canvasBounds.size,
                title: widget.xAxis.formatValue(
                  xAt,
                  span: layout.xScale.max - layout.xScale.min,
                ),
                accentColor: layout.chartTheme.colors.series(hoveredSlot),
                crosshairX: px,
                rows: tipRows,
              );
            },
    );
  }
}

/// Native 100% Dart/Flutter port of `<Horizon>` (`src/derived/distribution.rs`).
///
/// Slices positive and negative excursions of multiple dense series into
/// `bands` (`1..8`) progressive-opacity colour bands folded into compact rows.
class BuiHorizon<T> extends StatefulWidget {
  const BuiHorizon({
    super.key,
    required this.data,
    required this.x,
    required this.series,
    this.bands = 3,
    this.positive,
    this.negative,
    this.xAxis = const BuiAxisConfig(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Horizon',
  });

  final BuiDataset<T> data;
  final double Function(T row) x;
  final List<BuiTrendSeriesSpec<T>> series;
  final int bands;
  final Color? positive;
  final Color? negative;
  final BuiAxisConfig xAxis;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;

  @override
  State<BuiHorizon<T>> createState() => _BuiHorizonState<T>();
}

class _BuiHorizonState<T> extends State<BuiHorizon<T>> {
  int? _hoverSampleIndex;
  Offset? _hoverAnchor;

  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiHorizon<T> oldWidget) {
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
    if (rows.isEmpty || widget.series.isEmpty) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final chartTheme = BuiChartTheme.of(context);
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final levels = math.max(1, widget.bands);
    final upColor = widget.positive ?? chartTheme.colors.good;
    final downColor = widget.negative ?? chartTheme.colors.bad;

    final xs = List<double>.generate(rows.length, (int i) => widget.x(rows[i]));
    final xExt = BuiExtent.of(xs).finite;
    if (xExt == null) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final seriesCount = widget.series.length;
    final names = <String>[
      for (var s = 0; s < seriesCount; s++)
        widget.series[s].name ?? 'Series ${s + 1}',
    ];
    final seriesValues = <List<double>>[
      for (var s = 0; s < seriesCount; s++)
        List<double>.generate(
          rows.length,
          (int i) => widget.series[s].y(rows[i]),
        ),
    ];
    final steps = <double>[
      for (final vals in seriesValues)
        () {
          var top = 0.0;
          for (final v in vals) {
            if (v.isFinite && v.abs() > top) top = v.abs();
          }
          return top > 0.0 ? top / levels : 1.0;
        }(),
    ];

    final xScale = BuiNumericScale.exact(
      kind: widget.xAxis.scale,
      extent: xExt,
      hardMin: widget.xAxis.min,
      hardMax: widget.xAxis.max,
      softMin: widget.xAxis.softMin,
      softMax: widget.xAxis.softMax,
      isTime: widget.xAxis.isTime,
      utcOffsetMinutes: widget.xAxis.utcOffsetMinutes,
      reverse: widget.xAxis.reverse,
    );

    final labelGutterWidth = 96.0 * scale;
    final axisGutterH =
        BuiAxisLabelsLayout.horizontalGutterHeight(widget.xAxis, metrics) +
        4.0 * scale;

    return BuiChartSemantics.wrapChart(
      context: context,
      chartLabel: widget.semanticLabel,
      summaryValue: '$seriesCount horizon metrics, $levels bands',
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final totalW = math.max(
            120.0,
            constraints.maxWidth.isFinite ? constraints.maxWidth : 480.0,
          );
          final totalH = math.max(
            48.0,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 220.0,
          );
          final plotLeft = labelGutterWidth;
          final plotRight = math.max(plotLeft + 24.0, totalW - 8.0 * scale);
          final plotW = plotRight - plotLeft;
          final usableRowsH = math.max(
            24.0,
            totalH - axisGutterH - 8.0 * scale,
          );
          final rowGap = 4.0 * scale;
          final singleRowH = math.max(
            14.0,
            (usableRowsH - rowGap * (seriesCount - 1)) / seriesCount,
          );

          final xLabels = BuiAxisLabelsLayout.compute(
            scale: xScale,
            axis: widget.xAxis,
            metrics: metrics,
            lengthPx: plotW,
            spacingPx: BuiAxisLabelsLayout.xTickSpacing,
            toLocalPx: (double f) => plotLeft + plotW * f,
          );

          BuiTooltipPayload? activeTooltip;
          double? crosshairX;
          if (_hoverSampleIndex != null &&
              _hoverAnchor != null &&
              _hoverSampleIndex! >= 0 &&
              _hoverSampleIndex! < xs.length) {
            final idx = _hoverSampleIndex!;
            final xVal = xs[idx];
            crosshairX = plotLeft + plotW * xScale.fraction(xVal);
            activeTooltip = BuiTooltipPayload(
              localAnchor: _hoverAnchor!,
              viewportSize: Size(totalW, totalH),
              title: widget.xAxis.formatValue(
                xVal,
                span: xScale.max - xScale.min,
              ),
              rows: <BuiTooltipRow>[
                for (var s = 0; s < seriesCount; s++)
                  if (seriesValues[s][idx].isFinite)
                    BuiTooltipRow(
                      color: seriesValues[s][idx] >= 0 ? upColor : downColor,
                      label: names[s],
                      value: BuiChartFormat.trimmed(seriesValues[s][idx]),
                      numericValue: seriesValues[s][idx],
                    ),
              ],
            );
          }

          return MouseRegion(
            onHover: (PointerHoverEvent e) {
              if (e.localPosition.dx < plotLeft ||
                  e.localPosition.dx > plotRight) {
                if (_hoverSampleIndex != null) {
                  setState(() {
                    _hoverSampleIndex = null;
                    _hoverAnchor = null;
                  });
                }
                return;
              }
              final frac = ((e.localPosition.dx - plotLeft) / plotW).clamp(
                0.0,
                1.0,
              );
              final targetX = xScale.invert(frac);
              var bestIdx = 0;
              var bestDist = double.infinity;
              for (var i = 0; i < xs.length; i++) {
                final d = (xs[i] - targetX).abs();
                if (d < bestDist) {
                  bestDist = d;
                  bestIdx = i;
                }
              }
              if (_hoverSampleIndex != bestIdx ||
                  _hoverAnchor != e.localPosition) {
                setState(() {
                  _hoverSampleIndex = bestIdx;
                  _hoverAnchor = e.localPosition;
                });
              }
            },
            onExit: (_) {
              if (_hoverSampleIndex != null) {
                setState(() {
                  _hoverSampleIndex = null;
                  _hoverAnchor = null;
                });
              }
            },
            child: Stack(
              fit: StackFit.passthrough,
              children: <Widget>[
                CustomPaint(
                  size: Size(totalW, totalH),
                  painter: _HorizonPainter(
                    xs: xs,
                    names: names,
                    seriesValues: seriesValues,
                    steps: steps,
                    levels: levels,
                    upColor: upColor,
                    downColor: downColor,
                    xScale: xScale,
                    xAxis: widget.xAxis,
                    xLabels: xLabels,
                    plotLeft: plotLeft,
                    plotW: plotW,
                    topPad: 4.0 * scale,
                    singleRowH: singleRowH,
                    rowGap: rowGap,
                    crosshairX: crosshairX,
                    chartTheme: chartTheme,
                  ),
                ),
                if (activeTooltip != null && widget.tooltip.isVisible)
                  _SimplePositionedTooltip(
                    payload: activeTooltip,
                    tooltipConfig: widget.tooltip,
                    chartTheme: chartTheme,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HorizonPainter extends CustomPainter {
  const _HorizonPainter({
    required this.xs,
    required this.names,
    required this.seriesValues,
    required this.steps,
    required this.levels,
    required this.upColor,
    required this.downColor,
    required this.xScale,
    required this.xAxis,
    required this.xLabels,
    required this.plotLeft,
    required this.plotW,
    required this.topPad,
    required this.singleRowH,
    required this.rowGap,
    required this.crosshairX,
    required this.chartTheme,
  });

  final List<double> xs;
  final List<String> names;
  final List<List<double>> seriesValues;
  final List<double> steps;
  final int levels;
  final Color upColor;
  final Color downColor;
  final BuiNumericScale xScale;
  final BuiAxisConfig xAxis;
  final BuiAxisLabelsLayout xLabels;
  final double plotLeft;
  final double plotW;
  final double topPad;
  final double singleRowH;
  final double rowGap;
  final double? crosshairX;
  final BuiChartTheme chartTheme;

  @override
  void paint(Canvas canvas, Size size) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final fontSize = BuiAxisLabelsLayout.textSize * scale * metrics.textScale;
    final pxCoords = List<double>.generate(
      xs.length,
      (int i) => plotLeft + plotW * xScale.fraction(xs[i]),
    );

    final gridPaint = Paint()
      ..color = chartTheme.frame.chartGrid
      ..strokeWidth = metrics.px;

    final seriesCount = names.length;
    var lastRowBottom = topPad;

    for (var s = 0; s < seriesCount; s++) {
      final rowTop = topPad + s * (singleRowH + rowGap);
      final rowBottom = rowTop + singleRowH;
      lastRowBottom = rowBottom;
      final rowRect = Rect.fromLTWH(plotLeft, rowTop, plotW, singleRowH);

      // Left gutter labels (`name` + `band <step>`).
      final midY = rowTop + singleRowH * 0.5;
      BuiAxesAndGridPainter.paintChartText(
        canvas,
        names[s],
        Offset(6.0 * scale, midY - fontSize * 1.15),
        metrics: metrics,
        color: chartTheme.frame.mutedForeground,
        fontSize: fontSize,
      );
      BuiAxesAndGridPainter.paintChartText(
        canvas,
        'band ${BuiChartFormat.trimmed(steps[s])}',
        Offset(6.0 * scale, midY + 1.0 * scale),
        metrics: metrics,
        color: chartTheme.frame.mutedForeground.withValues(alpha: 0.7),
        fontSize: fontSize * 0.92,
      );

      canvas
        ..save()
        ..clipRect(rowRect);

      if (xAxis.grid) {
        for (final tick in xLabels.ticks) {
          canvas.drawLine(
            Offset(tick.offsetPx, rowTop),
            Offset(tick.offsetPx, rowBottom),
            gridPaint,
          );
        }
      }

      final vals = seriesValues[s];
      final step = steps[s];

      for (var band = 0; band < levels * 2; band++) {
        final isPos = band < levels;
        final level = isPos ? band : (band - levels);
        final sign = isPos ? 1.0 : -1.0;
        final tint = isPos ? upColor : downColor;
        final alpha = (0.3 + 0.7 * ((level + 1) / levels)).clamp(0.0, 1.0);

        final path = Path();
        var open = false;
        var startX = plotLeft;
        var lastX = plotLeft;

        for (var i = 0; i < vals.length; i++) {
          final v = vals[i];
          final xPx = pxCoords[i];
          if (!v.isFinite || !xPx.isFinite) {
            if (open) {
              path
                ..lineTo(lastX, rowBottom)
                ..lineTo(startX, rowBottom)
                ..close();
              open = false;
            }
            continue;
          }
          final part = (v * sign - level * step).clamp(0.0, step);
          final yPx = rowBottom - (part / step) * singleRowH;
          if (!open) {
            startX = xPx;
            path
              ..moveTo(xPx, rowBottom)
              ..lineTo(xPx, yPx);
            open = true;
          } else {
            path.lineTo(xPx, yPx);
          }
          lastX = xPx;
        }
        if (open) {
          path
            ..lineTo(lastX, rowBottom)
            ..lineTo(startX, rowBottom)
            ..close();
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = tint.withValues(alpha: alpha)
            ..style = PaintingStyle.fill,
        );
      }

      // Crisp bottom baseline per row.
      canvas.drawLine(
        Offset(plotLeft, rowBottom),
        Offset(plotLeft + plotW, rowBottom),
        Paint()
          ..color = chartTheme.frame.border
          ..strokeWidth = metrics.px,
      );

      if (crosshairX != null) {
        canvas.drawLine(
          Offset(crosshairX!, rowTop),
          Offset(crosshairX!, rowBottom),
          Paint()
            ..color = chartTheme.frame.foreground.withValues(alpha: 0.45)
            ..strokeWidth = metrics.px,
        );
      }

      canvas.restore();
    }

    // Bottom X axis labels below the last row.
    if (xAxis.isVisible) {
      final tickY = lastRowBottom + BuiAxisLabelsLayout.textGap * scale;
      for (final tick in xLabels.ticks) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          tick.label,
          Offset(tick.offsetPx, tickY),
          metrics: metrics,
          color: chartTheme.frame.mutedForeground,
          fontSize: fontSize,
          align: TextAlign.center,
          clampHorizontalBounds: (plotLeft, plotLeft + plotW),
        );
      }
      if (xAxis.label != null && xAxis.label!.isNotEmpty) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          xAxis.label!,
          Offset(
            plotLeft + plotW * 0.5,
            tickY + (BuiAxisLabelsLayout.textHeight + 2.0) * scale,
          ),
          metrics: metrics,
          color: chartTheme.frame.mutedForeground,
          fontSize: fontSize,
          align: TextAlign.center,
          bold: true,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_HorizonPainter oldDelegate) =>
      !listEquals(oldDelegate.xs, xs) ||
      !listEquals(oldDelegate.names, names) ||
      !listEquals(oldDelegate.seriesValues, seriesValues) ||
      !listEquals(oldDelegate.steps, steps) ||
      oldDelegate.levels != levels ||
      oldDelegate.upColor != upColor ||
      oldDelegate.downColor != downColor ||
      oldDelegate.xScale != xScale ||
      oldDelegate.xAxis != xAxis ||
      oldDelegate.xLabels != xLabels ||
      oldDelegate.plotLeft != plotLeft ||
      oldDelegate.plotW != plotW ||
      oldDelegate.topPad != topPad ||
      oldDelegate.singleRowH != singleRowH ||
      oldDelegate.rowGap != rowGap ||
      oldDelegate.crosshairX != crosshairX ||
      oldDelegate.chartTheme != chartTheme;
}

class _SimplePositionedTooltip extends StatelessWidget {
  const _SimplePositionedTooltip({
    required this.payload,
    required this.tooltipConfig,
    required this.chartTheme,
  });

  final BuiTooltipPayload payload;
  final BuiTooltipConfig tooltipConfig;
  final BuiChartTheme chartTheme;

  @override
  Widget build(BuildContext context) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final offset = 12.0 * scale;
    final at = payload.localAnchor;
    final area = payload.viewportSize;
    final placeLeft = at.dx > area.width * 0.5;
    final placeAbove = at.dy > area.height * 0.5;
    final fontSize = 11.0 * scale * metrics.textScale;

    final textStyle =
        BuiTypography.style(
          metrics: metrics,
          color: chartTheme.frame.popoverForeground,
          fontSizeOverride: fontSize,
        ).copyWith(
          fontFeatures: const <FontFeature>[
            FontFeature.tabularFigures(),
            FontFeature.disable('kern'),
          ],
        );
    final mutedStyle = textStyle.copyWith(color: chartTheme.frame.popoverMuted);
    final boldStyle = textStyle.copyWith(fontWeight: FontWeight.w600);

    return Positioned(
      left: placeLeft ? null : at.dx + offset,
      right: placeLeft ? math.max(4.0, area.width - at.dx + offset) : null,
      top: placeAbove ? null : at.dy + offset,
      bottom: placeAbove ? math.max(4.0, area.height - at.dy + offset) : null,
      child: IgnorePointer(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: (tooltipConfig.maxWidth ?? 260.0) * scale,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: chartTheme.frame.popover,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: chartTheme.frame.border,
                width: metrics.px,
              ),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 8.0,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 8.0 * scale,
                vertical: 6.0 * scale,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(payload.title, style: boldStyle),
                  SizedBox(height: 3.0 * scale),
                  for (final r in payload.rows)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 1.0 * scale),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              if (r.color != null) ...<Widget>[
                                Container(
                                  width: 8.0 * scale,
                                  height: 8.0 * scale,
                                  decoration: BoxDecoration(
                                    color: r.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 6.0 * scale),
                              ],
                              Text(r.label, style: mutedStyle),
                            ],
                          ),
                          SizedBox(width: 12.0 * scale),
                          Text(r.value, style: boldStyle),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
