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
import 'bui_bump.dart';
import 'bui_dumbbell.dart';
import 'bui_honeycomb.dart';
import 'bui_ishikawa.dart';
import 'bui_lollipop.dart';
import 'bui_slope.dart';

/// Shared country before/after row matching `examples/gallery/category.rs`.
@immutable
class CategoryCountryRow {
  const CategoryCountryRow(this.name, this.before, this.after);

  final String name;
  final double before;
  final double after;
}

/// Shared simple `(name, value)` step/item row matching `examples/gallery/category.rs`.
@immutable
class CategoryStepRow {
  const CategoryStepRow(this.name, this.value);

  final String name;
  final double value;
}

/// Shared `(year, team, points)` rank row matching `examples/gallery/category.rs`.
@immutable
class CategoryRankRow {
  const CategoryRankRow(this.year, this.team, this.points);

  final double year;
  final String team;
  final double points;
}

/// Shared `(group, reason)` Ishikawa row matching `examples/gallery/diagram.rs`.
@immutable
class CategoryCauseRow {
  const CategoryCauseRow(this.group, this.reason);

  final String group;
  final String reason;
}

/// Shared deterministic dataset generators for Slice 5 examples (`seed == 0`
/// matches upstream gallery constants; non-zero `seed` deterministically
/// perturbs values for `"Shuffle data"`).
abstract final class CategoryExampleDatasets {
  static const List<String> months = <String>[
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

  /// Deterministic `[0, 1)` hash matching `finance::noise` semantics.
  static double noise(int key, int seed) {
    final rng = BuiSeededRng(key * 31 + seed * 7919);
    rng.nextUint32();
    return rng.nextDouble();
  }

  static double jitter(double base, int seed, int idx, [double pct = 0.12]) {
    if (seed == 0 || !base.isFinite) return base;
    final delta = (noise(idx + 17, seed) - 0.5) * 2.0 * pct;
    final mag = base == 0.0 ? 1.0 : base.abs();
    return base + mag * delta;
  }

  static List<CategoryCountryRow> countries([int seed = 0]) {
    const raw = <(String, double, double)>[
      ('Norway', 81.6, 83.2),
      ('Japan', 84.1, 84.5),
      ('Brazil', 74.2, 72.8),
      ('India', 68.9, 70.8),
      ('Kenya', 61.2, 66.1),
      ('Chile', 79.4, 80.2),
      ('Poland', 77.6, 76.4),
      ('Canada', 81.9, 82.6),
    ];
    if (seed == 0) {
      return <CategoryCountryRow>[
        for (final r in raw) CategoryCountryRow(r.$1, r.$2, r.$3),
      ];
    }
    final rng = BuiSeededRng(seed ^ 0x101);
    return <CategoryCountryRow>[
      for (final r in raw)
        CategoryCountryRow(
          r.$1,
          double.parse((r.$2 + rng.nextRange(-2.2, 2.2)).toStringAsFixed(1)),
          double.parse((r.$3 + rng.nextRange(-2.5, 2.5)).toStringAsFixed(1)),
        ),
    ];
  }

  static List<CategoryStepRow> steps(
    List<(String, double)> entries, [
    int seed = 0,
  ]) {
    if (seed == 0) {
      return <CategoryStepRow>[
        for (final e in entries) CategoryStepRow(e.$1, e.$2),
      ];
    }
    final rng = BuiSeededRng(seed ^ 0x202);
    return <CategoryStepRow>[
      for (final e in entries)
        CategoryStepRow(
          e.$1,
          double.parse(
            (e.$2 * (1.0 + rng.nextRange(-0.18, 0.18))).toStringAsFixed(1),
          ),
        ),
    ];
  }

  static List<CategoryStepRow> monthly(
    double base,
    double spread,
    int tableSeed,
    int seed,
  ) {
    return <CategoryStepRow>[
      for (var i = 0; i < months.length; i++)
        CategoryStepRow(
          months[i],
          base + noise(tableSeed * 97 + i, seed) * spread,
        ),
    ];
  }

  static List<CategoryStepRow> regions([int seed = 0]) =>
      steps(const <(String, double)>[
        ('Europe', 742.0),
        ('Asia', 1480.0),
        ('Africa', 560.0),
        ('North America', 620.0),
        ('South America', 410.0),
        ('Oceania', 95.0),
        ('Middle East', 330.0),
        ('Central Asia', 120.0),
        ('Caribbean', 64.0),
        ('Nordics', 88.0),
      ], seed);

  static List<CategoryStepRow> languages([int seed = 0]) =>
      steps(const <(String, double)>[
        ('JavaScript', 17.4),
        ('Python', 15.7),
        ('Java', 9.8),
        ('C#', 7.2),
        ('C++', 6.1),
        ('Go', 3.3),
        ('Rust', 2.2),
        ('Swift', 1.4),
      ], seed);

  static List<CategoryStepRow> items(
    String prefix,
    int count,
    int tableSeed,
    double scale,
    int seed,
  ) {
    return <CategoryStepRow>[
      for (var i = 0; i < count; i++)
        CategoryStepRow(
          '$prefix-${(i + 1).toString().padLeft(2, '0')}',
          (noise(tableSeed * 1000 + i, seed) * scale).roundToDouble(),
        ),
    ];
  }

  static List<CategoryRankRow> ranking(
    List<String> teams,
    int startYear,
    int endYear,
    int seed,
  ) {
    final out = <CategoryRankRow>[];
    for (var year = startYear; year <= endYear; year++) {
      for (var i = 0; i < teams.length; i++) {
        out.add(
          CategoryRankRow(
            year.toDouble(),
            teams[i],
            40.0 + noise(year * 10 + i, seed) * 50.0,
          ),
        );
      }
    }
    return out;
  }

  static List<CategoryRankRow> standings([int seed = 0]) => ranking(
    const <String>['Falcons', 'Rovers', 'United', 'Athletic', 'City'],
    2019,
    2025,
    seed,
  );

  static List<CategoryCauseRow> causes(
    List<(String, String)> entries, [
    int seed = 0,
  ]) {
    final list = <CategoryCauseRow>[
      for (final e in entries) CategoryCauseRow(e.$1, e.$2),
    ];
    if (seed == 0 || list.length <= 2) return list;
    return BuiSeededRng(seed ^ 0x303).shuffled(list);
  }

  static List<CategoryCauseRow> factoryCauses([int seed = 0]) =>
      causes(const <(String, String)>[
        ('Machine', 'Worn spindle'),
        ('Machine', 'Loose fixture'),
        ('Method', 'No warm-up'),
        ('Method', 'Wrong feed rate'),
        ('Material', 'Hard batch'),
        ('Material', 'Burrs'),
        ('Man', 'New operator'),
        ('Man', 'Fatigue'),
        ('Measurement', 'Gauge drift'),
        ('Measurement', 'Wrong datum'),
        ('Environment', 'Heat'),
        ('Environment', 'Vibration'),
      ], seed);
}

/// Runnable examples for HoneyComb (`#13`), Ishikawa (`#21`), Lollipop (`#24`),
/// Dumbbell (`#25`), Slope (`#26`), and Bump (`#27`) — 60 examples total.
abstract final class CategoryExamplesPartA {
  static BuiThresholds _serverSteps() =>
      const BuiThresholds.absolute(<(double, Color)>[
        (double.negativeInfinity, Color(0xFF40A02B)),
        (60.0, Color(0xFFDF8E1D)),
        (85.0, Color(0xFFD20F39)),
      ]);

  static List<BuiChartExample> honeycombExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'servers',
      title: 'Server load',
      description:
          'One hexagon per server, coloured by threshold; the grid fills the space.',
      defaultHeight: 320,
      codeSnippet: '''
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('web', 24, 1, 100, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
  thresholds: serverSteps,
  unit: '%',
)''',
      builder: (_, {int seed = 0}) => BuiHoneyComb<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.items('web', 24, 1, 100.0, seed),
        ),
        name: (CategoryStepRow i) => i.name,
        value: (CategoryStepRow i) => i.value,
        thresholds: _serverSteps(),
        unit: '%',
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'default_thresholds',
      title: 'Default thresholds',
      description: 'Without thresholds, good below 80 and bad above.',
      defaultHeight: 288,
      codeSnippet: '''
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('db', 12, 2, 100, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
)''',
      builder: (_, {int seed = 0}) => BuiHoneyComb<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.items('db', 12, 2, 100.0, seed),
        ),
        name: (CategoryStepRow i) => i.name,
        value: (CategoryStepRow i) => i.value,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'percentage',
      title: 'Percentage thresholds',
      description: 'Steps at 50% and 90% of a 2 000 GB range.',
      defaultHeight: 288,
      codeSnippet: '''
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('disk', 16, 3, 2000, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
  max: 2000,
  unit: ' GB',
  thresholds: BuiThresholds.percentage([
    (double.negativeInfinity, Color(0xFF1E66F5)),
    (50, Color(0xFF8839EF)),
    (90, Color(0xFFD20F39)),
  ]),
)''',
      builder: (_, {int seed = 0}) => BuiHoneyComb<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.items('disk', 16, 3, 2000.0, seed),
        ),
        name: (CategoryStepRow i) => i.name,
        value: (CategoryStepRow i) => i.value,
        max: 2000.0,
        unit: ' GB',
        thresholds: const BuiThresholds.percentage(<(double, Color)>[
          (double.negativeInfinity, Color(0xFF1E66F5)),
          (50.0, Color(0xFF8839EF)),
          (90.0, Color(0xFFD20F39)),
        ]),
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'decimals',
      title: 'Two decimals',
      description: 'decimals fixes the value format.',
      defaultHeight: 288,
      codeSnippet: '''
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(loadAverages),
  name: (i) => i.name,
  value: (i) => i.value,
  decimals: 2,
  thresholds: BuiThresholds.absolute([
    (double.negativeInfinity, Color(0xFF40A02B)),
    (2.0, Color(0xFFD20F39)),
  ]),
)''',
      builder: (_, {int seed = 0}) => BuiHoneyComb<CategoryStepRow>(
        data: BuiDataset.list(<CategoryStepRow>[
          for (final item in CategoryExampleDatasets.items(
            'node',
            10,
            4,
            400.0,
            seed,
          ))
            CategoryStepRow(item.name, item.value / 100.0),
        ]),
        name: (CategoryStepRow i) => i.name,
        value: (CategoryStepRow i) => i.value,
        decimals: 2,
        thresholds: const BuiThresholds.absolute(<(double, Color)>[
          (double.negativeInfinity, Color(0xFF40A02B)),
          (2.0, Color(0xFFD20F39)),
        ]),
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'fixed_columns',
      title: 'Nine columns',
      description: 'columns sets the grid width.',
      defaultHeight: 224,
      codeSnippet: '''
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('pod', 18, 5, 100, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
  columns: 9,
  thresholds: serverSteps,
  unit: '%',
)''',
      builder: (_, {int seed = 0}) => BuiHoneyComb<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.items('pod', 18, 5, 100.0, seed),
        ),
        name: (CategoryStepRow i) => i.name,
        value: (CategoryStepRow i) => i.value,
        columns: 9,
        thresholds: _serverSteps(),
        unit: '%',
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'crowd',
      title: 'Eighty services',
      description: 'Labels hide when cells get small; hover to read them.',
      defaultHeight: 320,
      codeSnippet: '''
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('svc', 80, 6, 100, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
  thresholds: serverSteps,
)''',
      builder: (_, {int seed = 0}) => BuiHoneyComb<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.items('svc', 80, 6, 100.0, seed),
        ),
        name: (CategoryStepRow i) => i.name,
        value: (CategoryStepRow i) => i.value,
        thresholds: _serverSteps(),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'few',
      title: 'Three cells',
      description: 'A few large cells.',
      defaultHeight: 256,
      codeSnippet: '''
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list([('api', 42), ('web', 77), ('worker', 93)]),
  name: (i) => i.name,
  value: (i) => i.value,
  thresholds: serverSteps,
  unit: '%',
)''',
      builder: (_, {int seed = 0}) => BuiHoneyComb<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('api', 42.0),
            ('web', 77.0),
            ('worker', 93.0),
          ], seed),
        ),
        name: (CategoryStepRow i) => i.name,
        value: (CategoryStepRow i) => i.value,
        thresholds: _serverSteps(),
        unit: '%',
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'status',
      title: 'Up or down',
      description: '0 and 1 as red and green.',
      defaultHeight: 288,
      codeSnippet: '''
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(items('check', 20, 7, 1, seed)),
  name: (i) => i.name,
  value: (i) => i.value,
  thresholds: BuiThresholds.absolute([
    (double.negativeInfinity, Color(0xFFD20F39)),
    (1.0, Color(0xFF40A02B)),
  ]),
)''',
      builder: (_, {int seed = 0}) => BuiHoneyComb<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.items('check', 20, 7, 1.0, seed),
        ),
        name: (CategoryStepRow i) => i.name,
        value: (CategoryStepRow i) => i.value,
        thresholds: const BuiThresholds.absolute(<(double, Color)>[
          (double.negativeInfinity, Color(0xFFD20F39)),
          (1.0, Color(0xFF40A02B)),
        ]),
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'latency',
      title: 'Endpoint latency',
      description: 'Millisecond steps at 100 and 300.',
      defaultHeight: 288,
      codeSnippet: '''
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(endpoints),
  name: (i) => i.name,
  value: (i) => i.value,
  unit: ' ms',
  thresholds: BuiThresholds.absolute([
    (double.negativeInfinity, Color(0xFF40A02B)),
    (100.0, Color(0xFFDF8E1D)),
    (300.0, Color(0xFFD20F39)),
  ]),
)''',
      builder: (_, {int seed = 0}) => BuiHoneyComb<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('checkout', 120.0),
            ('search', 45.0),
            ('login', 310.0),
            ('cart', 80.0),
            ('profile', 60.0),
            ('payments', 540.0),
            ('images', 30.0),
          ], seed),
        ),
        name: (CategoryStepRow i) => i.name,
        value: (CategoryStepRow i) => i.value,
        unit: ' ms',
        thresholds: const BuiThresholds.absolute(<(double, Color)>[
          (double.negativeInfinity, Color(0xFF40A02B)),
          (100.0, Color(0xFFDF8E1D)),
          (300.0, Color(0xFFD20F39)),
        ]),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'missing',
      title: 'Missing values',
      description: 'Cells with no value are greyed out.',
      defaultHeight: 288,
      codeSnippet: '''
BuiHoneyComb<CategoryStepRow>(
  data: BuiDataset.list(hostsWithMissing),
  name: (i) => i.name,
  value: (i) => i.value,
  thresholds: serverSteps,
  unit: '%',
)''',
      builder: (_, {int seed = 0}) {
        final base = CategoryExampleDatasets.items('host', 14, 8, 100.0, seed);
        return BuiHoneyComb<CategoryStepRow>(
          data: BuiDataset.list(<CategoryStepRow>[
            for (var idx = 0; idx < base.length; idx++)
              CategoryStepRow(
                base[idx].name,
                idx % 5 == 2 ? double.nan : base[idx].value,
              ),
          ]),
          name: (CategoryStepRow i) => i.name,
          value: (CategoryStepRow i) => i.value,
          thresholds: _serverSteps(),
          unit: '%',
        );
      },
    ),
  ];

  static List<BuiChartExample> ishikawaExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'six_m',
      title: 'Six Ms',
      description:
          'Categories alternate above and below the spine; hover a bone to list its causes.',
      defaultHeight: 340,
      codeSnippet: '''
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(factoryCauses),
  effect: 'Oversized bores',
  category: (c) => c.group,
  cause: (c) => c.reason,
)''',
      builder: (_, {int seed = 0}) => BuiIshikawa<CategoryCauseRow>(
        data: BuiDataset.list(CategoryExampleDatasets.factoryCauses(seed)),
        effect: 'Oversized bores',
        category: (CategoryCauseRow c) => c.group,
        cause: (CategoryCauseRow c) => c.reason,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'outage',
      title: 'Incident review',
      description: 'Code, infra, process and monitoring.',
      defaultHeight: 300,
      codeSnippet: '''
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(outageCauses),
  effect: 'Checkout outage',
  category: (c) => c.group,
  cause: (c) => c.reason,
)''',
      builder: (_, {int seed = 0}) => BuiIshikawa<CategoryCauseRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.causes(const <(String, String)>[
            ('Code', 'Unchecked null'),
            ('Code', 'Retry storm'),
            ('Infra', 'Disk full'),
            ('Infra', 'DNS TTL'),
            ('Process', 'No canary'),
            ('Process', 'Friday deploy'),
            ('Monitoring', 'Alert muted'),
            ('Monitoring', 'No SLO'),
          ], seed),
        ),
        effect: 'Checkout outage',
        category: (CategoryCauseRow c) => c.group,
        cause: (CategoryCauseRow c) => c.reason,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'late_delivery',
      title: 'Late delivery',
      description: 'Three categories.',
      defaultHeight: 300,
      codeSnippet: '''
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(deliveryCauses),
  effect: 'Late delivery',
  category: (c) => c.group,
  cause: (c) => c.reason,
)''',
      builder: (_, {int seed = 0}) => BuiIshikawa<CategoryCauseRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.causes(const <(String, String)>[
            ('Suppliers', 'Late parts'),
            ('Suppliers', 'Wrong spec'),
            ('Planning', 'Optimistic dates'),
            ('Planning', 'No buffer'),
            ('Logistics', 'Customs'),
            ('Logistics', 'Carrier delay'),
          ], seed),
        ),
        effect: 'Late delivery',
        category: (CategoryCauseRow c) => c.group,
        cause: (CategoryCauseRow c) => c.reason,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'churn',
      title: 'Customer churn',
      description: 'Categories with one or two causes each.',
      defaultHeight: 300,
      codeSnippet: '''
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(churnCauses),
  effect: 'Customer churn',
  category: (c) => c.group,
  cause: (c) => c.reason,
)''',
      builder: (_, {int seed = 0}) => BuiIshikawa<CategoryCauseRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.causes(const <(String, String)>[
            ('Product', 'Missing feature'),
            ('Product', 'Slow app'),
            ('Price', 'Too expensive'),
            ('Support', 'Slow replies'),
            ('Support', 'No phone line'),
            ('Onboarding', 'Confusing setup'),
            ('Competition', 'Cheaper rival'),
          ], seed),
        ),
        effect: 'Customer churn',
        category: (CategoryCauseRow c) => c.group,
        cause: (CategoryCauseRow c) => c.reason,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'two_bones',
      title: 'Two categories',
      description: 'One above and one below.',
      defaultHeight: 280,
      codeSnippet: '''
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(releaseCauses),
  effect: 'Slow releases',
  category: (c) => c.group,
  cause: (c) => c.reason,
)''',
      builder: (_, {int seed = 0}) => BuiIshikawa<CategoryCauseRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.causes(const <(String, String)>[
            ('People', 'Training'),
            ('People', 'Staffing'),
            ('Tools', 'Old laptops'),
            ('Tools', 'Slow CI'),
          ], seed),
        ),
        effect: 'Slow releases',
        category: (CategoryCauseRow c) => c.group,
        cause: (CategoryCauseRow c) => c.reason,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'single',
      title: 'One category',
      description: 'Only the top side.',
      defaultHeight: 256,
      codeSnippet: '''
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(weatherCauses),
  effect: 'Cancelled match',
  category: (c) => c.group,
  cause: (c) => c.reason,
)''',
      builder: (_, {int seed = 0}) => BuiIshikawa<CategoryCauseRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.causes(const <(String, String)>[
            ('Weather', 'Rain'),
            ('Weather', 'Wind'),
            ('Weather', 'Snow'),
          ], seed),
        ),
        effect: 'Cancelled match',
        category: (CategoryCauseRow c) => c.group,
        cause: (CategoryCauseRow c) => c.reason,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'many_causes',
      title: 'Many causes',
      description: 'Five causes on one bone.',
      defaultHeight: 300,
      codeSnippet: '''
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(mouldingCauses),
  effect: 'Warped parts',
  category: (c) => c.group,
  cause: (c) => c.reason,
)''',
      builder: (_, {int seed = 0}) => BuiIshikawa<CategoryCauseRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.causes(const <(String, String)>[
            ('Design', 'Tolerance'),
            ('Design', 'Material choice'),
            ('Design', 'Thin wall'),
            ('Design', 'Sharp corner'),
            ('Design', 'No draft'),
            ('Process', 'Mould temp'),
            ('Process', 'Cycle time'),
            ('Process', 'Pressure'),
            ('Process', 'Cooling'),
          ], seed),
        ),
        effect: 'Warped parts',
        category: (CategoryCauseRow c) => c.group,
        cause: (CategoryCauseRow c) => c.reason,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'eight',
      title: 'Eight Ps',
      description: 'The service-industry eight.',
      defaultHeight: 340,
      codeSnippet: '''
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(eightPs),
  effect: 'Fewer diners',
  category: (c) => c.group,
  cause: (c) => c.reason,
)''',
      builder: (_, {int seed = 0}) => BuiIshikawa<CategoryCauseRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.causes(const <(String, String)>[
            ('Product', 'Recipe'),
            ('Price', 'Discounts'),
            ('Place', 'Location'),
            ('Promotion', 'Ads'),
            ('People', 'Staff'),
            ('Process', 'Wait time'),
            ('Physical', 'Seating'),
            ('Productivity', 'Turnover'),
          ], seed),
        ),
        effect: 'Fewer diners',
        category: (CategoryCauseRow c) => c.group,
        cause: (CategoryCauseRow c) => c.reason,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'long_effect',
      title: 'Long effect',
      description: 'The head grows to fit.',
      defaultHeight: 340,
      codeSnippet: '''
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(factoryCauses),
  effect: 'Customer complaints about finish',
  category: (c) => c.group,
  cause: (c) => c.reason,
)''',
      builder: (_, {int seed = 0}) => BuiIshikawa<CategoryCauseRow>(
        data: BuiDataset.list(CategoryExampleDatasets.factoryCauses(seed)),
        effect: 'Customer complaints about finish',
        category: (CategoryCauseRow c) => c.group,
        cause: (CategoryCauseRow c) => c.reason,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'compact',
      title: 'Compact',
      description: 'Labels shorten to fit small charts.',
      defaultHeight: 240,
      codeSnippet: '''
BuiIshikawa<CategoryCauseRow>(
  data: BuiDataset.list(factoryCauses),
  effect: 'Defects',
  category: (c) => c.group,
  cause: (c) => c.reason,
)''',
      builder: (_, {int seed = 0}) => BuiIshikawa<CategoryCauseRow>(
        data: BuiDataset.list(CategoryExampleDatasets.factoryCauses(seed)),
        effect: 'Defects',
        category: (CategoryCauseRow c) => c.group,
        cause: (CategoryCauseRow c) => c.reason,
      ),
    ),
  ];

  static List<BuiChartExample> lollipopExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'life',
      title: 'Sorted',
      description: 'Life expectancy, sorted from highest.',
      defaultHeight: 288,
      codeSnippet: '''
BuiLollipop<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  value: (c) => c.after,
  sort: BuiSortOrder.descending,
  valueAxis: const BuiAxisConfig(min: 60),
)''',
      builder: (_, {int seed = 0}) => BuiLollipop<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        value: (CategoryCountryRow c) => c.after,
        sort: BuiSortOrder.descending,
        valueAxis: const BuiAxisConfig(min: 60.0),
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'vertical',
      title: 'Vertical, change',
      description: 'The change between two years, as columns, with values.',
      defaultHeight: 288,
      codeSnippet: '''
BuiLollipop<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  value: (c) => c.after - c.before,
  horizontal: false,
  color: const Color(0xFF8839EF),
  showValues: true,
)''',
      builder: (_, {int seed = 0}) => BuiLollipop<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        value: (CategoryCountryRow c) => c.after - c.before,
        horizontal: false,
        color: const Color(0xFF8839EF),
        showValues: true,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'small',
      title: 'Few categories',
      description: 'Smaller dots for a short list.',
      defaultHeight: 224,
      codeSnippet: '''
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(weekdays),
  name: (s) => s.name,
  value: (s) => s.value,
  pointSize: 8,
)''',
      builder: (_, {int seed = 0}) => BuiLollipop<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Mon', 12.0),
            ('Tue', 18.0),
            ('Wed', 9.0),
            ('Thu', 22.0),
            ('Fri', 15.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        pointSize: 8.0,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'ascending',
      title: 'Ascending, with values',
      description:
          'Population by region, smallest first, with each value printed.',
      defaultHeight: 320,
      codeSnippet: '''
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(regions),
  name: (s) => s.name,
  value: (s) => s.value,
  sort: BuiSortOrder.ascending,
  showValues: true,
)''',
      builder: (_, {int seed = 0}) => BuiLollipop<CategoryStepRow>(
        data: BuiDataset.list(CategoryExampleDatasets.regions(seed)),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        sort: BuiSortOrder.ascending,
        showValues: true,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'large',
      title: 'Large dots',
      description: 'Developers per language with oversized orange dots.',
      defaultHeight: 288,
      codeSnippet: '''
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(languages),
  name: (s) => s.name,
  value: (s) => s.value,
  sort: BuiSortOrder.descending,
  pointSize: 16,
  color: const Color(0xFFFE640B),
)''',
      builder: (_, {int seed = 0}) => BuiLollipop<CategoryStepRow>(
        data: BuiDataset.list(CategoryExampleDatasets.languages(seed)),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        sort: BuiSortOrder.descending,
        pointSize: 16.0,
        color: const Color(0xFFFE640B),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'quiet',
      title: 'No tooltip',
      description:
          'Regional population in teal with the hover tooltip switched off.',
      defaultHeight: 320,
      codeSnippet: '''
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(regions),
  name: (s) => s.name,
  value: (s) => s.value,
  color: const Color(0xFF179299),
  tooltip: const BuiTooltipConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiLollipop<CategoryStepRow>(
        data: BuiDataset.list(CategoryExampleDatasets.regions(seed)),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        color: const Color(0xFF179299),
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'labelled',
      title: 'Axis title',
      description: 'A titled value axis on a short ranking.',
      defaultHeight: 288,
      codeSnippet: '''
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(languages),
  name: (s) => s.name,
  value: (s) => s.value,
  valueAxis: const BuiAxisConfig(label: 'Developers (millions)'),
)''',
      builder: (_, {int seed = 0}) => BuiLollipop<CategoryStepRow>(
        data: BuiDataset.list(CategoryExampleDatasets.languages(seed)),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        valueAxis: const BuiAxisConfig(label: 'Developers (millions)'),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'anomaly',
      title: 'Below zero',
      description:
          'Monthly temperature anomaly with stems running below the baseline.',
      defaultHeight: 288,
      codeSnippet: '''
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(monthly(-2, 4, 11, seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: false,
  color: const Color(0xFFD20F39),
)''',
      builder: (_, {int seed = 0}) => BuiLollipop<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.monthly(-2.0, 4.0, 11, seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        horizontal: false,
        color: const Color(0xFFD20F39),
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'monthly_sales',
      title: 'Twelve months',
      description: 'Monthly sales as columns, with values on top.',
      defaultHeight: 288,
      codeSnippet: '''
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(monthly(30, 40, 7, seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: false,
  showValues: true,
)''',
      builder: (_, {int seed = 0}) => BuiLollipop<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.monthly(30.0, 40.0, 7, seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        horizontal: false,
        showValues: true,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'thin',
      title: 'Thin dots',
      description: 'Small dots keep a dense monthly list light.',
      defaultHeight: 320,
      codeSnippet: '''
BuiLollipop<CategoryStepRow>(
  data: BuiDataset.list(monthly(10, 90, 21, seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  sort: BuiSortOrder.ascending,
  pointSize: 5,
)''',
      builder: (_, {int seed = 0}) => BuiLollipop<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.monthly(10.0, 90.0, 21, seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        sort: BuiSortOrder.ascending,
        pointSize: 5.0,
      ),
    ),
  ];

  static List<BuiChartExample> dumbbellExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'change',
      title: 'Before and after',
      description: "Each country's life expectancy in 2010 and 2020.",
      defaultHeight: 288,
      codeSnippet: '''
BuiDumbbell<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  start: (c) => c.before,
  end: (c) => c.after,
  startLabel: '2010',
  endLabel: '2020',
)''',
      builder: (_, {int seed = 0}) => BuiDumbbell<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        start: (CategoryCountryRow c) => c.before,
        end: (CategoryCountryRow c) => c.after,
        startLabel: '2010',
        endLabel: '2020',
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'sorted',
      title: 'Sorted, custom colours',
      description: 'Sorted by the end value.',
      defaultHeight: 288,
      codeSnippet: '''
BuiDumbbell<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  start: (c) => c.before,
  end: (c) => c.after,
  sort: BuiSortOrder.descending,
  startColor: const Color(0xFF9CA0B0),
  endColor: const Color(0xFF1E66F5),
)''',
      builder: (_, {int seed = 0}) => BuiDumbbell<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        start: (CategoryCountryRow c) => c.before,
        end: (CategoryCountryRow c) => c.after,
        sort: BuiSortOrder.descending,
        startColor: const Color(0xFF9CA0B0),
        endColor: const Color(0xFF1E66F5),
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'columns',
      title: 'Vertical',
      description: 'Plan against actual per quarter.',
      defaultHeight: 288,
      codeSnippet: '''
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(quarters),
  name: (s) => s.name,
  start: (s) => s.value * 0.7,
  end: (s) => s.value,
  startLabel: 'Plan',
  endLabel: 'Actual',
  horizontal: false,
)''',
      builder: (_, {int seed = 0}) => BuiDumbbell<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Q1', 40.0),
            ('Q2', 55.0),
            ('Q3', 48.0),
            ('Q4', 70.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        start: (CategoryStepRow s) => s.value * 0.7,
        end: (CategoryStepRow s) => s.value,
        startLabel: 'Plan',
        endLabel: 'Actual',
        horizontal: false,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'legend_right',
      title: 'Legend on the right',
      description:
          'Regional population in 1990 and 2020 with the legend at the side.',
      defaultHeight: 320,
      codeSnippet: '''
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(regions),
  name: (s) => s.name,
  start: (s) => s.value * 0.6,
  end: (s) => s.value,
  startLabel: '1990',
  endLabel: '2020',
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
      builder: (_, {int seed = 0}) => BuiDumbbell<CategoryStepRow>(
        data: BuiDataset.list(CategoryExampleDatasets.regions(seed)),
        name: (CategoryStepRow s) => s.name,
        start: (CategoryStepRow s) => s.value * 0.6,
        end: (CategoryStepRow s) => s.value,
        startLabel: '1990',
        endLabel: '2020',
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'no_legend',
      title: 'No legend',
      description: 'Developer counts with the legend removed.',
      defaultHeight: 288,
      codeSnippet: '''
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(languages),
  name: (s) => s.name,
  start: (s) => s.value * 1.25,
  end: (s) => s.value,
  legend: const BuiLegendConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiDumbbell<CategoryStepRow>(
        data: BuiDataset.list(CategoryExampleDatasets.languages(seed)),
        name: (CategoryStepRow s) => s.name,
        start: (CategoryStepRow s) => s.value * 1.25,
        end: (CategoryStepRow s) => s.value,
        legend: const BuiLegendConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'large_points',
      title: 'Large points',
      description: 'Oversized amber and green ends make the gap obvious.',
      defaultHeight: 320,
      codeSnippet: '''
BuiDumbbell<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  start: (c) => c.before,
  end: (c) => c.after,
  pointSize: 14,
  startColor: const Color(0xFFDF8E1D),
  endColor: const Color(0xFF40A02B),
)''',
      builder: (_, {int seed = 0}) => BuiDumbbell<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        start: (CategoryCountryRow c) => c.before,
        end: (CategoryCountryRow c) => c.after,
        pointSize: 14.0,
        startColor: const Color(0xFFDF8E1D),
        endColor: const Color(0xFF40A02B),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'quiet',
      title: 'No tooltip',
      description: 'Life expectancy change with the hover tooltip off.',
      defaultHeight: 288,
      codeSnippet: '''
BuiDumbbell<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  start: (c) => c.before,
  end: (c) => c.after,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiDumbbell<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        start: (CategoryCountryRow c) => c.before,
        end: (CategoryCountryRow c) => c.after,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'monthly_plan',
      title: 'Monthly budget',
      description: 'Budget against spend for twelve months, as columns.',
      defaultHeight: 288,
      codeSnippet: '''
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(monthly(40, 40, 5, seed)),
  name: (s) => s.name,
  start: (s) => s.value * 0.8,
  end: (s) => s.value,
  startLabel: 'Budget',
  endLabel: 'Spend',
  horizontal: false,
  pointSize: 7,
)''',
      builder: (_, {int seed = 0}) => BuiDumbbell<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.monthly(40.0, 40.0, 5, seed),
        ),
        name: (CategoryStepRow s) => s.name,
        start: (CategoryStepRow s) => s.value * 0.8,
        end: (CategoryStepRow s) => s.value,
        startLabel: 'Budget',
        endLabel: 'Spend',
        horizontal: false,
        pointSize: 7.0,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'ascending',
      title: 'Ascending, titled axis',
      description: 'Regions from smallest to largest with a value axis title.',
      defaultHeight: 320,
      codeSnippet: '''
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(regions),
  name: (s) => s.name,
  start: (s) => s.value * 0.85,
  end: (s) => s.value,
  startLabel: 'Q1',
  endLabel: 'Q4',
  sort: BuiSortOrder.ascending,
  valueAxis: const BuiAxisConfig(label: 'Orders (thousands)'),
)''',
      builder: (_, {int seed = 0}) => BuiDumbbell<CategoryStepRow>(
        data: BuiDataset.list(CategoryExampleDatasets.regions(seed)),
        name: (CategoryStepRow s) => s.name,
        start: (CategoryStepRow s) => s.value * 0.85,
        end: (CategoryStepRow s) => s.value,
        startLabel: 'Q1',
        endLabel: 'Q4',
        sort: BuiSortOrder.ascending,
        valueAxis: const BuiAxisConfig(label: 'Orders (thousands)'),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'price_range',
      title: 'Price range',
      description: 'Low and high price per product, sorted by the high end.',
      defaultHeight: 288,
      codeSnippet: '''
BuiDumbbell<CategoryStepRow>(
  data: BuiDataset.list(languages),
  name: (s) => s.name,
  start: (s) => s.value * 2.0,
  end: (s) => s.value * 3.5,
  startLabel: 'Low',
  endLabel: 'High',
  sort: BuiSortOrder.descending,
  startColor: const Color(0xFF04A5E5),
  endColor: const Color(0xFFEA76CB),
  valueAxis: const BuiAxisConfig(min: 0),
)''',
      builder: (_, {int seed = 0}) => BuiDumbbell<CategoryStepRow>(
        data: BuiDataset.list(CategoryExampleDatasets.languages(seed)),
        name: (CategoryStepRow s) => s.name,
        start: (CategoryStepRow s) => s.value * 2.0,
        end: (CategoryStepRow s) => s.value * 3.5,
        startLabel: 'Low',
        endLabel: 'High',
        sort: BuiSortOrder.descending,
        startColor: const Color(0xFF04A5E5),
        endColor: const Color(0xFFEA76CB),
        valueAxis: const BuiAxisConfig(min: 0.0),
      ),
    ),
  ];

  static List<BuiChartExample> slopeExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'countries_slope',
      title: 'Change by country',
      description: 'Rising lines in green, falling in red.',
      defaultHeight: 320,
      codeSnippet: '''
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: '2010',
  afterLabel: '2020',
)''',
      builder: (_, {int seed = 0}) => BuiSlope<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        before: (CategoryCountryRow c) => c.before,
        after: (CategoryCountryRow c) => c.after,
        beforeLabel: '2010',
        afterLabel: '2020',
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'palette',
      title: 'Palette colours',
      description: 'One colour per item, no value labels.',
      defaultHeight: 320,
      codeSnippet: '''
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  colorByChange: false,
  showValues: false,
)''',
      builder: (_, {int seed = 0}) => BuiSlope<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        before: (CategoryCountryRow c) => c.before,
        after: (CategoryCountryRow c) => c.after,
        colorByChange: false,
        showValues: false,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'few',
      title: 'Channels',
      description: 'Revenue share by channel, last year and this year.',
      defaultHeight: 300,
      codeSnippet: '''
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(channels),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: 'Last year',
  afterLabel: 'This year',
)''',
      builder: (_, {int seed = 0}) {
        const raw = <(String, double)>[
          ('Web', 42.0),
          ('Mobile', 31.0),
          ('Partners', 18.0),
        ];
        return BuiSlope<CategoryCountryRow>(
          data: BuiDataset.list(<CategoryCountryRow>[
            for (final r in raw)
              CategoryCountryRow(
                r.$1,
                r.$2,
                r.$2 *
                    (0.6 +
                        CategoryExampleDatasets.noise(r.$2.round(), seed) *
                            0.9),
              ),
          ]),
          name: (CategoryCountryRow c) => c.name,
          before: (CategoryCountryRow c) => c.before,
          after: (CategoryCountryRow c) => c.after,
          beforeLabel: 'Last year',
          afterLabel: 'This year',
        );
      },
    ),
    BuiChartExample(
      index: 3,
      id: 'no_legend',
      title: 'No legend',
      description: 'The slopes without the legend at the right.',
      defaultHeight: 320,
      codeSnippet: '''
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  legend: const BuiLegendConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiSlope<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        before: (CategoryCountryRow c) => c.before,
        after: (CategoryCountryRow c) => c.after,
        legend: const BuiLegendConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'legend_bottom',
      title: 'Legend below',
      description: 'Palette colours with the legend moved under the plot.',
      defaultHeight: 320,
      codeSnippet: '''
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  colorByChange: false,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.bottom),
)''',
      builder: (_, {int seed = 0}) => BuiSlope<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        before: (CategoryCountryRow c) => c.before,
        after: (CategoryCountryRow c) => c.after,
        colorByChange: false,
        legend: const BuiLegendConfig.list(
          placement: BuiLegendPlacement.bottom,
        ),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'titled',
      title: 'Titled axis',
      description: 'A value axis starting at 60 with a title.',
      defaultHeight: 320,
      codeSnippet: '''
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: '2010',
  afterLabel: '2020',
  yAxis: const BuiAxisConfig(min: 60, label: 'Years'),
)''',
      builder: (_, {int seed = 0}) => BuiSlope<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        before: (CategoryCountryRow c) => c.before,
        after: (CategoryCountryRow c) => c.after,
        beforeLabel: '2010',
        afterLabel: '2020',
        yAxis: const BuiAxisConfig(min: 60.0, label: 'Years'),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'quiet',
      title: 'No tooltip, no labels',
      description: 'A bare slope chart with hover and value labels removed.',
      defaultHeight: 320,
      codeSnippet: '''
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(countries),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  showValues: false,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiSlope<CategoryCountryRow>(
        data: BuiDataset.list(CategoryExampleDatasets.countries(seed)),
        name: (CategoryCountryRow c) => c.name,
        before: (CategoryCountryRow c) => c.before,
        after: (CategoryCountryRow c) => c.after,
        showValues: false,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'regional',
      title: 'Ten regions',
      description: 'Population by region in 2000 and 2020.',
      defaultHeight: 360,
      codeSnippet: '''
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(regionalShift),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: '2000',
  afterLabel: '2020',
)''',
      builder: (_, {int seed = 0}) {
        final regs = CategoryExampleDatasets.regions(0);
        return BuiSlope<CategoryCountryRow>(
          data: BuiDataset.list(<CategoryCountryRow>[
            for (final r in regs)
              CategoryCountryRow(
                r.name,
                r.value,
                r.value *
                    (0.7 +
                        CategoryExampleDatasets.noise(
                              r.value.round() + 3,
                              seed,
                            ) *
                            0.7),
              ),
          ]),
          name: (CategoryCountryRow c) => c.name,
          before: (CategoryCountryRow c) => c.before,
          after: (CategoryCountryRow c) => c.after,
          beforeLabel: '2000',
          afterLabel: '2020',
        );
      },
    ),
    BuiChartExample(
      index: 8,
      id: 'languages_slope',
      title: 'Popularity shift',
      description: 'Language share ten years apart, with the legend hidden.',
      defaultHeight: 320,
      codeSnippet: '''
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(languageShift),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: '2015',
  afterLabel: '2025',
  legend: const BuiLegendConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) {
        final langs = CategoryExampleDatasets.languages(0);
        return BuiSlope<CategoryCountryRow>(
          data: BuiDataset.list(<CategoryCountryRow>[
            for (final l in langs)
              CategoryCountryRow(
                l.name,
                l.value,
                l.value *
                    (0.5 +
                        CategoryExampleDatasets.noise(l.value.round(), seed) *
                            1.2),
              ),
          ]),
          name: (CategoryCountryRow c) => c.name,
          before: (CategoryCountryRow c) => c.before,
          after: (CategoryCountryRow c) => c.after,
          beforeLabel: '2015',
          afterLabel: '2025',
          legend: const BuiLegendConfig.hidden(),
        );
      },
    ),
    BuiChartExample(
      index: 9,
      id: 'monthly_pair',
      title: 'Month by month',
      description:
          'Twelve months compared across two years, in palette colours.',
      defaultHeight: 360,
      codeSnippet: '''
BuiSlope<CategoryCountryRow>(
  data: BuiDataset.list(monthlyPairs),
  name: (c) => c.name,
  before: (c) => c.before,
  after: (c) => c.after,
  beforeLabel: '2024',
  afterLabel: '2025',
  colorByChange: false,
  showValues: false,
)''',
      builder: (_, {int seed = 0}) {
        final m = CategoryExampleDatasets.monthly(20.0, 60.0, 9, seed);
        return BuiSlope<CategoryCountryRow>(
          data: BuiDataset.list(<CategoryCountryRow>[
            for (var i = 0; i < m.length; i++)
              CategoryCountryRow(
                m[i].name,
                m[i].value,
                m[i].value +
                    15.0 -
                    CategoryExampleDatasets.noise(i + 50, seed) * 30.0,
              ),
          ]),
          name: (CategoryCountryRow c) => c.name,
          before: (CategoryCountryRow c) => c.before,
          after: (CategoryCountryRow c) => c.after,
          beforeLabel: '2024',
          afterLabel: '2025',
          colorByChange: false,
          showValues: false,
        );
      },
    ),
  ];

  static List<BuiChartExample> bumpExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'league',
      title: 'League table',
      description: "Each team's rank per season, rank 1 at the top.",
      defaultHeight: 288,
      codeSnippet: '''
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
)''',
      builder: (_, {int seed = 0}) => BuiBump<CategoryRankRow>(
        data: BuiDataset.list(CategoryExampleDatasets.standings(seed)),
        x: (CategoryRankRow r) => r.year,
        name: (CategoryRankRow r) => r.team,
        value: (CategoryRankRow r) => r.points,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'straight',
      title: 'Straight lines',
      description: 'Linear segments and the legend below.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  smooth: false,
  legend: const BuiLegendConfig.list(),
)''',
      builder: (_, {int seed = 0}) => BuiBump<CategoryRankRow>(
        data: BuiDataset.list(CategoryExampleDatasets.standings(seed)),
        x: (CategoryRankRow r) => r.year,
        name: (CategoryRankRow r) => r.team,
        value: (CategoryRankRow r) => r.points,
        smooth: false,
        legend: const BuiLegendConfig.list(),
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'lowest',
      title: 'Lowest first',
      description: 'Rank 1 is the lowest value, as for lap times.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  highestFirst: false,
)''',
      builder: (_, {int seed = 0}) => BuiBump<CategoryRankRow>(
        data: BuiDataset.list(CategoryExampleDatasets.standings(seed)),
        x: (CategoryRankRow r) => r.year,
        name: (CategoryRankRow r) => r.team,
        value: (CategoryRankRow r) => r.points,
        highestFirst: false,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'no_legend',
      title: 'No legend',
      description: 'The league table without a legend.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  legend: const BuiLegendConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiBump<CategoryRankRow>(
        data: BuiDataset.list(CategoryExampleDatasets.standings(seed)),
        x: (CategoryRankRow r) => r.year,
        name: (CategoryRankRow r) => r.team,
        value: (CategoryRankRow r) => r.points,
        legend: const BuiLegendConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'legend_bottom',
      title: 'Legend below',
      description: 'The legend placed under the plot.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.bottom),
)''',
      builder: (_, {int seed = 0}) => BuiBump<CategoryRankRow>(
        data: BuiDataset.list(CategoryExampleDatasets.standings(seed)),
        x: (CategoryRankRow r) => r.year,
        name: (CategoryRankRow r) => r.team,
        value: (CategoryRankRow r) => r.points,
        legend: const BuiLegendConfig.list(
          placement: BuiLegendPlacement.bottom,
        ),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'quiet',
      title: 'No tooltip',
      description: 'Rank lines with the hover tooltip off.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiBump<CategoryRankRow>(
        data: BuiDataset.list(CategoryExampleDatasets.standings(seed)),
        x: (CategoryRankRow r) => r.year,
        name: (CategoryRankRow r) => r.team,
        value: (CategoryRankRow r) => r.points,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'titled',
      title: 'Titled axis',
      description: 'An x axis titled Season.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(standings),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  xAxis: const BuiAxisConfig(decimals: 0, label: 'Season'),
)''',
      builder: (_, {int seed = 0}) => BuiBump<CategoryRankRow>(
        data: BuiDataset.list(CategoryExampleDatasets.standings(seed)),
        x: (CategoryRankRow r) => r.year,
        name: (CategoryRankRow r) => r.team,
        value: (CategoryRankRow r) => r.points,
        xAxis: const BuiAxisConfig(decimals: 0, label: 'Season'),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'big_league',
      title: 'Eight teams, twelve seasons',
      description: 'A busier table where the lines cross often.',
      defaultHeight: 360,
      codeSnippet: '''
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(eightTeams),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
)''',
      builder: (_, {int seed = 0}) => BuiBump<CategoryRankRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.ranking(
            const <String>[
              'Lions',
              'Tigers',
              'Bears',
              'Wolves',
              'Eagles',
              'Hawks',
              'Sharks',
              'Giants',
            ],
            2014,
            2025,
            seed,
          ),
        ),
        x: (CategoryRankRow r) => r.year,
        name: (CategoryRankRow r) => r.team,
        value: (CategoryRankRow r) => r.points,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'short',
      title: 'Three contenders',
      description: 'A short run of straight segments for three teams.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(threeContenders),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  smooth: false,
)''',
      builder: (_, {int seed = 0}) => BuiBump<CategoryRankRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.ranking(
            const <String>['Mercury', 'Venus', 'Terra'],
            2022,
            2025,
            seed,
          ),
        ),
        x: (CategoryRankRow r) => r.year,
        name: (CategoryRankRow r) => r.team,
        value: (CategoryRankRow r) => r.points,
        smooth: false,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'lap_times',
      title: 'Race results',
      description:
          'Six drivers over twelve races with the lowest value ranked first.',
      defaultHeight: 320,
      codeSnippet: '''
BuiBump<CategoryRankRow>(
  data: BuiDataset.list(raceLapTimes),
  x: (r) => r.year,
  name: (r) => r.team,
  value: (r) => r.points,
  highestFirst: false,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.bottom),
  xAxis: const BuiAxisConfig(decimals: 0, label: 'Race'),
)''',
      builder: (_, {int seed = 0}) => BuiBump<CategoryRankRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.ranking(
            const <String>[
              'Alonso',
              'Hamilton',
              'Verstappen',
              'Leclerc',
              'Norris',
              'Russell',
            ],
            2010,
            2021,
            seed,
          ),
        ),
        x: (CategoryRankRow r) => r.year,
        name: (CategoryRankRow r) => r.team,
        value: (CategoryRankRow r) => r.points,
        highestFirst: false,
        legend: const BuiLegendConfig.list(
          placement: BuiLegendPlacement.bottom,
        ),
        xAxis: const BuiAxisConfig(decimals: 0, label: 'Race'),
      ),
    ),
  ];
}
