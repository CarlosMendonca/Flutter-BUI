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
import 'bui_trend_engine.dart';
import 'bui_trend_options.dart';

/// Derived chart `#60`: `<Oscilloscope>` (`BuiOscilloscope`) — rising-edge
/// triggered multi-channel waveform trace with CRT graticule subdivisions and
/// trigger level markers (`oscilloscope` in `addons/bui-charts/src/derived/science.rs`).
class BuiOscilloscope<T> extends StatelessWidget {
  const BuiOscilloscope({
    super.key,
    required this.data,
    required this.x,
    required this.series,
    this.trigger,
    this.span,
    this.xAxis,
    this.yAxis,
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.multi(),
    this.graticule = true,
    this.controller,
    this.semanticLabel = 'Oscilloscope chart',
  });

  final BuiDataset<T> data;
  final double Function(T row) x;
  final List<BuiTrendSeriesSpec<T>> series;
  final double? trigger;
  final double? span;
  final BuiAxisConfig? xAxis;
  final BuiAxisConfig? yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final bool graticule;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Finds the first rising-edge crossing instant `t*` (`v0 < level <= v1`) by
  /// linear interpolation (`trigger_time` in `derived/science.rs`).
  static double? triggerTime(
    List<double> times,
    List<double> values,
    double level,
  ) {
    final len = math.min(times.length, values.length);
    for (var i = 0; i + 1 < len; i++) {
      final v0 = values[i];
      final v1 = values[i + 1];
      if (v0 < level && v1 >= level) {
        final dv = v1 - v0;
        final frac = dv.abs() > 0.0 ? (level - v0) / dv : 0.0;
        return times[i] + (times[i + 1] - times[i]) * frac;
      }
    }
    return null;
  }

  Widget _buildChart(BuildContext context, List<T> rows) {
    if (rows.isEmpty || series.isEmpty) {
      return const BuiChartEmptyState();
    }
    final chartTheme = BuiChartTheme.of(context);
    final times = <double>[for (final r in rows) x(r)];
    final start = times.where((v) => v.isFinite).firstOrNull ?? 0.0;
    double? fired;
    if (trigger != null && series.isNotEmpty) {
      final ch1Values = <double>[for (final r in rows) series.first.y(r)];
      fired = triggerTime(times, ch1Values, trigger!);
    }
    final origin = fired ?? start;

    var resolvedXAxis = xAxis ?? const BuiAxisConfig(label: 'Time (s)');
    if (span != null && span! > 0.0) {
      resolvedXAxis = resolvedXAxis.copyWith(min: origin, max: origin + span!);
    }
    final resolvedYAxis = yAxis ?? const BuiAxisConfig(label: 'Volts');

    const defaultStyle = BuiResolvedTrendStyle(
      lineWidth: 1.5,
      showPoints: BuiPointsMode.never,
    );

    final fields = <BuiInternalTrendField<T>>[
      for (final s in series)
        BuiInternalTrendField<T>(
          y: s.y,
          name: s.name,
          color: s.color,
          yAxis: s.yAxis,
          thresholds: s.thresholds,
          scheme: s.scheme,
          style: BuiResolvedTrendStyle.merge(s, defaultStyle),
        ),
    ];

    if (trigger != null) {
      final lvl = trigger!;
      fields.add(
        BuiInternalTrendField<T>(
          name: 'Trigger',
          y: (_) => lvl,
          color: chartTheme.colors.neutral,
          style: const BuiResolvedTrendStyle(
            lineWidth: 1.0,
            lineStyle: BuiLineStyle.dash(<double>[4.0, 4.0]),
            transform: BuiTrendValueTransform.constant,
            showPoints: BuiPointsMode.never,
            hideFrom: BuiHideFrom.quietLegend,
          ),
        ),
      );
    }

    final notes = fired != null
        ? <BuiTrendAnnotation>[BuiTrendAnnotation.at(fired, 'Trigger')]
        : const <BuiTrendAnnotation>[];

    return BuiTrendEngineWidget<T>(
      data: BuiDataset<T>.list(rows),
      x: x,
      fields: fields,
      defaultStyle: defaultStyle,
      xAxis: resolvedXAxis,
      yAxis: resolvedYAxis,
      annotations: notes,
      legend: legend,
      tooltip: tooltip,
      graticuleSubdivisions: graticule,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (data.listenable != null) {
      return ListenableBuilder(
        listenable: data.listenable!,
        builder: (BuildContext context, _) => _buildChart(context, data.rows),
      );
    }
    return _buildChart(context, data.rows);
  }
}

/// Derived chart `#73`: `<EyeDiagram>` (`BuiEyeDiagram`) — folded multi-UI
/// waveform persistence diagram with phase-wrap edge interpolation and optional
/// threshold-crossing timing jitter histogram strip (`eye_diagram` in
/// `addons/bui-charts/src/derived/science.rs`).
class BuiEyeDiagram<T> extends StatelessWidget {
  const BuiEyeDiagram({
    super.key,
    required this.data,
    required this.x,
    required this.value,
    required this.period,
    this.offset = 0.0,
    this.spans = 2,
    this.threshold,
    this.jitter = true,
    this.bins = 60,
    this.traceOpacity = 0.25,
    this.color,
    this.heatmapPersistence = false,
    this.scheme = BuiHeatmapScheme.turbo,
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.controller,
    this.semanticLabel = 'Eye diagram chart',
  });

  final BuiDataset<T> data;
  final double Function(T row) x;
  final double Function(T row) value;
  final double period;
  final double offset;
  final int spans;
  final double? threshold;
  final bool jitter;
  final int bins;
  final double traceOpacity;
  final Color? color;
  final bool heatmapPersistence;
  final BuiHeatmapScheme scheme;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  static double _remEuclid(double a, double m) {
    final r = a % m;
    return r < 0.0 ? r + m : r;
  }

  /// Folds `(time, value)` samples into continuous polyline runs across `[0, window]`,
  /// linearly interpolating at window wrap boundaries (`fold_traces` in `science.rs`).
  static List<List<(double, double)>> foldTraces(
    List<(double, double)> samples,
    double window,
    double offset,
  ) {
    final runs = <List<(double, double)>>[];
    if (window <= 0.0 || !window.isFinite) return runs;

    var current = <(double, double)>[];
    (double, double, double)? prev; // (phase, val, rawTime)

    void flush() {
      if (current.length > 1) {
        runs.add(current);
      }
      current = <(double, double)>[];
    }

    for (final sample in samples) {
      final time = sample.$1;
      final val = sample.$2;
      if (!time.isFinite || !val.isFinite) {
        prev = null;
        flush();
        continue;
      }
      final now = _remEuclid(time - offset, window);
      if (prev != null && now < prev.$1 - window * 0.5) {
        final dt = time - prev.$3;
        final frac = dt > 0.0 ? ((window - prev.$1) / dt).clamp(0.0, 1.0) : 0.0;
        final edge = prev.$2 + (val - prev.$2) * frac;
        current.add((window, edge));
        flush();
        current.add((0.0, edge));
      }
      current.add((now, val));
      prev = (now, val, time);
    }
    flush();
    return runs;
  }

  /// Bins threshold crossings across `[0, window]` into [binCount] slots
  /// (`crossings` in `derived/science.rs`).
  static List<double> crossings(
    List<(double, double)> samples,
    double thresholdLevel,
    double window,
    double offset,
    int binCount,
  ) {
    final safeBins = math.max(1, binCount);
    final counts = List<double>.filled(safeBins, 0.0);
    if (window <= 0.0 || !window.isFinite) return counts;

    for (var i = 0; i + 1 < samples.length; i++) {
      final (t0, v0) = samples[i];
      final (t1, v1) = samples[i + 1];
      if (!t0.isFinite || !v0.isFinite || !t1.isFinite || !v1.isFinite) {
        continue;
      }
      if ((v0 - thresholdLevel) * (v1 - thresholdLevel) < 0.0) {
        final dv = v1 - v0;
        if (dv.abs() <= 1e-15) continue;
        final at = t0 + ((thresholdLevel - v0) / dv) * (t1 - t0);
        final slot = (_remEuclid(at - offset, window) / window * safeBins)
            .floor();
        counts[slot.clamp(0, safeBins - 1)] += 1.0;
      }
    }
    return counts;
  }

  Widget _buildChart(BuildContext context, List<T> rows) {
    if (rows.isEmpty) return const BuiChartEmptyState();

    final chartTheme = BuiChartTheme.of(context);
    final safePeriod = math.max(1e-12, period.abs());
    final cycle = safePeriod * math.max(1, spans);
    final samples = <(double, double)>[for (final r in rows) (x(r), value(r))];
    final foldedRuns = foldTraces(samples, cycle, offset);
    if (foldedRuns.isEmpty) return const BuiChartEmptyState();

    var minY = double.infinity;
    var maxY = double.negativeInfinity;
    for (final s in samples) {
      if (!s.$2.isFinite) continue;
      if (s.$2 < minY) minY = s.$2;
      if (s.$2 > maxY) maxY = s.$2;
    }
    if (!minY.isFinite || !maxY.isFinite) {
      minY = -1.0;
      maxY = 1.0;
    }

    final midLevel = threshold ?? (minY + maxY) * 0.5;
    final tint = color ?? chartTheme.colors.series(0);
    final barColor = chartTheme.colors.series(1);
    final effXAxis = xAxis.copyWith(min: 0.0, max: cycle);

    final eyeWidget = BuiCartesianChartScaffold(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${foldedRuns.length} folded UI sweeps over ${BuiChartFormat.trimmed(cycle)}',
      xAxis: effXAxis,
      yAxis: yAxis,
      xExtent: (0.0, cycle),
      yExtent: (minY, maxY),
      exactX: true,
      tooltipConfig: const BuiTooltipConfig.single(),
      selectionMode: BuiSelectionMode.xy,
      controller: controller,
      resolveHover: (Offset localPos, BuiCartesianPlotLayout layout, _) {
        final (tx, vy) = layout.unmapLocal(localPos);
        return BuiTooltipPayload(
          localAnchor: localPos,
          viewportSize: layout.canvasBounds.size,
          title: 'Eye Window',
          accentColor: tint,
          crosshairX: localPos.dx,
          crosshairY: localPos.dy,
          rows: <BuiTooltipRow>[
            BuiTooltipRow(
              label: effXAxis.label ?? 'Phase',
              value: effXAxis.formatValue(tx),
            ),
            BuiTooltipRow(
              label: yAxis.label ?? 'Amplitude',
              value: yAxis.formatValue(vy),
            ),
          ],
        );
      },
      paintPlot: (Canvas canvas, BuiCartesianPlotLayout layout, _) {
        if (heatmapPersistence) {
          // Optional 2D persistence density raster using BuiHeatmapScheme
          const cols = 120;
          const rowsGrid = 64;
          final grid = List<int>.filled(cols * rowsGrid, 0);
          var maxHits = 1;
          for (final run in foldedRuns) {
            for (var i = 0; i + 1 < run.length; i++) {
              final a = layout.mapDomain(run[i].$1, run[i].$2);
              final b = layout.mapDomain(run[i + 1].$1, run[i + 1].$2);
              final steps = math.max(
                1,
                ((b - a).distance / 2.0).ceil().clamp(1, 24),
              );
              for (var k = 0; k <= steps; k++) {
                final px = a.dx + (b.dx - a.dx) * (k / steps);
                final py = a.dy + (b.dy - a.dy) * (k / steps);
                final cx =
                    (((px - layout.plotRect.left) / layout.plotRect.width) *
                            cols)
                        .floor();
                final cy =
                    (((py - layout.plotRect.top) / layout.plotRect.height) *
                            rowsGrid)
                        .floor();
                if (cx >= 0 && cx < cols && cy >= 0 && cy < rowsGrid) {
                  final idx = cy * cols + cx;
                  final next = grid[idx] + 1;
                  grid[idx] = next;
                  if (next > maxHits) maxHits = next;
                }
              }
            }
          }
          final cellW = layout.plotRect.width / cols;
          final cellH = layout.plotRect.height / rowsGrid;
          for (var r = 0; r < rowsGrid; r++) {
            for (var c = 0; c < cols; c++) {
              final hits = grid[r * cols + c];
              if (hits <= 0) continue;
              final t = math.sqrt(hits / maxHits);
              canvas.drawRect(
                Rect.fromLTWH(
                  layout.plotRect.left + c * cellW,
                  layout.plotRect.top + r * cellH,
                  cellW + 0.5,
                  cellH + 0.5,
                ),
                Paint()..color = scheme.sample(t, dark: chartTheme.isDark),
              );
            }
          }
          return;
        }

        final combinedPath = Path();
        for (final run in foldedRuns) {
          final p0 = layout.mapDomain(run.first.$1, run.first.$2);
          combinedPath.moveTo(p0.dx, p0.dy);
          for (var i = 1; i < run.length; i++) {
            final pt = layout.mapDomain(run[i].$1, run[i].$2);
            combinedPath.lineTo(pt.dx, pt.dy);
          }
        }
        canvas.drawPath(
          combinedPath,
          Paint()
            ..color = tint.withValues(alpha: traceOpacity.clamp(0.02, 1.0))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0 * chartTheme.metrics.scale
            ..strokeJoin = StrokeJoin.round
            ..isAntiAlias = true,
        );
      },
    );

    if (!jitter) {
      return eyeWidget;
    }

    final safeBins = math.max(1, bins);
    final binWidth = cycle / safeBins;
    final crossingCounts = crossings(
      samples,
      midLevel,
      cycle,
      offset,
      safeBins,
    );
    final crossingRows = <List<double>>[
      for (var slot = 0; slot < crossingCounts.length; slot++)
        <double>[slot * binWidth, (slot + 1) * binWidth, crossingCounts[slot]],
    ];

    const stripStyle = BuiResolvedTrendStyle(
      drawStyle: BuiTrendDrawStyle.bars,
      fillOpacity: 1.0,
      lineWidth: 0.0,
      barWidthFactor: 1.0,
      showPoints: BuiPointsMode.never,
    );

    final stripWidget = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64.0),
      child: BuiTrendEngineWidget<List<double>>(
        data: BuiDataset<List<double>>.list(crossingRows),
        x: (List<double> r) => r[0],
        ends: (List<double> r) => r[1],
        fields: <BuiInternalTrendField<List<double>>>[
          BuiInternalTrendField<List<double>>(
            name: 'Crossings',
            y: (List<double> r) => r[2],
            color: barColor,
            style: stripStyle,
          ),
        ],
        defaultStyle: stripStyle,
        xAxis: effXAxis,
        yAxis: const BuiAxisConfig(min: 0.0, label: 'Crossings'),
        legend: const BuiLegendConfig.hidden(),
        tooltip: const BuiTooltipConfig.single(),
        semanticLabel: '$semanticLabel crossing jitter histogram',
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(flex: 3, child: eyeWidget),
        Expanded(flex: 1, child: stripWidget),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (data.listenable != null) {
      return ListenableBuilder(
        listenable: data.listenable!,
        builder: (BuildContext context, _) => _buildChart(context, data.rows),
      );
    }
    return _buildChart(context, data.rows);
  }
}
