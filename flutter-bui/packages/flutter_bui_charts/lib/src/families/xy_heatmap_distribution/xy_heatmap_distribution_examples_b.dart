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
import 'matrix_charts.dart';
import 'science_xy_charts.dart';

double _noise(int s) {
  final rng = BuiSeededRng(s * 2654435761);
  return rng.nextDouble();
}

double _normal(int s) {
  final a = math.max(1e-9, _noise(s * 2 + 1));
  final b = _noise(s * 2 + 2);
  return math.sqrt(-2.0 * math.log(a)) * math.cos(2.0 * math.pi * b);
}

// ---------------------------------------------------------------------------
// 7. Spectrogram — 10 runnable examples
// ---------------------------------------------------------------------------

@immutable
class _AudioSample {
  const _AudioSample({required this.time, required this.value});
  final double time;
  final double value;
}

List<_AudioSample> _buildChirp(double seconds, double rate, int seed) {
  final count = (seconds * rate).round();
  final baseFreq = 50.0 + (seed % 5) * 15.0;
  final humFreq = 120.0 + (seed % 3) * 20.0;
  final shift = seed * 4099;
  return List<_AudioSample>.generate(count, (int index) {
    final t = index / rate;
    final sweep = baseFreq + 350.0 * (t / seconds);
    final val =
        math.sin(2.0 * math.pi * sweep * t * 0.5) +
        0.5 * math.sin(2.0 * math.pi * humFreq * t) +
        0.2 * _normal(index + shift);
    return _AudioSample(time: t, value: val);
  });
}

List<BuiChartExample> buildSpectrogramExamples() {
  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'sweep',
      title: 'Rising tone',
      description:
          'A chirp from 50 to 400 Hz over a constant 120 Hz hum, in dB.',
      codeSnippet: '''BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiSpectrogram<_AudioSample>(
            data: BuiDataset.list(_buildChirp(2.0, 1000.0, seed)),
            x: (_AudioSample s) => s.time,
            value: (_AudioSample s) => s.value,
          ),
    ),
    BuiChartExample(
      index: 1,
      id: 'fine',
      title: 'Longer windows',
      description: '512-sample windows: sharper frequencies, blurrier time.',
      codeSnippet: '''BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 512,
  overlap: 0.75,
  scheme: BuiHeatmapScheme.viridis,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiSpectrogram<_AudioSample>(
            data: BuiDataset.list(_buildChirp(2.0, 1000.0, seed)),
            x: (_AudioSample s) => s.time,
            value: (_AudioSample s) => s.value,
            windowSize: 512,
            overlap: 0.75,
            scheme: BuiHeatmapScheme.viridis,
          ),
    ),
    BuiChartExample(
      index: 2,
      id: 'coarse',
      title: 'Short windows',
      description: '64-sample windows: sharper time, blurrier frequencies.',
      codeSnippet: '''BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 64,
  overlap: 0.0,
  scheme: BuiHeatmapScheme.inferno,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiSpectrogram<_AudioSample>(
            data: BuiDataset.list(_buildChirp(2.0, 1000.0, seed)),
            x: (_AudioSample s) => s.time,
            value: (_AudioSample s) => s.value,
            windowSize: 64,
            overlap: 0.0,
            scheme: BuiHeatmapScheme.inferno,
          ),
    ),
    BuiChartExample(
      index: 3,
      id: 'turbo',
      title: 'Turbo scheme',
      description:
          'The default window with a rainbow scheme that separates power levels.',
      codeSnippet: '''BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  scheme: BuiHeatmapScheme.turbo,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiSpectrogram<_AudioSample>(
            data: BuiDataset.list(_buildChirp(2.0, 1000.0, seed)),
            x: (_AudioSample s) => s.time,
            value: (_AudioSample s) => s.value,
            scheme: BuiHeatmapScheme.turbo,
          ),
    ),
    BuiChartExample(
      index: 4,
      id: 'burst',
      title: 'Half a second',
      description: 'A short capture with 128-sample windows.',
      codeSnippet: '''BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(0.5, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 128,
  scheme: BuiHeatmapScheme.cividis,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiSpectrogram<_AudioSample>(
            data: BuiDataset.list(_buildChirp(0.5, 1000.0, seed)),
            x: (_AudioSample s) => s.time,
            value: (_AudioSample s) => s.value,
            windowSize: 128,
            scheme: BuiHeatmapScheme.cividis,
          ),
    ),
    BuiChartExample(
      index: 5,
      id: 'audio_rate',
      title: '4 kHz sampling',
      description:
          'A higher sample rate with 1024-sample windows and 90% overlap.',
      codeSnippet: '''BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(1.0, 4000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 1024,
  overlap: 0.9,
  scheme: BuiHeatmapScheme.magma,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiSpectrogram<_AudioSample>(
            data: BuiDataset.list(_buildChirp(1.0, 4000.0, seed)),
            x: (_AudioSample s) => s.time,
            value: (_AudioSample s) => s.value,
            windowSize: 1024,
            overlap: 0.9,
            scheme: BuiHeatmapScheme.magma,
          ),
    ),
    BuiChartExample(
      index: 6,
      id: 'recording',
      title: 'Long recording',
      description: 'Six seconds at 500 Hz in greyscale.',
      codeSnippet: '''BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(6.0, 500.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  scheme: BuiHeatmapScheme.greys,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiSpectrogram<_AudioSample>(
            data: BuiDataset.list(_buildChirp(6.0, 500.0, seed)),
            x: (_AudioSample s) => s.time,
            value: (_AudioSample s) => s.value,
            scheme: BuiHeatmapScheme.greys,
          ),
    ),
    BuiChartExample(
      index: 7,
      id: 'blocks',
      title: 'No overlap',
      description:
          'Windows that do not repeat, so each time step shows as a block.',
      codeSnippet: '''BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 128,
  overlap: 0.0,
  scheme: BuiHeatmapScheme.blues,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiSpectrogram<_AudioSample>(
            data: BuiDataset.list(_buildChirp(2.0, 1000.0, seed)),
            x: (_AudioSample s) => s.time,
            value: (_AudioSample s) => s.value,
            windowSize: 128,
            overlap: 0.0,
            scheme: BuiHeatmapScheme.blues,
          ),
    ),
    BuiChartExample(
      index: 8,
      id: 'smooth',
      title: '95% overlap',
      description:
          'Nearly every sample starts a new window for a smooth picture.',
      codeSnippet: '''BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  overlap: 0.95,
  scheme: BuiHeatmapScheme.purples,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiSpectrogram<_AudioSample>(
            data: BuiDataset.list(_buildChirp(2.0, 1000.0, seed)),
            x: (_AudioSample s) => s.time,
            value: (_AudioSample s) => s.value,
            overlap: 0.95,
            scheme: BuiHeatmapScheme.purples,
          ),
    ),
    BuiChartExample(
      index: 9,
      id: 'resolved',
      title: 'Very long windows',
      description:
          '2048-sample windows resolve the hum and the sweep as separate lines.',
      codeSnippet: '''BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(4.0, 2000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 2048,
  scheme: BuiHeatmapScheme.plasma,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiSpectrogram<_AudioSample>(
            data: BuiDataset.list(_buildChirp(4.0, 2000.0, seed)),
            x: (_AudioSample s) => s.time,
            value: (_AudioSample s) => s.value,
            windowSize: 2048,
            scheme: BuiHeatmapScheme.plasma,
          ),
    ),
  ];
}

// ---------------------------------------------------------------------------
// 8. Attention Map — 10 runnable examples
// ---------------------------------------------------------------------------

List<double> _buildAttentionWeights(
  int size, {
  required bool causal,
  int seed = 0,
}) {
  final rng = BuiSeededRng(seed);
  final out = <double>[];
  for (var line = 0; line < size; line++) {
    final raw = <double>[];
    for (var col = 0; col < size; col++) {
      if (causal && col > line) {
        raw.add(0.0);
        continue;
      }
      final distance = (line - col).abs().toDouble();
      var w = math.exp(-distance * 0.6) + (col == 1 && line >= 2 ? 0.8 : 0.0);
      if (seed != 0) {
        w = math.max(0.02, w * rng.nextRange(0.7, 1.3));
      }
      raw.add(w);
    }
    final total = raw.fold<double>(0.0, (double a, double b) => a + b);
    for (final val in raw) {
      out.add(total > 0.0 ? val / total : 0.0);
    }
  }
  return out;
}

List<BuiChartExample> buildAttentionMapExamples() {
  const sentence = <String>['The', 'cat', 'sat', 'on', 'the', 'mat', '.'];

  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'self_attention',
      title: 'Self-attention',
      description:
          "Each token's attention over the sentence; values shown in the cells.",
      defaultHeight: 310.0,
      codeSnippet: '''BuiAttentionMap(
  tokens: ['The', 'cat', 'sat', 'on', 'the', 'mat', '.'],
  weights: weights,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiAttentionMap(
        tokens: sentence,
        weights: _buildAttentionWeights(7, causal: false, seed: seed),
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'causal',
      title: 'Causal mask',
      description: 'Tokens only attend to earlier tokens.',
      defaultHeight: 310.0,
      codeSnippet: '''BuiAttentionMap(
  tokens: sentence,
  weights: causalWeights,
  scheme: BuiHeatmapScheme.purples,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiAttentionMap(
        tokens: sentence,
        weights: _buildAttentionWeights(7, causal: true, seed: seed),
        scheme: BuiHeatmapScheme.purples,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'cross',
      title: 'Cross-attention',
      description: 'French queries attending to English keys.',
      codeSnippet: '''BuiAttentionMap(
  tokens: ['The', 'cat', 'is', 'sitting'],
  queries: ['Le', 'chat', 'est', 'assis'],
  weights: matrix,
  scheme: BuiHeatmapScheme.oranges,
)''',
      builder: (BuildContext context, {int seed = 0}) => const BuiAttentionMap(
        tokens: <String>['The', 'cat', 'is', 'sitting'],
        queries: <String>['Le', 'chat', 'est', 'assis'],
        weights: <double>[
          0.85,
          0.05,
          0.05,
          0.05,
          0.05,
          0.88,
          0.04,
          0.03,
          0.05,
          0.05,
          0.80,
          0.10,
          0.04,
          0.06,
          0.15,
          0.75,
        ],
        scheme: BuiHeatmapScheme.oranges,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'warm',
      title: 'Red scheme',
      description: 'The same self-attention in a warm sequential scheme.',
      defaultHeight: 310.0,
      codeSnippet: '''BuiAttentionMap(
  tokens: sentence,
  weights: weights,
  scheme: BuiHeatmapScheme.reds,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiAttentionMap(
        tokens: sentence,
        weights: _buildAttentionWeights(7, causal: false, seed: seed),
        scheme: BuiHeatmapScheme.reds,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'quiet',
      title: 'Without values',
      description: 'show_values off for a cleaner picture.',
      defaultHeight: 310.0,
      codeSnippet: '''BuiAttentionMap(
  tokens: sentence,
  weights: weights,
  scheme: BuiHeatmapScheme.viridis,
  showValues: false,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiAttentionMap(
        tokens: sentence,
        weights: _buildAttentionWeights(7, causal: false, seed: seed),
        scheme: BuiHeatmapScheme.viridis,
        showValues: false,
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'short',
      title: 'Four tokens',
      description: 'A tiny causal map with large cells.',
      codeSnippet: '''BuiAttentionMap(
  tokens: ['Yes', 'we', 'can', '!'],
  weights: weights,
  scheme: BuiHeatmapScheme.greens,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiAttentionMap(
        tokens: const <String>['Yes', 'we', 'can', '!'],
        weights: _buildAttentionWeights(4, causal: true, seed: seed),
        scheme: BuiHeatmapScheme.greens,
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'long',
      title: 'Thirteen tokens',
      description: 'Past 12 columns the values hide by themselves.',
      defaultHeight: 350.0,
      codeSnippet: '''BuiAttentionMap(
  tokens: thirteenTokens,
  weights: weights,
  scheme: BuiHeatmapScheme.cividis,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiAttentionMap(
        tokens: const <String>[
          'Attention',
          'is',
          'all',
          'you',
          'need',
          'to',
          'model',
          'long',
          'range',
          'links',
          'in',
          'a',
          'sequence',
        ],
        weights: _buildAttentionWeights(13, causal: true, seed: seed),
        scheme: BuiHeatmapScheme.cividis,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'labelled',
      title: 'Special tokens',
      description: 'A sentence pair with classification and separator tokens.',
      defaultHeight: 310.0,
      codeSnippet: '''BuiAttentionMap(
  tokens: ['[CLS]', 'good', 'movie', '[SEP]', 'bad', 'plot', '[SEP]'],
  weights: weights,
  scheme: BuiHeatmapScheme.magma,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiAttentionMap(
        tokens: const <String>[
          '[CLS]',
          'good',
          'movie',
          '[SEP]',
          'bad',
          'plot',
          '[SEP]',
        ],
        weights: _buildAttentionWeights(7, causal: false, seed: seed),
        scheme: BuiHeatmapScheme.magma,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'summary_queries',
      title: 'Two queries',
      description: 'A rectangular map: two summary queries over seven keys.',
      defaultHeight: 200.0,
      codeSnippet: '''BuiAttentionMap(
  tokens: ['Rain', 'fell', 'all', 'night', 'and', 'rivers', 'rose'],
  queries: ['[CLS]', '[SUM]'],
  weights: matrix,
  scheme: BuiHeatmapScheme.purples,
)''',
      builder: (BuildContext context, {int seed = 0}) => const BuiAttentionMap(
        tokens: <String>[
          'Rain',
          'fell',
          'all',
          'night',
          'and',
          'rivers',
          'rose',
        ],
        queries: <String>['[CLS]', '[SUM]'],
        weights: <double>[
          0.05,
          0.10,
          0.05,
          0.20,
          0.05,
          0.25,
          0.30,
          0.30,
          0.10,
          0.05,
          0.10,
          0.05,
          0.10,
          0.30,
        ],
        scheme: BuiHeatmapScheme.purples,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'alignment',
      title: 'German to English',
      description: 'Word alignment with a Turbo scheme.',
      defaultHeight: 250.0,
      codeSnippet: '''BuiAttentionMap(
  tokens: ['I', 'am', 'hungry', '.'],
  queries: ['Ich', 'habe', 'Hunger'],
  weights: matrix,
  scheme: BuiHeatmapScheme.turbo,
)''',
      builder: (BuildContext context, {int seed = 0}) => const BuiAttentionMap(
        tokens: <String>['I', 'am', 'hungry', '.'],
        queries: <String>['Ich', 'habe', 'Hunger'],
        weights: <double>[
          0.90,
          0.04,
          0.03,
          0.03,
          0.10,
          0.60,
          0.25,
          0.05,
          0.02,
          0.08,
          0.86,
          0.04,
        ],
        scheme: BuiHeatmapScheme.turbo,
      ),
    ),
  ];
}

// ---------------------------------------------------------------------------
// 9. Waffle — 10 runnable examples
// ---------------------------------------------------------------------------

List<(String, double)> _seedShares(List<(String, double)> base, int seed) {
  if (seed == 0) return base;
  final rng = BuiSeededRng(seed);
  return <(String, double)>[
    for (final (name, val) in base)
      (name, math.max(1.0, val * rng.nextRange(0.7, 1.35))),
  ];
}

List<BuiChartExample> buildWaffleExamples() {
  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'energy',
      title: 'Energy mix',
      description: '100 squares, one per percent, filled in order.',
      codeSnippet: '''BuiWaffle<(String, double)>(
  data: BuiDataset.list(energyMix),
  name: (s) => s.\$1,
  value: (s) => s.\$2,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiWaffle<(String, double)>(
            data: BuiDataset.list(
              _seedShares(const <(String, double)>[
                ('Solar', 31.0),
                ('Wind', 24.0),
                ('Hydro', 17.0),
                ('Gas', 19.0),
                ('Coal', 9.0),
              ], seed),
            ),
            name: ((String, double) s) => s.$1,
            value: ((String, double) s) => s.$2,
          ),
    ),
    BuiChartExample(
      index: 1,
      id: 'wide',
      title: '5 × 20',
      description: 'A wide grid for a survey result.',
      defaultHeight: 170.0,
      codeSnippet: '''BuiWaffle<(String, double)>(
  data: BuiDataset.list(survey),
  name: (s) => s.\$1,
  value: (s) => s.\$2,
  rows: 5,
  columns: 20,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiWaffle<(String, double)>(
            data: BuiDataset.list(
              _seedShares(const <(String, double)>[
                ('Yes', 62.0),
                ('No', 31.0),
                ('Undecided', 7.0),
              ], seed),
            ),
            name: ((String, double) s) => s.$1,
            value: ((String, double) s) => s.$2,
            rows: 5,
            columns: 20,
          ),
    ),
    BuiChartExample(
      index: 2,
      id: 'tight',
      title: 'Small gaps',
      description: 'Task status with almost no gap.',
      codeSnippet: '''BuiWaffle<(String, double)>(
  data: BuiDataset.list(tasks),
  name: (s) => s.\$1,
  value: (s) => s.\$2,
  gap: 0.04,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiWaffle<(String, double)>(
            data: BuiDataset.list(
              _seedShares(const <(String, double)>[
                ('Done', 46.0),
                ('In progress', 21.0),
                ('Blocked', 4.0),
                ('To do', 29.0),
              ], seed),
            ),
            name: ((String, double) s) => s.$1,
            value: ((String, double) s) => s.$2,
            gap: 0.04,
          ),
    ),
    BuiChartExample(
      index: 3,
      id: 'budget',
      title: 'Household budget',
      description: 'Seven categories with the legend on the right.',
      codeSnippet: '''BuiWaffle<(String, double)>(
  data: BuiDataset.list(budget),
  name: (s) => s.\$1,
  value: (s) => s.\$2,
  legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiWaffle<(String, double)>(
            data: BuiDataset.list(
              _seedShares(const <(String, double)>[
                ('Housing', 34.0),
                ('Food', 14.0),
                ('Transport', 12.0),
                ('Savings', 15.0),
                ('Leisure', 9.0),
                ('Health', 7.0),
                ('Other', 9.0),
              ], seed),
            ),
            name: ((String, double) s) => s.$1,
            value: ((String, double) s) => s.$2,
            legend: const BuiLegendConfig.list(
              placement: BuiLegendPlacement.right,
            ),
          ),
    ),
    BuiChartExample(
      index: 4,
      id: 'quiet',
      title: 'No legend or tooltip',
      description: 'Device split drawn as bare squares.',
      codeSnippet: '''BuiWaffle<(String, double)>(
  data: BuiDataset.list(devices),
  name: (s) => s.\$1,
  value: (s) => s.\$2,
  legend: BuiLegendConfig.hidden(),
  tooltip: BuiTooltipConfig.hidden(),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiWaffle<(String, double)>(
            data: BuiDataset.list(
              _seedShares(const <(String, double)>[
                ('Mobile', 58.0),
                ('Desktop', 37.0),
                ('Tablet', 5.0),
              ], seed),
            ),
            name: ((String, double) s) => s.$1,
            value: ((String, double) s) => s.$2,
            legend: const BuiLegendConfig.hidden(),
            tooltip: const BuiTooltipConfig.hidden(),
          ),
    ),
    BuiChartExample(
      index: 5,
      id: 'parliament',
      title: 'Seats',
      description: 'A 7 × 20 grid with 140 squares, one per seat.',
      defaultHeight: 224.0,
      codeSnippet: '''BuiWaffle<(String, double)>(
  data: BuiDataset.list(seats),
  name: (s) => s.\$1,
  value: (s) => s.\$2,
  rows: 7,
  columns: 20,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiWaffle<(String, double)>(
            data: BuiDataset.list(
              _seedShares(const <(String, double)>[
                ('Left', 41.0),
                ('Green', 18.0),
                ('Centre', 27.0),
                ('Right', 49.0),
                ('Other', 5.0),
              ], seed),
            ),
            name: ((String, double) s) => s.$1,
            value: ((String, double) s) => s.$2,
            rows: 7,
            columns: 20,
          ),
    ),
    BuiChartExample(
      index: 6,
      id: 'day',
      title: 'A day in hours',
      description: 'A 4 × 6 grid where each square is one hour.',
      defaultHeight: 256.0,
      codeSnippet: '''BuiWaffle<(String, double)>(
  data: BuiDataset.list(dayHours),
  name: (s) => s.\$1,
  value: (s) => s.\$2,
  rows: 4,
  columns: 6,
  gap: 0.2,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiWaffle<(String, double)>(
            data: BuiDataset.list(
              _seedShares(const <(String, double)>[
                ('Sleep', 8.0),
                ('Work', 9.0),
                ('Commute', 1.5),
                ('Meals', 2.0),
                ('Free time', 3.5),
              ], seed),
            ),
            name: ((String, double) s) => s.$1,
            value: ((String, double) s) => s.$2,
            rows: 4,
            columns: 6,
            gap: 0.2,
          ),
    ),
    BuiChartExample(
      index: 7,
      id: 'strip',
      title: 'Progress strip',
      description: 'A single row of twenty squares for 13 of 20 tests passed.',
      defaultHeight: 80.0,
      codeSnippet: '''BuiWaffle<(String, double)>(
  data: BuiDataset.list([('Complete', 13), ('Remaining', 7)]),
  name: (s) => s.\$1,
  value: (s) => s.\$2,
  rows: 1,
  columns: 20,
  gap: 0.25,
  legend: BuiLegendConfig.hidden(),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiWaffle<(String, double)>(
            data: BuiDataset.list(
              _seedShares(const <(String, double)>[
                ('Complete', 13.0),
                ('Remaining', 7.0),
              ], seed),
            ),
            name: ((String, double) s) => s.$1,
            value: ((String, double) s) => s.$2,
            rows: 1,
            columns: 20,
            gap: 0.25,
            legend: const BuiLegendConfig.hidden(),
          ),
    ),
    BuiChartExample(
      index: 8,
      id: 'dense',
      title: '20 × 20',
      description: '400 squares with a hair-thin gap for vaccination coverage.',
      defaultHeight: 350.0,
      codeSnippet: '''BuiWaffle<(String, double)>(
  data: BuiDataset.list(vaccination),
  name: (s) => s.\$1,
  value: (s) => s.\$2,
  rows: 20,
  columns: 20,
  gap: 0.02,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiWaffle<(String, double)>(
            data: BuiDataset.list(
              _seedShares(const <(String, double)>[
                ('Vaccinated', 71.0),
                ('Partly', 9.0),
                ('Unvaccinated', 20.0),
              ], seed),
            ),
            name: ((String, double) s) => s.$1,
            value: ((String, double) s) => s.$2,
            rows: 20,
            columns: 20,
            gap: 0.02,
          ),
    ),
    BuiChartExample(
      index: 9,
      id: 'airy',
      title: 'Wide gaps',
      description: 'Test results with gaps of 40% of a square.',
      codeSnippet: '''BuiWaffle<(String, double)>(
  data: BuiDataset.list(results),
  name: (s) => s.\$1,
  value: (s) => s.\$2,
  gap: 0.4,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiWaffle<(String, double)>(
            data: BuiDataset.list(
              _seedShares(const <(String, double)>[
                ('Pass', 83.0),
                ('Fail', 11.0),
                ('Skipped', 6.0),
              ], seed),
            ),
            name: ((String, double) s) => s.$1,
            value: ((String, double) s) => s.$2,
            gap: 0.4,
          ),
    ),
  ];
}

// ---------------------------------------------------------------------------
// 10. H-R Diagram — 11 runnable examples
// ---------------------------------------------------------------------------

@immutable
class _Star {
  const _Star({
    required this.kelvin,
    required this.luminosity,
    required this.radius,
  });

  final double kelvin;
  final double luminosity;
  final double radius;
}

List<_Star> _buildStars(int seed) {
  final shift = seed * 2027;
  final out = <_Star>[];
  for (var i = 0; i < 250; i++) {
    final t = 3000.0 + _noise(i + shift) * 27000.0;
    final lum =
        math.pow(t / 5800.0, 5.5) *
        math.pow(10.0, 0.3 * _normal(i + 300 + shift));
    final rad = math.max(0.1, math.sqrt(lum) / math.pow(t / 5800.0, 2));
    out.add(_Star(kelvin: t, luminosity: lum.toDouble(), radius: rad));
  }
  for (var i = 0; i < 40; i++) {
    final t = 3500.0 + _noise(i + 700 + shift) * 1500.0;
    final lum = 100.0 * math.pow(10.0, _noise(i + 800 + shift) * 2.5);
    final rad = math.sqrt(lum) / math.pow(t / 5800.0, 2);
    out.add(_Star(kelvin: t, luminosity: lum.toDouble(), radius: rad));
  }
  for (var i = 0; i < 30; i++) {
    final t = 8000.0 + _noise(i + 900 + shift) * 20000.0;
    final lum = 0.001 * math.pow(10.0, _noise(i + 950 + shift) * 1.5);
    out.add(_Star(kelvin: t, luminosity: lum.toDouble(), radius: 0.1));
  }
  return out;
}

List<BuiChartExample> buildHrDiagramExamples() {
  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'sky',
      title: 'Stars',
      description:
          'Hot stars on the left, bright stars on top, coloured by temperature: main sequence, giants and white dwarfs.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(_buildStars(seed)),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'sized',
      title: 'Sized by radius',
      description: 'Point size by stellar radius.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  radius: (s) => s.radius,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(_buildStars(seed)),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
        radius: (_Star s) => s.radius,
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'large_points',
      title: 'Large points',
      description: 'Bigger points for a sparse sky.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  pointSize: 9.0,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(_buildStars(seed)),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
        pointSize: 9.0,
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'small_points',
      title: 'Small points',
      description: 'Smaller points to separate crowded stars.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  pointSize: 2.5,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(_buildStars(seed)),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
        pointSize: 2.5,
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'no_tooltip',
      title: 'No tooltip',
      description: 'Tooltip hidden.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  tooltip: BuiTooltipConfig.hidden(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(_buildStars(seed)),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'sized_no_tooltip',
      title: 'Sized, no tooltip',
      description: 'Radius sizing without the tooltip.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  radius: (s) => s.radius,
  tooltip: BuiTooltipConfig.hidden(),
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(_buildStars(seed)),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
        radius: (_Star s) => s.radius,
        tooltip: const BuiTooltipConfig.hidden(),
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'main_sequence',
      title: 'Main sequence',
      description: 'Only the diagonal band of hydrogen-burning stars.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars.take(250).toList()),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(_buildStars(seed).take(250).toList()),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'giants',
      title: 'Red giants',
      description: 'Cool, luminous and very large stars.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars.skip(250).take(40).toList()),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  radius: (s) => s.radius,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(_buildStars(seed).skip(250).take(40).toList()),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
        radius: (_Star s) => s.radius,
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'white_dwarfs',
      title: 'White dwarfs',
      description: 'Hot but faint remnants below the main sequence.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars.skip(290).toList()),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  pointSize: 6.0,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(_buildStars(seed).skip(290).toList()),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
        pointSize: 6.0,
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'cool_stars',
      title: 'Cool stars',
      description: 'Only stars below 5000 K.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars.where((s) => s.kelvin < 5000).toList()),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(
          _buildStars(seed).where((_Star s) => s.kelvin < 5000.0).toList(),
        ),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
      ),
    ),
    BuiChartExample(
      index: 10,
      id: 'hot_stars',
      title: 'Hot stars',
      description: 'Stars above 10 000 K sized by radius.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiHrDiagram<Star>(
  data: BuiDataset.list(stars.where((s) => s.kelvin > 10000).toList()),
  temperature: (s) => s.kelvin,
  luminosity: (s) => s.luminosity,
  radius: (s) => s.radius,
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHrDiagram<_Star>(
        data: BuiDataset.list(
          _buildStars(seed).where((_Star s) => s.kelvin > 10000.0).toList(),
        ),
        temperature: (_Star s) => s.kelvin,
        luminosity: (_Star s) => s.luminosity,
        radius: (_Star s) => s.radius,
      ),
    ),
  ];
}

// ---------------------------------------------------------------------------
// 11. Ramachandran — 10 runnable examples
// ---------------------------------------------------------------------------

List<(double, double)> _buildProtein(int seed) {
  final shift = seed * 3571;
  return List<(double, double)>.generate(400, (int idx) {
    final (cPhi, cPsi) = switch (idx % 5) {
      0 || 1 => (-63.0, -43.0),
      2 || 3 => (-120.0, 130.0),
      _ => (60.0, 45.0),
    };
    return (
      cPhi + 12.0 * _normal(idx + shift),
      cPsi + 14.0 * _normal(idx + 2000 + shift),
    );
  });
}

List<(double, double)> _buildResidueCluster(
  int count,
  (double, double) centre,
  double spread,
  int baseSeed,
  int userSeed,
) {
  final shift = baseSeed + userSeed * 7919;
  return List<(double, double)>.generate(count, (int idx) {
    return (
      (centre.$1 + spread * _normal(shift + idx)).clamp(-180.0, 180.0),
      (centre.$2 + spread * _normal(shift + idx + 5000)).clamp(-180.0, 180.0),
    );
  });
}

List<BuiChartExample> buildRamachandranExamples() {
  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'backbone',
      title: 'Backbone angles',
      description: 'α-helix, β-sheet and left-handed clusters.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRamachandran<(double, double)>(
  data: BuiDataset.list(protein),
  phi: (r) => r.\$1,
  psi: (r) => r.\$2,
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiRamachandran<(double, double)>(
            data: BuiDataset.list(_buildProtein(seed)),
            phi: ((double, double) r) => r.$1,
            psi: ((double, double) r) => r.$2,
          ),
    ),
    BuiChartExample(
      index: 1,
      id: 'small_dots',
      title: 'Small points',
      description: 'Smaller points for dense data.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRamachandran<(double, double)>(
  data: BuiDataset.list(protein),
  phi: (r) => r.\$1,
  psi: (r) => r.\$2,
  pointSize: 2.5,
  color: Color(0xFF179299),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiRamachandran<(double, double)>(
            data: BuiDataset.list(_buildProtein(seed)),
            phi: ((double, double) r) => r.$1,
            psi: ((double, double) r) => r.$2,
            pointSize: 2.5,
            color: const Color(0xFF179299),
          ),
    ),
    BuiChartExample(
      index: 2,
      id: 'helix',
      title: 'α-helix only',
      description: 'A tight cluster near φ = −63°, ψ = −43°.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRamachandran<(double, double)>(
  data: BuiDataset.list(helixCluster),
  phi: (r) => r.\$1,
  psi: (r) => r.\$2,
  color: Color(0xFFD20F39),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiRamachandran<(double, double)>(
            data: BuiDataset.list(
              _buildResidueCluster(300, const (-63.0, -43.0), 8.0, 100, seed),
            ),
            phi: ((double, double) r) => r.$1,
            psi: ((double, double) r) => r.$2,
            color: const Color(0xFFD20F39),
          ),
    ),
    BuiChartExample(
      index: 3,
      id: 'sheet',
      title: 'β-sheet only',
      description: 'A looser cluster in the upper left.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRamachandran<(double, double)>(
  data: BuiDataset.list(sheetCluster),
  phi: (r) => r.\$1,
  psi: (r) => r.\$2,
  color: Color(0xFF1E66F5),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiRamachandran<(double, double)>(
            data: BuiDataset.list(
              _buildResidueCluster(300, const (-120.0, 130.0), 15.0, 200, seed),
            ),
            phi: ((double, double) r) => r.$1,
            psi: ((double, double) r) => r.$2,
            color: const Color(0xFF1E66F5),
          ),
    ),
    BuiChartExample(
      index: 4,
      id: 'left_handed',
      title: 'Left-handed helix',
      description: 'A rare cluster on the positive φ side.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRamachandran<(double, double)>(
  data: BuiDataset.list(leftHandedCluster),
  phi: (r) => r.\$1,
  psi: (r) => r.\$2,
  pointSize: 5.0,
  color: Color(0xFF8839EF),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiRamachandran<(double, double)>(
            data: BuiDataset.list(
              _buildResidueCluster(120, const (60.0, 45.0), 10.0, 300, seed),
            ),
            phi: ((double, double) r) => r.$1,
            psi: ((double, double) r) => r.$2,
            pointSize: 5.0,
            color: const Color(0xFF8839EF),
          ),
    ),
    BuiChartExample(
      index: 5,
      id: 'polyproline',
      title: 'Polyproline II',
      description: 'Extended chains near φ = −75°, ψ = 145°.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRamachandran<(double, double)>(
  data: BuiDataset.list(ppiiCluster),
  phi: (r) => r.\$1,
  psi: (r) => r.\$2,
  color: Color(0xFFFE640B),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiRamachandran<(double, double)>(
            data: BuiDataset.list(
              _buildResidueCluster(200, const (-75.0, 145.0), 9.0, 400, seed),
            ),
            phi: ((double, double) r) => r.$1,
            psi: ((double, double) r) => r.$2,
            color: const Color(0xFFFE640B),
          ),
    ),
    BuiChartExample(
      index: 6,
      id: 'disordered',
      title: 'Disordered region',
      description: 'Wide scatter with no preferred conformation.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRamachandran<(double, double)>(
  data: BuiDataset.list(disordered),
  phi: (r) => r.\$1,
  psi: (r) => r.\$2,
  pointSize: 2.0,
  color: Color(0xFF7C7F93),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiRamachandran<(double, double)>(
            data: BuiDataset.list(
              _buildResidueCluster(500, const (-90.0, 30.0), 60.0, 500, seed),
            ),
            phi: ((double, double) r) => r.$1,
            psi: ((double, double) r) => r.$2,
            pointSize: 2.0,
            color: const Color(0xFF7C7F93),
          ),
    ),
    BuiChartExample(
      index: 7,
      id: 'large',
      title: 'Large points',
      description: 'Bigger points to emphasise the clusters.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRamachandran<(double, double)>(
  data: BuiDataset.list(protein),
  phi: (r) => r.\$1,
  psi: (r) => r.\$2,
  pointSize: 7.0,
  color: Color(0xFF40A02B),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiRamachandran<(double, double)>(
            data: BuiDataset.list(_buildProtein(seed)),
            phi: ((double, double) r) => r.$1,
            psi: ((double, double) r) => r.$2,
            pointSize: 7.0,
            color: const Color(0xFF40A02B),
          ),
    ),
    BuiChartExample(
      index: 8,
      id: 'no_tooltip',
      title: 'No tooltip',
      description: 'Tooltip hidden.',
      defaultHeight: 340.0,
      codeSnippet: '''BuiRamachandran<(double, double)>(
  data: BuiDataset.list(protein),
  phi: (r) => r.\$1,
  psi: (r) => r.\$2,
  tooltip: BuiTooltipConfig.hidden(),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiRamachandran<(double, double)>(
            data: BuiDataset.list(_buildProtein(seed)),
            phi: ((double, double) r) => r.$1,
            psi: ((double, double) r) => r.$2,
            tooltip: const BuiTooltipConfig.hidden(),
          ),
    ),
    BuiChartExample(
      index: 9,
      id: 'compact',
      title: 'Compact',
      description: 'A shorter chart in a custom colour.',
      defaultHeight: 260.0,
      codeSnippet: '''BuiRamachandran<(double, double)>(
  data: BuiDataset.list(protein),
  phi: (r) => r.\$1,
  psi: (r) => r.\$2,
  pointSize: 3.0,
  color: Color(0xFFDF8E1D),
)''',
      builder: (BuildContext context, {int seed = 0}) =>
          BuiRamachandran<(double, double)>(
            data: BuiDataset.list(_buildProtein(seed)),
            phi: ((double, double) r) => r.$1,
            psi: ((double, double) r) => r.$2,
            pointSize: 3.0,
            color: const Color(0xFFDF8E1D),
          ),
    ),
  ];
}

// ---------------------------------------------------------------------------
// 12. Harker — 10 runnable examples
// ---------------------------------------------------------------------------

@immutable
class _RockSample {
  const _RockSample({
    required this.silica,
    required this.alumina,
    required this.iron,
    required this.magnesia,
    required this.lime,
    required this.soda,
    required this.potash,
  });

  final double silica;
  final double alumina;
  final double iron;
  final double magnesia;
  final double lime;
  final double soda;
  final double potash;
}

List<_RockSample> _buildVolcanicSuite(int seed) {
  final shift = seed * 1009;
  return List<_RockSample>.generate(60, (int idx) {
    final silica = 45.0 + _noise(idx + shift) * 30.0;
    double spread(int k) => 0.4 * _normal(idx * 7 + k + shift);
    return _RockSample(
      silica: silica,
      alumina: 18.0 - (silica - 45.0) * 0.12 + spread(1),
      iron: 12.0 - (silica - 45.0) * 0.35 + spread(2),
      magnesia: 9.0 - (silica - 45.0) * 0.28 + spread(3),
      lime: 11.0 - (silica - 45.0) * 0.33 + spread(4),
      soda: 2.5 + (silica - 45.0) * 0.04 + spread(5),
      potash: 0.5 + (silica - 45.0) * 0.12 + spread(6),
    );
  });
}

List<BuiChartExample> buildHarkerExamples() {
  return <BuiChartExample>[
    BuiChartExample(
      index: 0,
      id: 'volcanic',
      title: 'Volcanic suite',
      description: 'Six oxides against silica, one small plot each.',
      defaultHeight: 460.0,
      codeSnippet: '''BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  oxides: [
    BuiHarkerOxideSpec(name: 'Al₂O₃', value: (r) => r.alumina),
    BuiHarkerOxideSpec(name: 'FeO', value: (r) => r.iron),
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'CaO', value: (r) => r.lime),
    BuiHarkerOxideSpec(name: 'Na₂O', value: (r) => r.soda),
    BuiHarkerOxideSpec(name: 'K₂O', value: (r) => r.potash),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHarker<_RockSample>(
        data: BuiDataset.list(_buildVolcanicSuite(seed)),
        silica: (_RockSample r) => r.silica,
        oxides: <BuiHarkerOxideSpec<_RockSample>>[
          BuiHarkerOxideSpec<_RockSample>(
            name: 'Al₂O₃',
            value: (_RockSample r) => r.alumina,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'FeO',
            value: (_RockSample r) => r.iron,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'MgO',
            value: (_RockSample r) => r.magnesia,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'CaO',
            value: (_RockSample r) => r.lime,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'Na₂O',
            value: (_RockSample r) => r.soda,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'K₂O',
            value: (_RockSample r) => r.potash,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 1,
      id: 'two_columns',
      title: 'Two oxides',
      description: 'Two columns in a custom colour.',
      defaultHeight: 300.0,
      codeSnippet: '''BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 2,
  color: Color(0xFFD20F39),
  oxides: [
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'K₂O', value: (r) => r.potash),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHarker<_RockSample>(
        data: BuiDataset.list(_buildVolcanicSuite(seed)),
        silica: (_RockSample r) => r.silica,
        columns: 2,
        color: const Color(0xFFD20F39),
        oxides: <BuiHarkerOxideSpec<_RockSample>>[
          BuiHarkerOxideSpec<_RockSample>(
            name: 'MgO',
            value: (_RockSample r) => r.magnesia,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'K₂O',
            value: (_RockSample r) => r.potash,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 2,
      id: 'single',
      title: 'One oxide',
      description: 'A single plot of alumina against silica.',
      codeSnippet: '''BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 1,
  color: Color(0xFF179299),
  oxides: [BuiHarkerOxideSpec(name: 'Al₂O₃', value: (r) => r.alumina)],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHarker<_RockSample>(
        data: BuiDataset.list(_buildVolcanicSuite(seed)),
        silica: (_RockSample r) => r.silica,
        columns: 1,
        color: const Color(0xFF179299),
        oxides: <BuiHarkerOxideSpec<_RockSample>>[
          BuiHarkerOxideSpec<_RockSample>(
            name: 'Al₂O₃',
            value: (_RockSample r) => r.alumina,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 3,
      id: 'mafic_oxides',
      title: 'Mafic oxides',
      description:
          'FeO, MgO and CaO in three columns, all falling with silica.',
      codeSnippet: '''BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 3,
  color: Color(0xFF40A02B),
  oxides: [
    BuiHarkerOxideSpec(name: 'FeO', value: (r) => r.iron),
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'CaO', value: (r) => r.lime),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHarker<_RockSample>(
        data: BuiDataset.list(_buildVolcanicSuite(seed)),
        silica: (_RockSample r) => r.silica,
        columns: 3,
        color: const Color(0xFF40A02B),
        oxides: <BuiHarkerOxideSpec<_RockSample>>[
          BuiHarkerOxideSpec<_RockSample>(
            name: 'FeO',
            value: (_RockSample r) => r.iron,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'MgO',
            value: (_RockSample r) => r.magnesia,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'CaO',
            value: (_RockSample r) => r.lime,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 4,
      id: 'alkalis',
      title: 'Alkalis',
      description: 'Na₂O and K₂O rise with silica.',
      codeSnippet: '''BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 2,
  color: Color(0xFF8839EF),
  oxides: [
    BuiHarkerOxideSpec(name: 'Na₂O', value: (r) => r.soda),
    BuiHarkerOxideSpec(name: 'K₂O', value: (r) => r.potash),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHarker<_RockSample>(
        data: BuiDataset.list(_buildVolcanicSuite(seed)),
        silica: (_RockSample r) => r.silica,
        columns: 2,
        color: const Color(0xFF8839EF),
        oxides: <BuiHarkerOxideSpec<_RockSample>>[
          BuiHarkerOxideSpec<_RockSample>(
            name: 'Na₂O',
            value: (_RockSample r) => r.soda,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'K₂O',
            value: (_RockSample r) => r.potash,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 5,
      id: 'large_points',
      title: 'Large points',
      description: 'Bigger points for a small suite.',
      defaultHeight: 300.0,
      codeSnippet: '''BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 2,
  pointSize: 6.0,
  oxides: [
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'CaO', value: (r) => r.lime),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHarker<_RockSample>(
        data: BuiDataset.list(_buildVolcanicSuite(seed)),
        silica: (_RockSample r) => r.silica,
        columns: 2,
        pointSize: 6.0,
        oxides: <BuiHarkerOxideSpec<_RockSample>>[
          BuiHarkerOxideSpec<_RockSample>(
            name: 'MgO',
            value: (_RockSample r) => r.magnesia,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'CaO',
            value: (_RockSample r) => r.lime,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 6,
      id: 'small_points',
      title: 'Small points',
      description: 'Smaller points in a custom colour.',
      defaultHeight: 300.0,
      codeSnippet: '''BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 2,
  pointSize: 2.0,
  color: Color(0xFFFE640B),
  oxides: [
    BuiHarkerOxideSpec(name: 'FeO', value: (r) => r.iron),
    BuiHarkerOxideSpec(name: 'Al₂O₃', value: (r) => r.alumina),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHarker<_RockSample>(
        data: BuiDataset.list(_buildVolcanicSuite(seed)),
        silica: (_RockSample r) => r.silica,
        columns: 2,
        pointSize: 2.0,
        color: const Color(0xFFFE640B),
        oxides: <BuiHarkerOxideSpec<_RockSample>>[
          BuiHarkerOxideSpec<_RockSample>(
            name: 'FeO',
            value: (_RockSample r) => r.iron,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'Al₂O₃',
            value: (_RockSample r) => r.alumina,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 7,
      id: 'basalts',
      title: 'Basalts',
      description: 'Only samples below 55 wt% silica.',
      defaultHeight: 300.0,
      codeSnippet: '''BuiHarker<Rock>(
  data: BuiDataset.list(suite.where((r) => r.silica < 55).toList()),
  silica: (r) => r.silica,
  columns: 2,
  color: Color(0xFF1E66F5),
  oxides: [
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'CaO', value: (r) => r.lime),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHarker<_RockSample>(
        data: BuiDataset.list(
          _buildVolcanicSuite(
            seed,
          ).where((_RockSample r) => r.silica < 55.0).toList(),
        ),
        silica: (_RockSample r) => r.silica,
        columns: 2,
        color: const Color(0xFF1E66F5),
        oxides: <BuiHarkerOxideSpec<_RockSample>>[
          BuiHarkerOxideSpec<_RockSample>(
            name: 'MgO',
            value: (_RockSample r) => r.magnesia,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'CaO',
            value: (_RockSample r) => r.lime,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 8,
      id: 'rhyolites',
      title: 'Rhyolites',
      description: 'Only samples above 65 wt% silica.',
      defaultHeight: 300.0,
      codeSnippet: '''BuiHarker<Rock>(
  data: BuiDataset.list(suite.where((r) => r.silica > 65).toList()),
  silica: (r) => r.silica,
  columns: 2,
  color: Color(0xFFD20F39),
  oxides: [
    BuiHarkerOxideSpec(name: 'Na₂O', value: (r) => r.soda),
    BuiHarkerOxideSpec(name: 'K₂O', value: (r) => r.potash),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHarker<_RockSample>(
        data: BuiDataset.list(
          _buildVolcanicSuite(
            seed,
          ).where((_RockSample r) => r.silica > 65.0).toList(),
        ),
        silica: (_RockSample r) => r.silica,
        columns: 2,
        color: const Color(0xFFD20F39),
        oxides: <BuiHarkerOxideSpec<_RockSample>>[
          BuiHarkerOxideSpec<_RockSample>(
            name: 'Na₂O',
            value: (_RockSample r) => r.soda,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'K₂O',
            value: (_RockSample r) => r.potash,
          ),
        ],
      ),
    ),
    BuiChartExample(
      index: 9,
      id: 'four_columns',
      title: 'Four columns',
      description: 'Four oxides in a single row.',
      codeSnippet: '''BuiHarker<Rock>(
  data: BuiDataset.list(suite),
  silica: (r) => r.silica,
  columns: 4,
  oxides: [
    BuiHarkerOxideSpec(name: 'Al₂O₃', value: (r) => r.alumina),
    BuiHarkerOxideSpec(name: 'FeO', value: (r) => r.iron),
    BuiHarkerOxideSpec(name: 'MgO', value: (r) => r.magnesia),
    BuiHarkerOxideSpec(name: 'CaO', value: (r) => r.lime),
  ],
)''',
      builder: (BuildContext context, {int seed = 0}) => BuiHarker<_RockSample>(
        data: BuiDataset.list(_buildVolcanicSuite(seed)),
        silica: (_RockSample r) => r.silica,
        columns: 4,
        oxides: <BuiHarkerOxideSpec<_RockSample>>[
          BuiHarkerOxideSpec<_RockSample>(
            name: 'Al₂O₃',
            value: (_RockSample r) => r.alumina,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'FeO',
            value: (_RockSample r) => r.iron,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'MgO',
            value: (_RockSample r) => r.magnesia,
          ),
          BuiHarkerOxideSpec<_RockSample>(
            name: 'CaO',
            value: (_RockSample r) => r.lime,
          ),
        ],
      ),
    ),
  ];
}
