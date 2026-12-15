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
import 'earth_sounding_map_charts.dart';
import 'earth_ternary_piper_charts.dart';

@immutable
class _MixtureSample {
  const _MixtureSample({
    required this.label,
    required this.group,
    required this.a,
    required this.b,
    required this.c,
  });

  final String label;
  final String group;
  final double a;
  final double b;
  final double c;
}

@immutable
class _WaterSample {
  const _WaterSample({
    required this.site,
    required this.aquifer,
    required this.ca,
    required this.mg,
    required this.na,
    required this.hco3,
    required this.so4,
    required this.cl,
  });

  final String site;
  final String aquifer;
  final double ca;
  final double mg;
  final double na;
  final double hco3;
  final double so4;
  final double cl;
}

@immutable
class _SoundingSample {
  const _SoundingSample({
    required this.pressure,
    required this.temperature,
    required this.dewpoint,
  });

  final double pressure;
  final double temperature;
  final double dewpoint;
}

@immutable
class _RegionStat {
  const _RegionStat(this.region, this.value);
  final String region;
  final double value;
}

List<_MixtureSample> _ternaryCluster(
  String group,
  (double, double, double) centre,
  double spread,
  int count,
  int baseSeed,
  int userSeed,
) {
  final rng = BuiSeededRng((baseSeed * 4099) ^ (userSeed * 8191) ^ 0x7501);
  return List<_MixtureSample>.generate(count, (int i) {
    return _MixtureSample(
      label: '$group ${i + 1}',
      group: group,
      a: math.max(0.01, centre.$1 + rng.nextNormal(stdDev: spread)),
      b: math.max(0.01, centre.$2 + rng.nextNormal(stdDev: spread)),
      c: math.max(0.01, centre.$3 + rng.nextNormal(stdDev: spread)),
    );
  });
}

List<_MixtureSample> _soilSamples(int userSeed) => <_MixtureSample>[
  ..._ternaryCluster('Sand', const (80.0, 12.0, 8.0), 5.0, 15, 1, userSeed),
  ..._ternaryCluster('Loam', const (40.0, 40.0, 20.0), 6.0, 15, 2, userSeed),
  ..._ternaryCluster('Clay', const (20.0, 25.0, 55.0), 6.0, 15, 3, userSeed),
];

List<_WaterSample> _waterCluster(
  String aquifer,
  List<double> centre,
  int count,
  int baseSeed,
  int userSeed,
) {
  final rng = BuiSeededRng((baseSeed * 6151) ^ (userSeed * 9109) ^ 0x7701);
  return List<_WaterSample>.generate(count, (int i) {
    double ion(double base) =>
        base * math.max(0.05, 1.0 + rng.nextNormal(stdDev: 0.18));
    return _WaterSample(
      site: '$aquifer ${i + 1}',
      aquifer: aquifer,
      ca: ion(centre[0]),
      mg: ion(centre[1]),
      na: ion(centre[2]),
      hco3: ion(centre[3]),
      so4: ion(centre[4]),
      cl: ion(centre[5]),
    );
  });
}

List<_WaterSample> _basinWaters(int userSeed) => <_WaterSample>[
  ..._waterCluster(
    'Limestone',
    const <double>[4.5, 1.2, 0.6, 5.2, 0.6, 0.5],
    14,
    1,
    userSeed,
  ),
  ..._waterCluster(
    'Coastal',
    const <double>[1.2, 1.4, 9.5, 1.5, 1.6, 9.0],
    14,
    2,
    userSeed,
  ),
  ..._waterCluster(
    'Gypsum',
    const <double>[6.0, 1.8, 0.8, 1.8, 6.5, 0.6],
    14,
    3,
    userSeed,
  ),
];

List<_SoundingSample> _syntheticSounding({
  required double surfaceC,
  required double lapseCPerKm,
  required double dryness,
  (double, double)? inversion,
  required int baseSeed,
  required int userSeed,
}) {
  final rng = BuiSeededRng((baseSeed * 5003) ^ (userSeed * 7717) ^ 0x7801);
  final out = <_SoundingSample>[];
  for (var step = 0; step <= 36; step++) {
    final p = 1000.0 - step * 25.0;
    if (p < 100.0) continue;
    final heightKm = 44.33 * (1.0 - math.pow(p / 1013.25, 0.19).toDouble());
    var temp = surfaceC - lapseCPerKm * math.min(11.0, heightKm);
    if (inversion != null && p < 999.0 && p > inversion.$1) {
      temp += inversion.$2 * (1000.0 - p) / (1000.0 - inversion.$1);
    }
    final depression = dryness * (0.5 + rng.nextDouble()) + heightKm * 1.2;
    final noisyTemp = temp + rng.nextNormal(stdDev: 0.3);
    out.add(
      _SoundingSample(
        pressure: p,
        temperature: noisyTemp,
        dewpoint: noisyTemp - depression,
      ),
    );
  }
  return out;
}

List<_RegionStat> _usStateValues(int baseSeed, double scale, int userSeed) {
  final rng = BuiSeededRng((baseSeed * 3571) ^ (userSeed * 6733) ^ 0x8001);
  return <_RegionStat>[
    for (final cell in BuiChoroplethMaps.usStateGrid51)
      _RegionStat(cell.$1, (rng.nextDouble() * scale).roundToDouble()),
  ];
}

List<_RegionStat> _hexDistrictValues(int count, int baseSeed, int userSeed) {
  final rng = BuiSeededRng((baseSeed * 4447) ^ (userSeed * 8803) ^ 0x8050);
  return List<_RegionStat>.generate(
    count,
    (int i) => _RegionStat(
      'D${(i + 1).toString().padLeft(2, "0")}',
      20.0 + rng.nextDouble() * 60.0,
    ),
  );
}

List<_RegionStat> _islandProvinceValues(int baseSeed, int userSeed) {
  final rng = BuiSeededRng((baseSeed * 5381) ^ (userSeed * 9431) ^ 0x8077);
  final out = <_RegionStat>[];
  for (var s = 1; s <= 9; s++) {
    out
      ..add(_RegionStat('Coast $s', 100.0 + rng.nextDouble() * 400.0))
      ..add(_RegionStat('Upland $s', 20.0 + rng.nextDouble() * 120.0));
  }
  return out;
}

/// Builds all 60 runnable examples for the 6 Earth charts in Slice 7.
abstract final class EarthExamples {
  static List<BuiChartExample> ternary() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'soil',
      title: 'Soil texture',
      description:
          'Sand, silt and clay shares of 45 samples; the grid reads in tens of percent.',
      codeSnippet:
          'BuiTernary(data: BuiDataset.list(soils), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, group: (m) => m.group, corners: ["Sand", "Silt", "Clay"])',
      builder: (_, {int seed = 0}) => BuiTernary<_MixtureSample>(
        data: BuiDataset<_MixtureSample>.list(_soilSamples(seed)),
        a: (_MixtureSample m) => m.a,
        b: (_MixtureSample m) => m.b,
        c: (_MixtureSample m) => m.c,
        name: (_MixtureSample m) => m.label,
        group: (_MixtureSample m) => m.group,
        corners: const <String>['Sand', 'Silt', 'Clay'],
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'plain',
      title: 'Defaults',
      description: 'Corners A, B and C and a 10% grid.',
      codeSnippet:
          'BuiTernary(data: BuiDataset.list(samples), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c)',
      builder: (_, {int seed = 0}) => BuiTernary<_MixtureSample>(
        data: BuiDataset<_MixtureSample>.list(
          _ternaryCluster(
            'Sample',
            const (33.0, 33.0, 34.0),
            12.0,
            40,
            4,
            seed,
          ),
        ),
        a: (_MixtureSample m) => m.a,
        b: (_MixtureSample m) => m.b,
        c: (_MixtureSample m) => m.c,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'coarse_grid',
      title: 'Four divisions',
      description: 'A 25% grid.',
      codeSnippet:
          'BuiTernary(data: BuiDataset.list(soils), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, divisions: 4, corners: ["Sand", "Silt", "Clay"])',
      builder: (_, {int seed = 0}) => BuiTernary<_MixtureSample>(
        data: BuiDataset<_MixtureSample>.list(_soilSamples(seed)),
        a: (_MixtureSample m) => m.a,
        b: (_MixtureSample m) => m.b,
        c: (_MixtureSample m) => m.c,
        group: (_MixtureSample m) => m.group,
        divisions: 4,
        corners: const <String>['Sand', 'Silt', 'Clay'],
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'big_points',
      title: 'Larger points',
      description: 'point_size 9 and named points in the tooltip.',
      codeSnippet:
          'BuiTernary(data: BuiDataset.list(runs), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, name: (m) => m.label, pointSize: 9)',
      builder: (_, {int seed = 0}) => BuiTernary<_MixtureSample>(
        data: BuiDataset<_MixtureSample>.list(
          _ternaryCluster('Run', const (50.0, 30.0, 20.0), 8.0, 12, 5, seed),
        ),
        a: (_MixtureSample m) => m.a,
        b: (_MixtureSample m) => m.b,
        c: (_MixtureSample m) => m.c,
        name: (_MixtureSample m) => m.label,
        pointSize: 9.0,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'election',
      title: 'Three-party vote',
      description: 'Vote shares by district, grouped by region.',
      codeSnippet:
          'BuiTernary(data: BuiDataset.list(votes), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, group: (m) => m.group, corners: ["Red", "Blue", "Green"])',
      builder: (_, {int seed = 0}) => BuiTernary<_MixtureSample>(
        data: BuiDataset<_MixtureSample>.list(<_MixtureSample>[
          ..._ternaryCluster(
            'North',
            const (48.0, 32.0, 20.0),
            4.0,
            12,
            6,
            seed,
          ),
          ..._ternaryCluster(
            'South',
            const (30.0, 52.0, 18.0),
            4.0,
            12,
            7,
            seed,
          ),
          ..._ternaryCluster(
            'Coast',
            const (35.0, 30.0, 35.0),
            4.0,
            12,
            8,
            seed,
          ),
        ]),
        a: (_MixtureSample m) => m.a,
        b: (_MixtureSample m) => m.b,
        c: (_MixtureSample m) => m.c,
        name: (_MixtureSample m) => m.label,
        group: (_MixtureSample m) => m.group,
        corners: const <String>['Red', 'Blue', 'Green'],
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'alloys',
      title: 'Copper alloys',
      description: 'Cu, Sn and Zn fractions.',
      codeSnippet:
          'BuiTernary(data: BuiDataset.list(alloys), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, group: (m) => m.group, corners: ["Cu", "Sn", "Zn"])',
      builder: (_, {int seed = 0}) => BuiTernary<_MixtureSample>(
        data: BuiDataset<_MixtureSample>.list(<_MixtureSample>[
          ..._ternaryCluster(
            'Bronze',
            const (88.0, 12.0, 0.5),
            2.0,
            10,
            9,
            seed,
          ),
          ..._ternaryCluster(
            'Brass',
            const (65.0, 1.0, 34.0),
            3.0,
            10,
            10,
            seed,
          ),
          ..._ternaryCluster(
            'Nickel silver',
            const (60.0, 18.0, 22.0),
            3.0,
            10,
            11,
            seed,
          ),
        ]),
        a: (_MixtureSample m) => m.a,
        b: (_MixtureSample m) => m.b,
        c: (_MixtureSample m) => m.c,
        group: (_MixtureSample m) => m.group,
        corners: const <String>['Cu', 'Sn', 'Zn'],
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'legend_right',
      title: 'Legend on the right',
      description: 'Click a group to hide it.',
      codeSnippet:
          'BuiTernary(data: BuiDataset.list(soils), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, group: (m) => m.group, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))',
      builder: (_, {int seed = 0}) => BuiTernary<_MixtureSample>(
        data: BuiDataset<_MixtureSample>.list(_soilSamples(seed)),
        a: (_MixtureSample m) => m.a,
        b: (_MixtureSample m) => m.b,
        c: (_MixtureSample m) => m.c,
        group: (_MixtureSample m) => m.group,
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'diet',
      title: 'Meal macros',
      description: 'Carbohydrate, protein and fat.',
      codeSnippet:
          'BuiTernary(data: BuiDataset.list(meals), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, corners: ["Carbs", "Protein", "Fat"])',
      builder: (_, {int seed = 0}) => BuiTernary<_MixtureSample>(
        data: BuiDataset<_MixtureSample>.list(
          _ternaryCluster('Meal', const (50.0, 25.0, 25.0), 9.0, 30, 12, seed),
        ),
        a: (_MixtureSample m) => m.a,
        b: (_MixtureSample m) => m.b,
        c: (_MixtureSample m) => m.c,
        corners: const <String>['Carbs', 'Protein', 'Fat'],
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'raw_counts',
      title: 'Raw counts',
      description: 'Values need not add up to 100; each row is normalised.',
      codeSnippet:
          'BuiTernary(data: BuiDataset.list(batches), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, corners: ["Pass", "Rework", "Scrap"])',
      builder: (_, {int seed = 0}) => BuiTernary<_MixtureSample>(
        data: BuiDataset<_MixtureSample>.list(
          _ternaryCluster(
            'Batch',
            const (400.0, 150.0, 50.0),
            40.0,
            20,
            13,
            seed,
          ),
        ),
        a: (_MixtureSample m) => m.a,
        b: (_MixtureSample m) => m.b,
        c: (_MixtureSample m) => m.c,
        name: (_MixtureSample m) => m.label,
        corners: const <String>['Pass', 'Rework', 'Scrap'],
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'compact',
      title: 'Compact',
      description: 'Small points and no legend.',
      codeSnippet:
          'BuiTernary(data: BuiDataset.list(soils), a: (m) => m.a, b: (m) => m.b, c: (m) => m.c, group: (m) => m.group, pointSize: 3, legend: BuiLegendConfig.hidden())',
      builder: (_, {int seed = 0}) => BuiTernary<_MixtureSample>(
        data: BuiDataset<_MixtureSample>.list(_soilSamples(seed)),
        a: (_MixtureSample m) => m.a,
        b: (_MixtureSample m) => m.b,
        c: (_MixtureSample m) => m.c,
        group: (_MixtureSample m) => m.group,
        pointSize: 3.0,
        legend: const BuiLegendConfig.hidden(),
      ),
    ),
  ];

  static List<BuiChartExample> ternaryContour() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'peak',
      title: 'A single peak',
      description:
          'A field over the triangle with eight contour levels; hover a cell for its value.',
      codeSnippet:
          'BuiTernaryContour(field: (a, b, c) => exp(-((a - 0.5)² + (b - 0.3)² + (c - 0.2)²) * 12))',
      builder: (_, {int seed = 0}) {
        final shift = seed == 0
            ? 0.0
            : (BuiSeededRng(seed).nextDouble() - 0.5) * 0.15;
        return BuiTernaryContour(
          field: (double a, double b, double c) => math.exp(
            -((a - (0.5 + shift)) * (a - (0.5 + shift)) +
                    (b - (0.3 - shift)) * (b - (0.3 - shift)) +
                    (c - 0.2) * (c - 0.2)) *
                12.0,
          ),
        );
      },
    ),
    BuiChartExample(
      index: 1,
      id: 'mixing_energy',
      title: 'Mixing energy',
      description: 'An entropy-like surface over a three-metal alloy.',
      codeSnippet:
          'BuiTernaryContour(field: mixingEnergy, corners: ["Fe", "Ni", "Cr"], scheme: BuiHeatmapScheme.plasma)',
      builder: (_, {int seed = 0}) {
        final interaction = seed == 0
            ? 1.5
            : 1.1 + BuiSeededRng(seed).nextDouble() * 0.8;
        return BuiTernaryContour(
          field: (double a, double b, double c) {
            double xlnx(double x) => x > 1e-12 ? x * math.log(x) : 0.0;
            return xlnx(a) + xlnx(b) + xlnx(c) + interaction * a * b;
          },
          corners: const <String>['Fe', 'Ni', 'Cr'],
          scheme: BuiHeatmapScheme.plasma,
        );
      },
    ),
    BuiChartExample(
      index: 2,
      id: 'mesh_lines',
      title: 'Visible mesh',
      description: 'A 12-step mesh with its triangle edges drawn.',
      codeSnippet:
          'BuiTernaryContour(field: (a, b, _) => a * b, resolution: 12, mesh: true)',
      builder: (_, {int seed = 0}) => BuiTernaryContour(
        field: (double a, double b, double c) =>
            seed == 0 ? (a * b) : (a * b + 0.1 * c),
        resolution: 12,
        mesh: true,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'fine',
      title: 'Fine mesh',
      description: '80 steps and 12 levels.',
      codeSnippet:
          'BuiTernaryContour(field: (a, b, c) => sin(9*a) + cos(7*b) + c, resolution: 60, levels: 12, scheme: BuiHeatmapScheme.turbo)',
      builder: (_, {int seed = 0}) {
        final phase = seed == 0 ? 0.0 : BuiSeededRng(seed).nextDouble();
        return BuiTernaryContour(
          field: (double a, double b, double c) =>
              math.sin(a * 9.0 + phase) + math.cos(b * 7.0) + c,
          resolution: 60,
          levels: 12,
          scheme: BuiHeatmapScheme.turbo,
        );
      },
    ),
    BuiChartExample(
      index: 4,
      id: 'no_lines',
      title: 'No contours',
      description: 'levels 0 keeps only the colour mesh.',
      codeSnippet:
          'BuiTernaryContour(field: (a, _, c) => a - c, levels: 0, scheme: BuiHeatmapScheme.rdBu)',
      builder: (_, {int seed = 0}) => BuiTernaryContour(
        field: (double a, double b, double c) =>
            seed == 0 ? (a - c) : (a - c + 0.15 * b),
        levels: 0,
        scheme: BuiHeatmapScheme.rdBu,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'strength',
      title: 'Concrete strength',
      description: 'A response surface for three binders.',
      codeSnippet:
          'BuiTernaryContour(field: strengthMPa, corners: ["Cement", "Slag", "Fly ash"], scheme: BuiHeatmapScheme.greens)',
      builder: (_, {int seed = 0}) {
        final k = seed == 0
            ? 60.0
            : 50.0 + BuiSeededRng(seed).nextDouble() * 20.0;
        return BuiTernaryContour(
          field: (double a, double b, double c) =>
              30.0 * a + 45.0 * b + 20.0 * c + k * a * b - 25.0 * b * c,
          corners: const <String>['Cement', 'Slag', 'Fly ash'],
          scheme: BuiHeatmapScheme.greens,
        );
      },
    ),
    BuiChartExample(
      index: 6,
      id: 'ridge',
      title: 'A ridge',
      description: 'Highest where A equals B.',
      codeSnippet:
          'BuiTernaryContour(field: (a, b, _) => exp(-(a - b)² * 30), scheme: BuiHeatmapScheme.inferno, levels: 5)',
      builder: (_, {int seed = 0}) {
        final w = seed == 0
            ? 30.0
            : 22.0 + BuiSeededRng(seed).nextDouble() * 16.0;
        return BuiTernaryContour(
          field: (double a, double b, double _) =>
              math.exp(-(a - b) * (a - b) * w),
          scheme: BuiHeatmapScheme.inferno,
          levels: 5,
        );
      },
    ),
    BuiChartExample(
      index: 7,
      id: 'two_peaks',
      title: 'Two peaks',
      description: 'Two optima.',
      codeSnippet:
          'BuiTernaryContour(field: bimodalField, scheme: BuiHeatmapScheme.cividis)',
      builder: (_, {int seed = 0}) {
        final d = seed == 0
            ? 0.0
            : (BuiSeededRng(seed).nextDouble() - 0.5) * 0.08;
        return BuiTernaryContour(
          field: (double a, double b, double c) =>
              math.exp(
                -((a - (0.7 + d)) * (a - (0.7 + d)) + (c - 0.1) * (c - 0.1)) *
                    25.0,
              ) +
              math.exp(
                -((b - (0.6 - d)) * (b - (0.6 - d)) + (c - 0.3) * (c - 0.3)) *
                    25.0,
              ),
          scheme: BuiHeatmapScheme.cividis,
        );
      },
    ),
    BuiChartExample(
      index: 8,
      id: 'coarse',
      title: 'Coarse',
      description: 'Eight steps and three levels.',
      codeSnippet:
          'BuiTernaryContour(field: (a, b, c) => a * b * c, resolution: 8, mesh: true, levels: 3, scheme: BuiHeatmapScheme.oranges)',
      builder: (_, {int seed = 0}) => BuiTernaryContour(
        field: (double a, double b, double c) =>
            a * b * c * (seed == 0 ? 1.0 : 1.0 + 0.2 * a),
        resolution: 8,
        mesh: true,
        levels: 3,
        scheme: BuiHeatmapScheme.oranges,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'melting',
      title: 'Melting temperature',
      description: 'A liquidus-like surface.',
      codeSnippet:
          'BuiTernaryContour(field: liquidus, corners: ["Fo", "An", "Di"], scheme: BuiHeatmapScheme.ylOrRd)',
      builder: (_, {int seed = 0}) {
        final eut = seed == 0
            ? 600.0
            : 520.0 + BuiSeededRng(seed).nextDouble() * 160.0;
        return BuiTernaryContour(
          field: (double a, double b, double c) =>
              1400.0 * a +
              1100.0 * b +
              900.0 * c -
              eut * a * b -
              400.0 * b * c -
              300.0 * a * c,
          corners: const <String>['Fo', 'An', 'Di'],
          scheme: BuiHeatmapScheme.ylOrRd,
        );
      },
    ),
  ];

  static List<BuiChartExample> piper() => <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'aquifers',
      title: 'Three aquifers',
      description:
          'Cations bottom left, anions bottom right and both projected into the diamond; hover a point for its ion shares.',
      codeSnippet:
          'BuiPiper(data: BuiDataset.list(basin), calcium: (w) => w.ca, magnesium: (w) => w.mg, sodium: (w) => w.na, bicarbonate: (w) => w.hco3, sulfate: (w) => w.so4, chloride: (w) => w.cl, group: (w) => w.aquifer)',
      defaultHeight: 360.0,
      builder: (_, {int seed = 0}) => BuiPiper<_WaterSample>(
        data: BuiDataset<_WaterSample>.list(_basinWaters(seed)),
        calcium: (_WaterSample w) => w.ca,
        magnesium: (_WaterSample w) => w.mg,
        sodium: (_WaterSample w) => w.na,
        bicarbonate: (_WaterSample w) => w.hco3,
        sulfate: (_WaterSample w) => w.so4,
        chloride: (_WaterSample w) => w.cl,
        name: (_WaterSample w) => w.site,
        group: (_WaterSample w) => w.aquifer,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'single',
      title: 'One well field',
      description: 'A single group.',
      codeSnippet:
          'BuiPiper(data: BuiDataset.list(wells), calcium: (w) => w.ca, magnesium: (w) => w.mg, sodium: (w) => w.na, bicarbonate: (w) => w.hco3, sulfate: (w) => w.so4, chloride: (w) => w.cl)',
      defaultHeight: 360.0,
      builder: (_, {int seed = 0}) => BuiPiper<_WaterSample>(
        data: BuiDataset<_WaterSample>.list(
          _waterCluster(
            'Well',
            const <double>[3.0, 1.0, 2.0, 4.0, 1.0, 1.0],
            20,
            4,
            seed,
          ),
        ),
        calcium: (_WaterSample w) => w.ca,
        magnesium: (_WaterSample w) => w.mg,
        sodium: (_WaterSample w) => w.na,
        bicarbonate: (_WaterSample w) => w.hco3,
        sulfate: (_WaterSample w) => w.so4,
        chloride: (_WaterSample w) => w.cl,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'seawater_mixing',
      title: 'Seawater intrusion',
      description:
          'Fresh water turning into seawater moves across every panel.',
      codeSnippet:
          'BuiPiper(data: BuiDataset.list(mixingLine), calcium: (w) => w.ca, ..., pointSize: 7)',
      defaultHeight: 360.0,
      builder: (_, {int seed = 0}) {
        const fresh = <double>[4.5, 1.2, 0.6, 5.2, 0.6, 0.5];
        const sea = <double>[10.0, 53.0, 470.0, 2.3, 56.0, 545.0];
        final rng = BuiSeededRng(seed ^ 0x7722);
        final samples = List<_WaterSample>.generate(11, (int step) {
          final t = step / 10.0;
          final f = t * t * (seed == 0 ? 0.1 : 0.08 + rng.nextDouble() * 0.04);
          double mix(int k) => fresh[k] + (sea[k] - fresh[k]) * f;
          return _WaterSample(
            site: '${step * 10}% sea',
            aquifer: 'Mix',
            ca: mix(0),
            mg: mix(1),
            na: mix(2),
            hco3: mix(3),
            so4: mix(4),
            cl: mix(5),
          );
        });
        return BuiPiper<_WaterSample>(
          data: BuiDataset<_WaterSample>.list(samples),
          calcium: (_WaterSample w) => w.ca,
          magnesium: (_WaterSample w) => w.mg,
          sodium: (_WaterSample w) => w.na,
          bicarbonate: (_WaterSample w) => w.hco3,
          sulfate: (_WaterSample w) => w.so4,
          chloride: (_WaterSample w) => w.cl,
          name: (_WaterSample w) => w.site,
          pointSize: 7.0,
        );
      },
    ),
    BuiChartExample(
      index: 3,
      id: 'legend_right',
      title: 'Legend on the right',
      description: 'Click an aquifer to hide it.',
      codeSnippet:
          'BuiPiper(data: BuiDataset.list(basin), ..., group: (w) => w.aquifer, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))',
      defaultHeight: 360.0,
      builder: (_, {int seed = 0}) => BuiPiper<_WaterSample>(
        data: BuiDataset<_WaterSample>.list(_basinWaters(seed)),
        calcium: (_WaterSample w) => w.ca,
        magnesium: (_WaterSample w) => w.mg,
        sodium: (_WaterSample w) => w.na,
        bicarbonate: (_WaterSample w) => w.hco3,
        sulfate: (_WaterSample w) => w.so4,
        chloride: (_WaterSample w) => w.cl,
        group: (_WaterSample w) => w.aquifer,
        legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'small_points',
      title: 'Small points',
      description: 'point_size 3.',
      codeSnippet:
          'BuiPiper(data: BuiDataset.list(basin), ..., group: (w) => w.aquifer, pointSize: 3)',
      defaultHeight: 360.0,
      builder: (_, {int seed = 0}) => BuiPiper<_WaterSample>(
        data: BuiDataset<_WaterSample>.list(_basinWaters(seed)),
        calcium: (_WaterSample w) => w.ca,
        magnesium: (_WaterSample w) => w.mg,
        sodium: (_WaterSample w) => w.na,
        bicarbonate: (_WaterSample w) => w.hco3,
        sulfate: (_WaterSample w) => w.so4,
        chloride: (_WaterSample w) => w.cl,
        group: (_WaterSample w) => w.aquifer,
        pointSize: 3.0,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'magnesium_rich',
      title: 'Dolomite water',
      description: 'Magnesium-rich bicarbonate water.',
      codeSnippet:
          'BuiPiper(data: BuiDataset.list(dolomite), calcium: (w) => w.ca, ...)',
      defaultHeight: 360.0,
      builder: (_, {int seed = 0}) => BuiPiper<_WaterSample>(
        data: BuiDataset<_WaterSample>.list(
          _waterCluster(
            'Dolomite',
            const <double>[2.2, 3.6, 0.5, 5.5, 0.5, 0.4],
            18,
            5,
            seed,
          ),
        ),
        calcium: (_WaterSample w) => w.ca,
        magnesium: (_WaterSample w) => w.mg,
        sodium: (_WaterSample w) => w.na,
        bicarbonate: (_WaterSample w) => w.hco3,
        sulfate: (_WaterSample w) => w.so4,
        chloride: (_WaterSample w) => w.cl,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'brines',
      title: 'Brines',
      description: 'Sodium chloride waters at the right of the diamond.',
      codeSnippet:
          'BuiPiper(data: BuiDataset.list(brines), calcium: (w) => w.ca, ...)',
      defaultHeight: 360.0,
      builder: (_, {int seed = 0}) => BuiPiper<_WaterSample>(
        data: BuiDataset<_WaterSample>.list(
          _waterCluster(
            'Brine',
            const <double>[20.0, 8.0, 120.0, 1.0, 10.0, 150.0],
            16,
            6,
            seed,
          ),
        ),
        calcium: (_WaterSample w) => w.ca,
        magnesium: (_WaterSample w) => w.mg,
        sodium: (_WaterSample w) => w.na,
        bicarbonate: (_WaterSample w) => w.hco3,
        sulfate: (_WaterSample w) => w.so4,
        chloride: (_WaterSample w) => w.cl,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'seasons',
      title: 'Wet and dry seasons',
      description: 'The same wells in two seasons.',
      codeSnippet:
          'BuiPiper(data: BuiDataset.list(seasonalWells), ..., group: (w) => w.aquifer)',
      defaultHeight: 360.0,
      builder: (_, {int seed = 0}) => BuiPiper<_WaterSample>(
        data: BuiDataset<_WaterSample>.list(<_WaterSample>[
          ..._waterCluster(
            'Wet season',
            const <double>[3.5, 1.0, 1.0, 4.0, 0.8, 0.7],
            12,
            7,
            seed,
          ),
          ..._waterCluster(
            'Dry season',
            const <double>[4.5, 1.6, 2.4, 4.8, 1.8, 2.2],
            12,
            8,
            seed,
          ),
        ]),
        calcium: (_WaterSample w) => w.ca,
        magnesium: (_WaterSample w) => w.mg,
        sodium: (_WaterSample w) => w.na,
        bicarbonate: (_WaterSample w) => w.hco3,
        sulfate: (_WaterSample w) => w.so4,
        chloride: (_WaterSample w) => w.cl,
        group: (_WaterSample w) => w.aquifer,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'few',
      title: 'Three samples',
      description: 'One of each water type.',
      codeSnippet:
          'BuiPiper(data: BuiDataset.list(threeTypes), ..., pointSize: 8)',
      defaultHeight: 360.0,
      builder: (_, {int seed = 0}) {
        final j = seed == 0
            ? 1.0
            : 0.85 + BuiSeededRng(seed).nextDouble() * 0.3;
        return BuiPiper<_WaterSample>(
          data: BuiDataset<_WaterSample>.list(<_WaterSample>[
            _WaterSample(
              site: 'Spring A',
              aquifer: 'A',
              ca: 5.0 * j,
              mg: 1.0,
              na: 0.5,
              hco3: 5.5 * j,
              so4: 0.6,
              cl: 0.4,
            ),
            _WaterSample(
              site: 'Well B',
              aquifer: 'B',
              ca: 1.0,
              mg: 0.8,
              na: 8.0 * j,
              hco3: 2.0,
              so4: 1.0,
              cl: 7.0 * j,
            ),
            _WaterSample(
              site: 'Mine C',
              aquifer: 'C',
              ca: 7.0 * j,
              mg: 2.0,
              na: 1.0,
              hco3: 1.5,
              so4: 8.0 * j,
              cl: 0.5,
            ),
          ]),
          calcium: (_WaterSample w) => w.ca,
          magnesium: (_WaterSample w) => w.mg,
          sodium: (_WaterSample w) => w.na,
          bicarbonate: (_WaterSample w) => w.hco3,
          sulfate: (_WaterSample w) => w.so4,
          chloride: (_WaterSample w) => w.cl,
          name: (_WaterSample w) => w.site,
          group: (_WaterSample w) => w.aquifer,
          pointSize: 8.0,
        );
      },
    ),
    BuiChartExample(
      index: 9,
      id: 'compact',
      title: 'Compact',
      description: 'A smaller diagram without a legend.',
      codeSnippet:
          'BuiPiper(data: BuiDataset.list(basin), ..., legend: BuiLegendConfig.hidden())',
      builder: (_, {int seed = 0}) => BuiPiper<_WaterSample>(
        data: BuiDataset<_WaterSample>.list(_basinWaters(seed)),
        calcium: (_WaterSample w) => w.ca,
        magnesium: (_WaterSample w) => w.mg,
        sodium: (_WaterSample w) => w.na,
        bicarbonate: (_WaterSample w) => w.hco3,
        sulfate: (_WaterSample w) => w.so4,
        chloride: (_WaterSample w) => w.cl,
        group: (_WaterSample w) => w.aquifer,
        legend: const BuiLegendConfig.hidden(),
      ),
    ),
  ];

  static List<BuiChartExample> _buildSoundingExamples({
    required bool isTephigram,
  }) {
    final tag = isTephigram ? 'BuiTephigram' : 'BuiStuve';

    Widget makeChart({
      required List<_SoundingSample> rows,
      bool includeDew = true,
      (double, double) pressureRange = const (1050.0, 100.0),
      (double, double)? temperatureRange,
      bool adiabats = true,
      bool moist = true,
      bool mixing = true,
    }) {
      final data = BuiDataset<_SoundingSample>.list(rows);
      final dewFn = includeDew ? ((_SoundingSample l) => l.dewpoint) : null;
      if (isTephigram) {
        return BuiTephigram<_SoundingSample>(
          data: data,
          pressure: (_SoundingSample l) => l.pressure,
          temperature: (_SoundingSample l) => l.temperature,
          dewpoint: dewFn,
          pressureRange: pressureRange,
          temperatureRange: temperatureRange ?? const (-40.0, 40.0),
          adiabats: adiabats,
          moist: moist,
          mixing: mixing,
        );
      }
      return BuiStuve<_SoundingSample>(
        data: data,
        pressure: (_SoundingSample l) => l.pressure,
        temperature: (_SoundingSample l) => l.temperature,
        dewpoint: dewFn,
        pressureRange: pressureRange,
        temperatureRange: temperatureRange ?? const (-80.0, 40.0),
        adiabats: adiabats,
        moist: moist,
        mixing: mixing,
      );
    }

    return <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'midlatitude',
        title: 'Mid-latitude',
        description:
            'Temperature in red and dew point in green over isobars, isotherms, dry and moist adiabats and mixing-ratio lines. Hover a level.',
        codeSnippet:
            '$tag(data: BuiDataset.list(sounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)',
        defaultHeight: 340.0,
        builder: (_, {int seed = 0}) => makeChart(
          rows: _syntheticSounding(
            surfaceC: 18.0,
            lapseCPerKm: 6.5,
            dryness: 3.0,
            baseSeed: 1,
            userSeed: seed,
          ),
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'tropical',
        title: 'Tropical',
        description: 'A warm, humid column.',
        codeSnippet:
            '$tag(data: BuiDataset.list(tropicalSounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)',
        defaultHeight: 340.0,
        builder: (_, {int seed = 0}) => makeChart(
          rows: _syntheticSounding(
            surfaceC: 30.0,
            lapseCPerKm: 5.8,
            dryness: 1.0,
            baseSeed: 2,
            userSeed: seed,
          ),
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'inversion',
        title: 'Low inversion',
        description: 'Warming up to 850 hPa traps the boundary layer.',
        codeSnippet:
            '$tag(data: BuiDataset.list(inversionSounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)',
        defaultHeight: 340.0,
        builder: (_, {int seed = 0}) => makeChart(
          rows: _syntheticSounding(
            surfaceC: 8.0,
            lapseCPerKm: 6.5,
            dryness: 4.0,
            inversion: const (850.0, 9.0),
            baseSeed: 3,
            userSeed: seed,
          ),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'desert',
        title: 'Desert',
        description: 'A hot surface with a dry, steep lapse rate.',
        codeSnippet:
            '$tag(data: BuiDataset.list(desertSounding), ..., temperatureRange: (-50, 50))',
        defaultHeight: 340.0,
        builder: (_, {int seed = 0}) => makeChart(
          rows: _syntheticSounding(
            surfaceC: 38.0,
            lapseCPerKm: 9.0,
            dryness: 25.0,
            baseSeed: 4,
            userSeed: seed,
          ),
          temperatureRange: const (-50.0, 50.0),
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'temperature_only',
        title: 'No dew point',
        description: 'Only the temperature line.',
        codeSnippet:
            '$tag(data: BuiDataset.list(sounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature)',
        defaultHeight: 340.0,
        builder: (_, {int seed = 0}) => makeChart(
          rows: _syntheticSounding(
            surfaceC: 15.0,
            lapseCPerKm: 6.5,
            dryness: 3.0,
            baseSeed: 5,
            userSeed: seed,
          ),
          includeDew: false,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'lower_air',
        title: 'Lower troposphere',
        description: 'pressure_range 1050–500 hPa.',
        codeSnippet:
            '$tag(data: BuiDataset.list(sounding), ..., pressureRange: (1050, 500), temperatureRange: (-20, 35))',
        defaultHeight: 340.0,
        builder: (_, {int seed = 0}) => makeChart(
          rows: _syntheticSounding(
            surfaceC: 20.0,
            lapseCPerKm: 7.5,
            dryness: 2.0,
            baseSeed: 6,
            userSeed: seed,
          ),
          pressureRange: const (1050.0, 500.0),
          temperatureRange: const (-20.0, 35.0),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'bare',
        title: 'Grid only',
        description: 'Adiabats and mixing-ratio lines turned off.',
        codeSnippet:
            '$tag(data: BuiDataset.list(sounding), ..., adiabats: false, moist: false, mixing: false)',
        defaultHeight: 340.0,
        builder: (_, {int seed = 0}) => makeChart(
          rows: _syntheticSounding(
            surfaceC: 18.0,
            lapseCPerKm: 6.5,
            dryness: 3.0,
            baseSeed: 7,
            userSeed: seed,
          ),
          adiabats: false,
          moist: false,
          mixing: false,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'dry_lines_only',
        title: 'Dry adiabats only',
        description: 'Moist adiabats and mixing ratio off.',
        codeSnippet:
            '$tag(data: BuiDataset.list(sounding), ..., moist: false, mixing: false)',
        defaultHeight: 340.0,
        builder: (_, {int seed = 0}) => makeChart(
          rows: _syntheticSounding(
            surfaceC: 25.0,
            lapseCPerKm: 9.8,
            dryness: 15.0,
            baseSeed: 8,
            userSeed: seed,
          ),
          moist: false,
          mixing: false,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'winter',
        title: 'Winter',
        description: 'A cold column with an inversion.',
        codeSnippet:
            '$tag(data: BuiDataset.list(winterSounding), ..., temperatureRange: (-60, 20))',
        defaultHeight: 340.0,
        builder: (_, {int seed = 0}) => makeChart(
          rows: _syntheticSounding(
            surfaceC: -12.0,
            lapseCPerKm: 5.0,
            dryness: 2.0,
            inversion: const (900.0, 6.0),
            baseSeed: 9,
            userSeed: seed,
          ),
          temperatureRange: const (-60.0, 20.0),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'saturated',
        title: 'Saturated',
        description: 'Dew point close to temperature all the way up.',
        codeSnippet:
            '$tag(data: BuiDataset.list(saturatedSounding), pressure: (l) => l.pressure, temperature: (l) => l.temperature, dewpoint: (l) => l.dewpoint)',
        builder: (_, {int seed = 0}) => makeChart(
          rows: _syntheticSounding(
            surfaceC: 22.0,
            lapseCPerKm: 5.5,
            dryness: 0.3,
            baseSeed: 10,
            userSeed: seed,
          ),
        ),
      ),
    ];
  }

  static List<BuiChartExample> stuve() =>
      _buildSoundingExamples(isTephigram: false);

  static List<BuiChartExample> tephigram() =>
      _buildSoundingExamples(isTephigram: true);

  static List<BuiChartExample> choropleth() {
    List<_RegionStat> continentStats(int seed) {
      const base = <(String, double)>[
        ('North America', 600.0),
        ('South America', 430.0),
        ('Europe', 745.0),
        ('Africa', 1400.0),
        ('Asia', 4700.0),
        ('Oceania', 45.0),
      ];
      if (seed == 0) {
        return <_RegionStat>[for (final e in base) _RegionStat(e.$1, e.$2)];
      }
      final rng = BuiSeededRng(seed ^ 0x8099);
      return <_RegionStat>[
        for (final e in base)
          _RegionStat(
            e.$1,
            (e.$2 * (0.8 + rng.nextDouble() * 0.4)).roundToDouble(),
          ),
      ];
    }

    return <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'states',
        title: 'US tile map',
        description: 'One square per state coloured by value; hover a state.',
        codeSnippet:
            'BuiChoropleth(data: BuiDataset.list(stats), regions: BuiDataset.list(BuiChoroplethMaps.usStateTiles()), name: (s) => s.region, value: (s) => s.value, projection: BuiChoroplethProjection.plane)',
        builder: (_, {int seed = 0}) => BuiChoropleth<_RegionStat>(
          data: BuiDataset<_RegionStat>.list(_usStateValues(1, 100.0, seed)),
          regions: BuiDataset<BuiChoroplethRegion>.list(
            BuiChoroplethMaps.usStateTiles(),
          ),
          name: (_RegionStat s) => s.region,
          value: (_RegionStat s) => s.value,
          projection: BuiChoroplethProjection.plane,
          showTileLabels: true,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'missing',
        title: 'Missing data',
        description: 'Regions without a value are grey.',
        codeSnippet:
            'BuiChoropleth(data: BuiDataset.list(halfStates), regions: BuiDataset.list(BuiChoroplethMaps.usStateTiles()), ..., scheme: BuiHeatmapScheme.purples)',
        builder: (_, {int seed = 0}) {
          final all = _usStateValues(2, 100.0, seed);
          final half = <_RegionStat>[
            for (var i = 0; i < all.length; i += 2) all[i],
          ];
          return BuiChoropleth<_RegionStat>(
            data: BuiDataset<_RegionStat>.list(half),
            regions: BuiDataset<BuiChoroplethRegion>.list(
              BuiChoroplethMaps.usStateTiles(),
            ),
            name: (_RegionStat s) => s.region,
            value: (_RegionStat s) => s.value,
            projection: BuiChoroplethProjection.plane,
            scheme: BuiHeatmapScheme.purples,
            showTileLabels: true,
          );
        },
      ),
      BuiChartExample(
        index: 2,
        id: 'diverging',
        title: 'Diverging scale',
        description: 'A fixed −10 to 10 range on a red–blue scheme.',
        codeSnippet:
            'BuiChoropleth(data: BuiDataset.list(deltas), regions: regions, ..., scheme: BuiHeatmapScheme.rdBu, range: (-10, 10))',
        builder: (_, {int seed = 0}) => BuiChoropleth<_RegionStat>(
          data: BuiDataset<_RegionStat>.list(<_RegionStat>[
            for (final s in _usStateValues(3, 20.0, seed))
              _RegionStat(s.region, s.value - 10.0),
          ]),
          regions: BuiDataset<BuiChoroplethRegion>.list(
            BuiChoroplethMaps.usStateTiles(),
          ),
          name: (_RegionStat s) => s.region,
          value: (_RegionStat s) => s.value,
          projection: BuiChoroplethProjection.plane,
          scheme: BuiHeatmapScheme.rdBu,
          range: const (-10.0, 10.0),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'hex_districts',
        title: 'Hexagon districts',
        description: 'Any polygons work; these are hexagons.',
        codeSnippet:
            'BuiChoropleth(data: BuiDataset.list(districts), regions: BuiDataset.list(BuiChoroplethMaps.hexDistricts(8, 6)), ..., scheme: BuiHeatmapScheme.viridis, decimals: 1)',
        builder: (_, {int seed = 0}) => BuiChoropleth<_RegionStat>(
          data: BuiDataset<_RegionStat>.list(_hexDistrictValues(48, 4, seed)),
          regions: BuiDataset<BuiChoroplethRegion>.list(
            BuiChoroplethMaps.hexDistricts(8, 6),
          ),
          name: (_RegionStat s) => s.region,
          value: (_RegionStat s) => s.value,
          projection: BuiChoroplethProjection.plane,
          scheme: BuiHeatmapScheme.viridis,
          decimals: 1,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'island_map',
        title: 'Island provinces',
        description: 'Irregular polygons for coast and upland provinces.',
        codeSnippet:
            'BuiChoropleth(data: BuiDataset.list(provinces), regions: BuiDataset.list(BuiChoroplethMaps.islandProvinces()), ..., scheme: BuiHeatmapScheme.ylGnBu)',
        builder: (_, {int seed = 0}) => BuiChoropleth<_RegionStat>(
          data: BuiDataset<_RegionStat>.list(_islandProvinceValues(5, seed)),
          regions: BuiDataset<BuiChoroplethRegion>.list(
            BuiChoroplethMaps.islandProvinces(),
          ),
          name: (_RegionStat s) => s.region,
          value: (_RegionStat s) => s.value,
          projection: BuiChoroplethProjection.plane,
          scheme: BuiHeatmapScheme.ylGnBu,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'world_equirectangular',
        title: 'Continents',
        description: 'Longitude and latitude, plotted as they are.',
        codeSnippet:
            'BuiChoropleth(data: BuiDataset.list(continents), regions: BuiDataset.list(BuiChoroplethMaps.worldContinents()), ..., scheme: BuiHeatmapScheme.oranges)',
        builder: (_, {int seed = 0}) => BuiChoropleth<_RegionStat>(
          data: BuiDataset<_RegionStat>.list(continentStats(seed)),
          regions: BuiDataset<BuiChoroplethRegion>.list(
            BuiChoroplethMaps.worldContinents(),
          ),
          name: (_RegionStat s) => s.region,
          value: (_RegionStat s) => s.value,
          scheme: BuiHeatmapScheme.oranges,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'world_mercator',
        title: 'Mercator',
        description: 'The same blocks; high latitudes stretch.',
        codeSnippet:
            'BuiChoropleth(data: BuiDataset.list(continents), regions: BuiDataset.list(BuiChoroplethMaps.worldContinents()), ..., projection: BuiChoroplethProjection.mercator)',
        builder: (_, {int seed = 0}) => BuiChoropleth<_RegionStat>(
          data: BuiDataset<_RegionStat>.list(continentStats(seed)),
          regions: BuiDataset<BuiChoroplethRegion>.list(
            BuiChoroplethMaps.worldContinents(),
          ),
          name: (_RegionStat s) => s.region,
          value: (_RegionStat s) => s.value,
          projection: BuiChoroplethProjection.mercator,
          scheme: BuiHeatmapScheme.oranges,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'no_bar',
        title: 'No scale bar',
        description: 'scale_bar false.',
        codeSnippet:
            'BuiChoropleth(data: BuiDataset.list(stats), regions: regions, ..., scaleBar: false, scheme: BuiHeatmapScheme.greens)',
        builder: (_, {int seed = 0}) => BuiChoropleth<_RegionStat>(
          data: BuiDataset<_RegionStat>.list(_usStateValues(6, 100.0, seed)),
          regions: BuiDataset<BuiChoroplethRegion>.list(
            BuiChoroplethMaps.usStateTiles(),
          ),
          name: (_RegionStat s) => s.region,
          value: (_RegionStat s) => s.value,
          projection: BuiChoroplethProjection.plane,
          scaleBar: false,
          scheme: BuiHeatmapScheme.greens,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'fixed_range',
        title: 'Fixed range',
        description: 'range 0–100 keeps colours comparable between maps.',
        codeSnippet:
            'BuiChoropleth(data: BuiDataset.list(districts), regions: BuiDataset.list(BuiChoroplethMaps.hexDistricts(10, 5)), ..., range: (0, 100), scheme: BuiHeatmapScheme.magma)',
        builder: (_, {int seed = 0}) => BuiChoropleth<_RegionStat>(
          data: BuiDataset<_RegionStat>.list(_hexDistrictValues(50, 7, seed)),
          regions: BuiDataset<BuiChoroplethRegion>.list(
            BuiChoroplethMaps.hexDistricts(10, 5),
          ),
          name: (_RegionStat s) => s.region,
          value: (_RegionStat s) => s.value,
          projection: BuiChoroplethProjection.plane,
          range: const (0.0, 100.0),
          scheme: BuiHeatmapScheme.magma,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'turnout',
        title: 'Turnout',
        description: 'Whole-number percentages.',
        codeSnippet:
            'BuiChoropleth(data: BuiDataset.list(turnout), regions: BuiDataset.list(BuiChoroplethMaps.islandProvinces()), ..., scheme: BuiHeatmapScheme.cividis, decimals: 0)',
        builder: (_, {int seed = 0}) => BuiChoropleth<_RegionStat>(
          data: BuiDataset<_RegionStat>.list(<_RegionStat>[
            for (final s in _islandProvinceValues(8, seed))
              _RegionStat(s.region, 40.0 + (s.value % 50.0)),
          ]),
          regions: BuiDataset<BuiChoroplethRegion>.list(
            BuiChoroplethMaps.islandProvinces(),
          ),
          name: (_RegionStat s) => s.region,
          value: (_RegionStat s) => s.value,
          projection: BuiChoroplethProjection.plane,
          scheme: BuiHeatmapScheme.cividis,
          decimals: 0,
        ),
      ),
    ];
  }
}
