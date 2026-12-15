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
import 'legend_layout_guard.dart';

/// Hamilton largest-remainder apportionment ported 1:1 from `apportion` in
/// `addons/bui-charts/src/derived/matrix.rs`.
List<int> _apportionCells(List<double> values, int totalCells) {
  var total = 0.0;
  for (final v in values) {
    if (v.isFinite && v > 0.0) total += v;
  }
  if (total <= 0.0 || totalCells <= 0) {
    return List<int>.filled(values.length, 0);
  }
  final exact = <double>[
    for (final v in values)
      (v.isFinite && v > 0.0) ? (v / total * totalCells) : 0.0,
  ];
  final counts = <int>[for (final s in exact) s.floor()];
  var used = 0;
  for (final c in counts) {
    used += c;
  }
  var rest = math.max(0, totalCells - used);
  final order = List<int>.generate(values.length, (int i) => i)
    ..sort((int a, int b) {
      final remA = exact[a] - exact[a].floorToDouble();
      final remB = exact[b] - exact[b].floorToDouble();
      return remB.compareTo(remA);
    });
  for (final idx in order) {
    if (rest == 0) break;
    if (exact[idx] > 0.0) {
      counts[idx]++;
      rest--;
    }
  }
  return counts;
}

/// Annular / polar cell-apportioned waffle chart (`#43` `warped-waffle`,
/// `<WarpedWaffle>` in `addons/bui-charts/src/derived/circular.rs`).
class BuiWarpedWaffle<T> extends StatelessWidget {
  const BuiWarpedWaffle({
    super.key,
    required this.data,
    required this.name,
    required this.value,
    this.rings = 5,
    this.sectors = 20,
    this.hole = 0.35,
    this.gap = 0.12,
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Warped Waffle chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) value;
  final int rings;
  final int sectors;
  final double hole;
  final double gap;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent(BuildContext context) {
    final rows = data.rows;
    final names = <String>[for (final r in rows) name(r)];
    final values = <double>[for (final r in rows) value(r)];
    var hasPositive = false;
    for (final v in values) {
      if (v.isFinite && v > 0.0) {
        hasPositive = true;
        break;
      }
    }
    if (rows.isEmpty || !hasPositive) {
      return BuiSceneView(
        semanticLabel: semanticLabel,
        isEmpty: true,
        layout: (_) => BuiChartScene(),
      );
    }

    final effRings = math.max(1, rings);
    final effSectors = math.max(1, sectors);
    final effHole = hole.clamp(0.0, 0.9);
    final effGap = gap.clamp(0.0, 0.8);

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${names.length} categories, ${effRings * effSectors} cells',
      groups: names,
      legend: normalizeRightLegend(legend),
      tooltip: tooltip,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final visible = <double>[
          for (var i = 0; i < values.length; i++)
            frame.hidden.contains(i)
                ? 0.0
                : (values[i].isFinite ? math.max(0.0, values[i]) : 0.0),
        ];
        final cells = effRings * effSectors;
        final counts = _apportionCells(visible, cells);
        var total = 0.0;
        for (final v in visible) {
          total += v;
        }
        final safeTotal = total > 0.0 ? total : 1.0;

        final center = Offset(frame.width * 0.5, frame.height * 0.5);
        final outer = math.max(
          10.0,
          math.min(frame.width, frame.height) * 0.5 - 8.0,
        );
        final inner = outer * effHole;
        final depth = (outer - inner) / effRings;
        const tau = math.pi * 2.0;
        final sectorWidth = tau / effSectors;

        final notes = <int>[
          for (var i = 0; i < names.length; i++)
            scene.addNote(
              BuiSceneNote.simple(
                title: names[i],
                accent: frame.ink.colors.series(i),
                rows: <(Color?, String, String)>[
                  (null, 'Value', BuiChartFormat.trimmed(visible[i])),
                  (
                    null,
                    'Share',
                    '${BuiChartFormat.fixed(visible[i] / safeTotal * 100.0, 1)}%',
                  ),
                  (null, 'Cells', '${counts[i]}'),
                ],
              ),
            ),
        ];

        final owners = List<int?>.filled(cells, null);
        var cursor = 0;
        for (var i = 0; i < counts.length; i++) {
          final cnt = counts[i];
          for (var k = 0; k < cnt && cursor < cells; k++) {
            owners[cursor++] = i;
          }
        }

        final pad = effGap * 0.5;
        for (var sector = 0; sector < effSectors; sector++) {
          final startA = sectorWidth * sector;
          final endA = sectorWidth * (sector + 1);
          for (var ring = 0; ring < effRings; ring++) {
            final owner = owners[sector * effRings + ring];
            final low = inner + depth * ring;
            final high = inner + depth * (ring + 1);
            final shrink = pad * depth;
            final spin = math.min(
              sectorWidth * 0.45,
              shrink / math.max(1.0, high),
            );
            final color = owner != null
                ? frame.ink.colors.series(owner)
                : frame.ink.rule;
            scene.shapes.add(
              BuiSceneShape.filled(
                BuiSceneGeom.wedge(
                  center,
                  (low + shrink * 0.5, high - shrink * 0.5),
                  (startA + spin * 0.5, endA - spin * 0.5),
                ),
                color,
                tip: owner != null ? notes[owner] : null,
              ).loose(shrink + 1.0),
            );
          }
        }

        var unhiddenTotal = 0.0;
        for (final v in values) {
          if (v.isFinite && v > 0.0) unhiddenTotal += v;
        }
        const textSz = BuiAxisLabelsLayout.textSize;
        if (inner > textSz * 2.0) {
          scene.addLabel(
            BuiChartFormat.trimmed(total),
            Offset(center.dx, center.dy - textSz),
            align: TextAlign.center,
            size: textSz + 2.0,
            color: frame.ink.text,
          );
          final caption = (total - unhiddenTotal).abs() < 1e-9
              ? 'total'
              : 'shown';
          if (BuiSceneGeom.textWidth(
                caption,
                textSz,
                metrics: frame.ink.metrics,
              ) <
              inner * 2.0) {
            scene.addLabel(
              caption,
              Offset(center.dx, center.dy + 2.0),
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

bool _aabbOverlaps(
  (double, double, double, double) a,
  (double, double, double, double) b,
) {
  return a.$1 < b.$1 + b.$3 &&
      b.$1 < a.$1 + a.$3 &&
      a.$2 < b.$2 + b.$4 &&
      b.$2 < a.$2 + a.$4;
}

/// Archimedean spiral collision-free word cloud (`#44` `word-cloud`,
/// `<WordCloud>` in `addons/bui-charts/src/derived/glyphs.rs`).
class BuiWordCloud<T> extends StatelessWidget {
  const BuiWordCloud({
    super.key,
    required this.data,
    required this.word,
    required this.weight,
    this.group,
    this.maxWords = 120,
    this.fontRange = const (11.0, 52.0),
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.zoom = BuiSceneZoomMode.wheel,
    this.semanticLabel = 'Word Cloud chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final String Function(T row) word;
  final double Function(T row) weight;
  final String Function(T row)? group;
  final int maxWords;
  final (double, double) fontRange;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent(BuildContext context) {
    final groups = <String>[];
    final entries = <(String, double, int)>[];
    for (final item in data.rows) {
      final w = weight(item);
      if (!w.isFinite || w <= 0.0) continue;
      final label = word(item);
      if (label.isEmpty) continue;
      var slot = 0;
      if (group != null) {
        final gName = group!(item);
        slot = groups.indexOf(gName);
        if (slot < 0) {
          groups.add(gName);
          slot = groups.length - 1;
        }
      }
      entries.add((label, w, slot));
    }

    if (entries.isEmpty) {
      return BuiSceneView(
        semanticLabel: semanticLabel,
        isEmpty: true,
        layout: (_) => BuiChartScene(),
      );
    }

    entries.sort(
      ((String, double, int) a, (String, double, int) b) =>
          b.$2.compareTo(a.$2),
    );
    final limit = math.max(1, maxWords);
    if (entries.length > limit) {
      entries.removeRange(limit, entries.length);
    }
    if (group == null) {
      for (var i = 0; i < entries.length; i++) {
        entries[i] = (entries[i].$1, entries[i].$2, i % 8);
      }
    }

    final smallest = math.min(fontRange.$1, fontRange.$2);
    final largest = math.max(fontRange.$1, fontRange.$2);

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary: '${entries.length} words',
      groups: groups,
      legend: normalizeRightLegend(legend),
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final shown = <(String, double, int)>[
          for (final entry in entries)
            if (group == null || !frame.hidden.contains(entry.$3)) entry,
        ];
        if (shown.isEmpty) return scene;

        var low = double.infinity;
        var high = double.negativeInfinity;
        for (final entry in shown) {
          if (entry.$2 < low) low = entry.$2;
          if (entry.$2 > high) high = entry.$2;
        }

        double fontSizeFor(double w) {
          final t = high > low ? math.sqrt((w - low) / (high - low)) : 1.0;
          return smallest + (largest - smallest) * t;
        }

        final firstWordWidth = BuiSceneGeom.textWidth(
          shown.first.$1,
          fontSizeFor(shown.first.$2) * 1.04,
          metrics: frame.ink.metrics,
        );
        final fit = firstWordWidth > 0.0
            ? math.min(1.0, (frame.width * 0.85) / firstWordWidth)
            : 1.0;

        final center = Offset(frame.width * 0.5, frame.height * 0.5);
        final aspect = (frame.width / math.max(1.0, frame.height)).clamp(
          0.5,
          3.0,
        );
        final placed = <(double, double, double, double)>[];
        final maxDim = math.max(frame.width, frame.height);

        for (final entry in shown) {
          final font = math.max(8.0, fontSizeFor(entry.$2) * fit);
          final boxW =
              BuiSceneGeom.textWidth(
                    entry.$1,
                    font,
                    metrics: frame.ink.metrics,
                  ) *
                  1.02 +
              2.0;
          final boxH = font * 1.10;

          (double, double)? spot;
          var t = 0.0;
          while (t < 400.0) {
            final radius = 2.2 * t;
            final x = center.dx + (radius * math.cos(t)) * aspect - boxW * 0.5;
            final y = center.dy + radius * math.sin(t) - boxH * 0.5;
            if (x < 0.0 ||
                y < 0.0 ||
                x + boxW > frame.width ||
                y + boxH > frame.height) {
              if (radius > maxDim) break;
            } else {
              final candidate = (x, y, boxW, boxH);
              var collides = false;
              for (final other in placed) {
                if (_aabbOverlaps(candidate, other)) {
                  collides = true;
                  break;
                }
              }
              if (!collides) {
                spot = (x, y);
                break;
              }
            }
            t += 0.12;
          }

          if (spot == null) continue;
          placed.add((spot.$1, spot.$2, boxW, boxH));
          final color = frame.ink.colors.series(entry.$3);
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: entry.$1,
              accent: color,
              rows: <(Color?, String, String)>[
                (null, 'Weight', BuiChartFormat.trimmed(entry.$2)),
              ],
            ),
          );
          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.rect(spot.$1, spot.$2, boxW, boxH),
              color.withValues(alpha: 0.0),
              tip: tip,
            ),
          );
          scene.addLabel(
            entry.$1,
            Offset(spot.$1 + boxW * 0.5, spot.$2 + (boxH - font) * 0.5),
            align: TextAlign.center,
            size: font,
            color: color,
          );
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
