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
import 'circular_diagrams_charts.dart';
import 'diagrams_polar_sets_docs.dart';
import 'polar_parallel_charts.dart';
import 'sequence_logo_chart.dart';
import 'sets_charts.dart';
import 'waffle_wordcloud_charts.dart';

const String _kDiagramBlurb =
    'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.';
const String _kFlowBlurb =
    'Plans, flows, funnels, trees, clusters and multi-measure profiles.';
const String _kScienceBlurb =
    'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.';

// ---------------------------------------------------------------------------
// Deterministic synthetic data helpers matching upstream gallery examples
// ---------------------------------------------------------------------------

double _jitter(
  BuiSeededRng rng,
  int seed,
  double value, [
  double spread = 0.22,
]) {
  if (seed == 0 || !value.isFinite || value <= 0.0) return value;
  final factor = 1.0 + (rng.nextDouble() * 2.0 - 1.0) * spread;
  return math.max(0.5, (value * factor * 10.0).roundToDouble() / 10.0);
}

List<(String, double)> _jitterMembers(
  List<(String, double)> base,
  int seed, [
  int salt = 0,
]) {
  if (seed == 0) return base;
  final rng = BuiSeededRng(seed * 97 + salt);
  return <(String, double)>[
    for (final m in base)
      (m.$1, math.max(1.0, (m.$2 * rng.nextRange(0.75, 1.28)).roundToDouble())),
  ];
}

double _galleryNoise(int key, int seed) {
  final rng = BuiSeededRng(seed * 7919 + key * 131 + 17);
  return rng.nextDouble();
}

// --- Venn & UpSet datasets ---

const List<(String, double)> _kGenresBase = <(String, double)>[
  ('Drama', 520),
  ('Comedy', 410),
  ('Action', 260),
  ('Drama&Romance', 180),
  ('Comedy&Romance', 150),
  ('Action&Thriller', 140),
  ('Drama&Thriller', 90),
  ('Action&Comedy', 70),
  ('Horror', 120),
  ('Horror&Thriller', 60),
  ('Drama&Comedy&Romance', 40),
  ('Action&Drama&Thriller', 30),
];

// --- WarpedWaffle datasets ---

const List<(String, double)> _kEnergyMix = <(String, double)>[
  ('Solar', 31),
  ('Wind', 24),
  ('Hydro', 17),
  ('Gas', 19),
  ('Coal', 9),
];

// --- WordCloud datasets ---

class _TermRow {
  const _TermRow(this.word, this.weight, this.topic);
  final String word;
  final double weight;
  final String topic;
}

const List<_TermRow> _kRustTermsBase = <_TermRow>[
  _TermRow('rust', 120, 'Language'),
  _TermRow('ownership', 80, 'Language'),
  _TermRow('borrow', 74, 'Language'),
  _TermRow('lifetime', 60, 'Language'),
  _TermRow('trait', 66, 'Language'),
  _TermRow('async', 58, 'Runtime'),
  _TermRow('tokio', 44, 'Runtime'),
  _TermRow('future', 40, 'Runtime'),
  _TermRow('cargo', 70, 'Tooling'),
  _TermRow('clippy', 38, 'Tooling'),
  _TermRow('rustfmt', 30, 'Tooling'),
  _TermRow('crate', 52, 'Tooling'),
  _TermRow('unsafe', 34, 'Language'),
  _TermRow('macro', 46, 'Language'),
  _TermRow('generic', 42, 'Language'),
  _TermRow('closure', 36, 'Language'),
  _TermRow('iterator', 48, 'Language'),
  _TermRow('enum', 39, 'Language'),
  _TermRow('match', 33, 'Language'),
  _TermRow('serde', 41, 'Ecosystem'),
  _TermRow('gpui', 37, 'Ecosystem'),
  _TermRow('wasm', 29, 'Ecosystem'),
  _TermRow('embedded', 25, 'Ecosystem'),
  _TermRow('rayon', 22, 'Runtime'),
  _TermRow('channel', 21, 'Runtime'),
  _TermRow('mutex', 20, 'Runtime'),
  _TermRow('arc', 18, 'Runtime'),
  _TermRow('test', 26, 'Tooling'),
  _TermRow('bench', 15, 'Tooling'),
  _TermRow('doc', 17, 'Tooling'),
];

List<_TermRow> _rustTerms(int seed, [int salt = 0]) {
  if (seed == 0) return _kRustTermsBase;
  final rng = BuiSeededRng(seed * 61 + salt);
  return <_TermRow>[
    for (final t in _kRustTermsBase)
      _TermRow(t.word, _jitter(rng, seed, t.weight, 0.30), t.topic),
  ];
}

// --- ChordDiagram datasets ---

const List<String> _kChordRegions = <String>[
  'Africa',
  'Americas',
  'Asia',
  'Europe',
  'Oceania',
];

const List<double> _kMigrationMatrix = <double>[
  0.0,
  3.2,
  1.1,
  9.4,
  0.3,
  2.1,
  0.0,
  4.5,
  3.3,
  0.6,
  1.4,
  7.8,
  0.0,
  6.2,
  2.9,
  2.2,
  3.1,
  2.4,
  0.0,
  1.5,
  0.1,
  0.4,
  0.9,
  0.7,
  0.0,
];

List<double> _jitterMatrix(List<double> base, int seed, [int salt = 0]) {
  if (seed == 0) return base;
  final rng = BuiSeededRng(seed * 73 + salt);
  return <double>[
    for (final v in base) v <= 0.0 ? 0.0 : _jitter(rng, seed, v, 0.28),
  ];
}

List<double> _randomMatrix(int count, int tableSeed, int userSeed) {
  final rng = BuiSeededRng(tableSeed * 1009 + userSeed * 9173 + 5);
  return <double>[
    for (var cell = 0; cell < count * count; cell++)
      (cell % (count + 1) == 0)
          ? 0.0
          : (rng.nextDouble() * 10.0).roundToDouble(),
  ];
}

// --- Circos datasets ---

List<(String, double)> _chromosomes(int count) => <(String, double)>[
  for (var i = 0; i < count; i++)
    ('chr${i + 1}', math.max(50.0, 250.0 - i * 14.0)),
];

List<BuiCircosLink> _circosLinks({
  required int count,
  required int segmentCount,
  required int baseSeed,
  required int userSeed,
  required double width,
}) {
  final rng = BuiSeededRng(baseSeed * 1337 + userSeed * 4999 + 11);
  return <BuiCircosLink>[
    for (var i = 0; i < count; i++)
      () {
        final src = rng.nextInt(segmentCount);
        final dst = rng.nextInt(segmentCount);
        final from = rng.nextDouble() * 40.0;
        final to = rng.nextDouble() * 40.0;
        return BuiCircosLink(
          source: src,
          from: (from, from + width),
          target: dst,
          to: (to, to + width),
          weight: 1.0 + rng.nextDouble() * 9.0,
        );
      }(),
  ];
}

List<BuiCircosBin> _circosTrack(
  List<(String, double)> segments,
  int binsPerSeg,
  int baseSeed,
  int userSeed,
) {
  final rng = BuiSeededRng(baseSeed * 733 + userSeed * 3571 + 29);
  final out = <BuiCircosBin>[];
  for (var seg = 0; seg < segments.length; seg++) {
    final step = segments[seg].$2 / binsPerSeg;
    for (var b = 0; b < binsPerSeg; b++) {
      out.add(
        BuiCircosBin(
          segment: seg,
          start: b * step,
          end: (b + 1) * step,
          value: rng.nextDouble() * 10.0,
        ),
      );
    }
  }
  return out;
}

// --- ArcDiagram datasets ---

class _EdgeRow {
  const _EdgeRow(this.from, this.to, this.weight);
  final String from;
  final String to;
  final double weight;
}

const List<_EdgeRow> _kLesMisEdges = <_EdgeRow>[
  _EdgeRow('Valjean', 'Javert', 17),
  _EdgeRow('Valjean', 'Cosette', 31),
  _EdgeRow('Valjean', 'Marius', 19),
  _EdgeRow('Valjean', 'Fantine', 9),
  _EdgeRow('Cosette', 'Marius', 21),
  _EdgeRow('Marius', 'Enjolras', 7),
  _EdgeRow('Enjolras', 'Gavroche', 7),
  _EdgeRow('Gavroche', 'Thenardier', 3),
  _EdgeRow('Thenardier', 'Cosette', 4),
  _EdgeRow('Fantine', 'Javert', 5),
  _EdgeRow('Javert', 'Enjolras', 6),
  _EdgeRow('Myriel', 'Valjean', 5),
];

List<_EdgeRow> _jitterEdges(List<_EdgeRow> base, int seed, [int salt = 0]) {
  if (seed == 0) return base;
  final rng = BuiSeededRng(seed * 83 + salt);
  return <_EdgeRow>[
    for (final e in base)
      _EdgeRow(e.from, e.to, _jitter(rng, seed, e.weight, 0.25)),
  ];
}

// --- Sunburst datasets ---

const List<(String, double)> _kRepoDisk = <(String, double)>[
  ('src/charts/trend', 420),
  ('src/charts/xy', 260),
  ('src/charts/heatmap', 310),
  ('src/plot/axis', 120),
  ('src/plot/scale', 90),
  ('src/plot/labels', 70),
  ('docs/guides', 180),
  ('docs/api', 220),
  ('assets/fonts', 640),
  ('assets/icons', 150),
  ('target/debug', 1800),
  ('target/release', 900),
];

// --- Spider, NightingaleRose, ParallelCoordinates datasets ---

class _SeriesVec {
  const _SeriesVec(this.name, this.values, [this.group = '']);
  final String name;
  final List<double> values;
  final String group;
}

const List<String> _kPlayerAxes = <String>[
  'Pace',
  'Shooting',
  'Passing',
  'Dribbling',
  'Defending',
  'Physical',
];

const List<_SeriesVec> _kPlayers = <_SeriesVec>[
  _SeriesVec('Ava', <double>[88, 72, 64, 91, 70, 80]),
  _SeriesVec('Ben', <double>[65, 90, 85, 60, 78, 70]),
  _SeriesVec('Cleo', <double>[75, 68, 92, 74, 88, 66]),
];

const List<String> _kPhoneAxes = <String>[
  'Camera',
  'Battery',
  'Display',
  'Speed',
  'Value',
];

const List<_SeriesVec> _kPhones = <_SeriesVec>[
  _SeriesVec('Nova', <double>[9, 6, 8, 9, 4]),
  _SeriesVec('Pixel', <double>[8, 7, 7, 7, 7]),
  _SeriesVec('Atlas', <double>[6, 9, 6, 6, 9]),
  _SeriesVec('Lite', <double>[5, 8, 5, 5, 10]),
];

const List<String> _kCityAxes = <String>[
  'Safety',
  'Transit',
  'Cost',
  'Weather',
  'Culture',
];

const List<_SeriesVec> _kCities = <_SeriesVec>[
  _SeriesVec('Lisbon', <double>[7, 6, 7, 9, 8]),
  _SeriesVec('Zurich', <double>[9, 9, 3, 6, 7]),
  _SeriesVec('Bangkok', <double>[5, 6, 9, 5, 8]),
];

List<_SeriesVec> _jitterSeriesVec(
  List<_SeriesVec> base,
  int seed, {
  double? clampMax,
  int salt = 0,
}) {
  if (seed == 0) return base;
  final rng = BuiSeededRng(seed * 107 + salt);
  return <_SeriesVec>[
    for (final s in base)
      _SeriesVec(s.name, <double>[
        for (final v in s.values)
          () {
            final j = _jitter(rng, seed, v, 0.18);
            return clampMax != null ? j.clamp(0.5, clampMax) : j;
          }(),
      ], s.group),
  ];
}

const List<String> _kCrimeaMonths = <String>[
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
  'Jan',
  'Feb',
  'Mar',
];

const List<String> _kCalendarMonths = <String>[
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

const List<_SeriesVec> _kCrimeaDeaths = <_SeriesVec>[
  _SeriesVec('Disease', <double>[
    1.4,
    6.2,
    4.7,
    150,
    328,
    312,
    197,
    340,
    631,
    1023,
    822,
    480,
  ]),
  _SeriesVec('Wounds', <double>[0, 0, 0, 0, 1, 16, 108, 115, 42, 32, 28, 48]),
  _SeriesVec('Other', <double>[
    5,
    9,
    6,
    23,
    30,
    70,
    128,
    106,
    131,
    324,
    361,
    172,
  ]),
];

const List<String> _kIrisAxes = <String>[
  'Sepal length',
  'Sepal width',
  'Petal length',
  'Petal width',
];

List<_SeriesVec> _irisFlowers(int seed) {
  final rng = BuiSeededRng(seed * 313 + 42);
  const species = <(String, List<double>)>[
    ('Setosa', <double>[5.0, 3.4, 1.5, 0.25]),
    ('Versicolor', <double>[5.9, 2.8, 4.3, 1.3]),
    ('Virginica', <double>[6.6, 3.0, 5.6, 2.0]),
  ];
  return <_SeriesVec>[
    for (var idx = 0; idx < 90; idx++)
      () {
        final sp = species[idx % 3];
        return _SeriesVec('${sp.$1} #${idx ~/ 3 + 1}', <double>[
          for (var a = 0; a < 4; a++)
            math.max(0.05, sp.$2[a] + rng.nextNormal() * sp.$2[a] * 0.08),
        ], sp.$1);
      }(),
  ];
}

const List<String> _kCarAxes = <String>[
  'MPG',
  'Horsepower',
  'Weight',
  '0–60 s',
  'Price',
];

const List<_SeriesVec> _kCars = <_SeriesVec>[
  _SeriesVec('Civic', <double>[33, 158, 2900, 8.2, 24], 'Compact'),
  _SeriesVec('Corolla', <double>[34, 169, 2950, 8.6, 23], 'Compact'),
  _SeriesVec('Golf', <double>[30, 147, 3000, 8.4, 25], 'Compact'),
  _SeriesVec('Camry', <double>[32, 203, 3300, 7.6, 28], 'Sedan'),
  _SeriesVec('Accord', <double>[30, 192, 3350, 7.4, 29], 'Sedan'),
  _SeriesVec('Altima', <double>[31, 188, 3250, 7.8, 27], 'Sedan'),
  _SeriesVec('F-150', <double>[20, 325, 4700, 6.8, 38], 'Truck'),
  _SeriesVec('Silverado', <double>[19, 355, 4900, 6.5, 40], 'Truck'),
  _SeriesVec('Tacoma', <double>[22, 278, 4300, 7.3, 33], 'Truck'),
  _SeriesVec('Mustang', <double>[24, 310, 3700, 5.0, 31], 'Sports'),
  _SeriesVec('Corvette', <double>[19, 495, 3650, 3.5, 66], 'Sports'),
  _SeriesVec('911', <double>[22, 379, 3350, 4.0, 106], 'Sports'),
];

// --- RadiationPattern datasets ---

class _LobeRow {
  const _LobeRow({
    required this.angle,
    required this.dipole,
    required this.array,
    required this.omni,
  });

  final double angle;
  final double dipole;
  final double array;
  final double omni;
}

double _toDecibels(double amplitude) =>
    20.0 * (math.log(math.max(1e-4, amplitude.abs())) / math.ln10);

List<_LobeRow> _antennaLobes(int seed) {
  final phaseShift = seed == 0
      ? 0.0
      : BuiSeededRng(seed * 191 + 7).nextRange(-0.35, 0.35);
  return <_LobeRow>[
    for (var step = 0; step <= 180; step++)
      () {
        final angle = step * 2.0;
        final theta = (angle * math.pi / 180.0) + phaseShift;
        final dipoleAmp =
            math.cos(math.pi * 0.5 * math.cos(theta)) /
            math.max(1e-6, math.sin(theta).abs());
        final phase = math.pi * math.cos(theta);
        final arrayAmp =
            math.sin(4.0 * phase * 0.5) /
            math.max(1e-6, (4.0 * math.sin(phase * 0.5)).abs());
        return _LobeRow(
          angle: angle,
          dipole: _toDecibels(dipoleAmp),
          array: _toDecibels(arrayAmp),
          omni: -3.0 + 0.5 * math.cos(theta * 3.0),
        );
      }(),
  ];
}

// --- SequenceLogo datasets ---

List<String> _motifReads({
  required String consensus,
  required int count,
  required double mutationRate,
  required int baseSeed,
  required int userSeed,
}) {
  const dna = <String>['A', 'C', 'G', 'T'];
  final rng = BuiSeededRng(baseSeed * 10007 + userSeed * 6151 + 19);
  return <String>[
    for (var i = 0; i < count; i++)
      <String>[
        for (var p = 0; p < consensus.length; p++)
          rng.nextDouble() < mutationRate ? dna[rng.nextInt(4)] : consensus[p],
      ].join(),
  ];
}

// ---------------------------------------------------------------------------
// Chart Spec Builders (13 charts · 130 examples)
// ---------------------------------------------------------------------------

BuiChartSpec _buildVennSpec() {
  return BuiChartSpec(
    order: 41,
    slug: 'venn',
    name: 'Venn',
    tag: 'Venn',
    dartClassName: 'BuiVenn',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/sets.rs',
    doc: kDiagramsPolarSetsDocs['venn'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'two',
        title: 'Two sets',
        description:
            'Circle areas follow set sizes and the overlap follows the shared count.',
        codeSnippet: '''
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [
    ('Python', 420),
    ('Rust', 180),
    ('Python&Rust', 90),
  ]),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiVenn<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('Python', 420),
                ('Rust', 180),
                ('Python&Rust', 90),
              ],
              seed,
              1,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'three',
        title: 'Three channels',
        description: 'Every region shows its exclusive count.',
        codeSnippet: '''
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [
    ('Email', 300), ('Push', 200), ('SMS', 120),
    ('Email&Push', 80), ('Email&SMS', 40), ('Push&SMS', 30),
    ('Email&Push&SMS', 15),
  ]),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiVenn<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('Email', 300),
                ('Push', 200),
                ('SMS', 120),
                ('Email&Push', 80),
                ('Email&SMS', 40),
                ('Push&SMS', 30),
                ('Email&Push&SMS', 15),
              ],
              seed,
              2,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'disjoint',
        title: 'No overlap',
        description: 'Sets with nothing in common sit apart.',
        codeSnippet: '''
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [('Cats', 120), ('Dogs', 160)]),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiVenn<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[('Cats', 120), ('Dogs', 160)],
              seed,
              3,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'subset',
        title: 'A subset',
        description: 'One set inside another.',
        codeSnippet: '''
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [('Mammals', 400), ('Mammals&Primates', 60)]),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiVenn<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('Mammals', 400),
                ('Mammals&Primates', 60),
              ],
              seed,
              4,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'items',
        title: 'From items',
        description: 'Without value each row counts once.',
        codeSnippet: '''
BuiVenn<String>(
  data: BuiDataset.list(const ['A', 'A', 'A&B', 'B', 'B&C', 'C', 'C', 'A&B&C']),
  sets: (s) => s,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const base = <String>['A', 'A', 'A&B', 'B', 'B&C', 'C', 'C', 'A&B&C'];
          final rows = seed == 0
              ? base
              : <String>[
                  ...base,
                  for (var i = 0; i < 6; i++)
                    BuiSeededRng(seed * 31 + i).pick(base),
                ];
          return BuiVenn<String>(
            data: BuiDataset<String>.list(rows),
            sets: (String s) => s,
          );
        },
      ),
      BuiChartExample(
        index: 5,
        id: 'commas',
        title: 'Comma separator',
        description: 'separator ",".',
        codeSnippet: '''
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [('iOS', 50), ('Android', 70), ('iOS, Android', 25)]),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
  separator: ',',
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiVenn<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('iOS', 50),
                ('Android', 70),
                ('iOS, Android', 25),
              ],
              seed,
              6,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
          separator: ',',
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'solid',
        title: 'Stronger fill',
        description: 'fill_opacity 0.55.',
        codeSnippet: '''
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [('Read', 500), ('Write', 300), ('Read&Write', 220)]),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
  fillOpacity: 0.55,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiVenn<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('Read', 500),
                ('Write', 300),
                ('Read&Write', 220),
              ],
              seed,
              7,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
          fillOpacity: 0.55,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'with_legend',
        title: 'With a legend',
        description: 'Click a set to hide it.',
        codeSnippet: '''
BuiVenn<(String, double)>(
  data: BuiDataset.list(members),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
  legend: const BuiLegendConfig.list(),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiVenn<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('Frontend', 40),
                ('Backend', 55),
                ('DevOps', 20),
                ('Frontend&Backend', 25),
                ('Backend&DevOps', 15),
              ],
              seed,
              8,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
          legend: const BuiLegendConfig.list(),
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'four',
        title: 'Four sets',
        description: 'Placed as close to the overlaps as circles allow.',
        codeSnippet: '''
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [
    ('A', 50), ('B', 40), ('C', 30), ('D', 25),
    ('A&B', 12), ('B&C', 10), ('C&D', 8), ('A&D', 6),
  ]),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiVenn<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('A', 50),
                ('B', 40),
                ('C', 30),
                ('D', 25),
                ('A&B', 12),
                ('B&C', 10),
                ('C&D', 8),
                ('A&D', 6),
              ],
              seed,
              9,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'equal',
        title: 'Equal sets',
        description: 'Two equal circles.',
        codeSnippet: '''
BuiVenn<(String, double)>(
  data: BuiDataset.list(const [('Left', 100), ('Right', 100), ('Left&Right', 50)]),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final size = seed == 0
              ? 100.0
              : (80.0 + BuiSeededRng(seed).nextInt(60));
          final shared = seed == 0
              ? 50.0
              : (20.0 + BuiSeededRng(seed + 1).nextInt(50));
          return BuiVenn<(String, double)>(
            data: BuiDataset<(String, double)>.list(<(String, double)>[
              ('Left', size),
              ('Right', size),
              ('Left&Right', shared),
            ]),
            sets: ((String, double) m) => m.$1,
            value: ((String, double) m) => m.$2,
          );
        },
      ),
    ],
  );
}

BuiChartSpec _buildUpSetSpec() {
  return BuiChartSpec(
    order: 42,
    slug: 'upset',
    name: 'UpSet',
    tag: 'UpSet',
    dartClassName: 'BuiUpSet',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/sets.rs',
    doc: kDiagramsPolarSetsDocs['upset'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'movies',
        title: 'Movie genres',
        description:
            'Bars are exact combinations, the matrix shows which sets, and the left bars are set sizes.',
        codeSnippet: '''
BuiUpSet<(String, double)>(
  data: BuiDataset.list(genres),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiUpSet<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(_kGenresBase, seed, 10),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'top_five',
        title: 'Top five',
        description: 'max_intersections 5.',
        codeSnippet: '''
BuiUpSet<(String, double)>(
  data: BuiDataset.list(genres),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
  maxIntersections: 5,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiUpSet<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(_kGenresBase, seed, 11),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
          maxIntersections: 5,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'minimum',
        title: 'At least 100',
        description: 'min_size drops small combinations.',
        codeSnippet: '''
BuiUpSet<(String, double)>(
  data: BuiDataset.list(genres),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
  minSize: 100,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiUpSet<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(_kGenresBase, seed, 12),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
          minSize: 100.0,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'from_items',
        title: 'From items',
        description: 'Each row is one item; combinations are counted.',
        codeSnippet: '''
BuiUpSet<String>(
  data: BuiDataset.list(sessionPlatforms),
  sets: (s) => s,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const choices = <String>[
            'Web',
            'Web&Mobile',
            'Mobile',
            'Web&Desktop',
            'Desktop',
            'Web&Mobile&Desktop',
            'Mobile&Desktop',
          ];
          final rows = <String>[
            for (var i = 0; i < 300; i++)
              choices[((_galleryNoise(i, seed) * _galleryNoise(i + 7, seed)) *
                          7.0)
                      .floor() %
                  7],
          ];
          return BuiUpSet<String>(
            data: BuiDataset<String>.list(rows),
            sets: (String s) => s,
          );
        },
      ),
      BuiChartExample(
        index: 4,
        id: 'two_sets',
        title: 'Two sets',
        description: 'Where a Venn diagram would also work.',
        codeSnippet: '''
BuiUpSet<(String, double)>(
  data: BuiDataset.list(const [('Read', 500), ('Write', 300), ('Read&Write', 220)]),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiUpSet<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('Read', 500),
                ('Write', 300),
                ('Read&Write', 220),
              ],
              seed,
              14,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'mutations',
        title: 'Co-mutations',
        description: 'Genes mutated together.',
        codeSnippet: '''
BuiUpSet<(String, double)>(
  data: BuiDataset.list(coMutations),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiUpSet<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('TP53', 210),
                ('KRAS', 160),
                ('TP53&KRAS', 75),
                ('EGFR', 90),
                ('TP53&EGFR', 40),
                ('PIK3CA', 70),
                ('KRAS&PIK3CA', 30),
                ('TP53&KRAS&PIK3CA', 12),
                ('BRAF', 35),
              ],
              seed,
              15,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'commas',
        title: 'Comma separator',
        description: 'Editors people use together.',
        codeSnippet: '''
BuiUpSet<(String, double)>(
  data: BuiDataset.list(editors),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
  separator: ',',
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiUpSet<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('vim', 40),
                ('emacs', 25),
                ('vim, vscode', 30),
                ('vscode', 90),
                ('emacs, vscode', 12),
              ],
              seed,
              16,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
          separator: ',',
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'skills',
        title: 'Skill overlap',
        description: 'Seven combinations.',
        codeSnippet: '''
BuiUpSet<(String, double)>(
  data: BuiDataset.list(skills),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiUpSet<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(
              const <(String, double)>[
                ('SQL', 60),
                ('SQL&Python', 45),
                ('Python', 30),
                ('Python&ML', 25),
                ('SQL&Python&ML', 18),
                ('Excel', 50),
                ('Excel&SQL', 22),
              ],
              seed,
              17,
            ),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'many_sets',
        title: 'Eight sets',
        description: 'UpSet scales where Venn diagrams cannot.',
        codeSnippet: '''
BuiUpSet<(String, double)>(
  data: BuiDataset.list(eightSets),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const combos = <String>[
            'A',
            'B',
            'C',
            'D',
            'E',
            'F',
            'G',
            'H',
            'A&B',
            'C&D',
            'E&F',
            'G&H',
            'A&C&E',
            'B&D&F',
            'A&H',
          ];
          final rows = <(String, double)>[
            for (var i = 0; i < combos.length; i++)
              (
                combos[i],
                (5.0 + _galleryNoise(i, seed) * 60.0).roundToDouble(),
              ),
          ];
          return BuiUpSet<(String, double)>(
            data: BuiDataset<(String, double)>.list(rows),
            sets: ((String, double) m) => m.$1,
            value: ((String, double) m) => m.$2,
          );
        },
      ),
      BuiChartExample(
        index: 9,
        id: 'compact',
        title: 'Compact',
        description: 'A short chart.',
        defaultHeight: 220.0,
        codeSnippet: '''
BuiUpSet<(String, double)>(
  data: BuiDataset.list(genres),
  sets: (m) => m.\$1,
  value: (m) => m.\$2,
  maxIntersections: 8,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiUpSet<(String, double)>(
          data: BuiDataset<(String, double)>.list(
            _jitterMembers(_kGenresBase, seed, 19),
          ),
          sets: ((String, double) m) => m.$1,
          value: ((String, double) m) => m.$2,
          maxIntersections: 8,
        ),
      ),
    ],
  );
}

BuiChartSpec _buildWarpedWaffleSpec() {
  return BuiChartSpec(
    order: 43,
    slug: 'warped-waffle',
    name: 'Warped Waffle',
    tag: 'WarpedWaffle',
    dartClassName: 'BuiWarpedWaffle',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/circular.rs',
    doc: kDiagramsPolarSetsDocs['warped-waffle'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'ring',
        title: 'Energy mix',
        description:
            'A waffle bent into a ring: 100 cells over 5 rings and 20 sectors, filled around.',
        codeSnippet: '''
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.\$1,
  value: (i) => i.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiWarpedWaffle<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(_kEnergyMix, seed, 20),
              ),
              name: ((String, double) i) => i.$1,
              value: ((String, double) i) => i.$2,
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'solid',
        title: 'No hole',
        description: 'hole 0 fills to the centre.',
        codeSnippet: '''
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.\$1,
  value: (i) => i.\$2,
  hole: 0.0,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiWarpedWaffle<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(_kEnergyMix, seed, 21),
              ),
              name: ((String, double) i) => i.$1,
              value: ((String, double) i) => i.$2,
              hole: 0.0,
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'thin',
        title: 'Thin ring',
        description: 'Two rings of 50 sectors.',
        codeSnippet: '''
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.\$1,
  value: (i) => i.\$2,
  rings: 2,
  sectors: 50,
  hole: 0.6,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiWarpedWaffle<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(_kEnergyMix, seed, 22),
              ),
              name: ((String, double) i) => i.$1,
              value: ((String, double) i) => i.$2,
              rings: 2,
              sectors: 50,
              hole: 0.6,
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'no_gaps',
        title: 'No gaps',
        description: 'gap 0.',
        codeSnippet: '''
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.\$1,
  value: (i) => i.\$2,
  gap: 0.0,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiWarpedWaffle<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(_kEnergyMix, seed, 23),
              ),
              name: ((String, double) i) => i.$1,
              value: ((String, double) i) => i.$2,
              gap: 0.0,
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'survey',
        title: 'Survey',
        description: 'Three answers.',
        codeSnippet: '''
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(const [('Yes', 62), ('No', 31), ('Undecided', 7)]),
  name: (i) => i.\$1,
  value: (i) => i.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiWarpedWaffle<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(
                  const <(String, double)>[
                    ('Yes', 62),
                    ('No', 31),
                    ('Undecided', 7),
                  ],
                  seed,
                  24,
                ),
              ),
              name: ((String, double) i) => i.$1,
              value: ((String, double) i) => i.$2,
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'coarse',
        title: 'Coarse cells',
        description: '24 large cells.',
        codeSnippet: '''
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.\$1,
  value: (i) => i.\$2,
  rings: 3,
  sectors: 8,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiWarpedWaffle<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(_kEnergyMix, seed, 25),
              ),
              name: ((String, double) i) => i.$1,
              value: ((String, double) i) => i.$2,
              rings: 3,
              sectors: 8,
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'fine',
        title: 'Fine cells',
        description: '400 small cells.',
        codeSnippet: '''
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (i) => i.\$1,
  value: (i) => i.\$2,
  rings: 10,
  sectors: 40,
  gap: 0.2,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiWarpedWaffle<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(_kEnergyMix, seed, 26),
              ),
              name: ((String, double) i) => i.$1,
              value: ((String, double) i) => i.$2,
              rings: 10,
              sectors: 40,
              gap: 0.2,
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'legend_right',
        title: 'Legend on the right',
        description: 'Click a status to hide it; the rest re-share the cells.',
        codeSnippet: '''
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(statuses),
  name: (i) => i.\$1,
  value: (i) => i.\$2,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiWarpedWaffle<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(
                  const <(String, double)>[
                    ('Done', 46),
                    ('In progress', 21),
                    ('Blocked', 4),
                    ('To do', 29),
                  ],
                  seed,
                  27,
                ),
              ),
              name: ((String, double) i) => i.$1,
              value: ((String, double) i) => i.$2,
              legend: const BuiLegendConfig.list(
                placement: BuiLegendPlacement.right,
              ),
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'many',
        title: 'Eight teams',
        description: 'More categories.',
        codeSnippet: '''
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(teams),
  name: (i) => i.\$1,
  value: (i) => i.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final rows = <(String, double)>[
            for (var idx = 0; idx < 8; idx++)
              (
                'Team-${(idx + 1).toString().padLeft(2, '0')}',
                math.max(
                  2.0,
                  (_galleryNoise(3000 + idx, seed) * 50.0).roundToDouble(),
                ),
              ),
          ];
          return BuiWarpedWaffle<(String, double)>(
            data: BuiDataset<(String, double)>.list(rows),
            name: ((String, double) i) => i.$1,
            value: ((String, double) i) => i.$2,
          );
        },
      ),
      BuiChartExample(
        index: 9,
        id: 'single',
        title: 'Used and free',
        description: 'Two parts.',
        codeSnippet: '''
BuiWarpedWaffle<(String, double)>(
  data: BuiDataset.list(const [('Used', 73), ('Free', 27)]),
  name: (i) => i.\$1,
  value: (i) => i.\$2,
  rings: 4,
  sectors: 25,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final used = seed == 0
              ? 73.0
              : (20.0 + BuiSeededRng(seed * 41).nextInt(70));
          return BuiWarpedWaffle<(String, double)>(
            data: BuiDataset<(String, double)>.list(<(String, double)>[
              ('Used', used),
              ('Free', 100.0 - used),
            ]),
            name: ((String, double) i) => i.$1,
            value: ((String, double) i) => i.$2,
            rings: 4,
            sectors: 25,
          );
        },
      ),
    ],
  );
}

BuiChartSpec _buildWordCloudSpec() {
  return BuiChartSpec(
    order: 44,
    slug: 'word-cloud',
    name: 'Word Cloud',
    tag: 'WordCloud',
    dartClassName: 'BuiWordCloud',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/glyphs.rs',
    doc: kDiagramsPolarSetsDocs['word-cloud'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'topics',
        title: 'Rust topics',
        description:
            'Size grows with weight and colour shows the topic; hover a word.',
        codeSnippet: '''
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  group: (t) => t.topic,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiWordCloud<_TermRow>(
          data: BuiDataset<_TermRow>.list(_rustTerms(seed, 0)),
          word: (_TermRow t) => t.word,
          weight: (_TermRow t) => t.weight,
          group: (_TermRow t) => t.topic,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'ungrouped',
        title: 'Ungrouped',
        description: 'Without a group, words cycle through the palette.',
        codeSnippet: '''
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiWordCloud<_TermRow>(
          data: BuiDataset<_TermRow>.list(_rustTerms(seed, 1)),
          word: (_TermRow t) => t.word,
          weight: (_TermRow t) => t.weight,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'top_ten',
        title: 'Top ten',
        description: 'max_words 10.',
        codeSnippet: '''
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  maxWords: 10,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiWordCloud<_TermRow>(
          data: BuiDataset<_TermRow>.list(_rustTerms(seed, 2)),
          word: (_TermRow t) => t.word,
          weight: (_TermRow t) => t.weight,
          maxWords: 10,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'flat_sizes',
        title: 'Narrow size range',
        description: 'font_range 14–22.',
        codeSnippet: '''
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  fontRange: const (14.0, 22.0),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiWordCloud<_TermRow>(
          data: BuiDataset<_TermRow>.list(_rustTerms(seed, 3)),
          word: (_TermRow t) => t.word,
          weight: (_TermRow t) => t.weight,
          fontRange: const (14.0, 22.0),
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'dramatic',
        title: 'Wide size range',
        description: 'font_range 9–80.',
        codeSnippet: '''
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  fontRange: const (9.0, 80.0),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiWordCloud<_TermRow>(
          data: BuiDataset<_TermRow>.list(_rustTerms(seed, 4)),
          word: (_TermRow t) => t.word,
          weight: (_TermRow t) => t.weight,
          fontRange: const (9.0, 80.0),
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'legend_right',
        title: 'Legend on the right',
        description: 'Click a topic to hide its words.',
        codeSnippet: '''
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  group: (t) => t.topic,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiWordCloud<_TermRow>(
          data: BuiDataset<_TermRow>.list(_rustTerms(seed, 5)),
          word: (_TermRow t) => t.word,
          weight: (_TermRow t) => t.weight,
          group: (_TermRow t) => t.topic,
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'feedback',
        title: 'Review feedback',
        description: 'Positive and negative phrases.',
        codeSnippet: '''
BuiWordCloud<Term>(
  data: BuiDataset.list(feedbackTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  group: (t) => t.topic,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const base = <_TermRow>[
            _TermRow('fast', 90, 'Positive'),
            _TermRow('easy', 70, 'Positive'),
            _TermRow('reliable', 55, 'Positive'),
            _TermRow('pricey', 60, 'Negative'),
            _TermRow('slow support', 40, 'Negative'),
            _TermRow('confusing', 35, 'Negative'),
            _TermRow('beautiful', 50, 'Positive'),
            _TermRow('buggy', 25, 'Negative'),
            _TermRow('powerful', 45, 'Positive'),
            _TermRow('missing export', 20, 'Negative'),
          ];
          final rng = BuiSeededRng(seed * 53 + 6);
          final rows = seed == 0
              ? base
              : <_TermRow>[
                  for (final t in base)
                    _TermRow(t.word, _jitter(rng, seed, t.weight), t.topic),
                ];
          return BuiWordCloud<_TermRow>(
            data: BuiDataset<_TermRow>.list(rows),
            word: (_TermRow t) => t.word,
            weight: (_TermRow t) => t.weight,
            group: (_TermRow t) => t.topic,
          );
        },
      ),
      BuiChartExample(
        index: 7,
        id: 'many',
        title: 'Repeated words',
        description: 'Each row is placed separately.',
        codeSnippet: '''
BuiWordCloud<Term>(
  data: BuiDataset.list(greekTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const greek = <String>[
            'alpha',
            'beta',
            'gamma',
            'delta',
            'epsilon',
            'zeta',
            'eta',
            'theta',
            'iota',
            'kappa',
            'lambda',
            'mu',
            'nu',
            'xi',
            'omicron',
            'pi',
            'rho',
            'sigma',
            'tau',
            'upsilon',
            'phi',
            'chi',
            'psi',
            'omega',
          ];
          const topics = <String>['A', 'B', 'C'];
          final rows = <_TermRow>[
            for (var i = 0; i < 96; i++)
              _TermRow(
                greek[i % 24],
                1.0 + _galleryNoise(i, seed) * 99.0,
                topics[i % 3],
              ),
          ];
          return BuiWordCloud<_TermRow>(
            data: BuiDataset<_TermRow>.list(rows),
            word: (_TermRow t) => t.word,
            weight: (_TermRow t) => t.weight,
          );
        },
      ),
      BuiChartExample(
        index: 8,
        id: 'wide',
        title: 'Wide and short',
        description: 'The spiral stretches to the shape.',
        defaultHeight: 190.0,
        codeSnippet: '''
SizedBox(
  height: 192,
  child: BuiWordCloud<Term>(
    data: BuiDataset.list(rustTerms),
    word: (t) => t.word,
    weight: (t) => t.weight,
    group: (t) => t.topic,
  ),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiWordCloud<_TermRow>(
          data: BuiDataset<_TermRow>.list(_rustTerms(seed, 8)),
          word: (_TermRow t) => t.word,
          weight: (_TermRow t) => t.weight,
          group: (_TermRow t) => t.topic,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'tall',
        title: 'Narrow',
        description: 'A narrow container.',
        codeSnippet: '''
Center(
  child: SizedBox(
    width: 320,
    child: BuiWordCloud<Term>(
      data: BuiDataset.list(rustTerms),
      word: (t) => t.word,
      weight: (t) => t.weight,
    ),
  ),
)''',
        builder: (BuildContext _, {int seed = 0}) => Center(
          child: SizedBox(
            width: 320.0,
            child: BuiWordCloud<_TermRow>(
              data: BuiDataset<_TermRow>.list(_rustTerms(seed, 9)),
              word: (_TermRow t) => t.word,
              weight: (_TermRow t) => t.weight,
            ),
          ),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildChordDiagramSpec() {
  return BuiChartSpec(
    order: 49,
    slug: 'chord-diagram',
    name: 'Chord Diagram',
    tag: 'ChordDiagram',
    dartClassName: 'BuiChordDiagram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/diagram.rs',
    doc: kDiagramsPolarSetsDocs['chord-diagram'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'migrations',
        title: 'Migration between regions',
        description:
            "Each arc is a region's outflow; ribbons join both directions. Hover to compare.",
        codeSnippet: '''
BuiChordDiagram(
  names: const ['Africa', 'Americas', 'Asia', 'Europe', 'Oceania'],
  matrix: migrationMatrix,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiChordDiagram(
          names: _kChordRegions,
          matrix: _jitterMatrix(_kMigrationMatrix, seed, 40),
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'wide_gaps',
        title: 'Wider gaps',
        description: 'pad_angle 8° separates the groups.',
        codeSnippet: '''
BuiChordDiagram(
  names: regions,
  matrix: migrationMatrix,
  padAngle: 8.0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiChordDiagram(
          names: _kChordRegions,
          matrix: _jitterMatrix(_kMigrationMatrix, seed, 41),
          padAngle: 8.0,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'faint',
        title: 'Faint ribbons',
        description: 'ribbon_opacity 0.3.',
        codeSnippet: '''
BuiChordDiagram(
  names: regions,
  matrix: migrationMatrix,
  ribbonOpacity: 0.3,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiChordDiagram(
          names: _kChordRegions,
          matrix: _jitterMatrix(_kMigrationMatrix, seed, 42),
          ribbonOpacity: 0.3,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'with_legend',
        title: 'With a legend',
        description: 'Click a region to remove it.',
        codeSnippet: '''
BuiChordDiagram(
  names: regions,
  matrix: migrationMatrix,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiChordDiagram(
          names: _kChordRegions,
          matrix: _jitterMatrix(_kMigrationMatrix, seed, 43),
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'trade',
        title: 'Trade flows',
        description: 'Six partners.',
        codeSnippet: '''
BuiChordDiagram(
  names: const ['USA', 'China', 'EU', 'Japan', 'Mexico', 'Canada'],
  matrix: tradeMatrix,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiChordDiagram(
          names: const <String>[
            'USA',
            'China',
            'EU',
            'Japan',
            'Mexico',
            'Canada',
          ],
          matrix: _randomMatrix(6, 1, seed),
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'three',
        title: 'Three groups',
        description: 'A small matrix.',
        codeSnippet: '''
BuiChordDiagram(
  names: const ['Red', 'Green', 'Blue'],
  matrix: const [0, 4, 2, 3, 0, 5, 1, 6, 0],
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiChordDiagram(
          names: const <String>['Red', 'Green', 'Blue'],
          matrix: _jitterMatrix(
            const <double>[0, 4, 2, 3, 0, 5, 1, 6, 0],
            seed,
            45,
          ),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'symmetric',
        title: 'Co-usage',
        description: 'A symmetric matrix: equal both ways.',
        codeSnippet: '''
BuiChordDiagram(
  names: const ['Rust', 'Go', 'Python', 'TypeScript', 'Java'],
  matrix: symmetricMatrix,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const sz = 5;
          final base = _randomMatrix(sz, 2, seed);
          final sym = <double>[
            for (var cell = 0; cell < sz * sz; cell++)
              () {
                final r = cell ~/ sz;
                final c = cell % sz;
                return base[math.min(r, c) * sz + math.max(r, c)];
              }(),
          ];
          return BuiChordDiagram(
            names: const <String>['Rust', 'Go', 'Python', 'TypeScript', 'Java'],
            matrix: sym,
          );
        },
      ),
      BuiChartExample(
        index: 7,
        id: 'many',
        title: 'Ten groups',
        description: 'Thin arcs with a 1° gap.',
        codeSnippet: '''
BuiChordDiagram(
  names: const ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'],
  matrix: tenByTenMatrix,
  padAngle: 1.0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiChordDiagram(
          names: const <String>[
            'A',
            'B',
            'C',
            'D',
            'E',
            'F',
            'G',
            'H',
            'I',
            'J',
          ],
          matrix: _randomMatrix(10, 3, seed),
          padAngle: 1.0,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'self_links',
        title: 'Self links',
        description:
            'The diagonal draws ribbons that return to their own group.',
        codeSnippet: '''
BuiChordDiagram(
  names: const ['Team A', 'Team B', 'Team C'],
  matrix: const [5, 2, 1, 1, 6, 2, 3, 1, 4],
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiChordDiagram(
          names: const <String>['Team A', 'Team B', 'Team C'],
          matrix: _jitterMatrix(
            const <double>[5, 2, 1, 1, 6, 2, 3, 1, 4],
            seed,
            48,
          ),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'one_way',
        title: 'One-way flows',
        description: 'Flows in only one direction.',
        codeSnippet: '''
BuiChordDiagram(
  names: const ['Source', 'Hub', 'Sink', 'Edge'],
  matrix: const [0, 8, 0, 2, 0, 0, 7, 1, 0, 0, 0, 0, 0, 3, 1, 0],
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiChordDiagram(
          names: const <String>['Source', 'Hub', 'Sink', 'Edge'],
          matrix: _jitterMatrix(
            const <double>[0, 8, 0, 2, 0, 0, 7, 1, 0, 0, 0, 0, 0, 3, 1, 0],
            seed,
            49,
          ),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildCircosSpec() {
  return BuiChartSpec(
    order: 50,
    slug: 'circos',
    name: 'Circos',
    tag: 'Circos',
    dartClassName: 'BuiCircos',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/circular.rs',
    doc: kDiagramsPolarSetsDocs['circos'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'genome',
        title: 'Genome view',
        description:
            'Twelve chromosomes, two value tracks and links between regions; hover anything.',
        defaultHeight: 340.0,
        codeSnippet: '''
BuiCircos(
  segments: chromosomes(12),
  tracks: [track1, track2],
  links: genomeLinks,
  ticks: 50.0,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final segs = _chromosomes(12);
          return BuiCircos(
            segments: segs,
            tracks: <List<BuiCircosBin>>[
              _circosTrack(segs, 20, 1, seed),
              _circosTrack(segs, 20, 2, seed),
            ],
            links: _circosLinks(
              count: 30,
              segmentCount: 12,
              baseSeed: 3,
              userSeed: seed,
              width: 6.0,
            ),
            ticks: 50.0,
          );
        },
      ),
      BuiChartExample(
        index: 1,
        id: 'ideogram',
        title: 'Segments only',
        description: 'The outer ring with ticks every 25 units.',
        codeSnippet: '''
BuiCircos(
  segments: chromosomes(8),
  ticks: 25.0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiCircos(
          segments: _jitterMembers(_chromosomes(8), seed, 51),
          ticks: 25.0,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'thin_links',
        title: 'Point links',
        description: 'Zero-width links become curves.',
        codeSnippet: '''
BuiCircos(
  segments: chromosomes(10),
  links: pointLinks,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiCircos(
          segments: _chromosomes(10),
          links: _circosLinks(
            count: 60,
            segmentCount: 10,
            baseSeed: 4,
            userSeed: seed,
            width: 0.0,
          ),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'ribbons',
        title: 'Wide ribbons',
        description: 'Links that cover ranges become ribbons.',
        codeSnippet: '''
BuiCircos(
  segments: chromosomes(6),
  links: wideLinks,
  linkOpacity: 0.4,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiCircos(
          segments: _chromosomes(6),
          links: _circosLinks(
            count: 12,
            segmentCount: 6,
            baseSeed: 5,
            userSeed: seed,
            width: 18.0,
          ),
          linkOpacity: 0.4,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'tracks_only',
        title: 'Three tracks',
        description: 'Bar tracks without links.',
        codeSnippet: '''
BuiCircos(
  segments: chromosomes(10),
  tracks: [track1, track2, track3],
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final segs = _chromosomes(10);
          return BuiCircos(
            segments: segs,
            tracks: <List<BuiCircosBin>>[
              _circosTrack(segs, 24, 6, seed),
              _circosTrack(segs, 24, 7, seed),
              _circosTrack(segs, 24, 8, seed),
            ],
          );
        },
      ),
      BuiChartExample(
        index: 5,
        id: 'wide_gaps',
        title: 'Wide gaps',
        description: 'gap 10°.',
        codeSnippet: '''
BuiCircos(
  segments: chromosomes(5),
  links: links,
  gap: 10.0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiCircos(
          segments: _chromosomes(5),
          links: _circosLinks(
            count: 15,
            segmentCount: 5,
            baseSeed: 9,
            userSeed: seed,
            width: 10.0,
          ),
          gap: 10.0,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'departments',
        title: 'Messages between teams',
        description: 'Any segments, not only genomes.',
        codeSnippet: '''
BuiCircos(
  segments: const [('Sales', 120), ('Support', 80), ('Product', 100), ('Ops', 60)],
  links: messageLinks,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final rng = BuiSeededRng(seed * 67 + 6);
          double w(double v) => _jitter(rng, seed, v, 0.2);
          return BuiCircos(
            segments: const <(String, double)>[
              ('Sales', 120),
              ('Support', 80),
              ('Product', 100),
              ('Ops', 60),
            ],
            links: <BuiCircosLink>[
              BuiCircosLink(
                source: 0,
                from: const (0, 40),
                target: 1,
                to: const (0, 30),
                weight: w(40),
              ),
              BuiCircosLink(
                source: 0,
                from: const (40, 90),
                target: 2,
                to: const (0, 50),
                weight: w(50),
              ),
              BuiCircosLink(
                source: 1,
                from: const (30, 70),
                target: 2,
                to: const (50, 90),
                weight: w(40),
              ),
              BuiCircosLink(
                source: 3,
                from: const (0, 50),
                target: 0,
                to: const (90, 120),
                weight: w(30),
              ),
            ],
          );
        },
      ),
      BuiChartExample(
        index: 7,
        id: 'single_track',
        title: 'One track',
        description: 'Sixteen segments with a 1° gap.',
        defaultHeight: 340.0,
        codeSnippet: '''
BuiCircos(
  segments: chromosomes(16),
  tracks: [track],
  links: pointLinks,
  gap: 1.0,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final segs = _chromosomes(16);
          return BuiCircos(
            segments: segs,
            tracks: <List<BuiCircosBin>>[_circosTrack(segs, 12, 10, seed)],
            links: _circosLinks(
              count: 20,
              segmentCount: 16,
              baseSeed: 11,
              userSeed: seed,
              width: 0.0,
            ),
            gap: 1.0,
          );
        },
      ),
      BuiChartExample(
        index: 8,
        id: 'dense',
        title: 'Dense links',
        description: '120 faint links.',
        defaultHeight: 340.0,
        codeSnippet: '''
BuiCircos(
  segments: chromosomes(22),
  links: denseLinks,
  linkOpacity: 0.25,
  gap: 0.8,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiCircos(
          segments: _chromosomes(22),
          links: _circosLinks(
            count: 120,
            segmentCount: 22,
            baseSeed: 12,
            userSeed: seed,
            width: 0.0,
          ),
          linkOpacity: 0.25,
          gap: 0.8,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'small',
        title: 'Small',
        description: 'Labels and rings shrink to fit.',
        defaultHeight: 220.0,
        codeSnippet: '''
BuiCircos(
  segments: chromosomes(6),
  links: smallLinks,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiCircos(
          segments: _chromosomes(6),
          links: _circosLinks(
            count: 10,
            segmentCount: 6,
            baseSeed: 13,
            userSeed: seed,
            width: 4.0,
          ),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildArcDiagramSpec() {
  return BuiChartSpec(
    order: 51,
    slug: 'arc-diagram',
    name: 'Arc Diagram',
    tag: 'ArcDiagram',
    dartClassName: 'BuiArcDiagram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/diagram.rs',
    doc: kDiagramsPolarSetsDocs['arc-diagram'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'characters',
        title: 'Shared scenes',
        description:
            'Nodes on a line, arcs sized by weight and coloured by source. Hover an arc or a node.',
        codeSnippet: '''
BuiArcDiagram<Edge>(
  data: BuiDataset.list(scenes),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiArcDiagram<_EdgeRow>(
          data: BuiDataset<_EdgeRow>.list(
            _jitterEdges(_kLesMisEdges, seed, 60),
          ),
          source: (_EdgeRow e) => e.from,
          target: (_EdgeRow e) => e.to,
          value: (_EdgeRow e) => e.weight,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'unweighted',
        title: 'Unweighted',
        description: 'Without value every link counts as 1.',
        codeSnippet: '''
BuiArcDiagram<Edge>(
  data: BuiDataset.list(scenes),
  source: (e) => e.from,
  target: (e) => e.to,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final rows = seed == 0
              ? _kLesMisEdges
              : BuiSeededRng(seed * 71).shuffled(_kLesMisEdges);
          return BuiArcDiagram<_EdgeRow>(
            data: BuiDataset<_EdgeRow>.list(rows),
            source: (_EdgeRow e) => e.from,
            target: (_EdgeRow e) => e.to,
          );
        },
      ),
      BuiChartExample(
        index: 2,
        id: 'modules',
        title: 'Module imports',
        description: 'A dependency graph read left to right.',
        codeSnippet: '''
BuiArcDiagram<Edge>(
  data: BuiDataset.list(moduleImports),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiArcDiagram<_EdgeRow>(
          data: BuiDataset<_EdgeRow>.list(
            _jitterEdges(
              const <_EdgeRow>[
                _EdgeRow('app', 'ui', 8),
                _EdgeRow('app', 'store', 6),
                _EdgeRow('ui', 'theme', 4),
                _EdgeRow('ui', 'icons', 2),
                _EdgeRow('store', 'api', 5),
                _EdgeRow('api', 'http', 7),
                _EdgeRow('api', 'auth', 3),
                _EdgeRow('auth', 'http', 2),
                _EdgeRow('store', 'cache', 3),
              ],
              seed,
              62,
            ),
          ),
          source: (_EdgeRow e) => e.from,
          target: (_EdgeRow e) => e.to,
          value: (_EdgeRow e) => e.weight,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'flights',
        title: 'Flight routes',
        description: 'Airports linked by weekly flights.',
        codeSnippet: '''
BuiArcDiagram<Edge>(
  data: BuiDataset.list(flightRoutes),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiArcDiagram<_EdgeRow>(
          data: BuiDataset<_EdgeRow>.list(
            _jitterEdges(
              const <_EdgeRow>[
                _EdgeRow('LHR', 'JFK', 42),
                _EdgeRow('LHR', 'DXB', 30),
                _EdgeRow('JFK', 'LAX', 55),
                _EdgeRow('DXB', 'SIN', 25),
                _EdgeRow('SIN', 'SYD', 18),
                _EdgeRow('LAX', 'SYD', 12),
                _EdgeRow('CDG', 'JFK', 28),
                _EdgeRow('CDG', 'DXB', 16),
                _EdgeRow('HND', 'SIN', 21),
                _EdgeRow('HND', 'LAX', 26),
              ],
              seed,
              63,
            ),
          ),
          source: (_EdgeRow e) => e.from,
          target: (_EdgeRow e) => e.to,
          value: (_EdgeRow e) => e.weight,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'chain',
        title: 'A chain',
        description: 'Neighbours only.',
        defaultHeight: 190.0,
        codeSnippet: '''
BuiArcDiagram<Edge>(
  data: BuiDataset.list(chainEdges),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiArcDiagram<_EdgeRow>(
          data: BuiDataset<_EdgeRow>.list(
            _jitterEdges(
              const <_EdgeRow>[
                _EdgeRow('A', 'B', 1),
                _EdgeRow('B', 'C', 1),
                _EdgeRow('C', 'D', 1),
                _EdgeRow('D', 'E', 1),
                _EdgeRow('E', 'F', 1),
              ],
              seed,
              64,
            ),
          ),
          source: (_EdgeRow e) => e.from,
          target: (_EdgeRow e) => e.to,
          value: (_EdgeRow e) => e.weight,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'star',
        title: 'A hub',
        description: 'One node links to all others.',
        codeSnippet: '''
BuiArcDiagram<Edge>(
  data: BuiDataset.list(hubEdges),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiArcDiagram<_EdgeRow>(
          data: BuiDataset<_EdgeRow>.list(
            _jitterEdges(
              const <_EdgeRow>[
                _EdgeRow('hub', 'a', 5),
                _EdgeRow('hub', 'b', 3),
                _EdgeRow('hub', 'c', 8),
                _EdgeRow('hub', 'd', 2),
                _EdgeRow('hub', 'e', 6),
                _EdgeRow('hub', 'f', 4),
              ],
              seed,
              65,
            ),
          ),
          source: (_EdgeRow e) => e.from,
          target: (_EdgeRow e) => e.to,
          value: (_EdgeRow e) => e.weight,
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'crowded',
        title: 'Twenty nodes',
        description: 'Labels alternate rows when crowded.',
        codeSnippet: '''
BuiArcDiagram<Edge>(
  data: BuiDataset.list(twentyNodeEdges),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          final labels = <String>[
            for (var i = 1; i <= 20; i++) 'n${i.toString().padLeft(2, '0')}',
          ];
          final rows = <_EdgeRow>[
            for (var i = 0; i < 40; i++)
              _EdgeRow(
                labels[(_galleryNoise(i, seed) * 20.0).floor() % 20],
                labels[(_galleryNoise(i + 500, seed) * 20.0).floor() % 20],
                1.0 + _galleryNoise(i + 900, seed) * 4.0,
              ),
          ];
          return BuiArcDiagram<_EdgeRow>(
            data: BuiDataset<_EdgeRow>.list(rows),
            source: (_EdgeRow e) => e.from,
            target: (_EdgeRow e) => e.to,
            value: (_EdgeRow e) => e.weight,
          );
        },
      ),
      BuiChartExample(
        index: 7,
        id: 'citations',
        title: 'Citations',
        description: 'Newer papers citing older ones.',
        codeSnippet: '''
BuiArcDiagram<Edge>(
  data: BuiDataset.list(citations),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiArcDiagram<_EdgeRow>(
          data: BuiDataset<_EdgeRow>.list(
            _jitterEdges(
              const <_EdgeRow>[
                _EdgeRow('2024', '2019', 3),
                _EdgeRow('2024', '2021', 5),
                _EdgeRow('2023', '2019', 2),
                _EdgeRow('2023', '2015', 1),
                _EdgeRow('2021', '2015', 4),
                _EdgeRow('2019', '2015', 6),
                _EdgeRow('2022', '2021', 2),
                _EdgeRow('2022', '2019', 3),
              ],
              seed,
              67,
            ),
          ),
          source: (_EdgeRow e) => e.from,
          target: (_EdgeRow e) => e.to,
          value: (_EdgeRow e) => e.weight,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'pair',
        title: 'One link',
        description: 'The smallest case.',
        defaultHeight: 190.0,
        codeSnippet: '''
BuiArcDiagram<Edge>(
  data: BuiDataset.list(const [Edge('Alice', 'Bob', 4)]),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiArcDiagram<_EdgeRow>(
          data: BuiDataset<_EdgeRow>.list(
            _jitterEdges(
              const <_EdgeRow>[_EdgeRow('Alice', 'Bob', 4)],
              seed,
              68,
            ),
          ),
          source: (_EdgeRow e) => e.from,
          target: (_EdgeRow e) => e.to,
          value: (_EdgeRow e) => e.weight,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'quiet',
        title: 'No tooltip',
        description: 'Shapes only.',
        codeSnippet: '''
BuiArcDiagram<Edge>(
  data: BuiDataset.list(scenes),
  source: (e) => e.from,
  target: (e) => e.to,
  value: (e) => e.weight,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiArcDiagram<_EdgeRow>(
          data: BuiDataset<_EdgeRow>.list(
            _jitterEdges(_kLesMisEdges, seed, 69),
          ),
          source: (_EdgeRow e) => e.from,
          target: (_EdgeRow e) => e.to,
          value: (_EdgeRow e) => e.weight,
          tooltip: const BuiTooltipConfig.hidden(),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildSunburstSpec() {
  return BuiChartSpec(
    order: 56,
    slug: 'sunburst',
    name: 'Sunburst',
    tag: 'Sunburst',
    dartClassName: 'BuiSunburst',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/diagram.rs',
    doc: kDiagramsPolarSetsDocs['sunburst'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'files',
        title: 'Repository size',
        description:
            'Rings go from folders to subfolders; click a slice to zoom in and the centre to zoom out.',
        codeSnippet: '''
BuiSunburst<(String, double)>(
  data: BuiDataset.list(repoFiles),
  path: (l) => l.\$1,
  value: (l) => l.\$2,
  root: 'repo',
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiSunburst<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(_kRepoDisk, seed, 70),
              ),
              path: ((String, double) l) => l.$1,
              value: ((String, double) l) => l.$2,
              root: 'repo',
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'two_levels',
        title: 'Two rings',
        description: 'levels caps how many rings are drawn.',
        codeSnippet: '''
BuiSunburst<(String, double)>(
  data: BuiDataset.list(repoFiles),
  path: (l) => l.\$1,
  value: (l) => l.\$2,
  levels: 2,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiSunburst<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(_kRepoDisk, seed, 71),
              ),
              path: ((String, double) l) => l.$1,
              value: ((String, double) l) => l.$2,
              levels: 2,
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'budget',
        title: 'Monthly budget',
        description: 'Categories and items.',
        codeSnippet: '''
BuiSunburst<(String, double)>(
  data: BuiDataset.list(monthlyBudget),
  path: (l) => l.\$1,
  value: (l) => l.\$2,
  root: 'Budget',
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiSunburst<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(
                  const <(String, double)>[
                    ('Housing/Rent', 1600),
                    ('Housing/Utilities', 180),
                    ('Food/Groceries', 520),
                    ('Food/Restaurants', 240),
                    ('Transport/Car', 310),
                    ('Transport/Transit', 90),
                    ('Savings/Retirement', 700),
                    ('Savings/Emergency', 300),
                    ('Fun/Travel', 250),
                    ('Fun/Hobbies', 120),
                  ],
                  seed,
                  72,
                ),
              ),
              path: ((String, double) l) => l.$1,
              value: ((String, double) l) => l.$2,
              root: 'Budget',
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'population',
        title: 'World population',
        description: 'A dot separator and a custom root label.',
        codeSnippet: '''
BuiSunburst<(String, double)>(
  data: BuiDataset.list(populationM),
  path: (l) => l.\$1,
  value: (l) => l.\$2,
  separator: '.',
  root: 'World (M)',
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiSunburst<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(
                  const <(String, double)>[
                    ('Asia.India', 1428),
                    ('Asia.China', 1425),
                    ('Asia.Indonesia', 277),
                    ('Asia.Pakistan', 240),
                    ('Africa.Nigeria', 224),
                    ('Africa.Ethiopia', 127),
                    ('Africa.Egypt', 113),
                    ('Americas.USA', 340),
                    ('Americas.Brazil', 216),
                    ('Americas.Mexico', 129),
                    ('Europe.Russia', 144),
                    ('Europe.Germany', 84),
                  ],
                  seed,
                  73,
                ),
              ),
              path: ((String, double) l) => l.$1,
              value: ((String, double) l) => l.$2,
              separator: '.',
              root: 'World (M)',
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'org',
        title: 'Headcount',
        description: 'Departments, groups and teams.',
        codeSnippet: '''
BuiSunburst<(String, double)>(
  data: BuiDataset.list(orgTree),
  path: (l) => l.\$1,
  value: (l) => l.\$2,
  root: 'Headcount',
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiSunburst<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(
                  const <(String, double)>[
                    ('Eng/Platform/Infra', 14),
                    ('Eng/Platform/Data', 9),
                    ('Eng/Product/Web', 18),
                    ('Eng/Product/Mobile', 11),
                    ('Eng/Product/Design', 6),
                    ('Sales/EMEA', 12),
                    ('Sales/Americas', 16),
                    ('Sales/APAC', 8),
                    ('Ops/Finance', 5),
                    ('Ops/People', 4),
                  ],
                  seed,
                  74,
                ),
              ),
              path: ((String, double) l) => l.$1,
              value: ((String, double) l) => l.$2,
              root: 'Headcount',
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'single_level',
        title: 'One level',
        description: 'A flat list makes a donut.',
        codeSnippet: '''
BuiSunburst<(String, double)>(
  data: BuiDataset.list(browsers),
  path: (l) => l.\$1,
  value: (l) => l.\$2,
  root: 'Browsers',
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiSunburst<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(
                  const <(String, double)>[
                    ('Chrome', 65),
                    ('Safari', 18),
                    ('Edge', 5),
                    ('Firefox', 3),
                    ('Other', 9),
                  ],
                  seed,
                  75,
                ),
              ),
              path: ((String, double) l) => l.$1,
              value: ((String, double) l) => l.$2,
              root: 'Browsers',
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'deep',
        title: 'Deep tree',
        description: 'Up to four levels with repeated paths summed.',
        codeSnippet: '''
BuiSunburst<(String, double)>(
  data: BuiDataset.list(deepLeaves),
  path: (l) => l.\$1,
  value: (l) => l.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const paths = <String>[
            'a/b/c/d',
            'a/b/c/e',
            'a/b/f',
            'a/g/h/i',
            'a/g/h/j',
            'a/g/k',
            'l/m/n',
            'l/m/o/p',
            'l/q',
            'r/s/t/u',
          ];
          final rows = <(String, double)>[
            for (var i = 0; i < 40; i++)
              (paths[i % 10], 1.0 + _galleryNoise(i, seed) * 10.0),
          ];
          return BuiSunburst<(String, double)>(
            data: BuiDataset<(String, double)>.list(rows),
            path: ((String, double) l) => l.$1,
            value: ((String, double) l) => l.$2,
          );
        },
      ),
      BuiChartExample(
        index: 7,
        id: 'sales',
        title: 'Revenue by city',
        description: 'Region, country and city.',
        codeSnippet: '''
BuiSunburst<(String, double)>(
  data: BuiDataset.list(cityRevenue),
  path: (l) => l.\$1,
  value: (l) => l.\$2,
  root: 'Revenue',
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiSunburst<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(
                  const <(String, double)>[
                    ('Europe/Germany/Berlin', 32),
                    ('Europe/Germany/Munich', 21),
                    ('Europe/France/Paris', 40),
                    ('Europe/France/Lyon', 12),
                    ('Americas/USA/New York', 55),
                    ('Americas/USA/Austin', 18),
                    ('Americas/Canada/Toronto', 22),
                    ('Asia/Japan/Tokyo', 47),
                    ('Asia/India/Bengaluru', 29),
                  ],
                  seed,
                  77,
                ),
              ),
              path: ((String, double) l) => l.$1,
              value: ((String, double) l) => l.$2,
              root: 'Revenue',
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'no_tooltip',
        title: 'No tooltip',
        description: 'Labels only.',
        codeSnippet: '''
BuiSunburst<(String, double)>(
  data: BuiDataset.list(repoFiles),
  path: (l) => l.\$1,
  value: (l) => l.\$2,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiSunburst<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(_kRepoDisk, seed, 78),
              ),
              path: ((String, double) l) => l.$1,
              value: ((String, double) l) => l.$2,
              tooltip: const BuiTooltipConfig.hidden(),
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'small',
        title: 'Small',
        description: 'Labels drop out as slices shrink.',
        defaultHeight: 200.0,
        codeSnippet: '''
BuiSunburst<(String, double)>(
  data: BuiDataset.list(repoFiles),
  path: (l) => l.\$1,
  value: (l) => l.\$2,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiSunburst<(String, double)>(
              data: BuiDataset<(String, double)>.list(
                _jitterMembers(_kRepoDisk, seed, 79),
              ),
              path: ((String, double) l) => l.$1,
              value: ((String, double) l) => l.$2,
            ),
      ),
    ],
  );
}

BuiChartSpec _buildSpiderSpec() {
  return BuiChartSpec(
    order: 57,
    slug: 'spider',
    name: 'Spider',
    tag: 'Spider',
    dartClassName: 'BuiSpider',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: _kFlowBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/profile.rs',
    doc: kDiagramsPolarSetsDocs['spider'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'compare',
        title: 'Three players',
        description:
            'Six skills per player on a 0–100 web; hover a spoke to compare.',
        codeSnippet: '''
BuiSpider<Player>(
  data: BuiDataset.list(players),
  axes: const ['Pace', 'Shooting', 'Passing', 'Dribbling', 'Defending', 'Physical'],
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  max: 100.0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSpider<_SeriesVec>(
          data: BuiDataset<_SeriesVec>.list(
            _jitterSeriesVec(_kPlayers, seed, clampMax: 100.0, salt: 80),
          ),
          axes: _kPlayerAxes,
          name: (_SeriesVec p) => p.name,
          value: (_SeriesVec p, int axis) => p.values[axis],
          max: 100.0,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'circles',
        title: 'Circular grid',
        description: 'One player on a circular grid.',
        codeSnippet: '''
BuiSpider<Player>(
  data: BuiDataset.list([players.first]),
  axes: playerAxes,
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  max: 100.0,
  grid: BuiSpiderGrid.circle,
  fillOpacity: 0.35,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSpider<_SeriesVec>(
          data: BuiDataset<_SeriesVec>.list(
            _jitterSeriesVec(
              <_SeriesVec>[_kPlayers.first],
              seed,
              clampMax: 100.0,
              salt: 81,
            ),
          ),
          axes: _kPlayerAxes,
          name: (_SeriesVec p) => p.name,
          value: (_SeriesVec p, int axis) => p.values[axis],
          max: 100.0,
          grid: BuiSpiderGrid.circle,
          fillOpacity: 0.35,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'legend_right',
        title: 'Legend on the right',
        description: 'Click a legend entry to hide or isolate a player.',
        codeSnippet: '''
BuiSpider<Player>(
  data: BuiDataset.list(players),
  axes: playerAxes,
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  levels: 4,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSpider<_SeriesVec>(
          data: BuiDataset<_SeriesVec>.list(
            _jitterSeriesVec(_kPlayers, seed, clampMax: 100.0, salt: 82),
          ),
          axes: _kPlayerAxes,
          name: (_SeriesVec p) => p.name,
          value: (_SeriesVec p, int axis) => p.values[axis],
          levels: 4,
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'phone_review',
        title: 'Phone review',
        description: 'Four phones rated 0–10 on five qualities.',
        codeSnippet: '''
BuiSpider<Rated>(
  data: BuiDataset.list(phones),
  axes: const ['Camera', 'Battery', 'Display', 'Speed', 'Value'],
  name: (r) => r.name,
  value: (r, axis) => r.scores[axis],
  max: 10.0,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSpider<_SeriesVec>(
          data: BuiDataset<_SeriesVec>.list(
            _jitterSeriesVec(_kPhones, seed, clampMax: 10.0, salt: 83),
          ),
          axes: _kPhoneAxes,
          name: (_SeriesVec r) => r.name,
          value: (_SeriesVec r, int axis) => r.values[axis],
          max: 10.0,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'phone_rings',
        title: 'Ten rings',
        description: 'A fine grid with bold outlines and light fill.',
        codeSnippet: '''
BuiSpider<Rated>(
  data: BuiDataset.list(phones),
  axes: phoneAxes,
  name: (r) => r.name,
  value: (r, axis) => r.scores[axis],
  max: 10.0,
  levels: 10,
  lineWidth: 4.0,
  fillOpacity: 0.08,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSpider<_SeriesVec>(
          data: BuiDataset<_SeriesVec>.list(
            _jitterSeriesVec(_kPhones, seed, clampMax: 10.0, salt: 84),
          ),
          axes: _kPhoneAxes,
          name: (_SeriesVec r) => r.name,
          value: (_SeriesVec r, int axis) => r.values[axis],
          max: 10.0,
          levels: 10,
          lineWidth: 4.0,
          fillOpacity: 0.08,
        ),
      ),
      BuiChartExample(
        index: 5,
        id: 'city_life',
        title: 'City life',
        description:
            'Three cities on a circular grid with the legend on the right.',
        codeSnippet: '''
BuiSpider<Rated>(
  data: BuiDataset.list(cities),
  axes: const ['Safety', 'Transit', 'Cost', 'Weather', 'Culture'],
  name: (r) => r.name,
  value: (r, axis) => r.scores[axis],
  max: 10.0,
  grid: BuiSpiderGrid.circle,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSpider<_SeriesVec>(
          data: BuiDataset<_SeriesVec>.list(
            _jitterSeriesVec(_kCities, seed, clampMax: 10.0, salt: 85),
          ),
          axes: _kCityAxes,
          name: (_SeriesVec r) => r.name,
          value: (_SeriesVec r, int axis) => r.values[axis],
          max: 10.0,
          grid: BuiSpiderGrid.circle,
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
        ),
      ),
      BuiChartExample(
        index: 6,
        id: 'auto_max',
        title: 'Automatic maximum',
        description: 'The rim follows the largest value, with three rings.',
        codeSnippet: '''
BuiSpider<Rated>(
  data: BuiDataset.list(cities),
  axes: cityAxes,
  name: (r) => r.name,
  value: (r, axis) => r.scores[axis],
  levels: 3,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSpider<_SeriesVec>(
          data: BuiDataset<_SeriesVec>.list(
            _jitterSeriesVec(_kCities, seed, salt: 86),
          ),
          axes: _kCityAxes,
          name: (_SeriesVec r) => r.name,
          value: (_SeriesVec r, int axis) => r.values[axis],
          levels: 3,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'no_tooltip',
        title: 'No tooltip',
        description: 'Hovering a spoke shows nothing.',
        codeSnippet: '''
BuiSpider<Player>(
  data: BuiDataset.list(players),
  axes: playerAxes,
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  max: 100.0,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSpider<_SeriesVec>(
          data: BuiDataset<_SeriesVec>.list(
            _jitterSeriesVec(_kPlayers, seed, clampMax: 100.0, salt: 87),
          ),
          axes: _kPlayerAxes,
          name: (_SeriesVec p) => p.name,
          value: (_SeriesVec p, int axis) => p.values[axis],
          max: 100.0,
          tooltip: const BuiTooltipConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'sparse',
        title: 'Sparse grid',
        description: 'Two rings, hairline outlines and no legend.',
        codeSnippet: '''
BuiSpider<Player>(
  data: BuiDataset.list(players),
  axes: playerAxes,
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  max: 100.0,
  levels: 2,
  lineWidth: 1.0,
  fillOpacity: 0.05,
  legend: const BuiLegendConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSpider<_SeriesVec>(
          data: BuiDataset<_SeriesVec>.list(
            _jitterSeriesVec(_kPlayers, seed, clampMax: 100.0, salt: 88),
          ),
          axes: _kPlayerAxes,
          name: (_SeriesVec p) => p.name,
          value: (_SeriesVec p, int axis) => p.values[axis],
          max: 100.0,
          levels: 2,
          lineWidth: 1.0,
          fillOpacity: 0.05,
          legend: const BuiLegendConfig.hidden(),
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'circles_right',
        title: 'Circles with legend',
        description: 'Eight circular rings and a right-hand legend.',
        codeSnippet: '''
BuiSpider<Player>(
  data: BuiDataset.list(players),
  axes: playerAxes,
  name: (p) => p.name,
  value: (p, axis) => p.stats[axis],
  max: 100.0,
  grid: BuiSpiderGrid.circle,
  levels: 8,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSpider<_SeriesVec>(
          data: BuiDataset<_SeriesVec>.list(
            _jitterSeriesVec(_kPlayers, seed, clampMax: 100.0, salt: 89),
          ),
          axes: _kPlayerAxes,
          name: (_SeriesVec p) => p.name,
          value: (_SeriesVec p, int axis) => p.values[axis],
          max: 100.0,
          grid: BuiSpiderGrid.circle,
          levels: 8,
          legend: const BuiLegendConfig.list(
            placement: BuiLegendPlacement.right,
          ),
        ),
      ),
    ],
  );
}

BuiChartSpec _buildNightingaleRoseSpec() {
  return BuiChartSpec(
    order: 58,
    slug: 'nightingale-rose',
    name: 'Nightingale Rose',
    tag: 'NightingaleRose',
    dartClassName: 'BuiNightingaleRose',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: _kFlowBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/profile.rs',
    doc: kDiagramsPolarSetsDocs['nightingale-rose'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'crimean_war',
        title: 'Causes of death',
        description:
            "Florence Nightingale's 1854–55 data: wedge area, not radius, grows with deaths; hover a month.",
        codeSnippet: '''
BuiNightingaleRose<Cause>(
  data: BuiDataset.list(crimeaCauses),
  sectors: const ['Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', 'Jan', 'Feb', 'Mar'],
  name: (c) => c.name,
  value: (c, month) => c.deaths[month],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiNightingaleRose<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(_kCrimeaDeaths, seed, salt: 90),
              ),
              sectors: _kCrimeaMonths,
              name: (_SeriesVec c) => c.name,
              value: (_SeriesVec c, int month) => c.values[month],
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'single',
        title: 'One cause',
        description: 'Deaths from disease alone, lighter and without a legend.',
        codeSnippet: '''
BuiNightingaleRose<Cause>(
  data: BuiDataset.list([crimeaCauses.first]),
  sectors: crimeaMonths,
  name: (c) => c.name,
  value: (c, month) => c.deaths[month],
  levels: 3,
  fillOpacity: 0.6,
  legend: const BuiLegendConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiNightingaleRose<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(
                  <_SeriesVec>[_kCrimeaDeaths.first],
                  seed,
                  salt: 91,
                ),
              ),
              sectors: _kCrimeaMonths,
              name: (_SeriesVec c) => c.name,
              value: (_SeriesVec c, int month) => c.values[month],
              levels: 3,
              fillOpacity: 0.6,
              legend: const BuiLegendConfig.hidden(),
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'dense_rings',
        title: 'Dense rings',
        description: 'Eight grid rings and solid wedges.',
        codeSnippet: '''
BuiNightingaleRose<Cause>(
  data: BuiDataset.list(crimeaCauses),
  sectors: crimeaMonths,
  name: (c) => c.name,
  value: (c, month) => c.deaths[month],
  levels: 8,
  fillOpacity: 1.0,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiNightingaleRose<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(_kCrimeaDeaths, seed, salt: 92),
              ),
              sectors: _kCrimeaMonths,
              name: (_SeriesVec c) => c.name,
              value: (_SeriesVec c, int month) => c.values[month],
              levels: 8,
              fillOpacity: 1.0,
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'rainfall',
        title: 'Monthly rainfall',
        description:
            'Three climates stacked per month, with the legend on the right.',
        codeSnippet: '''
BuiNightingaleRose<Series>(
  data: BuiDataset.list(rainfallByCity),
  sectors: calendarMonths,
  name: (s) => s.name,
  value: (s, month) => s.values[month],
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiNightingaleRose<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(
                  const <_SeriesVec>[
                    _SeriesVec('Seattle', <double>[
                      140,
                      95,
                      90,
                      60,
                      45,
                      35,
                      15,
                      20,
                      40,
                      80,
                      150,
                      160,
                    ]),
                    _SeriesVec('Mumbai', <double>[
                      3,
                      3,
                      3,
                      12,
                      40,
                      520,
                      710,
                      440,
                      320,
                      90,
                      25,
                      5,
                    ]),
                    _SeriesVec('Cairo', <double>[
                      5,
                      4,
                      3,
                      1,
                      0.5,
                      0,
                      0,
                      0,
                      0,
                      1,
                      3,
                      5,
                    ]),
                  ],
                  seed,
                  salt: 93,
                ),
              ),
              sectors: _kCalendarMonths,
              name: (_SeriesVec s) => s.name,
              value: (_SeriesVec s, int m) => s.values[m],
              legend: const BuiLegendConfig.list(
                placement: BuiLegendPlacement.right,
              ),
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'home_energy',
        title: 'Home energy',
        description: 'Heating, cooling and lighting through the year.',
        codeSnippet: '''
BuiNightingaleRose<Series>(
  data: BuiDataset.list(homeEnergy),
  sectors: calendarMonths,
  name: (s) => s.name,
  value: (s, month) => s.values[month],
  levels: 5,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiNightingaleRose<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(
                  const <_SeriesVec>[
                    _SeriesVec('Heating', <double>[
                      900,
                      820,
                      600,
                      380,
                      180,
                      40,
                      10,
                      10,
                      90,
                      330,
                      640,
                      880,
                    ]),
                    _SeriesVec('Cooling', <double>[
                      0,
                      0,
                      10,
                      40,
                      160,
                      380,
                      520,
                      480,
                      230,
                      40,
                      0,
                      0,
                    ]),
                    _SeriesVec('Lighting', <double>[
                      260,
                      220,
                      190,
                      150,
                      130,
                      110,
                      110,
                      130,
                      170,
                      210,
                      250,
                      280,
                    ]),
                  ],
                  seed,
                  salt: 94,
                ),
              ),
              sectors: _kCalendarMonths,
              name: (_SeriesVec s) => s.name,
              value: (_SeriesVec s, int m) => s.values[m],
              levels: 5,
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'weekdays',
        title: 'Weekday visits',
        description: 'Seven wedges for web and app traffic.',
        codeSnippet: '''
BuiNightingaleRose<Series>(
  data: BuiDataset.list(weekdayTraffic),
  sectors: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  name: (s) => s.name,
  value: (s, day) => s.values[day],
  fillOpacity: 0.7,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiNightingaleRose<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(
                  const <_SeriesVec>[
                    _SeriesVec('Web', <double>[
                      820,
                      910,
                      880,
                      930,
                      760,
                      420,
                      380,
                    ]),
                    _SeriesVec('App', <double>[
                      540,
                      560,
                      590,
                      610,
                      700,
                      880,
                      840,
                    ]),
                  ],
                  seed,
                  salt: 95,
                ),
              ),
              sectors: const <String>[
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat',
                'Sun',
              ],
              name: (_SeriesVec s) => s.name,
              value: (_SeriesVec s, int d) => s.values[d],
              fillOpacity: 0.7,
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'seasons',
        title: 'Seasonal sales',
        description: 'Four wedges, one per season.',
        codeSnippet: '''
BuiNightingaleRose<Series>(
  data: BuiDataset.list(seasonalSales),
  sectors: const ['Spring', 'Summer', 'Autumn', 'Winter'],
  name: (s) => s.name,
  value: (s, season) => s.values[season],
  levels: 3,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiNightingaleRose<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(
                  const <_SeriesVec>[
                    _SeriesVec('Coats', <double>[20, 5, 60, 140]),
                    _SeriesVec('Shorts', <double>[40, 120, 30, 5]),
                    _SeriesVec('Umbrellas', <double>[70, 30, 80, 50]),
                  ],
                  seed,
                  salt: 96,
                ),
              ),
              sectors: const <String>['Spring', 'Summer', 'Autumn', 'Winter'],
              name: (_SeriesVec s) => s.name,
              value: (_SeriesVec s, int sIdx) => s.values[sIdx],
              levels: 3,
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'capped',
        title: 'Fixed maximum',
        description: 'The rim fixed at a stacked total of 500.',
        codeSnippet: '''
BuiNightingaleRose<Cause>(
  data: BuiDataset.list(crimeaCauses),
  sectors: crimeaMonths,
  name: (c) => c.name,
  value: (c, month) => c.deaths[month],
  max: 500.0,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiNightingaleRose<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(_kCrimeaDeaths, seed, salt: 97),
              ),
              sectors: _kCrimeaMonths,
              name: (_SeriesVec c) => c.name,
              value: (_SeriesVec c, int m) => c.values[m],
              max: 500.0,
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'no_tooltip',
        title: 'No tooltip',
        description: 'Hovering a wedge shows nothing.',
        codeSnippet: '''
BuiNightingaleRose<Cause>(
  data: BuiDataset.list(crimeaCauses),
  sectors: crimeaMonths,
  name: (c) => c.name,
  value: (c, month) => c.deaths[month],
  tooltip: const BuiTooltipConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiNightingaleRose<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(_kCrimeaDeaths, seed, salt: 98),
              ),
              sectors: _kCrimeaMonths,
              name: (_SeriesVec c) => c.name,
              value: (_SeriesVec c, int m) => c.values[m],
              tooltip: const BuiTooltipConfig.hidden(),
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'emergency_calls',
        title: 'Emergency calls',
        description: 'Eight three-hour blocks, solid wedges and no legend.',
        codeSnippet: '''
BuiNightingaleRose<Series>(
  data: BuiDataset.list(emergencyCalls),
  sectors: const ['00–03', '03–06', '06–09', '09–12', '12–15', '15–18', '18–21', '21–24'],
  name: (s) => s.name,
  value: (s, block) => s.values[block],
  levels: 2,
  fillOpacity: 1.0,
  legend: const BuiLegendConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiNightingaleRose<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(
                  const <_SeriesVec>[
                    _SeriesVec('Calls', <double>[
                      12,
                      5,
                      18,
                      64,
                      92,
                      70,
                      55,
                      31,
                    ]),
                    _SeriesVec('Escalated', <double>[2, 1, 3, 9, 14, 10, 8, 5]),
                  ],
                  seed,
                  salt: 99,
                ),
              ),
              sectors: const <String>[
                '00–03',
                '03–06',
                '06–09',
                '09–12',
                '12–15',
                '15–18',
                '18–21',
                '21–24',
              ],
              name: (_SeriesVec s) => s.name,
              value: (_SeriesVec s, int b) => s.values[b],
              levels: 2,
              fillOpacity: 1.0,
              legend: const BuiLegendConfig.hidden(),
            ),
      ),
    ],
  );
}

BuiChartSpec _buildParallelCoordinatesSpec() {
  return BuiChartSpec(
    order: 59,
    slug: 'parallel-coordinates',
    name: 'Parallel Coordinates',
    tag: 'ParallelCoordinates',
    dartClassName: 'BuiParallelCoordinates',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: _kFlowBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/profile.rs',
    doc: kDiagramsPolarSetsDocs['parallel-coordinates'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'iris',
        title: 'Three species',
        description:
            'Each flower is one line across four measures, coloured by species; hover a line to read it.',
        codeSnippet: '''
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers),
  axes: const ['Sepal length', 'Sepal width', 'Petal length', 'Petal width'],
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiParallelCoordinates<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(_irisFlowers(seed)),
              axes: _kIrisAxes,
              name: (_SeriesVec f) => f.name,
              value: (_SeriesVec f, int a) => f.values[a],
              group: (_SeriesVec f) => f.group,
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'ungrouped',
        title: 'Twelve flowers',
        description: 'Without a group every line has its own colour.',
        codeSnippet: '''
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers.take(12).toList()),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  lineWidth: 2.0,
  lineOpacity: 0.9,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiParallelCoordinates<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _irisFlowers(seed).take(12).toList(),
              ),
              axes: _kIrisAxes,
              name: (_SeriesVec f) => f.name,
              value: (_SeriesVec f, int a) => f.values[a],
              lineWidth: 2.0,
              lineOpacity: 0.9,
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'dense',
        title: 'Dense lines',
        description: 'Ninety flowers drawn thin and faint to show the density.',
        codeSnippet: '''
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
  lineWidth: 1.0,
  lineOpacity: 0.25,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiParallelCoordinates<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(_irisFlowers(seed)),
              axes: _kIrisAxes,
              name: (_SeriesVec f) => f.name,
              value: (_SeriesVec f, int a) => f.values[a],
              group: (_SeriesVec f) => f.group,
              lineWidth: 1.0,
              lineOpacity: 0.25,
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'bold',
        title: 'Bold lines',
        description: 'Thirty flowers with thick, opaque lines.',
        codeSnippet: '''
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers.take(30).toList()),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
  lineWidth: 3.0,
  lineOpacity: 1.0,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiParallelCoordinates<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _irisFlowers(seed).take(30).toList(),
              ),
              axes: _kIrisAxes,
              name: (_SeriesVec f) => f.name,
              value: (_SeriesVec f, int a) => f.values[a],
              group: (_SeriesVec f) => f.group,
              lineWidth: 3.0,
              lineOpacity: 1.0,
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'no_legend',
        title: 'No legend',
        description: 'Species colours without a legend.',
        codeSnippet: '''
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
  legend: const BuiLegendConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiParallelCoordinates<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(_irisFlowers(seed)),
              axes: _kIrisAxes,
              name: (_SeriesVec f) => f.name,
              value: (_SeriesVec f, int a) => f.values[a],
              group: (_SeriesVec f) => f.group,
              legend: const BuiLegendConfig.hidden(),
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'no_tooltip',
        title: 'No tooltip',
        description: 'Hovering a line shows nothing.',
        codeSnippet: '''
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(flowers),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
  tooltip: const BuiTooltipConfig.hidden(),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiParallelCoordinates<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(_irisFlowers(seed)),
              axes: _kIrisAxes,
              name: (_SeriesVec f) => f.name,
              value: (_SeriesVec f, int a) => f.values[a],
              group: (_SeriesVec f) => f.group,
              tooltip: const BuiTooltipConfig.hidden(),
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'car_classes',
        title: 'Car classes',
        description:
            'Twelve cars across mileage, power, weight, acceleration and price.',
        codeSnippet: '''
BuiParallelCoordinates<Car>(
  data: BuiDataset.list(cars),
  axes: const ['MPG', 'Horsepower', 'Weight', '0–60 s', 'Price'],
  name: (c) => c.name,
  value: (c, axis) => c.specs[axis],
  group: (c) => c.carClass,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiParallelCoordinates<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(_kCars, seed, salt: 106),
              ),
              axes: _kCarAxes,
              name: (_SeriesVec c) => c.name,
              value: (_SeriesVec c, int a) => c.values[a],
              group: (_SeriesVec c) => c.group,
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'car_models',
        title: 'Car models',
        description: 'Every car in its own colour with thicker lines.',
        codeSnippet: '''
BuiParallelCoordinates<Car>(
  data: BuiDataset.list(cars),
  axes: carAxes,
  name: (c) => c.name,
  value: (c, axis) => c.specs[axis],
  lineWidth: 2.5,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiParallelCoordinates<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(_kCars, seed, salt: 107),
              ),
              axes: _kCarAxes,
              name: (_SeriesVec c) => c.name,
              value: (_SeriesVec c, int a) => c.values[a],
              lineWidth: 2.5,
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'cars_right',
        title: 'Legend on the right',
        description: 'Car classes with the legend beside the chart.',
        codeSnippet: '''
BuiParallelCoordinates<Car>(
  data: BuiDataset.list(cars),
  axes: carAxes,
  name: (c) => c.name,
  value: (c, axis) => c.specs[axis],
  group: (c) => c.carClass,
  lineOpacity: 0.9,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiParallelCoordinates<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _jitterSeriesVec(_kCars, seed, salt: 108),
              ),
              axes: _kCarAxes,
              name: (_SeriesVec c) => c.name,
              value: (_SeriesVec c, int a) => c.values[a],
              group: (_SeriesVec c) => c.group,
              lineOpacity: 0.9,
              legend: const BuiLegendConfig.list(
                placement: BuiLegendPlacement.right,
              ),
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'setosa',
        title: 'One species',
        description: 'Only Setosa, so every line shares a colour.',
        codeSnippet: '''
BuiParallelCoordinates<Flower>(
  data: BuiDataset.list(setosaFlowers),
  axes: irisAxes,
  name: (f) => f.id,
  value: (f, axis) => f.sizes[axis],
  group: (f) => f.species,
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiParallelCoordinates<_SeriesVec>(
              data: BuiDataset<_SeriesVec>.list(
                _irisFlowers(
                  seed,
                ).where((_SeriesVec f) => f.group == 'Setosa').toList(),
              ),
              axes: _kIrisAxes,
              name: (_SeriesVec f) => f.name,
              value: (_SeriesVec f, int a) => f.values[a],
              group: (_SeriesVec f) => f.group,
            ),
      ),
    ],
  );
}

BuiChartSpec _buildRadiationPatternSpec() {
  return BuiChartSpec(
    order: 69,
    slug: 'radiation-pattern',
    name: 'Radiation Pattern',
    tag: 'RadiationPattern',
    dartClassName: 'BuiRadiationPattern',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb: _kScienceBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/profile.rs',
    doc: kDiagramsPolarSetsDocs['radiation-pattern'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'antennas',
        title: 'Dipole and array',
        description:
            "Gain in dB against angle; the array's narrow main lobe and side lobes show clearly.",
        codeSnippet: '''
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiRadiationPattern<_LobeRow>(
              data: BuiDataset<_LobeRow>.list(_antennaLobes(seed)),
              angle: (_LobeRow l) => l.angle,
              series: <BuiTrendSeriesSpec<_LobeRow>>[
                BuiTrendSeriesSpec<_LobeRow>(
                  name: 'Dipole',
                  y: (_LobeRow l) => l.dipole,
                ),
                BuiTrendSeriesSpec<_LobeRow>(
                  name: '4-element array',
                  y: (_LobeRow l) => l.array,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 1,
        id: 'shallow',
        title: '20 dB range',
        description:
            'A shallower range and filled patterns for near-omnidirectional antennas.',
        codeSnippet: '''
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -20.0,
  levels: 4,
  fillOpacity: 0.25,
  series: [
    BuiTrendSeriesSpec(name: 'Omni', y: (l) => l.omni),
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiRadiationPattern<_LobeRow>(
              data: BuiDataset<_LobeRow>.list(_antennaLobes(seed)),
              angle: (_LobeRow l) => l.angle,
              min: -20.0,
              levels: 4,
              fillOpacity: 0.25,
              series: <BuiTrendSeriesSpec<_LobeRow>>[
                BuiTrendSeriesSpec<_LobeRow>(
                  name: 'Omni',
                  y: (_LobeRow l) => l.omni,
                ),
                BuiTrendSeriesSpec<_LobeRow>(
                  name: 'Dipole',
                  y: (_LobeRow l) => l.dipole,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 2,
        id: 'dipole_only',
        title: 'Dipole',
        description: 'A single figure-eight pattern from −30 to 0 dB.',
        codeSnippet: '''
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  max: 0.0,
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole, color: Color(0xFFD20F39)),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiRadiationPattern<_LobeRow>(
              data: BuiDataset<_LobeRow>.list(_antennaLobes(seed)),
              angle: (_LobeRow l) => l.angle,
              min: -30.0,
              max: 0.0,
              series: <BuiTrendSeriesSpec<_LobeRow>>[
                BuiTrendSeriesSpec<_LobeRow>(
                  name: 'Dipole',
                  y: (_LobeRow l) => l.dipole,
                  color: const Color(0xFFD20F39),
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 3,
        id: 'array_only',
        title: 'Array',
        description: 'The four-element array over 40 dB with four rings.',
        codeSnippet: '''
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -40.0,
  levels: 4,
  series: [
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array, color: Color(0xFF8839EF)),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiRadiationPattern<_LobeRow>(
              data: BuiDataset<_LobeRow>.list(_antennaLobes(seed)),
              angle: (_LobeRow l) => l.angle,
              min: -40.0,
              levels: 4,
              series: <BuiTrendSeriesSpec<_LobeRow>>[
                BuiTrendSeriesSpec<_LobeRow>(
                  name: '4-element array',
                  y: (_LobeRow l) => l.array,
                  color: const Color(0xFF8839EF),
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 4,
        id: 'filled',
        title: 'Filled lobes',
        description: 'fill_opacity 0.4 shades each pattern.',
        codeSnippet: '''
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  fillOpacity: 0.4,
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiRadiationPattern<_LobeRow>(
              data: BuiDataset<_LobeRow>.list(_antennaLobes(seed)),
              angle: (_LobeRow l) => l.angle,
              min: -30.0,
              fillOpacity: 0.4,
              series: <BuiTrendSeriesSpec<_LobeRow>>[
                BuiTrendSeriesSpec<_LobeRow>(
                  name: 'Dipole',
                  y: (_LobeRow l) => l.dipole,
                ),
                BuiTrendSeriesSpec<_LobeRow>(
                  name: '4-element array',
                  y: (_LobeRow l) => l.array,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 5,
        id: 'thick_lines',
        title: 'Thick lines',
        description:
            'line_width 3 for a dipole against an omnidirectional reference.',
        codeSnippet: '''
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  lineWidth: 3.0,
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: 'Omni', y: (l) => l.omni),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiRadiationPattern<_LobeRow>(
              data: BuiDataset<_LobeRow>.list(_antennaLobes(seed)),
              angle: (_LobeRow l) => l.angle,
              min: -30.0,
              lineWidth: 3.0,
              series: <BuiTrendSeriesSpec<_LobeRow>>[
                BuiTrendSeriesSpec<_LobeRow>(
                  name: 'Dipole',
                  y: (_LobeRow l) => l.dipole,
                ),
                BuiTrendSeriesSpec<_LobeRow>(
                  name: 'Omni',
                  y: (_LobeRow l) => l.omni,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 6,
        id: 'many_rings',
        title: 'Twelve rings',
        description: 'A 60 dB range with a fine grid.',
        codeSnippet: '''
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -60.0,
  levels: 12,
  series: [
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiRadiationPattern<_LobeRow>(
              data: BuiDataset<_LobeRow>.list(_antennaLobes(seed)),
              angle: (_LobeRow l) => l.angle,
              min: -60.0,
              levels: 12,
              series: <BuiTrendSeriesSpec<_LobeRow>>[
                BuiTrendSeriesSpec<_LobeRow>(
                  name: '4-element array',
                  y: (_LobeRow l) => l.array,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 7,
        id: 'legend_right',
        title: 'Legend on the right',
        description: 'Pattern names in a side legend.',
        codeSnippet: '''
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiRadiationPattern<_LobeRow>(
              data: BuiDataset<_LobeRow>.list(_antennaLobes(seed)),
              angle: (_LobeRow l) => l.angle,
              min: -30.0,
              legend: const BuiLegendConfig.list(
                placement: BuiLegendPlacement.right,
              ),
              series: <BuiTrendSeriesSpec<_LobeRow>>[
                BuiTrendSeriesSpec<_LobeRow>(
                  name: 'Dipole',
                  y: (_LobeRow l) => l.dipole,
                ),
                BuiTrendSeriesSpec<_LobeRow>(
                  name: '4-element array',
                  y: (_LobeRow l) => l.array,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 8,
        id: 'legend_hidden',
        title: 'No legend',
        description: 'Legend hidden.',
        codeSnippet: '''
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  legend: const BuiLegendConfig.hidden(),
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiRadiationPattern<_LobeRow>(
              data: BuiDataset<_LobeRow>.list(_antennaLobes(seed)),
              angle: (_LobeRow l) => l.angle,
              min: -30.0,
              legend: const BuiLegendConfig.hidden(),
              series: <BuiTrendSeriesSpec<_LobeRow>>[
                BuiTrendSeriesSpec<_LobeRow>(
                  name: 'Dipole',
                  y: (_LobeRow l) => l.dipole,
                ),
                BuiTrendSeriesSpec<_LobeRow>(
                  name: '4-element array',
                  y: (_LobeRow l) => l.array,
                ),
              ],
            ),
      ),
      BuiChartExample(
        index: 9,
        id: 'no_tooltip',
        title: 'No tooltip',
        description: 'Tooltip hidden.',
        codeSnippet: '''
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  tooltip: const BuiTooltipConfig.hidden(),
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)''',
        builder: (BuildContext _, {int seed = 0}) =>
            BuiRadiationPattern<_LobeRow>(
              data: BuiDataset<_LobeRow>.list(_antennaLobes(seed)),
              angle: (_LobeRow l) => l.angle,
              min: -30.0,
              tooltip: const BuiTooltipConfig.hidden(),
              series: <BuiTrendSeriesSpec<_LobeRow>>[
                BuiTrendSeriesSpec<_LobeRow>(
                  name: 'Dipole',
                  y: (_LobeRow l) => l.dipole,
                ),
                BuiTrendSeriesSpec<_LobeRow>(
                  name: '4-element array',
                  y: (_LobeRow l) => l.array,
                ),
              ],
            ),
      ),
    ],
  );
}

BuiChartSpec _buildSequenceLogoSpec() {
  return BuiChartSpec(
    order: 74,
    slug: 'sequence-logo',
    name: 'Sequence Logo',
    tag: 'SequenceLogo',
    dartClassName: 'BuiSequenceLogo',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/glyphs.rs',
    doc: kDiagramsPolarSetsDocs['sequence-logo'],
    examples: <BuiChartExample>[
      BuiChartExample(
        index: 0,
        id: 'tata_box',
        title: 'TATA box',
        description:
            'Letter height is frequency × information; a column carries up to 2 bits. Hover a letter.',
        defaultHeight: 240.0,
        codeSnippet: '''
BuiSequenceLogo<String>(
  data: BuiDataset.list(tataBoxReads),
  sequence: (r) => r,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSequenceLogo<String>(
          data: BuiDataset<String>.list(
            _motifReads(
              consensus: 'TATAAAAGGC',
              count: 60,
              mutationRate: 0.2,
              baseSeed: 1,
              userSeed: seed,
            ),
          ),
          sequence: (String r) => r,
        ),
      ),
      BuiChartExample(
        index: 1,
        id: 'probability',
        title: 'Probabilities',
        description: 'units Probability stacks raw frequencies to 1.',
        defaultHeight: 240.0,
        codeSnippet: '''
BuiSequenceLogo<String>(
  data: BuiDataset.list(tataBoxReads),
  sequence: (r) => r,
  units: BuiLogoUnits.probability,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSequenceLogo<String>(
          data: BuiDataset<String>.list(
            _motifReads(
              consensus: 'TATAAAAGGC',
              count: 60,
              mutationRate: 0.2,
              baseSeed: 1,
              userSeed: seed,
            ),
          ),
          sequence: (String r) => r,
          units: BuiLogoUnits.probability,
        ),
      ),
      BuiChartExample(
        index: 2,
        id: 'conserved',
        title: 'Conserved motif',
        description: 'Almost every column is near 2 bits.',
        defaultHeight: 240.0,
        codeSnippet: '''
BuiSequenceLogo<String>(
  data: BuiDataset.list(conservedReads),
  sequence: (r) => r,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSequenceLogo<String>(
          data: BuiDataset<String>.list(
            _motifReads(
              consensus: 'GATTACA',
              count: 40,
              mutationRate: 0.03,
              baseSeed: 2,
              userSeed: seed,
            ),
          ),
          sequence: (String r) => r,
        ),
      ),
      BuiChartExample(
        index: 3,
        id: 'variable',
        title: 'Variable sites',
        description: 'Heavy mutation leaves little information.',
        defaultHeight: 240.0,
        codeSnippet: '''
BuiSequenceLogo<String>(
  data: BuiDataset.list(variableReads),
  sequence: (r) => r,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSequenceLogo<String>(
          data: BuiDataset<String>.list(
            _motifReads(
              consensus: 'ACGTACGTACGT',
              count: 50,
              mutationRate: 0.55,
              baseSeed: 3,
              userSeed: seed,
            ),
          ),
          sequence: (String r) => r,
        ),
      ),
      BuiChartExample(
        index: 4,
        id: 'rna',
        title: 'RNA',
        description: 'U replaces T; the start codon stands out.',
        defaultHeight: 240.0,
        codeSnippet: '''
BuiSequenceLogo<String>(
  data: BuiDataset.list(const [
    'AUGGCU', 'AUGGCC', 'AUGGCA', 'AUGAAU', 'AUGGCU', 'AUGCCU',
  ]),
  sequence: (r) => r,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const base = <String>[
            'AUGGCU',
            'AUGGCC',
            'AUGGCA',
            'AUGAAU',
            'AUGGCU',
            'AUGCCU',
          ];
          final rows = seed == 0
              ? base
              : <String>[
                  ...base,
                  for (var i = 0; i < 4; i++)
                    BuiSeededRng(seed * 23 + i).pick(base),
                ];
          return BuiSequenceLogo<String>(
            data: BuiDataset<String>.list(rows),
            sequence: (String r) => r,
          );
        },
      ),
      BuiChartExample(
        index: 5,
        id: 'protein',
        title: 'Protein',
        description: 'Amino acids coloured by chemistry, up to 4.3 bits.',
        defaultHeight: 240.0,
        codeSnippet: '''
BuiSequenceLogo<String>(
  data: BuiDataset.list(const [
    'MKVLAAGIVG', 'MKVLSAGIVG', 'MRVLAAGLVG',
    'MKILAAGIVA', 'MKVLTAGIVG', 'MKVLAEGIVG',
  ]),
  sequence: (r) => r,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const base = <String>[
            'MKVLAAGIVG',
            'MKVLSAGIVG',
            'MRVLAAGLVG',
            'MKILAAGIVA',
            'MKVLTAGIVG',
            'MKVLAEGIVG',
          ];
          final rows = seed == 0
              ? base
              : <String>[
                  ...base,
                  for (var i = 0; i < 4; i++)
                    BuiSeededRng(seed * 29 + i).pick(base),
                ];
          return BuiSequenceLogo<String>(
            data: BuiDataset<String>.list(rows),
            sequence: (String r) => r,
          );
        },
      ),
      BuiChartExample(
        index: 6,
        id: 'numbered',
        title: 'Custom numbering',
        description: 'start −80 numbers positions from upstream.',
        defaultHeight: 220.0,
        codeSnippet: '''
BuiSequenceLogo<String>(
  data: BuiDataset.list(ccaatReads),
  sequence: (r) => r,
  start: -80,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSequenceLogo<String>(
          data: BuiDataset<String>.list(
            _motifReads(
              consensus: 'CCAAT',
              count: 30,
              mutationRate: 0.15,
              baseSeed: 4,
              userSeed: seed,
            ),
          ),
          sequence: (String r) => r,
          start: -80,
        ),
      ),
      BuiChartExample(
        index: 7,
        id: 'uncorrected',
        title: 'No small-sample correction',
        description: 'correction false with five reads.',
        defaultHeight: 220.0,
        codeSnippet: '''
BuiSequenceLogo<String>(
  data: BuiDataset.list(gcBoxReads),
  sequence: (r) => r,
  correction: false,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSequenceLogo<String>(
          data: BuiDataset<String>.list(
            _motifReads(
              consensus: 'GGGCGG',
              count: 5,
              mutationRate: 0.1,
              baseSeed: 5,
              userSeed: seed,
            ),
          ),
          sequence: (String r) => r,
          correction: false,
        ),
      ),
      BuiChartExample(
        index: 8,
        id: 'long',
        title: 'Long alignment',
        description: 'Position labels thin out to fit.',
        defaultHeight: 240.0,
        codeSnippet: '''
BuiSequenceLogo<String>(
  data: BuiDataset.list(longReads),
  sequence: (r) => r,
)''',
        builder: (BuildContext _, {int seed = 0}) => BuiSequenceLogo<String>(
          data: BuiDataset<String>.list(
            _motifReads(
              consensus: 'ATGCGTACGTTAGCCGATCGATTACGGCATGCA',
              count: 80,
              mutationRate: 0.25,
              baseSeed: 6,
              userSeed: seed,
            ),
          ),
          sequence: (String r) => r,
        ),
      ),
      BuiChartExample(
        index: 9,
        id: 'gaps',
        title: 'Gaps',
        description: 'Gap characters are skipped in the counts.',
        defaultHeight: 220.0,
        codeSnippet: '''
BuiSequenceLogo<String>(
  data: BuiDataset.list(const [
    'AC-GT', 'ACTGT', 'AC-GA', 'ACTGT', 'AC-GT', 'GCTGT',
  ]),
  sequence: (r) => r,
  alphabet: BuiLogoAlphabet.dna,
)''',
        builder: (BuildContext _, {int seed = 0}) {
          const base = <String>[
            'AC-GT',
            'ACTGT',
            'AC-GA',
            'ACTGT',
            'AC-GT',
            'GCTGT',
          ];
          final rows = seed == 0
              ? base
              : <String>[
                  ...base,
                  for (var i = 0; i < 4; i++)
                    BuiSeededRng(seed * 37 + i).pick(base),
                ];
          return BuiSequenceLogo<String>(
            data: BuiDataset<String>.list(rows),
            sequence: (String r) => r,
            alphabet: BuiLogoAlphabet.dna,
          );
        },
      ),
    ],
  );
}

final List<BuiChartSpec> _kSlice6Charts =
    List<BuiChartSpec>.unmodifiable(<BuiChartSpec>[
      _buildVennSpec(),
      _buildUpSetSpec(),
      _buildWarpedWaffleSpec(),
      _buildWordCloudSpec(),
      _buildChordDiagramSpec(),
      _buildCircosSpec(),
      _buildArcDiagramSpec(),
      _buildSunburstSpec(),
      _buildSpiderSpec(),
      _buildNightingaleRoseSpec(),
      _buildParallelCoordinatesSpec(),
      _buildRadiationPatternSpec(),
      _buildSequenceLogoSpec(),
    ]);

/// Returns all 13 [BuiChartSpec] entries (`130` live runnable examples) owned by
/// Slice 6 (`diagrams_polar_sets`).
List<BuiChartSpec> buildDiagramsPolarSetsCharts() => _kSlice6Charts;
