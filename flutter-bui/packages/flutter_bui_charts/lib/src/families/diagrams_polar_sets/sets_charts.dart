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

/// Internal parsed set-combination accumulator ported 1:1 from `Sets` in
/// `addons/bui-charts/src/derived/sets.rs`.
class _ParsedSets {
  _ParsedSets({required this.names, required this.combos});

  static _ParsedSets parse<T>({
    required List<T> rows,
    required String Function(T row) sets,
    double Function(T row)? value,
    required String separator,
  }) {
    final names = <String>[];
    final comboIndices = <int, int>{};
    final combos = <(int, double)>[];
    final sep = separator.isEmpty ? '&' : separator;

    for (final item in rows) {
      final amount = value != null ? value(item) : 1.0;
      if (!amount.isFinite || amount <= 0.0) continue;

      var mask = 0;
      for (final rawPart in sets(item).split(sep)) {
        final part = rawPart.trim();
        if (part.isEmpty) continue;
        var slot = names.indexOf(part);
        if (slot < 0) {
          names.add(part);
          slot = names.length - 1;
        }
        // Safe 52-bit bitmask across both Dart VM and Web JS numbers.
        if (slot < 52) {
          mask |= (1 << slot);
        }
      }
      if (mask == 0) continue;

      final existingIdx = comboIndices[mask];
      if (existingIdx != null) {
        final prev = combos[existingIdx];
        combos[existingIdx] = (mask, prev.$2 + amount);
      } else {
        comboIndices[mask] = combos.length;
        combos.add((mask, amount));
      }
    }

    return _ParsedSets(names: names, combos: combos);
  }

  final List<String> names;
  final List<(int, double)> combos;

  bool get isEmpty => names.isEmpty || combos.isEmpty;

  double sizeOf(int mask) {
    var total = 0.0;
    for (final combo in combos) {
      if ((combo.$1 & mask) == mask) {
        total += combo.$2;
      }
    }
    return total;
  }

  String labelOf(int mask, String joiner) {
    final parts = <String>[];
    for (var slot = 0; slot < names.length && slot < 52; slot++) {
      if ((mask & (1 << slot)) != 0) {
        parts.add(names[slot]);
      }
    }
    return parts.join(joiner);
  }
}

/// Exact lens overlap area of two circles with radii [a], [b] separated by [gap].
double _circleOverlapArea(double a, double b, double gap) {
  if (gap >= a + b) return 0.0;
  if (gap <= (a - b).abs()) {
    final m = math.min(a, b);
    return math.pi * m * m;
  }
  final x = (gap * gap + a * a - b * b) / (2.0 * gap * a);
  final y = (gap * gap + b * b - a * a) / (2.0 * gap * b);
  double part(double radius, double cosine) =>
      radius * radius * math.acos(cosine.clamp(-1.0, 1.0));
  final heron = (-gap + a + b) * (gap + a - b) * (gap - a + b) * (gap + a + b);
  final core = 0.5 * math.sqrt(math.max(0.0, heron));
  return part(a, x) + part(b, y) - core;
}

/// 60-step bisection solver finding center distance matching [shared] area.
double _circleSpacing(double a, double b, double shared) {
  if (shared <= 0.0) {
    return (a + b) * 1.08;
  }
  final minR = math.min(a, b);
  final target = math.min(shared, math.pi * minR * minR * 0.999);
  var low = (a - b).abs();
  var high = a + b;
  for (var i = 0; i < 60; i++) {
    final middle = (low + high) * 0.5;
    if (_circleOverlapArea(a, b, middle) > target) {
      low = middle;
    } else {
      high = middle;
    }
  }
  return (low + high) * 0.5;
}

/// Places area-proportional Euler circles (`place` in `derived/sets.rs`).
List<(double, double, double)> _placeEulerCircles(_ParsedSets sets) {
  final count = math.min(sets.names.length, 52);
  final radii = <double>[
    for (var slot = 0; slot < count; slot++)
      math.sqrt(sets.sizeOf(1 << slot) / math.pi),
  ];

  double targetGap(int a, int b) =>
      _circleSpacing(radii[a], radii[b], sets.sizeOf((1 << a) | (1 << b)));

  final circles = <(double, double, double)>[];
  for (var slot = 0; slot < count; slot++) {
    (double, double) spot;
    if (slot == 0) {
      spot = (0.0, 0.0);
    } else if (slot == 1) {
      spot = (targetGap(0, 1), 0.0);
    } else {
      var prevSum = 0.0;
      for (var i = 0; i < slot; i++) {
        prevSum += radii[i];
      }
      final span = prevSum * 2.0 + radii[slot] * 2.0;
      var bestPos = (0.0, 0.0);
      var bestError = double.infinity;
      for (var col = 0; col <= 60; col++) {
        final cx = span * (col / 60.0 - 0.5) * 2.0;
        for (var line = 0; line <= 60; line++) {
          final cy = span * (line / 60.0 - 0.5) * 2.0;
          var err = 0.0;
          for (var other = 0; other < circles.length; other++) {
            final dx = cx - circles[other].$1;
            final dy = cy - circles[other].$2;
            final dist = math.sqrt(dx * dx + dy * dy);
            final diff = dist - targetGap(other, slot);
            err += diff * diff;
          }
          if (err < bestError) {
            bestError = err;
            bestPos = (cx, cy);
          }
        }
      }
      spot = bestPos;
    }
    circles.add((spot.$1, spot.$2, radii[slot]));
  }
  return circles;
}

/// Rotated ellipse polygon used when 4-ellipse Venn layout is enabled.
List<Offset> _tiltedEllipse(
  Offset center,
  double rx,
  double ry,
  double angleRad, [
  int steps = 80,
]) {
  final cosA = math.cos(angleRad);
  final sinA = math.sin(angleRad);
  const tau = math.pi * 2.0;
  return <Offset>[
    for (var s = 0; s < steps; s++)
      () {
        final t = (tau * s) / steps;
        final lx = rx * math.cos(t);
        final ly = ry * math.sin(t);
        return Offset(
          center.dx + lx * cosA - ly * sinA,
          center.dy + lx * sinA + ly * cosA,
        );
      }(),
  ];
}

/// Area-proportional Venn / Euler diagram (`#41` `venn`, `<Venn>` in
/// `addons/bui-charts/src/derived/sets.rs`).
class BuiVenn<T> extends StatelessWidget {
  const BuiVenn({
    super.key,
    required this.data,
    required this.sets,
    this.value,
    this.separator = '&',
    this.fillOpacity = 0.25,
    this.fourEllipseMode = false,
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Venn chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final String Function(T row) sets;
  final double Function(T row)? value;
  final String separator;
  final double fillOpacity;
  final bool fourEllipseMode;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent(BuildContext context) {
    final parsed = _ParsedSets.parse<T>(
      rows: data.rows,
      sets: sets,
      value: value,
      separator: separator,
    );
    if (parsed.isEmpty) {
      return BuiSceneView(
        semanticLabel: semanticLabel,
        isEmpty: true,
        layout: (_) => BuiChartScene(),
      );
    }

    final circles = _placeEulerCircles(parsed);
    final resolvedLegend =
        normalizeRightLegend(legend) ?? const BuiLegendConfig.hidden();
    final clampedOpacity = fillOpacity.clamp(0.05, 1.0);

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary: '${parsed.names.length} sets',
      groups: parsed.names,
      legend: resolvedLegend,
      tooltip: tooltip,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final shown = <int>[
          for (var slot = 0; slot < circles.length; slot++)
            if (!frame.hidden.contains(slot)) slot,
        ];
        if (shown.isEmpty) return scene;

        var total = 0.0;
        for (final combo in parsed.combos) {
          total += combo.$2;
        }
        final safeTotal = total > 0.0 ? total : 1.0;

        if (fourEllipseMode && shown.length == 4) {
          // Classical 4-ellipse Venn arrangement guaranteeing all 15 regions.
          final cx = frame.width * 0.5;
          final cy = frame.height * 0.52;
          final unit = math.min(frame.width, frame.height) * 0.42;
          const specs = <(double, double, double)>[
            (-0.22, -0.06, -0.62),
            (0.22, -0.06, 0.62),
            (-0.10, 0.06, -0.62),
            (0.10, 0.06, 0.62),
          ];
          final rx = unit * 0.62;
          final ry = unit * 0.34;
          final polys = <List<Offset>>[];

          for (var idx = 0; idx < 4; idx++) {
            final slot = shown[idx];
            final spec = specs[idx];
            final color = frame.ink.colors.series(slot);
            final size = parsed.sizeOf(1 << slot);
            var only = 0.0;
            for (final c in parsed.combos) {
              if (c.$1 == (1 << slot)) only = c.$2;
            }
            final tip = scene.addNote(
              BuiSceneNote.simple(
                title: parsed.names[slot],
                accent: color,
                rows: <(Color?, String, String)>[
                  (null, 'Size', BuiChartFormat.trimmed(size)),
                  (null, 'Only this set', BuiChartFormat.trimmed(only)),
                  (
                    null,
                    'Share of all',
                    '${BuiChartFormat.fixed(size / safeTotal * 100.0, 1)}%',
                  ),
                ],
              ),
            );
            final center = Offset(cx + spec.$1 * unit, cy + spec.$2 * unit);
            final poly = _tiltedEllipse(center, rx, ry, spec.$3);
            polys.add(poly);
            scene.shapes.add(
              BuiSceneShape.filled(
                poly,
                color.withValues(alpha: clampedOpacity),
                tip: tip,
              ).outlined(color, 2.0),
            );
          }

          const samples = 84;
          final sums = <int, (double, double, double)>{};
          for (var col = 0; col < samples; col++) {
            final px = (col + 0.5) / samples * frame.width;
            for (var row = 0; row < samples; row++) {
              final py = (row + 0.5) / samples * frame.height;
              final pt = Offset(px, py);
              var mask = 0;
              for (var idx = 0; idx < 4; idx++) {
                if (BuiSceneGeom.inside(polys[idx], pt)) {
                  mask |= (1 << shown[idx]);
                }
              }
              if (mask == 0) continue;
              final prev = sums[mask];
              sums[mask] = prev == null
                  ? (px, py, 1.0)
                  : (prev.$1 + px, prev.$2 + py, prev.$3 + 1.0);
            }
          }
          var visibleMask = 0;
          for (final slot in shown) {
            visibleMask |= (1 << slot);
          }
          for (final entry in sums.entries) {
            var regionSum = 0.0;
            for (final combo in parsed.combos) {
              if ((combo.$1 & visibleMask) == entry.key) {
                regionSum += combo.$2;
              }
            }
            if (regionSum > 0.0) {
              final cnt = entry.value.$3;
              scene.addLabel(
                BuiChartFormat.trimmed(regionSum),
                Offset(
                  entry.value.$1 / cnt,
                  entry.value.$2 / cnt - BuiAxisLabelsLayout.textSize * 0.5,
                ),
                align: TextAlign.center,
                color: frame.ink.text,
              );
            }
          }
          return scene;
        }

        var left = double.infinity;
        var right = double.negativeInfinity;
        var top = double.infinity;
        var bottom = double.negativeInfinity;
        for (final slot in shown) {
          final c = circles[slot];
          if (c.$1 - c.$3 < left) left = c.$1 - c.$3;
          if (c.$1 + c.$3 > right) right = c.$1 + c.$3;
          if (c.$2 - c.$3 < top) top = c.$2 - c.$3;
          if (c.$2 + c.$3 > bottom) bottom = c.$2 + c.$3;
        }

        const margin = 28.0;
        final spanX = math.max(1e-6, right - left);
        final spanY = math.max(1e-6, bottom - top);
        final availW = math.max(8.0, frame.width - margin * 2.0);
        final availH = math.max(8.0, frame.height - margin * 2.0);
        final scale = math.min(availW / spanX, availH / spanY);
        final offsetX = (frame.width - spanX * scale) * 0.5 - left * scale;
        final offsetY = (frame.height - spanY * scale) * 0.5 - top * scale;

        Offset mapAt(double x, double y) =>
            Offset(x * scale + offsetX, y * scale + offsetY);

        final midX = (left + right) * 0.5;
        final midY = (top + bottom) * 0.5;

        for (final slot in shown) {
          final c = circles[slot];
          final color = frame.ink.colors.series(slot);
          final size = parsed.sizeOf(1 << slot);
          var only = 0.0;
          for (final combo in parsed.combos) {
            if (combo.$1 == (1 << slot)) {
              only = combo.$2;
              break;
            }
          }
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: parsed.names[slot],
              accent: color,
              rows: <(Color?, String, String)>[
                (null, 'Size', BuiChartFormat.trimmed(size)),
                (null, 'Only this set', BuiChartFormat.trimmed(only)),
                (
                  null,
                  'Share of all',
                  '${BuiChartFormat.fixed(size / safeTotal * 100.0, 1)}%',
                ),
              ],
            ),
          );
          final radiusPx = c.$3 * scale;
          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.ellipse(mapAt(c.$1, c.$2), (radiusPx, radiusPx), 96),
              color.withValues(alpha: clampedOpacity),
              tip: tip,
            ).outlined(color, 2.0),
          );

          final awayX = c.$1 - midX;
          final awayY = c.$2 - midY;
          final awayLen = math.sqrt(awayX * awayX + awayY * awayY);
          final dirX = awayLen > 1e-9 ? awayX / awayLen : 0.0;
          final dirY = awayLen > 1e-9 ? awayY / awayLen : -1.0;
          final labelReach = c.$3 + 14.0 / math.max(1e-6, scale);
          final edge = mapAt(
            c.$1 + dirX * labelReach,
            c.$2 + dirY * labelReach,
          );
          final align = dirX > 0.3
              ? TextAlign.left
              : (dirX < -0.3 ? TextAlign.right : TextAlign.center);
          scene.addLabel(
            parsed.names[slot],
            Offset(edge.dx, edge.dy - BuiAxisLabelsLayout.textSize * 0.5),
            align: align,
            color: color,
          );
        }

        const samples = 90;
        final sums = <int, (double, double, double)>{};
        for (var col = 0; col < samples; col++) {
          final px = left + spanX * (col + 0.5) / samples;
          for (var line = 0; line < samples; line++) {
            final py = top + spanY * (line + 0.5) / samples;
            var mask = 0;
            for (final slot in shown) {
              final c = circles[slot];
              final dx = px - c.$1;
              final dy = py - c.$2;
              if (dx * dx + dy * dy < c.$3 * c.$3) {
                mask |= (1 << slot);
              }
            }
            if (mask == 0) continue;
            final prev = sums[mask];
            sums[mask] = prev == null
                ? (px, py, 1.0)
                : (prev.$1 + px, prev.$2 + py, prev.$3 + 1.0);
          }
        }

        var visibleMask = 0;
        for (final slot in shown) {
          visibleMask |= (1 << slot);
        }
        for (final entry in sums.entries) {
          var regionValue = 0.0;
          for (final combo in parsed.combos) {
            if ((combo.$1 & visibleMask) == entry.key) {
              regionValue += combo.$2;
            }
          }
          if (regionValue > 0.0) {
            final cnt = entry.value.$3;
            final spot = mapAt(entry.value.$1 / cnt, entry.value.$2 / cnt);
            scene.addLabel(
              BuiChartFormat.trimmed(regionValue),
              Offset(spot.dx, spot.dy - BuiAxisLabelsLayout.textSize * 0.5),
              align: TextAlign.center,
              color: frame.ink.text,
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

/// UpSet set-intersection matrix & bar diagram (`#42` `upset`, `<UpSet>` in
/// `addons/bui-charts/src/derived/sets.rs`).
class BuiUpSet<T> extends StatelessWidget {
  const BuiUpSet({
    super.key,
    required this.data,
    required this.sets,
    this.value,
    this.separator = '&',
    this.maxIntersections = 20,
    this.minSize = 0.0,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'UpSet chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final String Function(T row) sets;
  final double Function(T row)? value;
  final String separator;
  final int maxIntersections;
  final double minSize;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent(BuildContext context) {
    final parsed = _ParsedSets.parse<T>(
      rows: data.rows,
      sets: sets,
      value: value,
      separator: separator,
    );
    final limit = math.max(1, maxIntersections);
    final order =
        <int>[
          for (var i = 0; i < parsed.combos.length; i++)
            if (parsed.combos[i].$2 >= minSize) i,
        ]..sort(
          (int a, int b) => parsed.combos[b].$2.compareTo(parsed.combos[a].$2),
        );
    if (order.length > limit) {
      order.removeRange(limit, order.length);
    }

    if (parsed.isEmpty || order.isEmpty) {
      return BuiSceneView(
        semanticLabel: semanticLabel,
        isEmpty: true,
        layout: (_) => BuiChartScene(),
      );
    }

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${parsed.names.length} sets, ${order.length} intersections',
      tooltip: tooltip,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final count = math.min(parsed.names.length, 52);
        final columns = order.length;
        if (count == 0 || columns == 0) return scene;

        const textSz = BuiAxisLabelsLayout.textSize;
        var maxNameW = 0.0;
        for (final name in parsed.names.take(count)) {
          final w = BuiSceneGeom.textWidth(
            name,
            textSz,
            metrics: frame.ink.metrics,
          );
          if (w > maxNameW) maxNameW = w;
        }
        final namesWidth = maxNameW + 12.0;
        final barsWidth = (frame.width * 0.16).clamp(40.0, 120.0);
        final left = math.min(frame.width * 0.55, barsWidth + namesWidth);
        final rowH = ((frame.height * 0.45) / count).clamp(10.0, 26.0);
        final matrixH = rowH * count;
        final topHeight = math.max(30.0, frame.height - matrixH - 12.0);
        final colWidth = math.max(2.0, (frame.width - left - 8.0) / columns);

        var tallest = 0.0;
        for (final comboIdx in order) {
          final v = parsed.combos[comboIdx].$2;
          if (v > tallest) tallest = v;
        }
        var total = 0.0;
        for (final combo in parsed.combos) {
          total += combo.$2;
        }
        final safeTotal = total > 0.0 ? total : 1.0;

        final barColor = frame.ink.colors.series(0);
        final setBarColor = frame.ink.colors.series(1);
        final base = topHeight + 4.0;

        var biggestSet = 0.0;
        for (var s = 0; s < count; s++) {
          final sz = parsed.sizeOf(1 << s);
          if (sz > biggestSet) biggestSet = sz;
        }

        for (var slot = 0; slot < count; slot++) {
          final y = base + rowH * slot;
          if (slot.isEven) {
            scene.shapes.add(
              BuiSceneShape.filled(
                BuiSceneGeom.rect(
                  left,
                  y,
                  math.max(1.0, frame.width - left - 8.0),
                  rowH,
                ),
                frame.ink.rule.withValues(alpha: frame.ink.rule.a * 0.5),
              ),
            );
          }
          final sz = parsed.sizeOf(1 << slot);
          final availSetBar = math.max(4.0, left - namesWidth - 8.0);
          final longPx = biggestSet > 0.0
              ? (sz / biggestSet) * availSetBar
              : 0.0;
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: parsed.names[slot],
              accent: setBarColor,
              rows: <(Color?, String, String)>[
                (null, 'Set size', BuiChartFormat.trimmed(sz)),
              ],
            ),
          );
          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.rect(
                (left - namesWidth) - longPx,
                y + rowH * 0.2,
                longPx,
                rowH * 0.6,
              ),
              setBarColor,
              tip: tip,
            ),
          );
          scene.addLabel(
            parsed.names[slot],
            Offset(left - 6.0, y + (rowH - textSz) * 0.5),
            align: TextAlign.right,
            color: frame.ink.text,
          );
        }

        for (var col = 0; col < columns; col++) {
          final combo = parsed.combos[order[col]];
          final mask = combo.$1;
          final val = combo.$2;
          final x = left + colWidth * col;
          final tall = tallest > 0.0
              ? (val / tallest) * math.max(4.0, topHeight - textSz - 6.0)
              : 0.0;
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: parsed.labelOf(mask, ' ∩ '),
              accent: barColor,
              rows: <(Color?, String, String)>[
                (null, 'Size', BuiChartFormat.trimmed(val)),
                (
                  null,
                  'Share of all',
                  '${BuiChartFormat.fixed(val / safeTotal * 100.0, 1)}%',
                ),
              ],
            ),
          );
          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.rect(
                x + colWidth * 0.15,
                topHeight - tall,
                colWidth * 0.7,
                tall,
              ),
              barColor,
              tip: tip,
            ),
          );
          final shownText = BuiChartFormat.trimmed(val);
          if (BuiSceneGeom.textWidth(
                shownText,
                textSz,
                metrics: frame.ink.metrics,
              ) <
              colWidth) {
            scene.addLabel(
              shownText,
              Offset(x + colWidth * 0.5, topHeight - tall - textSz - 2.0),
              align: TextAlign.center,
              color: frame.ink.muted,
            );
          }

          final dotR = math.min(rowH * 0.32, colWidth * 0.35);
          final members = <int>[
            for (var slot = 0; slot < count; slot++)
              if ((mask & (1 << slot)) != 0) slot,
          ];
          if (members.length >= 2) {
            double rowCenter(int s) => base + rowH * (s + 0.5);
            scene.shapes.add(
              BuiSceneShape.line(
                <Offset>[
                  Offset(x + colWidth * 0.5, rowCenter(members.first)),
                  Offset(x + colWidth * 0.5, rowCenter(members.last)),
                ],
                barColor,
                2.0,
                tip: tip,
              ),
            );
          }
          for (var slot = 0; slot < count; slot++) {
            final isMember = (mask & (1 << slot)) != 0;
            scene.shapes.add(
              BuiSceneShape.filled(
                BuiSceneGeom.ellipse(
                  Offset(x + colWidth * 0.5, base + rowH * (slot + 0.5)),
                  (dotR, dotR),
                  20,
                ),
                isMember ? barColor : frame.ink.rule,
                tip: isMember ? tip : null,
              ),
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
