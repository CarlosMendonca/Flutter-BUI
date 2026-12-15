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
import 'distribution_charts.dart';
import 'heatmap.dart';
import 'xy_chart.dart';

// ---------------------------------------------------------------------------
// Shared synthetic data generators (deterministic for seed == 0, reseeded for
// seed != 0 via BuiSeededRng so "Shuffle data" works across every example).
// ---------------------------------------------------------------------------

@immutable
class _Reading {
  const _Reading({
    required this.temperature,
    required this.load,
    required this.memory,
    required this.humidity,
  });

  final double temperature;
  final double load;
  final double memory;
  final double humidity;
}

List<_Reading> _buildReadings(int seed) {
  final rng = BuiSeededRng(seed);
  final jitter = seed == 0 ? 0.0 : 1.0;
  return List<_Reading>.generate(200, (int i) {
    final t = i.toDouble();
    return _Reading(
      temperature: 15.0 + (t % 25.0) + jitter * rng.nextNormal(stdDev: 0.9),
      load: ((t % 90.0) + jitter * rng.nextNormal(stdDev: 4.0)).clamp(
        0.0,
        99.0,
      ),
      memory: ((t % 70.0) + jitter * rng.nextNormal(stdDev: 3.0)).clamp(
        0.0,
        95.0,
      ),
      humidity: 30.0 + (t % 50.0) + jitter * rng.nextNormal(stdDev: 2.5),
    );
  });
}

List<(double, double)> _buildCurve(
  double Function(double x) fn,
  int from,
  int to, {
  int seed = 0,
  double jitterStd = 0.0,
}) {
  final rng = BuiSeededRng(seed);
  final out = <(double, double)>[];
  for (var i = from; i <= to; i++) {
    final x = i.toDouble();
    final noise = (seed != 0 && jitterStd > 0.0)
        ? rng.nextNormal(stdDev: jitterStd)
        : 0.0;
    out.add((x, fn(x) + noise));
  }
  return out;
}

double _upstreamNoise(int s) {
  // Deterministic SplitMix-like hash safe across VM & JS.
  final rng = BuiSeededRng(s * 2654435761);
  return rng.nextDouble();
}

double _upstreamNormal(int s) {
  final a = math.max(1e-9, _upstreamNoise(s * 2 + 1));
  final b = _upstreamNoise(s * 2 + 2);
  return math.sqrt(-2.0 * math.log(a)) * math.cos(2.0 * math.pi * b);
}

@immutable
class _Request {
  const _Request({required this.time, required this.latency});
  final double time;
  final double latency;
}

const double _kT0 = 1729000000000.0;
const double _kMinute = 60000.0;

List<_Request> _buildRequests(int seed) {
  final shift = seed * 997;
  return List<_Request>.generate(2400, (int index) {
    final minute = (index % 120).toDouble();
    final wave = 40.0 + 25.0 * math.sin(minute / 12.0);
    final spike = (index % 120 >= 50 && index % 120 < 60) ? 120.0 : 0.0;
    final n1 = _upstreamNoise(index + shift);
    final n2 = _upstreamNoise(index * 7 + 1 + shift);
    final jitter = n1 * 60.0 + math.pow(n2, 4) * 400.0;
    return _Request(
      time:
          _kT0 +
          minute * _kMinute +
          _upstreamNoise(index * 3 + shift) * _kMinute,
      latency: wave + spike + jitter,
    );
  });
}

@immutable
class _Measure {
  const _Measure({required this.group, required this.value});
  final String group;
  final double value;
}

List<_Measure> _buildMeasures(
  List<(String, double, double)> groups,
  int each,
  int seed,
) {
  final shift = seed * 31337;
  final out = <_Measure>[];
  for (var slot = 0; slot < groups.length; slot++) {
    final (group, center, spread) = groups[slot];
    for (var i = 0; i < each; i++) {
      out.add(
        _Measure(
          group: group,
          value: center + spread * _upstreamNormal(slot * 10000 + i + shift),
        ),
      );
    }
  }
  return out;
}

// ---------------------------------------------------------------------------
// Interactive wrapper widgets for live signal & selection banner examples
// ---------------------------------------------------------------------------

class _LiveXySignalExample extends StatefulWidget {
  const _LiveXySignalExample({required this.seed});
  final int seed;

  @override
  State<_LiveXySignalExample> createState() => _LiveXySignalExampleState();
}

class _LiveXySignalExampleState extends State<_LiveXySignalExample> {
  late final ValueNotifier<List<_Reading>> _signal =
      ValueNotifier<List<_Reading>>(_buildReadings(widget.seed));

  @override
  void didUpdateWidget(_LiveXySignalExample oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seed != widget.seed) {
      _signal.value = _buildReadings(widget.seed);
    }
  }

  @override
  void dispose() {
    _signal.dispose();
    super.dispose();
  }

  void _shuffleLoad() {
    _signal.value = <_Reading>[
      for (final r in _signal.value)
        _Reading(
          temperature: r.temperature,
          load: (r.load * 1.7 + 7.0) % 90.0,
          memory: r.memory,
          humidity: r.humidity,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiChartTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GestureDetector(
          onTap: _shuffleLoad,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Text(
                'Shuffle',
                style: BuiTypography.style(
                  metrics: theme.metrics,
                  color: theme.frame.primary,
                  fontSizeOverride: 12.0 * theme.metrics.scale,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: BuiXyChart<_Reading>(
            data: BuiDataset.listenable(_signal),
            series: <BuiXySeriesSpec<_Reading>>[
              BuiXySeriesSpec<_Reading>(
                name: 'Load',
                x: (_Reading r) => r.temperature,
                y: (_Reading r) => r.load,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeatmapZoomBannerExample extends StatefulWidget {
  const _HeatmapZoomBannerExample({required this.seed});
  final int seed;

  @override
  State<_HeatmapZoomBannerExample> createState() =>
      _HeatmapZoomBannerExampleState();
}

class _HeatmapZoomBannerExampleState extends State<_HeatmapZoomBannerExample> {
  String _banner = 'Drag a box over the cells. Double-click to zoom out.';

  @override
  Widget build(BuildContext context) {
    final theme = BuiChartTheme.of(context);
    final data = _buildRequests(widget.seed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 4.0),
          child: Text(
            _banner,
            style: BuiTypography.style(
              metrics: theme.metrics,
              color: theme.frame.mutedForeground,
              fontSizeOverride: 11.0 * theme.metrics.scale,
            ),
          ),
        ),
        Expanded(
          child: BuiHeatmap<_Request>(
            data: BuiDataset.list(data),
            x: (_Request r) => r.time,
            y: (_Request r) => r.latency,
            calculate: const BuiHeatmapCalculation(
              xBuckets: BuiHeatmapBuckets.size(4.0 * _kMinute),
              yBuckets: BuiHeatmapBuckets.size(20.0),
            ),
            selection: BuiSelectionMode.xy,
            onSelect: (BuiSelectedRange range) {
              final yRange = range.y ?? const (0.0, 0.0);
              setState(() {
                _banner =
                    'Selected ${yRange.$1.toStringAsFixed(0)}–${yRange.$2.toStringAsFixed(0)} ms';
              });
            },
            xAxis: BuiAxisConfig.time(),
          ),
        ),
      ],
    );
  }
}

class _LiveHeatmapExample extends StatefulWidget {
  const _LiveHeatmapExample({required this.seed});
  final int seed;

  @override
  State<_LiveHeatmapExample> createState() => _LiveHeatmapExampleState();
}

class _LiveHeatmapExampleState extends State<_LiveHeatmapExample> {
  late final ValueNotifier<List<_Request>> _signal =
      ValueNotifier<List<_Request>>(_buildRequests(widget.seed));

  @override
  void didUpdateWidget(_LiveHeatmapExample oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seed != widget.seed) {
      _signal.value = _buildRequests(widget.seed);
    }
  }

  @override
  void dispose() {
    _signal.dispose();
    super.dispose();
  }

  void _makeSlower() {
    _signal.value = <_Request>[
      for (final r in _signal.value)
        _Request(time: r.time, latency: r.latency * 1.15),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiChartTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GestureDetector(
          onTap: _makeSlower,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Text(
                'Make it 15% slower',
                style: BuiTypography.style(
                  metrics: theme.metrics,
                  color: theme.frame.primary,
                  fontSizeOverride: 12.0 * theme.metrics.scale,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: BuiHeatmap<_Request>(
            data: BuiDataset.listenable(_signal),
            x: (_Request r) => r.time,
            y: (_Request r) => r.latency,
            calculate: const BuiHeatmapCalculation(
              xBuckets: BuiHeatmapBuckets.size(4.0 * _kMinute),
              yBuckets: BuiHeatmapBuckets.size(20.0),
            ),
            xAxis: BuiAxisConfig.time(),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 1. XY Chart — 17 runnable examples
// ---------------------------------------------------------------------------

List<BuiChartExample> buildXyChartExamples() {
  const thresholds = <(double, Color)>[
    (0.0, Color(0xFF40A02B)),
    (50.0, Color(0xFFDF8E1D)),
    (80.0, Color(0xFFD20F39)),
  ];
  const customHeat = <Color>[
    Color(0xFF04A5E5),
    Color(0xFFDF8E1D),
    Color(0xFFD20F39),
  ];

  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'basic_scatter',
      title: 'Basic scatter',
      description: 'One series of points with every default.',
      codeSnippet: '''BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  series: [
    BuiXySeriesSpec(name: 'Load', x: (r) => r.temperature, y: (r) => r.load),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiXyChart<_Reading>(
        data: BuiDataset.list(_buildReadings(seed)),
        series: <BuiXySeriesSpec<_Reading>>[
          BuiXySeriesSpec<_Reading>(
            name: 'Load',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.load,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'lines_and_points',
      title: 'Lines and points',
      description:
          'Show modes and line styles, set on the chart and overridden per series.',
      codeSnippet: '''BuiXyChart<(double, double)>(
  data: BuiDataset.list(curve),
  show: BuiXyShowMode.pointsAndLines,
  pointSize: 4.0,
  lineWidth: 1.5,
  series: [
    BuiXySeriesSpec(name: '√x', x: (p) => p.\$1, y: (p) => p.\$2),
    BuiXySeriesSpec(name: '√x · 0.5', x: (p) => p.\$1, y: (p) => p.\$2 * 0.5, lineStyle: BuiLineStyle.dashedStyle),
    BuiXySeriesSpec(name: '√x · 0.25', x: (p) => p.\$1, y: (p) => p.\$2 * 0.25, show: BuiXyShowMode.lines, lineStyle: BuiLineStyle.dottedStyle),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) {
        final pts = _buildCurve(
          (double x) => math.sqrt(x) * 10.0,
          0,
          49,
          seed: seed,
          jitterStd: 1.2,
        );
        return BuiXyChart<(double, double)>(
          data: BuiDataset.list(pts),
          show: BuiXyShowMode.pointsAndLines,
          pointSize: 4.0,
          lineWidth: 1.5,
          series: <BuiXySeriesSpec<(double, double)>>[
            BuiXySeriesSpec<(double, double)>(
              name: '√x',
              x: ((double, double) p) => p.$1,
              y: ((double, double) p) => p.$2,
            ),
            BuiXySeriesSpec<(double, double)>(
              name: '√x · 0.5',
              x: ((double, double) p) => p.$1,
              y: ((double, double) p) => p.$2 * 0.5,
              lineStyle: BuiLineStyle.dashedStyle,
            ),
            BuiXySeriesSpec<(double, double)>(
              name: '√x · 0.25',
              x: ((double, double) p) => p.$1,
              y: ((double, double) p) => p.$2 * 0.25,
              show: BuiXyShowMode.lines,
              lineStyle: BuiLineStyle.dottedStyle,
            ),
          ],
        );
      },
    ),
    BuiChartExample(
      index: 2,
      id: 'bubbles',
      title: 'Bubbles',
      description: 'Point size driven by a value, scaled by area.',
      codeSnippet: '''BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  sizeRange: (4.0, 32.0),
  fillOpacity: 0.35,
  series: [
    BuiXySeriesSpec(
      name: 'Load',
      x: (r) => r.temperature,
      y: (r) => r.load,
      size: (r) => r.humidity,
    ),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiXyChart<_Reading>(
        data: BuiDataset.list(_buildReadings(seed)),
        sizeRange: const (4.0, 32.0),
        fillOpacity: 0.35,
        series: <BuiXySeriesSpec<_Reading>>[
          BuiXySeriesSpec<_Reading>(
            name: 'Load',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.load,
            size: (_Reading r) => r.humidity,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'color_by_value',
      title: 'Colour by value',
      description: 'A gradient scheme and a threshold scheme.',
      codeSnippet: '''BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  series: [
    BuiXySeriesSpec(
      name: 'Gradient',
      x: (r) => r.temperature,
      y: (r) => r.load,
      color: BuiSeriesColor.byValue((r) => r.memory, BuiChartColorRamp.builtin(BuiChartScheme.blueYellowRed)),
    ),
    BuiXySeriesSpec(
      name: 'Thresholds',
      x: (r) => r.temperature,
      y: (r) => r.load + 100.0,
      pointShape: BuiPointShape.square,
      color: BuiSeriesColor.byValue((r) => r.load, BuiChartColorRamp.thresholds(thresholds)),
    ),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiXyChart<_Reading>(
        data: BuiDataset.list(_buildReadings(seed)),
        series: <BuiXySeriesSpec<_Reading>>[
          BuiXySeriesSpec<_Reading>(
            name: 'Gradient',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.load,
            color: BuiSeriesColor<_Reading>.byValue(
              (_Reading r) => r.memory,
              const BuiChartColorRamp.builtin(BuiChartScheme.blueYellowRed),
            ),
          ),
          BuiXySeriesSpec<_Reading>(
            name: 'Thresholds',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.load + 100.0,
            pointShape: BuiPointShape.square,
            color: BuiSeriesColor<_Reading>.byValue(
              (_Reading r) => r.load,
              const BuiChartColorRamp.thresholds(thresholds),
            ),
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'live_signal',
      title: 'Live data',
      description: 'A signal as data: the chart redraws when it is written.',
      codeSnippet: '''BuiXyChart<Reading>(
  data: BuiDataset.listenable(signalNotifier),
  series: [
    BuiXySeriesSpec(name: 'Load', x: (r) => r.temperature, y: (r) => r.load),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          _LiveXySignalExample(seed: seed),
    ),
    BuiChartExample(
      index: 5,
      id: 'auto_mapping',
      title: 'Auto mapping',
      description: 'A frame with no series: first field is x, the rest are y.',
      codeSnippet: '''BuiXyChart<List<double>>(
  data: BuiDataset.frame(wavesFrame),
  show: BuiXyShowMode.pointsAndLines,
)''',
      builder: (BuildContext context, {int seed = 0}) {
        final phase = seed * 0.7;
        final frame = BuiDataFrame(
          names: const <String>['Time', 'cpu host-a', 'cpu host-b'],
          rows: List<List<double>>.generate(60, (int idx) {
            final t = idx.toDouble();
            return <double>[
              t,
              math.sin(t / 5.0 + phase) * 40.0 + 50.0,
              math.cos(t / 5.0 + phase) * 40.0 + 50.0,
            ];
          }),
        );
        return BuiXyChart<List<double>>(
          data: BuiDataset.frame(frame),
          show: BuiXyShowMode.pointsAndLines,
        );
      },
    ),
    BuiChartExample(
      index: 6,
      id: 'frame_roles',
      title: 'Frame roles',
      description: 'Size and colour fields that drive every auto series.',
      codeSnippet: '''final people = BuiDataFrame.fromColumns([
  ('Height cm', [150, 160, 170, 180, 190]),
  ('Weight kg', [50, 58, 70, 82, 95]),
  ('Age', [18, 25, 33, 47, 62]),
]).withSizeField('Age').withColorField('Age', BuiChartColorRamp.builtin(BuiChartScheme.purples));
BuiXyChart<List<double>>(data: BuiDataset.frame(people), sizeRange: (8, 28));''',
      builder: (BuildContext context, {int seed = 0}) {
        final rng = BuiSeededRng(seed);
        final j = seed == 0 ? 0.0 : 1.0;
        final frame =
            BuiDataFrame.fromColumns(<(String, List<double>)>[
                  ('Height cm', <double>[150, 160, 170, 180, 190]),
                  (
                    'Weight kg',
                    <double>[
                      50 + j * rng.nextRange(-3, 3),
                      58 + j * rng.nextRange(-3, 3),
                      70 + j * rng.nextRange(-3, 3),
                      82 + j * rng.nextRange(-3, 3),
                      95 + j * rng.nextRange(-3, 3),
                    ],
                  ),
                  ('Age', <double>[18, 25, 33, 47, 62]),
                ])
                .withSizeField('Age')
                .withColorField(
                  'Age',
                  const BuiChartColorRamp.builtin(BuiChartScheme.purples),
                );
        return BuiXyChart<List<double>>(
          data: BuiDataset.frame(frame),
          sizeRange: const (8.0, 28.0),
        );
      },
    ),
    BuiChartExample(
      index: 7,
      id: 'frame_manual',
      title: 'Manual series over a frame',
      description: 'Pick frame fields yourself.',
      codeSnippet: '''BuiXyChart<List<double>>(
  data: BuiDataset.frame(trafficFrame),
  series: [
    BuiXySeriesSpec(
      name: 'Errors vs requests',
      x: (r) => r[1],
      y: (r) => r[2],
      size: (r) => r[0],
      sizeRange: (6.0, 18.0),
    ),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) {
        final bump = seed == 0 ? 0.0 : (seed % 5) * 15.0;
        final frame = BuiDataFrame(
          names: const <String>['Time', 'Requests', 'Errors'],
          rows: <List<double>>[
            <double>[0, 120 + bump, 2],
            <double>[1, 340 + bump, 9],
            <double>[2, 290 + bump, 4],
            <double>[3, 410 + bump, 12],
          ],
        );
        return BuiXyChart<List<double>>(
          data: BuiDataset.frame(frame),
          series: <BuiXySeriesSpec<List<double>>>[
            BuiXySeriesSpec<List<double>>(
              name: 'Errors vs requests',
              x: (List<double> r) => r[1],
              y: (List<double> r) => r[2],
              size: (List<double> r) => r[0],
              sizeRange: const (6.0, 18.0),
            ),
          ],
        );
      },
    ),
    BuiChartExample(
      index: 8,
      id: 'log_scale',
      title: 'Log scale',
      description: 'Log axis with soft and hard limits.',
      codeSnippet: '''BuiXyChart<(double, double)>(
  data: BuiDataset.list(growth),
  show: BuiXyShowMode.pointsAndLines,
  xAxis: BuiAxisConfig(label: 'Day', softMin: 0, softMax: 45),
  yAxis: BuiAxisConfig(label: 'Requests', scale: BuiScaleKind.log(base: 10), min: 1),
  series: [BuiXySeriesSpec(name: 'Growth', x: (p) => p.\$1, y: (p) => p.\$2)],
)''',
      builder: (BuildContext context, {int seed = 0}) {
        final base = seed == 0 ? 1.5 : (1.42 + (seed % 4) * 0.04);
        final pts = _buildCurve(
          (double day) =>
              math.pow(base, (day / 2.0).floorToDouble()).toDouble(),
          1,
          40,
        );
        return BuiXyChart<(double, double)>(
          data: BuiDataset.list(pts),
          show: BuiXyShowMode.pointsAndLines,
          xAxis: const BuiAxisConfig(label: 'Day', softMin: 0.0, softMax: 45.0),
          yAxis: const BuiAxisConfig(
            label: 'Requests',
            scale: BuiScaleKind.log(base: 10.0),
            min: 1.0,
          ),
          series: <BuiXySeriesSpec<(double, double)>>[
            BuiXySeriesSpec<(double, double)>(
              name: 'Growth',
              x: ((double, double) p) => p.$1,
              y: ((double, double) p) => p.$2,
            ),
          ],
        );
      },
    ),
    BuiChartExample(
      index: 9,
      id: 'symlog_right_axis',
      title: 'Symlog on the right',
      description: 'Negative and positive magnitudes on one axis.',
      codeSnippet: '''BuiXyChart<(double, double)>(
  data: BuiDataset.list(cubic),
  yAxis: BuiAxisConfig(
    scale: BuiScaleKind.symlog(base: 10, linearThreshold: 10),
    placement: BuiAxisPlacement.right,
    centeredZero: true,
    colorMode: BuiAxisColorMode.series,
    border: true,
  ),
  legend: BuiLegendConfig.hidden(),
  series: [BuiXySeriesSpec(name: 'x³', x: (p) => p.\$1, y: (p) => p.\$2, color: BuiSeriesColor.fixed(Color(0xFF8839EF)))],
)''',
      builder: (BuildContext context, {int seed = 0}) {
        final factor = seed == 0 ? 1.0 : (0.8 + (seed % 5) * 0.15);
        final pts = _buildCurve((double x) => x * x * x * factor, -30, 30);
        return BuiXyChart<(double, double)>(
          data: BuiDataset.list(pts),
          yAxis: const BuiAxisConfig(
            scale: BuiScaleKind.symlog(base: 10.0, linearThreshold: 10.0),
            placement: BuiAxisPlacement.right,
            centeredZero: true,
            colorMode: BuiAxisColorMode.series,
            border: true,
          ),
          legend: const BuiLegendConfig.hidden(),
          series: <BuiXySeriesSpec<(double, double)>>[
            BuiXySeriesSpec<(double, double)>(
              name: 'x³',
              x: ((double, double) p) => p.$1,
              y: ((double, double) p) => p.$2,
              color: const BuiSeriesColor<(double, double)>.fixed(
                Color(0xFF8839EF),
              ),
            ),
          ],
        );
      },
    ),
    BuiChartExample(
      index: 10,
      id: 'table_legend',
      title: 'Table legend',
      description:
          'Calcs, sorting and right placement. Click to isolate, Ctrl-click to toggle.',
      codeSnippet: '''BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  legend: BuiLegendConfig.table(
    placement: BuiLegendPlacement.right,
    width: 220,
    calcs: BuiCalcSet.of([BuiCalc.min, BuiCalc.mean, BuiCalc.max]),
    sortBy: BuiLegendSort.calc(BuiCalc.mean),
    sortDesc: true,
  ),
  series: [...],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiXyChart<_Reading>(
        data: BuiDataset.list(_buildReadings(seed)),
        legend: BuiLegendConfig.table(
          placement: BuiLegendPlacement.right,
          width: 220.0,
          calcs: BuiCalcSet.of(const <BuiCalc>[
            BuiCalc.min,
            BuiCalc.mean,
            BuiCalc.max,
          ]),
          sortBy: const BuiLegendSort.calc(BuiCalc.mean),
          sortDesc: true,
        ),
        series: <BuiXySeriesSpec<_Reading>>[
          BuiXySeriesSpec<_Reading>(
            name: 'Load',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.load,
          ),
          BuiXySeriesSpec<_Reading>(
            name: 'Memory',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.memory,
          ),
          BuiXySeriesSpec<_Reading>(
            name: 'Humidity',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.humidity,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 11,
      id: 'tooltip_and_hiding',
      title: 'Tooltip and hiding',
      description: 'A reference line kept out of the legend and tooltip.',
      codeSnippet: '''BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  tooltip: BuiTooltipConfig.single(maxWidth: 180),
  series: [
    BuiXySeriesSpec(name: 'Load', x: (r) => r.temperature, y: (r) => r.load),
    BuiXySeriesSpec(
      name: 'Baseline',
      x: (r) => r.temperature,
      y: (_) => 45.0,
      show: BuiXyShowMode.lines,
      hideFrom: BuiHideFrom(tooltip: true, legend: true, viz: false),
    ),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiXyChart<_Reading>(
        data: BuiDataset.list(_buildReadings(seed)),
        tooltip: const BuiTooltipConfig.single(maxWidth: 180.0),
        series: <BuiXySeriesSpec<_Reading>>[
          BuiXySeriesSpec<_Reading>(
            name: 'Load',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.load,
          ),
          BuiXySeriesSpec<_Reading>(
            name: 'Baseline',
            x: (_Reading r) => r.temperature,
            y: (_) => 45.0,
            show: BuiXyShowMode.lines,
            hideFrom: const BuiHideFrom(
              tooltip: true,
              legend: true,
              viz: false,
            ),
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 12,
      id: 'sparkline',
      title: 'Sparkline',
      description: 'Everything but the line turned off.',
      defaultHeight: 80.0,
      codeSnippet: '''BuiXyChart<(double, double)>(
  data: BuiDataset.list(wave),
  show: BuiXyShowMode.lines,
  xAxis: BuiAxisConfig(placement: BuiAxisPlacement.hidden, grid: false),
  yAxis: BuiAxisConfig(placement: BuiAxisPlacement.hidden, grid: false),
  legend: BuiLegendConfig.hidden(),
  tooltip: BuiTooltipConfig.hidden(),
  series: [BuiXySeriesSpec(x: (p) => p.\$1, y: (p) => p.\$2)],
)''',
      builder: (BuildContext context, {int seed = 0}) {
        final phase = seed * 0.6;
        final pts = _buildCurve((double x) => math.sin(x / 3.0 + phase), 0, 29);
        return Center(
          child: SizedBox(
            width: 180.0,
            height: 52.0,
            child: BuiXyChart<(double, double)>(
              data: BuiDataset.list(pts),
              show: BuiXyShowMode.lines,
              xAxis: const BuiAxisConfig(
                placement: BuiAxisPlacement.hidden,
                grid: false,
              ),
              yAxis: const BuiAxisConfig(
                placement: BuiAxisPlacement.hidden,
                grid: false,
              ),
              legend: const BuiLegendConfig.hidden(),
              tooltip: const BuiTooltipConfig.hidden(),
              series: <BuiXySeriesSpec<(double, double)>>[
                BuiXySeriesSpec<(double, double)>(
                  x: ((double, double) p) => p.$1,
                  y: ((double, double) p) => p.$2,
                ),
              ],
            ),
          ),
        );
      },
    ),
    BuiChartExample(
      index: 13,
      id: 'formatting',
      title: 'Formatting',
      description: 'Custom tick text, fixed decimals, pinned range.',
      codeSnippet: '''BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  xAxis: BuiAxisConfig(label: 'Temperature', format: (v) => '\${v.toStringAsFixed(0)} °C'),
  yAxis: BuiAxisConfig(label: 'Load', decimals: 1, min: 0, max: 100),
  series: [BuiXySeriesSpec(name: 'Load', x: (r) => r.temperature, y: (r) => r.load)],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiXyChart<_Reading>(
        data: BuiDataset.list(_buildReadings(seed)),
        xAxis: BuiAxisConfig(
          label: 'Temperature',
          format: (double v) => '${v.toStringAsFixed(0)} °C',
        ),
        yAxis: const BuiAxisConfig(
          label: 'Load',
          decimals: 1,
          min: 0.0,
          max: 100.0,
        ),
        series: <BuiXySeriesSpec<_Reading>>[
          BuiXySeriesSpec<_Reading>(
            name: 'Load',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.load,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 14,
      id: 'series_from_a_loop',
      title: 'Series from a loop',
      description: 'One series per column, generated in view!.',
      codeSnippet: '''BuiXyChart<List<double>>(
  data: BuiDataset.list(hostRows),
  show: BuiXyShowMode.lines,
  series: [
    for (var col = 0; col < hosts.length; col++)
      BuiXySeriesSpec(name: hosts[col], x: (r) => r[0], y: (r) => r[col + 1]),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) {
        const hosts = <String>['host-a', 'host-b', 'host-c'];
        final shift = seed * 0.8;
        final hostRows = List<List<double>>.generate(40, (int idx) {
          final t = idx.toDouble();
          return <double>[
            t,
            math.sin((t + 0.0) / 4.0 + shift) * 30.0 + 50.0,
            math.sin((t + 2.0) / 4.0 + shift) * 30.0 + 50.0,
            math.sin((t + 4.0) / 4.0 + shift) * 30.0 + 50.0,
          ];
        });
        return BuiXyChart<List<double>>(
          data: BuiDataset.list(hostRows),
          show: BuiXyShowMode.lines,
          series: <BuiXySeriesSpec<List<double>>>[
            for (var col = 0; col < hosts.length; col++)
              BuiXySeriesSpec<List<double>>(
                name: hosts[col],
                x: (List<double> r) => r[0],
                y: (List<double> r) => r[col + 1],
              ),
          ],
        );
      },
    ),
    BuiChartExample(
      index: 15,
      id: 'shared_defaults',
      title: 'Shared defaults',
      description: 'Chart-wide styling with per-series overrides.',
      codeSnippet: '''BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  pointShape: BuiPointShape.square,
  pointSize: 6.0,
  pointStrokeWidth: 0.0,
  fillOpacity: 0.8,
  series: [
    BuiXySeriesSpec(name: 'Squares', x: (r) => r.temperature, y: (r) => r.load),
    BuiXySeriesSpec(name: 'Circles', x: (r) => r.temperature, y: (r) => r.memory,
      pointShape: BuiPointShape.circle, pointStrokeWidth: 1.0, fillOpacity: 0.2),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiXyChart<_Reading>(
        data: BuiDataset.list(_buildReadings(seed)),
        pointShape: BuiPointShape.square,
        pointSize: 6.0,
        pointStrokeWidth: 0.0,
        fillOpacity: 0.8,
        series: <BuiXySeriesSpec<_Reading>>[
          BuiXySeriesSpec<_Reading>(
            name: 'Squares',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.load,
          ),
          BuiXySeriesSpec<_Reading>(
            name: 'Circles',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.memory,
            pointShape: BuiPointShape.circle,
            pointStrokeWidth: 1.0,
            fillOpacity: 0.2,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 16,
      id: 'custom_gradient',
      title: 'Custom gradient',
      description: 'An inline gradient from a static colour list.',
      codeSnippet: '''BuiXyChart<Reading>(
  data: BuiDataset.list(readings),
  series: [
    BuiXySeriesSpec(
      name: 'Load',
      x: (r) => r.temperature,
      y: (r) => r.load,
      color: BuiSeriesColor.byValue((r) => r.memory, BuiChartColorRamp.gradient(heatColors)),
    ),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiXyChart<_Reading>(
        data: BuiDataset.list(_buildReadings(seed)),
        series: <BuiXySeriesSpec<_Reading>>[
          BuiXySeriesSpec<_Reading>(
            name: 'Load',
            x: (_Reading r) => r.temperature,
            y: (_Reading r) => r.load,
            color: BuiSeriesColor<_Reading>.byValue(
              (_Reading r) => r.memory,
              const BuiChartColorRamp.gradient(customHeat),
            ),
          ),
        ],
      ),
    ),
  ];
}

// ---------------------------------------------------------------------------
// 2. Heatmap — 14 runnable examples
// ---------------------------------------------------------------------------

List<BuiChartExample> buildHeatmapExamples() {
  const stdCalc = BuiHeatmapCalculation(
    xBuckets: BuiHeatmapBuckets.size(4.0 * _kMinute),
    yBuckets: BuiHeatmapBuckets.size(20.0),
    yScale: BuiHeatmapBucketScale.linear,
  );
  const days = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'latency',
      title: 'Latency over time',
      description:
          'Raw request samples, counted into 4-minute by 20 ms buckets.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: BuiHeatmapCalculation(
    xBuckets: BuiHeatmapBuckets.size(240000),
    yBuckets: BuiHeatmapBuckets.size(20),
  ),
  xAxis: BuiAxisConfig.time(),
  yAxis: BuiAxisConfig(label: 'ms'),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHeatmap<_Request>(
        data: BuiDataset.list(_buildRequests(seed)),
        x: (_Request r) => r.time,
        y: (_Request r) => r.latency,
        calculate: stdCalc,
        xAxis: BuiAxisConfig.time(),
        yAxis: const BuiAxisConfig(label: 'ms'),
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'log_buckets',
      title: 'Log buckets',
      description: 'Log2 latency buckets, 30 columns, Viridis.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: BuiHeatmapCalculation(
    xBuckets: BuiHeatmapBuckets.count(30),
    yBuckets: BuiHeatmapBuckets.size(4),
    yScale: BuiHeatmapBucketScale.log2,
  ),
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.viridis),
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHeatmap<_Request>(
        data: BuiDataset.list(_buildRequests(seed)),
        x: (_Request r) => r.time,
        y: (_Request r) => r.latency,
        calculate: const BuiHeatmapCalculation(
          xBuckets: BuiHeatmapBuckets.count(30),
          yBuckets: BuiHeatmapBuckets.size(4.0),
          yScale: BuiHeatmapBucketScale.log2,
        ),
        color: const BuiHeatmapColor.scheme(BuiHeatmapScheme.viridis),
        xAxis: BuiAxisConfig.time(),
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'prometheus',
      title: 'Histogram buckets',
      description: 'Prometheus-style bucket fields (le), one row per bucket.',
      codeSnippet: '''BuiHeatmap<List<double>>(
  data: BuiDataset.frame(prometheusFrame),
  bucketLayout: BuiHeatmapBucketLayout.le,
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.spectral),
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) {
        final frame = BuiDataFrame(
          names: const <String>[
            'time',
            '0.005',
            '0.01',
            '0.025',
            '0.05',
            '0.1',
            '+Inf',
          ],
          rows: List<List<double>>.generate(40, (int step) {
            final t = step.toDouble();
            final load = 30.0 + 20.0 * math.sin((t + seed) / 6.0);
            return <double>[
              _kT0 + t * _kMinute,
              load * 0.2,
              load * 0.9,
              load,
              load * 0.6,
              load * 0.25,
              2.0 + _upstreamNoise(step + seed * 17) * 3.0,
            ];
          }),
        );
        return BuiHeatmap<List<double>>(
          data: BuiDataset.frame(frame),
          bucketLayout: BuiHeatmapBucketLayout.le,
          color: const BuiHeatmapColor.scheme(BuiHeatmapScheme.spectral),
          xAxis: BuiAxisConfig.time(),
        );
      },
    ),
    BuiChartExample(
      index: 3,
      id: 'week',
      title: 'Cells with values',
      description:
          'One row per cell, values shown in every cell, gaps and rounded corners.',
      codeSnippet: '''BuiHeatmap<Slot>(
  data: BuiDataset.list(deploys),
  x: (s) => s.hour,
  y: (s) => s.day,
  value: (s) => s.deploys,
  showValue: BuiVisibilityMode.always,
  hideLe: double.negativeInfinity,
  cellGap: 3.0,
  cellRadius: 4.0,
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.greens),
)''',
      builder: (BuildContext context, {int seed = 0}) {
        final slots = <(double, double, double)>[];
        for (var d = 0; d < 7; d++) {
          for (var h = 8; h < 20; h++) {
            final busy = d < 5 ? 6.0 : 1.0;
            final count = (busy * _upstreamNoise(d * 31 + h + seed * 97))
                .roundToDouble();
            slots.add((d.toDouble(), h.toDouble(), count));
          }
        }
        return BuiHeatmap<(double, double, double)>(
          data: BuiDataset.list(slots),
          x: ((double, double, double) s) => s.$2,
          y: ((double, double, double) s) => s.$1,
          value: ((double, double, double) s) => s.$3,
          showValue: BuiVisibilityMode.always,
          hideLe: double.negativeInfinity,
          cellGap: 3.0,
          cellRadius: 4.0,
          color: const BuiHeatmapColor.scheme(BuiHeatmapScheme.greens),
          yAxis: BuiAxisConfig(
            reverse: true,
            format: (double d) {
              final idx = d.toInt();
              return (idx >= 0 && idx < days.length) ? days[idx] : '';
            },
          ),
          xAxis: BuiAxisConfig(
            format: (double h) => '${h.round().toString().padLeft(2, '0')}:00',
          ),
        );
      },
    ),
    BuiChartExample(
      index: 4,
      id: 'opacity',
      title: 'Opacity mode',
      description: 'One colour, stronger for higher counts.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  color: BuiHeatmapColor.opacity(Color(0xFF1E66F5), exponent: 0.5),
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHeatmap<_Request>(
        data: BuiDataset.list(_buildRequests(seed)),
        x: (_Request r) => r.time,
        y: (_Request r) => r.latency,
        calculate: stdCalc,
        color: const BuiHeatmapColor.opacity(Color(0xFF1E66F5), exponent: 0.5),
        xAxis: BuiAxisConfig.time(),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'turbo',
      title: '16 steps, no gap',
      description: 'Turbo quantised to 16 colours, cells touching.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.turbo, steps: 16),
  cellGap: 0.0,
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHeatmap<_Request>(
        data: BuiDataset.list(_buildRequests(seed)),
        x: (_Request r) => r.time,
        y: (_Request r) => r.latency,
        calculate: stdCalc,
        color: const BuiHeatmapColor.scheme(BuiHeatmapScheme.turbo, steps: 16),
        cellGap: 0.0,
        xAxis: BuiAxisConfig.time(),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'theme_scheme',
      title: 'Theme scheme',
      description: 'A colour scheme from your theme file.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  color: BuiHeatmapColor.theme(BuiChartScheme.greenYellowRed),
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHeatmap<_Request>(
        data: BuiDataset.list(_buildRequests(seed)),
        x: (_Request r) => r.time,
        y: (_Request r) => r.latency,
        calculate: stdCalc,
        color: const BuiHeatmapColor.theme(BuiChartScheme.greenYellowRed),
        xAxis: BuiAxisConfig.time(),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'tooltip_extras',
      title: 'Tooltip histogram',
      description:
          'The tooltip shows the whole column and where the value sits on the scale.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  tooltip: BuiHeatmapTooltip.single(yHistogram: true, colorScale: true),
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.magma),
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHeatmap<_Request>(
        data: BuiDataset.list(_buildRequests(seed)),
        x: (_Request r) => r.time,
        y: (_Request r) => r.latency,
        calculate: stdCalc,
        tooltip: const BuiHeatmapTooltip.single(
          yHistogram: true,
          colorScale: true,
        ),
        color: const BuiHeatmapColor.scheme(BuiHeatmapScheme.magma),
        xAxis: BuiAxisConfig.time(),
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'legend_right',
      title: 'Fixed colour range',
      description: 'Colours pinned to 0–40, legend on the right.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  legend: BuiHeatmapLegend.right(width: 120),
  colorMin: 0,
  colorMax: 40,
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.ylOrRd),
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHeatmap<_Request>(
        data: BuiDataset.list(_buildRequests(seed)),
        x: (_Request r) => r.time,
        y: (_Request r) => r.latency,
        calculate: stdCalc,
        legend: const BuiHeatmapLegend.right(width: 120.0),
        colorMin: 0.0,
        colorMax: 40.0,
        color: const BuiHeatmapColor.scheme(BuiHeatmapScheme.ylOrRd),
        xAxis: BuiAxisConfig.time(),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'filtered',
      title: 'Hidden cells',
      description: 'Cells with 3 or fewer, or 30 or more, are left out.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  hideLe: 3,
  hideGe: 30,
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.blues),
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHeatmap<_Request>(
        data: BuiDataset.list(_buildRequests(seed)),
        x: (_Request r) => r.time,
        y: (_Request r) => r.latency,
        calculate: stdCalc,
        hideLe: 3.0,
        hideGe: 30.0,
        color: const BuiHeatmapColor.scheme(BuiHeatmapScheme.blues),
        xAxis: BuiAxisConfig.time(),
      ),
    ),
    BuiChartExample(
      index: 10,
      id: 'exemplars',
      title: 'Exemplars',
      description: 'Individual samples marked over the buckets.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  exemplars: marks,
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) {
        final marks = <(double, double)>[
          for (var step = 0; step < 6; step++)
            (
              _kT0 + step * 20.0 * _kMinute + 5.0 * _kMinute,
              380.0 - step * 30.0,
            ),
        ];
        return BuiHeatmap<_Request>(
          data: BuiDataset.list(_buildRequests(seed)),
          x: (_Request r) => r.time,
          y: (_Request r) => r.latency,
          calculate: stdCalc,
          exemplars: marks,
          xAxis: BuiAxisConfig.time(),
        );
      },
    ),
    BuiChartExample(
      index: 11,
      id: 'zoom',
      title: 'Box zoom',
      description: 'Drag to zoom into both axes; on_select reports the range.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  selection: BuiSelectionMode.xy,
  onSelect: (range) => debugPrint('Selected \${range.y}'),
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          _HeatmapZoomBannerExample(seed: seed),
    ),
    BuiChartExample(
      index: 12,
      id: 'right_axis',
      title: 'Reversed y axis',
      description:
          'Largest buckets on top of the axis turned upside down, on the right.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.list(requests),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  yAxis: BuiAxisConfig(placement: BuiAxisPlacement.right, reverse: true, label: 'ms'),
  legend: BuiHeatmapLegend.hidden(),
  color: BuiHeatmapColor.scheme(BuiHeatmapScheme.cividis),
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHeatmap<_Request>(
        data: BuiDataset.list(_buildRequests(seed)),
        x: (_Request r) => r.time,
        y: (_Request r) => r.latency,
        calculate: stdCalc,
        yAxis: const BuiAxisConfig(
          placement: BuiAxisPlacement.right,
          reverse: true,
          label: 'ms',
        ),
        legend: const BuiHeatmapLegend.hidden(),
        color: const BuiHeatmapColor.scheme(BuiHeatmapScheme.cividis),
        xAxis: BuiAxisConfig.time(),
      ),
    ),
    BuiChartExample(
      index: 13,
      id: 'live',
      title: 'Live data',
      description: 'A signal as data: the heatmap redraws when it changes.',
      codeSnippet: '''BuiHeatmap<Request>(
  data: BuiDataset.listenable(requestsNotifier),
  x: (r) => r.time,
  y: (r) => r.latency,
  calculate: calc,
  xAxis: BuiAxisConfig.time(),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          _LiveHeatmapExample(seed: seed),
    ),
  ];
}

// ---------------------------------------------------------------------------
// 3. Barcode — 10 runnable examples
// ---------------------------------------------------------------------------

List<BuiChartExample> buildBarcodeExamples() {
  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'single',
      title: 'One distribution',
      description: 'One tick per value.',
      defaultHeight: 120.0,
      codeSnippet:
          '''BuiBarcode<Measure>(data: BuiDataset.list(data), value: (m) => m.value)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBarcode<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[('', 50.0, 12.0)],
            120,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'groups',
      title: 'Per plant',
      description: 'One row of ticks per group.',
      defaultHeight: 224.0,
      codeSnippet: '''BuiBarcode<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBarcode<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Plant A', 40.0, 6.0),
              ('Plant B', 52.0, 10.0),
              ('Plant C', 47.0, 3.0),
            ],
            80,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'thick',
      title: 'Thicker ticks',
      description: 'Wider ticks in one colour.',
      defaultHeight: 160.0,
      codeSnippet: '''BuiBarcode<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  tickWidth: 3.0,
  color: Color(0xFF8839EF),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBarcode<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Before', 12.0, 2.0),
              ('After', 9.0, 1.5),
            ],
            60,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        tickWidth: 3.0,
        color: const Color(0xFF8839EF),
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'weekdays',
      title: 'Hairline ticks',
      description: 'Two hundred values per group drawn with 1px ticks.',
      defaultHeight: 160.0,
      codeSnippet: '''BuiBarcode<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  tickWidth: 1.0,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBarcode<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Weekday', 35.0, 8.0),
              ('Weekend', 50.0, 15.0),
            ],
            200,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        tickWidth: 1.0,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'latency',
      title: 'Labelled axis',
      description: 'Request latencies in orange with an axis label.',
      defaultHeight: 130.0,
      codeSnippet: '''BuiBarcode<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  color: Color(0xFFFE640B),
  xAxis: BuiAxisConfig(label: 'Latency (ms)'),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBarcode<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[('', 180.0, 40.0)],
            300,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        color: const Color(0xFFFE640B),
        xAxis: const BuiAxisConfig(label: 'Latency (ms)'),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'regions',
      title: 'Five regions',
      description: 'Five rows of ticks, one per sales region.',
      defaultHeight: 256.0,
      codeSnippet: '''BuiBarcode<Measure>(
  data: BuiDataset.list(regionsData),
  value: (m) => m.value,
  group: (m) => m.group,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBarcode<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('North', 62.0, 9.0),
              ('South', 71.0, 6.0),
              ('East', 55.0, 12.0),
              ('West', 68.0, 8.0),
              ('Central', 60.0, 4.0),
            ],
            50,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'quiet',
      title: 'No tooltip',
      description: 'Day and night readings with the tooltip hidden.',
      defaultHeight: 160.0,
      codeSnippet: '''BuiBarcode<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  tooltip: BuiTooltipConfig.hidden(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBarcode<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Day', 22.0, 3.0),
              ('Night', 17.0, 4.0),
            ],
            90,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'sparse',
      title: 'Few values',
      description: 'Fifteen wide ticks show a small sample.',
      defaultHeight: 120.0,
      codeSnippet: '''BuiBarcode<Measure>(
  data: BuiDataset.list(pilot),
  value: (m) => m.value,
  tickWidth: 6.0,
  color: Color(0xFFDF8E1D),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBarcode<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[('Pilot', 74.0, 10.0)],
            15,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        tickWidth: 6.0,
        color: const Color(0xFFDF8E1D),
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'scores',
      title: 'Exam scores',
      description: 'Four subjects compared on one labelled axis.',
      defaultHeight: 224.0,
      codeSnippet: '''BuiBarcode<Measure>(
  data: BuiDataset.list(scores),
  value: (m) => m.value,
  group: (m) => m.group,
  xAxis: BuiAxisConfig(label: 'Score'),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBarcode<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Maths', 64.0, 14.0),
              ('Physics', 58.0, 12.0),
              ('Art', 75.0, 9.0),
              ('History', 69.0, 11.0),
            ],
            70,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        xAxis: const BuiAxisConfig(label: 'Score'),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'dense',
      title: 'Six hundred values',
      description: 'A dense standard-normal sample in green.',
      defaultHeight: 140.0,
      codeSnippet: '''BuiBarcode<Measure>(
  data: BuiDataset.list(normalSample),
  value: (m) => m.value,
  tickWidth: 1.0,
  color: Color(0xFF40A02B),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBarcode<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[('', 0.0, 1.0)],
            600,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        tickWidth: 1.0,
        color: const Color(0xFF40A02B),
      ),
    ),
  ];
}

// ---------------------------------------------------------------------------
// 4. Beeswarm — 10 runnable examples
// ---------------------------------------------------------------------------

List<BuiChartExample> buildBeeswarmExamples() {
  List<_Measure> salaries(int seed) => _buildMeasures(
    const <(String, double, double)>[
      ('Design', 82.0, 14.0),
      ('Engineering', 105.0, 20.0),
      ('Sales', 76.0, 18.0),
      ('Support', 58.0, 9.0),
    ],
    45,
    seed,
  );

  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'groups',
      title: 'Treatment groups',
      description: 'Every value as a dot, pushed apart so none overlap.',
      codeSnippet: '''BuiBeeswarm<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBeeswarm<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Control', 50.0, 8.0),
              ('Dose 1', 56.0, 9.0),
              ('Dose 2', 63.0, 7.0),
            ],
            70,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'single',
      title: 'One group',
      description: 'Response times without groups.',
      codeSnippet: '''BuiBeeswarm<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  pointSize: 4.0,
  xAxis: BuiAxisConfig(label: 'Response time (ms)'),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBeeswarm<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[('', 120.0, 25.0)],
            150,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        pointSize: 4.0,
        xAxis: const BuiAxisConfig(label: 'Response time (ms)'),
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'platforms',
      title: 'With legend',
      description: 'App ratings per platform.',
      codeSnippet: '''BuiBeeswarm<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  legend: BuiLegendConfig.list(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBeeswarm<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('iOS', 4.2, 0.4),
              ('Android', 3.9, 0.6),
            ],
            60,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        legend: const BuiLegendConfig.list(),
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'teams',
      title: 'Legend on the right',
      description: 'Salaries by team with a list legend beside the plot.',
      codeSnippet: '''BuiBeeswarm<Measure>(
  data: BuiDataset.list(salaries),
  value: (m) => m.value,
  group: (m) => m.group,
  legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBeeswarm<_Measure>(
        data: BuiDataset.list(salaries(seed)),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'no_legend',
      title: 'Hidden legend',
      description: 'The same salaries without a legend and with an axis label.',
      codeSnippet: '''BuiBeeswarm<Measure>(
  data: BuiDataset.list(salaries),
  value: (m) => m.value,
  group: (m) => m.group,
  legend: BuiLegendConfig.hidden(),
  xAxis: BuiAxisConfig(label: 'Salary (k\$)'),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBeeswarm<_Measure>(
        data: BuiDataset.list(salaries(seed)),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        legend: const BuiLegendConfig.hidden(),
        xAxis: const BuiAxisConfig(label: 'Salary (k\$)'),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'big_dots',
      title: 'Large dots',
      description: 'Twenty-five large dots per cohort.',
      codeSnippet: '''BuiBeeswarm<Measure>(
  data: BuiDataset.list(cohorts),
  value: (m) => m.value,
  group: (m) => m.group,
  pointSize: 7.0,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBeeswarm<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Cohort 1', 30.0, 6.0),
              ('Cohort 2', 38.0, 5.0),
            ],
            25,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        pointSize: 7.0,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'fine_dots',
      title: 'Tiny dots',
      description: 'Four hundred 2px dots in one swarm.',
      codeSnippet: '''BuiBeeswarm<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  pointSize: 2.0,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBeeswarm<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[('', 500.0, 90.0)],
            400,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        pointSize: 2.0,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'quiet',
      title: 'No tooltip',
      description: 'Before and after readings with the tooltip hidden.',
      codeSnippet: '''BuiBeeswarm<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  tooltip: BuiTooltipConfig.hidden(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBeeswarm<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Before', 8.2, 1.1),
              ('After', 6.9, 0.9),
            ],
            80,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'heights',
      title: 'Two populations',
      description: 'Heights in centimetres with a right-hand legend.',
      codeSnippet: '''BuiBeeswarm<Measure>(
  data: BuiDataset.list(heights),
  value: (m) => m.value,
  group: (m) => m.group,
  xAxis: BuiAxisConfig(label: 'Height (cm)'),
  legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBeeswarm<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Women', 165.0, 7.0),
              ('Men', 178.0, 8.0),
            ],
            100,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        xAxis: const BuiAxisConfig(label: 'Height (cm)'),
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'seasons',
      title: 'Five seasons',
      description: 'Daily temperatures in five seasons, drawn with small dots.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiBeeswarm<Measure>(
  data: BuiDataset.list(seasons),
  value: (m) => m.value,
  group: (m) => m.group,
  pointSize: 3.0,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiBeeswarm<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Winter', 4.0, 3.0),
              ('Spring', 13.0, 4.0),
              ('Summer', 24.0, 3.0),
              ('Autumn', 14.0, 4.0),
              ('Monsoon', 21.0, 2.0),
            ],
            40,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        pointSize: 3.0,
      ),
    ),
  ];
}

// ---------------------------------------------------------------------------
// 5. Ridgeline — 10 runnable examples
// ---------------------------------------------------------------------------

List<BuiChartExample> buildRidgelineExamples() {
  List<_Measure> months(int seed) {
    const names = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final specs = <(String, double, double)>[
      for (var i = 0; i < names.length; i++)
        (
          names[i],
          12.0 - 10.0 * math.cos(i / 12.0 * math.pi * 2.0 - 0.5),
          3.0 + (i % 3),
        ),
    ];
    return _buildMeasures(specs, 120, seed);
  }

  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'temperatures',
      title: 'Temperatures by month',
      description: 'One density curve per month, overlapping.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRidgeline<Measure>(
  data: BuiDataset.list(months),
  value: (m) => m.value,
  group: (m) => m.group,
  xAxis: BuiAxisConfig(label: '°C'),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiRidgeline<_Measure>(
        data: BuiDataset.list(months(seed)),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        xAxis: const BuiAxisConfig(label: '°C'),
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'tight',
      title: 'Less overlap',
      description: 'overlap 0.9 and opaque fills.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRidgeline<Measure>(
  data: BuiDataset.list(months),
  value: (m) => m.value,
  group: (m) => m.group,
  overlap: 0.9,
  fillOpacity: 0.9,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiRidgeline<_Measure>(
        data: BuiDataset.list(months(seed)),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        overlap: 0.9,
        fillOpacity: 0.9,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'smooth',
      title: 'Wide bandwidth',
      description: 'A fixed 5-unit bandwidth smooths the curves.',
      codeSnippet: '''BuiRidgeline<Measure>(
  data: BuiDataset.list(sizes),
  value: (m) => m.value,
  group: (m) => m.group,
  bandwidth: 5.0,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiRidgeline<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Small', 20.0, 4.0),
              ('Medium', 35.0, 6.0),
              ('Large', 55.0, 10.0),
            ],
            150,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        bandwidth: 5.0,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'faint',
      title: 'Translucent fills',
      description: 'Fill opacity 0.4 lets overlapping curves show through.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRidgeline<Measure>(
  data: BuiDataset.list(months),
  value: (m) => m.value,
  group: (m) => m.group,
  fillOpacity: 0.4,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiRidgeline<_Measure>(
        data: BuiDataset.list(months(seed)),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        fillOpacity: 0.4,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'spaced',
      title: 'Separated rows',
      description: 'overlap 0.2 keeps each month in its own band.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRidgeline<Measure>(
  data: BuiDataset.list(months),
  value: (m) => m.value,
  group: (m) => m.group,
  overlap: 0.2,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiRidgeline<_Measure>(
        data: BuiDataset.list(months(seed)),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        overlap: 0.2,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'exams',
      title: 'Exam scores',
      description: 'Four classes with a 3-point bandwidth and a labelled axis.',
      codeSnippet: '''BuiRidgeline<Measure>(
  data: BuiDataset.list(classes),
  value: (m) => m.value,
  group: (m) => m.group,
  bandwidth: 3.0,
  xAxis: BuiAxisConfig(label: 'Score'),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiRidgeline<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Class A', 62.0, 12.0),
              ('Class B', 70.0, 9.0),
              ('Class C', 55.0, 15.0),
              ('Class D', 78.0, 7.0),
            ],
            100,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        bandwidth: 3.0,
        xAxis: const BuiAxisConfig(label: 'Score'),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'quiet',
      title: 'No tooltip',
      description: 'Before and after curves with the tooltip hidden.',
      defaultHeight: 200.0,
      codeSnippet: '''BuiRidgeline<Measure>(
  data: BuiDataset.list(data),
  value: (m) => m.value,
  group: (m) => m.group,
  tooltip: BuiTooltipConfig.hidden(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiRidgeline<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Before', 40.0, 8.0),
              ('After', 33.0, 5.0),
            ],
            200,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'narrow',
      title: 'Narrow bandwidth',
      description:
          'A 0.8 bandwidth keeps the sharp peaks of two commute hours.',
      defaultHeight: 224.0,
      codeSnippet: '''BuiRidgeline<Measure>(
  data: BuiDataset.list(commute),
  value: (m) => m.value,
  group: (m) => m.group,
  bandwidth: 0.8,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiRidgeline<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Morning', 8.0, 1.0),
              ('Evening', 18.0, 2.0),
            ],
            250,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        bandwidth: 0.8,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'ages',
      title: 'Customer ages',
      description: 'Five plans with overlap 0.6.',
      defaultHeight: 300.0,
      codeSnippet: '''BuiRidgeline<Measure>(
  data: BuiDataset.list(plans),
  value: (m) => m.value,
  group: (m) => m.group,
  overlap: 0.6,
  xAxis: BuiAxisConfig(label: 'Age'),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiRidgeline<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Free', 24.0, 6.0),
              ('Basic', 32.0, 8.0),
              ('Pro', 38.0, 7.0),
              ('Team', 41.0, 9.0),
              ('Enterprise', 47.0, 8.0),
            ],
            130,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        overlap: 0.6,
        xAxis: const BuiAxisConfig(label: 'Age'),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'stacked',
      title: 'Heavy overlap',
      description: 'overlap 1.2 piles the curves on top of each other.',
      defaultHeight: 256.0,
      codeSnippet: '''BuiRidgeline<Measure>(
  data: BuiDataset.list(days),
  value: (m) => m.value,
  group: (m) => m.group,
  overlap: 1.2,
  fillOpacity: 0.7,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiRidgeline<_Measure>(
        data: BuiDataset.list(
          _buildMeasures(
            const <(String, double, double)>[
              ('Mon', 30.0, 6.0),
              ('Tue', 34.0, 6.0),
              ('Wed', 40.0, 7.0),
            ],
            180,
            seed,
          ),
        ),
        value: (_Measure m) => m.value,
        group: (_Measure m) => m.group,
        overlap: 1.2,
        fillOpacity: 0.7,
      ),
    ),
  ];
}

// ---------------------------------------------------------------------------
// 6. Horizon — 10 runnable examples
// ---------------------------------------------------------------------------

@immutable
class _HorizonTick {
  const _HorizonTick({
    required this.time,
    required this.cpu,
    required this.memory,
    required this.latency,
  });

  final double time;
  final double cpu;
  final double memory;
  final double latency;
}

List<_HorizonTick> _buildHorizonTicks(int seed) {
  final shift = seed * 1337;
  return List<_HorizonTick>.generate(300, (int index) {
    final t = index.toDouble();
    final s = math.sin(t / 70.0 + seed * 0.3);
    return _HorizonTick(
      time: _kT0 + t * _kMinute,
      cpu:
          30.0 * math.sin(t / 20.0 + seed * 0.4) +
          15.0 * _upstreamNormal(index + shift),
      memory:
          20.0 * math.cos(t / 45.0 + seed * 0.2) +
          8.0 * _upstreamNormal(index + 500 + shift),
      latency: 40.0 * (s * s * s) + 6.0 * _upstreamNormal(index + 900 + shift),
    );
  });
}

List<BuiChartExample> buildHorizonExamples() {
  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'servers',
      title: 'Three metrics',
      description:
          'Each row folds its values into 3 bands; darker means further from zero, red is below zero.',
      defaultHeight: 224.0,
      codeSnippet: '''BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  xAxis: BuiAxisConfig.time(),
  series: [
    BuiTrendSeriesSpec(name: 'CPU Δ', y: (t) => t.cpu),
    BuiTrendSeriesSpec(name: 'Memory Δ', y: (t) => t.memory),
    BuiTrendSeriesSpec(name: 'Latency Δ', y: (t) => t.latency),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiHorizon<_HorizonTick>(
            data: BuiDataset.list(_buildHorizonTicks(seed)),
            x: (_HorizonTick t) => t.time,
            xAxis: BuiAxisConfig.time(),
            series: <BuiTrendSeriesSpec<_HorizonTick>>[
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'CPU Δ',
                y: (_HorizonTick t) => t.cpu,
              ),
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Memory Δ',
                y: (_HorizonTick t) => t.memory,
              ),
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Latency Δ',
                y: (_HorizonTick t) => t.latency,
              ),
            ],
          ),
    ),
    BuiChartExample(
      index: 1,
      id: 'more_bands',
      title: 'Five bands',
      description: 'More bands fit a wider range in the same height.',
      defaultHeight: 170.0,
      codeSnippet: '''BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  bands: 5,
  xAxis: BuiAxisConfig.time(),
  series: [
    BuiTrendSeriesSpec(name: 'CPU Δ', y: (t) => t.cpu),
    BuiTrendSeriesSpec(name: 'Latency Δ', y: (t) => t.latency),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiHorizon<_HorizonTick>(
            data: BuiDataset.list(_buildHorizonTicks(seed)),
            x: (_HorizonTick t) => t.time,
            bands: 5,
            xAxis: BuiAxisConfig.time(),
            series: <BuiTrendSeriesSpec<_HorizonTick>>[
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'CPU Δ',
                y: (_HorizonTick t) => t.cpu,
              ),
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Latency Δ',
                y: (_HorizonTick t) => t.latency,
              ),
            ],
          ),
    ),
    BuiChartExample(
      index: 2,
      id: 'colours',
      title: 'Custom colours',
      description: 'Blue above zero, orange below.',
      defaultHeight: 140.0,
      codeSnippet: '''BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  positive: Color(0xFF1E66F5),
  negative: Color(0xFFFE640B),
  xAxis: BuiAxisConfig.time(),
  series: [BuiTrendSeriesSpec(name: 'Memory Δ', y: (t) => t.memory)],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiHorizon<_HorizonTick>(
            data: BuiDataset.list(_buildHorizonTicks(seed)),
            x: (_HorizonTick t) => t.time,
            positive: const Color(0xFF1E66F5),
            negative: const Color(0xFFFE640B),
            xAxis: BuiAxisConfig.time(),
            series: <BuiTrendSeriesSpec<_HorizonTick>>[
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Memory Δ',
                y: (_HorizonTick t) => t.memory,
              ),
            ],
          ),
    ),
    BuiChartExample(
      index: 3,
      id: 'single',
      title: 'One metric',
      description: 'A single compact row for CPU.',
      defaultHeight: 110.0,
      codeSnippet: '''BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  xAxis: BuiAxisConfig.time(),
  series: [BuiTrendSeriesSpec(name: 'CPU Δ', y: (t) => t.cpu)],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiHorizon<_HorizonTick>(
            data: BuiDataset.list(_buildHorizonTicks(seed)),
            x: (_HorizonTick t) => t.time,
            xAxis: BuiAxisConfig.time(),
            series: <BuiTrendSeriesSpec<_HorizonTick>>[
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'CPU Δ',
                y: (_HorizonTick t) => t.cpu,
              ),
            ],
          ),
    ),
    BuiChartExample(
      index: 4,
      id: 'two_bands',
      title: 'Two bands',
      description: 'Fewer bands give a lighter, simpler fold.',
      defaultHeight: 170.0,
      codeSnippet: '''BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  bands: 2,
  xAxis: BuiAxisConfig.time(),
  series: [
    BuiTrendSeriesSpec(name: 'Memory Δ', y: (t) => t.memory),
    BuiTrendSeriesSpec(name: 'Latency Δ', y: (t) => t.latency),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiHorizon<_HorizonTick>(
            data: BuiDataset.list(_buildHorizonTicks(seed)),
            x: (_HorizonTick t) => t.time,
            bands: 2,
            xAxis: BuiAxisConfig.time(),
            series: <BuiTrendSeriesSpec<_HorizonTick>>[
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Memory Δ',
                y: (_HorizonTick t) => t.memory,
              ),
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Latency Δ',
                y: (_HorizonTick t) => t.latency,
              ),
            ],
          ),
    ),
    BuiChartExample(
      index: 5,
      id: 'green_purple',
      title: 'Green and purple',
      description: 'Green above zero, purple below, for two rows.',
      defaultHeight: 170.0,
      codeSnippet: '''BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  positive: Color(0xFF40A02B),
  negative: Color(0xFF8839EF),
  xAxis: BuiAxisConfig.time(),
  series: [
    BuiTrendSeriesSpec(name: 'CPU Δ', y: (t) => t.cpu),
    BuiTrendSeriesSpec(name: 'Memory Δ', y: (t) => t.memory),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiHorizon<_HorizonTick>(
            data: BuiDataset.list(_buildHorizonTicks(seed)),
            x: (_HorizonTick t) => t.time,
            positive: const Color(0xFF40A02B),
            negative: const Color(0xFF8839EF),
            xAxis: BuiAxisConfig.time(),
            series: <BuiTrendSeriesSpec<_HorizonTick>>[
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'CPU Δ',
                y: (_HorizonTick t) => t.cpu,
              ),
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Memory Δ',
                y: (_HorizonTick t) => t.memory,
              ),
            ],
          ),
    ),
    BuiChartExample(
      index: 6,
      id: 'fine_bands',
      title: 'Eight bands',
      description: 'Eight bands squeeze a wide range into a thin row.',
      defaultHeight: 110.0,
      codeSnippet: '''BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  bands: 8,
  xAxis: BuiAxisConfig.time(),
  series: [BuiTrendSeriesSpec(name: 'Latency Δ', y: (t) => t.latency)],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiHorizon<_HorizonTick>(
            data: BuiDataset.list(_buildHorizonTicks(seed)),
            x: (_HorizonTick t) => t.time,
            bands: 8,
            xAxis: BuiAxisConfig.time(),
            series: <BuiTrendSeriesSpec<_HorizonTick>>[
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Latency Δ',
                y: (_HorizonTick t) => t.latency,
              ),
            ],
          ),
    ),
    BuiChartExample(
      index: 7,
      id: 'recent',
      title: 'Recent window',
      description:
          'Only the last 80 minutes of the three metrics, in four bands.',
      defaultHeight: 224.0,
      codeSnippet: '''BuiHorizon<Tick>(
  data: BuiDataset.list(ticks.sublist(220)),
  x: (t) => t.time,
  bands: 4,
  xAxis: BuiAxisConfig.time(),
  series: [...],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiHorizon<_HorizonTick>(
            data: BuiDataset.list(_buildHorizonTicks(seed).sublist(220)),
            x: (_HorizonTick t) => t.time,
            bands: 4,
            xAxis: BuiAxisConfig.time(),
            series: <BuiTrendSeriesSpec<_HorizonTick>>[
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'CPU Δ',
                y: (_HorizonTick t) => t.cpu,
              ),
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Memory Δ',
                y: (_HorizonTick t) => t.memory,
              ),
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Latency Δ',
                y: (_HorizonTick t) => t.latency,
              ),
            ],
          ),
    ),
    BuiChartExample(
      index: 8,
      id: 'teal_red',
      title: 'Teal and red',
      description: 'Four bands with teal above zero and red below.',
      defaultHeight: 150.0,
      codeSnippet: '''BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  bands: 4,
  positive: Color(0xFF179299),
  negative: Color(0xFFD20F39),
  xAxis: BuiAxisConfig.time(),
  series: [...],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiHorizon<_HorizonTick>(
            data: BuiDataset.list(_buildHorizonTicks(seed)),
            x: (_HorizonTick t) => t.time,
            bands: 4,
            positive: const Color(0xFF179299),
            negative: const Color(0xFFD20F39),
            xAxis: BuiAxisConfig.time(),
            series: <BuiTrendSeriesSpec<_HorizonTick>>[
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Latency Δ',
                y: (_HorizonTick t) => t.latency,
              ),
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'CPU Δ',
                y: (_HorizonTick t) => t.cpu,
              ),
            ],
          ),
    ),
    BuiChartExample(
      index: 9,
      id: 'tall',
      title: 'Tall rows',
      description: 'Six bands in taller rows for three metrics.',
      defaultHeight: 320.0,
      codeSnippet: '''BuiHorizon<Tick>(
  data: BuiDataset.list(ticks),
  x: (t) => t.time,
  bands: 6,
  xAxis: BuiAxisConfig.time(),
  series: [...],
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiHorizon<_HorizonTick>(
            data: BuiDataset.list(_buildHorizonTicks(seed)),
            x: (_HorizonTick t) => t.time,
            bands: 6,
            xAxis: BuiAxisConfig.time(),
            series: <BuiTrendSeriesSpec<_HorizonTick>>[
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'CPU Δ',
                y: (_HorizonTick t) => t.cpu,
              ),
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Memory Δ',
                y: (_HorizonTick t) => t.memory,
              ),
              BuiTrendSeriesSpec<_HorizonTick>(
                name: 'Latency Δ',
                y: (_HorizonTick t) => t.latency,
              ),
            ],
          ),
    ),
  ];
}
