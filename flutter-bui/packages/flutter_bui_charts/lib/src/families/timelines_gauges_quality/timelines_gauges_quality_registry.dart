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
import 'bui_bar_gauge.dart';
import 'bui_gauge.dart';
import 'bui_gauge_options.dart';
import 'bui_quality_charts.dart';
import 'bui_stat.dart';
import 'bui_timeline_engine.dart';
import 'timelines_gauges_quality_docs.dart';

const double _kT0 = 1729000000000.0;
const double _kMinute = 60000.0;
const double _kHour = 3600000.0;
const double _kDay = 86400000.0;

double _lcgNoise(int seed) {
  final rng = BuiSeededRng(seed);
  return rng.nextDouble();
}

// ============================================================================
// Synthetic sample models & deterministic generators (matching gallery/*.rs)
// ============================================================================

@immutable
class _ServiceCheck {
  const _ServiceCheck({
    required this.time,
    required this.api,
    required this.web,
    required this.db,
    required this.queue,
  });

  final double time;
  final String api;
  final String web;
  final String db;
  final String queue;
}

String _pickServiceState(int seed) {
  final r = _lcgNoise(seed);
  if (r < 0.75) return 'OK';
  if (r < 0.92) return 'WARN';
  return 'DOWN';
}

List<_ServiceCheck> _buildServiceChecks({int seed = 0}) {
  final salt = seed * 997;
  return List<_ServiceCheck>.generate(48, (int step) {
    final slow = step ~/ 4;
    return _ServiceCheck(
      time: _kT0 + step * 5.0 * _kMinute,
      api: _pickServiceState(salt + slow * 11 + 1),
      web: _pickServiceState(salt + slow * 13 + 2),
      db: _pickServiceState(salt + slow * 17 + 3),
      queue: _pickServiceState(salt + slow * 19 + 4),
    );
  });
}

@immutable
class _TimelineReading {
  const _TimelineReading({
    required this.time,
    required this.cpu,
    required this.memory,
    required this.disk,
    required this.online,
  });

  final double time;
  final double cpu;
  final double memory;
  final double disk;
  final bool online;
}

List<_TimelineReading> _buildTimelineReadings({int seed = 0}) {
  final rng = BuiSeededRng(seed);
  final phase = seed == 0 ? 0.0 : rng.nextRange(0.0, math.pi * 2.0);
  final gapStart = seed == 0 ? 20 : rng.nextInt(32) + 8;
  final offStart = seed == 0 ? 30 : rng.nextInt(36) + 10;
  return List<_TimelineReading>.generate(60, (int step) {
    final t = step.toDouble();
    final cpu =
        ((40.0 + 35.0 * math.sin(t / 8.0 + phase)) / 10.0).round() * 10.0;
    final mem =
        50.0 +
        (t / 3.0).floor() * 2.0 +
        (seed == 0 ? 0.0 : rng.nextRange(-5.0, 5.0));
    final disk = (step >= gapStart && step < gapStart + 6)
        ? double.nan
        : 30.0 + (t / 10.0).floor() * 15.0;
    return _TimelineReading(
      time: _kT0 + t * 2.0 * _kMinute,
      cpu: cpu.clamp(0.0, 100.0),
      memory: mem.clamp(0.0, 100.0),
      disk: disk,
      online: !(step >= offStart && step < offStart + 8),
    );
  });
}

BuiDataFrame _buildFleetFrame({int seed = 0}) {
  final salt = seed * 313;
  double level(int s, int step) =>
      (_lcgNoise(salt + s + step ~/ 5) * 3.0).floorToDouble();
  return BuiDataFrame(
    names: const <String>['time', 'eu-west', 'us-east', 'ap-south'],
    rows: List<List<double>>.generate(
      40,
      (int step) => <double>[
        _kT0 + step * _kMinute,
        level(1, step),
        level(50, step),
        level(100, step),
      ],
    ),
  );
}

final BuiValueMappings _kServiceStateMappings = const BuiValueMappings.empty()
    .value('OK', 'OK', const Color(0xFF40A02B))
    .value('WARN', 'Degraded', const Color(0xFFDF8E1D))
    .value('DOWN', 'Down', const Color(0xFFD20F39));

final BuiValueMappings _kOnlineMappings = const BuiValueMappings.empty()
    .special(BuiSpecialMatch.trueValue, 'Online', const Color(0xFF1E66F5))
    .special(BuiSpecialMatch.falseValue, 'Offline', const Color(0xFF9CA0B0));

const BuiThresholds _kTimelineThresholds =
    BuiThresholds.absolute(<(double, Color)>[
      (double.negativeInfinity, Color(0xFF40A02B)),
      (50.0, Color(0xFFDF8E1D)),
      (70.0, Color(0xFFD20F39)),
    ]);

@immutable
class _DiskMount {
  const _DiskMount(this.mount, this.used);
  final String mount;
  final double used;
}

List<_DiskMount> _buildDiskMounts({int seed = 0}) {
  const base = <_DiskMount>[
    _DiskMount('/', 42.0),
    _DiskMount('/home', 67.0),
    _DiskMount('/var', 88.0),
    _DiskMount('/tmp', 12.0),
    _DiskMount('/data', 95.0),
  ];
  if (seed == 0) return base;
  final rng = BuiSeededRng(seed);
  return <_DiskMount>[
    for (final d in base)
      _DiskMount(d.mount, rng.nextRange(8.0, 98.0).roundToDouble()),
  ];
}

BuiDataFrame _buildServicesFrame({int seed = 0}) {
  const baseRows = <List<double>>[
    <double>[120.0, 340.0, 80.0, 12.0],
    <double>[180.0, 310.0, 95.0, 20.0],
    <double>[240.0, 290.0, 70.0, 15.0],
    <double>[210.0, 360.0, 110.0, 18.0],
  ];
  if (seed == 0) {
    return const BuiDataFrame(
      names: <String>['api', 'web', 'worker', 'cron'],
      rows: baseRows,
    );
  }
  final rng = BuiSeededRng(seed);
  return BuiDataFrame(
    names: const <String>['api', 'web', 'worker', 'cron'],
    rows: <List<double>>[
      for (final r in baseRows)
        <double>[
          for (final v in r)
            (v * rng.nextRange(0.65, 1.25)).clamp(5.0, 395.0).roundToDouble(),
        ],
    ],
  );
}

const BuiThresholds _kLoad85Thresholds =
    BuiThresholds.absolute(<(double, Color)>[
      (double.negativeInfinity, Color(0xFF40A02B)),
      (60.0, Color(0xFFDF8E1D)),
      (85.0, Color(0xFFD20F39)),
    ]);

const BuiThresholds _kPct85Thresholds =
    BuiThresholds.percentage(<(double, Color)>[
      (double.negativeInfinity, Color(0xFF40A02B)),
      (60.0, Color(0xFFDF8E1D)),
      (85.0, Color(0xFFD20F39)),
    ]);

const BuiThresholds _kHeatThresholds = BuiThresholds.absolute(<(double, Color)>[
  (double.negativeInfinity, Color(0xFF1E66F5)),
  (40.0, Color(0xFF40A02B)),
  (60.0, Color(0xFFDF8E1D)),
  (75.0, Color(0xFFD20F39)),
]);

@immutable
class _StatusProbe {
  const _StatusProbe({
    required this.time,
    required this.api,
    required this.web,
    required this.db,
    required this.cache,
  });

  final double time;
  final String api;
  final String web;
  final String db;
  final String cache;
}

String _pickProbeState(int seed) {
  final r = _lcgNoise(seed);
  if (r < 0.70) return 'OK';
  if (r < 0.90) return 'WARN';
  return 'DOWN';
}

List<_StatusProbe> _buildStatusProbes(int count, {int seed = 0}) {
  final salt = seed * 617;
  return List<_StatusProbe>.generate(count, (int step) {
    return _StatusProbe(
      time: _kT0 + step * _kHour,
      api: _pickProbeState(salt + step * 7 + 1),
      web: _pickProbeState(salt + step * 11 + 2),
      db: _pickProbeState(salt + step * 13 + 3),
      cache: _pickProbeState(salt + step * 17 + 4),
    );
  });
}

@immutable
class _StatusHost {
  const _StatusHost({
    required this.time,
    required this.cpu,
    required this.memory,
    required this.up,
  });

  final double time;
  final double cpu;
  final double memory;
  final bool up;
}

List<_StatusHost> _buildStatusHosts({int seed = 0}) {
  final salt = seed * 409;
  return List<_StatusHost>.generate(16, (int step) {
    final t = step.toDouble();
    return _StatusHost(
      time: _kT0 + t * _kHour,
      cpu: (55.0 + 40.0 * math.sin(t / 2.5 + seed * 0.4)).roundToDouble().clamp(
        0.0,
        100.0,
      ),
      memory: (40.0 + t * 3.5 + _lcgNoise(salt + step) * 10.0)
          .roundToDouble()
          .clamp(0.0, 100.0),
      up: _lcgNoise(salt + step * 31 + 5) > 0.2,
    );
  });
}

BuiDataFrame _buildStatusRegionsFrame({int seed = 0}) {
  final salt = seed * 211;
  double lvl(int s, int step) =>
      (_lcgNoise(salt + s * 97 + step) * 100.0).roundToDouble();
  return BuiDataFrame(
    names: const <String>['time', 'eu-west', 'us-east', 'ap-south', 'sa-east'],
    rows: List<List<double>>.generate(
      12,
      (int step) => <double>[
        _kT0 + step * _kHour,
        lvl(1, step),
        lvl(2, step),
        lvl(3, step),
        lvl(4, step),
      ],
    ),
  );
}

final BuiValueMappings _kStatusCheckMappings = const BuiValueMappings.empty()
    .value('OK', 'OK', const Color(0xFF40A02B))
    .value('WARN', 'Slow', const Color(0xFFDF8E1D))
    .value('DOWN', 'Down', const Color(0xFFD20F39));

final BuiValueMappings _kUpDownMappings = const BuiValueMappings.empty()
    .special(BuiSpecialMatch.trueValue, 'Up', const Color(0xFF1E66F5))
    .special(BuiSpecialMatch.falseValue, 'Down', const Color(0xFF9CA0B0));

@immutable
class _StatSample {
  const _StatSample({
    required this.time,
    required this.cpu,
    required this.requests,
    required this.temperature,
    required this.balance,
  });

  final double time;
  final double cpu;
  final double requests;
  final double temperature;
  final double balance;
}

List<_StatSample> _buildStatSamples(
  int baseSeed, {
  int count = 60,
  int shuffleSeed = 0,
}) {
  final effSeed = baseSeed + shuffleSeed * 73;
  return List<_StatSample>.generate(count, (int step) {
    final t = step.toDouble();
    final n1 = _lcgNoise(effSeed * 100 + step);
    final n2 = _lcgNoise(effSeed * 200 + step);
    final n3 = _lcgNoise(effSeed * 300 + step);
    return _StatSample(
      time: _kT0 + t * _kMinute,
      cpu:
          (45.0 +
                  20.0 * math.sin(t / 9.0 + shuffleSeed * 0.5) +
                  n1 * 8.0 +
                  t * 0.3)
              .clamp(0.0, 100.0),
      requests:
          (1200.0 + 400.0 * math.cos(t / 14.0 + shuffleSeed * 0.3) + n3 * 150.0)
              .roundToDouble(),
      temperature:
          45.0 + 20.0 * math.cos(t / 11.0 + shuffleSeed * 0.4) + n2 * 4.0,
      balance: 30.0 * math.sin(t / 6.0 + shuffleSeed * 0.7) + n3 * 10.0 - 5.0,
    );
  });
}

BuiDataFrame _buildStatRegionsFrame({int seed = 0}) {
  final salt = seed * 151;
  return BuiDataFrame(
    names: const <String>[
      'time',
      'eu-west',
      'eu-north',
      'us-east',
      'us-west',
      'ap-south',
      'sa-east',
    ],
    rows: List<List<double>>.generate(30, (int step) {
      final t = step.toDouble();
      double wave(int s, double base) =>
          (base +
                  25.0 * math.sin((t + s * 3.0 + seed) / 6.0) +
                  _lcgNoise(salt + s * 50 + step) * 10.0)
              .clamp(0.0, 100.0);
      return <double>[
        _kT0 + t * _kMinute,
        wave(1, 40.0),
        wave(2, 55.0),
        wave(3, 70.0),
        wave(4, 35.0),
        wave(5, 85.0),
        wave(6, 60.0),
      ];
    }),
  );
}

BuiDataFrame _buildGaugeNodesFrame({int seed = 0}) {
  final salt = seed * 193;
  return BuiDataFrame(
    names: const <String>['time', 'node-1', 'node-2', 'node-3', 'node-4'],
    rows: List<List<double>>.generate(30, (int step) {
      final t = step.toDouble();
      double load(int s, double base) =>
          (base +
                  15.0 * math.sin((t + s + seed) / 5.0) +
                  _lcgNoise(salt + s * 40 + step) * 8.0)
              .clamp(0.0, 100.0);
      return <double>[
        _kT0 + t * _kMinute,
        load(1, 35.0),
        load(2, 62.0),
        load(3, 81.0),
        load(4, 48.0),
      ];
    }),
  );
}

final BuiValueMappings _kHttpCodeMappings = const BuiValueMappings.empty()
    .value('200', 'Healthy', const Color(0xFF40A02B))
    .range(400.0, 499.0, 'Client error', const Color(0xFFDF8E1D))
    .range(500.0, 599.0, 'Server error', const Color(0xFFD20F39));

@immutable
class _DefectItem {
  const _DefectItem(this.cause, this.count);
  final String cause;
  final double count;
}

List<_DefectItem> _jitterDefects(List<(String, double)> items, int seed) {
  if (seed == 0) {
    return <_DefectItem>[for (final it in items) _DefectItem(it.$1, it.$2)];
  }
  final rng = BuiSeededRng(seed);
  return <_DefectItem>[
    for (final it in items)
      _DefectItem(
        it.$1,
        math.max(1.0, (it.$2 * rng.nextRange(0.55, 1.55)).roundToDouble()),
      ),
  ];
}

const List<(String, double)> _kDefaultDefects = <(String, double)>[
  ('Scratches', 142.0),
  ('Misalignment', 87.0),
  ('Wrong label', 51.0),
  ('Dents', 33.0),
  ('Discolouration', 19.0),
  ('Missing screw', 12.0),
  ('Other', 7.0),
];

const List<(String, double)> _kReturnDefects = <(String, double)>[
  ('Too small', 230.0),
  ('Changed mind', 176.0),
  ('Damaged', 94.0),
  ('Late', 61.0),
  ('Wrong item', 48.0),
  ('Quality', 35.0),
  ('Duplicate', 14.0),
  ('Gift', 9.0),
];

@immutable
class _ProcessSample {
  const _ProcessSample(this.time, this.diameter);
  final double time;
  final double diameter;
}

List<_ProcessSample> _buildProcessSamples(
  int count,
  int baseSeed,
  double shift, {
  int shuffleSeed = 0,
}) {
  final effSeed = baseSeed + shuffleSeed * 89;
  return List<_ProcessSample>.generate(count, (int idx) {
    final drift = idx > (count * 2) ~/ 3 ? shift : 0.0;
    return _ProcessSample(
      _kT0 + idx * 600000.0,
      25.0 + (_lcgNoise(effSeed * 1000 + idx) - 0.5) * 0.4 + drift,
    );
  });
}

@immutable
class _MethodPair {
  const _MethodPair(this.cuff, this.arterial);
  final double cuff;
  final double arterial;
}

List<_MethodPair> _buildMethodPairs(
  int baseSeed, {
  double scale = 1.0,
  double offset = 0.0,
  int shuffleSeed = 0,
}) {
  final effSeed = baseSeed + shuffleSeed * 107;
  return List<_MethodPair>.generate(80, (int idx) {
    final truth = 90.0 + _lcgNoise(effSeed * 100 + idx) * 70.0;
    final rawCuff = truth + (_lcgNoise(effSeed * 300 + idx) - 0.5) * 12.0 + 3.0;
    final art = truth + (_lcgNoise(effSeed * 500 + idx) - 0.5) * 8.0;
    return _MethodPair(rawCuff * scale + offset, art);
  });
}

@immutable
class _GanttTask {
  const _GanttTask(this.name, this.team, this.start, this.end);
  final String name;
  final String team;
  final double start;
  final double end;
}

List<_GanttTask> _buildTasks(
  List<(String, String, double, double)> raw,
  int seed,
) {
  final rng = BuiSeededRng(seed);
  return <_GanttTask>[
    for (final r in raw)
      () {
        final sOff = seed == 0 ? 0.0 : rng.nextRange(-1.5, 2.0);
        final durScale = seed == 0 ? 1.0 : rng.nextRange(0.75, 1.3);
        final s = math.max(0.0, r.$3 + sOff);
        final dur = math.max(1.0, (r.$4 - r.$3) * durScale);
        return _GanttTask(
          r.$1,
          r.$2,
          _kT0 + s * _kDay,
          _kT0 + (s + dur) * _kDay,
        );
      }(),
  ];
}

const List<(String, String, double, double)> _kPlanTasks =
    <(String, String, double, double)>[
      ('Research', 'Product', 0.0, 6.0),
      ('Design', 'Design', 4.0, 12.0),
      ('API', 'Backend', 8.0, 22.0),
      ('Web app', 'Frontend', 12.0, 26.0),
      ('Mobile', 'Frontend', 16.0, 30.0),
      ('Testing', 'QA', 24.0, 33.0),
      ('Launch', 'Product', 33.0, 35.0),
    ];

const List<(String, String, double, double)> _kBuildingTasks =
    <(String, String, double, double)>[
      ('Excavation', 'Groundwork', 0.0, 8.0),
      ('Foundation', 'Structure', 6.0, 18.0),
      ('Framing', 'Structure', 16.0, 34.0),
      ('Roofing', 'Structure', 30.0, 40.0),
      ('Electrical', 'Services', 34.0, 48.0),
      ('Plumbing', 'Services', 34.0, 46.0),
      ('Insulation', 'Finishing', 46.0, 54.0),
      ('Drywall', 'Finishing', 52.0, 64.0),
      ('Painting', 'Finishing', 62.0, 70.0),
    ];

// ============================================================================
// Interactive wrapper widgets for `zoom` and `live` gallery examples
// ============================================================================

class _ZoomBannerDemo extends StatefulWidget {
  const _ZoomBannerDemo({
    required this.initialHint,
    required this.unitDivisor,
    required this.unitLabel,
    required this.builder,
  });

  final String initialHint;
  final double unitDivisor;
  final String unitLabel;
  final Widget Function(ValueChanged<BuiSelectedRange> onSelect) builder;

  @override
  State<_ZoomBannerDemo> createState() => _ZoomBannerDemoState();
}

class _ZoomBannerDemoState extends State<_ZoomBannerDemo> {
  late String _status = widget.initialHint;

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 4.0),
          child: Text(
            _status,
            style: BuiTypography.style(
              metrics: chartTheme.metrics,
              color: chartTheme.frame.mutedForeground,
              fontSizeOverride: 11.0 * chartTheme.metrics.scale,
            ),
          ),
        ),
        Expanded(
          child: widget.builder((BuiSelectedRange r) {
            final span = ((r.x.$2 - r.x.$1) / widget.unitDivisor).round();
            setState(() => _status = 'Zoomed to $span ${widget.unitLabel}');
          }),
        ),
      ],
    );
  }
}

class _LiveSignalDemo<T> extends StatefulWidget {
  const _LiveSignalDemo({
    required this.actionLabel,
    required this.seed,
    required this.generate,
    required this.builder,
  });

  final String actionLabel;
  final int seed;
  final List<T> Function(int round) generate;
  final Widget Function(BuiDataset<T> dataset) builder;

  @override
  State<_LiveSignalDemo<T>> createState() => _LiveSignalDemoState<T>();
}

class _LiveSignalDemoState<T> extends State<_LiveSignalDemo<T>> {
  int _round = 0;
  late final ValueNotifier<List<T>> _notifier = ValueNotifier<List<T>>(
    widget.generate(widget.seed),
  );

  @override
  void didUpdateWidget(_LiveSignalDemo<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seed != widget.seed) {
      _notifier.value = widget.generate(widget.seed + _round);
    }
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            button: true,
            label: widget.actionLabel,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () {
                  _round++;
                  _notifier.value = widget.generate(widget.seed + _round);
                },
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Text(
                    widget.actionLabel,
                    style: BuiTypography.style(
                      metrics: chartTheme.metrics,
                      color: chartTheme.frame.primary,
                      fontSizeOverride: 11.5 * chartTheme.metrics.scale,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(child: widget.builder(BuiDataset<T>.listenable(_notifier))),
      ],
    );
  }
}

// ============================================================================
// Chart Specs & All 107 Seeded Runnable Examples
// ============================================================================

String _fmtPct1(double v) => '${v.toStringAsFixed(1)}%';
String _fmtPct0(double v) => '${v.toStringAsFixed(0)}%';
String _fmtRate(double v) => '${(v / 1000.0).toStringAsFixed(2)}k req/s';
String _fmtCelsius(double v) => '${v.toStringAsFixed(1)} °C';

List<BuiStateRowSpec<_ServiceCheck>> _fourServiceRows() =>
    <BuiStateRowSpec<_ServiceCheck>>[
      BuiStateRowSpec<_ServiceCheck>.fromRaw(
        name: 'api',
        value: (_ServiceCheck c) => c.api,
      ),
      BuiStateRowSpec<_ServiceCheck>.fromRaw(
        name: 'web',
        value: (_ServiceCheck c) => c.web,
      ),
      BuiStateRowSpec<_ServiceCheck>.fromRaw(
        name: 'db',
        value: (_ServiceCheck c) => c.db,
      ),
      BuiStateRowSpec<_ServiceCheck>.fromRaw(
        name: 'queue',
        value: (_ServiceCheck c) => c.queue,
      ),
    ];

List<BuiStateRowSpec<_StatusProbe>> _fourProbeRows() =>
    <BuiStateRowSpec<_StatusProbe>>[
      BuiStateRowSpec<_StatusProbe>.fromRaw(
        name: 'api',
        value: (_StatusProbe p) => p.api,
      ),
      BuiStateRowSpec<_StatusProbe>.fromRaw(
        name: 'web',
        value: (_StatusProbe p) => p.web,
      ),
      BuiStateRowSpec<_StatusProbe>.fromRaw(
        name: 'db',
        value: (_StatusProbe p) => p.db,
      ),
      BuiStateRowSpec<_StatusProbe>.fromRaw(
        name: 'cache',
        value: (_StatusProbe p) => p.cache,
      ),
    ];

BuiChartSpec _buildStateTimelineSpec() {
  return BuiChartSpec(
    order: 5,
    slug: 'state-timeline',
    name: 'State Timeline',
    tag: 'StateTimeline',
    dartClassName: 'BuiStateTimeline',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb: 'which state each thing was in over time: up/down, modes, levels',
    upstreamSource: 'addons/bui-charts/src/state_timeline/mod.rs',
    doc: kStateTimelineDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'service_status',
        title: 'Service status',
        description: 'Text states coloured and renamed by value mappings.',
        codeSnippet: '''
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  xAxis: BuiAxisConfig.time(),
  rows: [
    BuiStateRowSpec.fromRaw(name: 'api', value: (c) => c.api),
    BuiStateRowSpec.fromRaw(name: 'web', value: (c) => c.web),
    BuiStateRowSpec.fromRaw(name: 'db', value: (c) => c.db),
    BuiStateRowSpec.fromRaw(name: 'queue', value: (c) => c.queue),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_ServiceCheck>(
              data: BuiDataset.list(_buildServiceChecks(seed: seed)),
              x: (_ServiceCheck c) => c.time,
              mappings: _kServiceStateMappings,
              xAxis: BuiAxisConfig.time(),
              rows: _fourServiceRows(),
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'threshold_states',
        title: 'Threshold states',
        description:
            'Numbers grouped into threshold steps; equal steps merge into one block.',
        codeSnippet: '''
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  color: const BuiGaugeColor.thresholds(),
  thresholds: limits,
  xAxis: BuiAxisConfig.time(),
  rows: [
    BuiStateRowSpec.fromRaw(name: 'CPU %', value: (r) => r.cpu),
    BuiStateRowSpec.fromRaw(name: 'Memory %', value: (r) => r.memory),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_TimelineReading>(
              data: BuiDataset.list(_buildTimelineReadings(seed: seed)),
              x: (_TimelineReading r) => r.time,
              color: const BuiGaugeColor.thresholds(),
              thresholds: _kTimelineThresholds,
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_TimelineReading>>[
                BuiStateRowSpec<_TimelineReading>.fromRaw(
                  name: 'CPU %',
                  value: (_TimelineReading r) => r.cpu,
                ),
                BuiStateRowSpec<_TimelineReading>.fromRaw(
                  name: 'Memory %',
                  value: (_TimelineReading r) => r.memory,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'scheme',
        title: 'Colour by value',
        description: 'The default green–yellow–red scheme over 0–100.',
        codeSnippet: '''
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  min: 0,
  max: 100,
  xAxis: BuiAxisConfig.time(),
  rows: [
    BuiStateRowSpec.fromRaw(name: 'CPU %', value: (r) => r.cpu),
    BuiStateRowSpec.fromRaw(name: 'Memory %', value: (r) => r.memory),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_TimelineReading>(
              data: BuiDataset.list(_buildTimelineReadings(seed: seed)),
              x: (_TimelineReading r) => r.time,
              min: 0.0,
              max: 100.0,
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_TimelineReading>>[
                BuiStateRowSpec<_TimelineReading>.fromRaw(
                  name: 'CPU %',
                  value: (_TimelineReading r) => r.cpu,
                ),
                BuiStateRowSpec<_TimelineReading>.fromRaw(
                  name: 'Memory %',
                  value: (_TimelineReading r) => r.memory,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'booleans',
        title: 'Booleans',
        description: 'true / false mapped to Online / Offline, centred labels.',
        codeSnippet: '''
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  mappings: onlineMappings,
  alignValue: BuiStateValueAlign.center,
  xAxis: BuiAxisConfig.time(),
  rows: [BuiStateRowSpec.fromRaw(name: 'node-7', value: (r) => r.online)],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_TimelineReading>(
              data: BuiDataset.list(_buildTimelineReadings(seed: seed)),
              x: (_TimelineReading r) => r.time,
              mappings: _kOnlineMappings,
              alignValue: BuiStateValueAlign.center,
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_TimelineReading>>[
                BuiStateRowSpec<_TimelineReading>.fromRaw(
                  name: 'node-7',
                  value: (_TimelineReading r) => r.online,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'thin_rows',
        title: 'Thin rows, no labels',
        description: 'Row height 0.5, an outline and a lighter fill.',
        codeSnippet: '''
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  showValue: BuiVisibilityMode.never,
  rowHeight: 0.5,
  lineWidth: 1.0,
  fillOpacity: 0.35,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_ServiceCheck>(
              data: BuiDataset.list(_buildServiceChecks(seed: seed)),
              x: (_ServiceCheck c) => c.time,
              mappings: _kServiceStateMappings,
              showValue: BuiVisibilityMode.never,
              rowHeight: 0.5,
              lineWidth: 1.0,
              fillOpacity: 0.35,
              xAxis: BuiAxisConfig.time(),
              rows: _fourServiceRows().sublist(0, 3),
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'aligned',
        title: 'Right-aligned values',
        description: 'Labels sit at the end of each state.',
        codeSnippet: '''
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  alignValue: BuiStateValueAlign.right,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, dbRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_ServiceCheck>(
              data: BuiDataset.list(_buildServiceChecks(seed: seed)),
              x: (_ServiceCheck c) => c.time,
              mappings: _kServiceStateMappings,
              alignValue: BuiStateValueAlign.right,
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_ServiceCheck>>[
                BuiStateRowSpec<_ServiceCheck>.fromRaw(
                  name: 'api',
                  value: (_ServiceCheck c) => c.api,
                ),
                BuiStateRowSpec<_ServiceCheck>.fromRaw(
                  name: 'db',
                  value: (_ServiceCheck c) => c.db,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'nulls',
        title: 'Missing values',
        description: 'Gaps at missing values, or bridged across them.',
        codeSnippet: '''
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  color: const BuiGaugeColor.thresholds(),
  thresholds: limits,
  xAxis: BuiAxisConfig.time(),
  rows: [
    BuiStateRowSpec.fromRaw(name: 'gaps', value: (r) => r.disk),
    BuiStateRowSpec.fromRaw(
      name: 'spanned',
      value: (r) => r.disk,
      spanNulls: const BuiTimelineNullSpan.always(),
    ),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_TimelineReading>(
              data: BuiDataset.list(_buildTimelineReadings(seed: seed)),
              x: (_TimelineReading r) => r.time,
              color: const BuiGaugeColor.thresholds(),
              thresholds: _kTimelineThresholds,
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_TimelineReading>>[
                BuiStateRowSpec<_TimelineReading>.fromRaw(
                  name: 'gaps',
                  value: (_TimelineReading r) => r.disk,
                ),
                BuiStateRowSpec<_TimelineReading>.fromRaw(
                  name: 'spanned',
                  value: (_TimelineReading r) => r.disk,
                  spanNulls: const BuiTimelineNullSpan.always(),
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'unmerged',
        title: 'Every sample',
        description: 'merge_values off: one block per sample.',
        codeSnippet: '''
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  mergeValues: false,
  min: 0,
  max: 100,
  showValue: BuiVisibilityMode.never,
  xAxis: BuiAxisConfig.time(),
  rows: [BuiStateRowSpec.fromRaw(name: 'CPU %', value: (r) => r.cpu)],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_TimelineReading>(
              data: BuiDataset.list(_buildTimelineReadings(seed: seed)),
              x: (_TimelineReading r) => r.time,
              mergeValues: false,
              min: 0.0,
              max: 100.0,
              showValue: BuiVisibilityMode.never,
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_TimelineReading>>[
                BuiStateRowSpec<_TimelineReading>.fromRaw(
                  name: 'CPU %',
                  value: (_TimelineReading r) => r.cpu,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'pages',
        title: 'Pages',
        description: 'Two lanes per page with page buttons.',
        codeSnippet: '''
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  perPage: 2,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow, queueRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_ServiceCheck>(
              data: BuiDataset.list(_buildServiceChecks(seed: seed)),
              x: (_ServiceCheck c) => c.time,
              mappings: _kServiceStateMappings,
              perPage: 2,
              xAxis: BuiAxisConfig.time(),
              rows: _fourServiceRows(),
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'from_frame',
        title: 'From a frame',
        description:
            'Every field is a lane; numbers coloured from the palette.',
        codeSnippet: '''
BuiStateTimeline<List<double>>(
  data: BuiDataset.frame(fleet),
  color: const BuiGaugeColor.palette(),
  xAxis: BuiAxisConfig.time(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<List<double>>(
              data: BuiDataset.frame(_buildFleetFrame(seed: seed)),
              color: const BuiGaugeColor.palette(),
              xAxis: BuiAxisConfig.time(),
            ),
      ),
      BuiChartExample(
        index: 10,
        id: 'multi_tooltip',
        title: 'Multi tooltip',
        description: 'Every lane at the hovered time, legend on the right.',
        codeSnippet: '''
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  tooltip: const BuiTooltipConfig.multi(sort: BuiSortOrder.ascending),
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_ServiceCheck>(
              data: BuiDataset.list(_buildServiceChecks(seed: seed)),
              x: (_ServiceCheck c) => c.time,
              mappings: _kServiceStateMappings,
              tooltip: const BuiTooltipConfig.multi(
                sort: BuiSortOrder.ascending,
              ),
              legend: const BuiLegendConfig.list(
                placement: BuiLegendPlacement.right,
              ),
              xAxis: BuiAxisConfig.time(),
              rows: _fourServiceRows().sublist(0, 3),
            ),
      ),
      BuiChartExample(
        index: 11,
        id: 'zoom',
        title: 'Drag to zoom',
        description: 'Drag across the time axis; on_select reports the range.',
        codeSnippet: '''
BuiStateTimeline<Check>(
  data: BuiDataset.list(checks),
  x: (c) => c.time,
  mappings: states,
  onSelect: (range) => debugPrint('Zoomed: \${range.x}'),
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, dbRow],
)''',
        builder: (BuildContext _, {int seed = 0}) => _ZoomBannerDemo(
          initialHint:
              'Drag across the lanes to zoom. Double-click to zoom out.',
          unitDivisor: _kMinute,
          unitLabel: 'minutes',
          builder: (ValueChanged<BuiSelectedRange> onSelect) =>
              BuiStateTimeline<_ServiceCheck>(
                data: BuiDataset.list(_buildServiceChecks(seed: seed)),
                x: (_ServiceCheck c) => c.time,
                mappings: _kServiceStateMappings,
                onSelect: onSelect,
                xAxis: BuiAxisConfig.time(),
                rows: <BuiStateRowSpec<_ServiceCheck>>[
                  BuiStateRowSpec<_ServiceCheck>.fromRaw(
                    name: 'api',
                    value: (_ServiceCheck c) => c.api,
                  ),
                  BuiStateRowSpec<_ServiceCheck>.fromRaw(
                    name: 'db',
                    value: (_ServiceCheck c) => c.db,
                  ),
                ],
              ),
        ),
      ),
      BuiChartExample(
        index: 12,
        id: 'fixed',
        title: 'Fixed colour',
        description: 'One colour, solid fill, lane names hidden.',
        codeSnippet: '''
BuiStateTimeline<Reading>(
  data: BuiDataset.list(readings),
  x: (r) => r.time,
  color: const BuiGaugeColor.fixed(Color(0xFF8839EF)),
  fillOpacity: 1.0,
  yAxis: const BuiAxisConfig(placement: BuiAxisPlacement.hidden),
  legend: const BuiLegendConfig.hidden(),
  xAxis: BuiAxisConfig.time(),
  rows: [BuiStateRowSpec.fromRaw(name: 'memory', value: (r) => r.memory)],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStateTimeline<_TimelineReading>(
              data: BuiDataset.list(_buildTimelineReadings(seed: seed)),
              x: (_TimelineReading r) => r.time,
              color: const BuiGaugeColor.fixed(Color(0xFF8839EF)),
              fillOpacity: 1.0,
              yAxis: const BuiAxisConfig(placement: BuiAxisPlacement.hidden),
              legend: const BuiLegendConfig.hidden(),
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_TimelineReading>>[
                BuiStateRowSpec<_TimelineReading>.fromRaw(
                  name: 'memory',
                  value: (_TimelineReading r) => r.memory,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 13,
        id: 'live',
        title: 'Live data',
        description: 'A signal as data: the lanes redraw when it changes.',
        codeSnippet: '''
BuiStateTimeline<Check>(
  data: BuiDataset.listenable(checksNotifier),
  x: (c) => c.time,
  mappings: states,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            _LiveSignalDemo<_ServiceCheck>(
              actionLabel: 'Re-roll the api states',
              seed: seed,
              generate: (int round) => _buildServiceChecks(seed: round),
              builder: (BuiDataset<_ServiceCheck> ds) =>
                  BuiStateTimeline<_ServiceCheck>(
                    data: ds,
                    x: (_ServiceCheck c) => c.time,
                    mappings: _kServiceStateMappings,
                    xAxis: BuiAxisConfig.time(),
                    rows: _fourServiceRows().sublist(0, 2),
                  ),
            ),
      ),
    ],
  );
}

BuiChartSpec _buildBarGaugeSpec() {
  return BuiChartSpec(
    order: 7,
    slug: 'bar-gauge',
    name: 'Bar Gauge',
    tag: 'BarGauge',
    dartClassName: 'BuiBarGauge',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb: 'how full each value is between a minimum and a maximum',
    upstreamSource: 'addons/bui-charts/src/bar_gauge/mod.rs',
    doc: kBarGaugeDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'disk_usage',
        title: 'Disk usage',
        description:
            'One bar per row, gradient through the default thresholds.',
        codeSnippet: '''
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<_DiskMount>(
          data: BuiDataset.list(_buildDiskMounts(seed: seed)),
          name: (_DiskMount d) => d.mount,
          value: (_DiskMount d) => d.used,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'retro_lcd',
        title: 'Retro LCD',
        description:
            'Cells lit up to the value, each coloured by its own threshold.',
        codeSnippet: '''
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  display: BuiBarDisplay.lcd,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<_DiskMount>(
          data: BuiDataset.list(_buildDiskMounts(seed: seed)),
          name: (_DiskMount d) => d.mount,
          value: (_DiskMount d) => d.used,
          display: BuiBarDisplay.lcd,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'basic_bars',
        title: 'Basic',
        description: 'Flat bars with a solid edge.',
        codeSnippet: '''
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  display: BuiBarDisplay.basic,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<_DiskMount>(
          data: BuiDataset.list(_buildDiskMounts(seed: seed)),
          name: (_DiskMount d) => d.mount,
          value: (_DiskMount d) => d.used,
          display: BuiBarDisplay.basic,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'columns',
        title: 'Columns',
        description: 'Vertical bars side by side.',
        codeSnippet: '''
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  orientation: BuiBarOrientation.vertical,
  display: BuiBarDisplay.lcd,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<_DiskMount>(
          data: BuiDataset.list(_buildDiskMounts(seed: seed)),
          name: (_DiskMount d) => d.mount,
          value: (_DiskMount d) => d.used,
          orientation: BuiBarOrientation.vertical,
          display: BuiBarDisplay.lcd,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'reduce_a_frame',
        title: 'Reduce a frame',
        description: 'One bar per field, showing its last value.',
        codeSnippet: '''
BuiBarGauge<List<double>>(
  data: BuiDataset.frame(services),
  reduce: const BuiGaugeReduce.calc(BuiCalc.last),
  max: 400,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<List<double>>(
          data: BuiDataset.frame(_buildServicesFrame(seed: seed)),
          reduce: const BuiGaugeReduce.calc(BuiCalc.last),
          max: 400.0,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'pick_fields',
        title: 'Pick fields',
        description: 'Only some fields, reduced to their mean.',
        codeSnippet: '''
BuiBarGauge<List<double>>(
  data: BuiDataset.frame(services),
  reduce: const BuiGaugeReduce.calc(BuiCalc.mean),
  fields: const ['api', 'worker'],
  max: 300,
  display: BuiBarDisplay.basic,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<List<double>>(
          data: BuiDataset.frame(_buildServicesFrame(seed: seed)),
          reduce: const BuiGaugeReduce.calc(BuiCalc.mean),
          fields: const <String>['api', 'worker'],
          max: 300.0,
          display: BuiBarDisplay.basic,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'custom_thresholds',
        title: 'Percentage thresholds',
        description: 'Your own steps, as a percentage of the range.',
        codeSnippet: '''
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  thresholds: BuiThresholds.percentage(steps),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<_DiskMount>(
          data: BuiDataset.list(_buildDiskMounts(seed: seed)),
          name: (_DiskMount d) => d.mount,
          value: (_DiskMount d) => d.used,
          thresholds: _kPct85Thresholds,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'scheme_gradient',
        title: 'Colour scheme',
        description: 'A continuous gradient instead of thresholds.',
        codeSnippet: '''
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  color: const BuiGaugeColor.scheme(BuiChartScheme.greenYellowRed),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<_DiskMount>(
          data: BuiDataset.list(_buildDiskMounts(seed: seed)),
          name: (_DiskMount d) => d.mount,
          value: (_DiskMount d) => d.used,
          color: const BuiGaugeColor.scheme(BuiChartScheme.greenYellowRed),
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'palette_colors',
        title: 'Palette colours',
        description: 'Each bar takes the next palette colour.',
        codeSnippet: '''
BuiBarGauge<List<double>>(
  data: BuiDataset.frame(services),
  color: const BuiGaugeColor.palette(),
  orientation: BuiBarOrientation.vertical,
  max: 400,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<List<double>>(
          data: BuiDataset.frame(_buildServicesFrame(seed: seed)),
          color: const BuiGaugeColor.palette(),
          orientation: BuiBarOrientation.vertical,
          max: 400.0,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'text_modes',
        title: 'Names on the left',
        description: 'Name beside the bar, value in the text colour.',
        codeSnippet: '''
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  valueMode: BuiBarValueMode.text,
  namePlacement: BuiBarNamePlacement.left,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<_DiskMount>(
          data: BuiDataset.list(_buildDiskMounts(seed: seed)),
          name: (_DiskMount d) => d.mount,
          value: (_DiskMount d) => d.used,
          valueMode: BuiBarValueMode.text,
          namePlacement: BuiBarNamePlacement.left,
        ),
      ),
      BuiChartExample(
        index: 10,
        id: 'manual_sizing',
        title: 'Manual sizing',
        description: 'Thin rows with a fixed maximum height.',
        codeSnippet: '''
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used,
  sizing: const BuiGaugeSizing.manual(minWidth: 8, minHeight: 16, maxHeight: 24),
  namePlacement: BuiBarNamePlacement.left,
  display: BuiBarDisplay.lcd,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<_DiskMount>(
          data: BuiDataset.list(_buildDiskMounts(seed: seed)),
          name: (_DiskMount d) => d.mount,
          value: (_DiskMount d) => d.used,
          sizing: const BuiGaugeSizing.manual(
            minWidth: 8.0,
            minHeight: 16.0,
            maxHeight: 24.0,
          ),
          namePlacement: BuiBarNamePlacement.left,
          display: BuiBarDisplay.lcd,
        ),
      ),
      BuiChartExample(
        index: 11,
        id: 'units_and_range',
        title: 'Units and range',
        description: 'Custom range and value text, no unfilled track.',
        codeSnippet: '''
BuiBarGauge<Disk>(
  data: BuiDataset.list(disks),
  name: (d) => d.mount,
  value: (d) => d.used * 10.24,
  min: 0,
  max: 1024,
  format: (v) => '\${v.toStringAsFixed(0)} GiB',
  showUnfilled: false,
  color: const BuiGaugeColor.fixed(Color(0xFF1E66F5)),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<_DiskMount>(
          data: BuiDataset.list(_buildDiskMounts(seed: seed)),
          name: (_DiskMount d) => d.mount,
          value: (_DiskMount d) => d.used * 10.24,
          min: 0.0,
          max: 1024.0,
          format: (double v) => '${v.toStringAsFixed(0)} GiB',
          showUnfilled: false,
          color: const BuiGaugeColor.fixed(Color(0xFF1E66F5)),
        ),
      ),
      BuiChartExample(
        index: 12,
        id: 'live_value',
        title: 'Live data',
        description: 'A signal as data: bars move when it changes.',
        codeSnippet: '''
BuiBarGauge<Disk>(
  data: BuiDataset.listenable(disksNotifier),
  name: (d) => d.mount,
  value: (d) => d.used,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            _LiveSignalDemo<_DiskMount>(
              actionLabel: 'Shuffle',
              seed: seed,
              generate: (int round) => _buildDiskMounts(seed: round),
              builder: (BuiDataset<_DiskMount> ds) => BuiBarGauge<_DiskMount>(
                data: ds,
                name: (_DiskMount d) => d.mount,
                value: (_DiskMount d) => d.used,
              ),
            ),
      ),
      BuiChartExample(
        index: 13,
        id: 'with_legend',
        title: 'With a legend',
        description: 'A legend you can click to hide bars.',
        codeSnippet: '''
BuiBarGauge<List<double>>(
  data: BuiDataset.frame(services),
  color: const BuiGaugeColor.palette(),
  max: 400,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  textMode: BuiGaugeTextMode.value,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiBarGauge<List<double>>(
          data: BuiDataset.frame(_buildServicesFrame(seed: seed)),
          color: const BuiGaugeColor.palette(),
          max: 400.0,
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
          textMode: BuiGaugeTextMode.value,
        ),
      ),
    ],
  );
}

BuiChartSpec _buildStatusHistorySpec() {
  return BuiChartSpec(
    order: 10,
    slug: 'status-history',
    name: 'Status History',
    tag: 'StatusHistory',
    dartClassName: 'BuiStatusHistory',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'a grid of samples: checks, jobs or totals, one cell each',
    upstreamSource: 'addons/bui-charts/src/status_history.rs',
    doc: kStatusHistoryDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'service_checks',
        title: 'Service checks',
        description:
            'Hourly checks, one cell per sample, renamed and coloured by mappings.',
        codeSnippet: '''
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow, cacheRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStatusHistory<_StatusProbe>(
              data: BuiDataset.list(_buildStatusProbes(16, seed: seed)),
              x: (_StatusProbe p) => p.time,
              mappings: _kStatusCheckMappings,
              xAxis: BuiAxisConfig.time(),
              rows: _fourProbeRows(),
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'threshold_colors',
        title: 'Threshold colours',
        description: 'Numbers coloured by the threshold step they reach.',
        codeSnippet: '''
BuiStatusHistory<Host>(
  data: BuiDataset.list(hosts),
  x: (h) => h.time,
  color: const BuiGaugeColor.thresholds(),
  thresholds: loadThresholds,
  xAxis: BuiAxisConfig.time(),
  rows: [cpuRow, memoryRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStatusHistory<_StatusHost>(
              data: BuiDataset.list(_buildStatusHosts(seed: seed)),
              x: (_StatusHost h) => h.time,
              color: const BuiGaugeColor.thresholds(),
              thresholds: _kLoad85Thresholds,
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_StatusHost>>[
                BuiStateRowSpec<_StatusHost>.fromRaw(
                  name: 'CPU %',
                  value: (_StatusHost h) => h.cpu,
                ),
                BuiStateRowSpec<_StatusHost>.fromRaw(
                  name: 'Memory %',
                  value: (_StatusHost h) => h.memory,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'by_value',
        title: 'Colour by value',
        description: 'The default green–yellow–red scheme over 0–100.',
        codeSnippet: '''
BuiStatusHistory<Host>(
  data: BuiDataset.list(hosts),
  x: (h) => h.time,
  min: 0,
  max: 100,
  xAxis: BuiAxisConfig.time(),
  rows: [cpuRow, memoryRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStatusHistory<_StatusHost>(
              data: BuiDataset.list(_buildStatusHosts(seed: seed)),
              x: (_StatusHost h) => h.time,
              min: 0.0,
              max: 100.0,
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_StatusHost>>[
                BuiStateRowSpec<_StatusHost>.fromRaw(
                  name: 'CPU %',
                  value: (_StatusHost h) => h.cpu,
                ),
                BuiStateRowSpec<_StatusHost>.fromRaw(
                  name: 'Memory %',
                  value: (_StatusHost h) => h.memory,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'booleans',
        title: 'Booleans',
        description: 'true / false mapped to Up / Down.',
        codeSnippet: '''
BuiStatusHistory<Host>(
  data: BuiDataset.list(hosts),
  x: (h) => h.time,
  mappings: upDownMappings,
  xAxis: BuiAxisConfig.time(),
  rows: [BuiStateRowSpec.fromRaw(name: 'node-3', value: (h) => h.up)],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStatusHistory<_StatusHost>(
              data: BuiDataset.list(_buildStatusHosts(seed: seed)),
              x: (_StatusHost h) => h.time,
              mappings: _kUpDownMappings,
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_StatusHost>>[
                BuiStateRowSpec<_StatusHost>.fromRaw(
                  name: 'node-3',
                  value: (_StatusHost h) => h.up,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'narrow',
        title: 'Narrow cells',
        description: 'col_width 0.5 and row_height 0.6, values hidden.',
        codeSnippet: '''
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  colWidth: 0.5,
  rowHeight: 0.6,
  showValue: BuiVisibilityMode.never,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStatusHistory<_StatusProbe>(
              data: BuiDataset.list(_buildStatusProbes(16, seed: seed)),
              x: (_StatusProbe p) => p.time,
              mappings: _kStatusCheckMappings,
              colWidth: 0.5,
              rowHeight: 0.6,
              showValue: BuiVisibilityMode.never,
              xAxis: BuiAxisConfig.time(),
              rows: _fourProbeRows().sublist(0, 3),
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'solid',
        title: 'No gaps',
        description: 'col_width and row_height 1 with a solid fill.',
        codeSnippet: '''
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  colWidth: 1.0,
  rowHeight: 1.0,
  fillOpacity: 1.0,
  lineWidth: 0.0,
  showValue: BuiVisibilityMode.never,
  legend: const BuiLegendConfig.hidden(),
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStatusHistory<_StatusProbe>(
              data: BuiDataset.list(_buildStatusProbes(24, seed: seed)),
              x: (_StatusProbe p) => p.time,
              mappings: _kStatusCheckMappings,
              colWidth: 1.0,
              rowHeight: 1.0,
              fillOpacity: 1.0,
              lineWidth: 0.0,
              showValue: BuiVisibilityMode.never,
              legend: const BuiLegendConfig.hidden(),
              xAxis: BuiAxisConfig.time(),
              rows: _fourProbeRows().sublist(0, 3),
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'from_frame',
        title: 'From a frame',
        description: 'Every field is a row, coloured on the Blues scheme.',
        codeSnippet: '''
BuiStatusHistory<List<double>>(
  data: BuiDataset.frame(regions),
  color: const BuiGaugeColor.scheme(BuiChartScheme.blues),
  min: 0,
  max: 100,
  xAxis: BuiAxisConfig.time(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStatusHistory<List<double>>(
              data: BuiDataset.frame(_buildStatusRegionsFrame(seed: seed)),
              color: const BuiGaugeColor.scheme(BuiChartScheme.blues),
              min: 0.0,
              max: 100.0,
              xAxis: BuiAxisConfig.time(),
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'pages',
        title: 'Pages',
        description: 'Two rows per page with page buttons.',
        codeSnippet: '''
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  perPage: 2,
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow, cacheRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStatusHistory<_StatusProbe>(
              data: BuiDataset.list(_buildStatusProbes(12, seed: seed)),
              x: (_StatusProbe p) => p.time,
              mappings: _kStatusCheckMappings,
              perPage: 2,
              xAxis: BuiAxisConfig.time(),
              rows: _fourProbeRows(),
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'multi_tooltip',
        title: 'Multi tooltip',
        description: 'Every row at the hovered sample, legend on the right.',
        codeSnippet: '''
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  tooltip: const BuiTooltipConfig.multi(),
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, webRow, dbRow],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStatusHistory<_StatusProbe>(
              data: BuiDataset.list(_buildStatusProbes(16, seed: seed)),
              x: (_StatusProbe p) => p.time,
              mappings: _kStatusCheckMappings,
              tooltip: const BuiTooltipConfig.multi(),
              legend: const BuiLegendConfig.list(
                placement: BuiLegendPlacement.right,
              ),
              xAxis: BuiAxisConfig.time(),
              rows: _fourProbeRows().sublist(0, 3),
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'per_row',
        title: 'Per-row colours',
        description: 'One row on thresholds, one on mappings.',
        codeSnippet: '''
BuiStatusHistory<Host>(
  data: BuiDataset.list(hosts),
  x: (h) => h.time,
  xAxis: BuiAxisConfig.time(),
  rows: [
    BuiStateRowSpec.fromRaw(
      name: 'CPU %',
      value: (h) => h.cpu,
      color: const BuiGaugeColor.thresholds(),
      thresholds: loadThresholds,
    ),
    BuiStateRowSpec.fromRaw(
      name: 'up',
      value: (h) => h.up,
      mappings: upDownMappings,
    ),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiStatusHistory<_StatusHost>(
              data: BuiDataset.list(_buildStatusHosts(seed: seed)),
              x: (_StatusHost h) => h.time,
              xAxis: BuiAxisConfig.time(),
              rows: <BuiStateRowSpec<_StatusHost>>[
                BuiStateRowSpec<_StatusHost>.fromRaw(
                  name: 'CPU %',
                  value: (_StatusHost h) => h.cpu,
                  color: const BuiGaugeColor.thresholds(),
                  thresholds: _kLoad85Thresholds,
                ),
                BuiStateRowSpec<_StatusHost>.fromRaw(
                  name: 'up',
                  value: (_StatusHost h) => h.up,
                  mappings: _kUpDownMappings,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 10,
        id: 'week',
        title: 'Weekly grid',
        description:
            'Numeric x with a custom label format: busy hours per day.',
        codeSnippet: '''
BuiStatusHistory<List<double>>(
  data: BuiDataset.frame(weekFrame),
  color: const BuiGaugeColor.scheme(BuiChartScheme.oranges),
  min: 0,
  max: 90,
  xAxis: BuiAxisConfig(
    format: (day) => ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day.round().clamp(0, 6)],
  ),
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final salt = seed * 37;
          double busy(int day, int slot, double base) =>
              (base + _lcgNoise(salt + day * 4 + slot) * 30.0).roundToDouble();
          final frame = BuiDataFrame(
            names: const <String>['day', '00–06', '06–12', '12–18', '18–24'],
            rows: List<List<double>>.generate(
              7,
              (int day) => <double>[
                day.toDouble(),
                busy(day, 0, 5.0),
                busy(day, 1, 45.0),
                busy(day, 2, 60.0),
                busy(day, 3, 30.0),
              ],
            ),
          );
          const days = <String>[
            'Mon',
            'Tue',
            'Wed',
            'Thu',
            'Fri',
            'Sat',
            'Sun',
          ];
          return BuiStatusHistory<List<double>>(
            data: BuiDataset.frame(frame),
            color: const BuiGaugeColor.scheme(BuiChartScheme.oranges),
            min: 0.0,
            max: 90.0,
            xAxis: BuiAxisConfig(
              format: (double d) => days[d.round().clamp(0, 6)],
            ),
          );
        },
      ),
      BuiChartExample(
        index: 11,
        id: 'zoom',
        title: 'Drag to zoom',
        description: 'Drag across the cells; on_select reports the range.',
        codeSnippet: '''
BuiStatusHistory<Probe>(
  data: BuiDataset.list(probes),
  x: (p) => p.time,
  mappings: states,
  showValue: BuiVisibilityMode.never,
  onSelect: (range) => debugPrint('Zoomed: \${range.x}'),
  xAxis: BuiAxisConfig.time(),
  rows: [apiRow, dbRow],
)''',
        builder: (BuildContext _, {int seed = 0}) => _ZoomBannerDemo(
          initialHint:
              'Drag across the cells to zoom. Double-click to zoom out.',
          unitDivisor: _kHour,
          unitLabel: 'hours',
          builder: (ValueChanged<BuiSelectedRange> onSelect) =>
              BuiStatusHistory<_StatusProbe>(
                data: BuiDataset.list(_buildStatusProbes(48, seed: seed)),
                x: (_StatusProbe p) => p.time,
                mappings: _kStatusCheckMappings,
                showValue: BuiVisibilityMode.never,
                onSelect: onSelect,
                xAxis: BuiAxisConfig.time(),
                rows: <BuiStateRowSpec<_StatusProbe>>[
                  BuiStateRowSpec<_StatusProbe>.fromRaw(
                    name: 'api',
                    value: (_StatusProbe p) => p.api,
                  ),
                  BuiStateRowSpec<_StatusProbe>.fromRaw(
                    name: 'db',
                    value: (_StatusProbe p) => p.db,
                  ),
                ],
              ),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildStatSpec() {
  return BuiChartSpec(
    order: 11,
    slug: 'stat',
    name: 'Stat',
    tag: 'Stat',
    dartClassName: 'BuiStat',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'one big number per value, with its history and change',
    upstreamSource: 'addons/bui-charts/src/stat/mod.rs',
    doc: kStatDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'single',
        title: 'Single value',
        description:
            'The last CPU reading, coloured by thresholds, with a sparkline.',
        codeSnippet: '''
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  reduce: const BuiGaugeReduce.calc(BuiCalc.last),
  thresholds: loadThresholds,
  format: (v) => '\${v.toStringAsFixed(1)}%',
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<_StatSample>(
          data: BuiDataset.list(_buildStatSamples(1, shuffleSeed: seed)),
          value: (_StatSample s) => s.cpu,
          x: (_StatSample s) => s.time,
          reduce: const BuiGaugeReduce.calc(BuiCalc.last),
          thresholds: _kTimelineThresholds,
          format: _fmtPct1,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'background',
        title: 'Background',
        description: "Gradient background in the value's colour.",
        codeSnippet: '''
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.requests,
  x: (s) => s.time,
  color: const BuiGaugeColor.fixed(Color(0xFF1E66F5)),
  colorMode: BuiStatColorMode.background,
  format: (v) => '\${(v / 1000).toStringAsFixed(2)}k req/s',
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<_StatSample>(
          data: BuiDataset.list(_buildStatSamples(2, shuffleSeed: seed)),
          value: (_StatSample s) => s.requests,
          x: (_StatSample s) => s.time,
          color: const BuiGaugeColor.fixed(Color(0xFF1E66F5)),
          colorMode: BuiStatColorMode.background,
          format: _fmtRate,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'solid',
        title: 'Solid background',
        description: 'A flat background and no graph.',
        codeSnippet: '''
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  colorMode: BuiStatColorMode.backgroundSolid,
  thresholds: loadThresholds,
  graphMode: BuiStatGraphMode.none,
  format: (v) => '\${v.toStringAsFixed(1)}%',
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<_StatSample>(
          data: BuiDataset.list(_buildStatSamples(3, shuffleSeed: seed)),
          value: (_StatSample s) => s.cpu,
          x: (_StatSample s) => s.time,
          colorMode: BuiStatColorMode.backgroundSolid,
          thresholds: _kTimelineThresholds,
          graphMode: BuiStatGraphMode.none,
          format: _fmtPct1,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'line',
        title: 'Line graph',
        description: 'graph_mode Line: the sparkline without a fill.',
        codeSnippet: '''
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.requests,
  x: (s) => s.time,
  graphMode: BuiStatGraphMode.line,
  color: const BuiGaugeColor.palette(),
  format: (v) => '\${(v / 1000).toStringAsFixed(2)}k req/s',
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<_StatSample>(
          data: BuiDataset.list(_buildStatSamples(4, shuffleSeed: seed)),
          value: (_StatSample s) => s.requests,
          x: (_StatSample s) => s.time,
          graphMode: BuiStatGraphMode.line,
          color: const BuiGaugeColor.palette(),
          format: _fmtRate,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'grid',
        title: 'Many values',
        description: 'Every field of a frame, laid out in a grid.',
        codeSnippet: '''
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  color: const BuiGaugeColor.thresholds(),
  thresholds: loadThresholds,
  decimals: 1,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<List<double>>(
          data: BuiDataset.frame(_buildStatRegionsFrame(seed: seed)),
          xField: 'time',
          color: const BuiGaugeColor.thresholds(),
          thresholds: _kTimelineThresholds,
          decimals: 1,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'list',
        title: 'Horizontal list',
        description: 'Three fields stacked as rows, coloured on a scheme.',
        codeSnippet: '''
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  fields: const ['eu-west', 'us-east', 'ap-south'],
  orientation: BuiBarOrientation.horizontal,
  colorMode: BuiStatColorMode.background,
  color: const BuiGaugeColor.scheme(BuiChartScheme.greenYellowRed),
  min: 0,
  max: 100,
  decimals: 0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<List<double>>(
          data: BuiDataset.frame(_buildStatRegionsFrame(seed: seed)),
          xField: 'time',
          fields: const <String>['eu-west', 'us-east', 'ap-south'],
          orientation: BuiBarOrientation.horizontal,
          colorMode: BuiStatColorMode.background,
          color: const BuiGaugeColor.scheme(BuiChartScheme.greenYellowRed),
          min: 0.0,
          max: 100.0,
          decimals: 0,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'percent_change',
        title: 'Percent change',
        description: 'Change between the first and last value.',
        codeSnippet: '''
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.requests,
  x: (s) => s.time,
  showPercentChange: true,
  color: const BuiGaugeColor.fixed(Color(0xFF7287FD)),
  format: _fmtRate,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<_StatSample>(
          data: BuiDataset.list(_buildStatSamples(5, shuffleSeed: seed)),
          value: (_StatSample s) => s.requests,
          x: (_StatSample s) => s.time,
          showPercentChange: true,
          color: const BuiGaugeColor.fixed(Color(0xFF7287FD)),
          format: _fmtRate,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'inverted',
        title: 'Inverted change',
        description: 'Rising CPU is bad: increases are red.',
        codeSnippet: '''
BuiStat<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  showPercentChange: true,
  percentChangeColor: BuiPercentChangeColor.inverted,
  thresholds: loadThresholds,
  format: _fmtPct1,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<_StatSample>(
          data: BuiDataset.list(_buildStatSamples(6, shuffleSeed: seed)),
          value: (_StatSample s) => s.cpu,
          x: (_StatSample s) => s.time,
          showPercentChange: true,
          percentChangeColor: BuiPercentChangeColor.inverted,
          thresholds: _kTimelineThresholds,
          format: _fmtPct1,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'names',
        title: 'Names only',
        description: 'text_mode Name: the field names, coloured by value.',
        codeSnippet: '''
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  fields: const ['eu-west', 'us-west'],
  textMode: BuiGaugeTextMode.name,
  colorMode: BuiStatColorMode.backgroundSolid,
  thresholds: loadThresholds,
  graphMode: BuiStatGraphMode.none,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<List<double>>(
          data: BuiDataset.frame(_buildStatRegionsFrame(seed: seed)),
          xField: 'time',
          fields: const <String>['eu-west', 'us-west'],
          textMode: BuiGaugeTextMode.name,
          colorMode: BuiStatColorMode.backgroundSolid,
          thresholds: _kTimelineThresholds,
          graphMode: BuiStatGraphMode.none,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'centered',
        title: 'Centred',
        description: 'justify_mode Center with name and mean value.',
        codeSnippet: '''
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  fields: const ['eu-north', 'ap-south', 'sa-east'],
  justifyMode: BuiStatJustifyMode.center,
  reduce: const BuiGaugeReduce.calc(BuiCalc.mean),
  decimals: 1,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<List<double>>(
          data: BuiDataset.frame(_buildStatRegionsFrame(seed: seed)),
          xField: 'time',
          fields: const <String>['eu-north', 'ap-south', 'sa-east'],
          justifyMode: BuiStatJustifyMode.center,
          reduce: const BuiGaugeReduce.calc(BuiCalc.mean),
          decimals: 1,
        ),
      ),
      BuiChartExample(
        index: 10,
        id: 'wide_off',
        title: 'Stacked layout',
        description: 'wide_layout off: name above value even when wide.',
        codeSnippet: '''
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  fields: const ['eu-west', 'us-east'],
  wideLayout: false,
  textMode: BuiGaugeTextMode.valueAndName,
  reduce: const BuiGaugeReduce.calc(BuiCalc.max),
  decimals: 0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<List<double>>(
          data: BuiDataset.frame(_buildStatRegionsFrame(seed: seed)),
          xField: 'time',
          fields: const <String>['eu-west', 'us-east'],
          wideLayout: false,
          textMode: BuiGaugeTextMode.valueAndName,
          reduce: const BuiGaugeReduce.calc(BuiCalc.max),
          decimals: 0,
        ),
      ),
      BuiChartExample(
        index: 11,
        id: 'mappings',
        title: 'Value mappings',
        description: 'Status codes mapped to names and colours.',
        codeSnippet: '''
BuiStat<(String, double)>(
  data: BuiDataset.list(checks),
  name: (c) => c.\$1,
  value: (c) => c.\$2,
  reduce: const BuiGaugeReduce.all(),
  mappings: httpCodeMappings,
  colorMode: BuiStatColorMode.background,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const codes = <double>[200.0, 429.0, 503.0];
          final rng = BuiSeededRng(seed);
          final items = <(String, double)>[
            ('checkout', seed == 0 ? 200.0 : rng.pick(codes)),
            ('search', seed == 0 ? 503.0 : rng.pick(codes)),
            ('login', seed == 0 ? 429.0 : rng.pick(codes)),
            ('billing', seed == 0 ? 200.0 : rng.pick(codes)),
          ];
          return BuiStat<(String, double)>(
            data: BuiDataset.list(items),
            name: ((String, double) c) => c.$1,
            value: ((String, double) c) => c.$2,
            reduce: const BuiGaugeReduce.all(),
            mappings: _kHttpCodeMappings,
            colorMode: BuiStatColorMode.background,
          );
        },
      ),
      BuiChartExample(
        index: 12,
        id: 'text_sizes',
        title: 'Fixed text sizes',
        description:
            'title_size and value_size instead of fitted text, with the name shown.',
        codeSnippet: '''
BuiStat<List<double>>(
  data: BuiDataset.frame(regions),
  xField: 'time',
  fields: const ['us-east'],
  reduce: const BuiGaugeReduce.calc(BuiCalc.max),
  textMode: BuiGaugeTextMode.valueAndName,
  titleSize: 14,
  valueSize: 40,
  color: const BuiGaugeColor.fixed(Color(0xFFD20F39)),
  decimals: 0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiStat<List<double>>(
          data: BuiDataset.frame(_buildStatRegionsFrame(seed: seed)),
          xField: 'time',
          fields: const <String>['us-east'],
          reduce: const BuiGaugeReduce.calc(BuiCalc.max),
          textMode: BuiGaugeTextMode.valueAndName,
          titleSize: 14.0,
          valueSize: 40.0,
          color: const BuiGaugeColor.fixed(Color(0xFFD20F39)),
          decimals: 0,
        ),
      ),
      BuiChartExample(
        index: 13,
        id: 'live',
        title: 'Live data',
        description: 'A signal as data: value, sparkline and change update.',
        codeSnippet: '''
BuiStat<Sample>(
  data: BuiDataset.listenable(samplesNotifier),
  value: (s) => s.cpu,
  x: (s) => s.time,
  showPercentChange: true,
  thresholds: loadThresholds,
  format: _fmtPct1,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            _LiveSignalDemo<_StatSample>(
              actionLabel: 'Load the next hour',
              seed: seed,
              generate: (int round) => _buildStatSamples(1, shuffleSeed: round),
              builder: (BuiDataset<_StatSample> ds) => BuiStat<_StatSample>(
                data: ds,
                value: (_StatSample s) => s.cpu,
                x: (_StatSample s) => s.time,
                showPercentChange: true,
                thresholds: _kTimelineThresholds,
                format: _fmtPct1,
              ),
            ),
      ),
    ],
  );
}

BuiChartSpec _buildGaugeSpec() {
  return BuiChartSpec(
    order: 12,
    slug: 'gauge',
    name: 'Gauge',
    tag: 'Gauge',
    dartClassName: 'BuiGauge',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'a value on an arc or ring against its range and thresholds',
    upstreamSource: 'addons/bui-charts/src/gauge/mod.rs',
    doc: kGaugeDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'basic',
        title: 'Gauge',
        description:
            'The last CPU reading on a 220° arc with threshold markers and a sparkline.',
        codeSnippet: '''
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  thresholds: loadThresholds,
  format: (v) => '\${v.toStringAsFixed(0)}%',
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<_StatSample>(
          data: BuiDataset.list(
            _buildStatSamples(1, count: 40, shuffleSeed: seed),
          ),
          value: (_StatSample s) => s.cpu,
          x: (_StatSample s) => s.time,
          thresholds: _kLoad85Thresholds,
          format: _fmtPct0,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'circle',
        title: 'Circle',
        description: 'shape Circle: a full ring.',
        codeSnippet: '''
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  shape: BuiGaugeShape.circle,
  thresholds: loadThresholds,
  format: _fmtPct0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<_StatSample>(
          data: BuiDataset.list(
            _buildStatSamples(2, count: 40, shuffleSeed: seed),
          ),
          value: (_StatSample s) => s.cpu,
          x: (_StatSample s) => s.time,
          shape: BuiGaugeShape.circle,
          thresholds: _kLoad85Thresholds,
          format: _fmtPct0,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'rounded',
        title: 'Rounded bar',
        description: 'Rounded ends, a wider bar and point markers.',
        codeSnippet: '''
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  barShape: BuiGaugeBarShape.rounded,
  barWidthFactor: 0.8,
  sparkline: false,
  thresholds: loadThresholds,
  format: _fmtPct0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<_StatSample>(
          data: BuiDataset.list(
            _buildStatSamples(3, count: 40, shuffleSeed: seed),
          ),
          value: (_StatSample s) => s.cpu,
          x: (_StatSample s) => s.time,
          barShape: BuiGaugeBarShape.rounded,
          barWidthFactor: 0.8,
          sparkline: false,
          thresholds: _kLoad85Thresholds,
          format: _fmtPct0,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'segments',
        title: 'Segments',
        description:
            '20 segments, each coloured by the threshold it represents.',
        codeSnippet: '''
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  x: (s) => s.time,
  segmentCount: 20,
  segmentSpacing: 0.4,
  sparkline: false,
  thresholds: loadThresholds,
  format: _fmtPct0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<_StatSample>(
          data: BuiDataset.list(
            _buildStatSamples(4, count: 40, shuffleSeed: seed),
          ),
          value: (_StatSample s) => s.cpu,
          x: (_StatSample s) => s.time,
          segmentCount: 20,
          segmentSpacing: 0.4,
          sparkline: false,
          thresholds: _kLoad85Thresholds,
          format: _fmtPct0,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'effects',
        title: 'Effects',
        description: 'Gradient, bar glow, centre glow and a glowing endpoint.',
        codeSnippet: '''
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.temperature,
  x: (s) => s.time,
  min: 0,
  max: 100,
  effects: const BuiGaugeEffects.all(),
  barShape: BuiGaugeBarShape.rounded,
  endpointMarker: BuiGaugeEndpointMarker.glow,
  thresholds: heatThresholds,
  format: _fmtCelsius,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<_StatSample>(
          data: BuiDataset.list(
            _buildStatSamples(5, count: 40, shuffleSeed: seed),
          ),
          value: (_StatSample s) => s.temperature,
          x: (_StatSample s) => s.time,
          min: 0.0,
          max: 100.0,
          effects: const BuiGaugeEffects.all(),
          barShape: BuiGaugeBarShape.rounded,
          endpointMarker: BuiGaugeEndpointMarker.glow,
          thresholds: _kHeatThresholds,
          format: _fmtCelsius,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'labels',
        title: 'Threshold labels',
        description: 'Threshold values written around the arc.',
        codeSnippet: '''
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.temperature,
  x: (s) => s.time,
  showThresholdLabels: true,
  sparkline: false,
  thresholds: heatThresholds,
  format: _fmtCelsius,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<_StatSample>(
          data: BuiDataset.list(
            _buildStatSamples(6, count: 40, shuffleSeed: seed),
          ),
          value: (_StatSample s) => s.temperature,
          x: (_StatSample s) => s.time,
          showThresholdLabels: true,
          sparkline: false,
          thresholds: _kHeatThresholds,
          format: _fmtCelsius,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'neutral',
        title: 'Neutral point',
        description: 'The bar grows from 0 in either direction.',
        codeSnippet: '''
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.balance,
  x: (s) => s.time,
  min: -50,
  max: 50,
  neutral: 0,
  showThresholdMarkers: false,
  showThresholdLabels: true,
  color: const BuiGaugeColor.scheme(BuiChartScheme.redYellowGreen),
  decimals: 1,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<_StatSample>(
          data: BuiDataset.list(
            _buildStatSamples(7, count: 40, shuffleSeed: seed),
          ),
          value: (_StatSample s) => s.balance,
          x: (_StatSample s) => s.time,
          min: -50.0,
          max: 50.0,
          neutral: 0.0,
          showThresholdMarkers: false,
          showThresholdLabels: true,
          color: const BuiGaugeColor.scheme(BuiChartScheme.redYellowGreen),
          decimals: 1,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'many',
        title: 'Many gauges',
        description: 'Every field of a frame, laid out in a grid.',
        codeSnippet: '''
BuiGauge<List<double>>(
  data: BuiDataset.frame(nodes),
  xField: 'time',
  thresholds: loadThresholds,
  format: _fmtPct0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<List<double>>(
          data: BuiDataset.frame(_buildGaugeNodesFrame(seed: seed)),
          xField: 'time',
          thresholds: _kLoad85Thresholds,
          format: _fmtPct0,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'scheme_rings',
        title: 'Colour scheme',
        description: 'Blue–yellow–red scheme as a gradient on rings.',
        codeSnippet: '''
BuiGauge<List<double>>(
  data: BuiDataset.frame(nodes),
  xField: 'time',
  fields: const ['node-2', 'node-3'],
  shape: BuiGaugeShape.circle,
  color: const BuiGaugeColor.scheme(BuiChartScheme.blueYellowRed),
  effects: const BuiGaugeEffects(gradient: true),
  barShape: BuiGaugeBarShape.rounded,
  format: _fmtPct0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<List<double>>(
          data: BuiDataset.frame(_buildGaugeNodesFrame(seed: seed)),
          xField: 'time',
          fields: const <String>['node-2', 'node-3'],
          shape: BuiGaugeShape.circle,
          color: const BuiGaugeColor.scheme(BuiChartScheme.blueYellowRed),
          effects: const BuiGaugeEffects(gradient: true),
          barShape: BuiGaugeBarShape.rounded,
          format: _fmtPct0,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'row',
        title: 'Manual sizing',
        description: 'A row of gauges at least 140 px wide.',
        codeSnippet: '''
BuiGauge<List<double>>(
  data: BuiDataset.frame(nodes),
  xField: 'time',
  orientation: BuiBarOrientation.vertical,
  sizing: const BuiGaugeSizing.manual(minWidth: 140, minHeight: 75, maxHeight: 300),
  textMode: BuiGaugeTextMode.valueAndName,
  sparkline: false,
  reduce: const BuiGaugeReduce.calc(BuiCalc.mean),
  thresholds: loadThresholds,
  format: _fmtPct0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<List<double>>(
          data: BuiDataset.frame(_buildGaugeNodesFrame(seed: seed)),
          xField: 'time',
          orientation: BuiBarOrientation.vertical,
          sizing: const BuiGaugeSizing.manual(
            minWidth: 140.0,
            minHeight: 75.0,
            maxHeight: 300.0,
          ),
          textMode: BuiGaugeTextMode.valueAndName,
          sparkline: false,
          reduce: const BuiGaugeReduce.calc(BuiCalc.mean),
          thresholds: _kLoad85Thresholds,
          format: _fmtPct0,
        ),
      ),
      BuiChartExample(
        index: 10,
        id: 'palette',
        title: 'Palette colours',
        description: 'One palette colour per gauge, with gradient and glow.',
        codeSnippet: '''
BuiGauge<List<double>>(
  data: BuiDataset.frame(nodes),
  xField: 'time',
  fields: const ['node-1', 'node-4'],
  color: const BuiGaugeColor.palette(),
  effects: const BuiGaugeEffects(gradient: true, barGlow: true),
  showThresholdMarkers: false,
  barWidthFactor: 0.3,
  format: _fmtPct0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<List<double>>(
          data: BuiDataset.frame(_buildGaugeNodesFrame(seed: seed)),
          xField: 'time',
          fields: const <String>['node-1', 'node-4'],
          color: const BuiGaugeColor.palette(),
          effects: const BuiGaugeEffects(gradient: true, barGlow: true),
          showThresholdMarkers: false,
          barWidthFactor: 0.3,
          format: _fmtPct0,
        ),
      ),
      BuiChartExample(
        index: 11,
        id: 'quiet',
        title: 'No text',
        description: 'text_mode None, no markers, no sparkline.',
        codeSnippet: '''
BuiGauge<Sample>(
  data: BuiDataset.list(samples),
  value: (s) => s.cpu,
  textMode: BuiGaugeTextMode.none,
  sparkline: false,
  showThresholdMarkers: false,
  endpointMarker: BuiGaugeEndpointMarker.none,
  color: const BuiGaugeColor.fixed(Color(0xFF8839EF)),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGauge<_StatSample>(
          data: BuiDataset.list(
            _buildStatSamples(8, count: 40, shuffleSeed: seed),
          ),
          value: (_StatSample s) => s.cpu,
          textMode: BuiGaugeTextMode.none,
          sparkline: false,
          showThresholdMarkers: false,
          endpointMarker: BuiGaugeEndpointMarker.none,
          color: const BuiGaugeColor.fixed(Color(0xFF8839EF)),
        ),
      ),
      BuiChartExample(
        index: 12,
        id: 'live',
        title: 'Live data',
        description: 'A signal as data: the gauge redraws when it changes.',
        codeSnippet: '''
BuiGauge<Sample>(
  data: BuiDataset.listenable(samplesNotifier),
  value: (s) => s.cpu,
  x: (s) => s.time,
  barShape: BuiGaugeBarShape.rounded,
  effects: const BuiGaugeEffects(gradient: true),
  thresholds: loadThresholds,
  format: _fmtPct0,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            _LiveSignalDemo<_StatSample>(
              actionLabel: 'Load new readings',
              seed: seed,
              generate: (int round) =>
                  _buildStatSamples(1, count: 40, shuffleSeed: round),
              builder: (BuiDataset<_StatSample> ds) => BuiGauge<_StatSample>(
                data: ds,
                value: (_StatSample s) => s.cpu,
                x: (_StatSample s) => s.time,
                barShape: BuiGaugeBarShape.rounded,
                effects: const BuiGaugeEffects(gradient: true),
                thresholds: _kLoad85Thresholds,
                format: _fmtPct0,
              ),
            ),
      ),
    ],
  );
}

BuiChartSpec _buildParetoSpec() {
  return BuiChartSpec(
    order: 20,
    slug: 'pareto',
    name: 'Pareto',
    tag: 'Pareto',
    dartClassName: 'BuiPareto',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.quality,
    blurb: 'Causes, process stability, method agreement.',
    upstreamSource: 'addons/bui-charts/src/derived/category.rs',
    doc: kParetoDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'causes',
        title: 'Defect causes',
        description:
            'Bars sorted largest first and the cumulative share; the dashed line marks 80%.',
        codeSnippet: '''
BuiPareto<Defect>(
  data: BuiDataset.list(defects),
  name: (d) => d.cause,
  value: (d) => d.count,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiPareto<_DefectItem>(
          data: BuiDataset.list(_jitterDefects(_kDefaultDefects, seed)),
          name: (_DefectItem d) => d.cause,
          value: (_DefectItem d) => d.count,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'values',
        title: 'Labels and 90% line',
        description: 'Counts written on the bars and a 90% threshold.',
        codeSnippet: '''
BuiPareto<Defect>(
  data: BuiDataset.list(defects),
  name: (d) => d.cause,
  value: (d) => d.count,
  showValues: true,
  threshold: 90,
  color: const Color(0xFF8839EF),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiPareto<_DefectItem>(
          data: BuiDataset.list(_jitterDefects(_kDefaultDefects, seed)),
          name: (_DefectItem d) => d.cause,
          value: (_DefectItem d) => d.count,
          showValues: true,
          threshold: 90.0,
          color: const Color(0xFF8839EF),
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'tickets',
        title: 'Support tickets',
        description: 'Which areas cause most tickets.',
        codeSnippet: '''
BuiPareto<Defect>(
  data: BuiDataset.list(tickets),
  name: (d) => d.cause,
  value: (d) => d.count,
  lineColor: const Color(0xFFDF8E1D),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiPareto<_DefectItem>(
          data: BuiDataset.list(
            _jitterDefects(const <(String, double)>[
              ('Login', 412.0),
              ('Billing', 198.0),
              ('Export', 120.0),
              ('Search', 64.0),
              ('Mobile', 41.0),
              ('API', 22.0),
            ], seed),
          ),
          name: (_DefectItem d) => d.cause,
          value: (_DefectItem d) => d.count,
          lineColor: const Color(0xFFDF8E1D),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'bare',
        title: 'No legend or tooltip',
        description: 'The defect chart with only bars and lines.',
        codeSnippet: '''
BuiPareto<Defect>(
  data: BuiDataset.list(defects),
  name: (d) => d.cause,
  value: (d) => d.count,
  legend: const BuiLegendConfig.hidden(),
  tooltip: const BuiTooltipConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiPareto<_DefectItem>(
          data: BuiDataset.list(_jitterDefects(_kDefaultDefects, seed)),
          name: (_DefectItem d) => d.cause,
          value: (_DefectItem d) => d.count,
          legend: const BuiLegendConfig.hidden(),
          tooltip: const BuiTooltipConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'side_legend',
        title: 'Legend on the right',
        description: 'Order returns with the legend beside the plot.',
        codeSnippet: '''
BuiPareto<Defect>(
  data: BuiDataset.list(returns),
  name: (d) => d.cause,
  value: (d) => d.count,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiPareto<_DefectItem>(
          data: BuiDataset.list(_jitterDefects(_kReturnDefects, seed)),
          name: (_DefectItem d) => d.cause,
          value: (_DefectItem d) => d.count,
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'returned',
        title: 'Returns at 70%',
        description: 'Custom colours, labels and a 70% threshold.',
        codeSnippet: '''
BuiPareto<Defect>(
  data: BuiDataset.list(returns),
  name: (d) => d.cause,
  value: (d) => d.count,
  showValues: true,
  threshold: 70,
  color: const Color(0xFF04A5E5),
  lineColor: const Color(0xFFD20F39),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiPareto<_DefectItem>(
          data: BuiDataset.list(_jitterDefects(_kReturnDefects, seed)),
          name: (_DefectItem d) => d.cause,
          value: (_DefectItem d) => d.count,
          showValues: true,
          threshold: 70.0,
          color: const Color(0xFF04A5E5),
          lineColor: const Color(0xFFD20F39),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'downtime',
        title: 'Machine downtime',
        description: 'Ten machines, minutes lost, with labels and a 75% line.',
        codeSnippet: '''
BuiPareto<Defect>(
  data: BuiDataset.list(downtime),
  name: (d) => d.cause,
  value: (d) => d.count,
  showValues: true,
  threshold: 75,
  color: const Color(0xFFFE640B),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiPareto<_DefectItem>(
          data: BuiDataset.list(
            _jitterDefects(const <(String, double)>[
              ('Press 4', 540.0),
              ('Lathe 2', 310.0),
              ('Welder', 205.0),
              ('Conveyor', 120.0),
              ('Packer', 85.0),
              ('Mixer', 40.0),
              ('Labeller', 22.0),
              ('Oven', 18.0),
              ('Robot arm', 11.0),
              ('Other', 30.0),
            ], seed),
          ),
          name: (_DefectItem d) => d.cause,
          value: (_DefectItem d) => d.count,
          showValues: true,
          threshold: 75.0,
          color: const Color(0xFFFE640B),
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'few',
        title: 'Three causes',
        description: 'Complaints where one cause is already 70%.',
        codeSnippet: '''
BuiPareto<Defect>(
  data: BuiDataset.list(few),
  name: (d) => d.cause,
  value: (d) => d.count,
  showValues: true,
  threshold: 90,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiPareto<_DefectItem>(
          data: BuiDataset.list(
            _jitterDefects(const <(String, double)>[
              ('Late', 70.0),
              ('Wrong', 20.0),
              ('Rude', 10.0),
            ], seed),
          ),
          name: (_DefectItem d) => d.cause,
          value: (_DefectItem d) => d.count,
          showValues: true,
          threshold: 90.0,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'complaints',
        title: 'Twelve categories',
        description: 'A long tail of tenant complaints against a 60% line.',
        codeSnippet: '''
BuiPareto<Defect>(
  data: BuiDataset.list(complaints),
  name: (d) => d.cause,
  value: (d) => d.count,
  threshold: 60,
  color: const Color(0xFF40A02B),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiPareto<_DefectItem>(
          data: BuiDataset.list(
            _jitterDefects(const <(String, double)>[
              ('Noise', 18.0),
              ('Parking', 15.0),
              ('Waste', 14.0),
              ('Rent', 12.0),
              ('Heating', 11.0),
              ('Lifts', 9.0),
              ('Pests', 7.0),
              ('Smell', 5.0),
              ('Lighting', 4.0),
              ('Security', 3.0),
              ('Post', 2.0),
              ('Pets', 1.0),
            ], seed),
          ),
          name: (_DefectItem d) => d.cause,
          value: (_DefectItem d) => d.count,
          threshold: 60.0,
          color: const Color(0xFF40A02B),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'small_batch',
        title: 'Small batch',
        description: 'Only seven defects in a batch, with a 95% threshold.',
        codeSnippet: '''
BuiPareto<Defect>(
  data: BuiDataset.list(batch),
  name: (d) => d.cause,
  value: (d) => d.count,
  showValues: true,
  threshold: 95,
  lineColor: const Color(0xFF7287FD),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiPareto<_DefectItem>(
          data: BuiDataset.list(
            _jitterDefects(const <(String, double)>[
              ('Burr', 3.0),
              ('Crack', 2.0),
              ('Porosity', 1.0),
              ('Warp', 1.0),
            ], seed),
          ),
          name: (_DefectItem d) => d.cause,
          value: (_DefectItem d) => d.count,
          showValues: true,
          threshold: 95.0,
          lineColor: const Color(0xFF7287FD),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildControlChartSpec() {
  return BuiChartSpec(
    order: 22,
    slug: 'control-chart',
    name: 'Control Chart',
    tag: 'ControlChart',
    dartClassName: 'BuiControlChart',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.quality,
    blurb: 'Causes, process stability, method agreement.',
    upstreamSource: 'addons/bui-charts/src/derived/quality.rs',
    doc: kControlChartDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'in_control',
        title: 'In control',
        description:
            'Centre line and ±3σ limits from the average moving range.',
        codeSnippet: '''
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiControlChart<_ProcessSample>(
              data: BuiDataset.list(
                _buildProcessSamples(60, 1, 0.0, shuffleSeed: seed),
              ),
              x: (_ProcessSample s) => s.time,
              value: (_ProcessSample s) => s.diameter,
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'shifted',
        title: 'Process shift',
        description:
            'A late shift crosses the upper limit; points out of control are marked. Zones at ±1σ and ±2σ.',
        codeSnippet: '''
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  zones: true,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiControlChart<_ProcessSample>(
              data: BuiDataset.list(
                _buildProcessSamples(60, 2, 0.35, shuffleSeed: seed),
              ),
              x: (_ProcessSample s) => s.time,
              value: (_ProcessSample s) => s.diameter,
              zones: true,
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'specified',
        title: 'Known centre and σ',
        description: 'Limits from a target diameter and a known σ.',
        codeSnippet: '''
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  center: 25.0,
  sigma: 0.1,
  limit: 3.0,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiControlChart<_ProcessSample>(
              data: BuiDataset.list(
                _buildProcessSamples(60, 3, 0.2, shuffleSeed: seed),
              ),
              x: (_ProcessSample s) => s.time,
              value: (_ProcessSample s) => s.diameter,
              center: 25.0,
              sigma: 0.1,
              limit: 3.0,
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'zoned',
        title: 'Zones, no legend',
        description:
            'A stable process with ±1σ and ±2σ zones and the legend hidden.',
        codeSnippet: '''
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  zones: true,
  legend: const BuiLegendConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiControlChart<_ProcessSample>(
              data: BuiDataset.list(
                _buildProcessSamples(60, 4, 0.0, shuffleSeed: seed),
              ),
              x: (_ProcessSample s) => s.time,
              value: (_ProcessSample s) => s.diameter,
              zones: true,
              legend: const BuiLegendConfig.hidden(),
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'warning',
        title: '2σ limits',
        description: 'A tighter limit flags more points as out of control.',
        codeSnippet: '''
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  limit: 2.0,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiControlChart<_ProcessSample>(
              data: BuiDataset.list(
                _buildProcessSamples(60, 5, 0.15, shuffleSeed: seed),
              ),
              x: (_ProcessSample s) => s.time,
              value: (_ProcessSample s) => s.diameter,
              limit: 2.0,
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'long_run',
        title: '240 samples',
        description: 'A long run with a late shift and no tooltip.',
        codeSnippet: '''
BuiControlChart<Sample>(
  data: BuiDataset.list(samples240),
  x: (s) => s.time,
  value: (s) => s.diameter,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiControlChart<_ProcessSample>(
              data: BuiDataset.list(
                _buildProcessSamples(240, 6, 0.25, shuffleSeed: seed),
              ),
              x: (_ProcessSample s) => s.time,
              value: (_ProcessSample s) => s.diameter,
              tooltip: const BuiTooltipConfig.hidden(),
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'startup',
        title: '25 samples',
        description: 'A short start-up run in purple.',
        codeSnippet: '''
BuiControlChart<Sample>(
  data: BuiDataset.list(samples25),
  x: (s) => s.time,
  value: (s) => s.diameter,
  color: const Color(0xFF8839EF),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiControlChart<_ProcessSample>(
              data: BuiDataset.list(
                _buildProcessSamples(25, 7, 0.0, shuffleSeed: seed),
              ),
              x: (_ProcessSample s) => s.time,
              value: (_ProcessSample s) => s.diameter,
              color: const Color(0xFF8839EF),
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'falling',
        title: 'Downward shift',
        description:
            'The diameter drops late in the run, with zones and the legend on the right.',
        codeSnippet: '''
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  zones: true,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiControlChart<_ProcessSample>(
              data: BuiDataset.list(
                _buildProcessSamples(60, 8, -0.4, shuffleSeed: seed),
              ),
              x: (_ProcessSample s) => s.time,
              value: (_ProcessSample s) => s.diameter,
              zones: true,
              legend: const BuiLegendConfig.list(
                placement: BuiLegendPlacement.right,
              ),
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'tight_spec',
        title: 'Tight known σ',
        description:
            'A known σ of 0.05 is tighter than the process, so natural noise breaks the limits.',
        codeSnippet: '''
BuiControlChart<Sample>(
  data: BuiDataset.list(samples),
  x: (s) => s.time,
  value: (s) => s.diameter,
  center: 25.0,
  sigma: 0.05,
  zones: true,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiControlChart<_ProcessSample>(
              data: BuiDataset.list(
                _buildProcessSamples(60, 9, 0.0, shuffleSeed: seed),
              ),
              x: (_ProcessSample s) => s.time,
              value: (_ProcessSample s) => s.diameter,
              center: 25.0,
              sigma: 0.05,
              zones: true,
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'wide_limits',
        title: '4σ limits',
        description:
            'Wider limits around a known centre; only a large shift is flagged.',
        codeSnippet: '''
BuiControlChart<Sample>(
  data: BuiDataset.list(samples120),
  x: (s) => s.time,
  value: (s) => s.diameter,
  center: 25.0,
  sigma: 0.1,
  limit: 4.0,
  color: const Color(0xFF179299),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiControlChart<_ProcessSample>(
              data: BuiDataset.list(
                _buildProcessSamples(120, 10, 0.3, shuffleSeed: seed),
              ),
              x: (_ProcessSample s) => s.time,
              value: (_ProcessSample s) => s.diameter,
              center: 25.0,
              sigma: 0.1,
              limit: 4.0,
              color: const Color(0xFF179299),
            ),
      ),
    ],
  );
}

BuiChartSpec _buildBlandAltmanSpec() {
  return BuiChartSpec(
    order: 23,
    slug: 'bland-altman',
    name: 'Bland-Altman',
    tag: 'BlandAltman',
    dartClassName: 'BuiBlandAltman',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.quality,
    blurb: 'Causes, process stability, method agreement.',
    upstreamSource: 'addons/bui-charts/src/derived/quality.rs',
    doc: kBlandAltmanDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'pressure',
        title: 'Two methods',
        description:
            'Difference against mean, with the bias and 95% limits of agreement.',
        codeSnippet: '''
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  aLabel: 'Cuff',
  bLabel: 'Arterial line',
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiBlandAltman<_MethodPair>(
              data: BuiDataset.list(_buildMethodPairs(1, shuffleSeed: seed)),
              a: (_MethodPair r) => r.cuff,
              b: (_MethodPair r) => r.arterial,
              aLabel: 'Cuff',
              bLabel: 'Arterial line',
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'ninety_five',
        title: '99% limits',
        description: 'agreement 2.58 widens the limits to 99%.',
        codeSnippet: '''
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  agreement: 2.58,
  color: const Color(0xFF179299),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiBlandAltman<_MethodPair>(
              data: BuiDataset.list(_buildMethodPairs(2, shuffleSeed: seed)),
              a: (_MethodPair r) => r.cuff,
              b: (_MethodPair r) => r.arterial,
              agreement: 2.58,
              color: const Color(0xFF179299),
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'biased',
        title: 'Proportional bias',
        description:
            'One method reads 8% high: the differences grow with the mean.',
        codeSnippet: '''
BuiBlandAltman<Reading>(
  data: BuiDataset.list(biasedReadings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiBlandAltman<_MethodPair>(
              data: BuiDataset.list(
                _buildMethodPairs(3, scale: 1.08, shuffleSeed: seed),
              ),
              a: (_MethodPair r) => r.cuff,
              b: (_MethodPair r) => r.arterial,
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'bare',
        title: 'No legend or tooltip',
        description: 'Only the points and the three lines.',
        codeSnippet: '''
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  legend: const BuiLegendConfig.hidden(),
  tooltip: const BuiTooltipConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiBlandAltman<_MethodPair>(
              data: BuiDataset.list(_buildMethodPairs(4, shuffleSeed: seed)),
              a: (_MethodPair r) => r.cuff,
              b: (_MethodPair r) => r.arterial,
              legend: const BuiLegendConfig.hidden(),
              tooltip: const BuiTooltipConfig.hidden(),
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'one_sigma',
        title: '±1 SD limits',
        description: 'agreement 1 narrows the limits to about 68%.',
        codeSnippet: '''
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  agreement: 1.0,
  color: const Color(0xFF8839EF),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiBlandAltman<_MethodPair>(
              data: BuiDataset.list(_buildMethodPairs(5, shuffleSeed: seed)),
              a: (_MethodPair r) => r.cuff,
              b: (_MethodPair r) => r.arterial,
              agreement: 1.0,
              color: const Color(0xFF8839EF),
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'constant_offset',
        title: 'Constant offset',
        description:
            'The cuff reads 10 mmHg high everywhere, so the bias line sits above zero.',
        codeSnippet: '''
BuiBlandAltman<Reading>(
  data: BuiDataset.list(offsetReadings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  aLabel: 'Cuff',
  bLabel: 'Arterial line',
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiBlandAltman<_MethodPair>(
              data: BuiDataset.list(
                _buildMethodPairs(6, offset: 10.0, shuffleSeed: seed),
              ),
              a: (_MethodPair r) => r.cuff,
              b: (_MethodPair r) => r.arterial,
              aLabel: 'Cuff',
              bLabel: 'Arterial line',
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'under_reading',
        title: 'Under-reading',
        description:
            'A wrist device reads 10% low, with the legend on the right.',
        codeSnippet: '''
BuiBlandAltman<Reading>(
  data: BuiDataset.list(wristReadings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  aLabel: 'Wrist',
  bLabel: 'Arterial line',
  color: const Color(0xFFDF8E1D),
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiBlandAltman<_MethodPair>(
              data: BuiDataset.list(
                _buildMethodPairs(7, scale: 0.9, shuffleSeed: seed),
              ),
              a: (_MethodPair r) => r.cuff,
              b: (_MethodPair r) => r.arterial,
              aLabel: 'Wrist',
              bLabel: 'Arterial line',
              color: const Color(0xFFDF8E1D),
              legend: const BuiLegendConfig.list(
                placement: BuiLegendPlacement.right,
              ),
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'wide_agreement',
        title: '3 SD limits',
        description: 'A very conservative band of agreement.',
        codeSnippet: '''
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  agreement: 3.0,
  color: const Color(0xFF179299),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiBlandAltman<_MethodPair>(
              data: BuiDataset.list(
                _buildMethodPairs(8, offset: -4.0, shuffleSeed: seed),
              ),
              a: (_MethodPair r) => r.cuff,
              b: (_MethodPair r) => r.arterial,
              agreement: 3.0,
              color: const Color(0xFF179299),
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'swapped',
        title: 'Methods swapped',
        description: 'Swapping a and b flips the sign of the differences.',
        codeSnippet: '''
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.arterial,
  b: (r) => r.cuff,
  aLabel: 'Arterial line',
  bLabel: 'Cuff',
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiBlandAltman<_MethodPair>(
              data: BuiDataset.list(_buildMethodPairs(9, shuffleSeed: seed)),
              a: (_MethodPair r) => r.arterial,
              b: (_MethodPair r) => r.cuff,
              aLabel: 'Arterial line',
              bLabel: 'Cuff',
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'well_matched',
        title: 'One-sided 95%',
        description: 'A small bias and 1.645 SD limits for a one-sided check.',
        codeSnippet: '''
BuiBlandAltman<Reading>(
  data: BuiDataset.list(readings),
  a: (r) => r.cuff,
  b: (r) => r.arterial,
  aLabel: 'Oscillometric',
  bLabel: 'Invasive',
  agreement: 1.645,
  color: const Color(0xFF40A02B),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiBlandAltman<_MethodPair>(
              data: BuiDataset.list(
                _buildMethodPairs(10, offset: -3.0, shuffleSeed: seed),
              ),
              a: (_MethodPair r) => r.cuff,
              b: (_MethodPair r) => r.arterial,
              aLabel: 'Oscillometric',
              bLabel: 'Invasive',
              agreement: 1.645,
              color: const Color(0xFF40A02B),
            ),
      ),
    ],
  );
}

BuiChartSpec _buildGanttSpec() {
  return BuiChartSpec(
    order: 45,
    slug: 'gantt',
    name: 'Gantt',
    tag: 'Gantt',
    dartClassName: 'BuiGantt',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    upstreamSource: 'addons/bui-charts/src/derived/flow.rs',
    doc: kGanttDoc,
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'project',
        title: 'Project plan',
        description: 'One row per task, coloured by team.',
        codeSnippet: '''
BuiGantt<Task>(
  data: BuiDataset.list(plan),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGantt<_GanttTask>(
          data: BuiDataset.list(_buildTasks(_kPlanTasks, seed)),
          name: (_GanttTask t) => t.name,
          start: (_GanttTask t) => t.start,
          end: (_GanttTask t) => t.end,
          group: (_GanttTask t) => t.team,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'by_task',
        title: 'Task names',
        description: 'Bars labelled by task, thinner rows, no legend.',
        codeSnippet: '''
BuiGantt<Task>(
  data: BuiDataset.list(plan),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  rowHeight: 0.5,
  legend: const BuiLegendConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGantt<_GanttTask>(
          data: BuiDataset.list(_buildTasks(_kPlanTasks, seed)),
          name: (_GanttTask t) => t.name,
          start: (_GanttTask t) => t.start,
          end: (_GanttTask t) => t.end,
          rowHeight: 0.5,
          legend: const BuiLegendConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'sprint',
        title: 'Sprint',
        description: 'Short tasks without labels.',
        codeSnippet: '''
BuiGantt<Task>(
  data: BuiDataset.list(sprintTasks),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  showValue: BuiVisibilityMode.never,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final sprintRaw = <(String, String, double, double)>[
            for (final r in _kPlanTasks.take(4))
              (r.$1, r.$2, r.$3, r.$3 + (r.$4 - r.$3) * 0.5),
          ];
          return BuiGantt<_GanttTask>(
            data: BuiDataset.list(_buildTasks(sprintRaw, seed)),
            name: (_GanttTask t) => t.name,
            start: (_GanttTask t) => t.start,
            end: (_GanttTask t) => t.end,
            group: (_GanttTask t) => t.team,
            showValue: BuiVisibilityMode.never,
          );
        },
      ),
      BuiChartExample(
        index: 3,
        id: 'construction',
        title: 'Construction',
        description: 'Nine trades overlapping across ten weeks.',
        codeSnippet: '''
BuiGantt<Task>(
  data: BuiDataset.list(building),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGantt<_GanttTask>(
          data: BuiDataset.list(_buildTasks(_kBuildingTasks, seed)),
          name: (_GanttTask t) => t.name,
          start: (_GanttTask t) => t.start,
          end: (_GanttTask t) => t.end,
          group: (_GanttTask t) => t.team,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'conference',
        title: 'Conference',
        description: 'Always-visible labels on tasks grouped by workstream.',
        codeSnippet: '''
BuiGantt<Task>(
  data: BuiDataset.list(conference),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  showValue: BuiVisibilityMode.always,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGantt<_GanttTask>(
          data: BuiDataset.list(
            _buildTasks(const <(String, String, double, double)>[
              ('Venue', 'Logistics', 0.0, 14.0),
              ('Speakers', 'Programme', 4.0, 30.0),
              ('Sponsors', 'Sales', 8.0, 40.0),
              ('Tickets', 'Sales', 20.0, 60.0),
              ('Marketing', 'Sales', 16.0, 58.0),
              ('Schedule', 'Programme', 28.0, 42.0),
              ('Event day', 'Logistics', 60.0, 62.0),
            ], seed),
          ),
          name: (_GanttTask t) => t.name,
          start: (_GanttTask t) => t.start,
          end: (_GanttTask t) => t.end,
          group: (_GanttTask t) => t.team,
          showValue: BuiVisibilityMode.always,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'legend_right',
        title: 'Legend on the right',
        description: 'The team legend moved beside the chart.',
        codeSnippet: '''
BuiGantt<Task>(
  data: BuiDataset.list(plan),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGantt<_GanttTask>(
          data: BuiDataset.list(_buildTasks(_kPlanTasks, seed)),
          name: (_GanttTask t) => t.name,
          start: (_GanttTask t) => t.start,
          end: (_GanttTask t) => t.end,
          group: (_GanttTask t) => t.team,
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'no_tooltip',
        title: 'No tooltip',
        description: 'Hovering a bar shows nothing.',
        codeSnippet: '''
BuiGantt<Task>(
  data: BuiDataset.list(plan),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGantt<_GanttTask>(
          data: BuiDataset.list(_buildTasks(_kPlanTasks, seed)),
          name: (_GanttTask t) => t.name,
          start: (_GanttTask t) => t.start,
          end: (_GanttTask t) => t.end,
          group: (_GanttTask t) => t.team,
          tooltip: const BuiTooltipConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'thick_bars',
        title: 'Thick bars',
        description: 'Bars fill almost the whole row.',
        codeSnippet: '''
BuiGantt<Task>(
  data: BuiDataset.list(building),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  rowHeight: 0.95,
  legend: const BuiLegendConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGantt<_GanttTask>(
          data: BuiDataset.list(_buildTasks(_kBuildingTasks, seed)),
          name: (_GanttTask t) => t.name,
          start: (_GanttTask t) => t.start,
          end: (_GanttTask t) => t.end,
          group: (_GanttTask t) => t.team,
          rowHeight: 0.95,
          legend: const BuiLegendConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'slim_bars',
        title: 'Slim bars',
        description: 'Bars take under a third of each row.',
        codeSnippet: '''
BuiGantt<Task>(
  data: BuiDataset.list(plan),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  group: (t) => t.team,
  rowHeight: 0.3,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGantt<_GanttTask>(
          data: BuiDataset.list(_buildTasks(_kPlanTasks, seed)),
          name: (_GanttTask t) => t.name,
          start: (_GanttTask t) => t.start,
          end: (_GanttTask t) => t.end,
          group: (_GanttTask t) => t.team,
          rowHeight: 0.3,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'migration',
        title: 'Data migration',
        description: 'A single sequence of steps with no groups or legend.',
        codeSnippet: '''
BuiGantt<Task>(
  data: BuiDataset.list(migration),
  name: (t) => t.name,
  start: (t) => t.start,
  end: (t) => t.end,
  legend: const BuiLegendConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiGantt<_GanttTask>(
          data: BuiDataset.list(
            _buildTasks(const <(String, String, double, double)>[
              ('Audit', 'Data', 0.0, 5.0),
              ('Schema', 'Data', 3.0, 10.0),
              ('Backfill', 'Data', 9.0, 21.0),
              ('Dual write', 'Data', 15.0, 28.0),
              ('Cutover', 'Data', 28.0, 30.0),
              ('Cleanup', 'Data', 30.0, 36.0),
            ], seed),
          ),
          name: (_GanttTask t) => t.name,
          start: (_GanttTask t) => t.start,
          end: (_GanttTask t) => t.end,
          legend: const BuiLegendConfig.hidden(),
        ),
      ),
    ],
  );
}

final List<BuiChartSpec> _kSlice3Charts =
    List<BuiChartSpec>.unmodifiable(<BuiChartSpec>[
      _buildStateTimelineSpec(),
      _buildBarGaugeSpec(),
      _buildStatusHistorySpec(),
      _buildStatSpec(),
      _buildGaugeSpec(),
      _buildParetoSpec(),
      _buildControlChartSpec(),
      _buildBlandAltmanSpec(),
      _buildGanttSpec(),
    ]);

/// Returns all 9 [BuiChartSpec] entries (`107` runnable examples) owned by
/// Slice 3 (`timelines_gauges_quality`).
List<BuiChartSpec> buildTimelinesGaugesQualityCharts() => _kSlice3Charts;
