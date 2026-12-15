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
import 'science_dynamics_charts.dart';
import 'science_rf_vector_charts.dart';

const Color _kRed = Color(0xFFD20F39);
const Color _kMauve = Color(0xFF8839EF);
const Color _kPeach = Color(0xFFFE640B);
const Color _kTeal = Color(0xFF179299);
const Color _kGreen = Color(0xFF40A02B);
const Color _kBlue = Color(0xFF1E66F5);

@immutable
class _BeatSample {
  const _BeatSample(this.interval);
  final double interval;
}

@immutable
class _QuiverSample {
  const _QuiverSample(this.x, this.y, this.u, this.v);
  final double x;
  final double y;
  final double u;
  final double v;
}

@immutable
class _WindLevel {
  const _WindLevel(this.height, this.u, this.v);
  final double height;
  final double u;
  final double v;
}

@immutable
class _RfSweepPoint {
  const _RfSweepPoint(this.resistance, this.reactance);
  final double resistance;
  final double reactance;
}

List<double> _fourAssetReturns(int seed) {
  if (seed == 0) return const <double>[0.06, 0.09, 0.12, 0.15];
  final rng = BuiSeededRng(seed ^ 0x6101);
  return <double>[
    0.05 + rng.nextDouble() * 0.02,
    0.08 + rng.nextDouble() * 0.02,
    0.11 + rng.nextDouble() * 0.03,
    0.14 + rng.nextDouble() * 0.04,
  ];
}

List<List<double>> _fourAssetCovariance() => const <List<double>>[
  <double>[0.0025, 0.0010, 0.0008, 0.0006],
  <double>[0.0010, 0.0090, 0.0030, 0.0020],
  <double>[0.0008, 0.0030, 0.0200, 0.0060],
  <double>[0.0006, 0.0020, 0.0060, 0.0400],
];

List<List<double>> _pairCovariance(double correlation) {
  final cross = correlation * math.sqrt(0.0025 * 0.0400);
  return <List<double>>[
    <double>[0.0025, cross],
    <double>[cross, 0.0400],
  ];
}

(double, double) _dampedPendulum(double x, double y) =>
    (y, -math.sin(x) - 0.15 * y);

List<(double, double)> _perturbStarts(
  List<(double, double)> base,
  int seed,
  double scale,
) {
  if (seed == 0) return base;
  final rng = BuiSeededRng(seed ^ 0x6201);
  return <(double, double)>[
    for (final s in base)
      (
        s.$1 + (rng.nextDouble() - 0.5) * scale,
        s.$2 + (rng.nextDouble() - 0.5) * scale,
      ),
  ];
}

List<_BeatSample> _heartIntervals(int baseSeed, int userSeed) {
  final rng = BuiSeededRng((baseSeed * 9973) ^ (userSeed * 7919) ^ 0x6301);
  var interval = 800.0;
  return List<_BeatSample>.generate(400, (_) {
    interval += (800.0 - interval) * 0.2 + 25.0 * rng.nextNormal();
    return _BeatSample(interval);
  });
}

List<_BeatSample> _logisticIntervals(double rate, int userSeed) {
  final rng = BuiSeededRng(userSeed ^ 0x6399);
  var x = userSeed == 0 ? 0.2 : 0.15 + rng.nextDouble() * 0.7;
  return List<_BeatSample>.generate(600, (_) {
    x = rate * x * (1.0 - x);
    return _BeatSample(x);
  });
}

List<_QuiverSample> _quiverGrid(
  (double, double) Function(double x, double y) field,
  int seed,
) {
  final rng = BuiSeededRng(seed ^ 0x7001);
  final jitter = seed == 0 ? 0.0 : 0.025;
  final out = <_QuiverSample>[];
  for (var col = 0; col < 15; col++) {
    for (var row = 0; row < 15; row++) {
      final x = col / 7.0 - 1.0 + (rng.nextDouble() - 0.5) * jitter;
      final y = row / 7.0 - 1.0 + (rng.nextDouble() - 0.5) * jitter;
      final (u, v) = field(x, y);
      out.add(_QuiverSample(x, y, u, v));
    }
  }
  return out;
}

List<_WindLevel> _hodographSounding(double turn, double strength, int seed) {
  final rng = BuiSeededRng(seed ^ 0x7101);
  final jit = seed == 0 ? 0.0 : 1.2;
  return List<_WindLevel>.generate(13, (int step) {
    final h = step * 0.75;
    final spd = strength * (5.0 + h * 5.5) + (rng.nextDouble() - 0.5) * jit;
    final dirRad = (180.0 + turn * h) * (math.pi / 180.0);
    return _WindLevel(h, -spd * math.sin(dirRad), -spd * math.cos(dirRad));
  });
}

List<_RfSweepPoint> _rlcSweep(
  double r,
  double inductance,
  double capacitance,
  int seed,
) {
  final rng = BuiSeededRng(seed ^ 0x7201);
  final rEff = seed == 0 ? r : r * (0.9 + rng.nextDouble() * 0.2);
  return List<_RfSweepPoint>.generate(81, (int step) {
    final freq = 1e6 * math.pow(10.0, step / 40.0).toDouble();
    final omega = math.pi * 2.0 * freq;
    return _RfSweepPoint(
      rEff,
      omega * inductance - 1.0 / (omega * capacitance),
    );
  });
}

List<_RfSweepPoint> _transmissionLineSweep(
  (double, double) load,
  double z0,
  double turns,
  int seed,
) {
  final rng = BuiSeededRng(seed ^ 0x7255);
  final rL = seed == 0 ? load.$1 : load.$1 * (0.9 + rng.nextDouble() * 0.2);
  final xL = seed == 0 ? load.$2 : load.$2 + (rng.nextDouble() - 0.5) * 8.0;
  return List<_RfSweepPoint>.generate(121, (int step) {
    final beta = turns * math.pi * (step / 120.0);
    final t = math.tan(beta);
    final topR = rL;
    final topX = xL + z0 * t;
    final botR = z0 - xL * t;
    final botX = rL * t;
    final denom = botR * botR + botX * botX;
    if (denom <= 1e-12) return _RfSweepPoint(z0 * 100.0, 0.0);
    return _RfSweepPoint(
      z0 * (topR * botR + topX * botX) / denom,
      z0 * (topX * botR - topR * botX) / denom,
    );
  });
}

List<_RfSweepPoint> _antennaSweep(int seed) {
  final rng = BuiSeededRng(seed ^ 0x7288);
  final shift = seed == 0 ? 0.0 : (rng.nextDouble() - 0.5) * 12.0;
  return List<_RfSweepPoint>.generate(41, (int step) {
    final t = step / 40.0;
    return _RfSweepPoint(
      20.0 + 90.0 * math.sin(t * math.pi),
      -60.0 + 130.0 * t + shift,
    );
  });
}

/// Builds all 84 runnable examples for the 8 Science charts in Slice 7.
abstract final class ScienceExamples {
  static List<BuiChartExample> efficientFrontier() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'four_assets',
      title: 'Four assets',
      description:
          'Random portfolios coloured by Sharpe ratio, the efficient frontier, the capital market line and the max-Sharpe portfolio.',
      codeSnippet:
          'BuiEfficientFrontier(returns: [0.06, 0.09, 0.12, 0.15], covariance: cov, riskFree: 0.03)',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: _fourAssetReturns(seed),
        covariance: _fourAssetCovariance(),
        riskFree: 0.03,
        seed: seed,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'sparse',
      title: 'Fewer portfolios',
      description: '300 random portfolios and no risk-free rate.',
      codeSnippet:
          'BuiEfficientFrontier(returns: returns, covariance: cov, portfolios: 300, scheme: BuiChartColorRamp.builtin(BuiChartScheme.blues))',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: _fourAssetReturns(seed),
        covariance: _fourAssetCovariance(),
        portfolios: 300,
        scheme: const BuiChartColorRamp.builtin(BuiChartScheme.blues),
        seed: seed,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'high_rate',
      title: '5% risk-free rate',
      description: 'A higher risk-free rate tilts the capital market line.',
      codeSnippet:
          'BuiEfficientFrontier(returns: returns, covariance: cov, riskFree: 0.05)',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: _fourAssetReturns(seed),
        covariance: _fourAssetCovariance(),
        riskFree: 0.05,
        seed: seed,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'dense',
      title: '2000 portfolios',
      description: 'A denser cloud in the Reds scheme.',
      codeSnippet:
          'BuiEfficientFrontier(returns: returns, covariance: cov, portfolios: 2000, riskFree: 0.03, scheme: BuiChartColorRamp.builtin(BuiChartScheme.reds))',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: _fourAssetReturns(seed),
        covariance: _fourAssetCovariance(),
        portfolios: 2000,
        riskFree: 0.03,
        scheme: const BuiChartColorRamp.builtin(BuiChartScheme.reds),
        seed: seed,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'legend_right',
      title: 'Legend on the right',
      description: 'Series names in a side legend.',
      codeSnippet:
          'BuiEfficientFrontier(returns: returns, covariance: cov, riskFree: 0.03, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: _fourAssetReturns(seed),
        covariance: _fourAssetCovariance(),
        riskFree: 0.03,
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
        seed: seed,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'legend_hidden',
      title: 'No legend',
      description: 'Legend hidden.',
      codeSnippet:
          'BuiEfficientFrontier(returns: returns, covariance: cov, riskFree: 0.03, legend: BuiLegendConfig.hidden())',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: _fourAssetReturns(seed),
        covariance: _fourAssetCovariance(),
        riskFree: 0.03,
        legend: const BuiLegendConfig.hidden(),
        seed: seed,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'no_tooltip',
      title: 'No tooltip',
      description: 'Tooltip hidden.',
      codeSnippet:
          'BuiEfficientFrontier(returns: returns, covariance: cov, riskFree: 0.03, tooltip: BuiTooltipConfig.hidden())',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: _fourAssetReturns(seed),
        covariance: _fourAssetCovariance(),
        riskFree: 0.03,
        tooltip: const BuiTooltipConfig.hidden(),
        seed: seed,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'uncorrelated_pair',
      title: 'Uncorrelated pair',
      description: 'Two assets with zero correlation.',
      codeSnippet:
          'BuiEfficientFrontier(returns: [0.06, 0.15], covariance: pair(0.0), riskFree: 0.03)',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: const <double>[0.06, 0.15],
        covariance: _pairCovariance(0.0),
        riskFree: 0.03,
        scheme: const BuiChartColorRamp.builtin(BuiChartScheme.purples),
        seed: seed,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'correlated_pair',
      title: 'Highly correlated pair',
      description: 'A 0.9 correlation leaves little diversification benefit.',
      codeSnippet:
          'BuiEfficientFrontier(returns: [0.06, 0.15], covariance: pair(0.9), riskFree: 0.03)',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: const <double>[0.06, 0.15],
        covariance: _pairCovariance(0.9),
        riskFree: 0.03,
        scheme: const BuiChartColorRamp.builtin(BuiChartScheme.oranges),
        seed: seed,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'hedged_pair',
      title: 'Negatively correlated pair',
      description: 'A -0.8 correlation pulls the frontier sharply left.',
      codeSnippet:
          'BuiEfficientFrontier(returns: [0.06, 0.15], covariance: pair(-0.8), riskFree: 0.03)',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: const <double>[0.06, 0.15],
        covariance: _pairCovariance(-0.8),
        riskFree: 0.03,
        scheme: const BuiChartColorRamp.builtin(BuiChartScheme.greens),
        seed: seed,
      ),
    ),
    BuiChartExample(
      index: 10,
      id: 'equal_returns',
      title: 'Equal returns',
      description:
          'Four assets with the same expected return differ only in risk.',
      codeSnippet:
          'BuiEfficientFrontier(returns: [0.08, 0.08, 0.08, 0.08], covariance: cov)',
      builder: (_, {int seed = 0}) => BuiEfficientFrontier(
        returns: const <double>[0.08, 0.08, 0.08, 0.08],
        covariance: _fourAssetCovariance(),
        seed: seed,
      ),
    ),
  ];

  static List<BuiChartExample> phasePortrait() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'damped',
      title: 'Damped pendulum',
      description: 'Direction field and trajectories spiralling into rest.',
      codeSnippet:
          'BuiPhasePortrait(field: (x, y) => (y, -sin(x) - 0.15 * y), starts: starts, xRange: (-4, 4), yRange: (-3, 3), duration: 30, xLabel: "θ", yLabel: "ω")',
      builder: (_, {int seed = 0}) => BuiPhasePortrait(
        field: _dampedPendulum,
        starts: _perturbStarts(
          const <(double, double)>[
            (-3.0, 2.5),
            (2.5, 0.0),
            (0.5, 2.0),
            (-1.5, -2.0),
          ],
          seed,
          0.3,
        ),
        xRange: const (-4.0, 4.0),
        yRange: const (-3.0, 3.0),
        duration: 30.0,
        xLabel: 'θ',
        yLabel: 'ω',
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'predator_prey',
      title: 'Lotka–Volterra',
      description: 'Closed orbits of predator and prey populations.',
      codeSnippet:
          'BuiPhasePortrait(field: (x, y) => (x * (1 - 0.5 * y), y * (0.5 * x - 1)), starts: [(1, 0.5), (2, 1), (3, 2)], xRange: (0, 6), yRange: (0, 5))',
      builder: (_, {int seed = 0}) => BuiPhasePortrait(
        field: (double x, double y) =>
            (x * (1.0 - 0.5 * y), y * (0.5 * x - 1.0)),
        starts: _perturbStarts(
          const <(double, double)>[(1.0, 0.5), (2.0, 1.0), (3.0, 2.0)],
          seed,
          0.2,
        ),
        xRange: const (0.0, 6.0),
        yRange: const (0.0, 5.0),
        duration: 20.0,
        xLabel: 'Prey',
        yLabel: 'Predators',
        color: _kRed,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'undamped',
      title: 'Undamped pendulum',
      description: 'Closed orbits around the stable point.',
      codeSnippet:
          'BuiPhasePortrait(field: (x, y) => (y, -sin(x)), starts: [(0.5, 0), (1.5, 0), (2.5, 0), (0, 2.5)], xRange: (-4, 4), yRange: (-3, 3))',
      builder: (_, {int seed = 0}) => BuiPhasePortrait(
        field: (double x, double y) => (y, -math.sin(x)),
        starts: _perturbStarts(
          const <(double, double)>[
            (0.5, 0.0),
            (1.5, 0.0),
            (2.5, 0.0),
            (0.0, 2.5),
          ],
          seed,
          0.2,
        ),
        xRange: const (-4.0, 4.0),
        yRange: const (-3.0, 3.0),
        duration: 20.0,
        xLabel: 'θ',
        yLabel: 'ω',
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'van_der_pol',
      title: 'Van der Pol oscillator',
      description:
          'Trajectories from inside and outside converge on a limit cycle.',
      codeSnippet:
          'BuiPhasePortrait(field: (x, y) => (y, 1.5 * (1 - x * x) * y - x), starts: [(0.1, 0), (3, 3), (-3, -2)], xRange: (-4, 4), yRange: (-5, 5))',
      builder: (_, {int seed = 0}) => BuiPhasePortrait(
        field: (double x, double y) => (y, 1.5 * (1.0 - x * x) * y - x),
        starts: _perturbStarts(
          const <(double, double)>[(0.1, 0.0), (3.0, 3.0), (-3.0, -2.0)],
          seed,
          0.2,
        ),
        xRange: const (-4.0, 4.0),
        yRange: const (-5.0, 5.0),
        duration: 20.0,
        color: _kMauve,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'saddle',
      title: 'Saddle point',
      description:
          'Trajectories approach along one axis and leave along the other.',
      codeSnippet:
          'BuiPhasePortrait(field: (x, y) => (x, -y), starts: starts, xRange: (-3, 3), yRange: (-3, 3), duration: 3)',
      builder: (_, {int seed = 0}) => BuiPhasePortrait(
        field: (double x, double y) => (x, -y),
        starts: _perturbStarts(
          const <(double, double)>[
            (0.1, 2.0),
            (-0.1, 2.0),
            (0.1, -2.0),
            (-0.1, -2.0),
            (2.0, 0.1),
            (-2.0, 0.1),
          ],
          seed,
          0.08,
        ),
        xRange: const (-3.0, 3.0),
        yRange: const (-3.0, 3.0),
        duration: 3.0,
        color: _kPeach,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'stable_spiral',
      title: 'Stable spiral',
      description: 'A linear system spiralling into the origin.',
      codeSnippet:
          'BuiPhasePortrait(field: (x, y) => (-0.2 * x + y, -x - 0.2 * y), starts: [(3, 0), (-2, 2)], xRange: (-4, 4), yRange: (-4, 4))',
      builder: (_, {int seed = 0}) => BuiPhasePortrait(
        field: (double x, double y) => (-0.2 * x + y, -x - 0.2 * y),
        starts: _perturbStarts(
          const <(double, double)>[(3.0, 0.0), (-2.0, 2.0)],
          seed,
          0.25,
        ),
        xRange: const (-4.0, 4.0),
        yRange: const (-4.0, 4.0),
        duration: 25.0,
        color: _kTeal,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'fine_steps',
      title: 'Fine integration step',
      description: 'step 0.01 with four arrows per trajectory.',
      codeSnippet:
          'BuiPhasePortrait(field: pendulum, starts: [(-3, 2.5), (2.5, 0)], xRange: (-4, 4), yRange: (-3, 3), step: 0.01, arrows: 4)',
      builder: (_, {int seed = 0}) => BuiPhasePortrait(
        field: _dampedPendulum,
        starts: _perturbStarts(
          const <(double, double)>[(-3.0, 2.5), (2.5, 0.0)],
          seed,
          0.25,
        ),
        xRange: const (-4.0, 4.0),
        yRange: const (-3.0, 3.0),
        duration: 30.0,
        step: 0.01,
        arrows: 8,
        trajectoryArrows: 4,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'few_arrows',
      title: 'One arrow',
      description: 'arrows 1 marks only the direction of each trajectory.',
      codeSnippet:
          'BuiPhasePortrait(field: pendulum, starts: [(-3, 2.5), (2.5, 0), (0.5, 2)], xRange: (-4, 4), yRange: (-3, 3), trajectoryArrows: 1)',
      builder: (_, {int seed = 0}) => BuiPhasePortrait(
        field: _dampedPendulum,
        starts: _perturbStarts(
          const <(double, double)>[(3.0, -2.5), (-3.0, 2.5), (0.5, 2.0)],
          seed,
          0.25,
        ),
        xRange: const (-4.0, 4.0),
        yRange: const (-3.0, 3.0),
        duration: 30.0,
        arrows: 6,
        trajectoryArrows: 1,
        color: _kGreen,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'legend_right',
      title: 'Legend on the right',
      description: 'Trajectory names in a side legend.',
      codeSnippet:
          'BuiPhasePortrait(field: pendulum, starts: starts, xRange: (-4, 4), yRange: (-3, 3), legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))',
      builder: (_, {int seed = 0}) => BuiPhasePortrait(
        field: _dampedPendulum,
        starts: _perturbStarts(
          const <(double, double)>[(-3.0, 2.5), (2.5, 0.0), (0.5, 2.0)],
          seed,
          0.25,
        ),
        xRange: const (-4.0, 4.0),
        yRange: const (-3.0, 3.0),
        duration: 30.0,
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'with_tooltip',
      title: 'Tooltip enabled',
      description: 'Hover a trajectory to read it.',
      codeSnippet:
          'BuiPhasePortrait(field: pendulum, starts: [(-3, 2.5), (2.5, 0)], xRange: (-4, 4), yRange: (-3, 3), tooltip: BuiTooltipConfig.single())',
      builder: (_, {int seed = 0}) => BuiPhasePortrait(
        field: _dampedPendulum,
        starts: _perturbStarts(
          const <(double, double)>[(-3.0, 2.5), (2.5, 0.0)],
          seed,
          0.25,
        ),
        xRange: const (-4.0, 4.0),
        yRange: const (-3.0, 3.0),
        duration: 30.0,
        tooltip: const BuiTooltipConfig.single(),
      ),
    ),
  ];

  static List<BuiChartExample> poincareMap() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'heart_rate',
      title: 'Heart rate variability',
      description: 'Each RR interval against the next.',
      codeSnippet:
          'BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, label: "RR")',
      builder: (_, {int seed = 0}) => BuiPoincareMap<_BeatSample>(
        data: BuiDataset<_BeatSample>.list(_heartIntervals(1, seed)),
        value: (_BeatSample b) => b.interval,
        label: 'RR',
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'chaos',
      title: 'Logistic map',
      description: 'Chaotic values trace the parabola they come from.',
      codeSnippet:
          'BuiPoincareMap(data: BuiDataset.list(logistic(3.9)), value: (b) => b.interval, pointSize: 3)',
      builder: (_, {int seed = 0}) => BuiPoincareMap<_BeatSample>(
        data: BuiDataset<_BeatSample>.list(_logisticIntervals(3.9, seed)),
        value: (_BeatSample b) => b.interval,
        pointSize: 3.0,
        color: _kMauve,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'lagged',
      title: 'Lag 5',
      description: 'Each value against the one 5 steps later.',
      codeSnippet:
          'BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, lag: 5, label: "RR", identity: false)',
      builder: (_, {int seed = 0}) => BuiPoincareMap<_BeatSample>(
        data: BuiDataset<_BeatSample>.list(_heartIntervals(2, seed)),
        value: (_BeatSample b) => b.interval,
        lag: 5,
        label: 'RR',
        identity: false,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'period_two',
      title: 'Period two',
      description: 'At r = 3.2 the orbit alternates between two clusters.',
      codeSnippet:
          'BuiPoincareMap(data: BuiDataset.list(logistic(3.2)), value: (b) => b.interval, pointSize: 6)',
      builder: (_, {int seed = 0}) => BuiPoincareMap<_BeatSample>(
        data: BuiDataset<_BeatSample>.list(_logisticIntervals(3.2, seed)),
        value: (_BeatSample b) => b.interval,
        pointSize: 6.0,
        color: _kRed,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'edge_of_chaos',
      title: 'Edge of chaos',
      description: 'At r = 3.57 the points fill a handful of tight bands.',
      codeSnippet:
          'BuiPoincareMap(data: BuiDataset.list(logistic(3.57)), value: (b) => b.interval, pointSize: 3)',
      builder: (_, {int seed = 0}) => BuiPoincareMap<_BeatSample>(
        data: BuiDataset<_BeatSample>.list(_logisticIntervals(3.57, seed)),
        value: (_BeatSample b) => b.interval,
        pointSize: 3.0,
        color: _kPeach,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'chaos_lag_two',
      title: 'Chaos, lag 2',
      description: 'The second iterate of the logistic map folds twice.',
      codeSnippet:
          'BuiPoincareMap(data: BuiDataset.list(logistic(3.9)), value: (b) => b.interval, lag: 2, pointSize: 3)',
      builder: (_, {int seed = 0}) => BuiPoincareMap<_BeatSample>(
        data: BuiDataset<_BeatSample>.list(_logisticIntervals(3.9, seed)),
        value: (_BeatSample b) => b.interval,
        lag: 2,
        pointSize: 3.0,
        color: _kTeal,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'calm_heart',
      title: 'Lag 2 heart rate',
      description: 'Each RR interval against the one two beats later.',
      codeSnippet:
          'BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, lag: 2, label: "RR")',
      builder: (_, {int seed = 0}) => BuiPoincareMap<_BeatSample>(
        data: BuiDataset<_BeatSample>.list(_heartIntervals(3, seed)),
        value: (_BeatSample b) => b.interval,
        lag: 2,
        label: 'RR',
        color: _kGreen,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'long_lag',
      title: 'Lag 10',
      description: 'Long lags decorrelate the cloud.',
      codeSnippet:
          'BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, lag: 10, label: "RR", pointSize: 4)',
      builder: (_, {int seed = 0}) => BuiPoincareMap<_BeatSample>(
        data: BuiDataset<_BeatSample>.list(_heartIntervals(4, seed)),
        value: (_BeatSample b) => b.interval,
        lag: 10,
        label: 'RR',
        pointSize: 4.0,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'no_tooltip',
      title: 'No tooltip',
      description: 'Tooltip hidden.',
      codeSnippet:
          'BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, label: "RR", tooltip: BuiTooltipConfig.hidden())',
      builder: (_, {int seed = 0}) => BuiPoincareMap<_BeatSample>(
        data: BuiDataset<_BeatSample>.list(_heartIntervals(5, seed)),
        value: (_BeatSample b) => b.interval,
        label: 'RR',
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'named',
      title: 'Custom label',
      description: 'Axes named Interval with small points.',
      codeSnippet:
          'BuiPoincareMap(data: BuiDataset.list(beats), value: (b) => b.interval, label: "Interval", pointSize: 2)',
      builder: (_, {int seed = 0}) => BuiPoincareMap<_BeatSample>(
        data: BuiDataset<_BeatSample>.list(_heartIntervals(6, seed)),
        value: (_BeatSample b) => b.interval,
        label: 'Interval',
        pointSize: 2.5,
        color: _kBlue,
      ),
    ),
  ];

  static List<BuiChartExample> bifurcation() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'logistic',
      title: 'Logistic map',
      description: 'The period-doubling route to chaos.',
      codeSnippet:
          'BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (2.5, 4.0))',
      builder: (_, {int seed = 0}) => BuiBifurcation(
        map: (double r, double x) => r * x * (1.0 - x),
        parameter: const (2.5, 4.0),
        start: seed == 0 ? 0.5 : 0.2 + BuiSeededRng(seed).nextDouble() * 0.6,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'zoomed',
      title: 'Zoomed in',
      description: 'More detail between r = 3.5 and 3.9.',
      codeSnippet:
          'BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (3.5, 3.9), steps: 400, keep: 100)',
      builder: (_, {int seed = 0}) => BuiBifurcation(
        map: (double r, double x) => r * x * (1.0 - x),
        parameter: const (3.5, 3.9),
        steps: 400,
        keep: 100,
        start: seed == 0 ? 0.5 : 0.2 + BuiSeededRng(seed).nextDouble() * 0.6,
        color: _kRed,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'sine',
      title: 'Sine map',
      description: 'The same cascade for x → μ·sin(πx).',
      codeSnippet:
          'BuiBifurcation(map: (r, x) => r * sin(pi * x), parameter: (0.6, 1.0), xLabel: "μ")',
      builder: (_, {int seed = 0}) => BuiBifurcation(
        map: (double r, double x) => r * math.sin(math.pi * x),
        parameter: const (0.6, 1.0),
        start: seed == 0 ? 0.5 : 0.25 + BuiSeededRng(seed).nextDouble() * 0.5,
        xLabel: 'μ',
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'period_three',
      title: 'Period-3 window',
      description: 'The window of stability near r = 3.83 inside the chaos.',
      codeSnippet:
          'BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (3.8, 3.9), steps: 600, keep: 150)',
      builder: (_, {int seed = 0}) => BuiBifurcation(
        map: (double r, double x) => r * x * (1.0 - x),
        parameter: const (3.8, 3.9),
        steps: 600,
        keep: 150,
        start: seed == 0 ? 0.5 : 0.2 + BuiSeededRng(seed).nextDouble() * 0.6,
        color: _kMauve,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'tent',
      title: 'Tent map',
      description:
          'The tent map goes chaotic at μ = 1 with no period doubling.',
      codeSnippet:
          'BuiBifurcation(map: (r, x) => r * min(x, 1 - x), parameter: (1.0, 2.0), xLabel: "μ")',
      builder: (_, {int seed = 0}) => BuiBifurcation(
        map: (double r, double x) => r * math.min(x, 1.0 - x),
        parameter: const (1.0, 2.0),
        // Non-dyadic rational initial condition avoids finite-precision collapse to 0.
        start: seed == 0
            ? 0.314159265
            : 0.17 + BuiSeededRng(seed).nextDouble() * 0.63,
        xLabel: 'μ',
        color: _kTeal,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'quadratic',
      title: 'Quadratic map',
      description:
          'x → x² + c from c = −2 to 0.25, the real slice of the Mandelbrot set.',
      codeSnippet:
          'BuiBifurcation(map: (c, x) => x * x + c, parameter: (-2.0, 0.25), start: 0.0, xLabel: "c", yLabel: "x")',
      builder: (_, {int seed = 0}) => BuiBifurcation(
        map: (double c, double x) => x * x + c,
        parameter: const (-2.0, 0.25),
        start: seed == 0 ? 0.0 : (BuiSeededRng(seed).nextDouble() - 0.5) * 0.2,
        xLabel: 'c',
        yLabel: 'x',
        color: _kPeach,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'ricker',
      title: 'Ricker model',
      description: 'A population model with an exponential growth term.',
      codeSnippet:
          'BuiBifurcation(map: (r, x) => x * exp(r * (1 - x)), parameter: (1.5, 3.2), start: 0.5, yLabel: "Population")',
      builder: (_, {int seed = 0}) => BuiBifurcation(
        map: (double r, double x) => x * math.exp(r * (1.0 - x)),
        parameter: const (1.5, 3.2),
        start: seed == 0 ? 0.5 : 0.3 + BuiSeededRng(seed).nextDouble() * 0.5,
        xLabel: 'r',
        yLabel: 'Population',
        color: _kGreen,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'fine_points',
      title: 'Fine points',
      description: 'More samples with the smallest points.',
      codeSnippet:
          'BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (2.5, 4.0), steps: 500, keep: 120, pointSize: 1.0)',
      builder: (_, {int seed = 0}) => BuiBifurcation(
        map: (double r, double x) => r * x * (1.0 - x),
        parameter: const (2.5, 4.0),
        steps: 500,
        keep: 120,
        pointSize: 1.0,
        start: seed == 0 ? 0.5 : 0.2 + BuiSeededRng(seed).nextDouble() * 0.6,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'long_transient',
      title: 'Long transient',
      description: 'transient 500 discards more iterations from another start.',
      codeSnippet:
          'BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (3.0, 3.6), transient: 500, start: 0.7, yLabel: "Population")',
      builder: (_, {int seed = 0}) => BuiBifurcation(
        map: (double r, double x) => r * x * (1.0 - x),
        parameter: const (3.0, 3.6),
        transient: 500,
        start: seed == 0 ? 0.7 : 0.2 + BuiSeededRng(seed).nextDouble() * 0.6,
        yLabel: 'Population',
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'bold_points',
      title: 'Bold points',
      description: 'Few samples drawn large between r = 2.8 and 3.6.',
      codeSnippet:
          'BuiBifurcation(map: (r, x) => r * x * (1 - x), parameter: (2.8, 3.6), steps: 200, keep: 40, pointSize: 3.0)',
      builder: (_, {int seed = 0}) => BuiBifurcation(
        map: (double r, double x) => r * x * (1.0 - x),
        parameter: const (2.8, 3.6),
        steps: 200,
        keep: 40,
        pointSize: 3.0,
        start: seed == 0 ? 0.5 : 0.2 + BuiSeededRng(seed).nextDouble() * 0.6,
        color: _kBlue,
      ),
    ),
  ];

  static List<BuiChartExample> rootLocus() {
    List<double> jitterDenom(List<double> d, int seed) {
      if (seed == 0 || d.length < 3) return d;
      final rng = BuiSeededRng(seed ^ 0x6801);
      return <double>[
        d.first,
        for (var i = 1; i < d.length - 1; i++)
          d[i] + (rng.nextDouble() - 0.5) * 0.4,
        d.last,
      ];
    }

    return <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'third_order',
        title: '1 / s(s+2)(s+4)',
        description:
            'Three branches; two cross into the right half-plane as gain rises.',
        codeSnippet:
            'BuiRootLocus(numerator: [1], denominator: [1, 6, 8, 0], gain: (0.01, 200))',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0],
          denominator: jitterDenom(const <double>[1.0, 6.0, 8.0, 0.0], seed),
          gain: const (0.01, 200.0),
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'with_zero',
        title: 'A zero at −3',
        description: 'One branch ends at the zero, the others bend around it.',
        codeSnippet:
            'BuiRootLocus(numerator: [1, 3], denominator: [1, 3, 2, 0], gain: (0.01, 100))',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0, 3.0],
          denominator: jitterDenom(const <double>[1.0, 3.0, 2.0, 0.0], seed),
          gain: const (0.01, 100.0),
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'complex_poles',
        title: 'Complex poles',
        description: 'Branches leaving a pair of complex poles.',
        codeSnippet:
            'BuiRootLocus(numerator: [1], denominator: [1, 4, 13, 0], gain: (0.01, 300))',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0],
          denominator: jitterDenom(const <double>[1.0, 4.0, 13.0, 0.0], seed),
          gain: const (0.01, 300.0),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'integrator',
        title: '1 / s(s+1)',
        description: 'Two poles meet on the real axis and break away.',
        codeSnippet:
            'BuiRootLocus(numerator: [1], denominator: [1, 1, 0], gain: (0.01, 50))',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0],
          denominator: jitterDenom(const <double>[1.0, 1.0, 0.0], seed),
          gain: const (0.01, 50.0),
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'fourth_order',
        title: 'Four real poles',
        description: 'Poles at −1, −2, −3 and −4 collide pairwise.',
        codeSnippet:
            'BuiRootLocus(numerator: [1], denominator: [1, 10, 35, 50, 24], gain: (0.01, 300))',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0],
          denominator: jitterDenom(const <double>[
            1.0,
            10.0,
            35.0,
            50.0,
            24.0,
          ], seed),
          gain: const (0.01, 300.0),
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'unstable_pole',
        title: 'Unstable pole',
        description:
            'A pole in the right half-plane that gain can pull across.',
        codeSnippet:
            'BuiRootLocus(numerator: [1, 3], denominator: [1, 1, -2, 0], gain: (0.01, 40))',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0, 3.0],
          denominator: jitterDenom(const <double>[1.0, 1.0, -2.0, 0.0], seed),
          gain: const (0.01, 40.0),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'two_zeros',
        title: 'Two complex zeros',
        description: 'A pair of zeros attracts two of the branches.',
        codeSnippet:
            'BuiRootLocus(numerator: [1, 4, 8], denominator: [1, 5, 6, 0], gain: (0.01, 100))',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0, 4.0, 8.0],
          denominator: jitterDenom(const <double>[1.0, 5.0, 6.0, 0.0], seed),
          gain: const (0.01, 100.0),
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'legend_right',
        title: 'Legend on the right',
        description: 'Poles, zeros and branches in a side legend.',
        codeSnippet:
            'BuiRootLocus(numerator: [1], denominator: [1, 6, 8, 0], gain: (0.01, 200), legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0],
          denominator: jitterDenom(const <double>[1.0, 6.0, 8.0, 0.0], seed),
          gain: const (0.01, 200.0),
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'legend_hidden',
        title: 'No legend',
        description: 'Legend hidden.',
        codeSnippet:
            'BuiRootLocus(numerator: [1], denominator: [1, 6, 8, 0], gain: (0.01, 200), legend: BuiLegendConfig.hidden())',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0],
          denominator: jitterDenom(const <double>[1.0, 6.0, 8.0, 0.0], seed),
          gain: const (0.01, 200.0),
          legend: const BuiLegendConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'no_tooltip',
        title: 'No tooltip',
        description: 'Tooltip hidden.',
        codeSnippet:
            'BuiRootLocus(numerator: [1, 3], denominator: [1, 3, 2, 0], gain: (0.01, 100), tooltip: BuiTooltipConfig.hidden())',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0, 3.0],
          denominator: jitterDenom(const <double>[1.0, 3.0, 2.0, 0.0], seed),
          gain: const (0.01, 100.0),
          tooltip: const BuiTooltipConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 10,
        id: 'fine_sampling',
        title: '1000 gain steps',
        description: 'A smoother locus from more samples.',
        codeSnippet:
            'BuiRootLocus(numerator: [1], denominator: [1, 4, 13, 0], gain: (0.01, 300), steps: 1000)',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0],
          denominator: jitterDenom(const <double>[1.0, 4.0, 13.0, 0.0], seed),
          gain: const (0.01, 300.0),
          steps: 1000,
        ),
      ),
      BuiChartExample(
        index: 11,
        id: 'low_gain',
        title: 'Low gain range',
        description:
            'Gain from 0.01 to 10 shows only the start of each branch.',
        codeSnippet:
            'BuiRootLocus(numerator: [1], denominator: [1, 6, 8, 0], gain: (0.01, 10))',
        builder: (_, {int seed = 0}) => BuiRootLocus(
          numerator: const <double>[1.0],
          denominator: jitterDenom(const <double>[1.0, 6.0, 8.0, 0.0], seed),
          gain: const (0.01, 10.0),
        ),
      ),
    ];
  }

  static List<BuiChartExample> quiver() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'vortex',
      title: 'Vortex',
      description:
          'A rotating flow; arrow length follows speed, scaled so the longest fits its cell.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(vortexGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v)',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid((double x, double y) => (-y, x), seed),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'dipole',
      title: 'Electric dipole',
      description:
          'The field direction between a positive and a negative charge.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(dipoleGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v)',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid((double x, double y) {
            (double, double) charge(double cx, double sign) {
              final dx = x - cx;
              final dy = y;
              final r = math
                  .pow(math.max(0.02, dx * dx + dy * dy), 1.5)
                  .toDouble();
              return (sign * dx / r, sign * dy / r);
            }

            final a = charge(-0.5, 1.0);
            final b = charge(0.5, -1.0);
            final u = a.$1 + b.$1;
            final v = a.$2 + b.$2;
            final len = math.max(1e-9, math.sqrt(u * u + v * v));
            return (u / len, v / len);
          }, seed),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
        color: _kRed,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'shear',
      title: 'Shear flow',
      description: 'A fixed scale and a stretched aspect.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(shearGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v, scale: 0.06, equalAspect: false)',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid(
            (double _, double y) => (y + 1.0, 0.2 * math.sin(y * 3.0)),
            seed,
          ),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
        scale: 0.06,
        equalAspect: false,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'point_source',
      title: 'Point source',
      description: 'A radial flow with arrows pointing away from the origin.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(sourceGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v)',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid((double x, double y) {
            final r = math.max(0.02, x * x + y * y);
            return (x / r, y / r);
          }, seed),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
        color: _kGreen,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'saddle',
      title: 'Saddle flow',
      description: 'Inflow along y and outflow along x.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(saddleGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v)',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid((double x, double y) => (x, -y), seed),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
        color: _kMauve,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'uniform',
      title: 'Uniform field',
      description: 'Every arrow identical.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(uniformGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => 1.0, v: (a) => 0.5)',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid((double _, double _) => const (1.0, 0.5), seed),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
        color: _kTeal,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'wave',
      title: 'Wave field',
      description: 'Sinusoidal components in both directions.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(waveGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v)',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid(
            (double x, double y) => (math.sin(y * 4.0), math.cos(x * 4.0)),
            seed,
          ),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
        color: _kPeach,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'long_arrows',
      title: 'Long arrows',
      description: 'scale 0.3 lets arrows overlap their neighbours.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(vortexGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v, scale: 0.3)',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid((double x, double y) => (-y, x), seed),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
        scale: 0.3,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'short_arrows',
      title: 'Short arrows',
      description: 'scale 0.03 shrinks them to ticks.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(vortexGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v, scale: 0.03)',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid((double x, double y) => (-y, x), seed),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
        scale: 0.03,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'labelled',
      title: 'Axis labels',
      description: 'Labelled x and y axes.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(vortexGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v, xAxis: BuiAxisConfig(label: "x (m)"), yAxis: BuiAxisConfig(label: "y (m)"))',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid((double x, double y) => (-y, x), seed),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
        xAxis: const BuiAxisConfig(label: 'x (m)'),
        yAxis: const BuiAxisConfig(label: 'y (m)'),
      ),
    ),
    BuiChartExample(
      index: 10,
      id: 'no_tooltip',
      title: 'No tooltip',
      description: 'Tooltip hidden.',
      codeSnippet:
          'BuiQuiver(data: BuiDataset.list(vortexGrid), x: (a) => a.x, y: (a) => a.y, u: (a) => a.u, v: (a) => a.v, tooltip: BuiTooltipConfig.hidden())',
      builder: (_, {int seed = 0}) => BuiQuiver<_QuiverSample>(
        data: BuiDataset<_QuiverSample>.list(
          _quiverGrid((double x, double y) => (-y, x), seed),
        ),
        x: (_QuiverSample a) => a.x,
        y: (_QuiverSample a) => a.y,
        u: (_QuiverSample a) => a.u,
        v: (_QuiverSample a) => a.v,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
  ];

  static List<BuiChartExample> hodograph() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'veering',
      title: 'Veering winds',
      description:
          'Winds turn clockwise with height, a curved hodograph; points are coloured from the ground up.',
      codeSnippet:
          'BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height)',
      builder: (_, {int seed = 0}) => BuiHodograph<_WindLevel>(
        data: BuiDataset<_WindLevel>.list(_hodographSounding(18.0, 1.0, seed)),
        u: (_WindLevel l) => l.u,
        v: (_WindLevel l) => l.v,
        height: (_WindLevel l) => l.height,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'straight',
      title: 'Straight-line shear',
      description: 'Little turning, rings every 10 m/s.',
      codeSnippet:
          'BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, ringStep: 10, unit: "m/s")',
      builder: (_, {int seed = 0}) => BuiHodograph<_WindLevel>(
        data: BuiDataset<_WindLevel>.list(_hodographSounding(2.0, 0.8, seed)),
        u: (_WindLevel l) => l.u,
        v: (_WindLevel l) => l.v,
        height: (_WindLevel l) => l.height,
        ringStep: 10.0,
        unit: 'm/s',
        scheme: const BuiChartColorRamp.builtin(BuiChartScheme.purples),
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'backing',
      title: 'Backing winds',
      description: 'Winds turn anticlockwise with height.',
      codeSnippet:
          'BuiHodograph(data: BuiDataset.list(backingLevels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, unit: "m/s")',
      builder: (_, {int seed = 0}) => BuiHodograph<_WindLevel>(
        data: BuiDataset<_WindLevel>.list(_hodographSounding(-18.0, 1.0, seed)),
        u: (_WindLevel l) => l.u,
        v: (_WindLevel l) => l.v,
        height: (_WindLevel l) => l.height,
        unit: 'm/s',
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'strong_veer',
      title: 'Strong veering',
      description: 'Fast, sharply turning winds with rings every 20 m/s.',
      codeSnippet:
          'BuiHodograph(data: BuiDataset.list(strongLevels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, ringStep: 20, unit: "m/s")',
      builder: (_, {int seed = 0}) => BuiHodograph<_WindLevel>(
        data: BuiDataset<_WindLevel>.list(_hodographSounding(30.0, 1.4, seed)),
        u: (_WindLevel l) => l.u,
        v: (_WindLevel l) => l.v,
        height: (_WindLevel l) => l.height,
        ringStep: 20.0,
        unit: 'm/s',
        scheme: const BuiChartColorRamp.builtin(BuiChartScheme.oranges),
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'weak_winds',
      title: 'Weak winds',
      description: 'Light winds with rings every 5 m/s.',
      codeSnippet:
          'BuiHodograph(data: BuiDataset.list(weakLevels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, ringStep: 5, unit: "m/s")',
      builder: (_, {int seed = 0}) => BuiHodograph<_WindLevel>(
        data: BuiDataset<_WindLevel>.list(_hodographSounding(10.0, 0.4, seed)),
        u: (_WindLevel l) => l.u,
        v: (_WindLevel l) => l.v,
        height: (_WindLevel l) => l.height,
        ringStep: 5.0,
        unit: 'm/s',
        scheme: const BuiChartColorRamp.builtin(BuiChartScheme.greens),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'no_height',
      title: 'Single colour',
      description: 'Without a height accessor the points share one colour.',
      codeSnippet:
          'BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, color: Color(0xFFD20F39))',
      builder: (_, {int seed = 0}) => BuiHodograph<_WindLevel>(
        data: BuiDataset<_WindLevel>.list(_hodographSounding(18.0, 1.0, seed)),
        u: (_WindLevel l) => l.u,
        v: (_WindLevel l) => l.v,
        color: _kRed,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'reds',
      title: 'Reds scheme',
      description: 'Height mapped through the Reds scheme.',
      codeSnippet:
          'BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, scheme: BuiChartColorRamp.builtin(BuiChartScheme.reds))',
      builder: (_, {int seed = 0}) => BuiHodograph<_WindLevel>(
        data: BuiDataset<_WindLevel>.list(_hodographSounding(18.0, 1.0, seed)),
        u: (_WindLevel l) => l.u,
        v: (_WindLevel l) => l.v,
        height: (_WindLevel l) => l.height,
        scheme: const BuiChartColorRamp.builtin(BuiChartScheme.reds),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'legend_right',
      title: 'Legend on the right',
      description: 'A side legend for the height scale.',
      codeSnippet:
          'BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))',
      builder: (_, {int seed = 0}) => BuiHodograph<_WindLevel>(
        data: BuiDataset<_WindLevel>.list(_hodographSounding(18.0, 1.0, seed)),
        u: (_WindLevel l) => l.u,
        v: (_WindLevel l) => l.v,
        height: (_WindLevel l) => l.height,
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'no_tooltip',
      title: 'No tooltip',
      description: 'Tooltip hidden.',
      codeSnippet:
          'BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, tooltip: BuiTooltipConfig.hidden())',
      builder: (_, {int seed = 0}) => BuiHodograph<_WindLevel>(
        data: BuiDataset<_WindLevel>.list(_hodographSounding(18.0, 1.0, seed)),
        u: (_WindLevel l) => l.u,
        v: (_WindLevel l) => l.v,
        height: (_WindLevel l) => l.height,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'knots',
      title: 'Knots',
      description: 'Rings every 15 kt.',
      codeSnippet:
          'BuiHodograph(data: BuiDataset.list(levels), u: (l) => l.u, v: (l) => l.v, height: (l) => l.height, ringStep: 15, unit: "kt")',
      builder: (_, {int seed = 0}) => BuiHodograph<_WindLevel>(
        data: BuiDataset<_WindLevel>.list(_hodographSounding(25.0, 1.2, seed)),
        u: (_WindLevel l) => l.u,
        v: (_WindLevel l) => l.v,
        height: (_WindLevel l) => l.height,
        ringStep: 15.0,
        unit: 'kt',
        scheme: const BuiChartColorRamp.builtin(BuiChartScheme.blues),
      ),
    ),
  ];

  static List<BuiChartExample> smithChart() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'series_rlc',
      title: 'Series RLC',
      description:
          'A 30 Ω resonator swept from 1 to 100 MHz traces a circle of constant resistance.',
      codeSnippet:
          'BuiSmithChart(data: BuiDataset.list(rlcSweep), resistance: (s) => s.resistance, reactance: (s) => s.reactance)',
      builder: (_, {int seed = 0}) => BuiSmithChart<_RfSweepPoint>(
        data: BuiDataset<_RfSweepPoint>.list(
          _rlcSweep(30.0, 2e-6, 1.2e-9, seed),
        ),
        resistance: (_RfSweepPoint s) => s.resistance,
        reactance: (_RfSweepPoint s) => s.reactance,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'antenna_match',
      title: 'Antenna match',
      description: 'Measured impedance against 75 Ω with a lighter grid.',
      codeSnippet:
          'BuiSmithChart(data: BuiDataset.list(antenna), resistance: (s) => s.resistance, reactance: (s) => s.reactance, impedance: 75, grid: [0.25, 1, 4])',
      builder: (_, {int seed = 0}) => BuiSmithChart<_RfSweepPoint>(
        data: BuiDataset<_RfSweepPoint>.list(_antennaSweep(seed)),
        resistance: (_RfSweepPoint s) => s.resistance,
        reactance: (_RfSweepPoint s) => s.reactance,
        impedance: 75.0,
        grid: const <double>[0.25, 1.0, 4.0],
        color: _kMauve,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'admittance',
      title: 'Admittance grid',
      description: 'overlay Admittance mirrors the grid for shunt matching.',
      codeSnippet:
          'BuiSmithChart(data: BuiDataset.list(antenna), resistance: (s) => s.resistance, reactance: (s) => s.reactance, overlay: BuiSmithGrid.admittance)',
      builder: (_, {int seed = 0}) => BuiSmithChart<_RfSweepPoint>(
        data: BuiDataset<_RfSweepPoint>.list(_antennaSweep(seed)),
        resistance: (_RfSweepPoint s) => s.resistance,
        reactance: (_RfSweepPoint s) => s.reactance,
        overlay: BuiSmithGrid.admittance,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'both_grids',
      title: 'Impedance and admittance',
      description: 'Both grids together, the admittance one dashed.',
      codeSnippet:
          'BuiSmithChart(data: BuiDataset.list(antenna), resistance: (s) => s.resistance, reactance: (s) => s.reactance, overlay: BuiSmithGrid.both)',
      builder: (_, {int seed = 0}) => BuiSmithChart<_RfSweepPoint>(
        data: BuiDataset<_RfSweepPoint>.list(_antennaSweep(seed)),
        resistance: (_RfSweepPoint s) => s.resistance,
        reactance: (_RfSweepPoint s) => s.reactance,
        overlay: BuiSmithGrid.both,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'mismatched_line',
      title: 'Along a line',
      description:
          'A 100 Ω load seen through half a wavelength of 50 Ω line circles the centre.',
      codeSnippet:
          'BuiSmithChart(data: BuiDataset.list(lineSweep), resistance: (s) => s.resistance, reactance: (s) => s.reactance)',
      builder: (_, {int seed = 0}) => BuiSmithChart<_RfSweepPoint>(
        data: BuiDataset<_RfSweepPoint>.list(
          _transmissionLineSweep(const (100.0, 0.0), 50.0, 1.0, seed),
        ),
        resistance: (_RfSweepPoint s) => s.resistance,
        reactance: (_RfSweepPoint s) => s.reactance,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'complex_load',
      title: 'Complex load',
      description: '25 + j40 Ω along a quarter wave.',
      codeSnippet:
          'BuiSmithChart(data: BuiDataset.list(quarterWave), resistance: (s) => s.resistance, reactance: (s) => s.reactance, overlay: BuiSmithGrid.both)',
      builder: (_, {int seed = 0}) => BuiSmithChart<_RfSweepPoint>(
        data: BuiDataset<_RfSweepPoint>.list(
          _transmissionLineSweep(const (25.0, 40.0), 50.0, 0.5, seed),
        ),
        resistance: (_RfSweepPoint s) => s.resistance,
        reactance: (_RfSweepPoint s) => s.reactance,
        overlay: BuiSmithGrid.both,
        color: _kPeach,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'fine_grid',
      title: 'Fine grid',
      description: 'More resistance circles and reactance arcs.',
      codeSnippet:
          'BuiSmithChart(data: BuiDataset.list(rlcSweep), resistance: (s) => s.resistance, reactance: (s) => s.reactance, grid: [0.1, 0.2, 0.3, 0.5, 0.7, 1, 1.5, 2, 3, 5, 10])',
      builder: (_, {int seed = 0}) => BuiSmithChart<_RfSweepPoint>(
        data: BuiDataset<_RfSweepPoint>.list(_rlcSweep(50.0, 1e-6, 2e-9, seed)),
        resistance: (_RfSweepPoint s) => s.resistance,
        reactance: (_RfSweepPoint s) => s.reactance,
        grid: const <double>[
          0.1,
          0.2,
          0.3,
          0.5,
          0.7,
          1.0,
          1.5,
          2.0,
          3.0,
          5.0,
          10.0,
        ],
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'low_impedance',
      title: '25 Ω system',
      description: 'A different reference impedance.',
      codeSnippet:
          'BuiSmithChart(data: BuiDataset.list(rlcSweep), resistance: (s) => s.resistance, reactance: (s) => s.reactance, impedance: 25)',
      builder: (_, {int seed = 0}) => BuiSmithChart<_RfSweepPoint>(
        data: BuiDataset<_RfSweepPoint>.list(
          _rlcSweep(8.0, 0.5e-6, 4e-9, seed),
        ),
        resistance: (_RfSweepPoint s) => s.resistance,
        reactance: (_RfSweepPoint s) => s.reactance,
        impedance: 25.0,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'matched',
      title: 'Near the centre',
      description: 'A well-matched load stays close to Γ = 0.',
      codeSnippet:
          'BuiSmithChart(data: BuiDataset.list(matchedSweep), resistance: (s) => s.resistance, reactance: (s) => s.reactance, pointSize: 3)',
      builder: (_, {int seed = 0}) => BuiSmithChart<_RfSweepPoint>(
        data: BuiDataset<_RfSweepPoint>.list(
          _rlcSweep(50.0, 0.2e-6, 20e-9, seed),
        ),
        resistance: (_RfSweepPoint s) => s.resistance,
        reactance: (_RfSweepPoint s) => s.reactance,
        pointSize: 3.0,
        color: _kGreen,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'points_only',
      title: 'Spot measurements',
      description: 'Separate loads joined in order.',
      codeSnippet:
          'BuiSmithChart(data: BuiDataset.list(spots), resistance: (s) => s.resistance, reactance: (s) => s.reactance, pointSize: 7)',
      builder: (_, {int seed = 0}) {
        const base = <(double, double)>[
          (10.0, 5.0),
          (25.0, -30.0),
          (50.0, 0.0),
          (80.0, 60.0),
          (150.0, -40.0),
          (300.0, 120.0),
        ];
        final rng = BuiSeededRng(seed ^ 0x7299);
        final pts = <_RfSweepPoint>[
          for (final p in base)
            _RfSweepPoint(
              seed == 0 ? p.$1 : p.$1 * (0.85 + rng.nextDouble() * 0.3),
              seed == 0 ? p.$2 : p.$2 + (rng.nextDouble() - 0.5) * 15.0,
            ),
        ];
        return BuiSmithChart<_RfSweepPoint>(
          data: BuiDataset<_RfSweepPoint>.list(pts),
          resistance: (_RfSweepPoint s) => s.resistance,
          reactance: (_RfSweepPoint s) => s.reactance,
          pointSize: 7.0,
        );
      },
    ),
  ];
}
