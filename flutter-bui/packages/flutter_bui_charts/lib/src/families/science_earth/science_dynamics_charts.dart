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
import 'bui_science_math.dart';
import 'science_xy_canvas.dart';

/// Deterministic `SplitMix64`-equivalent 53-bit hash PRNG matching `noise` in
/// `addons/bui-charts/src/derived/science.rs` (safe across Dart VM and Web).
double _scienceNoise(int index, [int seed = 0]) {
  final rng = BuiSeededRng((index * 2654435761) ^ (seed * 1597334677) ^ 0x9E37);
  rng.nextUint32();
  return rng.nextDouble();
}

List<List<double>>? _invertMatrix(List<List<double>> matrix) {
  final n = matrix.length;
  if (n == 0) return null;
  final work = <List<double>>[
    for (var r = 0; r < n; r++)
      <double>[
        for (var c = 0; c < n; c++) c < matrix[r].length ? matrix[r][c] : 0.0,
        for (var c = 0; c < n; c++) r == c ? 1.0 : 0.0,
      ],
  ];

  for (var pivot = 0; pivot < n; pivot++) {
    var best = pivot;
    var bestAbs = work[pivot][pivot].abs();
    for (var r = pivot + 1; r < n; r++) {
      final cand = work[r][pivot].abs();
      if (cand > bestAbs) {
        bestAbs = cand;
        best = r;
      }
    }
    if (!bestAbs.isFinite || bestAbs < 1e-12) return null;
    if (best != pivot) {
      final tmp = work[pivot];
      work[pivot] = work[best];
      work[best] = tmp;
    }
    final lead = work[pivot][pivot];
    for (var c = 0; c < 2 * n; c++) {
      work[pivot][c] /= lead;
    }
    for (var other = 0; other < n; other++) {
      if (other == pivot) continue;
      final factor = work[other][pivot];
      if (factor == 0.0) continue;
      for (var c = 0; c < 2 * n; c++) {
        work[other][c] -= factor * work[pivot][c];
      }
    }
  }

  return <List<double>>[for (var r = 0; r < n; r++) work[r].sublist(n, 2 * n)];
}

List<double> _matVec(List<List<double>> matrix, List<double> vector) {
  return <double>[for (final row in matrix) _dot(row, vector)];
}

double _dot(List<double> a, List<double> b) {
  final len = math.min(a.length, b.length);
  var sum = 0.0;
  for (var i = 0; i < len; i++) {
    sum += a[i] * b[i];
  }
  return sum;
}

double _portfolioRisk(List<double> weights, List<List<double>> covariance) {
  final variance = _dot(weights, _matVec(covariance, weights));
  return math.sqrt(math.max(0.0, variance));
}

String _formatPercentShare(double value) =>
    '${(value * 100.0).toStringAsFixed(1)}%';

/// Chart `#61` (`efficient-frontier`): Markowitz portfolio cloud colored by
/// Sharpe ratio, closed-form efficient frontier, individual asset markers,
/// tangency max-Sharpe portfolio, and Capital Market Line.
class BuiEfficientFrontier extends StatelessWidget {
  const BuiEfficientFrontier({
    super.key,
    required this.returns,
    required this.covariance,
    this.riskFree = 0.0,
    this.portfolios = 2000,
    this.scheme = const BuiChartColorRamp.builtin(BuiChartScheme.blueYellowRed),
    this.assetNames,
    this.seed = 0,
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Efficient Frontier',
  });

  final List<double> returns;
  final List<List<double>> covariance;
  final double riskFree;
  final int portfolios;
  final BuiChartColorRamp scheme;
  final List<String>? assetNames;
  final int seed;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final assetCount = returns.length;
    if (assetCount == 0 || covariance.length < assetCount) {
      return const BuiChartEmptyState();
    }

    final count = math.max(1, portfolios);
    final cloudRisks = <double>[];
    final cloudReturns = <double>[];
    final cloudSharpes = <double>[];
    for (var i = 0; i < count; i++) {
      final weights = <double>[];
      var total = 0.0;
      for (var a = 0; a < assetCount; a++) {
        final u = math.max(1e-9, _scienceNoise(i * 31 + a + 7, seed));
        final w = -math.log(u);
        weights.add(w);
        total += w;
      }
      if (total <= 0.0) continue;
      for (var a = 0; a < assetCount; a++) {
        weights[a] /= total;
      }
      final expected = _dot(weights, returns);
      final spread = _portfolioRisk(weights, covariance);
      final sharpe = spread > 0.0 ? (expected - riskFree) / spread : 0.0;
      cloudRisks.add(spread);
      cloudReturns.add(expected);
      cloudSharpes.add(sharpe);
    }

    final frontierRisks = <double>[];
    final frontierReturns = <double>[];
    final cmlRisks = <double>[];
    final cmlReturns = <double>[];
    final tanRisks = <double>[];
    final tanReturns = <double>[];
    double? tanSharpe;

    final inv = _invertMatrix(covariance);
    if (inv != null) {
      final ones = List<double>.filled(assetCount, 1.0);
      final invMu = _matVec(inv, returns);
      final invOnes = _matVec(inv, ones);
      final a = _dot(ones, invMu);
      final b = _dot(returns, invMu);
      final c = _dot(ones, invOnes);
      final d = b * c - a * a;
      if (d > 1e-12 && c > 0.0) {
        final floor = a / c;
        var maxRet = returns.first;
        for (final r in returns) {
          if (r > maxRet) maxRet = r;
        }
        final top = maxRet > 0.0 ? maxRet * 1.2 : maxRet + 0.05;
        for (var step = 0; step <= 100; step++) {
          final target = floor + (top - floor) * (step / 100.0);
          final variance = c * target * target - 2.0 * a * target + b;
          frontierRisks.add(math.sqrt(math.max(0.0, variance / d)));
          frontierReturns.add(target);
        }
      }

      final excess = <double>[for (final r in returns) r - riskFree];
      final raw = _matVec(inv, excess);
      final rawSum = raw.fold<double>(0.0, (double s, double v) => s + v);
      if (rawSum.abs() > 1e-12) {
        final tanWeights = <double>[for (final w in raw) w / rawSum];
        final expected = _dot(tanWeights, returns);
        final spread = _portfolioRisk(tanWeights, covariance);
        if (spread.isFinite && expected.isFinite) {
          tanRisks.add(spread);
          tanReturns.add(expected);
          final slope = spread > 0.0 ? (expected - riskFree) / spread : 0.0;
          tanSharpe = slope;
          cmlRisks
            ..add(0.0)
            ..add(spread * 1.4);
          cmlReturns
            ..add(riskFree)
            ..add(riskFree + slope * spread * 1.4);
        }
      }
    }

    final assetRisks = <double>[];
    final assetRets = <double>[];
    for (var i = 0; i < assetCount; i++) {
      final v = (i < covariance.length && i < covariance[i].length)
          ? covariance[i][i]
          : 0.0;
      assetRisks.add(math.sqrt(math.max(0.0, v)));
      assetRets.add(returns[i]);
    }

    return ScienceXyCanvas(
      semanticLabel: semanticLabel,
      semanticSummary:
          '$assetCount assets, ${cloudRisks.length} portfolios, risk-free ${_formatPercentShare(riskFree)}',
      xAxis: const BuiAxisConfig(
        label: 'Risk (σ)',
        min: 0.0,
        format: _formatPercentShare,
      ),
      yAxis: const BuiAxisConfig(
        label: 'Expected return',
        format: _formatPercentShare,
      ),
      legend: legend,
      tooltip: tooltip,
      controller: controller,
      seriesBuilder: (BuiChartTheme theme) => <ScienceXySeries>[
        ScienceXySeries(
          name: 'Portfolios',
          xs: cloudRisks,
          ys: cloudReturns,
          tintValues: cloudSharpes,
          tintRamp: scheme,
          pointSize: 3.5,
          fillOpacity: 0.85,
          tooltipRowsBuilder: (int idx, double x, double y, _) => (
            'Portfolio ${idx + 1}',
            <BuiTooltipRow>[
              BuiTooltipRow(label: 'Risk (σ)', value: _formatPercentShare(x)),
              BuiTooltipRow(
                label: 'Expected return',
                value: _formatPercentShare(y),
              ),
              BuiTooltipRow(
                label: 'Sharpe',
                value: BuiChartFormat.fixed(cloudSharpes[idx], 2),
              ),
            ],
          ),
        ),
        if (frontierRisks.isNotEmpty)
          ScienceXySeries(
            name: 'Efficient frontier',
            xs: frontierRisks,
            ys: frontierReturns,
            color: theme.colors.series(0),
            show: BuiXyShowMode.lines,
            lineWidth: 2.5,
            allowLineHover: true,
          ),
        if (cmlRisks.isNotEmpty)
          ScienceXySeries(
            name: 'Capital market line',
            xs: cmlRisks,
            ys: cmlReturns,
            color: theme.colors.neutral,
            show: BuiXyShowMode.lines,
            lineWidth: 1.5,
            lineStyle: const BuiLineStyle.dash(<double>[6.0, 4.0]),
          ),
        ScienceXySeries(
          name: 'Assets',
          xs: assetRisks,
          ys: assetRets,
          color: theme.colors.series(1),
          pointShape: BuiPointShape.square,
          pointSize: 9.0,
          fillOpacity: 0.9,
          pointStrokeWidth: 1.0,
          tooltipRowsBuilder: (int idx, double x, double y, _) => (
            (assetNames != null && idx < assetNames!.length)
                ? assetNames![idx]
                : 'Asset ${idx + 1}',
            <BuiTooltipRow>[
              BuiTooltipRow(label: 'Risk (σ)', value: _formatPercentShare(x)),
              BuiTooltipRow(
                label: 'Expected return',
                value: _formatPercentShare(y),
              ),
            ],
          ),
        ),
        if (tanRisks.isNotEmpty)
          ScienceXySeries(
            name: 'Max Sharpe',
            xs: tanRisks,
            ys: tanReturns,
            color: theme.colors.bad,
            pointSize: 11.0,
            fillOpacity: 1.0,
            pointStrokeWidth: 1.5,
            tooltipRowsBuilder: (_, double x, double y, _) => (
              'Max Sharpe',
              <BuiTooltipRow>[
                BuiTooltipRow(label: 'Risk (σ)', value: _formatPercentShare(x)),
                BuiTooltipRow(
                  label: 'Expected return',
                  value: _formatPercentShare(y),
                ),
                if (tanSharpe != null)
                  BuiTooltipRow(
                    label: 'Sharpe',
                    value: BuiChartFormat.fixed(tanSharpe, 2),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

(double, double) _rk4Step(
  (double, double) Function(double x, double y) field,
  (double, double) state,
  double h,
) {
  final (x, y) = state;
  final (k1x, k1y) = field(x, y);
  final (k2x, k2y) = field(x + 0.5 * h * k1x, y + 0.5 * h * k1y);
  final (k3x, k3y) = field(x + 0.5 * h * k2x, y + 0.5 * h * k2y);
  final (k4x, k4y) = field(x + h * k3x, y + h * k3y);
  return (
    x + (h / 6.0) * (k1x + 2.0 * k2x + 2.0 * k3x + k4x),
    y + (h / 6.0) * (k1y + 2.0 * k2y + 2.0 * k3y + k4y),
  );
}

/// Chart `#62` (`phase-portrait`): 2D autonomous ODE direction field and RK4
/// trajectories with directional arrowheads.
class BuiPhasePortrait extends StatelessWidget {
  const BuiPhasePortrait({
    super.key,
    required this.field,
    required this.starts,
    required this.xRange,
    required this.yRange,
    this.duration = 10.0,
    this.step = 0.01,
    this.arrows = 15,
    this.trajectoryArrows = 3,
    this.xLabel = 'x',
    this.yLabel = 'y',
    this.color,
    this.legend = const BuiLegendConfig.hidden(),
    this.tooltip = const BuiTooltipConfig.hidden(),
    this.controller,
    this.semanticLabel = 'Phase Portrait',
  });

  final (double, double) Function(double x, double y) field;
  final List<(double, double)> starts;
  final (double, double) xRange;
  final (double, double) yRange;
  final double duration;
  final double step;
  final int arrows;
  final int trajectoryArrows;
  final String xLabel;
  final String yLabel;
  final Color? color;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final width = xRange.$2 - xRange.$1;
    final height = yRange.$2 - yRange.$1;
    if (width <= 0.0 || height <= 0.0) {
      return const BuiChartEmptyState();
    }

    final density = math.max(1, arrows);
    final dirSketch = ScienceSketch();
    final cell = math.min(width / density, height / density) * 0.4;
    for (var col = 0; col <= density; col++) {
      for (var row = 0; row <= density; row++) {
        final x = xRange.$1 + width * (col / density);
        final y = yRange.$1 + height * (row / density);
        final (dx, dy) = field(x, y);
        final len = math.sqrt(dx * dx + dy * dy);
        if (len.isFinite && len > 0.0) {
          final ux = (dx / len) * cell;
          final uy = (dy / len) * cell;
          dirSketch.addArrow(
            (x - ux * 0.5, y - uy * 0.5),
            (x + ux * 0.5, y + uy * 0.5),
            cell * 0.35,
          );
        }
      }
    }

    final effStep = step > 0.0 ? step : 0.01;
    final totalSteps = math.max(1, (duration / effStep).ceil()).clamp(1, 20000);
    final leftBound = xRange.$1 - width;
    final rightBound = xRange.$2 + width;
    final bottomBound = yRange.$1 - height;
    final topBound = yRange.$2 + height;

    final trajSketch = ScienceSketch();
    final headSize = math.min(width, height) * 0.025;
    final arrowCount = math.max(0, trajectoryArrows);
    final trajOwnerIndices = <int>[];

    for (var tIdx = 0; tIdx < starts.length; tIdx++) {
      final start = starts[tIdx];
      final path = <(double, double)>[start];
      var at = start;
      for (var s = 0; s < totalSteps; s++) {
        at = _rk4Step(field, at, effStep);
        final inside =
            at.$1.isFinite &&
            at.$2.isFinite &&
            at.$1 >= leftBound &&
            at.$1 <= rightBound &&
            at.$2 >= bottomBound &&
            at.$2 <= topBound;
        if (!inside) break;
        path.add(at);
      }
      // Subsample dense RK4 trajectories mildly for fast canvas painting.
      final stride = path.length > 600 ? (path.length ~/ 600) : 1;
      for (var i = 0; i < path.length; i += stride) {
        trajSketch.addPoint(path[i].$1, path[i].$2);
        trajOwnerIndices.add(tIdx);
      }
      if ((path.length - 1) % stride != 0) {
        trajSketch.addPoint(path.last.$1, path.last.$2);
        trajOwnerIndices.add(tIdx);
      }
      trajSketch.lift();
      if (trajSketch.xs.length > trajOwnerIndices.length) {
        trajOwnerIndices.add(tIdx);
      }

      if (arrowCount > 0 && path.length >= 6) {
        for (var a = 1; a <= arrowCount; a++) {
          final pos = (path.length * a) ~/ (arrowCount + 1);
          if (pos > 0 && pos < path.length) {
            final prev = path[pos - 1];
            final curr = path[pos];
            final beforeLen = trajSketch.xs.length;
            trajSketch.addArrowHead(prev, curr, headSize);
            while (trajOwnerIndices.length < trajSketch.xs.length) {
              trajOwnerIndices.add(tIdx);
            }
            assert(trajOwnerIndices.length >= beforeLen);
          }
        }
      }
    }

    return ScienceXyCanvas(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${starts.length} trajectories over ${density + 1}×${density + 1} direction field',
      xAxis: BuiAxisConfig(label: xLabel, min: xRange.$1, max: xRange.$2),
      yAxis: BuiAxisConfig(label: yLabel, min: yRange.$1, max: yRange.$2),
      legend: legend,
      tooltip: tooltip,
      controller: controller,
      seriesBuilder: (BuiChartTheme theme) => <ScienceXySeries>[
        ScienceXySeries(
          name: 'Direction field',
          xs: dirSketch.xs,
          ys: dirSketch.ys,
          color: theme.colors.neutral.withValues(alpha: 0.6),
          show: BuiXyShowMode.lines,
          lineWidth: 1.0,
          hideFrom: const BuiHideFrom(tooltip: true),
        ),
        ScienceXySeries(
          name: 'Trajectories',
          xs: trajSketch.xs,
          ys: trajSketch.ys,
          color: color ?? theme.colors.series(0),
          show: BuiXyShowMode.lines,
          lineWidth: 2.0,
          allowLineHover: true,
          tooltipRowsBuilder: (int idx, double x, double y, _) {
            final owner = idx < trajOwnerIndices.length
                ? trajOwnerIndices[idx]
                : 0;
            final start = owner < starts.length ? starts[owner] : (x, y);
            final vel = field(x, y);
            return (
              'Trajectory ${owner + 1}',
              <BuiTooltipRow>[
                BuiTooltipRow(
                  label: 'Start',
                  value:
                      '(${BuiChartFormat.trimmed(start.$1)}, ${BuiChartFormat.trimmed(start.$2)})',
                ),
                BuiTooltipRow(label: xLabel, value: BuiChartFormat.trimmed(x)),
                BuiTooltipRow(label: yLabel, value: BuiChartFormat.trimmed(y)),
                BuiTooltipRow(
                  label: 'Velocity',
                  value:
                      '(${BuiChartFormat.fixed(vel.$1, 2)}, ${BuiChartFormat.fixed(vel.$2, 2)})',
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

String _toSubscriptDigits(int value) {
  const digits = <String>['₀', '₁', '₂', '₃', '₄', '₅', '₆', '₇', '₈', '₉'];
  final raw = value.abs().toString();
  final buf = StringBuffer();
  if (value < 0) buf.write('₋');
  for (var i = 0; i < raw.length; i++) {
    final code = raw.codeUnitAt(i) - 48;
    buf.write((code >= 0 && code <= 9) ? digits[code] : raw[i]);
  }
  return buf.toString();
}

/// Chart `#63` (`poincare-map`): Lagged return plot `(x_n, x_{n+lag})` with
/// optional `y = x` identity line and `SD1`/`SD2` covariance ellipse.
class BuiPoincareMap<T> extends StatelessWidget {
  const BuiPoincareMap({
    super.key,
    required this.data,
    required this.value,
    this.lag = 1,
    this.identity = true,
    this.showSdEllipse = true,
    this.label = 'x',
    this.color,
    this.pointSize = 4.0,
    this.legend = const BuiLegendConfig.hidden(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Poincaré Map',
  });

  final BuiDataset<T> data;
  final double Function(T row) value;
  final int lag;
  final bool identity;
  final bool showSdEllipse;
  final String label;
  final Color? color;
  final double pointSize;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  Widget _buildFromRows(List<T> rows) {
    final effLag = math.max(1, lag);
    if (rows.length <= effLag) {
      return const BuiChartEmptyState();
    }

    final values = <double>[for (final r in rows) value(r)];
    final xs = <double>[];
    final ys = <double>[];
    var low = double.infinity;
    var high = double.negativeInfinity;
    for (final v in values) {
      if (v.isFinite) {
        if (v < low) low = v;
        if (v > high) high = v;
      }
    }

    final diffs = <double>[];
    final sums = <double>[];
    var sumX = 0.0;
    var sumY = 0.0;
    var finitePairs = 0;

    for (var i = 0; i < values.length - effLag; i++) {
      final a = values[i];
      final b = values[i + effLag];
      xs.add(a);
      ys.add(b);
      if (a.isFinite && b.isFinite) {
        diffs.add(b - a);
        sums.add(b + a);
        sumX += a;
        sumY += b;
        finitePairs++;
      }
    }

    if (finitePairs == 0) {
      return const BuiChartEmptyState();
    }

    final sd1 = math.sqrt(0.5 * (BuiCalc.variance.apply(diffs) ?? 0.0));
    final sd2 = math.sqrt(0.5 * (BuiCalc.variance.apply(sums) ?? 0.0));
    final ellipseSketch = ScienceSketch();
    if (showSdEllipse && finitePairs >= 3 && sd1 > 0.0 && sd2 > 0.0) {
      ellipseSketch.addEllipse(
        (sumX / finitePairs, sumY / finitePairs),
        (sd2, sd1),
        72,
        math.pi * 0.25,
      );
    }

    final xTitle = '$labelₙ';
    final yTitle = '$labelₙ₊${_toSubscriptDigits(effLag)}';

    return ScienceXyCanvas(
      semanticLabel: semanticLabel,
      semanticSummary:
          '$finitePairs pairs at lag $effLag, SD1 ${BuiChartFormat.trimmed(sd1)}, SD2 ${BuiChartFormat.trimmed(sd2)}',
      xAxis: BuiAxisConfig(label: xTitle),
      yAxis: BuiAxisConfig(label: yTitle),
      legend: legend,
      tooltip: tooltip,
      controller: controller,
      seriesBuilder: (BuiChartTheme theme) => <ScienceXySeries>[
        if (identity && low.isFinite && high.isFinite)
          ScienceXySeries(
            name: 'y = x',
            xs: <double>[low, high],
            ys: <double>[low, high],
            color: theme.colors.neutral,
            show: BuiXyShowMode.lines,
            lineWidth: 1.0,
            lineStyle: const BuiLineStyle.dash(<double>[5.0, 4.0]),
            hideFrom: BuiHideFrom.hiddenMark,
          ),
        if (ellipseSketch.xs.isNotEmpty)
          ScienceXySeries(
            name: 'SD1/SD2 ellipse',
            xs: ellipseSketch.xs,
            ys: ellipseSketch.ys,
            color: theme.colors.series(2).withValues(alpha: 0.65),
            show: BuiXyShowMode.lines,
            lineWidth: 1.25,
            hideFrom: BuiHideFrom.hiddenMark,
          ),
        ScienceXySeries(
          name: '$xTitle → $yTitle',
          xs: xs,
          ys: ys,
          color: color ?? theme.colors.series(0),
          pointSize: pointSize,
          fillOpacity: 0.78,
          tooltipRowsBuilder: (int idx, double x, double y, _) => (
            'Step ${idx + 1}',
            <BuiTooltipRow>[
              BuiTooltipRow(label: xTitle, value: BuiChartFormat.trimmed(x)),
              BuiTooltipRow(label: yTitle, value: BuiChartFormat.trimmed(y)),
              BuiTooltipRow(
                label: 'SD1 / SD2',
                value:
                    '${BuiChartFormat.trimmed(sd1)} / ${BuiChartFormat.trimmed(sd2)}',
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) {
      return _buildFromRows(data.rows);
    }
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, _) => _buildFromRows(data.rows),
    );
  }
}

/// Chart `#64` (`bifurcation`): Discrete iterated map orbit diagram across a
/// parameter range `[rMin, rMax]`.
class BuiBifurcation extends StatelessWidget {
  const BuiBifurcation({
    super.key,
    required this.map,
    required this.parameter,
    this.steps = 300,
    this.transient = 300,
    this.keep = 60,
    this.start = 0.5,
    this.xLabel = 'r',
    this.yLabel = 'x',
    this.color,
    this.pointSize = 1.5,
    this.tooltip = const BuiTooltipConfig.hidden(),
    this.controller,
    this.semanticLabel = 'Bifurcation',
  });

  final double Function(double r, double x) map;
  final (double, double) parameter;
  final int steps;
  final int transient;
  final int keep;
  final double start;
  final String xLabel;
  final String yLabel;
  final Color? color;
  final double pointSize;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final count = math.max(2, steps);
    final settle = math.max(0, transient);
    final sample = math.max(1, keep);
    final xs = <double>[];
    final ys = <double>[];
    final orbit = <double>[];

    for (var stepIdx = 0; stepIdx < count; stepIdx++) {
      final r =
          parameter.$1 +
          (parameter.$2 - parameter.$1) * (stepIdx / (count - 1));
      var x = start;
      var escaped = false;
      for (var t = 0; t < settle; t++) {
        x = map(r, x);
        if (!x.isFinite) {
          escaped = true;
          break;
        }
      }
      if (escaped) continue;
      orbit.clear();
      for (var s = 0; s < sample; s++) {
        x = map(r, x);
        if (!x.isFinite) break;
        orbit.add(x);
      }
      if (orbit.isEmpty) continue;
      orbit.sort();
      var prev = orbit.first;
      xs.add(r);
      ys.add(prev);
      for (var i = 1; i < orbit.length; i++) {
        final curr = orbit[i];
        if ((curr - prev).abs() > 1e-6 * (1.0 + prev.abs())) {
          xs.add(r);
          ys.add(curr);
          prev = curr;
        }
      }
    }

    if (xs.isEmpty) {
      return const BuiChartEmptyState();
    }

    return ScienceXyCanvas(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${xs.length} attractor points across $count parameter steps',
      xAxis: BuiAxisConfig(label: xLabel, min: parameter.$1, max: parameter.$2),
      yAxis: BuiAxisConfig(label: yLabel),
      legend: const BuiLegendConfig.hidden(),
      tooltip: tooltip,
      controller: controller,
      seriesBuilder: (BuiChartTheme theme) => <ScienceXySeries>[
        ScienceXySeries(
          name: 'Attractor',
          xs: xs,
          ys: ys,
          color: (color ?? theme.colors.series(0)).withValues(alpha: 0.6),
          pointSize: pointSize,
          pointStrokeWidth: 0.0,
          fillOpacity: 0.6,
        ),
      ],
    );
  }
}

/// Chart `#68` (`root-locus`): Closed-loop pole trajectories of
/// `D(s) + K * N(s) = 0` across feedback gain `K`, with open-loop `×` poles,
/// `○` zeros, and `Re = 0` stability boundary.
class BuiRootLocus extends StatelessWidget {
  const BuiRootLocus({
    super.key,
    required this.numerator,
    required this.denominator,
    this.gain = const (0.0, 100.0),
    this.steps = 400,
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Root Locus',
  });

  final List<double> numerator;
  final List<double> denominator;
  final (double, double) gain;
  final int steps;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final poles = BuiScienceMath.solvePolynomialRoots(denominator);
    if (poles.isEmpty) {
      return const BuiChartEmptyState();
    }
    final zeros = BuiScienceMath.solvePolynomialRoots(numerator);
    final branches = poles.length;
    final order = math.max(denominator.length, numerator.length);

    List<double> padPoly(List<double> coeffs) => <double>[
      ...List<double>.filled(order - coeffs.length, 0.0),
      ...coeffs,
    ];

    final top = padPoly(numerator);
    final bottom = padPoly(denominator);
    final count = math.max(2, steps);
    final (low, high) = gain;

    final branchXs = List<List<double>>.generate(branches, (_) => <double>[]);
    final branchYs = List<List<double>>.generate(branches, (_) => <double>[]);
    final gains = <double>[];
    var previous = List<(double, double)>.of(poles);

    for (var stepIdx = 0; stepIdx < count; stepIdx++) {
      final frac = stepIdx / (count - 1);
      final k = (low > 0.0 && high > low)
          ? low * math.pow(high / low, frac).toDouble()
          : low + (high - low) * frac * frac;
      gains.add(k);

      final poly = <double>[
        for (var i = 0; i < order; i++) bottom[i] + k * top[i],
      ];
      final found = List<(double, double)>.of(
        BuiScienceMath.solvePolynomialRoots(poly),
      );
      final ordered = <(double, double)>[];
      for (final last in previous) {
        if (found.isEmpty) break;
        var bestIdx = 0;
        var bestDist = double.infinity;
        for (var c = 0; c < found.length; c++) {
          final dx = found[c].$1 - last.$1;
          final dy = found[c].$2 - last.$2;
          final d = math.sqrt(dx * dx + dy * dy);
          if (d < bestDist) {
            bestDist = d;
            bestIdx = c;
          }
        }
        ordered.add(found.removeAt(bestIdx));
      }
      for (var b = 0; b < branches; b++) {
        if (b < ordered.length) {
          branchXs[b].add(ordered[b].$1);
          branchYs[b].add(ordered[b].$2);
        } else {
          branchXs[b].add(double.nan);
          branchYs[b].add(double.nan);
        }
      }
      if (ordered.length == branches) {
        previous = ordered;
      }
    }

    return ScienceXyCanvas(
      semanticLabel: semanticLabel,
      semanticSummary:
          '$branches root-locus branches, ${poles.length} poles, ${zeros.length} zeros',
      xAxis: const BuiAxisConfig(label: 'Real'),
      yAxis: const BuiAxisConfig(label: 'Imaginary'),
      legend: legend,
      tooltip: tooltip,
      controller: controller,
      paintUnderlay: (Canvas canvas, BuiCartesianPlotLayout layout) {
        if (layout.xScale.min <= 0.0 && layout.xScale.max >= 0.0) {
          final zeroX = layout.mapDomain(0.0, 0.0).dx;
          final stabPath = Path()
            ..moveTo(zeroX, layout.plotRect.top)
            ..lineTo(zeroX, layout.plotRect.bottom);
          BuiAxesAndGridPainter.paintStyledPath(
            canvas,
            stabPath,
            color: layout.chartTheme.colors.neutral.withValues(alpha: 0.55),
            strokeWidth: 1.0 * layout.chartTheme.metrics.scale,
            lineStyle: const BuiLineStyle.dash(<double>[4.0, 4.0]),
          );
        }
      },
      seriesBuilder: (BuiChartTheme theme) => <ScienceXySeries>[
        for (var b = 0; b < branches; b++)
          ScienceXySeries(
            name: 'Branch ${b + 1}',
            xs: branchXs[b],
            ys: branchYs[b],
            color: theme.colors.series(b),
            show: BuiXyShowMode.lines,
            lineWidth: 2.0,
            allowLineHover: true,
            tooltipRowsBuilder: (int idx, double x, double y, _) => (
              'Branch ${b + 1}',
              <BuiTooltipRow>[
                if (idx < gains.length)
                  BuiTooltipRow(
                    label: 'Gain K',
                    value: BuiChartFormat.trimmed(gains[idx]),
                  ),
                BuiTooltipRow(label: 'Real', value: BuiChartFormat.fixed(x, 3)),
                BuiTooltipRow(
                  label: 'Imaginary',
                  value: BuiChartFormat.fixed(y, 3),
                ),
              ],
            ),
          ),
        ScienceXySeries(
          name: 'Poles',
          xs: <double>[for (final p in poles) p.$1],
          ys: <double>[for (final p in poles) p.$2],
          color: theme.colors.bad,
          pointShape: BuiPointShape.cross,
          pointSize: 9.0,
          pointStrokeWidth: 2.0,
          fillOpacity: 1.0,
        ),
        if (zeros.isNotEmpty)
          ScienceXySeries(
            name: 'Zeros',
            xs: <double>[for (final z in zeros) z.$1],
            ys: <double>[for (final z in zeros) z.$2],
            color: theme.colors.good,
            pointShape: BuiPointShape.ring,
            pointSize: 9.0,
            pointStrokeWidth: 2.0,
            fillOpacity: 0.0,
          ),
      ],
    );
  }
}
