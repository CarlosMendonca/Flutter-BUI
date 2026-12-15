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

/// Sequence alphabet for [BuiSequenceLogo] (`LogoAlphabet` in `derived/glyphs.rs`).
enum BuiLogoAlphabet { auto, dna, rna, protein }

/// Stack height unit for [BuiSequenceLogo] (`LogoUnits` in `derived/glyphs.rs`).
enum BuiLogoUnits { bits, probability }

const String _kDnaLetters = 'ACGT';
const String _kRnaLetters = 'ACGU';
const String _kProteinLetters = 'ACDEFGHIKLMNPQRSTVWY';

BuiLogoAlphabet _resolveAlphabet(
  BuiLogoAlphabet requested,
  List<String> sequences,
) {
  if (requested != BuiLogoAlphabet.auto) return requested;
  var allDna = true;
  var allRna = true;
  for (final seq in sequences) {
    for (var i = 0; i < seq.length; i++) {
      final code = seq.codeUnitAt(i);
      final isUpper = code >= 65 && code <= 90;
      if (!isUpper) continue;
      final ch = seq[i];
      if (!_kDnaLetters.contains(ch)) allDna = false;
      if (!_kRnaLetters.contains(ch)) allRna = false;
    }
  }
  if (allDna) return BuiLogoAlphabet.dna;
  if (allRna) return BuiLogoAlphabet.rna;
  return BuiLogoAlphabet.protein;
}

String _alphabetLetters(BuiLogoAlphabet alphabet) {
  switch (alphabet) {
    case BuiLogoAlphabet.dna:
    case BuiLogoAlphabet.auto:
      return _kDnaLetters;
    case BuiLogoAlphabet.rna:
      return _kRnaLetters;
    case BuiLogoAlphabet.protein:
      return _kProteinLetters;
  }
}

Color _nucleotideColor(String letter, Color fallback) {
  switch (letter) {
    case 'A':
      return const Color(0xFF40A02B);
    case 'C':
      return const Color(0xFF1E66F5);
    case 'G':
      return const Color(0xFFDF8E1D);
    case 'T':
    case 'U':
      return const Color(0xFFD20F39);
    default:
      return fallback;
  }
}

Color _residueColor(String letter, Color fallback) {
  switch (letter) {
    case 'S':
    case 'T':
    case 'Y':
    case 'N':
    case 'Q':
      return const Color(0xFF40A02B);
    case 'K':
    case 'R':
    case 'H':
      return const Color(0xFF1E66F5);
    case 'D':
    case 'E':
      return const Color(0xFFD20F39);
    case 'G':
    case 'P':
      return const Color(0xFF8839EF);
    case 'C':
      return const Color(0xFFDF8E1D);
    default:
      return fallback;
  }
}

List<(double, double)> _arcBand(
  double fromDeg,
  double toDeg,
  (double, double) innerRadii, {
  (double, double) outerRadii = const (0.5, 0.5),
  (double, double) center = const (0.5, 0.5),
  int steps = 24,
}) {
  List<(double, double)> sampleArc((double, double) radii) =>
      <(double, double)>[
        for (var s = 0; s <= steps; s++)
          () {
            final deg = fromDeg + (toDeg - fromDeg) * (s / steps);
            final rad = deg * math.pi / 180.0;
            return (
              center.$1 + radii.$1 * math.cos(rad),
              center.$2 - radii.$2 * math.sin(rad),
            );
          }(),
      ];
  return <(double, double)>[
    ...sampleArc(outerRadii),
    ...sampleArc(innerRadii).reversed,
  ];
}

List<(double, double)> _box(double x, double y, double w, double h) =>
    <(double, double)>[(x, y), (x + w, y), (x + w, y + h), (x, y + h)];

/// Normalized `[0..1] × [0..1]` vector glyph polygons (`(points, isHole)`) for
/// DNA, RNA, and all 20 protein amino-acid letters so every character stretches
/// cleanly to exact stack height without font-ascent padding distortion.
List<(List<(double, double)>, bool)>? _vectorGlyph(String letter) {
  const hollow = (0.30, 0.32);
  switch (letter) {
    case 'A':
      return <(List<(double, double)>, bool)>[
        (
          const <(double, double)>[
            (0.0, 1.0),
            (0.38, 0.0),
            (0.62, 0.0),
            (1.0, 1.0),
            (0.79, 1.0),
            (0.69, 0.72),
            (0.31, 0.72),
            (0.21, 1.0),
          ],
          false,
        ),
        (
          const <(double, double)>[(0.37, 0.56), (0.5, 0.2), (0.63, 0.56)],
          true,
        ),
      ];
    case 'C':
      return <(List<(double, double)>, bool)>[
        (_arcBand(42.0, 318.0, hollow), false),
      ];
    case 'D':
      return <(List<(double, double)>, bool)>[
        (
          <(double, double)>[
            (0.06, 0.0),
            (0.50, 0.0),
            for (var s = 0; s <= 16; s++)
              (
                0.50 + 0.46 * math.sin(math.pi * s / 16.0),
                0.50 - 0.50 * math.cos(math.pi * s / 16.0),
              ),
            (0.06, 1.0),
          ],
          false,
        ),
        (
          <(double, double)>[
            (0.26, 0.17),
            (0.48, 0.17),
            for (var s = 0; s <= 12; s++)
              (
                0.48 + 0.28 * math.sin(math.pi * s / 12.0),
                0.50 - 0.33 * math.cos(math.pi * s / 12.0),
              ),
            (0.26, 0.83),
          ],
          true,
        ),
      ];
    case 'E':
      return <(List<(double, double)>, bool)>[
        (_box(0.08, 0.0, 0.20, 1.0), false),
        (_box(0.08, 0.0, 0.84, 0.17), false),
        (_box(0.08, 0.42, 0.72, 0.16), false),
        (_box(0.08, 0.83, 0.84, 0.17), false),
      ];
    case 'F':
      return <(List<(double, double)>, bool)>[
        (_box(0.08, 0.0, 0.20, 1.0), false),
        (_box(0.08, 0.0, 0.84, 0.17), false),
        (_box(0.08, 0.43, 0.70, 0.16), false),
      ];
    case 'G':
      return <(List<(double, double)>, bool)>[
        (_arcBand(42.0, 330.0, hollow), false),
        (
          const <(double, double)>[
            (0.55, 0.50),
            (1.0, 0.50),
            (1.0, 0.86),
            (0.83, 0.86),
            (0.83, 0.64),
            (0.55, 0.64),
          ],
          false,
        ),
      ];
    case 'H':
      return <(List<(double, double)>, bool)>[
        (_box(0.06, 0.0, 0.20, 1.0), false),
        (_box(0.74, 0.0, 0.20, 1.0), false),
        (_box(0.06, 0.42, 0.88, 0.16), false),
      ];
    case 'I':
      return <(List<(double, double)>, bool)>[
        (_box(0.20, 0.0, 0.60, 0.16), false),
        (_box(0.40, 0.0, 0.20, 1.0), false),
        (_box(0.20, 0.84, 0.60, 0.16), false),
      ];
    case 'K':
      return <(List<(double, double)>, bool)>[
        (_box(0.08, 0.0, 0.20, 1.0), false),
        (
          const <(double, double)>[
            (0.26, 0.46),
            (0.74, 0.0),
            (0.96, 0.0),
            (0.44, 0.52),
          ],
          false,
        ),
        (
          const <(double, double)>[
            (0.36, 0.42),
            (0.96, 1.0),
            (0.72, 1.0),
            (0.26, 0.54),
          ],
          false,
        ),
      ];
    case 'L':
      return <(List<(double, double)>, bool)>[
        (_box(0.08, 0.0, 0.20, 1.0), false),
        (_box(0.08, 0.83, 0.84, 0.17), false),
      ];
    case 'M':
      return <(List<(double, double)>, bool)>[
        (
          const <(double, double)>[
            (0.04, 1.0),
            (0.04, 0.0),
            (0.26, 0.0),
            (0.50, 0.56),
            (0.74, 0.0),
            (0.96, 0.0),
            (0.96, 1.0),
            (0.77, 1.0),
            (0.77, 0.36),
            (0.56, 0.82),
            (0.44, 0.82),
            (0.23, 0.36),
            (0.23, 1.0),
          ],
          false,
        ),
      ];
    case 'N':
      return <(List<(double, double)>, bool)>[
        (
          const <(double, double)>[
            (0.06, 1.0),
            (0.06, 0.0),
            (0.27, 0.0),
            (0.74, 0.68),
            (0.74, 0.0),
            (0.94, 0.0),
            (0.94, 1.0),
            (0.73, 1.0),
            (0.26, 0.32),
            (0.26, 1.0),
          ],
          false,
        ),
      ];
    case 'P':
      return <(List<(double, double)>, bool)>[
        (_box(0.08, 0.0, 0.20, 1.0), false),
        (
          <(double, double)>[
            (0.26, 0.0),
            (0.58, 0.0),
            for (var s = 0; s <= 12; s++)
              (
                0.58 + 0.34 * math.sin(math.pi * s / 12.0),
                0.29 - 0.29 * math.cos(math.pi * s / 12.0),
              ),
            (0.26, 0.58),
          ],
          false,
        ),
        (
          <(double, double)>[
            (0.28, 0.16),
            (0.55, 0.16),
            for (var s = 0; s <= 10; s++)
              (
                0.55 + 0.17 * math.sin(math.pi * s / 10.0),
                0.29 - 0.13 * math.cos(math.pi * s / 10.0),
              ),
            (0.28, 0.42),
          ],
          true,
        ),
      ];
    case 'Q':
      return <(List<(double, double)>, bool)>[
        (
          _arcBand(
            0.0,
            360.0,
            (0.28, 0.30),
            outerRadii: (0.46, 0.46),
            center: (0.50, 0.47),
          ),
          false,
        ),
        (
          const <(double, double)>[
            (0.56, 0.66),
            (0.72, 0.56),
            (0.98, 0.96),
            (0.80, 1.0),
          ],
          false,
        ),
      ];
    case 'R':
      return <(List<(double, double)>, bool)>[
        ..._vectorGlyph('P')!,
        (
          const <(double, double)>[
            (0.46, 0.52),
            (0.66, 0.52),
            (0.95, 1.0),
            (0.73, 1.0),
          ],
          false,
        ),
      ];
    case 'S':
      return <(List<(double, double)>, bool)>[
        (
          _arcBand(
            30.0,
            270.0,
            (0.16, 0.11),
            outerRadii: (0.38, 0.26),
            center: (0.50, 0.27),
            steps: 18,
          ),
          false,
        ),
        (
          _arcBand(
            -150.0,
            90.0,
            (0.16, 0.11),
            outerRadii: (0.40, 0.26),
            center: (0.50, 0.73),
            steps: 18,
          ),
          false,
        ),
      ];
    case 'T':
      return <(List<(double, double)>, bool)>[
        (
          const <(double, double)>[
            (0.0, 0.0),
            (1.0, 0.0),
            (1.0, 0.17),
            (0.59, 0.17),
            (0.59, 1.0),
            (0.41, 1.0),
            (0.41, 0.17),
            (0.0, 0.17),
          ],
          false,
        ),
      ];
    case 'U':
      return <(List<(double, double)>, bool)>[
        (_arcBand(180.0, 360.0, hollow), false),
        (_box(0.0, 0.0, 0.20, 0.50), false),
        (_box(0.80, 0.0, 0.20, 0.50), false),
      ];
    case 'V':
      return <(List<(double, double)>, bool)>[
        (
          const <(double, double)>[
            (0.02, 0.0),
            (0.24, 0.0),
            (0.50, 0.74),
            (0.76, 0.0),
            (0.98, 0.0),
            (0.61, 1.0),
            (0.39, 1.0),
          ],
          false,
        ),
      ];
    case 'W':
      return <(List<(double, double)>, bool)>[
        (
          const <(double, double)>[
            (0.0, 0.0),
            (0.18, 0.0),
            (0.30, 0.70),
            (0.43, 0.12),
            (0.57, 0.12),
            (0.70, 0.70),
            (0.82, 0.0),
            (1.0, 0.0),
            (0.79, 1.0),
            (0.62, 1.0),
            (0.50, 0.44),
            (0.38, 1.0),
            (0.21, 1.0),
          ],
          false,
        ),
      ];
    case 'Y':
      return <(List<(double, double)>, bool)>[
        (
          const <(double, double)>[
            (0.02, 0.0),
            (0.25, 0.0),
            (0.50, 0.44),
            (0.75, 0.0),
            (0.98, 0.0),
            (0.60, 0.58),
            (0.60, 1.0),
            (0.40, 1.0),
            (0.40, 0.58),
          ],
          false,
        ),
      ];
    default:
      return null;
  }
}

class _LogoProfile {
  const _LogoProfile({
    required this.alphabet,
    required this.columns,
    required this.ceiling,
  });

  factory _LogoProfile.compute({
    required List<String> sequences,
    required BuiLogoAlphabet alphabet,
    required BuiLogoUnits units,
    required bool correction,
  }) {
    final resolvedAlphabet = _resolveAlphabet(alphabet, sequences);
    final letters = _alphabetLetters(resolvedAlphabet);
    final size = letters.length.toDouble();
    const log2 = math.ln2;
    final ceiling = units == BuiLogoUnits.bits ? (math.log(size) / log2) : 1.0;

    var maxLen = 0;
    for (final s in sequences) {
      if (s.length > maxLen) maxLen = s.length;
    }

    final columns = <List<(String, double, double)>>[];
    for (var pos = 0; pos < maxLen; pos++) {
      final counts = List<double>.filled(letters.length, 0.0);
      for (final seq in sequences) {
        if (pos >= seq.length) continue;
        final ch = seq[pos].toUpperCase();
        final slot = letters.indexOf(ch);
        if (slot >= 0) {
          counts[slot] += 1.0;
        }
      }
      var total = 0.0;
      for (final c in counts) {
        total += c;
      }
      if (total <= 0.0) {
        columns.add(const <(String, double, double)>[]);
        continue;
      }
      var entropy = 0.0;
      for (final c in counts) {
        if (c > 0.0) {
          final share = c / total;
          entropy -= share * (math.log(share) / log2);
        }
      }
      final smallSample = correction
          ? (size - 1.0) / (2.0 * math.ln2 * total)
          : 0.0;
      final info = math.max(0.0, ceiling - entropy - smallSample);

      final stack = <(String, double, double)>[];
      for (var slot = 0; slot < letters.length; slot++) {
        final c = counts[slot];
        if (c <= 0.0) continue;
        final share = c / total;
        final h = units == BuiLogoUnits.bits ? share * info : share;
        stack.add((letters[slot], share, h));
      }
      stack.sort(
        ((String, double, double) a, (String, double, double) b) =>
            a.$3.compareTo(b.$3),
      );
      columns.add(stack);
    }

    return _LogoProfile(
      alphabet: resolvedAlphabet,
      columns: columns,
      ceiling: ceiling,
    );
  }

  final BuiLogoAlphabet alphabet;
  final List<List<(String, double, double)>> columns;
  final double ceiling;
}

/// Shannon information-content / probability biological sequence logo (`#74`
/// `sequence-logo`, `<SequenceLogo>` in `addons/bui-charts/src/derived/glyphs.rs`).
class BuiSequenceLogo<T> extends StatelessWidget {
  const BuiSequenceLogo({
    super.key,
    required this.data,
    required this.sequence,
    this.alphabet = BuiLogoAlphabet.auto,
    this.units = BuiLogoUnits.bits,
    this.start = 1,
    this.correction = true,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Sequence Logo chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final String Function(T row) sequence;
  final BuiLogoAlphabet alphabet;
  final BuiLogoUnits units;
  final int start;
  final bool correction;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent(BuildContext context) {
    final sequences = <String>[
      for (final item in data.rows) sequence(item).toUpperCase(),
    ];
    final profile = _LogoProfile.compute(
      sequences: sequences,
      alphabet: alphabet,
      units: units,
      correction: correction,
    );
    if (sequences.isEmpty ||
        profile.columns.isEmpty ||
        profile.ceiling <= 0.0) {
      return BuiSceneView(
        semanticLabel: semanticLabel,
        isEmpty: true,
        layout: (_) => BuiChartScene(),
      );
    }

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${profile.columns.length} positions, ${sequences.length} sequences',
      tooltip: tooltip,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final area = BuiSceneArea.inset(frame.width, frame.height, const (
          40.0,
          10.0,
          10.0,
          24.0,
        ));
        final count = profile.columns.length;
        if (count == 0 || profile.ceiling <= 0.0) return scene;

        const textSz = BuiAxisLabelsLayout.textSize;
        final tickCount = units == BuiLogoUnits.bits
            ? math.max(1, profile.ceiling.ceil())
            : 4;
        for (var tick = 0; tick <= tickCount; tick++) {
          final val = profile.ceiling * (tick / tickCount);
          final y = area.bottom - area.height * (tick / tickCount);
          scene.shapes.add(
            BuiSceneShape.line(
              <Offset>[Offset(area.left - 4.0, y), Offset(area.left, y)],
              frame.ink.muted,
              1.0,
            ),
          );
          scene.addLabel(
            BuiChartFormat.fixed(val, units == BuiLogoUnits.bits ? 0 : 2),
            Offset(area.left - 6.0, y - textSz * 0.5),
            align: TextAlign.right,
            color: frame.ink.muted,
          );
        }

        scene.shapes.add(
          BuiSceneShape.line(
            <Offset>[
              Offset(area.left, area.top),
              Offset(area.left, area.bottom),
              Offset(area.right, area.bottom),
            ],
            frame.ink.muted,
            1.0,
          ),
        );

        final caption = units == BuiLogoUnits.bits ? 'bits' : 'p';
        scene.addLabel(caption, Offset(4.0, area.top), color: frame.ink.muted);

        final colWidth = area.width / count;
        final minLabelGap =
            BuiSceneGeom.textWidth('000', textSz, metrics: frame.ink.metrics) +
            4.0;
        final every = math.max(1, (minLabelGap / colWidth).ceil());
        final unitPx = area.height / profile.ceiling;

        for (var index = 0; index < count; index++) {
          final column = profile.columns[index];
          final left = area.left + colWidth * index + colWidth * 0.05;
          final span = colWidth * 0.9;
          var bottom = area.bottom;
          final posNumber = start + index;

          for (final entry in column) {
            final letter = entry.$1;
            final share = entry.$2;
            final heightVal = entry.$3;
            final tall = heightVal * unitPx;
            if (tall < 0.5) continue;
            final top = bottom - tall;
            final color = profile.alphabet == BuiLogoAlphabet.protein
                ? _residueColor(letter, frame.ink.text)
                : _nucleotideColor(letter, frame.ink.text);
            final tip = scene.addNote(
              BuiSceneNote.simple(
                title: '$letter at $posNumber',
                accent: color,
                rows: <(Color?, String, String)>[
                  (
                    null,
                    'Frequency',
                    '${BuiChartFormat.fixed(share * 100.0, 1)}%',
                  ),
                  (
                    null,
                    'Height',
                    '${BuiChartFormat.fixed(heightVal, 2)} $caption',
                  ),
                ],
              ),
            );

            final pieces = _vectorGlyph(letter);
            if (pieces != null) {
              for (final piece in pieces) {
                final pts = <Offset>[
                  for (final pt in piece.$1)
                    Offset(left + pt.$1 * span, top + pt.$2 * tall),
                ];
                scene.shapes.add(
                  BuiSceneShape.filled(
                    pts,
                    piece.$2 ? frame.ink.background : color,
                    tip: tip,
                  ),
                );
              }
            } else {
              scene.shapes.add(
                BuiSceneShape.filled(
                  BuiSceneGeom.rect(left, top, span, tall),
                  color.withValues(alpha: 0.18),
                  tip: tip,
                ),
              );
              final labelFont = math.min(tall, span * 1.3) * 0.85;
              if (labelFont > 6.0) {
                scene.addLabel(
                  letter,
                  Offset(left + span * 0.5, top + (tall - labelFont) * 0.5),
                  align: TextAlign.center,
                  size: labelFont,
                  color: color,
                );
              }
            }
            bottom = top;
          }

          if (index % every == 0) {
            scene.addLabel(
              '$posNumber',
              Offset(left + span * 0.5, area.bottom + 4.0),
              align: TextAlign.center,
              color: frame.ink.muted,
            );
          }
        }

        return scene;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) return _buildContent(context);
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext ctx, _) => _buildContent(ctx),
    );
  }
}
