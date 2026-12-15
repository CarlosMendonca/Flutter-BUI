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
import 'package:flutter_bui/flutter_bui.dart';

import '../../core/core.dart';
import 'bui_candlestick_and_finance.dart';
import 'bui_histogram_chart.dart';
import 'bui_oscilloscope_and_eye.dart';
import 'bui_trend_and_time_series.dart';
import 'bui_trend_options.dart';
import 'trend_finance_docs.dart';

const double _kT0 = 1729000000000.0;
const double _kMinute = 60000.0;
const double _kHour = 60.0 * _kMinute;
const double _kDay = 86400000.0;

// ---------------------------------------------------------------------------
// Synthetic Seeded Data Generators (matching upstream gallery/*.rs + Shuffle)
// ---------------------------------------------------------------------------

class _DynoPull {
  const _DynoPull({
    required this.rpm,
    required this.torque,
    required this.power,
    required this.boost,
  });

  final double rpm;
  final double torque;
  final double power;
  final double boost;
}

List<_DynoPull> _buildDynoPulls(int seed) {
  final rng = BuiSeededRng(seed);
  final ampShift = seed == 0 ? 0.0 : rng.nextRange(-18.0, 18.0);
  final baseShift = seed == 0 ? 0.0 : rng.nextRange(-12.0, 12.0);
  return <_DynoPull>[
    for (var step = 0; step <= 24; step++)
      () {
        final rpm = step * 250.0 + 1000.0;
        final t = (rpm - 1000.0) / 6000.0;
        final wobble = seed == 0 ? 0.0 : rng.nextRange(-4.0, 4.0);
        final torque =
            (220.0 + baseShift) +
            (180.0 + ampShift) * math.sin(math.pi * math.pow(t, 0.8)) +
            wobble;
        return _DynoPull(
          rpm: rpm,
          torque: torque,
          power: torque * rpm / 7127.0,
          boost: math.min(
            1.35,
            t * 2.4 + (seed == 0 ? 0.0 : rng.nextRange(-0.05, 0.05)),
          ),
        );
      }(),
  ];
}

BuiDataFrame _buildMixFrame(int seed) {
  final rng = BuiSeededRng(seed + 101);
  double jit(double v) => seed == 0
      ? v
      : math.max(1.0, (v + rng.nextRange(-3.0, 3.0)).roundToDouble());
  return BuiDataFrame.fromColumns(<(String, List<double>)>[
    ('Distance', const <double>[0, 5, 10, 15, 20, 25, 30, 35, 40]),
    (
      'Cars',
      <double>[
        for (final v in const <double>[12, 18, 25, 31, 27, 22, 30, 36, 41])
          jit(v),
      ],
    ),
    (
      'Bikes',
      <double>[
        for (final v in const <double>[4, 6, 9, 7, 11, 14, 12, 9, 8]) jit(v),
      ],
    ),
    (
      'Walkers',
      <double>[
        for (final v in const <double>[2, 3, 5, 6, 5, 4, 6, 7, 5]) jit(v),
      ],
    ),
  ]);
}

BuiDataFrame _buildLatencyBandFrame(int seed) {
  final rng = BuiSeededRng(seed + 202);
  final k = seed == 0 ? 1.0 : rng.nextRange(0.85, 1.2);
  return BuiDataFrame.fromColumns(<(String, List<double>)>[
    ('Load', const <double>[10, 20, 30, 40, 50, 60, 70, 80, 90, 100]),
    (
      'p50',
      <double>[
        for (final v in const <double>[11, 12, 12, 14, 15, 18, 21, 25, 33, 41])
          v * k,
      ],
    ),
    (
      'min',
      <double>[
        for (final v in const <double>[6, 7, 7, 8, 9, 10, 11, 12, 14, 15])
          v * k,
      ],
    ),
    (
      'max',
      <double>[
        for (final v in const <double>[19, 24, 22, 29, 31, 38, 47, 58, 71, 96])
          v * k,
      ],
    ),
  ]);
}

BuiDataFrame _buildGappyFrame(int seed) {
  final rng = BuiSeededRng(seed + 303);
  const nan = double.nan;
  double s(double v) =>
      (!v.isFinite || seed == 0) ? v : v + rng.nextRange(-0.6, 0.6);
  return BuiDataFrame.fromColumns(<(String, List<double>)>[
    ('x', const <double>[0, 1, 2, 3, 4, 5, 6, 7, 8, 12, 13, 14]),
    (
      'Gaps',
      <double>[
        for (final v in const <double>[
          3,
          4,
          nan,
          6,
          5,
          nan,
          nan,
          7,
          8,
          6,
          7,
          9,
        ])
          s(v),
      ],
    ),
    (
      'Spanned',
      <double>[
        for (final v in const <double>[
          1,
          2,
          nan,
          3,
          2,
          nan,
          nan,
          4,
          3,
          2,
          3,
          4,
        ])
          s(v),
      ],
    ),
  ]);
}

const BuiThresholds _kTorqueLimits = BuiThresholds.absolute(<(double, Color)>[
  (double.negativeInfinity, Color(0xFF40A02B)),
  (300.0, Color(0xFFDF8E1D)),
  (380.0, Color(0xFFD20F39)),
]);

const BuiThresholds _kCpuLimits = BuiThresholds.absolute(<(double, Color)>[
  (double.negativeInfinity, Color(0xFF40A02B)),
  (60.0, Color(0xFFDF8E1D)),
  (75.0, Color(0xFFD20F39)),
]);

class _OhlcBar {
  const _OhlcBar({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
    required this.average,
  });

  final double time;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;
  final double average;
}

List<_OhlcBar> _buildCandleBars(
  int count,
  int baseSeed,
  int userSeed, {
  double drift = 0.02,
  double volatility = 0.055,
}) {
  final rng = BuiSeededRng(baseSeed * 10007 + userSeed * 7919);
  var price = 100.0;
  final out = <_OhlcBar>[];
  for (var i = 0; i < count; i++) {
    final open = price;
    final close = math.max(
      2.0,
      open * (1.0 + (rng.nextDouble() - 0.5 + drift) * volatility),
    );
    final high = math.max(open, close) * (1.0 + rng.nextDouble() * 0.018);
    final low = math.min(open, close) * (1.0 - rng.nextDouble() * 0.018);
    final volume =
        (2500.0 +
                rng.nextDouble() *
                    6500.0 *
                    (1.0 + (close - open).abs() / math.max(1.0, open) * 18.0))
            .roundToDouble();
    var sum = close;
    final takeCount = math.min(9, out.length);
    for (var k = 0; k < takeCount; k++) {
      sum += out[out.length - 1 - k].close;
    }
    final avg = sum / (takeCount + 1);
    out.add(
      _OhlcBar(
        time: _kT0 + i * _kDay,
        open: open,
        high: high,
        low: low,
        close: close,
        volume: volume,
        average: avg,
      ),
    );
    price = close;
  }
  return out;
}

class _TsMetric {
  const _TsMetric({
    required this.time,
    required this.cpu,
    required this.memory,
    required this.p50,
    required this.p99,
    required this.requests,
  });

  final double time;
  final double cpu;
  final double memory;
  final double p50;
  final double p99;
  final double requests;
}

List<_TsMetric> _buildTsMetrics(
  int count,
  double stepMs,
  int baseSeed,
  int userSeed,
) {
  final rng = BuiSeededRng(baseSeed * 10007 + userSeed * 6151);
  return <_TsMetric>[
    for (var i = 0; i < count; i++)
      () {
        final t = i.toDouble();
        final daily = math.sin((t * stepMs / (24.0 * _kHour)) * math.pi * 2.0);
        return _TsMetric(
          time: _kT0 + t * stepMs,
          cpu: 45.0 + 20.0 * daily + 10.0 * rng.nextDouble(),
          memory: 55.0 + t * 0.05 + 5.0 * rng.nextDouble(),
          p50: 80.0 + 15.0 * daily + 10.0 * rng.nextDouble(),
          p99: 240.0 + 60.0 * daily + 80.0 * rng.nextDouble(),
          requests: (900.0 + 400.0 * daily + 120.0 * rng.nextDouble())
              .roundToDouble(),
        );
      }(),
  ];
}

class _HistRequest {
  const _HistRequest({
    required this.getMs,
    required this.postMs,
    required this.sizeKb,
  });

  final double getMs;
  final double postMs;
  final double sizeKb;
}

List<_HistRequest> _buildHistRequests(int baseSeed, int userSeed) {
  final rng = BuiSeededRng(baseSeed * 10007 + userSeed * 4999);
  return <_HistRequest>[
    for (var i = 0; i < 800; i++)
      _HistRequest(
        getMs: math.max(0.0, 120.0 + 25.0 * rng.nextNormal()),
        postMs: math.max(0.0, 180.0 + 40.0 * rng.nextNormal()),
        sizeKb: (rng.nextDouble() * rng.nextDouble() * 64.0).floorToDouble(),
      ),
  ];
}

BuiDataFrame _buildScoresFrame(int userSeed) {
  final rng = BuiSeededRng(777 + userSeed * 3571);
  return BuiDataFrame.fromColumns(<(String, List<double>)>[
    (
      'math',
      <double>[
        for (var i = 0; i < 300; i++)
          (70.0 + 12.0 * rng.nextNormal()).clamp(0.0, 100.0),
      ],
    ),
    (
      'reading',
      <double>[
        for (var i = 0; i < 300; i++)
          (64.0 + 15.0 * rng.nextNormal()).clamp(0.0, 100.0),
      ],
    ),
  ]);
}

class _ScopeProbe {
  const _ScopeProbe({required this.time, required this.ch1, required this.ch2});

  final double time;
  final double ch1;
  final double ch2;
}

List<_ScopeProbe> _buildScopeCapture(
  double frequencyHz,
  int baseSeed,
  int userSeed,
) {
  final rng = BuiSeededRng(baseSeed * 997 + userSeed * 4099);
  final phaseShift = userSeed == 0 ? 0.0 : rng.nextRange(0.0, 0.35);
  return <_ScopeProbe>[
    for (var i = 0; i < 1200; i++)
      () {
        final t = i / 20000.0;
        final cyc = (frequencyHz * t + phaseShift) % 1.0;
        return _ScopeProbe(
          time: t,
          ch1:
              math.sin(math.pi * 2.0 * (frequencyHz * t + phaseShift)) * 2.0 +
              0.05 * rng.nextNormal(),
          ch2: cyc < 0.5 ? 1.0 : -1.0,
        );
      }(),
  ];
}

class _EyeSample {
  const _EyeSample({required this.time, required this.volts});

  final double time;
  final double volts;
}

List<_EyeSample> _buildEyeNrz({
  required int baseSeed,
  required int userSeed,
  required double rise,
  required double noiseLevel,
  required double jitterAmount,
  int symbolCount = 220,
  int samplesPerSymbol = 24,
}) {
  final rng = BuiSeededRng(baseSeed * 7919 + userSeed * 6553);
  final symbols = <double>[
    for (var i = 0; i < symbolCount; i++) rng.nextBool() ? 1.0 : 0.0,
  ];
  return _buildEyeWaveform(
    symbols: symbols,
    perSymbol: samplesPerSymbol,
    rise: rise,
    noiseLevel: noiseLevel,
    jitterAmount: jitterAmount,
    rng: rng,
  );
}

List<_EyeSample> _buildEyePam4(int baseSeed, int userSeed) {
  final rng = BuiSeededRng(baseSeed * 7919 + userSeed * 6553);
  final symbols = <double>[for (var i = 0; i < 220; i++) rng.nextInt(4) / 3.0];
  return _buildEyeWaveform(
    symbols: symbols,
    perSymbol: 24,
    rise: 0.25,
    noiseLevel: 0.015,
    jitterAmount: 0.4,
    rng: rng,
  );
}

List<_EyeSample> _buildEyeWaveform({
  required List<double> symbols,
  required int perSymbol,
  required double rise,
  required double noiseLevel,
  required double jitterAmount,
  required BuiSeededRng rng,
}) {
  var level = symbols.isNotEmpty ? symbols.first : 0.0;
  final out = <_EyeSample>[];
  for (var i = 0; i < symbols.length; i++) {
    final sym = symbols[i];
    final shift = (rng.nextDouble() - 0.5) * jitterAmount;
    for (var step = 0; step < perSymbol; step++) {
      final time = i + step / perSymbol;
      level += (sym - level) * rise;
      final wobble = rng.nextNormal() * noiseLevel;
      out.add(
        _EyeSample(time: time + shift / perSymbol, volts: level + wobble),
      );
    }
  }
  return out;
}

// ---------------------------------------------------------------------------
// Interactive Live / Zoom Wrapper Widgets for Gallery Examples
// ---------------------------------------------------------------------------

class _LiveTrendExample extends StatefulWidget {
  const _LiveTrendExample({required this.seed});
  final int seed;

  @override
  State<_LiveTrendExample> createState() => _LiveTrendExampleState();
}

class _LiveTrendExampleState extends State<_LiveTrendExample> {
  late final ValueNotifier<List<_DynoPull>> _notifier;

  @override
  void initState() {
    super.initState();
    _notifier = ValueNotifier<List<_DynoPull>>(_buildDynoPulls(widget.seed));
  }

  @override
  void didUpdateWidget(_LiveTrendExample oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seed != widget.seed) {
      _notifier.value = _buildDynoPulls(widget.seed);
    }
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: BuiButton(
            text: 'Add 5% torque',
            onPressed: () {
              _notifier.value = <_DynoPull>[
                for (final p in _notifier.value)
                  _DynoPull(
                    rpm: p.rpm,
                    torque: p.torque * 1.05,
                    power: p.power * 1.05,
                    boost: p.boost,
                  ),
              ];
            },
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: BuiTrend<_DynoPull>(
            data: BuiDataset<_DynoPull>.listenable(_notifier),
            x: (p) => p.rpm,
            lineWidth: 2.0,
            series: <BuiTrendSeriesSpec<_DynoPull>>[
              BuiTrendSeriesSpec<_DynoPull>(name: 'Torque', y: (p) => p.torque),
            ],
          ),
        ),
      ],
    );
  }
}

class _ZoomBannerExample extends StatefulWidget {
  const _ZoomBannerExample({
    required this.initialHint,
    required this.formatRange,
    required this.chartBuilder,
  });

  final String initialHint;
  final String Function(BuiSelectedRange range) formatRange;
  final Widget Function(ValueChanged<BuiSelectedRange> onSelect) chartBuilder;

  @override
  State<_ZoomBannerExample> createState() => _ZoomBannerExampleState();
}

class _ZoomBannerExampleState extends State<_ZoomBannerExample> {
  late String _status = widget.initialHint;

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          _status,
          style: BuiTypography.style(
            metrics: chartTheme.metrics,
            color: chartTheme.frame.mutedForeground,
            fontSizeOverride: 11.0 * chartTheme.metrics.scale,
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: widget.chartBuilder((BuiSelectedRange r) {
            setState(() => _status = widget.formatRange(r));
          }),
        ),
      ],
    );
  }
}

class _LiveTimeSeriesExample extends StatefulWidget {
  const _LiveTimeSeriesExample({required this.seed});
  final int seed;

  @override
  State<_LiveTimeSeriesExample> createState() => _LiveTimeSeriesExampleState();
}

class _LiveTimeSeriesExampleState extends State<_LiveTimeSeriesExample> {
  int _round = 1;
  late final ValueNotifier<List<_TsMetric>> _notifier;

  @override
  void initState() {
    super.initState();
    _notifier = ValueNotifier<List<_TsMetric>>(
      _buildTsMetrics(120, _kMinute, _round, widget.seed),
    );
  }

  @override
  void didUpdateWidget(_LiveTimeSeriesExample oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seed != widget.seed) {
      _notifier.value = _buildTsMetrics(120, _kMinute, _round, widget.seed);
    }
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: BuiButton(
            text: 'Load new data',
            onPressed: () {
              _round++;
              _notifier.value = _buildTsMetrics(
                120,
                _kMinute,
                _round,
                widget.seed,
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: BuiTimeSeries<_TsMetric>(
            data: BuiDataset<_TsMetric>.listenable(_notifier),
            x: (m) => m.time,
            tooltip: const BuiTooltipConfig.multi(),
            legend: BuiLegendConfig.table(
              calcs: BuiCalcSet.of(const <BuiCalc>[BuiCalc.mean, BuiCalc.max]),
            ),
            series: <BuiTrendSeriesSpec<_TsMetric>>[
              BuiTrendSeriesSpec<_TsMetric>(name: 'p50 ms', y: (m) => m.p50),
              BuiTrendSeriesSpec<_TsMetric>(name: 'p99 ms', y: (m) => m.p99),
            ],
          ),
        ),
      ],
    );
  }
}

class _LiveHistogramExample extends StatefulWidget {
  const _LiveHistogramExample({required this.seed});
  final int seed;

  @override
  State<_LiveHistogramExample> createState() => _LiveHistogramExampleState();
}

class _LiveHistogramExampleState extends State<_LiveHistogramExample> {
  int _round = 1;
  late final ValueNotifier<List<_HistRequest>> _notifier;

  @override
  void initState() {
    super.initState();
    _notifier = ValueNotifier<List<_HistRequest>>(
      _buildHistRequests(_round, widget.seed),
    );
  }

  @override
  void didUpdateWidget(_LiveHistogramExample oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seed != widget.seed) {
      _notifier.value = _buildHistRequests(_round, widget.seed);
    }
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: BuiButton(
            text: 'Take a new sample',
            onPressed: () {
              _round++;
              _notifier.value = _buildHistRequests(_round, widget.seed);
            },
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: BuiHistogramChart<_HistRequest>(
            data: BuiDataset<_HistRequest>.listenable(_notifier),
            series: <BuiHistogramSeriesSpec<_HistRequest>>[
              BuiHistogramSeriesSpec<_HistRequest>(
                name: 'GET ms',
                value: (r) => r.getMs,
              ),
              BuiHistogramSeriesSpec<_HistRequest>(
                name: 'POST ms',
                value: (r) => r.postMs,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Per-Chart Spec Builders (10 Charts · 118 Runnable Examples)
// ---------------------------------------------------------------------------

BuiChartSpec _buildTrendSpec() {
  return BuiChartSpec(
    order: 2,
    slug: 'trend',
    name: 'Trend',
    tag: 'Trend',
    dartClassName: 'BuiTrend',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb:
        'series against a numeric x that only goes up: speed, distance, load',
    upstreamSource: 'addons/bui-charts/src/trend/mod.rs',
    doc: BuiTrendFinanceDocs.trend,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'basic',
        title: 'Basic trend',
        description: 'Torque against engine speed: x must only go up.',
        codeSnippet: '''
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  series: [BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque)],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<_DynoPull>(
          data: BuiDataset<_DynoPull>.list(_buildDynoPulls(seed)),
          x: (p) => p.rpm,
          series: <BuiTrendSeriesSpec<_DynoPull>>[
            BuiTrendSeriesSpec<_DynoPull>(name: 'Torque', y: (p) => p.torque),
          ],
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'auto_fields',
        title: 'From a frame',
        description: 'No series: the first field is x, the rest are lines.',
        codeSnippet: 'BuiTrend<List<double>>(data: BuiDataset.frame(mixFrame))',
        builder: (_, {int seed = 0}) => BuiTrend<List<double>>(
          data: BuiDataset.frame(_buildMixFrame(seed)),
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'smooth_fill',
        title: 'Smooth with fill',
        description: 'Smooth interpolation and an opacity gradient fill.',
        codeSnippet: '''
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  interpolation: BuiTrendInterpolation.smooth,
  lineWidth: 2,
  fillOpacity: 0.4,
  gradient: BuiTrendGradientMode.opacity,
  series: [BuiTrendSeriesSpec(name: 'Power', y: (p) => p.power)],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<_DynoPull>(
          data: BuiDataset<_DynoPull>.list(_buildDynoPulls(seed)),
          x: (p) => p.rpm,
          interpolation: BuiTrendInterpolation.smooth,
          lineWidth: 2.0,
          fillOpacity: 0.4,
          gradient: BuiTrendGradientMode.opacity,
          series: <BuiTrendSeriesSpec<_DynoPull>>[
            BuiTrendSeriesSpec<_DynoPull>(name: 'Power', y: (p) => p.power),
          ],
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'steps',
        title: 'Steps',
        description: 'Step after and step before.',
        codeSnippet: '''
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  interpolation: BuiTrendInterpolation.stepAfter,
  lineWidth: 2,
  series: [
    BuiTrendSeriesSpec(name: 'Boost', y: (p) => p.boost),
    BuiTrendSeriesSpec(
      name: 'Boost (before)',
      y: (p) => p.boost - 0.2,
      interpolation: BuiTrendInterpolation.stepBefore,
      lineStyle: BuiLineStyle.dashedStyle,
    ),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<_DynoPull>(
          data: BuiDataset<_DynoPull>.list(_buildDynoPulls(seed)),
          x: (p) => p.rpm,
          interpolation: BuiTrendInterpolation.stepAfter,
          lineWidth: 2.0,
          series: <BuiTrendSeriesSpec<_DynoPull>>[
            BuiTrendSeriesSpec<_DynoPull>(name: 'Boost', y: (p) => p.boost),
            BuiTrendSeriesSpec<_DynoPull>(
              name: 'Boost (before)',
              y: (p) => p.boost - 0.2,
              interpolation: BuiTrendInterpolation.stepBefore,
              lineStyle: BuiLineStyle.dashedStyle,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'bars',
        title: 'Bars',
        description: 'Draw style bars, 80% of the column width.',
        codeSnippet: '''
BuiTrend<List<double>>(
  data: BuiDataset.frame(mixFrame),
  drawStyle: BuiTrendDrawStyle.bars,
  fillOpacity: 0.7,
  barWidthFactor: 0.8,
)''',
        builder: (_, {int seed = 0}) => BuiTrend<List<double>>(
          data: BuiDataset.frame(_buildMixFrame(seed)),
          drawStyle: BuiTrendDrawStyle.bars,
          fillOpacity: 0.7,
          barWidthFactor: 0.8,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'points',
        title: 'Points',
        description: 'Draw style points.',
        codeSnippet: '''
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  drawStyle: BuiTrendDrawStyle.points,
  pointSize: 8,
  series: [BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque)],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<_DynoPull>(
          data: BuiDataset<_DynoPull>.list(_buildDynoPulls(seed)),
          x: (p) => p.rpm,
          drawStyle: BuiTrendDrawStyle.points,
          pointSize: 8.0,
          series: <BuiTrendSeriesSpec<_DynoPull>>[
            BuiTrendSeriesSpec<_DynoPull>(name: 'Torque', y: (p) => p.torque),
          ],
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'stacked',
        title: 'Stacked',
        description: 'Normal stacking with filled areas.',
        codeSnippet: '''
BuiTrend<List<double>>(
  data: BuiDataset.frame(mixFrame),
  stacking: BuiTrendStacking.normalDefault,
  fillOpacity: 0.5,
  lineWidth: 1,
)''',
        builder: (_, {int seed = 0}) => BuiTrend<List<double>>(
          data: BuiDataset.frame(_buildMixFrame(seed)),
          stacking: BuiTrendStacking.normalDefault,
          fillOpacity: 0.5,
          lineWidth: 1.0,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'percent',
        title: 'Percent stacking',
        description:
            'Each series as a share of the total, with a multi tooltip.',
        codeSnippet: '''
BuiTrend<List<double>>(
  data: BuiDataset.frame(mixFrame),
  stacking: BuiTrendStacking.percentDefault,
  fillOpacity: 0.8,
  interpolation: BuiTrendInterpolation.smooth,
  tooltip: BuiTooltipConfig.multi(),
)''',
        builder: (_, {int seed = 0}) => BuiTrend<List<double>>(
          data: BuiDataset.frame(_buildMixFrame(seed)),
          stacking: BuiTrendStacking.percentDefault,
          fillOpacity: 0.8,
          interpolation: BuiTrendInterpolation.smooth,
          tooltip: const BuiTooltipConfig.multi(),
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'two_axes',
        title: 'Two axes',
        description: 'A second y axis on the right, coloured like its series.',
        codeSnippet: '''
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  xAxis: BuiAxisConfig(label: 'RPM'),
  yAxis: BuiAxisConfig(label: 'Nm'),
  lineWidth: 2,
  tooltip: BuiTooltipConfig.multi(),
  series: [
    BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque),
    BuiTrendSeriesSpec(
      name: 'Power',
      y: (p) => p.power,
      yAxis: BuiAxisConfig(label: 'hp', colorMode: BuiAxisColorMode.series),
    ),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<_DynoPull>(
          data: BuiDataset<_DynoPull>.list(_buildDynoPulls(seed)),
          x: (p) => p.rpm,
          xAxis: const BuiAxisConfig(label: 'RPM'),
          yAxis: const BuiAxisConfig(label: 'Nm'),
          lineWidth: 2.0,
          tooltip: const BuiTooltipConfig.multi(),
          series: <BuiTrendSeriesSpec<_DynoPull>>[
            BuiTrendSeriesSpec<_DynoPull>(name: 'Torque', y: (p) => p.torque),
            BuiTrendSeriesSpec<_DynoPull>(
              name: 'Power',
              y: (p) => p.power,
              yAxis: const BuiAxisConfig(
                label: 'hp',
                colorMode: BuiAxisColorMode.series,
              ),
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'threshold_lines',
        title: 'Thresholds',
        description: 'Dashed threshold lines over shaded threshold areas.',
        codeSnippet: '''
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  thresholds: torqueLimits,
  thresholdsStyle: BuiTrendThresholdsStyle.dashedAndArea,
  lineWidth: 2,
  series: [BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque)],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<_DynoPull>(
          data: BuiDataset<_DynoPull>.list(_buildDynoPulls(seed)),
          x: (p) => p.rpm,
          thresholds: _kTorqueLimits,
          thresholdsStyle: BuiTrendThresholdsStyle.dashedAndArea,
          lineWidth: 2.0,
          series: <BuiTrendSeriesSpec<_DynoPull>>[
            BuiTrendSeriesSpec<_DynoPull>(name: 'Torque', y: (p) => p.torque),
          ],
        ),
      ),
      BuiChartExample(
        index: 10,
        id: 'scheme_gradient',
        title: 'Colour by thresholds',
        description:
            'Gradient mode scheme: the line and fill change colour with the value.',
        codeSnippet: '''
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  thresholds: torqueLimits,
  gradient: BuiTrendGradientMode.scheme,
  fillOpacity: 0.3,
  lineWidth: 3,
  series: [BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque)],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<_DynoPull>(
          data: BuiDataset<_DynoPull>.list(_buildDynoPulls(seed)),
          x: (p) => p.rpm,
          thresholds: _kTorqueLimits,
          gradient: BuiTrendGradientMode.scheme,
          fillOpacity: 0.3,
          lineWidth: 3.0,
          series: <BuiTrendSeriesSpec<_DynoPull>>[
            BuiTrendSeriesSpec<_DynoPull>(name: 'Torque', y: (p) => p.torque),
          ],
        ),
      ),
      BuiChartExample(
        index: 11,
        id: 'hue_gradient',
        title: 'Hue gradient',
        description: 'Gradient mode hue.',
        codeSnippet: '''
BuiTrend<Pull>(
  data: BuiDataset.list(dyno),
  x: (p) => p.rpm,
  gradient: BuiTrendGradientMode.hue,
  fillOpacity: 0.6,
  lineWidth: 2,
  interpolation: BuiTrendInterpolation.smooth,
  series: [BuiTrendSeriesSpec(name: 'Power', y: (p) => p.power, color: Color(0xFF8839EF))],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<_DynoPull>(
          data: BuiDataset<_DynoPull>.list(_buildDynoPulls(seed)),
          x: (p) => p.rpm,
          gradient: BuiTrendGradientMode.hue,
          fillOpacity: 0.6,
          lineWidth: 2.0,
          interpolation: BuiTrendInterpolation.smooth,
          series: <BuiTrendSeriesSpec<_DynoPull>>[
            BuiTrendSeriesSpec<_DynoPull>(
              name: 'Power',
              y: (p) => p.power,
              color: const Color(0xFF8839EF),
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 12,
        id: 'nulls',
        title: 'Missing values',
        description: 'Gaps at missing values or wide x jumps, or spanned.',
        codeSnippet: '''
BuiTrend<List<double>>(
  data: BuiDataset.frame(gappyFrame),
  lineWidth: 2,
  insertNulls: 3.0,
  series: [
    BuiTrendFieldSpec(name: 'Gaps', y: (r) => r[1]),
    BuiTrendFieldSpec(
      name: 'Spanned',
      y: (r) => r[2],
      spanNulls: BuiTrendNullSpan.always(),
    ),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<List<double>>(
          data: BuiDataset.frame(_buildGappyFrame(seed)),
          lineWidth: 2.0,
          insertNulls: 3.0,
          series: <BuiTrendSeriesSpec<List<double>>>[
            BuiTrendFieldSpec<List<double>>(name: 'Gaps', y: (r) => r[1]),
            BuiTrendFieldSpec<List<double>>(
              name: 'Spanned',
              y: (r) => r[2],
              spanNulls: const BuiTrendNullSpan.always(),
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 13,
        id: 'band',
        title: 'Min / max band',
        description: 'Fill below to: a band between two series.',
        codeSnippet: '''
BuiTrend<List<double>>(
  data: BuiDataset.frame(latencyFrame),
  tooltip: BuiTooltipConfig.multi(sort: BuiSortOrder.descending),
  series: [
    BuiTrendSeriesSpec(name: 'max', y: (r) => r[3], lineWidth: 0, fillBelowTo: 'min'),
    BuiTrendSeriesSpec(name: 'p50', y: (r) => r[1], lineWidth: 2),
    BuiTrendSeriesSpec(name: 'min', y: (r) => r[2], lineWidth: 0),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<List<double>>(
          data: BuiDataset.frame(_buildLatencyBandFrame(seed)),
          tooltip: const BuiTooltipConfig.multi(sort: BuiSortOrder.descending),
          series: <BuiTrendSeriesSpec<List<double>>>[
            BuiTrendSeriesSpec<List<double>>(
              name: 'max',
              y: (r) => r[3],
              lineWidth: 0.0,
              fillBelowTo: 'min',
            ),
            BuiTrendSeriesSpec<List<double>>(
              name: 'p50',
              y: (r) => r[1],
              lineWidth: 2.0,
            ),
            BuiTrendSeriesSpec<List<double>>(
              name: 'min',
              y: (r) => r[2],
              lineWidth: 0.0,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 14,
        id: 'mirrored',
        title: 'Negative Y and constant',
        description: 'One series flipped below zero, one drawn as a constant.',
        codeSnippet: '''
BuiTrend<List<double>>(
  data: BuiDataset.frame(mixFrame),
  fillOpacity: 0.3,
  series: [
    BuiTrendFieldSpec(name: 'Cars', y: (r) => r[1]),
    BuiTrendFieldSpec(name: 'Bikes (down)', y: (r) => r[2], transform: BuiTrendValueTransform.negativeY),
    BuiTrendFieldSpec(name: 'Average', y: (_) => 24, transform: BuiTrendValueTransform.constant, lineStyle: BuiLineStyle.dottedStyle, lineWidth: 2, fillOpacity: 0),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<List<double>>(
          data: BuiDataset.frame(_buildMixFrame(seed)),
          fillOpacity: 0.3,
          series: <BuiTrendSeriesSpec<List<double>>>[
            BuiTrendFieldSpec<List<double>>(name: 'Cars', y: (r) => r[1]),
            BuiTrendFieldSpec<List<double>>(
              name: 'Bikes (down)',
              y: (r) => r[2],
              transform: BuiTrendValueTransform.negativeY,
            ),
            BuiTrendFieldSpec<List<double>>(
              name: 'Average',
              y: (_) => 24.0,
              transform: BuiTrendValueTransform.constant,
              lineStyle: BuiLineStyle.dottedStyle,
              lineWidth: 2.0,
              fillOpacity: 0.0,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 15,
        id: 'legend_table',
        title: 'Legend table and values',
        description: 'Calcs in a table legend, values above every point.',
        codeSnippet: '''
BuiTrend<List<double>>(
  data: BuiDataset.frame(mixFrame),
  showPoints: BuiPointsMode.always,
  showValues: true,
  legend: BuiLegendConfig.table(
    placement: BuiLegendPlacement.right,
    calcs: BuiCalcSet.of([BuiCalc.min, BuiCalc.mean, BuiCalc.max]),
  ),
  tooltip: BuiTooltipConfig.multi(hideZeros: true),
)''',
        builder: (_, {int seed = 0}) => BuiTrend<List<double>>(
          data: BuiDataset.frame(_buildMixFrame(seed)),
          showPoints: BuiPointsMode.always,
          showValues: true,
          legend: BuiLegendConfig.table(
            placement: BuiLegendPlacement.right,
            calcs: BuiCalcSet.of(const <BuiCalc>[
              BuiCalc.min,
              BuiCalc.mean,
              BuiCalc.max,
            ]),
          ),
          tooltip: const BuiTooltipConfig.multi(hideZeros: true),
        ),
      ),
      BuiChartExample(
        index: 16,
        id: 'live',
        title: 'Live data',
        description: 'A signal as data: the chart redraws when it changes.',
        codeSnippet: '''
BuiTrend<Pull>(
  data: BuiDataset.listenable(torqueNotifier),
  x: (p) => p.rpm,
  lineWidth: 2,
  series: [BuiTrendSeriesSpec(name: 'Torque', y: (p) => p.torque)],
)''',
        builder: (_, {int seed = 0}) => _LiveTrendExample(seed: seed),
      ),
      BuiChartExample(
        index: 17,
        id: 'unsorted',
        title: 'Unsorted x',
        description: 'What you see when x is not in ascending order.',
        defaultHeight: 160.0,
        codeSnippet: '''
BuiTrend<(double, double)>(
  data: BuiDataset.list([(3, 1), (1, 2), (2, 3)]),
  x: (p) => p.\$1,
  series: [BuiTrendSeriesSpec(y: (p) => p.\$2)],
)''',
        builder: (_, {int seed = 0}) => BuiTrend<(double, double)>(
          data: BuiDataset<(double, double)>.list(const <(double, double)>[
            (3.0, 1.0),
            (1.0, 2.0),
            (2.0, 3.0),
          ]),
          x: (p) => p.$1,
          series: <BuiTrendSeriesSpec<(double, double)>>[
            BuiTrendSeriesSpec<(double, double)>(y: (p) => p.$2),
          ],
        ),
      ),
    ],
  );
}

BuiChartSpec _buildCandlestickSpec() {
  return BuiChartSpec(
    order: 3,
    slug: 'candlestick',
    name: 'Candlestick',
    tag: 'Candlestick',
    dartClassName: 'BuiCandlestick',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb: 'open, high, low and close per period, with volume',
    upstreamSource: 'addons/bui-charts/src/candlestick/mod.rs',
    doc: BuiTrendFinanceDocs.candlestick,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'with_volume',
        title: 'Candles and volume',
        description: 'Daily candles with volume bars along the bottom.',
        codeSnippet: '''
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
)''',
        builder: (_, {int seed = 0}) => BuiCandlestick<_OhlcBar>(
          data: BuiDataset<_OhlcBar>.list(_buildCandleBars(60, 1, seed)),
          x: (b) => b.time,
          open: (b) => b.open,
          high: (b) => b.high,
          low: (b) => b.low,
          close: (b) => b.close,
          volume: (b) => b.volume,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'candles_only',
        title: 'Candles',
        description: 'mode Candles: no volume.',
        codeSnippet: '''
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  mode: BuiCandleMode.candles,
)''',
        builder: (_, {int seed = 0}) => BuiCandlestick<_OhlcBar>(
          data: BuiDataset<_OhlcBar>.list(_buildCandleBars(60, 2, seed)),
          x: (b) => b.time,
          open: (b) => b.open,
          high: (b) => b.high,
          low: (b) => b.low,
          close: (b) => b.close,
          volume: (b) => b.volume,
          mode: BuiCandleMode.candles,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'volume_only',
        title: 'Volume',
        description:
            'mode Volume: only the volume bars, coloured by direction.',
        codeSnippet: '''
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  close: (b) => b.close,
  volume: (b) => b.volume,
  mode: BuiCandleMode.volume,
)''',
        builder: (_, {int seed = 0}) => BuiCandlestick<_OhlcBar>(
          data: BuiDataset<_OhlcBar>.list(_buildCandleBars(60, 3, seed)),
          x: (b) => b.time,
          open: (b) => b.open,
          close: (b) => b.close,
          volume: (b) => b.volume,
          mode: BuiCandleMode.volume,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'ohlc_bars',
        title: 'OHLC bars',
        description: 'candle_style OhlcBars: ticks for open and close.',
        codeSnippet: '''
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  candleStyle: BuiCandleStyle.ohlcBars,
  mode: BuiCandleMode.candles,
)''',
        builder: (_, {int seed = 0}) => BuiCandlestick<_OhlcBar>(
          data: BuiDataset<_OhlcBar>.list(_buildCandleBars(40, 4, seed)),
          x: (b) => b.time,
          open: (b) => b.open,
          high: (b) => b.high,
          low: (b) => b.low,
          close: (b) => b.close,
          candleStyle: BuiCandleStyle.ohlcBars,
          mode: BuiCandleMode.candles,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'close_close',
        title: 'Close to close',
        description:
            'Coloured against the previous close; rising candles are hollow.',
        codeSnippet: '''
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  colorStrategy: BuiCandleColorStrategy.closeClose,
)''',
        builder: (_, {int seed = 0}) => BuiCandlestick<_OhlcBar>(
          data: BuiDataset<_OhlcBar>.list(_buildCandleBars(40, 5, seed)),
          x: (b) => b.time,
          open: (b) => b.open,
          high: (b) => b.high,
          low: (b) => b.low,
          close: (b) => b.close,
          volume: (b) => b.volume,
          colorStrategy: BuiCandleColorStrategy.closeClose,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'custom_colors',
        title: 'Custom colours',
        description: 'Blue for up, orange for down.',
        codeSnippet: '''
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  up: Color(0xFF1E66F5),
  down: Color(0xFFFE640B),
)''',
        builder: (_, {int seed = 0}) => BuiCandlestick<_OhlcBar>(
          data: BuiDataset<_OhlcBar>.list(_buildCandleBars(60, 6, seed)),
          x: (b) => b.time,
          open: (b) => b.open,
          high: (b) => b.high,
          low: (b) => b.low,
          close: (b) => b.close,
          volume: (b) => b.volume,
          up: const Color(0xFF1E66F5),
          down: const Color(0xFFFE640B),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'moving_average',
        title: 'Moving average',
        description: 'A TrendSeries overlay on the candles.',
        codeSnippet: '''
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  mode: BuiCandleMode.candles,
  overlays: [
    BuiTrendSeriesSpec(
      name: 'SMA 10',
      y: (b) => b.average,
      color: Color(0xFF8839EF),
      lineWidth: 2,
      interpolation: BuiTrendInterpolation.smooth,
    ),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiCandlestick<_OhlcBar>(
          data: BuiDataset<_OhlcBar>.list(_buildCandleBars(60, 7, seed)),
          x: (b) => b.time,
          open: (b) => b.open,
          high: (b) => b.high,
          low: (b) => b.low,
          close: (b) => b.close,
          mode: BuiCandleMode.candles,
          overlays: <BuiTrendSeriesSpec<_OhlcBar>>[
            BuiTrendSeriesSpec<_OhlcBar>(
              name: 'SMA 10',
              y: (b) => b.average,
              color: const Color(0xFF8839EF),
              lineWidth: 2.0,
              interpolation: BuiTrendInterpolation.smooth,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'from_frame',
        title: 'From a frame',
        description:
            'Fields named open, high, low, close and volume are found by name.',
        codeSnippet:
            'BuiCandlestick<List<double>>(data: BuiDataset.frame(ohlcvFrame))',
        builder: (_, {int seed = 0}) {
          final bars = _buildCandleBars(40, 8, seed);
          final frame = BuiDataFrame(
            names: const <String>[
              'time',
              'open',
              'high',
              'low',
              'close',
              'volume',
            ],
            rows: <List<double>>[
              for (final b in bars)
                <double>[b.time, b.open, b.high, b.low, b.close, b.volume],
            ],
          );
          return BuiCandlestick<List<double>>(data: BuiDataset.frame(frame));
        },
      ),
      BuiChartExample(
        index: 8,
        id: 'all_fields',
        title: 'All fields',
        description: 'include_all_fields draws the extra sma field as a line.',
        codeSnippet: '''
BuiCandlestick<List<double>>(
  data: BuiDataset.frame(wideFrame),
  includeAllFields: true,
)''',
        builder: (_, {int seed = 0}) {
          final bars = _buildCandleBars(40, 9, seed);
          final frame = BuiDataFrame(
            names: const <String>['time', 'o', 'h', 'l', 'c', 'v', 'sma'],
            rows: <List<double>>[
              for (final b in bars)
                <double>[
                  b.time,
                  b.open,
                  b.high,
                  b.low,
                  b.close,
                  b.volume,
                  b.average,
                ],
            ],
          );
          return BuiCandlestick<List<double>>(
            data: BuiDataset.frame(frame),
            includeAllFields: true,
          );
        },
      ),
      BuiChartExample(
        index: 9,
        id: 'earnings',
        title: 'Annotations',
        description: 'An earnings marker and a highlighted period.',
        codeSnippet: '''
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  annotations: [
    BuiTrendAnnotation.at(t0 + 20 * day, 'Q3 earnings', text: 'Beat estimates by 4%'),
    BuiTrendAnnotation.region(t0 + 38 * day, t0 + 44 * day, 'Lock-up expiry', color: Color(0xFFDF8E1D)),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiCandlestick<_OhlcBar>(
          data: BuiDataset<_OhlcBar>.list(_buildCandleBars(60, 10, seed)),
          x: (b) => b.time,
          open: (b) => b.open,
          high: (b) => b.high,
          low: (b) => b.low,
          close: (b) => b.close,
          volume: (b) => b.volume,
          annotations: const <BuiTrendAnnotation>[
            BuiTrendAnnotation.at(
              _kT0 + 20.0 * _kDay,
              'Q3 earnings',
              text: 'Beat estimates by 4%',
            ),
            BuiTrendAnnotation.region(
              _kT0 + 38.0 * _kDay,
              _kT0 + 44.0 * _kDay,
              'Lock-up expiry',
              color: Color(0xFFDF8E1D),
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 10,
        id: 'close_only',
        title: 'Close only',
        description: 'Without open, each candle opens at the previous close.',
        codeSnippet: '''
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  close: (b) => b.close,
  mode: BuiCandleMode.candles,
)''',
        builder: (_, {int seed = 0}) => BuiCandlestick<_OhlcBar>(
          data: BuiDataset<_OhlcBar>.list(_buildCandleBars(60, 11, seed)),
          x: (b) => b.time,
          close: (b) => b.close,
          mode: BuiCandleMode.candles,
        ),
      ),
      BuiChartExample(
        index: 11,
        id: 'zoom',
        title: 'Drag to zoom',
        description: 'Drag across the chart; on_select reports the range.',
        codeSnippet: '''
BuiCandlestick<Bar>(
  data: BuiDataset.list(bars120),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  onSelect: (range) => debugPrint('Zoomed: \${range.x}'),
)''',
        builder: (_, {int seed = 0}) => _ZoomBannerExample(
          initialHint:
              'Drag across the chart to zoom. Double-click to zoom out.',
          formatRange: (r) =>
              'Zoomed to ${((r.x.$2 - r.x.$1) / _kDay).round()} days',
          chartBuilder: (onSelect) => BuiCandlestick<_OhlcBar>(
            data: BuiDataset<_OhlcBar>.list(_buildCandleBars(120, 12, seed)),
            x: (b) => b.time,
            open: (b) => b.open,
            high: (b) => b.high,
            low: (b) => b.low,
            close: (b) => b.close,
            volume: (b) => b.volume,
            onSelect: onSelect,
          ),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildTimeSeriesSpec() {
  return BuiChartSpec(
    order: 8,
    slug: 'time-series',
    name: 'Time Series',
    tag: 'TimeSeries',
    dartClassName: 'BuiTimeSeries',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'values over time, with annotations, exemplars and time compare',
    upstreamSource: 'addons/bui-charts/src/trend/mod.rs',
    doc: BuiTrendFinanceDocs.timeSeries,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'basic',
        title: 'Basic',
        description: 'Two series on a UTC time axis.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  series: [
    BuiTrendSeriesSpec(name: 'CPU %', y: (m) => m.cpu),
    BuiTrendSeriesSpec(name: 'Memory %', y: (m) => m.memory),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiTimeSeries<_TsMetric>(
          data: BuiDataset<_TsMetric>.list(
            _buildTsMetrics(120, _kMinute, 1, seed),
          ),
          x: (m) => m.time,
          series: <BuiTrendSeriesSpec<_TsMetric>>[
            BuiTrendSeriesSpec<_TsMetric>(name: 'CPU %', y: (m) => m.cpu),
            BuiTrendSeriesSpec<_TsMetric>(name: 'Memory %', y: (m) => m.memory),
          ],
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'deploys',
        title: 'Annotations',
        description:
            'Deploy markers and an incident region; hover the markers at the bottom.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  annotations: [
    BuiTrendAnnotation.at(t0 + 20 * minute, 'Deploy v1.4.2', text: 'Rolled out to 100% of pods'),
    BuiTrendAnnotation.region(t0 + 55 * minute, t0 + 75 * minute, 'Incident #218', text: 'Elevated latency on checkout', color: Color(0xFFD20F39)),
    BuiTrendAnnotation.at(t0 + 95 * minute, 'Deploy v1.4.3'),
  ],
  series: [BuiTrendSeriesSpec(name: 'p99 ms', y: (m) => m.p99)],
)''',
        builder: (_, {int seed = 0}) => BuiTimeSeries<_TsMetric>(
          data: BuiDataset<_TsMetric>.list(
            _buildTsMetrics(120, _kMinute, 2, seed),
          ),
          x: (m) => m.time,
          annotations: const <BuiTrendAnnotation>[
            BuiTrendAnnotation.at(
              _kT0 + 20.0 * _kMinute,
              'Deploy v1.4.2',
              text: 'Rolled out to 100% of pods',
            ),
            BuiTrendAnnotation.region(
              _kT0 + 55.0 * _kMinute,
              _kT0 + 75.0 * _kMinute,
              'Incident #218',
              text: 'Elevated latency on checkout',
              color: Color(0xFFD20F39),
            ),
            BuiTrendAnnotation.at(_kT0 + 95.0 * _kMinute, 'Deploy v1.4.3'),
          ],
          series: <BuiTrendSeriesSpec<_TsMetric>>[
            BuiTrendSeriesSpec<_TsMetric>(name: 'p99 ms', y: (m) => m.p99),
          ],
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'exemplars',
        title: 'Exemplars',
        description:
            'Individual slow requests as diamonds over the percentiles.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  exemplars: slowExemplars,
  series: [
    BuiTrendSeriesSpec(name: 'p50 ms', y: (m) => m.p50),
    BuiTrendSeriesSpec(name: 'p99 ms', y: (m) => m.p99),
  ],
)''',
        builder: (_, {int seed = 0}) {
          final rng = BuiSeededRng(50 + seed * 997);
          final slow = <(double, double)>[
            for (var i = 0; i < 12; i++)
              (
                _kT0 + (rng.nextDouble() * 119.0).floorToDouble() * _kMinute,
                300.0 + rng.nextDouble() * 200.0,
              ),
          ];
          return BuiTimeSeries<_TsMetric>(
            data: BuiDataset<_TsMetric>.list(
              _buildTsMetrics(120, _kMinute, 3, seed),
            ),
            x: (m) => m.time,
            exemplars: slow,
            series: <BuiTrendSeriesSpec<_TsMetric>>[
              BuiTrendSeriesSpec<_TsMetric>(name: 'p50 ms', y: (m) => m.p50),
              BuiTrendSeriesSpec<_TsMetric>(name: 'p99 ms', y: (m) => m.p99),
            ],
          );
        },
      ),
      BuiChartExample(
        index: 3,
        id: 'zoom',
        title: 'Drag to zoom',
        description: 'Drag across the time axis; double-click to zoom out.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics240),
  x: (m) => m.time,
  onSelect: (range) => debugPrint('Zoomed: \${range.x}'),
  series: [BuiTrendSeriesSpec(name: 'requests/min', y: (m) => m.requests)],
)''',
        builder: (_, {int seed = 0}) => _ZoomBannerExample(
          initialHint:
              'Drag across the chart to zoom. Double-click to zoom out.',
          formatRange: (r) =>
              'Zoomed to ${((r.x.$2 - r.x.$1) / _kMinute).round()} minutes',
          chartBuilder: (onSelect) => BuiTimeSeries<_TsMetric>(
            data: BuiDataset<_TsMetric>.list(
              _buildTsMetrics(240, _kMinute, 4, seed),
            ),
            x: (m) => m.time,
            onSelect: onSelect,
            series: <BuiTrendSeriesSpec<_TsMetric>>[
              BuiTrendSeriesSpec<_TsMetric>(
                name: 'requests/min',
                y: (m) => m.requests,
              ),
            ],
          ),
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'compare',
        title: 'Time compare',
        description: 'Each series again, shifted by one day, dashed.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(hourlyMetrics),
  x: (m) => m.time,
  timeCompare: 24 * BuiChartTime.hour,
  series: [BuiTrendSeriesSpec(name: 'requests/min', y: (m) => m.requests)],
)''',
        builder: (_, {int seed = 0}) => BuiTimeSeries<_TsMetric>(
          data: BuiDataset<_TsMetric>.list(
            _buildTsMetrics(96, _kHour, 5, seed),
          ),
          x: (m) => m.time,
          timeCompare: 24.0 * _kHour,
          series: <BuiTrendSeriesSpec<_TsMetric>>[
            BuiTrendSeriesSpec<_TsMetric>(
              name: 'requests/min',
              y: (m) => m.requests,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'timezones',
        title: 'Several timezones',
        description: 'One time axis per timezone: UTC, UTC+5:30 and UTC−5.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  timezones: [0, 330, -300],
  series: [BuiTrendSeriesSpec(name: 'CPU %', y: (m) => m.cpu)],
)''',
        builder: (_, {int seed = 0}) => BuiTimeSeries<_TsMetric>(
          data: BuiDataset<_TsMetric>.list(
            _buildTsMetrics(48, 30.0 * _kMinute, 6, seed),
          ),
          x: (m) => m.time,
          timezones: const <int>[0, 330, -300],
          series: <BuiTrendSeriesSpec<_TsMetric>>[
            BuiTrendSeriesSpec<_TsMetric>(name: 'CPU %', y: (m) => m.cpu),
          ],
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'vertical',
        title: 'Vertical',
        description: 'orientation Vertical: time runs down the chart.',
        defaultHeight: 340.0,
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  orientation: BuiTrendOrientation.vertical,
  fillOpacity: 0.15,
  series: [
    BuiTrendSeriesSpec(name: 'p50 ms', y: (m) => m.p50),
    BuiTrendSeriesSpec(name: 'p99 ms', y: (m) => m.p99),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiTimeSeries<_TsMetric>(
          data: BuiDataset<_TsMetric>.list(
            _buildTsMetrics(60, _kMinute, 7, seed),
          ),
          x: (m) => m.time,
          orientation: BuiTrendOrientation.vertical,
          fillOpacity: 0.15,
          series: <BuiTrendSeriesSpec<_TsMetric>>[
            BuiTrendSeriesSpec<_TsMetric>(name: 'p50 ms', y: (m) => m.p50),
            BuiTrendSeriesSpec<_TsMetric>(name: 'p99 ms', y: (m) => m.p99),
          ],
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'stacked',
        title: 'Stacked areas',
        description: 'Two series stacked with a filled area.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  stacking: BuiTrendStacking.normalDefault,
  fillOpacity: 0.6,
  lineWidth: 1,
  series: [
    BuiTrendSeriesSpec(name: 'CPU %', y: (m) => m.cpu),
    BuiTrendSeriesSpec(name: 'Memory %', y: (m) => m.memory),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiTimeSeries<_TsMetric>(
          data: BuiDataset<_TsMetric>.list(
            _buildTsMetrics(120, _kMinute, 8, seed),
          ),
          x: (m) => m.time,
          stacking: BuiTrendStacking.normalDefault,
          fillOpacity: 0.6,
          lineWidth: 1.0,
          series: <BuiTrendSeriesSpec<_TsMetric>>[
            BuiTrendSeriesSpec<_TsMetric>(name: 'CPU %', y: (m) => m.cpu),
            BuiTrendSeriesSpec<_TsMetric>(name: 'Memory %', y: (m) => m.memory),
          ],
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'bars',
        title: 'Bars',
        description: 'draw_style Bars on half-hour buckets.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  drawStyle: BuiTrendDrawStyle.bars,
  fillOpacity: 0.8,
  series: [BuiTrendSeriesSpec(name: 'requests/min', y: (m) => m.requests)],
)''',
        builder: (_, {int seed = 0}) => BuiTimeSeries<_TsMetric>(
          data: BuiDataset<_TsMetric>.list(
            _buildTsMetrics(48, 30.0 * _kMinute, 9, seed),
          ),
          x: (m) => m.time,
          drawStyle: BuiTrendDrawStyle.bars,
          fillOpacity: 0.8,
          series: <BuiTrendSeriesSpec<_TsMetric>>[
            BuiTrendSeriesSpec<_TsMetric>(
              name: 'requests/min',
              y: (m) => m.requests,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'threshold_lines',
        title: 'Thresholds',
        description: 'Dashed threshold lines and shaded threshold areas.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  thresholds: cpuLimits,
  thresholdsStyle: BuiTrendThresholdsStyle.dashedAndArea,
  series: [BuiTrendSeriesSpec(name: 'CPU %', y: (m) => m.cpu)],
)''',
        builder: (_, {int seed = 0}) => BuiTimeSeries<_TsMetric>(
          data: BuiDataset<_TsMetric>.list(
            _buildTsMetrics(120, _kMinute, 10, seed),
          ),
          x: (m) => m.time,
          thresholds: _kCpuLimits,
          thresholdsStyle: BuiTrendThresholdsStyle.dashedAndArea,
          series: <BuiTrendSeriesSpec<_TsMetric>>[
            BuiTrendSeriesSpec<_TsMetric>(name: 'CPU %', y: (m) => m.cpu),
          ],
        ),
      ),
      BuiChartExample(
        index: 10,
        id: 'gradient',
        title: 'Scheme gradient',
        description: 'A smooth line shaded on a colour scheme.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  gradient: BuiTrendGradientMode.scheme,
  scheme: BuiChartColorRamp.builtin(BuiChartScheme.greenYellowRed),
  fillOpacity: 0.4,
  interpolation: BuiTrendInterpolation.smooth,
  lineWidth: 2,
  series: [BuiTrendSeriesSpec(name: 'CPU %', y: (m) => m.cpu)],
)''',
        builder: (_, {int seed = 0}) => BuiTimeSeries<_TsMetric>(
          data: BuiDataset<_TsMetric>.list(
            _buildTsMetrics(120, _kMinute, 11, seed),
          ),
          x: (m) => m.time,
          gradient: BuiTrendGradientMode.scheme,
          scheme: const BuiChartColorRamp.builtin(
            BuiChartScheme.greenYellowRed,
          ),
          fillOpacity: 0.4,
          interpolation: BuiTrendInterpolation.smooth,
          lineWidth: 2.0,
          series: <BuiTrendSeriesSpec<_TsMetric>>[
            BuiTrendSeriesSpec<_TsMetric>(name: 'CPU %', y: (m) => m.cpu),
          ],
        ),
      ),
      BuiChartExample(
        index: 11,
        id: 'two_axes',
        title: 'Two axes',
        description: 'Latency on the left, request bars on the right.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(metrics),
  x: (m) => m.time,
  series: [
    BuiTrendSeriesSpec(name: 'p99 ms', y: (m) => m.p99, yAxis: BuiAxisConfig(label: 'ms')),
    BuiTrendSeriesSpec(
      name: 'requests/min',
      y: (m) => m.requests,
      yAxis: BuiAxisConfig(label: 'req', placement: BuiAxisPlacement.right),
      drawStyle: BuiTrendDrawStyle.bars,
      fillOpacity: 0.3,
    ),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiTimeSeries<_TsMetric>(
          data: BuiDataset<_TsMetric>.list(
            _buildTsMetrics(120, _kMinute, 12, seed),
          ),
          x: (m) => m.time,
          series: <BuiTrendSeriesSpec<_TsMetric>>[
            BuiTrendSeriesSpec<_TsMetric>(
              name: 'p99 ms',
              y: (m) => m.p99,
              yAxis: const BuiAxisConfig(label: 'ms'),
            ),
            BuiTrendSeriesSpec<_TsMetric>(
              name: 'requests/min',
              y: (m) => m.requests,
              yAxis: const BuiAxisConfig(
                label: 'req',
                placement: BuiAxisPlacement.right,
              ),
              drawStyle: BuiTrendDrawStyle.bars,
              fillOpacity: 0.3,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 12,
        id: 'nulls',
        title: 'Missing values',
        description: 'A gap, and the same gap spanned.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.list(gappyMetrics),
  x: (m) => m.time,
  series: [
    BuiTrendFieldSpec(name: 'gap', y: (m) => m.cpu),
    BuiTrendFieldSpec(
      name: 'spanned',
      y: (m) => m.cpu + 30,
      spanNulls: BuiTrendNullSpan.always(),
      lineStyle: BuiLineStyle.dashedStyle,
    ),
  ],
)''',
        builder: (_, {int seed = 0}) {
          final raw = _buildTsMetrics(120, _kMinute, 13, seed);
          final gappy = <_TsMetric>[
            for (final m in raw)
              () {
                final mins = (m.time - _kT0) / _kMinute;
                return (mins >= 40.0 && mins < 60.0)
                    ? _TsMetric(
                        time: m.time,
                        cpu: double.nan,
                        memory: m.memory,
                        p50: m.p50,
                        p99: m.p99,
                        requests: m.requests,
                      )
                    : m;
              }(),
          ];
          return BuiTimeSeries<_TsMetric>(
            data: BuiDataset<_TsMetric>.list(gappy),
            x: (m) => m.time,
            series: <BuiTrendSeriesSpec<_TsMetric>>[
              BuiTrendFieldSpec<_TsMetric>(name: 'gap', y: (m) => m.cpu),
              BuiTrendFieldSpec<_TsMetric>(
                name: 'spanned',
                y: (m) => m.cpu + 30.0,
                spanNulls: const BuiTrendNullSpan.always(),
                lineStyle: BuiLineStyle.dashedStyle,
              ),
            ],
          );
        },
      ),
      BuiChartExample(
        index: 13,
        id: 'live',
        title: 'Live data',
        description: 'A signal as data, a multi tooltip and a table legend.',
        codeSnippet: '''
BuiTimeSeries<Metric>(
  data: BuiDataset.listenable(metricsNotifier),
  x: (m) => m.time,
  tooltip: BuiTooltipConfig.multi(),
  legend: BuiLegendConfig.table(calcs: BuiCalcSet.of([BuiCalc.mean, BuiCalc.max])),
  series: [
    BuiTrendSeriesSpec(name: 'p50 ms', y: (m) => m.p50),
    BuiTrendSeriesSpec(name: 'p99 ms', y: (m) => m.p99),
  ],
)''',
        builder: (_, {int seed = 0}) => _LiveTimeSeriesExample(seed: seed),
      ),
    ],
  );
}

BuiChartSpec _buildHistogramSpec() {
  return BuiChartSpec(
    order: 9,
    slug: 'histogram',
    name: 'Histogram',
    tag: 'Histogram',
    dartClassName: 'BuiHistogramChart',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'how values are spread: counts per bucket',
    upstreamSource: 'addons/bui-charts/src/histogram/mod.rs',
    doc: BuiTrendFinanceDocs.histogram,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'latency',
        title: 'Latency',
        description: '800 request times, 30 buckets sized automatically.',
        codeSnippet: '''
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  series: [BuiHistogramSeriesSpec(name: 'GET ms', value: (r) => r.getMs)],
)''',
        builder: (_, {int seed = 0}) => BuiHistogramChart<_HistRequest>(
          data: BuiDataset<_HistRequest>.list(_buildHistRequests(1, seed)),
          series: <BuiHistogramSeriesSpec<_HistRequest>>[
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'GET ms',
              value: (r) => r.getMs,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'overlaid',
        title: 'Two series',
        description:
            'GET and POST bucketed together and drawn over each other.',
        codeSnippet: '''
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  fillOpacity: 0.4,
  series: [
    BuiHistogramSeriesSpec(name: 'GET', value: (r) => r.getMs),
    BuiHistogramSeriesSpec(name: 'POST', value: (r) => r.postMs),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiHistogramChart<_HistRequest>(
          data: BuiDataset<_HistRequest>.list(_buildHistRequests(2, seed)),
          fillOpacity: 0.4,
          series: <BuiHistogramSeriesSpec<_HistRequest>>[
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'GET',
              value: (r) => r.getMs,
            ),
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'POST',
              value: (r) => r.postMs,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'stacked',
        title: 'Stacked',
        description: 'The same two series stacked.',
        codeSnippet: '''
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  stacking: BuiTrendStacking.normalDefault,
  series: [
    BuiHistogramSeriesSpec(name: 'GET', value: (r) => r.getMs),
    BuiHistogramSeriesSpec(name: 'POST', value: (r) => r.postMs),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiHistogramChart<_HistRequest>(
          data: BuiDataset<_HistRequest>.list(_buildHistRequests(3, seed)),
          stacking: BuiTrendStacking.normalDefault,
          series: <BuiHistogramSeriesSpec<_HistRequest>>[
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'GET',
              value: (r) => r.getMs,
            ),
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'POST',
              value: (r) => r.postMs,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'combined',
        title: 'Combined',
        description: 'combine merges every series into one Count.',
        codeSnippet: '''
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  combine: true,
  series: [
    BuiHistogramSeriesSpec(name: 'GET', value: (r) => r.getMs),
    BuiHistogramSeriesSpec(name: 'POST', value: (r) => r.postMs),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiHistogramChart<_HistRequest>(
          data: BuiDataset<_HistRequest>.list(_buildHistRequests(4, seed)),
          combine: true,
          series: <BuiHistogramSeriesSpec<_HistRequest>>[
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'GET',
              value: (r) => r.getMs,
            ),
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'POST',
              value: (r) => r.postMs,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'bucket_size',
        title: 'Bucket size',
        description: 'Fixed 25 ms buckets.',
        codeSnippet: '''
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  bucketSize: 25,
  series: [BuiHistogramSeriesSpec(name: 'POST ms', value: (r) => r.postMs)],
)''',
        builder: (_, {int seed = 0}) => BuiHistogramChart<_HistRequest>(
          data: BuiDataset<_HistRequest>.list(_buildHistRequests(5, seed)),
          bucketSize: 25.0,
          series: <BuiHistogramSeriesSpec<_HistRequest>>[
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'POST ms',
              value: (r) => r.postMs,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'offset',
        title: 'Bucket offset',
        description: '20 ms buckets that start at 10, 30, 50…',
        codeSnippet: '''
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  bucketSize: 20,
  bucketOffset: 10,
  series: [BuiHistogramSeriesSpec(name: 'GET ms', value: (r) => r.getMs)],
)''',
        builder: (_, {int seed = 0}) => BuiHistogramChart<_HistRequest>(
          data: BuiDataset<_HistRequest>.list(_buildHistRequests(6, seed)),
          bucketSize: 20.0,
          bucketOffset: 10.0,
          series: <BuiHistogramSeriesSpec<_HistRequest>>[
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'GET ms',
              value: (r) => r.getMs,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'few_buckets',
        title: 'Bucket count',
        description:
            'bucket_count 8 on a skewed distribution, thicker outline.',
        codeSnippet: '''
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  bucketCount: 8,
  lineWidth: 2,
  series: [BuiHistogramSeriesSpec(name: 'Payload KB', value: (r) => r.sizeKb)],
)''',
        builder: (_, {int seed = 0}) => BuiHistogramChart<_HistRequest>(
          data: BuiDataset<_HistRequest>.list(_buildHistRequests(7, seed)),
          bucketCount: 8,
          lineWidth: 2.0,
          series: <BuiHistogramSeriesSpec<_HistRequest>>[
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'Payload KB',
              value: (r) => r.sizeKb,
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'pre_counted',
        title: 'Pre-counted buckets',
        description: 'Rows that are already buckets, of uneven widths.',
        codeSnippet: '''
BuiHistogramChart<(double, double, double)>(
  data: BuiDataset.list(buckets),
  xMin: (b) => b.\$1,
  xMax: (b) => b.\$2,
  series: [BuiHistogramSeriesSpec(name: 'requests', value: (b) => b.\$3)],
)''',
        builder: (_, {int seed = 0}) {
          final rng = BuiSeededRng(seed);
          double scale(double v) => seed == 0
              ? v
              : math.max(1.0, (v * rng.nextRange(0.75, 1.25)).roundToDouble());
          final buckets = <(double, double, double)>[
            (0.0, 50.0, scale(12.0)),
            (50.0, 100.0, scale(48.0)),
            (100.0, 250.0, scale(130.0)),
            (250.0, 500.0, scale(74.0)),
            (500.0, 1000.0, scale(22.0)),
            (1000.0, 2500.0, scale(6.0)),
          ];
          return BuiHistogramChart<(double, double, double)>(
            data: BuiDataset<(double, double, double)>.list(buckets),
            xMin: (b) => b.$1,
            xMax: (b) => b.$2,
            series: <BuiHistogramSeriesSpec<(double, double, double)>>[
              BuiHistogramSeriesSpec<(double, double, double)>(
                name: 'requests',
                value: (b) => b.$3,
              ),
            ],
          );
        },
      ),
      BuiChartExample(
        index: 8,
        id: 'bucket_frame',
        title: 'xMin / xMax frame',
        description: 'A frame with xMin and xMax fields is read as buckets.',
        codeSnippet:
            'BuiHistogramChart<List<double>>(data: BuiDataset.frame(bucketFrame))',
        builder: (_, {int seed = 0}) {
          final rng = BuiSeededRng(seed + 41);
          double bump(double v) =>
              seed == 0 ? v : math.max(1.0, v + rng.nextInt(5) - 2);
          final frame = BuiDataFrame(
            names: const <String>['xMin', 'xMax', 'pods'],
            rows: <List<double>>[
              <double>[0, 1, bump(3)],
              <double>[1, 2, bump(9)],
              <double>[2, 3, bump(14)],
              <double>[3, 4, bump(8)],
              <double>[4, 5, bump(2)],
            ],
          );
          return BuiHistogramChart<List<double>>(data: BuiDataset.frame(frame));
        },
      ),
      BuiChartExample(
        index: 9,
        id: 'gradient',
        title: 'Opacity gradient',
        description:
            'Every numeric field of a frame, with an opacity gradient.',
        codeSnippet: '''
BuiHistogramChart<List<double>>(
  data: BuiDataset.frame(scoresFrame),
  gradient: BuiTrendGradientMode.opacity,
  fillOpacity: 0.9,
  bucketSize: 5,
)''',
        builder: (_, {int seed = 0}) => BuiHistogramChart<List<double>>(
          data: BuiDataset.frame(_buildScoresFrame(seed)),
          gradient: BuiTrendGradientMode.opacity,
          fillOpacity: 0.9,
          bucketSize: 5.0,
        ),
      ),
      BuiChartExample(
        index: 10,
        id: 'hue',
        title: 'Hue gradient',
        description: 'A custom colour with a hue gradient.',
        codeSnippet: '''
BuiHistogramChart<Request>(
  data: BuiDataset.list(requests),
  gradient: BuiTrendGradientMode.hue,
  series: [
    BuiHistogramSeriesSpec(
      name: 'POST ms',
      value: (r) => r.postMs,
      color: Color(0xFF8839EF),
    ),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiHistogramChart<_HistRequest>(
          data: BuiDataset<_HistRequest>.list(_buildHistRequests(8, seed)),
          gradient: BuiTrendGradientMode.hue,
          series: <BuiHistogramSeriesSpec<_HistRequest>>[
            BuiHistogramSeriesSpec<_HistRequest>(
              name: 'POST ms',
              value: (r) => r.postMs,
              color: const Color(0xFF8839EF),
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 11,
        id: 'legend_right',
        title: 'Legend and tooltip',
        description: 'Legend on the right, every series in the tooltip.',
        codeSnippet: '''
BuiHistogramChart<List<double>>(
  data: BuiDataset.frame(scoresFrame),
  bucketSize: 10,
  legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  tooltip: BuiTooltipConfig.multi(),
  yAxis: BuiAxisConfig(label: 'students'),
)''',
        builder: (_, {int seed = 0}) => BuiHistogramChart<List<double>>(
          data: BuiDataset.frame(_buildScoresFrame(seed)),
          bucketSize: 10.0,
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
          tooltip: const BuiTooltipConfig.multi(),
          yAxis: const BuiAxisConfig(label: 'students'),
        ),
      ),
      BuiChartExample(
        index: 12,
        id: 'live',
        title: 'Live data',
        description: 'A signal as data: buckets are recounted when it changes.',
        codeSnippet: '''
BuiHistogramChart<Request>(
  data: BuiDataset.listenable(requestsNotifier),
  series: [
    BuiHistogramSeriesSpec(name: 'GET ms', value: (r) => r.getMs),
    BuiHistogramSeriesSpec(name: 'POST ms', value: (r) => r.postMs),
  ],
)''',
        builder: (_, {int seed = 0}) => _LiveHistogramExample(seed: seed),
      ),
    ],
  );
}

BuiChartSpec _buildHeikinAshiSpec() {
  Widget ha({
    required int count,
    required int baseSeed,
    required int userSeed,
    required double drift,
    bool withVolume = false,
    BuiCandleMode? mode,
    BuiCandleStyle candleStyle = BuiCandleStyle.candles,
    Color? up,
    Color? down,
    BuiAxisConfig yAxis = const BuiAxisConfig(),
    BuiTooltipConfig tooltip = const BuiTooltipConfig.multi(),
  }) {
    final bars = _buildCandleBars(count, baseSeed, userSeed, drift: drift);
    return BuiHeikinAshi<_OhlcBar>(
      data: BuiDataset<_OhlcBar>.list(bars),
      x: (b) => b.time,
      open: (b) => b.open,
      high: (b) => b.high,
      low: (b) => b.low,
      close: (b) => b.close,
      volume: withVolume ? (b) => b.volume : null,
      mode: mode,
      candleStyle: candleStyle,
      up: up,
      down: down,
      yAxis: yAxis,
      tooltip: tooltip,
    );
  }

  return BuiChartSpec(
    order: 16,
    slug: 'heikin-ashi',
    name: 'Heikin-Ashi',
    tag: 'HeikinAshi',
    dartClassName: 'BuiHeikinAshi',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.finance,
    blurb: 'Price trends without the noise.',
    upstreamSource: 'addons/bui-charts/src/derived/finance.rs',
    doc: BuiTrendFinanceDocs.heikinAshi,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'trend_days',
        title: 'Smoothed trend',
        description:
            'A rising market: Heikin-Ashi candles stay one colour while the trend lasts.',
        codeSnippet: '''
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
)''',
        builder: (_, {int seed = 0}) => ha(
          count: 80,
          baseSeed: 1,
          userSeed: seed,
          drift: 0.08,
          withVolume: true,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'choppy',
        title: 'Sideways market',
        description:
            'No trend: colours alternate and small bodies with long wicks appear.',
        codeSnippet: '''
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(choppyBars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
)''',
        builder: (_, {int seed = 0}) =>
            ha(count: 80, baseSeed: 2, userSeed: seed, drift: 0.0),
      ),
      BuiChartExample(
        index: 2,
        id: 'ohlc',
        title: 'OHLC bars',
        description: 'OHLC bars with custom colours, no volume.',
        codeSnippet: '''
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  candleStyle: BuiCandleStyle.ohlcBars,
  up: Color(0xFF1E66F5),
  down: Color(0xFFFE640B),
)''',
        builder: (_, {int seed = 0}) => ha(
          count: 60,
          baseSeed: 3,
          userSeed: seed,
          drift: -0.06,
          candleStyle: BuiCandleStyle.ohlcBars,
          up: const Color(0xFF1E66F5),
          down: const Color(0xFFFE640B),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'selloff',
        title: 'Falling market',
        description: 'A steady decline stays red with volume underneath.',
        codeSnippet: '''
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(selloffBars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
)''',
        builder: (_, {int seed = 0}) => ha(
          count: 80,
          baseSeed: 14,
          userSeed: seed,
          drift: -0.10,
          withVolume: true,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'candles_only',
        title: 'Candles without volume',
        description: 'Volume is supplied but the mode hides it.',
        codeSnippet: '''
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  mode: BuiCandleMode.candles,
)''',
        builder: (_, {int seed = 0}) => ha(
          count: 120,
          baseSeed: 15,
          userSeed: seed,
          drift: 0.04,
          withVolume: true,
          mode: BuiCandleMode.candles,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'volume_only',
        title: 'Volume only',
        description: 'Only the volume bars are drawn.',
        codeSnippet: '''
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  mode: BuiCandleMode.volume,
)''',
        builder: (_, {int seed = 0}) => ha(
          count: 60,
          baseSeed: 16,
          userSeed: seed,
          drift: 0.02,
          withVolume: true,
          mode: BuiCandleMode.volume,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'quiet',
        title: 'No tooltip',
        description: 'Sideways candles with the tooltip hidden.',
        codeSnippet: '''
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  tooltip: BuiTooltipConfig.hidden(),
)''',
        builder: (_, {int seed = 0}) => ha(
          count: 100,
          baseSeed: 17,
          userSeed: seed,
          drift: 0.0,
          tooltip: const BuiTooltipConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'price_axis',
        title: 'Labelled price axis',
        description: 'A rising market with a price label on the y axis.',
        codeSnippet: '''
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  yAxis: BuiAxisConfig(label: 'Price (\$)'),
)''',
        builder: (_, {int seed = 0}) => ha(
          count: 90,
          baseSeed: 18,
          userSeed: seed,
          drift: 0.05,
          yAxis: const BuiAxisConfig(label: r'Price ($)'),
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'purple_teal',
        title: 'Custom colours',
        description: 'Teal for up candles, purple for down, with volume.',
        codeSnippet: '''
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  volume: (b) => b.volume,
  up: Color(0xFF04A5E5),
  down: Color(0xFF8839EF),
)''',
        builder: (_, {int seed = 0}) => ha(
          count: 150,
          baseSeed: 19,
          userSeed: seed,
          drift: 0.01,
          withVolume: true,
          up: const Color(0xFF04A5E5),
          down: const Color(0xFF8839EF),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'long_run',
        title: 'Long history',
        description: 'Two hundred and fifty days drawn as OHLC bars.',
        codeSnippet: '''
BuiHeikinAshi<Bar>(
  data: BuiDataset.list(bars250),
  x: (b) => b.time,
  open: (b) => b.open,
  high: (b) => b.high,
  low: (b) => b.low,
  close: (b) => b.close,
  candleStyle: BuiCandleStyle.ohlcBars,
)''',
        builder: (_, {int seed = 0}) => ha(
          count: 250,
          baseSeed: 20,
          userSeed: seed,
          drift: 0.02,
          candleStyle: BuiCandleStyle.ohlcBars,
        ),
      ),
    ],
  );
}

BuiChartSpec _buildRenkoSpec() {
  Widget rk({
    required int count,
    required int baseSeed,
    required int userSeed,
    required double drift,
    double? boxSize,
    Color? up,
    Color? down,
    BuiAxisConfig yAxis = const BuiAxisConfig(),
    BuiTooltipConfig tooltip = const BuiTooltipConfig.multi(),
  }) {
    final bars = _buildCandleBars(count, baseSeed, userSeed, drift: drift);
    return BuiRenko<_OhlcBar>(
      data: BuiDataset<_OhlcBar>.list(bars),
      close: (b) => b.close,
      boxSize: boxSize,
      up: up,
      down: down,
      yAxis: yAxis,
      tooltip: tooltip,
    );
  }

  return BuiChartSpec(
    order: 17,
    slug: 'renko',
    name: 'Renko',
    tag: 'Renko',
    dartClassName: 'BuiRenko',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.finance,
    blurb: 'Price trends without the noise.',
    upstreamSource: 'addons/bui-charts/src/derived/finance.rs',
    doc: BuiTrendFinanceDocs.renko,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'bricks',
        title: 'Automatic box size',
        description: 'Bricks of 1/25 of the price range; time is ignored.',
        codeSnippet:
            'BuiRenko<Bar>(data: BuiDataset.list(bars), close: (b) => b.close)',
        builder: (_, {int seed = 0}) =>
            rk(count: 200, baseSeed: 4, userSeed: seed, drift: 0.03),
      ),
      BuiChartExample(
        index: 1,
        id: 'fixed_box',
        title: 'Fixed box size',
        description: r'Each brick is $2; a reversal needs two boxes.',
        codeSnippet:
            'BuiRenko<Bar>(data: BuiDataset.list(bars), close: (b) => b.close, boxSize: 2)',
        builder: (_, {int seed = 0}) => rk(
          count: 200,
          baseSeed: 5,
          userSeed: seed,
          drift: -0.02,
          boxSize: 2.0,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'colours',
        title: 'Custom colours',
        description: r'Small $1 bricks in custom colours.',
        codeSnippet: '''
BuiRenko<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 1,
  up: Color(0xFF04A5E5),
  down: Color(0xFF8839EF),
)''',
        builder: (_, {int seed = 0}) => rk(
          count: 200,
          baseSeed: 6,
          userSeed: seed,
          drift: 0.0,
          boxSize: 1.0,
          up: const Color(0xFF04A5E5),
          down: const Color(0xFF8839EF),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'fine',
        title: 'Half-dollar bricks',
        description: r'A $0.50 box shows every small move.',
        codeSnippet:
            'BuiRenko<Bar>(data: BuiDataset.list(bars), close: (b) => b.close, boxSize: 0.5)',
        builder: (_, {int seed = 0}) => rk(
          count: 200,
          baseSeed: 21,
          userSeed: seed,
          drift: 0.01,
          boxSize: 0.5,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'chunky',
        title: 'Five-dollar bricks',
        description: r'A $5 box over 300 days keeps only big moves.',
        codeSnippet:
            'BuiRenko<Bar>(data: BuiDataset.list(bars300), close: (b) => b.close, boxSize: 5)',
        builder: (_, {int seed = 0}) => rk(
          count: 300,
          baseSeed: 22,
          userSeed: seed,
          drift: 0.02,
          boxSize: 5.0,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'quiet',
        title: 'No tooltip',
        description: 'A falling market with the tooltip hidden.',
        codeSnippet: '''
BuiRenko<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  tooltip: BuiTooltipConfig.hidden(),
)''',
        builder: (_, {int seed = 0}) => rk(
          count: 200,
          baseSeed: 23,
          userSeed: seed,
          drift: -0.03,
          tooltip: const BuiTooltipConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'price_axis',
        title: 'Labelled price axis',
        description: r'$3 bricks with a price label on the y axis.',
        codeSnippet: '''
BuiRenko<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 3,
  yAxis: BuiAxisConfig(label: 'Price (\$)'),
)''',
        builder: (_, {int seed = 0}) => rk(
          count: 250,
          baseSeed: 24,
          userSeed: seed,
          drift: 0.015,
          boxSize: 3.0,
          yAxis: const BuiAxisConfig(label: r'Price ($)'),
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'long_history',
        title: 'Long history',
        description: r'Five hundred days of a sideways market in $2 bricks.',
        codeSnippet:
            'BuiRenko<Bar>(data: BuiDataset.list(bars500), close: (b) => b.close, boxSize: 2)',
        builder: (_, {int seed = 0}) => rk(
          count: 500,
          baseSeed: 25,
          userSeed: seed,
          drift: 0.0,
          boxSize: 2.0,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'amber_blue',
        title: 'Amber and blue',
        description: 'Amber up bricks and blue down bricks.',
        codeSnippet: '''
BuiRenko<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  up: Color(0xFFDF8E1D),
  down: Color(0xFF1E66F5),
)''',
        builder: (_, {int seed = 0}) => rk(
          count: 150,
          baseSeed: 26,
          userSeed: seed,
          drift: 0.04,
          up: const Color(0xFFDF8E1D),
          down: const Color(0xFF1E66F5),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'crash',
        title: 'Sharp decline',
        description: r'A steep fall with $4 bricks and deep red down bricks.',
        codeSnippet: '''
BuiRenko<Bar>(
  data: BuiDataset.list(crashBars),
  close: (b) => b.close,
  boxSize: 4,
  down: Color(0xFFD20F39),
)''',
        builder: (_, {int seed = 0}) => rk(
          count: 120,
          baseSeed: 27,
          userSeed: seed,
          drift: -0.12,
          boxSize: 4.0,
          down: const Color(0xFFD20F39),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildKagiSpec() {
  Widget kg({
    required int count,
    required int baseSeed,
    required int userSeed,
    required double drift,
    double? reversal,
    Color? yang,
    Color? yin,
    BuiAxisConfig yAxis = const BuiAxisConfig(),
    BuiTooltipConfig tooltip = const BuiTooltipConfig.single(),
  }) {
    final bars = _buildCandleBars(count, baseSeed, userSeed, drift: drift);
    return BuiKagi<_OhlcBar>(
      data: BuiDataset<_OhlcBar>.list(bars),
      close: (b) => b.close,
      reversal: reversal,
      yang: yang,
      yin: yin,
      yAxis: yAxis,
      tooltip: tooltip,
    );
  }

  return BuiChartSpec(
    order: 18,
    slug: 'kagi',
    name: 'Kagi',
    tag: 'Kagi',
    dartClassName: 'BuiKagi',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.finance,
    blurb: 'Price trends without the noise.',
    upstreamSource: 'addons/bui-charts/src/derived/finance.rs',
    doc: BuiTrendFinanceDocs.kagi,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'lines',
        title: 'Kagi',
        description:
            'Thick yang lines above the last shoulder, thin yin lines below the last waist.',
        codeSnippet:
            'BuiKagi<Bar>(data: BuiDataset.list(bars), close: (b) => b.close)',
        builder: (_, {int seed = 0}) =>
            kg(count: 200, baseSeed: 7, userSeed: seed, drift: 0.02),
      ),
      BuiChartExample(
        index: 1,
        id: 'sensitive',
        title: 'Small reversal',
        description: r'A $1 reversal amount turns on every small swing.',
        codeSnippet:
            'BuiKagi<Bar>(data: BuiDataset.list(bars), close: (b) => b.close, reversal: 1)',
        builder: (_, {int seed = 0}) => kg(
          count: 200,
          baseSeed: 8,
          userSeed: seed,
          drift: 0.0,
          reversal: 1.0,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'coarse',
        title: 'Large reversal',
        description: r'A $5 reversal keeps only the big moves.',
        codeSnippet: '''
BuiKagi<Bar>(
  data: BuiDataset.list(bars300),
  close: (b) => b.close,
  reversal: 5,
  yang: Color(0xFF1E66F5),
  yin: Color(0xFF9CA0B0),
)''',
        builder: (_, {int seed = 0}) => kg(
          count: 300,
          baseSeed: 9,
          userSeed: seed,
          drift: -0.01,
          reversal: 5.0,
          yang: const Color(0xFF1E66F5),
          yin: const Color(0xFF9CA0B0),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'medium',
        title: 'Two-dollar reversal',
        description: r'A $2 reversal balances detail and noise.',
        codeSnippet:
            'BuiKagi<Bar>(data: BuiDataset.list(bars), close: (b) => b.close, reversal: 2)',
        builder: (_, {int seed = 0}) => kg(
          count: 250,
          baseSeed: 28,
          userSeed: seed,
          drift: 0.01,
          reversal: 2.0,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'hairline',
        title: 'Fifty-cent reversal',
        description: r'A $0.50 reversal over 150 days turns almost every day.',
        codeSnippet:
            'BuiKagi<Bar>(data: BuiDataset.list(bars), close: (b) => b.close, reversal: 0.5)',
        builder: (_, {int seed = 0}) => kg(
          count: 150,
          baseSeed: 29,
          userSeed: seed,
          drift: 0.0,
          reversal: 0.5,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'major_moves',
        title: 'Ten-dollar reversal',
        description:
            r'A $10 reversal over 500 days leaves only the main trend.',
        codeSnippet:
            'BuiKagi<Bar>(data: BuiDataset.list(bars500), close: (b) => b.close, reversal: 10)',
        builder: (_, {int seed = 0}) => kg(
          count: 500,
          baseSeed: 30,
          userSeed: seed,
          drift: 0.01,
          reversal: 10.0,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'quiet',
        title: 'No tooltip',
        description: 'A falling market with the tooltip hidden.',
        codeSnippet: '''
BuiKagi<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  tooltip: BuiTooltipConfig.hidden(),
)''',
        builder: (_, {int seed = 0}) => kg(
          count: 200,
          baseSeed: 31,
          userSeed: seed,
          drift: -0.02,
          tooltip: const BuiTooltipConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'price_axis',
        title: 'Labelled price axis',
        description: r'A $3 reversal with a price label on the y axis.',
        codeSnippet: '''
BuiKagi<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  reversal: 3,
  yAxis: BuiAxisConfig(label: 'Price (\$)'),
)''',
        builder: (_, {int seed = 0}) => kg(
          count: 300,
          baseSeed: 32,
          userSeed: seed,
          drift: 0.02,
          reversal: 3.0,
          yAxis: const BuiAxisConfig(label: r'Price ($)'),
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'green_red',
        title: 'Green and red',
        description: 'Green yang lines and red yin lines.',
        codeSnippet: '''
BuiKagi<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  yang: Color(0xFF40A02B),
  yin: Color(0xFFD20F39),
)''',
        builder: (_, {int seed = 0}) => kg(
          count: 200,
          baseSeed: 33,
          userSeed: seed,
          drift: 0.03,
          yang: const Color(0xFF40A02B),
          yin: const Color(0xFFD20F39),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'rally',
        title: 'Strong rally',
        description: r'A steep rise with amber yang lines and a $4 reversal.',
        codeSnippet: '''
BuiKagi<Bar>(
  data: BuiDataset.list(rallyBars),
  close: (b) => b.close,
  reversal: 4,
  yang: Color(0xFFDF8E1D),
)''',
        builder: (_, {int seed = 0}) => kg(
          count: 120,
          baseSeed: 34,
          userSeed: seed,
          drift: 0.10,
          reversal: 4.0,
          yang: const Color(0xFFDF8E1D),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildPointFigureSpec() {
  Widget pf({
    required int count,
    required int baseSeed,
    required int userSeed,
    required double drift,
    double? boxSize,
    int reversal = 3,
    Color? up,
    Color? down,
    BuiAxisConfig yAxis = const BuiAxisConfig(),
  }) {
    final bars = _buildCandleBars(count, baseSeed, userSeed, drift: drift);
    return BuiPointFigure<_OhlcBar>(
      data: BuiDataset<_OhlcBar>.list(bars),
      close: (b) => b.close,
      boxSize: boxSize,
      reversal: reversal,
      up: up,
      down: down,
      yAxis: yAxis,
    );
  }

  return BuiChartSpec(
    order: 19,
    slug: 'point-figure',
    name: 'Point & Figure',
    tag: 'PointFigure',
    dartClassName: 'BuiPointFigure',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.finance,
    blurb: 'Price trends without the noise.',
    upstreamSource: 'addons/bui-charts/src/derived/finance.rs',
    doc: BuiTrendFinanceDocs.pointFigure,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'classic',
        title: 'Three-box reversal',
        description:
            'X columns for rises and O columns for falls; a new column needs a three-box turn.',
        codeSnippet:
            'BuiPointFigure<Bar>(data: BuiDataset.list(bars), close: (b) => b.close)',
        builder: (_, {int seed = 0}) =>
            pf(count: 250, baseSeed: 11, userSeed: seed, drift: 0.01),
      ),
      BuiChartExample(
        index: 1,
        id: 'fine',
        title: 'Small boxes',
        description: r'A $1 box and a two-box reversal show every swing.',
        codeSnippet: '''
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 1,
  reversal: 2,
)''',
        builder: (_, {int seed = 0}) => pf(
          count: 250,
          baseSeed: 12,
          userSeed: seed,
          drift: 0.0,
          boxSize: 1.0,
          reversal: 2,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'coarse',
        title: 'Large boxes',
        description: r'A $4 box keeps only the major trend.',
        codeSnippet: '''
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars400),
  close: (b) => b.close,
  boxSize: 4,
  up: Color(0xFF1E66F5),
  down: Color(0xFFFE640B),
)''',
        builder: (_, {int seed = 0}) => pf(
          count: 400,
          baseSeed: 13,
          userSeed: seed,
          drift: -0.005,
          boxSize: 4.0,
          up: const Color(0xFF1E66F5),
          down: const Color(0xFFFE640B),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'five_box',
        title: 'Five-box reversal',
        description: r'A $2 box with a five-box reversal filters out noise.',
        codeSnippet: '''
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 2,
  reversal: 5,
)''',
        builder: (_, {int seed = 0}) => pf(
          count: 300,
          baseSeed: 35,
          userSeed: seed,
          drift: 0.01,
          boxSize: 2.0,
          reversal: 5,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'one_box',
        title: 'One-box reversal',
        description: 'A single-box reversal flips columns on every move.',
        codeSnippet: '''
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 2,
  reversal: 1,
)''',
        builder: (_, {int seed = 0}) => pf(
          count: 200,
          baseSeed: 36,
          userSeed: seed,
          drift: 0.0,
          boxSize: 2.0,
          reversal: 1,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'tight_boxes',
        title: 'Tiny boxes',
        description:
            r'A $0.50 box with a four-box reversal over a falling market.',
        codeSnippet: '''
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 0.5,
  reversal: 4,
)''',
        builder: (_, {int seed = 0}) => pf(
          count: 250,
          baseSeed: 37,
          userSeed: seed,
          drift: -0.01,
          boxSize: 0.5,
          reversal: 4,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'price_axis',
        title: 'Labelled price axis',
        description: r'$3 boxes with a price label on the y axis.',
        codeSnippet: '''
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  boxSize: 3,
  yAxis: BuiAxisConfig(label: 'Price (\$)'),
)''',
        builder: (_, {int seed = 0}) => pf(
          count: 300,
          baseSeed: 38,
          userSeed: seed,
          drift: 0.015,
          boxSize: 3.0,
          yAxis: const BuiAxisConfig(label: r'Price ($)'),
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'long_history',
        title: 'Long history',
        description: r'Six hundred days of a sideways market in $2 boxes.',
        codeSnippet: '''
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars600),
  close: (b) => b.close,
  boxSize: 2,
  reversal: 3,
)''',
        builder: (_, {int seed = 0}) => pf(
          count: 600,
          baseSeed: 39,
          userSeed: seed,
          drift: 0.0,
          boxSize: 2.0,
          reversal: 3,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'green_red',
        title: 'Green and red',
        description: 'Green X columns and red O columns.',
        codeSnippet: '''
BuiPointFigure<Bar>(
  data: BuiDataset.list(bars),
  close: (b) => b.close,
  up: Color(0xFF40A02B),
  down: Color(0xFFD20F39),
)''',
        builder: (_, {int seed = 0}) => pf(
          count: 200,
          baseSeed: 40,
          userSeed: seed,
          drift: 0.03,
          up: const Color(0xFF40A02B),
          down: const Color(0xFFD20F39),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'breakout',
        title: 'Breakout',
        description: r'A strong rise with $1.50 boxes and amber X columns.',
        codeSnippet: '''
BuiPointFigure<Bar>(
  data: BuiDataset.list(rallyBars),
  close: (b) => b.close,
  boxSize: 1.5,
  reversal: 4,
  up: Color(0xFFDF8E1D),
)''',
        builder: (_, {int seed = 0}) => pf(
          count: 150,
          baseSeed: 41,
          userSeed: seed,
          drift: 0.08,
          boxSize: 1.5,
          reversal: 4,
          up: const Color(0xFFDF8E1D),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildOscilloscopeSpec() {
  return BuiChartSpec(
    order: 60,
    slug: 'oscilloscope',
    name: 'Oscilloscope',
    tag: 'Oscilloscope',
    dartClassName: 'BuiOscilloscope',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    upstreamSource: 'addons/bui-charts/src/derived/science.rs',
    doc: BuiTrendFinanceDocs.oscilloscope,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'triggered',
        title: 'Triggered',
        description:
            'Two channels, starting at the first rising crossing of 0.5 V on CH1, 12 ms wide.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture250Hz),
  x: (p) => p.time,
  trigger: 0.5,
  span: 0.012,
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(
            _buildScopeCapture(250.0, 1, seed),
          ),
          x: (p) => p.time,
          trigger: 0.5,
          span: 0.012,
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH1', y: (p) => p.ch1),
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH2', y: (p) => p.ch2),
          ],
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'free_run',
        title: 'Free running',
        description: 'No trigger: the whole capture.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture400Hz),
  x: (p) => p.time,
  series: [BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1, color: Color(0xFFDF8E1D))],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(
            _buildScopeCapture(400.0, 2, seed),
          ),
          x: (p) => p.time,
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(
              name: 'CH1',
              y: (p) => p.ch1,
              color: const Color(0xFFDF8E1D),
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'fast_edge',
        title: '1 kHz, 4 ms',
        description: 'A fast signal triggered at zero over a short window.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture1kHz),
  x: (p) => p.time,
  trigger: 0,
  span: 0.004,
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(
            _buildScopeCapture(1000.0, 3, seed),
          ),
          x: (p) => p.time,
          trigger: 0.0,
          span: 0.004,
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH1', y: (p) => p.ch1),
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH2', y: (p) => p.ch2),
          ],
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'slow_sweep',
        title: '50 Hz, 40 ms',
        description: 'A slow signal across a long window.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture50Hz),
  x: (p) => p.time,
  trigger: 0,
  span: 0.04,
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(_buildScopeCapture(50.0, 4, seed)),
          x: (p) => p.time,
          trigger: 0.0,
          span: 0.04,
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH1', y: (p) => p.ch1),
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH2', y: (p) => p.ch2),
          ],
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'high_trigger',
        title: 'Trigger at 1.5 V',
        description:
            'A high threshold starts the sweep late on the rising edge.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture150Hz),
  x: (p) => p.time,
  trigger: 1.5,
  span: 0.02,
  series: [BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1, color: Color(0xFFD20F39))],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(
            _buildScopeCapture(150.0, 5, seed),
          ),
          x: (p) => p.time,
          trigger: 1.5,
          span: 0.02,
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(
              name: 'CH1',
              y: (p) => p.ch1,
              color: const Color(0xFFD20F39),
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'legend_right',
        title: 'Legend on the right',
        description: 'Channel names in a side legend.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture250Hz),
  x: (p) => p.time,
  trigger: 0.5,
  span: 0.012,
  legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(
            _buildScopeCapture(250.0, 6, seed),
          ),
          x: (p) => p.time,
          trigger: 0.5,
          span: 0.012,
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH1', y: (p) => p.ch1),
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH2', y: (p) => p.ch2),
          ],
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'legend_hidden',
        title: 'No legend',
        description: 'Legend hidden for a cleaner trace.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture250Hz),
  x: (p) => p.time,
  trigger: 0.5,
  span: 0.012,
  legend: BuiLegendConfig.hidden(),
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(
            _buildScopeCapture(250.0, 7, seed),
          ),
          x: (p) => p.time,
          trigger: 0.5,
          span: 0.012,
          legend: const BuiLegendConfig.hidden(),
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH1', y: (p) => p.ch1),
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH2', y: (p) => p.ch2),
          ],
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'no_tooltip',
        title: 'No tooltip',
        description: 'Tooltip hidden.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture250Hz),
  x: (p) => p.time,
  trigger: 0.5,
  span: 0.012,
  tooltip: BuiTooltipConfig.hidden(),
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(
            _buildScopeCapture(250.0, 8, seed),
          ),
          x: (p) => p.time,
          trigger: 0.5,
          span: 0.012,
          tooltip: const BuiTooltipConfig.hidden(),
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH1', y: (p) => p.ch1),
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH2', y: (p) => p.ch2),
          ],
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'labelled',
        title: 'Axis label',
        description: 'A labelled voltage axis.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture250Hz),
  x: (p) => p.time,
  trigger: 0.5,
  span: 0.012,
  yAxis: BuiAxisConfig(label: 'Volts'),
  series: [BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1)],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(
            _buildScopeCapture(250.0, 9, seed),
          ),
          x: (p) => p.time,
          trigger: 0.5,
          span: 0.012,
          yAxis: const BuiAxisConfig(label: 'Volts'),
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(name: 'CH1', y: (p) => p.ch1),
          ],
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'clock_only',
        title: 'Clock channel',
        description: 'The square wave alone, free running over 10 ms.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture500Hz),
  x: (p) => p.time,
  span: 0.01,
  series: [BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2, color: Color(0xFF179299))],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(
            _buildScopeCapture(500.0, 10, seed),
          ),
          x: (p) => p.time,
          span: 0.01,
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(
              name: 'CH2',
              y: (p) => p.ch2,
              color: const Color(0xFF179299),
            ),
          ],
        ),
      ),
      BuiChartExample(
        index: 10,
        id: 'custom_colours',
        title: 'Custom colours',
        description: 'Each channel in its own colour.',
        codeSnippet: '''
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture300Hz),
  x: (p) => p.time,
  trigger: 0,
  span: 0.01,
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1, color: Color(0xFF8839EF)),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2, color: Color(0xFFFE640B)),
  ],
)''',
        builder: (_, {int seed = 0}) => BuiOscilloscope<_ScopeProbe>(
          data: BuiDataset<_ScopeProbe>.list(
            _buildScopeCapture(300.0, 11, seed),
          ),
          x: (p) => p.time,
          trigger: 0.0,
          span: 0.01,
          series: <BuiTrendSeriesSpec<_ScopeProbe>>[
            BuiTrendSeriesSpec<_ScopeProbe>(
              name: 'CH1',
              y: (p) => p.ch1,
              color: const Color(0xFF8839EF),
            ),
            BuiTrendSeriesSpec<_ScopeProbe>(
              name: 'CH2',
              y: (p) => p.ch2,
              color: const Color(0xFFFE640B),
            ),
          ],
        ),
      ),
    ],
  );
}

BuiChartSpec _buildEyeDiagramSpec() {
  return BuiChartSpec(
    order: 73,
    slug: 'eye-diagram',
    name: 'Eye Diagram',
    tag: 'EyeDiagram',
    dartClassName: 'BuiEyeDiagram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    upstreamSource: 'addons/bui-charts/src/derived/science.rs',
    doc: BuiTrendFinanceDocs.eyeDiagram,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'clean',
        title: 'Clean NRZ',
        description:
            '400 random bits folded on two unit intervals; the strip below counts threshold crossings.',
        defaultHeight: 320.0,
        codeSnippet: '''
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(cleanNrz),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
)''',
        builder: (_, {int seed = 0}) => BuiEyeDiagram<_EyeSample>(
          data: BuiDataset<_EyeSample>.list(
            _buildEyeNrz(
              baseSeed: 1,
              userSeed: seed,
              rise: 0.30,
              noiseLevel: 0.01,
              jitterAmount: 0.2,
            ),
          ),
          x: (s) => s.time,
          value: (s) => s.volts,
          period: 1.0,
          offset: 0.5,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'noisy',
        title: 'Noisy link',
        description: 'Vertical noise closes the eye.',
        defaultHeight: 320.0,
        codeSnippet: '''
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(noisyNrz),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
)''',
        builder: (_, {int seed = 0}) => BuiEyeDiagram<_EyeSample>(
          data: BuiDataset<_EyeSample>.list(
            _buildEyeNrz(
              baseSeed: 2,
              userSeed: seed,
              rise: 0.30,
              noiseLevel: 0.06,
              jitterAmount: 0.2,
            ),
          ),
          x: (s) => s.time,
          value: (s) => s.volts,
          period: 1.0,
          offset: 0.5,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'bandwidth_limited',
        title: 'Slow edges',
        description: 'Inter-symbol interference smears the transitions.',
        defaultHeight: 320.0,
        codeSnippet: '''
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(isiNrz),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
)''',
        builder: (_, {int seed = 0}) => BuiEyeDiagram<_EyeSample>(
          data: BuiDataset<_EyeSample>.list(
            _buildEyeNrz(
              baseSeed: 3,
              userSeed: seed,
              rise: 0.12,
              noiseLevel: 0.01,
              jitterAmount: 0.2,
            ),
          ),
          x: (s) => s.time,
          value: (s) => s.volts,
          period: 1.0,
          offset: 0.5,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'jittery',
        title: 'Timing jitter',
        description: 'Wide crossings and a wider jitter histogram.',
        defaultHeight: 320.0,
        codeSnippet: '''
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(jitteryNrz),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
  bins: 80,
)''',
        builder: (_, {int seed = 0}) => BuiEyeDiagram<_EyeSample>(
          data: BuiDataset<_EyeSample>.list(
            _buildEyeNrz(
              baseSeed: 4,
              userSeed: seed,
              rise: 0.30,
              noiseLevel: 0.01,
              jitterAmount: 4.0,
            ),
          ),
          x: (s) => s.time,
          value: (s) => s.volts,
          period: 1.0,
          offset: 0.5,
          bins: 80,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'four_level',
        title: 'PAM4',
        description: 'Four levels give three eyes.',
        defaultHeight: 320.0,
        codeSnippet: '''
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(pam4Samples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
  threshold: 0.5,
  color: Color(0xFF8839EF),
)''',
        builder: (_, {int seed = 0}) => BuiEyeDiagram<_EyeSample>(
          data: BuiDataset<_EyeSample>.list(_buildEyePam4(5, seed)),
          x: (s) => s.time,
          value: (s) => s.volts,
          period: 1.0,
          offset: 0.5,
          threshold: 0.5,
          color: const Color(0xFF8839EF),
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'three_spans',
        title: 'Three unit intervals',
        description: 'spans 3.',
        defaultHeight: 320.0,
        codeSnippet: '''
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(nrzSamples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
  spans: 3,
)''',
        builder: (_, {int seed = 0}) => BuiEyeDiagram<_EyeSample>(
          data: BuiDataset<_EyeSample>.list(
            _buildEyeNrz(
              baseSeed: 6,
              userSeed: seed,
              rise: 0.30,
              noiseLevel: 0.02,
              jitterAmount: 0.4,
            ),
          ),
          x: (s) => s.time,
          value: (s) => s.volts,
          period: 1.0,
          offset: 0.5,
          spans: 3,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'centred',
        title: 'Crossing at the edge',
        description: 'offset 0 puts the crossings at the edges.',
        defaultHeight: 320.0,
        codeSnippet: '''
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(nrzSamples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.0,
)''',
        builder: (_, {int seed = 0}) => BuiEyeDiagram<_EyeSample>(
          data: BuiDataset<_EyeSample>.list(
            _buildEyeNrz(
              baseSeed: 7,
              userSeed: seed,
              rise: 0.30,
              noiseLevel: 0.02,
              jitterAmount: 0.4,
            ),
          ),
          x: (s) => s.time,
          value: (s) => s.volts,
          period: 1.0,
          offset: 0.0,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'traces_only',
        title: 'No histogram',
        description: 'jitter false hides the strip.',
        defaultHeight: 280.0,
        codeSnippet: '''
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(nrzSamples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
  jitter: false,
)''',
        builder: (_, {int seed = 0}) => BuiEyeDiagram<_EyeSample>(
          data: BuiDataset<_EyeSample>.list(
            _buildEyeNrz(
              baseSeed: 8,
              userSeed: seed,
              rise: 0.25,
              noiseLevel: 0.02,
              jitterAmount: 0.4,
            ),
          ),
          x: (s) => s.time,
          value: (s) => s.volts,
          period: 1.0,
          offset: 0.5,
          jitter: false,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'bright',
        title: 'Low opacity',
        description: 'Faint traces build up a density picture.',
        defaultHeight: 320.0,
        codeSnippet: '''
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(nrzSamples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
  traceOpacity: 0.08,
  color: Color(0xFF179299),
)''',
        builder: (_, {int seed = 0}) => BuiEyeDiagram<_EyeSample>(
          data: BuiDataset<_EyeSample>.list(
            _buildEyeNrz(
              baseSeed: 9,
              userSeed: seed,
              rise: 0.30,
              noiseLevel: 0.02,
              jitterAmount: 0.4,
            ),
          ),
          x: (s) => s.time,
          value: (s) => s.volts,
          period: 1.0,
          offset: 0.5,
          traceOpacity: 0.08,
          color: const Color(0xFF179299),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'nanoseconds',
        title: 'Labelled units',
        description: 'Axis labels in ns and V.',
        defaultHeight: 320.0,
        codeSnippet: '''
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(nsSamples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 0.8,
  offset: 0.4,
  xAxis: BuiAxisConfig(label: 'ns'),
  yAxis: BuiAxisConfig(label: 'V'),
)''',
        builder: (_, {int seed = 0}) {
          final base = _buildEyeNrz(
            baseSeed: 10,
            userSeed: seed,
            rise: 0.30,
            noiseLevel: 0.015,
            jitterAmount: 0.3,
          );
          final scaled = <_EyeSample>[
            for (final s in base)
              _EyeSample(time: s.time * 0.8, volts: s.volts * 0.8 - 0.4),
          ];
          return BuiEyeDiagram<_EyeSample>(
            data: BuiDataset<_EyeSample>.list(scaled),
            x: (s) => s.time,
            value: (s) => s.volts,
            period: 0.8,
            offset: 0.4,
            xAxis: const BuiAxisConfig(label: 'ns'),
            yAxis: const BuiAxisConfig(label: 'V'),
          );
        },
      ),
    ],
  );
}

final List<BuiChartSpec> _kTrendFinanceCharts =
    List<BuiChartSpec>.unmodifiable(<BuiChartSpec>[
      _buildTrendSpec(),
      _buildCandlestickSpec(),
      _buildTimeSeriesSpec(),
      _buildHistogramSpec(),
      _buildHeikinAshiSpec(),
      _buildRenkoSpec(),
      _buildKagiSpec(),
      _buildPointFigureSpec(),
      _buildOscilloscopeSpec(),
      _buildEyeDiagramSpec(),
    ]);

/// Returns all 10 [BuiChartSpec] entries and 118 live runnable examples owned
/// by Slice 1 (`trend_finance`).
List<BuiChartSpec> buildTrendFinanceCharts() => _kTrendFinanceCharts;
