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
import 'bui_back_to_back.dart';
import 'bui_bullet.dart';
import 'bui_forest.dart';
import 'bui_funnel.dart';
import 'bui_mekko.dart';
import 'bui_waterfall.dart';
import 'category_comparison_examples_a.dart';

/// Shared age-pyramid row matching `examples/gallery/category.rs`.
@immutable
class CategoryAgeRow {
  const CategoryAgeRow(this.band, this.men, this.women);

  final String band;
  final double men;
  final double women;
}

/// Shared bullet KPI row matching `examples/gallery/category.rs`.
@immutable
class CategoryKpiRow {
  const CategoryKpiRow(this.name, this.value, this.target, this.bands);

  final String name;
  final double value;
  final double target;
  final List<double> bands;
}

/// Shared Mekko column row matching `examples/gallery/diagram.rs`.
@immutable
class CategoryMekkoColumn {
  const CategoryMekkoColumn(this.name, this.parts);

  final String name;
  final List<double> parts;
}

/// Shared Forest clinical study row matching `examples/gallery/category.rs`.
@immutable
class CategoryStudyRow {
  const CategoryStudyRow(
    this.name,
    this.effect,
    this.low,
    this.high,
    this.patients,
  );

  final String name;
  final double effect;
  final double low;
  final double high;
  final double patients;
}

/// Runnable examples for BackToBack (`#28`), Waterfall (`#29`), Bullet (`#30`),
/// Funnel (`#31`), Mekko (`#32`), and Forest (`#33`) — 60 examples total.
abstract final class CategoryExamplesPartB {
  static List<CategoryAgeRow> _pyramid([int seed = 0]) {
    const bands = <String>[
      '85+',
      '75–84',
      '65–74',
      '55–64',
      '45–54',
      '35–44',
      '25–34',
      '15–24',
      '5–14',
      '0–4',
    ];
    return <CategoryAgeRow>[
      for (var i = 0; i < bands.length; i++)
        () {
          final base = 2.5 + i * 0.6;
          return CategoryAgeRow(
            bands[i],
            base * (0.9 + CategoryExampleDatasets.noise(i, seed) * 0.2),
            base * (0.95 + CategoryExampleDatasets.noise(i + 40, seed) * 0.2) +
                (i < 3 ? 0.6 : 0.0),
          );
        }(),
    ];
  }

  static List<CategoryStepRow> _cashFlow([int seed = 0]) {
    return <CategoryStepRow>[
      for (final s in CategoryExampleDatasets.monthly(-25.0, 70.0, 17, seed))
        CategoryStepRow(s.name, s.value.roundToDouble()),
    ];
  }

  static List<CategoryKpiRow> _kpis([int seed = 0]) {
    const raw = <(String, double, double, List<double>)>[
      ('Revenue', 270.0, 250.0, <double>[150.0, 225.0, 300.0]),
      ('Profit', 22.5, 27.0, <double>[20.0, 25.0, 30.0]),
      ('Orders', 1650.0, 2100.0, <double>[1000.0, 1800.0, 2500.0]),
      ('Satisfaction', 4.4, 4.5, <double>[3.5, 4.25, 5.0]),
    ];
    return <CategoryKpiRow>[
      for (var i = 0; i < raw.length; i++)
        CategoryKpiRow(
          raw[i].$1,
          CategoryExampleDatasets.jitter(raw[i].$2, seed, i, 0.10),
          raw[i].$3,
          raw[i].$4,
        ),
    ];
  }

  static List<CategoryKpiRow> _servers([int seed = 0]) {
    const raw = <(String, double, double, List<double>)>[
      ('CPU', 62.0, 70.0, <double>[50.0, 75.0, 100.0]),
      ('Memory', 81.0, 75.0, <double>[50.0, 75.0, 100.0]),
      ('Disk', 44.0, 60.0, <double>[50.0, 75.0, 100.0]),
      ('Network', 28.0, 50.0, <double>[50.0, 75.0, 100.0]),
      ('Cache hits', 93.0, 90.0, <double>[50.0, 75.0, 100.0]),
    ];
    return <CategoryKpiRow>[
      for (var i = 0; i < raw.length; i++)
        CategoryKpiRow(
          raw[i].$1,
          CategoryExampleDatasets.jitter(
            raw[i].$2,
            seed,
            i + 20,
            0.12,
          ).clamp(4.0, 99.0),
          raw[i].$3,
          raw[i].$4,
        ),
    ];
  }

  static const List<String> _phoneBrands = <String>[
    'Apple',
    'Samsung',
    'Xiaomi',
    'Other',
  ];

  static List<CategoryMekkoColumn> _phones([int seed = 0]) {
    const raw = <(String, List<double>)>[
      ('North America', <double>[48.0, 22.0, 18.0, 12.0]),
      ('Europe', <double>[34.0, 28.0, 21.0, 17.0]),
      ('Asia', <double>[18.0, 24.0, 38.0, 20.0]),
      ('Latin America', <double>[22.0, 31.0, 29.0, 18.0]),
      ('Africa', <double>[12.0, 26.0, 44.0, 18.0]),
    ];
    return <CategoryMekkoColumn>[
      for (var c = 0; c < raw.length; c++)
        CategoryMekkoColumn(raw[c].$1, <double>[
          for (var s = 0; s < raw[c].$2.length; s++)
            CategoryExampleDatasets.jitter(
              raw[c].$2[s],
              seed,
              c * 10 + s,
              0.15,
            ).clamp(1.0, 200.0),
        ]),
    ];
  }

  static List<CategoryMekkoColumn> _scaledPhones([int seed = 0]) {
    const factors = <double>[3.4, 4.1, 9.8, 1.6, 1.1];
    final base = _phones(seed);
    return <CategoryMekkoColumn>[
      for (var i = 0; i < base.length; i++)
        CategoryMekkoColumn(base[i].name, <double>[
          for (final p in base[i].parts) p * factors[i],
        ]),
    ];
  }

  static List<CategoryStudyRow> _trials([int seed = 0]) {
    const raw = <(String, double, double, double, double)>[
      ('Adams 2014', 0.82, 0.61, 1.10, 420.0),
      ('Baker 2015', 0.74, 0.58, 0.95, 860.0),
      ('Chen 2017', 0.91, 0.70, 1.18, 510.0),
      ('Diaz 2018', 0.65, 0.44, 0.96, 240.0),
      ('Evans 2019', 0.88, 0.76, 1.02, 1620.0),
      ('Fischer 2021', 0.71, 0.52, 0.97, 380.0),
      ('Gupta 2023', 0.79, 0.66, 0.94, 1150.0),
    ];
    if (seed == 0) {
      return <CategoryStudyRow>[
        for (final r in raw) CategoryStudyRow(r.$1, r.$2, r.$3, r.$4, r.$5),
      ];
    }
    final rng = BuiSeededRng(seed ^ 0x404);
    return <CategoryStudyRow>[
      for (final r in raw)
        () {
          final factor = 1.0 + rng.nextRange(-0.10, 0.10);
          return CategoryStudyRow(
            r.$1,
            r.$2 * factor,
            r.$3 * factor,
            r.$4 * factor,
            r.$5,
          );
        }(),
    ];
  }

  static List<CategoryStudyRow> _subgroups([int seed = 0]) {
    const raw = <(String, double, double, double, double)>[
      ('Under 65', 0.76, 0.64, 0.90, 2100.0),
      ('65 and over', 0.84, 0.69, 1.02, 1450.0),
      ('Female', 0.72, 0.58, 0.89, 1700.0),
      ('Male', 0.85, 0.72, 1.00, 1850.0),
      ('Diabetic', 0.93, 0.74, 1.17, 640.0),
      ('Non-diabetic', 0.75, 0.65, 0.87, 2900.0),
      ('Smoker', 0.88, 0.70, 1.11, 720.0),
      ('Non-smoker', 0.77, 0.66, 0.90, 2830.0),
      ('Overall', 0.79, 0.70, 0.89, 3550.0),
    ];
    if (seed == 0) {
      return <CategoryStudyRow>[
        for (final r in raw) CategoryStudyRow(r.$1, r.$2, r.$3, r.$4, r.$5),
      ];
    }
    final rng = BuiSeededRng(seed ^ 0x505);
    return <CategoryStudyRow>[
      for (final r in raw)
        () {
          final factor = 1.0 + rng.nextRange(-0.08, 0.08);
          return CategoryStudyRow(
            r.$1,
            r.$2 * factor,
            r.$3 * factor,
            r.$4 * factor,
            r.$5,
          );
        }(),
    ];
  }

  static List<BuiChartExample> backToBackExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'population',
      title: 'Population pyramid',
      description: 'Men to the left, women to the right, by age band.',
      defaultHeight: 320,
      codeSnippet: '''
BuiBackToBack<CategoryAgeRow>(
  data: BuiDataset.list(pyramid),
  name: (a) => a.band,
  left: (a) => a.men,
  right: (a) => a.women,
  leftLabel: 'Men (%)',
  rightLabel: 'Women (%)',
)''',
      builder: (_, {int seed = 0}) => BuiBackToBack<CategoryAgeRow>(
        data: BuiDataset.list(_pyramid(seed)),
        name: (CategoryAgeRow a) => a.band,
        left: (CategoryAgeRow a) => a.men,
        right: (CategoryAgeRow a) => a.women,
        leftLabel: 'Men (%)',
        rightLabel: 'Women (%)',
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'colours',
      title: 'Custom colours',
      description: 'The same pyramid in custom colours.',
      defaultHeight: 320,
      codeSnippet: '''
BuiBackToBack<CategoryAgeRow>(
  data: BuiDataset.list(pyramid),
  name: (a) => a.band,
  left: (a) => a.men,
  right: (a) => a.women,
  leftColor: const Color(0xFF179299),
  rightColor: const Color(0xFFEA76CB),
)''',
      builder: (_, {int seed = 0}) => BuiBackToBack<CategoryAgeRow>(
        data: BuiDataset.list(_pyramid(seed)),
        name: (CategoryAgeRow a) => a.band,
        left: (CategoryAgeRow a) => a.men,
        right: (CategoryAgeRow a) => a.women,
        leftColor: const Color(0xFF179299),
        rightColor: const Color(0xFFEA76CB),
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'votes',
      title: 'Referendum',
      description: 'Yes against no by region.',
      defaultHeight: 224,
      codeSnippet: '''
BuiBackToBack<CategoryStepRow>(
  data: BuiDataset.list(votes),
  name: (s) => s.name,
  left: (s) => s.value,
  right: (s) => 100 - s.value,
  leftLabel: 'Yes',
  rightLabel: 'No',
)''',
      builder: (_, {int seed = 0}) => BuiBackToBack<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('North', 52.0),
            ('South', 47.0),
            ('East', 61.0),
            ('West', 39.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        left: (CategoryStepRow s) => s.value.clamp(5.0, 95.0),
        right: (CategoryStepRow s) => 100.0 - s.value.clamp(5.0, 95.0),
        leftLabel: 'Yes',
        rightLabel: 'No',
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'legend_right',
      title: 'Legend on the right',
      description: 'The pyramid with the legend at the side.',
      defaultHeight: 320,
      codeSnippet: '''
BuiBackToBack<CategoryAgeRow>(
  data: BuiDataset.list(pyramid),
  name: (a) => a.band,
  left: (a) => a.men,
  right: (a) => a.women,
  leftLabel: 'Men',
  rightLabel: 'Women',
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
      builder: (_, {int seed = 0}) => BuiBackToBack<CategoryAgeRow>(
        data: BuiDataset.list(_pyramid(seed)),
        name: (CategoryAgeRow a) => a.band,
        left: (CategoryAgeRow a) => a.men,
        right: (CategoryAgeRow a) => a.women,
        leftLabel: 'Men',
        rightLabel: 'Women',
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'no_legend',
      title: 'No legend',
      description: 'The pyramid with the legend removed.',
      defaultHeight: 320,
      codeSnippet: '''
BuiBackToBack<CategoryAgeRow>(
  data: BuiDataset.list(pyramid),
  name: (a) => a.band,
  left: (a) => a.men,
  right: (a) => a.women,
  legend: const BuiLegendConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiBackToBack<CategoryAgeRow>(
        data: BuiDataset.list(_pyramid(seed)),
        name: (CategoryAgeRow a) => a.band,
        left: (CategoryAgeRow a) => a.men,
        right: (CategoryAgeRow a) => a.women,
        legend: const BuiLegendConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'quiet',
      title: 'No tooltip',
      description: 'An orange left side with the hover tooltip off.',
      defaultHeight: 320,
      codeSnippet: '''
BuiBackToBack<CategoryAgeRow>(
  data: BuiDataset.list(pyramid),
  name: (a) => a.band,
  left: (a) => a.men,
  right: (a) => a.women,
  leftColor: const Color(0xFFFE640B),
  tooltip: const BuiTooltipConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiBackToBack<CategoryAgeRow>(
        data: BuiDataset.list(_pyramid(seed)),
        name: (CategoryAgeRow a) => a.band,
        left: (CategoryAgeRow a) => a.men,
        right: (CategoryAgeRow a) => a.women,
        leftColor: const Color(0xFFFE640B),
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'trade',
      title: 'Exports and imports',
      description: 'Trade volume per region, exports left and imports right.',
      defaultHeight: 320,
      codeSnippet: '''
BuiBackToBack<CategoryStepRow>(
  data: BuiDataset.list(regions),
  name: (s) => s.name,
  left: (s) => s.value,
  right: (s) => s.value * 0.7,
  leftLabel: 'Exports',
  rightLabel: 'Imports',
  leftColor: const Color(0xFF1E66F5),
  rightColor: const Color(0xFFDF8E1D),
)''',
      builder: (_, {int seed = 0}) => BuiBackToBack<CategoryStepRow>(
        data: BuiDataset.list(CategoryExampleDatasets.regions(seed)),
        name: (CategoryStepRow s) => s.name,
        left: (CategoryStepRow s) => s.value,
        right: (CategoryStepRow s) => s.value * 0.7,
        leftLabel: 'Exports',
        rightLabel: 'Imports',
        leftColor: const Color(0xFF1E66F5),
        rightColor: const Color(0xFFDF8E1D),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'monthly_flow',
      title: 'Cash flow',
      description: 'Twelve months of inflow against outflow.',
      defaultHeight: 360,
      codeSnippet: '''
BuiBackToBack<CategoryStepRow>(
  data: BuiDataset.list(monthly(20, 50, 13, seed)),
  name: (s) => s.name,
  left: (s) => s.value,
  right: (s) => 80 - s.value * 0.6,
  leftLabel: 'Inflow',
  rightLabel: 'Outflow',
)''',
      builder: (_, {int seed = 0}) => BuiBackToBack<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.monthly(20.0, 50.0, 13, seed),
        ),
        name: (CategoryStepRow s) => s.name,
        left: (CategoryStepRow s) => s.value,
        right: (CategoryStepRow s) => 80.0 - s.value * 0.6,
        leftLabel: 'Inflow',
        rightLabel: 'Outflow',
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'survey',
      title: 'Survey agreement',
      description:
          'Disagree against agree per topic with the legend at the side.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBackToBack<CategoryStepRow>(
  data: BuiDataset.list(survey),
  name: (s) => s.name,
  left: (s) => 100 - s.value,
  right: (s) => s.value,
  leftLabel: 'Disagree',
  rightLabel: 'Agree',
  leftColor: const Color(0xFFD20F39),
  rightColor: const Color(0xFF40A02B),
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
      builder: (_, {int seed = 0}) => BuiBackToBack<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Pricing', 64.0),
            ('Support', 82.0),
            ('Reliability', 71.0),
            ('Onboarding', 55.0),
            ('Docs', 48.0),
            ('Features', 77.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        left: (CategoryStepRow s) => 100.0 - s.value.clamp(5.0, 95.0),
        right: (CategoryStepRow s) => s.value.clamp(5.0, 95.0),
        leftLabel: 'Disagree',
        rightLabel: 'Agree',
        leftColor: const Color(0xFFD20F39),
        rightColor: const Color(0xFF40A02B),
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'languages_split',
      title: 'Professional and learning',
      description: 'Developers per language split by experience.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBackToBack<CategoryStepRow>(
  data: BuiDataset.list(languages),
  name: (s) => s.name,
  left: (s) => s.value,
  right: (s) => s.value * learningShare(s),
  leftLabel: 'Professional',
  rightLabel: 'Learning',
)''',
      builder: (_, {int seed = 0}) => BuiBackToBack<CategoryStepRow>(
        data: BuiDataset.list(CategoryExampleDatasets.languages(0)),
        name: (CategoryStepRow s) => s.name,
        left: (CategoryStepRow s) => s.value,
        right: (CategoryStepRow s) =>
            s.value *
            (0.4 + CategoryExampleDatasets.noise(s.value.round(), seed) * 0.8),
        leftLabel: 'Professional',
        rightLabel: 'Learning',
      ),
    ),
  ];

  static List<BuiChartExample> waterfallExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'profit',
      title: 'Profit bridge',
      description: 'Increases in green, decreases in red, the total in blue.',
      defaultHeight: 288,
      codeSnippet: '''
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(profitSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Profit',
)''',
      builder: (_, {int seed = 0}) => BuiWaterfall<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Revenue', 420.0),
            ('Cost of sales', -180.0),
            ('Marketing', -65.0),
            ('Salaries', -110.0),
            ('Other income', 25.0),
            ('Tax', -22.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        totalLabel: 'Profit',
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'negative',
      title: 'Below zero',
      description: 'The running total dips below zero and recovers.',
      defaultHeight: 288,
      codeSnippet: '''
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(dippingSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'End',
)''',
      builder: (_, {int seed = 0}) => BuiWaterfall<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Start', 50.0),
            ('Q1', -80.0),
            ('Q2', -20.0),
            ('Q3', 30.0),
            ('Q4', 45.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        totalLabel: 'End',
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'horizontal',
      title: 'Horizontal',
      description: 'A budget burn-down as horizontal bars.',
      defaultHeight: 288,
      codeSnippet: '''
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(budgetSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: true,
  totalLabel: 'Left',
)''',
      builder: (_, {int seed = 0}) => BuiWaterfall<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Budget', 100.0),
            ('Design', -18.0),
            ('Build', -42.0),
            ('Test', -15.0),
            ('Grant', 20.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        horizontal: true,
        totalLabel: 'Left',
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'yearly',
      title: 'Monthly cash flow',
      description: 'Twelve monthly changes ending in a year-end total.',
      defaultHeight: 320,
      codeSnippet: '''
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(cashFlow(seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Year end',
)''',
      builder: (_, {int seed = 0}) => BuiWaterfall<CategoryStepRow>(
        data: BuiDataset.list(_cashFlow(seed)),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        totalLabel: 'Year end',
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'open_ended',
      title: 'No total',
      description: 'The same monthly changes without a closing bar.',
      defaultHeight: 320,
      codeSnippet: '''
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(cashFlow(seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  total: false,
)''',
      builder: (_, {int seed = 0}) => BuiWaterfall<CategoryStepRow>(
        data: BuiDataset.list(_cashFlow(seed)),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        total: false,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'colours',
      title: 'Custom colours',
      description:
          'Subscriber movement with teal gains, orange losses and a purple total.',
      defaultHeight: 288,
      codeSnippet: '''
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(subscribers),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Closing',
  increase: const Color(0xFF179299),
  decrease: const Color(0xFFFE640B),
  totalColor: const Color(0xFF8839EF),
)''',
      builder: (_, {int seed = 0}) => BuiWaterfall<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Opening', 300.0),
            ('New', 120.0),
            ('Expansion', 70.0),
            ('Churn', -90.0),
            ('Downgrade', -35.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        totalLabel: 'Closing',
        increase: const Color(0xFF179299),
        decrease: const Color(0xFFFE640B),
        totalColor: const Color(0xFF8839EF),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'labelled',
      title: 'Value labels',
      description: 'Monthly changes with each value printed.',
      defaultHeight: 320,
      codeSnippet: '''
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(cashFlow(seed)),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Net',
  showValues: true,
)''',
      builder: (_, {int seed = 0}) => BuiWaterfall<CategoryStepRow>(
        data: BuiDataset.list(_cashFlow(seed)),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        totalLabel: 'Net',
        showValues: true,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'titled',
      title: 'Titled axis',
      description: 'Stock movement with a units title on the value axis.',
      defaultHeight: 288,
      codeSnippet: '''
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(stockSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Stock now',
  valueAxis: const BuiAxisConfig(label: 'Units'),
)''',
      builder: (_, {int seed = 0}) => BuiWaterfall<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Stock', 5200.0),
            ('Deliveries', 1800.0),
            ('Sales', -3400.0),
            ('Returns', 260.0),
            ('Spoilage', -310.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        totalLabel: 'Stock now',
        valueAxis: const BuiAxisConfig(label: 'Units'),
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'quiet',
      title: 'No tooltip or legend',
      description: 'Weight change with hover and legend removed.',
      defaultHeight: 288,
      codeSnippet: '''
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(weightSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  totalLabel: 'Now',
  tooltip: const BuiTooltipConfig.hidden(),
  legend: const BuiLegendConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiWaterfall<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Weight', 82.0),
            ('Diet', -4.0),
            ('Holiday', 3.0),
            ('Running', -5.0),
            ('Gym', -2.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        totalLabel: 'Now',
        tooltip: const BuiTooltipConfig.hidden(),
        legend: const BuiLegendConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'emissions',
      title: 'Emissions target',
      description:
          'A horizontal bridge where cuts are green and rises are red.',
      defaultHeight: 320,
      codeSnippet: '''
BuiWaterfall<CategoryStepRow>(
  data: BuiDataset.list(emissionsSteps),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: true,
  totalLabel: '2030',
  showValues: true,
  decrease: const Color(0xFF40A02B),
  increase: const Color(0xFFD20F39),
)''',
      builder: (_, {int seed = 0}) => BuiWaterfall<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('2020', 48.0),
            ('Transport', -6.0),
            ('Energy', -11.0),
            ('Industry', 2.0),
            ('Farming', -3.0),
            ('Offsets', -4.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        horizontal: true,
        totalLabel: '2030',
        showValues: true,
        decrease: const Color(0xFF40A02B),
        increase: const Color(0xFFD20F39),
      ),
    ),
  ];

  static List<BuiChartExample> bulletExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'single',
      title: 'Revenue',
      description:
          'Value bar over poor / fair / good bands, with the target tick.',
      defaultHeight: 120,
      codeSnippet: '''
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list([kpis.first]),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
)''',
      builder: (_, {int seed = 0}) => BuiBullet<CategoryKpiRow>(
        data: BuiDataset.list(_kpis(seed).take(1).toList()),
        name: (CategoryKpiRow k) => k.name,
        value: (CategoryKpiRow k) => k.value,
        target: (CategoryKpiRow k) => k.target,
        ranges: (CategoryKpiRow k) => k.bands,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'scaled',
      title: 'KPIs as % of range',
      description: 'Several KPIs on one shared percentage scale.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(normalisedKpis),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
)''',
      builder: (_, {int seed = 0}) => BuiBullet<CategoryKpiRow>(
        data: BuiDataset.list(<CategoryKpiRow>[
          for (final k in _kpis(seed))
            CategoryKpiRow(
              k.name,
              k.value / k.bands[2] * 100.0,
              k.target / k.bands[2] * 100.0,
              <double>[for (final b in k.bands) b / k.bands[2] * 100.0],
            ),
        ]),
        name: (CategoryKpiRow k) => k.name,
        value: (CategoryKpiRow k) => k.value,
        target: (CategoryKpiRow k) => k.target,
        ranges: (CategoryKpiRow k) => k.bands,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'columns',
      title: 'Vertical',
      description: 'Two KPIs as columns.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(kpis.take(2).toList()),
  name: (k) => k.name,
  value: (k) => k.value / k.bands[2] * 100,
  target: (k) => k.target / k.bands[2] * 100,
  ranges: (k) => [for (final b in k.bands) b / k.bands[2] * 100],
  horizontal: false,
  color: const Color(0xFF179299),
)''',
      builder: (_, {int seed = 0}) => BuiBullet<CategoryKpiRow>(
        data: BuiDataset.list(_kpis(seed).take(2).toList()),
        name: (CategoryKpiRow k) => k.name,
        value: (CategoryKpiRow k) => k.value / k.bands[2] * 100.0,
        target: (CategoryKpiRow k) => k.target / k.bands[2] * 100.0,
        ranges: (CategoryKpiRow k) => <double>[
          for (final b in k.bands) b / k.bands[2] * 100.0,
        ],
        horizontal: false,
        color: const Color(0xFF179299),
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'utilisation',
      title: 'Server utilisation',
      description: 'Five resources against a shared 0 to 100 percent scale.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(servers),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
)''',
      builder: (_, {int seed = 0}) => BuiBullet<CategoryKpiRow>(
        data: BuiDataset.list(_servers(seed)),
        name: (CategoryKpiRow k) => k.name,
        value: (CategoryKpiRow k) => k.value,
        target: (CategoryKpiRow k) => k.target,
        ranges: (CategoryKpiRow k) => k.bands,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'upright',
      title: 'Upright, purple',
      description: 'The same resources as purple columns.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(servers),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  horizontal: false,
  color: const Color(0xFF8839EF),
)''',
      builder: (_, {int seed = 0}) => BuiBullet<CategoryKpiRow>(
        data: BuiDataset.list(_servers(seed)),
        name: (CategoryKpiRow k) => k.name,
        value: (CategoryKpiRow k) => k.value,
        target: (CategoryKpiRow k) => k.target,
        ranges: (CategoryKpiRow k) => k.bands,
        horizontal: false,
        color: const Color(0xFF8839EF),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'target_colour',
      title: 'Target colour',
      description: 'A blue bar with a red target tick.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(servers),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  color: const Color(0xFF1E66F5),
  targetColor: const Color(0xFFD20F39),
)''',
      builder: (_, {int seed = 0}) => BuiBullet<CategoryKpiRow>(
        data: BuiDataset.list(_servers(seed)),
        name: (CategoryKpiRow k) => k.name,
        value: (CategoryKpiRow k) => k.value,
        target: (CategoryKpiRow k) => k.target,
        ranges: (CategoryKpiRow k) => k.bands,
        color: const Color(0xFF1E66F5),
        targetColor: const Color(0xFFD20F39),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'quiet',
      title: 'No tooltip',
      description: 'Server utilisation with the hover tooltip off.',
      defaultHeight: 288,
      codeSnippet: '''
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(servers),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiBullet<CategoryKpiRow>(
        data: BuiDataset.list(_servers(seed)),
        name: (CategoryKpiRow k) => k.name,
        value: (CategoryKpiRow k) => k.value,
        target: (CategoryKpiRow k) => k.target,
        ranges: (CategoryKpiRow k) => k.bands,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'titled',
      title: 'Titled axis',
      description: 'Three resources with a titled value axis.',
      defaultHeight: 224,
      codeSnippet: '''
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list(servers.take(3).toList()),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  valueAxis: const BuiAxisConfig(min: 0, label: 'Utilisation (%)'),
)''',
      builder: (_, {int seed = 0}) => BuiBullet<CategoryKpiRow>(
        data: BuiDataset.list(_servers(seed).take(3).toList()),
        name: (CategoryKpiRow k) => k.name,
        value: (CategoryKpiRow k) => k.value,
        target: (CategoryKpiRow k) => k.target,
        ranges: (CategoryKpiRow k) => k.bands,
        valueAxis: const BuiAxisConfig(min: 0.0, label: 'Utilisation (%)'),
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'profit',
      title: 'Profit',
      description: 'One KPI in green that misses its target.',
      defaultHeight: 120,
      codeSnippet: '''
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list([kpis[1]]),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  color: const Color(0xFF40A02B),
)''',
      builder: (_, {int seed = 0}) => BuiBullet<CategoryKpiRow>(
        data: BuiDataset.list(_kpis(seed).skip(1).take(1).toList()),
        name: (CategoryKpiRow k) => k.name,
        value: (CategoryKpiRow k) => k.value,
        target: (CategoryKpiRow k) => k.target,
        ranges: (CategoryKpiRow k) => k.bands,
        color: const Color(0xFF40A02B),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'satisfaction',
      title: 'Rating from 3',
      description: 'A score axis starting at 3 with an orange target.',
      defaultHeight: 120,
      codeSnippet: '''
BuiBullet<CategoryKpiRow>(
  data: BuiDataset.list([kpis[3]]),
  name: (k) => k.name,
  value: (k) => k.value,
  target: (k) => k.target,
  ranges: (k) => k.bands,
  valueAxis: const BuiAxisConfig(min: 3.0),
  targetColor: const Color(0xFFFE640B),
)''',
      builder: (_, {int seed = 0}) => BuiBullet<CategoryKpiRow>(
        data: BuiDataset.list(_kpis(seed).skip(3).toList()),
        name: (CategoryKpiRow k) => k.name,
        value: (CategoryKpiRow k) => k.value,
        target: (CategoryKpiRow k) => k.target,
        ranges: (CategoryKpiRow k) => k.bands,
        valueAxis: const BuiAxisConfig(min: 3.0),
        targetColor: const Color(0xFFFE640B),
      ),
    ),
  ];

  static List<BuiChartExample> funnelExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'signup',
      title: 'Sign-up funnel',
      description: 'Each stage centred, as wide as its count.',
      defaultHeight: 288,
      codeSnippet: '''
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(signupStages),
  name: (s) => s.name,
  value: (s) => s.value,
)''',
      builder: (_, {int seed = 0}) => BuiFunnel<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Visited', 12400.0),
            ('Signed up', 4100.0),
            ('Activated', 2300.0),
            ('Subscribed', 640.0),
            ('Renewed', 410.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'single_colour',
      title: 'One colour',
      description: 'A sales pipeline in a single colour.',
      defaultHeight: 288,
      codeSnippet: '''
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(salesPipeline),
  name: (s) => s.name,
  value: (s) => s.value,
  color: const Color(0xFF1E66F5),
)''',
      builder: (_, {int seed = 0}) => BuiFunnel<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Leads', 900.0),
            ('Qualified', 420.0),
            ('Proposal', 160.0),
            ('Won', 58.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        color: const Color(0xFF1E66F5),
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'columns',
      title: 'Vertical',
      description: 'Hiring stages as centred columns.',
      defaultHeight: 288,
      codeSnippet: '''
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(hiringStages),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: false,
)''',
      builder: (_, {int seed = 0}) => BuiFunnel<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Applied', 320.0),
            ('Screened', 140.0),
            ('Interviewed', 48.0),
            ('Offered', 9.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        horizontal: false,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'checkout',
      title: 'Checkout, no labels',
      description: 'Shop conversion without the value labels.',
      defaultHeight: 288,
      codeSnippet: '''
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(checkoutStages),
  name: (s) => s.name,
  value: (s) => s.value,
  showValues: false,
)''',
      builder: (_, {int seed = 0}) => BuiFunnel<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Product views', 48000.0),
            ('Add to cart', 9600.0),
            ('Checkout', 4200.0),
            ('Payment', 3300.0),
            ('Confirmed', 3050.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        showValues: false,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'quiet',
      title: 'No tooltip',
      description: 'An advertising funnel with the hover tooltip off.',
      defaultHeight: 288,
      codeSnippet: '''
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(adStages),
  name: (s) => s.name,
  value: (s) => s.value,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiFunnel<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Impressions', 250000.0),
            ('Clicks', 12500.0),
            ('Trials', 1900.0),
            ('Paid', 310.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'upright_colour',
      title: 'Pink columns',
      description: 'Webinar attendance as vertical pink stages.',
      defaultHeight: 288,
      codeSnippet: '''
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(webinarStages),
  name: (s) => s.name,
  value: (s) => s.value,
  horizontal: false,
  color: const Color(0xFFEA76CB),
)''',
      builder: (_, {int seed = 0}) => BuiFunnel<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Registered', 1800.0),
            ('Attended', 760.0),
            ('Stayed to end', 410.0),
            ('Booked demo', 95.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        horizontal: false,
        color: const Color(0xFFEA76CB),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'deep',
      title: 'Eight stages',
      description: 'A long marketing funnel from awareness to advocacy.',
      defaultHeight: 360,
      codeSnippet: '''
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(marketingStages),
  name: (s) => s.name,
  value: (s) => s.value,
)''',
      builder: (_, {int seed = 0}) => BuiFunnel<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Aware', 100000.0),
            ('Interested', 42000.0),
            ('Considering', 18000.0),
            ('Intent', 7500.0),
            ('Evaluated', 3100.0),
            ('Purchased', 1200.0),
            ('Repeat', 540.0),
            ('Advocate', 150.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'short',
      title: 'Three stages',
      description: 'A short email funnel in teal.',
      defaultHeight: 224,
      codeSnippet: '''
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(emailStages),
  name: (s) => s.name,
  value: (s) => s.value,
  color: const Color(0xFF179299),
)''',
      builder: (_, {int seed = 0}) => BuiFunnel<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Opened', 820.0),
            ('Clicked', 190.0),
            ('Bought', 41.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        color: const Color(0xFF179299),
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'tickets',
      title: 'Support tickets',
      description: 'Orange columns for ticket handling without labels.',
      defaultHeight: 288,
      codeSnippet: '''
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(ticketStages),
  name: (s) => s.name,
  value: (s) => s.value,
  color: const Color(0xFFFE640B),
  showValues: false,
  horizontal: false,
)''',
      builder: (_, {int seed = 0}) => BuiFunnel<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Received', 1240.0),
            ('Triaged', 1180.0),
            ('Assigned', 960.0),
            ('Resolved', 870.0),
            ('Confirmed', 610.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        color: const Color(0xFFFE640B),
        showValues: false,
        horizontal: false,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'app_install',
      title: 'App retention',
      description: 'Installs to day 30 in purple with the tooltip off.',
      defaultHeight: 288,
      codeSnippet: '''
BuiFunnel<CategoryStepRow>(
  data: BuiDataset.list(retentionStages),
  name: (s) => s.name,
  value: (s) => s.value,
  color: const Color(0xFF8839EF),
  tooltip: const BuiTooltipConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiFunnel<CategoryStepRow>(
        data: BuiDataset.list(
          CategoryExampleDatasets.steps(const <(String, double)>[
            ('Store views', 30000.0),
            ('Installs', 6300.0),
            ('Opened', 5100.0),
            ('Day 7', 1400.0),
            ('Day 30', 520.0),
          ], seed),
        ),
        name: (CategoryStepRow s) => s.name,
        value: (CategoryStepRow s) => s.value,
        color: const Color(0xFF8839EF),
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
  ];

  static List<BuiChartExample> mekkoExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'market_share',
      title: 'Phone market',
      description:
          "Column width is each region's sales; heights split it by brand. Hover a block for its shares.",
      defaultHeight: 320,
      codeSnippet: '''
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(scaledPhones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
)''',
      builder: (_, {int seed = 0}) => BuiMekko<CategoryMekkoColumn>(
        data: BuiDataset.list(_scaledPhones(seed)),
        segments: _phoneBrands,
        name: (CategoryMekkoColumn c) => c.name,
        value: (CategoryMekkoColumn c, int i) => c.parts[i],
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'plain',
      title: 'Without labels',
      description: 'show_values off leaves only the blocks.',
      defaultHeight: 320,
      codeSnippet: '''
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(scaledPhones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
  showValues: false,
)''',
      builder: (_, {int seed = 0}) => BuiMekko<CategoryMekkoColumn>(
        data: BuiDataset.list(_scaledPhones(seed)),
        segments: _phoneBrands,
        name: (CategoryMekkoColumn c) => c.name,
        value: (CategoryMekkoColumn c, int i) => c.parts[i],
        showValues: false,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'tight',
      title: 'No gaps',
      description: 'gap 0 joins the columns into one block.',
      defaultHeight: 320,
      codeSnippet: '''
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(scaledPhones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
  gap: 0,
)''',
      builder: (_, {int seed = 0}) => BuiMekko<CategoryMekkoColumn>(
        data: BuiDataset.list(_scaledPhones(seed)),
        segments: _phoneBrands,
        name: (CategoryMekkoColumn c) => c.name,
        value: (CategoryMekkoColumn c, int i) => c.parts[i],
        gap: 0.0,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'legend_right',
      title: 'Legend on the right',
      description: 'Click a brand to hide it; the columns re-scale.',
      defaultHeight: 320,
      codeSnippet: '''
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(scaledPhones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
      builder: (_, {int seed = 0}) => BuiMekko<CategoryMekkoColumn>(
        data: BuiDataset.list(_scaledPhones(seed)),
        segments: _phoneBrands,
        name: (CategoryMekkoColumn c) => c.name,
        value: (CategoryMekkoColumn c, int i) => c.parts[i],
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'equal_columns',
      title: 'Similar sizes',
      description: 'Smaller totals give narrower columns.',
      defaultHeight: 320,
      codeSnippet: '''
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(phones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
)''',
      builder: (_, {int seed = 0}) => BuiMekko<CategoryMekkoColumn>(
        data: BuiDataset.list(_phones(seed)),
        segments: _phoneBrands,
        name: (CategoryMekkoColumn c) => c.name,
        value: (CategoryMekkoColumn c, int i) => c.parts[i],
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'channels',
      title: 'Sales channels',
      description: 'Products by channel.',
      defaultHeight: 320,
      codeSnippet: '''
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(productChannels),
  segments: const ['Online', 'Retail', 'Partners'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
)''',
      builder: (_, {int seed = 0}) {
        const raw = <(String, List<double>)>[
          ('Laptops', <double>[420.0, 310.0, 90.0]),
          ('Phones', <double>[880.0, 240.0, 160.0]),
          ('Tablets', <double>[160.0, 120.0, 40.0]),
          ('Audio', <double>[210.0, 60.0, 130.0]),
        ];
        return BuiMekko<CategoryMekkoColumn>(
          data: BuiDataset.list(<CategoryMekkoColumn>[
            for (var c = 0; c < raw.length; c++)
              CategoryMekkoColumn(raw[c].$1, <double>[
                for (var s = 0; s < raw[c].$2.length; s++)
                  CategoryExampleDatasets.jitter(raw[c].$2[s], seed, c * 7 + s),
              ]),
          ]),
          segments: const <String>['Online', 'Retail', 'Partners'],
          name: (CategoryMekkoColumn c) => c.name,
          value: (CategoryMekkoColumn c, int i) => c.parts[i],
        );
      },
    ),
    BuiChartExample(
      index: 6,
      id: 'budget',
      title: 'Department budgets',
      description: 'Spend type within each department.',
      defaultHeight: 320,
      codeSnippet: '''
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(deptBudgets),
  segments: const ['Salaries', 'Tools', 'Campaigns', 'Travel'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
)''',
      builder: (_, {int seed = 0}) {
        const raw = <(String, List<double>)>[
          ('Engineering', <double>[5.2, 1.1, 0.8, 0.6]),
          ('Sales', <double>[2.4, 0.4, 1.6, 0.9]),
          ('Marketing', <double>[1.1, 0.3, 2.2, 0.4]),
          ('Support', <double>[1.6, 0.6, 0.2, 0.2]),
          ('G&A', <double>[0.9, 0.7, 0.3, 0.5]),
        ];
        return BuiMekko<CategoryMekkoColumn>(
          data: BuiDataset.list(<CategoryMekkoColumn>[
            for (var c = 0; c < raw.length; c++)
              CategoryMekkoColumn(raw[c].$1, <double>[
                for (var s = 0; s < raw[c].$2.length; s++)
                  CategoryExampleDatasets.jitter(
                    raw[c].$2[s],
                    seed,
                    c * 11 + s,
                  ),
              ]),
          ]),
          segments: const <String>['Salaries', 'Tools', 'Campaigns', 'Travel'],
          name: (CategoryMekkoColumn c) => c.name,
          value: (CategoryMekkoColumn c, int i) => c.parts[i],
        );
      },
    ),
    BuiChartExample(
      index: 7,
      id: 'two_parts',
      title: 'Renewals and new',
      description: 'Two segments per quarter.',
      defaultHeight: 288,
      codeSnippet: '''
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(quarterMix),
  segments: const ['Renewals', 'New'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
)''',
      builder: (_, {int seed = 0}) {
        const raw = <(String, List<double>)>[
          ('Q1', <double>[620.0, 380.0]),
          ('Q2', <double>[710.0, 340.0]),
          ('Q3', <double>[540.0, 460.0]),
          ('Q4', <double>[930.0, 270.0]),
        ];
        return BuiMekko<CategoryMekkoColumn>(
          data: BuiDataset.list(<CategoryMekkoColumn>[
            for (var c = 0; c < raw.length; c++)
              CategoryMekkoColumn(raw[c].$1, <double>[
                for (var s = 0; s < raw[c].$2.length; s++)
                  CategoryExampleDatasets.jitter(raw[c].$2[s], seed, c * 5 + s),
              ]),
          ]),
          segments: const <String>['Renewals', 'New'],
          name: (CategoryMekkoColumn c) => c.name,
          value: (CategoryMekkoColumn c, int i) => c.parts[i],
        );
      },
    ),
    BuiChartExample(
      index: 8,
      id: 'many',
      title: 'Twelve months',
      description: 'Many thin columns with a 1 px gap.',
      defaultHeight: 320,
      codeSnippet: '''
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(monthlyMekko),
  segments: const ['Web', 'App', 'Store'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
  showValues: false,
  gap: 1,
)''',
      builder: (_, {int seed = 0}) => BuiMekko<CategoryMekkoColumn>(
        data: BuiDataset.list(<CategoryMekkoColumn>[
          for (var m = 0; m < 12; m++)
            CategoryMekkoColumn(CategoryExampleDatasets.months[m], <double>[
              for (var p = 0; p < 3; p++)
                20.0 + CategoryExampleDatasets.noise(m * 10 + p, seed) * 80.0,
            ]),
        ]),
        segments: const <String>['Web', 'App', 'Store'],
        name: (CategoryMekkoColumn c) => c.name,
        value: (CategoryMekkoColumn c, int i) => c.parts[i],
        showValues: false,
        gap: 1.0,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'no_legend',
      title: 'No legend',
      description: 'Hover the blocks to read them.',
      defaultHeight: 288,
      codeSnippet: '''
BuiMekko<CategoryMekkoColumn>(
  data: BuiDataset.list(scaledPhones),
  segments: const ['Apple', 'Samsung', 'Xiaomi', 'Other'],
  name: (c) => c.name,
  value: (c, i) => c.parts[i],
  legend: const BuiLegendConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiMekko<CategoryMekkoColumn>(
        data: BuiDataset.list(_scaledPhones(seed)),
        segments: _phoneBrands,
        name: (CategoryMekkoColumn c) => c.name,
        value: (CategoryMekkoColumn c, int i) => c.parts[i],
        legend: const BuiLegendConfig.hidden(),
      ),
    ),
  ];

  static List<BuiChartExample> forestExamples() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'ratios',
      title: 'Hazard ratios',
      description:
          'One row per trial on a log axis; square size follows trial size, and the dashed line marks no effect.',
      defaultHeight: 320,
      codeSnippet: '''
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  valueAxis: const BuiAxisConfig(
    scale: BuiScaleKind.log(base: 10),
    label: 'Hazard ratio',
  ),
)''',
      builder: (_, {int seed = 0}) => BuiForest<CategoryStudyRow>(
        data: BuiDataset.list(_trials(seed)),
        name: (CategoryStudyRow s) => s.name,
        estimate: (CategoryStudyRow s) => s.effect,
        low: (CategoryStudyRow s) => s.low,
        high: (CategoryStudyRow s) => s.high,
        weight: (CategoryStudyRow s) => s.patients,
        nullValue: 1.0,
        valueAxis: const BuiAxisConfig(
          scale: BuiScaleKind.log(base: 10.0),
          label: 'Hazard ratio',
        ),
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'differences',
      title: 'Mean differences',
      description: 'Equal-sized markers around a null of 0.',
      defaultHeight: 320,
      codeSnippet: '''
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(mmHgDifferences),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  valueAxis: const BuiAxisConfig(label: 'Change in mmHg'),
  color: const Color(0xFF8839EF),
)''',
      builder: (_, {int seed = 0}) => BuiForest<CategoryStudyRow>(
        data: BuiDataset.list(<CategoryStudyRow>[
          for (final s in _trials(seed))
            CategoryStudyRow(
              s.name,
              (s.effect - 1.0) * 10.0,
              (s.low - 1.0) * 10.0,
              (s.high - 1.0) * 10.0,
              s.patients,
            ),
        ]),
        name: (CategoryStudyRow s) => s.name,
        estimate: (CategoryStudyRow s) => s.effect,
        low: (CategoryStudyRow s) => s.low,
        high: (CategoryStudyRow s) => s.high,
        valueAxis: const BuiAxisConfig(label: 'Change in mmHg'),
        color: const Color(0xFF8839EF),
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'linear',
      title: 'Linear axis',
      description: 'The same trials on a linear axis with a titled risk ratio.',
      defaultHeight: 320,
      codeSnippet: '''
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  valueAxis: const BuiAxisConfig(label: 'Risk ratio'),
)''',
      builder: (_, {int seed = 0}) => BuiForest<CategoryStudyRow>(
        data: BuiDataset.list(_trials(seed)),
        name: (CategoryStudyRow s) => s.name,
        estimate: (CategoryStudyRow s) => s.effect,
        low: (CategoryStudyRow s) => s.low,
        high: (CategoryStudyRow s) => s.high,
        weight: (CategoryStudyRow s) => s.patients,
        nullValue: 1.0,
        valueAxis: const BuiAxisConfig(label: 'Risk ratio'),
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'teal',
      title: 'Teal markers',
      description: 'Trials in a single custom colour.',
      defaultHeight: 320,
      codeSnippet: '''
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  color: const Color(0xFF179299),
)''',
      builder: (_, {int seed = 0}) => BuiForest<CategoryStudyRow>(
        data: BuiDataset.list(_trials(seed)),
        name: (CategoryStudyRow s) => s.name,
        estimate: (CategoryStudyRow s) => s.effect,
        low: (CategoryStudyRow s) => s.low,
        high: (CategoryStudyRow s) => s.high,
        weight: (CategoryStudyRow s) => s.patients,
        nullValue: 1.0,
        color: const Color(0xFF179299),
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'quiet',
      title: 'No tooltip',
      description: 'Trial estimates with the hover tooltip off.',
      defaultHeight: 320,
      codeSnippet: '''
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiForest<CategoryStudyRow>(
        data: BuiDataset.list(_trials(seed)),
        name: (CategoryStudyRow s) => s.name,
        estimate: (CategoryStudyRow s) => s.effect,
        low: (CategoryStudyRow s) => s.low,
        high: (CategoryStudyRow s) => s.high,
        weight: (CategoryStudyRow s) => s.patients,
        nullValue: 1.0,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'equal',
      title: 'Equal weights',
      description: 'Every trial given the same marker size.',
      defaultHeight: 320,
      codeSnippet: '''
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (_) => 1.0,
  nullValue: 1.0,
)''',
      builder: (_, {int seed = 0}) => BuiForest<CategoryStudyRow>(
        data: BuiDataset.list(_trials(seed)),
        name: (CategoryStudyRow s) => s.name,
        estimate: (CategoryStudyRow s) => s.effect,
        low: (CategoryStudyRow s) => s.low,
        high: (CategoryStudyRow s) => s.high,
        weight: (_) => 1.0,
        nullValue: 1.0,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'large_trials',
      title: 'Large trials only',
      description: 'Trials of more than 500 patients.',
      defaultHeight: 224,
      codeSnippet: '''
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(trials.where((s) => s.patients > 500).toList()),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  valueAxis: const BuiAxisConfig(label: 'Hazard ratio'),
)''',
      builder: (_, {int seed = 0}) => BuiForest<CategoryStudyRow>(
        data: BuiDataset.list(
          _trials(
            seed,
          ).where((CategoryStudyRow s) => s.patients > 500.0).toList(),
        ),
        name: (CategoryStudyRow s) => s.name,
        estimate: (CategoryStudyRow s) => s.effect,
        low: (CategoryStudyRow s) => s.low,
        high: (CategoryStudyRow s) => s.high,
        weight: (CategoryStudyRow s) => s.patients,
        nullValue: 1.0,
        valueAxis: const BuiAxisConfig(label: 'Hazard ratio'),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'subgroup',
      title: 'Subgroup analysis',
      description:
          'Effect by patient subgroup on a log axis, with the overall result last.',
      defaultHeight: 360,
      codeSnippet: '''
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(subgroups),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  valueAxis: const BuiAxisConfig(
    scale: BuiScaleKind.log(base: 10),
    label: 'Hazard ratio',
  ),
)''',
      builder: (_, {int seed = 0}) => BuiForest<CategoryStudyRow>(
        data: BuiDataset.list(_subgroups(seed)),
        name: (CategoryStudyRow s) => s.name,
        estimate: (CategoryStudyRow s) => s.effect,
        low: (CategoryStudyRow s) => s.low,
        high: (CategoryStudyRow s) => s.high,
        weight: (CategoryStudyRow s) => s.patients,
        nullValue: 1.0,
        valueAxis: const BuiAxisConfig(
          scale: BuiScaleKind.log(base: 10.0),
          label: 'Hazard ratio',
        ),
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'subgroup_orange',
      title: 'Subgroups, orange',
      description: 'Subgroup estimates in orange with no tooltip.',
      defaultHeight: 360,
      codeSnippet: '''
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(subgroups),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 1.0,
  color: const Color(0xFFFE640B),
  tooltip: const BuiTooltipConfig.hidden(),
)''',
      builder: (_, {int seed = 0}) => BuiForest<CategoryStudyRow>(
        data: BuiDataset.list(_subgroups(seed)),
        name: (CategoryStudyRow s) => s.name,
        estimate: (CategoryStudyRow s) => s.effect,
        low: (CategoryStudyRow s) => s.low,
        high: (CategoryStudyRow s) => s.high,
        weight: (CategoryStudyRow s) => s.patients,
        nullValue: 1.0,
        color: const Color(0xFFFE640B),
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'percent_change',
      title: 'Percent change',
      description: 'Subgroup effects as a percentage change around zero.',
      defaultHeight: 360,
      codeSnippet: '''
BuiForest<CategoryStudyRow>(
  data: BuiDataset.list(percentChangeSubgroups),
  name: (s) => s.name,
  estimate: (s) => s.effect,
  low: (s) => s.low,
  high: (s) => s.high,
  weight: (s) => s.patients,
  nullValue: 0.0,
  valueAxis: const BuiAxisConfig(label: 'Change in events (%)'),
  color: const Color(0xFFD20F39),
)''',
      builder: (_, {int seed = 0}) => BuiForest<CategoryStudyRow>(
        data: BuiDataset.list(<CategoryStudyRow>[
          for (final s in _subgroups(seed))
            CategoryStudyRow(
              s.name,
              (s.effect - 1.0) * 100.0,
              (s.low - 1.0) * 100.0,
              (s.high - 1.0) * 100.0,
              s.patients,
            ),
        ]),
        name: (CategoryStudyRow s) => s.name,
        estimate: (CategoryStudyRow s) => s.effect,
        low: (CategoryStudyRow s) => s.low,
        high: (CategoryStudyRow s) => s.high,
        weight: (CategoryStudyRow s) => s.patients,
        nullValue: 0.0,
        valueAxis: const BuiAxisConfig(label: 'Change in events (%)'),
        color: const Color(0xFFD20F39),
      ),
    ),
  ];
}
