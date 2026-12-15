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

TextAlign _radialTextAlign(Offset at, Offset center) {
  if ((at.dx - center.dx).abs() < 4.0) return TextAlign.center;
  return at.dx > center.dx ? TextAlign.left : TextAlign.right;
}

String _shareLabel(double part, double whole) {
  if (whole > 0.0) {
    return '${BuiChartFormat.fixed(part / whole * 100.0, 1)}%';
  }
  return '–';
}

Color _shadeDepth(Color color, int depth) {
  if (depth <= 0) return color;
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness(math.min(0.85, hsl.lightness + 0.07 * depth))
      .toColor()
      .withValues(alpha: color.a);
}

List<Offset> _polarArc(
  Offset center,
  double radius,
  double startAngle,
  double endAngle,
) {
  const tau = math.pi * 2.0;
  final steps = math.max(
    2,
    (((endAngle - startAngle).abs() / tau) * 96.0).ceil(),
  );
  return <Offset>[
    for (var s = 0; s <= steps; s++)
      BuiSceneGeom.polar(
        center,
        radius,
        startAngle + (endAngle - startAngle) * (s / steps),
      ),
  ];
}

/// Directed / bidirectional flow chord diagram (`#49` `chord-diagram`,
/// `<ChordDiagram>` in `addons/bui-charts/src/derived/diagram.rs`).
class BuiChordDiagram extends StatelessWidget {
  const BuiChordDiagram({
    super.key,
    required this.names,
    required this.matrix,
    this.padAngle = 2.0,
    this.ribbonOpacity = 0.65,
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.zoom = BuiSceneZoomMode.wheel,
    this.semanticLabel = 'Chord Diagram chart',
    this.controller,
  });

  final List<String> names;
  final List<double> matrix;
  final double padAngle;
  final double ribbonOpacity;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  double _flow(int from, int to) {
    final idx = from * names.length + to;
    if (idx < 0 || idx >= matrix.length) return 0.0;
    final val = matrix[idx];
    return (val.isFinite && val > 0.0) ? val : 0.0;
  }

  @override
  Widget build(BuildContext context) {
    var anyFlow = false;
    for (var i = 0; i < names.length && !anyFlow; i++) {
      for (var j = 0; j < names.length; j++) {
        if (_flow(i, j) > 0.0) {
          anyFlow = true;
          break;
        }
      }
    }
    if (names.isEmpty || !anyFlow) {
      return BuiSceneView(
        semanticLabel: semanticLabel,
        isEmpty: true,
        layout: (_) => BuiChartScene(),
      );
    }

    final resolvedLegend =
        normalizeRightLegend(legend) ?? const BuiLegendConfig.hidden();
    final padRad = padAngle * math.pi / 180.0;
    final opacity = ribbonOpacity.clamp(0.05, 1.0);

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary: '${names.length} groups',
      groups: names,
      legend: resolvedLegend,
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final count = names.length;
        final shown = <int>[
          for (var g = 0; g < count; g++)
            if (!frame.hidden.contains(g)) g,
        ];
        if (shown.isEmpty) return scene;

        final totals = List<double>.filled(count, 0.0);
        var grand = 0.0;
        for (final from in shown) {
          var s = 0.0;
          for (final to in shown) {
            s += _flow(from, to);
          }
          totals[from] = s;
          grand += s;
        }
        if (grand <= 0.0) return scene;

        const tau = math.pi * 2.0;
        final center = Offset(frame.width * 0.5, frame.height * 0.5);
        final outer = math.max(
          12.0,
          math.min(frame.width, frame.height) * 0.5 - 36.0,
        );
        final inner = outer - 10.0;
        final pad = math.min(padRad, (tau / shown.length) * 0.5);
        final scale = (tau - pad * shown.length) / grand;

        final slots = <(int, int), (double, double)>{};
        var angle = 0.0;
        for (final group in shown) {
          final start = angle;
          for (final to in shown) {
            final span = _flow(group, to) * scale;
            slots[(group, to)] = (angle, angle + span);
            angle += span;
          }
          final color = frame.ink.colors.series(group);
          var incoming = 0.0;
          for (final from in shown) {
            incoming += _flow(from, group);
          }
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: names[group],
              accent: color,
              rows: <(Color?, String, String)>[
                (null, 'Out', BuiChartFormat.trimmed(totals[group])),
                (null, 'In', BuiChartFormat.trimmed(incoming)),
              ],
            ),
          );
          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.wedge(center, (inner, outer), (start, angle)),
              color,
              tip: tip,
            ),
          );
          final midAngle = (start + angle) * 0.5;
          final labelPos = BuiSceneGeom.polar(center, outer + 8.0, midAngle);
          scene.addLabel(
            names[group],
            Offset(
              labelPos.dx,
              labelPos.dy - BuiAxisLabelsLayout.textSize * 0.5,
            ),
            align: _radialTextAlign(labelPos, center),
            color: frame.ink.text,
          );
          angle += pad;
        }

        for (var idx = 0; idx < shown.length; idx++) {
          final a = shown[idx];
          for (var j = idx; j < shown.length; j++) {
            final b = shown[j];
            final there = _flow(a, b);
            final back = _flow(b, a);
            if (there + back <= 0.0) continue;

            final fromSlot = slots[(a, b)]!;
            final toSlot = slots[(b, a)]!;
            final points = <Offset>[
              ..._polarArc(center, inner, fromSlot.$1, fromSlot.$2),
              ...BuiSceneGeom.curve(
                BuiSceneGeom.polar(center, inner, fromSlot.$2),
                center,
                BuiSceneGeom.polar(center, inner, toSlot.$1),
                24,
              ).skip(1),
              ..._polarArc(center, inner, toSlot.$1, toSlot.$2).skip(1),
              ...BuiSceneGeom.curve(
                BuiSceneGeom.polar(center, inner, toSlot.$2),
                center,
                BuiSceneGeom.polar(center, inner, fromSlot.$1),
                24,
              ).skip(1),
            ];

            final source = there >= back ? a : b;
            final ribbonColor = frame.ink.colors.series(source);
            final tip = scene.addNote(
              BuiSceneNote.simple(
                title: '${names[a]} ↔ ${names[b]}',
                accent: ribbonColor,
                rows: <(Color?, String, String)>[
                  (
                    null,
                    '${names[a]} → ${names[b]}',
                    BuiChartFormat.trimmed(there),
                  ),
                  (
                    null,
                    '${names[b]} → ${names[a]}',
                    BuiChartFormat.trimmed(back),
                  ),
                ],
              ),
            );
            scene.shapes.add(
              BuiSceneShape.filled(
                points,
                ribbonColor.withValues(alpha: opacity),
                tip: tip,
              ),
            );
          }
        }

        return scene;
      },
    );
  }
}

/// Chord / point link between two ideogram segments in [BuiCircos] (`CircosLink`
/// in `addons/bui-charts/src/derived/circular.rs`).
@immutable
class BuiCircosLink {
  const BuiCircosLink({
    required this.source,
    required this.from,
    required this.target,
    required this.to,
    this.weight = 1.0,
  });

  final int source;
  final (double, double) from;
  final int target;
  final (double, double) to;
  final double weight;
}

/// Concentric track histogram bin in [BuiCircos] (`CircosBin` in `circular.rs`).
@immutable
class BuiCircosBin {
  const BuiCircosBin({
    required this.segment,
    required this.start,
    required this.end,
    required this.value,
  });

  final int segment;
  final double start;
  final double end;
  final double value;
}

/// Multi-track ideogram & genomic chord ring (`#50` `circos`, `<Circos>` in
/// `addons/bui-charts/src/derived/circular.rs`).
class BuiCircos extends StatelessWidget {
  const BuiCircos({
    super.key,
    required this.segments,
    this.links = const <BuiCircosLink>[],
    this.tracks = const <List<BuiCircosBin>>[],
    this.gap = 2.0,
    this.ticks,
    this.linkOpacity = 0.55,
    this.tooltip = const BuiTooltipConfig.single(),
    this.zoom = BuiSceneZoomMode.wheel,
    this.semanticLabel = 'Circos chart',
    this.controller,
  });

  final List<(String, double)> segments;
  final List<BuiCircosLink> links;
  final List<List<BuiCircosBin>> tracks;
  final double gap;
  final double? ticks;
  final double linkOpacity;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  static String _formatRange(double from, double to) =>
      '${BuiChartFormat.trimmed(from)}–${BuiChartFormat.trimmed(to)}';

  @override
  Widget build(BuildContext context) {
    var totalLen = 0.0;
    for (final seg in segments) {
      if (seg.$2.isFinite && seg.$2 > 0.0) {
        totalLen += seg.$2;
      }
    }
    if (segments.isEmpty || totalLen <= 0.0) {
      return BuiSceneView(
        semanticLabel: semanticLabel,
        isEmpty: true,
        layout: (_) => BuiChartScene(),
      );
    }

    final opacity = linkOpacity.clamp(0.05, 1.0);

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${segments.length} segments, ${tracks.length} tracks, ${links.length} links',
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final count = segments.length;
        const tau = math.pi * 2.0;
        final center = Offset(frame.width * 0.5, frame.height * 0.5);
        final outer = math.max(
          20.0,
          math.min(frame.width, frame.height) * 0.5 - 34.0,
        );
        final band = outer - 10.0;
        final gapRad = math.min((gap * math.pi) / 180.0, (tau / count) * 0.5);
        final unit = (tau - gapRad * count) / totalLen;

        final starts = <double>[];
        var angle = 0.0;
        for (var idx = 0; idx < count; idx++) {
          final seg = segments[idx];
          final segLen = seg.$2.isFinite ? math.max(0.0, seg.$2) : 0.0;
          starts.add(angle);
          final end = angle + segLen * unit;
          final color = frame.ink.colors.series(idx);
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: seg.$1,
              accent: color,
              rows: <(Color?, String, String)>[
                (null, 'Length', BuiChartFormat.trimmed(segLen)),
              ],
            ),
          );
          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.wedge(center, (band, outer), (angle, end)),
              color,
              tip: tip,
            ),
          );
          final labelPos = BuiSceneGeom.polar(
            center,
            outer + 14.0,
            (angle + end) * 0.5,
          );
          scene.addLabel(
            seg.$1,
            Offset(
              labelPos.dx,
              labelPos.dy - BuiAxisLabelsLayout.textSize * 0.5,
            ),
            align: _radialTextAlign(labelPos, center),
            color: frame.ink.text,
          );
          if (ticks != null && ticks! > 0.0) {
            final step = ticks!;
            var mark = step;
            while (mark < segLen) {
              final tickAngle = angle + mark * unit;
              scene.shapes.add(
                BuiSceneShape.line(
                  <Offset>[
                    BuiSceneGeom.polar(center, outer, tickAngle),
                    BuiSceneGeom.polar(center, outer + 4.0, tickAngle),
                  ],
                  frame.ink.muted,
                  1.0,
                ),
              );
              mark += step;
            }
          }
          angle = end + gapRad;
        }

        double? placeAngle(int segIdx, double pos) {
          if (segIdx < 0 || segIdx >= starts.length) return null;
          return starts[segIdx] + pos * unit;
        }

        final trackCount = tracks.length;
        final thickness = trackCount > 0
            ? math.min(34.0, (outer * 0.38) / trackCount)
            : 0.0;
        var inner = band - 4.0;
        for (var tIdx = 0; tIdx < trackCount; tIdx++) {
          final bins = tracks[tIdx];
          var peak = 0.0;
          for (final b in bins) {
            if (b.value.isFinite && b.value > peak) peak = b.value;
          }
          final base = inner - thickness;
          final trackColor = frame.ink.colors.series(count + tIdx);
          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.wedge(center, (base, inner - 1.0), (0.0, tau)),
              frame.ink.rule.withValues(alpha: frame.ink.rule.a * 0.35),
            ),
          );
          for (final bin in bins) {
            final fromA = placeAngle(bin.segment, bin.start);
            final toA = placeAngle(bin.segment, bin.end);
            if (fromA == null ||
                toA == null ||
                !bin.value.isFinite ||
                bin.value <= 0.0 ||
                peak <= 0.0) {
              continue;
            }
            final binHeight =
                (bin.value / peak) * math.max(1.0, thickness - 2.0);
            final tip = scene.addNote(
              BuiSceneNote.simple(
                title: segments[bin.segment].$1,
                accent: trackColor,
                rows: <(Color?, String, String)>[
                  (null, 'Range', _formatRange(bin.start, bin.end)),
                  (null, 'Value', BuiChartFormat.trimmed(bin.value)),
                ],
              ),
            );
            scene.shapes.add(
              BuiSceneShape.filled(
                BuiSceneGeom.wedge(
                  center,
                  (base, base + binHeight),
                  (fromA, math.max(toA, fromA + 0.002)),
                ),
                trackColor,
                tip: tip,
              ),
            );
          }
          inner = base - 3.0;
        }

        final reach = math.max(4.0, inner - 2.0);
        var widest = 0.0;
        for (final l in links) {
          if (l.weight.isFinite && l.weight > widest) widest = l.weight;
        }
        for (final link in links) {
          final a0 = placeAngle(link.source, link.from.$1);
          final a1 = placeAngle(link.source, link.from.$2);
          final b0 = placeAngle(link.target, link.to.$1);
          final b1 = placeAngle(link.target, link.to.$2);
          if (a0 == null || a1 == null || b0 == null || b1 == null) continue;

          final color = frame.ink.colors.series(link.source);
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title:
                  '${segments[link.source].$1} → ${segments[link.target].$1}',
              accent: color,
              rows: <(Color?, String, String)>[
                (null, 'From', _formatRange(link.from.$1, link.from.$2)),
                (null, 'To', _formatRange(link.to.$1, link.to.$2)),
                (null, 'Weight', BuiChartFormat.trimmed(link.weight)),
              ],
            ),
          );

          if ((a1 - a0).abs() < 0.004 && (b1 - b0).abs() < 0.004) {
            final strokeW = widest > 0.0
                ? (link.weight / widest) * 3.0 + 0.8
                : 1.0;
            final pts = BuiSceneGeom.curve(
              BuiSceneGeom.polar(center, reach, a0),
              center,
              BuiSceneGeom.polar(center, reach, b0),
              32,
            );
            scene.shapes.add(
              BuiSceneShape.line(
                pts,
                color.withValues(alpha: opacity),
                strokeW,
                tip: tip,
              ),
            );
          } else {
            final pts = <Offset>[
              ..._polarArc(center, reach, a0, a1),
              ...BuiSceneGeom.curve(
                BuiSceneGeom.polar(center, reach, a1),
                center,
                BuiSceneGeom.polar(center, reach, b0),
                24,
              ).skip(1),
              ..._polarArc(center, reach, b0, b1).skip(1),
              ...BuiSceneGeom.curve(
                BuiSceneGeom.polar(center, reach, b1),
                center,
                BuiSceneGeom.polar(center, reach, a0),
                24,
              ).skip(1),
            ];
            scene.shapes.add(
              BuiSceneShape.filled(
                pts,
                color.withValues(alpha: opacity),
                tip: tip,
              ),
            );
          }
        }

        return scene;
      },
    );
  }
}

/// Linear-axis semicircular network arc diagram (`#51` `arc-diagram`,
/// `<ArcDiagram>` in `addons/bui-charts/src/derived/diagram.rs`).
class BuiArcDiagram<T> extends StatelessWidget {
  const BuiArcDiagram({
    super.key,
    required this.data,
    required this.source,
    required this.target,
    this.value,
    this.tooltip = const BuiTooltipConfig.single(),
    this.zoom = BuiSceneZoomMode.wheelAndDrag,
    this.semanticLabel = 'Arc Diagram chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final String Function(T row) source;
  final String Function(T row) target;
  final double Function(T row)? value;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent(BuildContext context) {
    final names = <String>[];
    final nodeIndex = <String, int>{};
    final links = <(int, int, double)>[];

    int getNode(String label) {
      final existing = nodeIndex[label];
      if (existing != null) return existing;
      final idx = names.length;
      names.add(label);
      nodeIndex[label] = idx;
      return idx;
    }

    for (final item in data.rows) {
      final amount = value != null ? value!(item) : 1.0;
      if (!amount.isFinite || amount <= 0.0) continue;
      final from = getNode(source(item));
      final to = getNode(target(item));
      if (from != to) {
        links.add((from, to, amount));
      }
    }

    if (names.isEmpty) {
      return BuiSceneView(
        semanticLabel: semanticLabel,
        isEmpty: true,
        layout: (_) => BuiChartScene(),
      );
    }

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary: '${names.length} nodes, ${links.length} links',
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final count = names.length;
        const left = 24.0;
        final right = math.max(left + 1.0, frame.width - 24.0);
        final base = math.max(20.0, frame.height - 44.0);

        double nodeX(int node) {
          if (count > 1) {
            return left + (right - left) * (node / (count - 1));
          }
          return (left + right) * 0.5;
        }

        var widest = 0.0;
        var maxReach = 0.0;
        for (final link in links) {
          if (link.$3 > widest) widest = link.$3;
          final halfSpan = (nodeX(link.$1) - nodeX(link.$2)).abs() * 0.5;
          if (halfSpan > maxReach) maxReach = halfSpan;
        }
        final squash = maxReach > 0.0
            ? math.min(1.0, math.max(0.05, (base - 8.0) / maxReach))
            : 1.0;

        final degree = List<double>.filled(count, 0.0);
        for (final link in links) {
          final from = link.$1;
          final to = link.$2;
          final weight = link.$3;
          degree[from] += weight;
          degree[to] += weight;

          final ax = nodeX(from);
          final bx = nodeX(to);
          final radius = (bx - ax).abs() * 0.5;
          final middle = (ax + bx) * 0.5;
          final pts = <Offset>[
            for (var step = 0; step <= 48; step++)
              () {
                final t = math.pi * step / 48.0;
                return Offset(
                  middle + radius * math.cos(t),
                  base - radius * squash * math.sin(t),
                );
              }(),
          ];
          final color = frame.ink.colors.series(from);
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: '${names[from]} → ${names[to]}',
              accent: color,
              rows: <(Color?, String, String)>[
                (null, 'Value', BuiChartFormat.trimmed(weight)),
              ],
            ),
          );
          final strokeW = widest > 0.0 ? (weight / widest) * 7.0 + 1.0 : 1.0;
          scene.shapes.add(
            BuiSceneShape.line(
              pts,
              color.withValues(alpha: 0.6),
              strokeW,
              tip: tip,
            ),
          );
        }

        var busiest = 0.0;
        for (final d in degree) {
          if (d > busiest) busiest = d;
        }
        const textSz = BuiAxisLabelsLayout.textSize;
        final spacing = (right - left) / math.max(1, count - 1);
        for (var node = 0; node < count; node++) {
          final color = frame.ink.colors.series(node);
          final nodeRadius = busiest > 0.0
              ? 3.0 + 6.0 * math.sqrt(degree[node] / busiest)
              : 4.0;
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: names[node],
              accent: color,
              rows: <(Color?, String, String)>[
                (null, 'Total', BuiChartFormat.trimmed(degree[node])),
              ],
            ),
          );
          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.ellipse(Offset(nodeX(node), base), (
                nodeRadius,
                nodeRadius,
              ), 24),
              color,
              tip: tip,
            ),
          );
          final labelW = BuiSceneGeom.textWidth(
            names[node],
            textSz,
            metrics: frame.ink.metrics,
          );
          final rowLevel = spacing < labelW + 4.0 ? (node % 2) : 0;
          scene.addLabel(
            names[node],
            Offset(nodeX(node), base + 10.0 + rowLevel * (textSz + 4.0)),
            align: TextAlign.center,
            color: frame.ink.text,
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

class _SunburstTree {
  _SunburstTree({
    required this.names,
    required this.parents,
    required this.children,
    required this.values,
    required this.depths,
  });

  static _SunburstTree grow<T>({
    required List<T> rows,
    required String Function(T row) path,
    required double Function(T row) value,
    required String separator,
    required String root,
  }) {
    final names = <String>[root];
    final parents = <int?>[null];
    final children = <List<int>>[<int>[]];
    final values = <double>[0.0];
    final depths = <int>[0];
    final edgeMap = <(int, String), int>{};
    final sep = separator.isEmpty ? '/' : separator;

    for (final item in rows) {
      final amount = value(item);
      if (!amount.isFinite || amount <= 0.0) continue;
      var node = 0;
      for (final rawPart in path(item).split(sep)) {
        final part = rawPart.trim();
        if (part.isEmpty) continue;
        final key = (node, part);
        var next = edgeMap[key];
        if (next == null) {
          next = names.length;
          names.add(part);
          parents.add(node);
          children.add(<int>[]);
          values.add(0.0);
          depths.add(depths[node] + 1);
          children[node].add(next);
          edgeMap[key] = next;
        }
        node = next;
      }
      values[node] += amount;
    }

    for (var node = names.length - 1; node >= 1; node--) {
      final parent = parents[node];
      if (parent != null) {
        values[parent] += values[node];
      }
    }

    return _SunburstTree(
      names: names,
      parents: parents,
      children: children,
      values: values,
      depths: depths,
    );
  }

  final List<String> names;
  final List<int?> parents;
  final List<List<int>> children;
  final List<double> values;
  final List<int> depths;

  int branchOf(int startNode) {
    var node = startNode;
    while (true) {
      final parent = parents[node];
      if (parent == null) return 0;
      if (parents[parent] == null) {
        final idx = children[parent].indexOf(node);
        return idx >= 0 ? idx : 0;
      }
      node = parent;
    }
  }

  int heightOf(int node) {
    var maxH = 0;
    for (final child in children[node]) {
      final h = 1 + heightOf(child);
      if (h > maxH) maxH = h;
    }
    return maxH;
  }
}

/// Hierarchical radial sunburst chart with interactive click-to-focus subtree
/// drill-down and center click to ascend (`#56` `sunburst`, `<Sunburst>` in
/// `addons/bui-charts/src/derived/diagram.rs`).
class BuiSunburst<T> extends StatelessWidget {
  const BuiSunburst({
    super.key,
    required this.data,
    required this.path,
    required this.value,
    this.separator = '/',
    this.root = 'Total',
    this.levels,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Sunburst chart',
    this.controller,
  });

  final BuiDataset<T> data;
  final String Function(T row) path;
  final double Function(T row) value;
  final String separator;
  final String root;
  final int? levels;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final BuiChartInteractionController? controller;

  Widget _buildContent(BuildContext context) {
    final tree = _SunburstTree.grow<T>(
      rows: data.rows,
      path: path,
      value: value,
      separator: separator,
      root: root,
    );
    if (tree.values[0] <= 0.0 || tree.names.length <= 1) {
      return BuiSceneView(
        semanticLabel: semanticLabel,
        isEmpty: true,
        layout: (_) => BuiChartScene(),
      );
    }

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${tree.names.length - 1} nodes, total ${BuiChartFormat.trimmed(tree.values[0])}',
      clickable: true,
      tooltip: tooltip,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final total = tree.values[0];

        // Notes 0 .. N-1 correspond 1:1 to tree node indices so `frame.focus`
        // tracks the clicked subtree node and clicking center ascends to `parent`.
        for (var node = 0; node < tree.names.length; node++) {
          final parentIdx = tree.parents[node];
          final parentVal = parentIdx != null ? tree.values[parentIdx] : total;
          scene.addNote(
            BuiSceneNote.simple(
              title: tree.names[node],
              accent: node > 0
                  ? frame.ink.colors.series(tree.branchOf(node))
                  : null,
              rows: <(Color?, String, String)>[
                (null, 'Value', BuiChartFormat.trimmed(tree.values[node])),
                (
                  null,
                  'Share of parent',
                  _shareLabel(tree.values[node], parentVal),
                ),
                (null, 'Share of total', _shareLabel(tree.values[node], total)),
              ],
            ),
          );
        }

        final rawFocus = frame.focus;
        final focus =
            (rawFocus != null && rawFocus >= 0 && rawFocus < tree.names.length)
            ? rawFocus
            : 0;
        final center = Offset(frame.width * 0.5, frame.height * 0.5);
        final outer = math.max(
          10.0,
          math.min(frame.width, frame.height) * 0.5 - 6.0,
        );
        final hole = outer * 0.2;
        final maxAllowedLevels = levels != null ? math.max(1, levels!) : 999999;
        final depth = math.max(
          1,
          math.min(tree.heightOf(focus), maxAllowedLevels),
        );
        final ringThickness = (outer - hole) / depth;
        final back = tree.parents[focus] ?? 0;

        scene.shapes.add(
          BuiSceneShape.filled(
            BuiSceneGeom.ellipse(center, (hole, hole), 64),
            frame.ink.rule,
            tip: back,
          ),
        );
        const textSz = BuiAxisLabelsLayout.textSize;
        scene.addLabel(
          tree.names[focus],
          Offset(center.dx, center.dy - textSz),
          align: TextAlign.center,
          color: frame.ink.text,
        );
        scene.addLabel(
          BuiChartFormat.trimmed(tree.values[focus]),
          Offset(center.dx, center.dy + 1.0),
          align: TextAlign.center,
          color: frame.ink.muted,
        );

        const tau = math.pi * 2.0;
        final stack = <(int, double, double, int)>[(focus, 0.0, tau, 0)];
        while (stack.isNotEmpty) {
          final current = stack.removeLast();
          final node = current.$1;
          final fromA = current.$2;
          final toA = current.$3;
          final level = current.$4;
          final amount = tree.values[node];
          var startA = fromA;

          for (final child in tree.children[node]) {
            final span = amount > 0.0
                ? (tree.values[child] / amount) * (toA - fromA)
                : 0.0;
            final innerR = hole + ringThickness * level;
            final edgeR = hole + ringThickness * (level + 1);
            if (level < depth && span > 0.002) {
              final baseColor = frame.ink.colors.series(tree.branchOf(child));
              final shaded = _shadeDepth(
                baseColor,
                math.max(0, tree.depths[child] - 1),
              );
              scene.shapes.add(
                BuiSceneShape.filled(
                  BuiSceneGeom.wedge(
                    center,
                    (innerR, edgeR),
                    (startA, startA + span),
                  ),
                  shaded,
                  tip: child,
                ).outlined(frame.ink.background, 1.0),
              );
              final midR = (innerR + edgeR) * 0.5;
              final midAngle = startA + span * 0.5;
              final childName = tree.names[child];
              final labelW = BuiSceneGeom.textWidth(
                childName,
                textSz,
                metrics: frame.ink.metrics,
              );
              final horizRoom = math.min(
                span * midR,
                ringThickness / math.max(0.35, math.sin(midAngle).abs()),
              );
              if (horizRoom > labelW + 4.0 && ringThickness > textSz + 4.0) {
                final labelPos = BuiSceneGeom.polar(center, midR, midAngle);
                scene.addLabel(
                  childName,
                  Offset(labelPos.dx, labelPos.dy - textSz * 0.5),
                  align: TextAlign.center,
                  color: frame.ink.background,
                );
              }
              stack.add((child, startA, startA + span, level + 1));
            }
            startA += span;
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
