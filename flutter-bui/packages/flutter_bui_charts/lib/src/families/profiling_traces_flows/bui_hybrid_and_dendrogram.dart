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

// ============================================================================
// 1. BuiSankeyMatrix (`#47` `sankey-matrix` — `derived/hybrid.rs`)
// ============================================================================

String _formatShare(double part, double whole) {
  if (whole > 0.0) {
    return '${BuiChartFormat.fixed(part / whole * 100.0, 1)}%';
  }
  return '–';
}

BuiLegendConfig? _resolveSceneLegend(BuiLegendConfig? legend) {
  if (legend == null || !legend.isOnRight || legend.width != null) {
    return legend;
  }
  return BuiLegendConfig(
    mode: legend.mode,
    placement: legend.placement,
    calcs: legend.calcs,
    sortBy: legend.sortBy,
    sortDesc: legend.sortDesc,
    width: 148.0,
    limit: legend.limit,
    wrap: legend.wrap,
  );
}

/// Flow matrix pairing proportional area squares with depleting row flow bands
/// and column total bars (`sankey_matrix` in `addons/bui-charts/src/derived/hybrid.rs`).
class BuiSankeyMatrix<T> extends StatelessWidget {
  const BuiSankeyMatrix({
    super.key,
    required this.data,
    required this.source,
    required this.target,
    required this.value,
    this.showValues = true,
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Sankey Matrix',
  });

  final BuiDataset<T> data;
  final String Function(T row) source;
  final String Function(T row) target;
  final double Function(T row) value;
  final bool showValues;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;

  ({List<String> rows, List<String> columns, List<(int, int, double)> cells})
  _extractGrid() {
    final rowNames = <String>[];
    final colNames = <String>[];
    final rowMap = <String, int>{};
    final colMap = <String, int>{};
    final cells = <(int, int, double)>[];

    for (final item in data.rows) {
      final amount = value(item);
      if (!amount.isFinite || amount <= 0.0) continue;
      final s = source(item);
      final t = target(item);
      final rIdx = rowMap.putIfAbsent(s, () {
        rowNames.add(s);
        return rowNames.length - 1;
      });
      final cIdx = colMap.putIfAbsent(t, () {
        colNames.add(t);
        return colNames.length - 1;
      });
      cells.add((rIdx, cIdx, amount));
    }
    return (rows: rowNames, columns: colNames, cells: cells);
  }

  BuiChartScene _arrangeGrid(
    ({List<String> rows, List<String> columns, List<(int, int, double)> cells})
    grid,
    BuiSceneFrame frame,
  ) {
    final scene = BuiChartScene();
    final shown = <int>[
      for (var r = 0; r < grid.rows.length; r++)
        if (!frame.hidden.contains(r)) r,
    ];
    if (shown.isEmpty || grid.columns.isEmpty) return scene;

    final slotOfRow = <int, int>{
      for (var slot = 0; slot < shown.length; slot++) shown[slot]: slot,
    };
    final colCount = grid.columns.length;
    final values = List<double>.filled(shown.length * colCount, 0.0);
    for (final (row, col, val) in grid.cells) {
      final slot = slotOfRow[row];
      if (slot != null) {
        values[slot * colCount + col] += val;
      }
    }

    final rowTotals = List<double>.generate(shown.length, (int slot) {
      var s = 0.0;
      for (var c = 0; c < colCount; c++) {
        s += values[slot * colCount + c];
      }
      return s;
    });
    final colTotals = List<double>.generate(colCount, (int c) {
      var s = 0.0;
      for (var slot = 0; slot < shown.length; slot++) {
        s += values[slot * colCount + c];
      }
      return s;
    });

    var grand = 0.0;
    for (final r in rowTotals) {
      grand += r;
    }
    if (grand <= 0.0) return scene;

    var widest = 0.0;
    for (final v in values) {
      if (v > widest) widest = v;
    }
    var tallest = 0.0;
    for (final c in colTotals) {
      if (c > tallest) tallest = c;
    }
    var busiest = 0.0;
    for (final r in rowTotals) {
      if (r > busiest) busiest = r;
    }

    const textSz = BuiAxisLabelsLayout.textSize;
    var labelRoom = 0.0;
    for (final r in shown) {
      final w = BuiSceneGeom.textWidth(
        grid.rows[r],
        textSz,
        metrics: frame.ink.metrics,
      );
      if (w > labelRoom) labelRoom = w;
    }
    labelRoom = math.min(labelRoom, frame.width / 3.0);

    final left = labelRoom + 14.0;
    const top = 66.0;
    const right = 8.0;
    const bottom = 8.0;
    final width = math.max(1.0, frame.width - left - right);
    final height = math.max(1.0, frame.height - top - bottom);
    final cellW = width / colCount;
    final cellH = height / shown.length;
    final cellMaxSide = math.max(1.0, math.min(cellW, cellH) - 4.0);
    final thickness = busiest > 0.0
        ? math.max(1.0, cellH - 4.0) / busiest
        : 0.0;

    for (var c = 0; c < colCount; c++) {
      final colName = grid.columns[c];
      final x = left + (c + 0.5) * cellW;
      final tip = scene.addNote(
        BuiSceneNote.simple(
          title: colName,
          rows: <(Color?, String, String)>[
            (null, 'Total', BuiChartFormat.trimmed(colTotals[c])),
            (null, 'Share', _formatShare(colTotals[c], grand)),
          ],
        ),
      );
      final barTall = tallest > 0.0 ? (colTotals[c] / tallest) * 34.0 : 0.0;
      scene.shapes.add(
        BuiSceneShape.filled(
          BuiSceneGeom.rect(
            x - cellW * 0.25,
            52.0 - barTall,
            cellW * 0.5,
            barTall,
          ),
          frame.ink.muted.withValues(alpha: 0.55),
          tip: tip,
        ),
      );
      if (cellW >
          BuiSceneGeom.textWidth(colName, textSz, metrics: frame.ink.metrics)) {
        scene.addLabel(
          colName,
          Offset(x, 2.0),
          align: TextAlign.center,
          size: textSz,
          color: frame.ink.text,
        );
      }
    }

    for (var slot = 0; slot < shown.length; slot++) {
      final rowIdx = shown[slot];
      final color = frame.ink.colors.series(rowIdx);
      final middle = top + (slot + 0.5) * cellH;
      var rest = rowTotals[slot];
      final edges = <(double, double)>[(left, rest)];
      for (var c = 0; c < colCount; c++) {
        rest -= values[slot * colCount + c];
        edges.add((left + (c + 1.0) * cellW, math.max(0.0, rest)));
      }
      final band = <Offset>[
        for (final e in edges) Offset(e.$1, middle - e.$2 * thickness * 0.5),
        for (final e in edges.reversed)
          Offset(e.$1, middle + e.$2 * thickness * 0.5),
      ];
      scene.shapes.add(
        BuiSceneShape.filled(band, color.withValues(alpha: 0.22)),
      );
      scene.addLabel(
        grid.rows[rowIdx],
        Offset(left - 8.0, middle - textSz * 0.5),
        align: TextAlign.right,
        size: textSz,
        color: frame.ink.text,
      );

      for (var c = 0; c < colCount; c++) {
        final v = values[slot * colCount + c];
        if (v <= 0.0) continue;
        final side = widest > 0.0 ? cellMaxSide * math.sqrt(v / widest) : 1.0;
        final x = left + (c + 0.5) * cellW;
        final tip = scene.addNote(
          BuiSceneNote.simple(
            title: '${grid.rows[rowIdx]} → ${grid.columns[c]}',
            accent: color,
            rows: <(Color?, String, String)>[
              (null, 'Value', BuiChartFormat.trimmed(v)),
              (null, 'Share of row', _formatShare(v, rowTotals[slot])),
              (null, 'Share of column', _formatShare(v, colTotals[c])),
              (null, 'Share of total', _formatShare(v, grand)),
            ],
          ),
        );
        scene.shapes.add(
          BuiSceneShape.filled(
            BuiSceneGeom.rect(x - side * 0.5, middle - side * 0.5, side, side),
            color,
            tip: tip,
          ),
        );
        final valText = BuiChartFormat.trimmed(v);
        if (showValues &&
            side >
                BuiSceneGeom.textWidth(
                      valText,
                      textSz,
                      metrics: frame.ink.metrics,
                    ) +
                    4.0 &&
            side > textSz + 2.0) {
          scene.addLabel(
            valText,
            Offset(x, middle - textSz * 0.5),
            align: TextAlign.center,
            size: textSz,
            color: frame.ink.background,
          );
        }
      }
    }

    return scene;
  }

  @override
  Widget build(BuildContext context) {
    Widget buildForCurrent() {
      final grid = _extractGrid();
      return BuiSceneView(
        semanticLabel: semanticLabel,
        semanticSummary:
            '${grid.rows.length} sources across ${grid.columns.length} targets',
        groups: grid.rows,
        legend: _resolveSceneLegend(legend),
        tooltip: tooltip,
        isEmpty: grid.rows.isEmpty || grid.columns.isEmpty,
        layout: (BuiSceneFrame frame) => _arrangeGrid(grid, frame),
      );
    }

    if (data.listenable != null) {
      return ListenableBuilder(
        listenable: data.listenable!,
        builder: (BuildContext context, _) => buildForCurrent(),
      );
    }
    return buildForCurrent();
  }
}

// ============================================================================
// 2. BuiTreemapForce (`#48` `treemap-force` — `derived/hybrid.rs`)
// ============================================================================

/// Weighted spring link between two node indices in [BuiTreemapForce] (`ForceLink`).
@immutable
class BuiForceLink {
  const BuiForceLink({
    required this.source,
    required this.target,
    this.weight = 1.0,
  });

  final int source;
  final int target;
  final double weight;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiForceLink &&
          other.source == source &&
          other.target == target &&
          other.weight == weight);

  @override
  int get hashCode => Object.hash(source, target, weight);
}

class _ForceBody {
  _ForceBody({
    required this.x,
    required this.y,
    required this.r,
    required this.pen,
  });

  double x;
  double y;
  final double r;
  final (double, double, double, double) pen;
}

List<(double, double, double, double)> _squarify(
  List<double> weights,
  (double, double, double, double) box,
) {
  var total = 0.0;
  for (final w in weights) {
    total += w;
  }
  var (x, y, w, h) = box;
  final areaScale = total > 0.0 ? (w * h) / total : 0.0;
  final areas = <double>[for (final weight in weights) weight * areaScale];
  final placed = <(double, double, double, double)>[];

  var start = 0;
  while (start < areas.length) {
    final side = math.max(1e-6, math.min(w, h));
    double worst(double sum, double smallest) {
      if (sum <= 0.0 || smallest <= 0.0) return double.infinity;
      return math.max(
        (side * side * areas[start]) / (sum * sum),
        (sum * sum) / (side * side * smallest),
      );
    }

    var sum = areas[start];
    var best = worst(sum, areas[start]);
    var end = start + 1;
    while (end < areas.length) {
      final score = worst(sum + areas[end], areas[end]);
      if (score > best) break;
      best = score;
      sum += areas[end];
      end++;
    }

    final thick = sum / side;
    final wide = w >= h;
    var offset = 0.0;
    for (var i = start; i < end; i++) {
      final len = thick > 0.0 ? areas[i] / thick : 0.0;
      if (wide) {
        placed.add((x, y + offset, thick, len));
      } else {
        placed.add((x + offset, y, len, thick));
      }
      offset += len;
    }
    if (wide) {
      x += thick;
      w = math.max(0.0, w - thick);
    } else {
      y += thick;
      h = math.max(0.0, h - thick);
    }
    start = end;
  }
  return placed;
}

/// Squarified treemap cells populated by force-settled node circles and links
/// (`treemap_force` in `addons/bui-charts/src/derived/hybrid.rs`).
class BuiTreemapForce<T> extends StatelessWidget {
  const BuiTreemapForce({
    super.key,
    required this.data,
    required this.name,
    required this.group,
    required this.value,
    this.links = const <BuiForceLink>[],
    this.iterations = 240,
    this.distance = 14.0,
    this.showLabels = true,
    this.legend,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Treemap Force',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final String Function(T row) group;
  final double Function(T row) value;
  final List<BuiForceLink> links;
  final int iterations;
  final double distance;
  final bool showLabels;
  final BuiLegendConfig? legend;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;

  ({
    List<String> names,
    List<int> groups,
    List<double> values,
    List<String> groupNames,
    List<BuiForceLink> validLinks,
  })
  _extractCluster() {
    final names = <String>[];
    final groups = <int>[];
    final values = <double>[];
    final groupNames = <String>[];
    final groupMap = <String, int>{};

    for (final item in data.rows) {
      names.add(name(item));
      final g = group(item);
      groups.add(
        groupMap.putIfAbsent(g, () {
          groupNames.add(g);
          return groupNames.length - 1;
        }),
      );
      final amt = value(item);
      values.add(amt.isFinite ? math.max(0.0, amt) : 0.0);
    }
    final count = names.length;
    final validLinks = <BuiForceLink>[
      for (final l in links)
        if (l.source >= 0 &&
            l.source < count &&
            l.target >= 0 &&
            l.target < count &&
            l.source != l.target)
          l,
    ];
    return (
      names: names,
      groups: groups,
      values: values,
      groupNames: groupNames,
      validLinks: validLinks,
    );
  }

  BuiChartScene _arrangeCluster(
    ({
      List<String> names,
      List<int> groups,
      List<double> values,
      List<String> groupNames,
      List<BuiForceLink> validLinks,
    })
    cluster,
    BuiSceneFrame frame,
  ) {
    final scene = BuiChartScene();
    final totals = List<double>.filled(cluster.groupNames.length, 0.0);
    for (var i = 0; i < cluster.groups.length; i++) {
      final g = cluster.groups[i];
      if (!frame.hidden.contains(g)) {
        totals[g] += cluster.values[i];
      }
    }
    final order = <int>[
      for (var g = 0; g < totals.length; g++)
        if (totals[g] > 0.0) g,
    ]..sort((int a, int b) => totals[b].compareTo(totals[a]));
    if (order.isEmpty) return scene;

    final weights = <double>[for (final g in order) totals[g]];
    final rects = _squarify(weights, (
      0.0,
      0.0,
      math.max(1.0, frame.width),
      math.max(1.0, frame.height),
    ));

    const textSz = BuiAxisLabelsLayout.textSize;
    const header = textSz + 6.0;
    final pens = List<(double, double, double, double)>.filled(totals.length, (
      0.0,
      0.0,
      1.0,
      1.0,
    ));
    final members = List<List<int>>.generate(totals.length, (_) => <int>[]);

    for (var idx = 0; idx < order.length; idx++) {
      final g = order[idx];
      final raw = rects[idx];
      final color = frame.ink.colors.series(g);
      final rx = raw.$1 + 1.0;
      final ry = raw.$2 + 1.0;
      final rw = math.max(1.0, raw.$3 - 2.0);
      final rh = math.max(1.0, raw.$4 - 2.0);
      scene.shapes.add(
        BuiSceneShape.filled(
          BuiSceneGeom.rect(rx, ry, rw, rh),
          color.withValues(alpha: 0.08),
        ).outlined(color.withValues(alpha: 0.5), 1.0),
      );
      final title = cluster.groupNames[g];
      if (rw >
              BuiSceneGeom.textWidth(
                    title,
                    textSz,
                    metrics: frame.ink.metrics,
                  ) +
                  8.0 &&
          rh > header + 8.0) {
        scene.addLabel(
          title,
          Offset(rx + 4.0, ry + 3.0),
          size: textSz,
          color: frame.ink.muted,
        );
      }
      final penTop = rh > header + 24.0 ? ry + header : ry;
      pens[g] = (rx + 2.0, penTop + 2.0, rx + rw - 2.0, ry + rh - 2.0);
    }

    final bodyIndexOfNode = List<int>.filled(cluster.names.length, -1);
    final bodies = <_ForceBody>[];
    final nodeIds = <int>[];

    for (var node = 0; node < cluster.groups.length; node++) {
      final g = cluster.groups[node];
      if (frame.hidden.contains(g) || cluster.values[node] <= 0.0) continue;
      final pen = pens[g];
      final aw = math.max(1.0, pen.$3 - pen.$1);
      final ah = math.max(1.0, pen.$4 - pen.$2);
      final part = cluster.values[node] / totals[g];
      final maxR = math.max(2.5, math.min(aw, ah) * 0.5 - 1.0);
      final r = math.sqrt(part * aw * ah * 0.5 / math.pi).clamp(2.5, maxR);
      final turn = members[g].length.toDouble();
      final spread =
          math.min(aw, ah) * 0.35 * math.sqrt((turn + 0.5) / (turn + 4.0));
      final angle = turn * 2.399963;
      bodyIndexOfNode[node] = bodies.length;
      members[g].add(bodies.length);
      nodeIds.add(node);
      bodies.add(
        _ForceBody(
          x: (pen.$1 + pen.$3) * 0.5 + spread * math.cos(angle),
          y: (pen.$2 + pen.$4) * 0.5 + spread * math.sin(angle),
          r: r,
          pen: pen,
        ),
      );
    }

    var strongest = 0.0;
    for (final l in cluster.validLinks) {
      if (l.weight > strongest) strongest = l.weight;
    }
    final springs = <(int, int, double)>[];
    for (final l in cluster.validLinks) {
      final a = bodyIndexOfNode[l.source];
      final b = bodyIndexOfNode[l.target];
      if (a >= 0 && b >= 0) {
        final w = strongest > 0.0 ? 0.4 + 0.6 * (l.weight / strongest) : 1.0;
        springs.add((a, b, w));
      }
    }

    final steps = math.max(1, iterations);
    final effDist = math.max(0.0, distance);
    for (var step = 0; step < steps; step++) {
      final alpha = 1.0 - step / steps;
      for (final (a, b, w) in springs) {
        final dx = bodies[b].x - bodies[a].x;
        final dy = bodies[b].y - bodies[a].y;
        final len = math.max(0.01, math.sqrt(dx * dx + dy * dy));
        final want = bodies[a].r + bodies[b].r + effDist;
        final pull = (len - want) / len * 0.3 * alpha * w;
        bodies[a].x += dx * pull;
        bodies[a].y += dy * pull;
        bodies[b].x -= dx * pull;
        bodies[b].y -= dy * pull;
      }
      for (final grp in members) {
        for (var i = 0; i < grp.length; i++) {
          final a = grp[i];
          for (var j = i + 1; j < grp.length; j++) {
            final b = grp[j];
            final dx = bodies[b].x - bodies[a].x;
            final dy = bodies[b].y - bodies[a].y;
            final len = math.max(0.01, math.sqrt(dx * dx + dy * dy));
            final overlap = bodies[a].r + bodies[b].r + 1.5 - len;
            if (overlap > 0.0) {
              final push = overlap / len * 0.5;
              bodies[a].x -= dx * push;
              bodies[a].y -= dy * push;
              bodies[b].x += dx * push;
              bodies[b].y += dy * push;
            }
          }
        }
      }
      for (final body in bodies) {
        final (px0, py0, px1, py1) = body.pen;
        body.x = body.x.clamp(
          px0 + body.r,
          math.max(px0 + body.r, px1 - body.r),
        );
        body.y = body.y.clamp(
          py0 + body.r,
          math.max(py0 + body.r, py1 - body.r),
        );
      }
    }

    for (final (a, b, w) in springs) {
      scene.shapes.add(
        BuiSceneShape.line(
          <Offset>[
            Offset(bodies[a].x, bodies[a].y),
            Offset(bodies[b].x, bodies[b].y),
          ],
          frame.ink.muted.withValues(alpha: 0.5),
          w * 1.5 + 0.5,
        ),
      );
    }

    final degree = List<int>.filled(cluster.names.length, 0);
    for (final l in cluster.validLinks) {
      degree[l.source]++;
      degree[l.target]++;
    }

    for (var i = 0; i < bodies.length; i++) {
      final body = bodies[i];
      final node = nodeIds[i];
      final grp = cluster.groups[node];
      final color = frame.ink.colors.series(grp);
      final tip = scene.addNote(
        BuiSceneNote.simple(
          title: cluster.names[node],
          accent: color,
          rows: <(Color?, String, String)>[
            (null, 'Group', cluster.groupNames[grp]),
            (null, 'Value', BuiChartFormat.trimmed(cluster.values[node])),
            (null, 'Links', '${degree[node]}'),
          ],
        ),
      );
      scene.shapes.add(
        BuiSceneShape.filled(
          BuiSceneGeom.ellipse(Offset(body.x, body.y), (body.r, body.r), 28),
          color,
          tip: tip,
        ).outlined(frame.ink.background, 1.0),
      );
      if (showLabels &&
          body.r * 2.0 >
              BuiSceneGeom.textWidth(
                    cluster.names[node],
                    textSz,
                    metrics: frame.ink.metrics,
                  ) +
                  4.0) {
        scene.addLabel(
          cluster.names[node],
          Offset(body.x, body.y - textSz * 0.5),
          align: TextAlign.center,
          size: textSz,
          color: frame.ink.background,
        );
      }
    }

    return scene;
  }

  @override
  Widget build(BuildContext context) {
    Widget buildForCurrent() {
      final cluster = _extractCluster();
      return BuiSceneView(
        semanticLabel: semanticLabel,
        semanticSummary:
            '${cluster.names.length} nodes in ${cluster.groupNames.length} groups',
        groups: cluster.groupNames,
        legend: _resolveSceneLegend(legend),
        tooltip: tooltip,
        isEmpty: cluster.names.isEmpty,
        layout: (BuiSceneFrame frame) => _arrangeCluster(cluster, frame),
      );
    }

    if (data.listenable != null) {
      return ListenableBuilder(
        listenable: data.listenable!,
        builder: (BuildContext context, _) => buildForCurrent(),
      );
    }
    return buildForCurrent();
  }
}

// ============================================================================
// 3. BuiDendrogram (`#54` `dendrogram` — `derived/tree.rs`)
// ============================================================================

/// Agglomerative hierarchical clustering linkage (`Linkage` in `derived/tree.rs`).
enum BuiDendrogramLinkage { single, complete, average, ward }

@immutable
class _DendroMerge {
  const _DendroMerge({
    required this.left,
    required this.right,
    required this.height,
  });

  final int left;
  final int right;
  final double height;
}

double _squaredDistance(List<double> a, List<double> b) {
  final n = math.min(a.length, b.length);
  var sum = 0.0;
  for (var i = 0; i < n; i++) {
    final delta = a[i] - b[i];
    if (delta.isFinite) sum += delta * delta;
  }
  return sum;
}

List<_DendroMerge> _clusterPoints(
  List<List<double>> points,
  BuiDendrogramLinkage linkage,
) {
  final count = points.length;
  if (count <= 1) return const <_DendroMerge>[];
  final squared = linkage == BuiDendrogramLinkage.ward;
  final gaps = List<List<double>>.generate(count, (int i) {
    return List<double>.generate(count, (int j) {
      final val = _squaredDistance(points[i], points[j]);
      return squared ? val : math.sqrt(val);
    });
  });

  final sizes = List<double>.filled(count, 1.0);
  final ids = List<int>.generate(count, (int i) => i);
  final active = List<bool>.filled(count, true);
  final merges = <_DendroMerge>[];

  for (var step = 0; step < count - 1; step++) {
    var bestI = 0;
    var bestJ = 1;
    var bestGap = double.infinity;
    for (var i = 0; i < count; i++) {
      if (!active[i]) continue;
      for (var j = i + 1; j < count; j++) {
        if (!active[j]) continue;
        if (gaps[i][j] < bestGap) {
          bestI = i;
          bestJ = j;
          bestGap = gaps[i][j];
        }
      }
    }
    merges.add(
      _DendroMerge(
        left: ids[bestI],
        right: ids[bestJ],
        height: squared ? math.sqrt(math.max(0.0, bestGap)) : bestGap,
      ),
    );
    for (var k = 0; k < count; k++) {
      if (!active[k] || k == bestI || k == bestJ) continue;
      final a = gaps[bestI][k];
      final b = gaps[bestJ][k];
      final szK = sizes[k];
      final next = switch (linkage) {
        BuiDendrogramLinkage.single => math.min(a, b),
        BuiDendrogramLinkage.complete => math.max(a, b),
        BuiDendrogramLinkage.average =>
          (sizes[bestI] * a + sizes[bestJ] * b) / (sizes[bestI] + sizes[bestJ]),
        BuiDendrogramLinkage.ward =>
          ((sizes[bestI] + szK) * a +
                  (sizes[bestJ] + szK) * b -
                  szK * bestGap) /
              (sizes[bestI] + sizes[bestJ] + szK),
      };
      gaps[bestI][k] = next;
      gaps[k][bestI] = next;
    }
    sizes[bestI] += sizes[bestJ];
    active[bestJ] = false;
    ids[bestI] = count + step;
  }
  return merges;
}

({List<int> order, List<(double, double)> spots, List<int?> groups})
_arrangeTree(int count, List<_DendroMerge> merges, int clusters) {
  final total = count + merges.length;
  bool isAboveCut(int node) =>
      node >= count && (node - count + clusters) > merges.length;

  final order = <int>[];
  final groups = List<int?>.filled(total, null);
  var nextGroup = 0;
  final stack = <(int, int?)>[if (total > 0) (total - 1, null)];

  while (stack.isNotEmpty) {
    final (node, inherited) = stack.removeLast();
    final int? grp;
    if (inherited != null) {
      grp = inherited;
    } else if (!isAboveCut(node)) {
      grp = nextGroup++;
    } else {
      grp = null;
    }
    groups[node] = grp;
    if (node < count) {
      order.add(node);
    } else {
      final merge = merges[node - count];
      stack.add((merge.right, grp));
      stack.add((merge.left, grp));
    }
  }

  final spots = List<(double, double)>.filled(total, (0.0, 0.0));
  for (var slot = 0; slot < order.length; slot++) {
    spots[order[slot]] = (slot.toDouble(), 0.0);
  }
  for (var i = 0; i < merges.length; i++) {
    final m = merges[i];
    spots[count + i] = ((spots[m.left].$1 + spots[m.right].$1) * 0.5, m.height);
  }
  return (order: order, spots: spots, groups: groups);
}

/// Agglomerative hierarchical clustering Dendrogram chart ported 1:1 from
/// `dendrogram` in `addons/bui-charts/src/derived/tree.rs`.
class BuiDendrogram<T> extends StatelessWidget {
  const BuiDendrogram({
    super.key,
    required this.data,
    required this.name,
    required this.features,
    this.linkage = BuiDendrogramLinkage.average,
    this.clusters = 1,
    this.horizontal = false,
    this.color,
    this.valueAxis,
    this.semanticLabel = 'Dendrogram',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final List<double> Function(T row) features;
  final BuiDendrogramLinkage linkage;
  final int clusters;
  final bool horizontal;
  final Color? color;
  final BuiAxisConfig? valueAxis;
  final String semanticLabel;

  Widget _buildCurrent(BuildContext context) {
    final rows = data.rows;
    final count = rows.length;
    if (count == 0) {
      return BuiChartSemantics.wrapChart(
        context: context,
        chartLabel: semanticLabel,
        summaryValue: 'Empty dendrogram',
        child: const BuiChartEmptyState(),
      );
    }

    final wanted = math.min(math.max(1, clusters), count);
    final points = <List<double>>[for (final r in rows) features(r)];
    final merges = _clusterPoints(points, linkage);
    final tree = _arrangeTree(count, merges, wanted);

    var leafNames = <String>[for (final leaf in tree.order) name(rows[leaf])];
    if (horizontal) {
      leafNames = leafNames.reversed.toList(growable: false);
    }

    (double, double) place((double, double) xy) {
      if (horizontal) {
        return (xy.$2, (count - 1) - xy.$1);
      }
      return xy;
    }

    var maxHeight = 0.0;
    for (final m in merges) {
      if (m.height > maxHeight) maxHeight = m.height;
    }
    if (maxHeight <= 0.0) maxHeight = 1.0;

    final brackets =
        <(int?, List<(double, double)>, _DendroMerge, (double, double))>[];
    for (var i = 0; i < merges.length; i++) {
      final m = merges[i];
      final node = count + i;
      final grp = tree.groups[node];
      final left = tree.spots[m.left];
      final right = tree.spots[m.right];
      final top = m.height;
      final pts = <(double, double)>[
        place(left),
        place((left.$1, top)),
        place((right.$1, top)),
        place(right),
      ];
      final junction = place(tree.spots[node]);
      brackets.add((grp, pts, m, junction));
    }

    final distAxis =
        valueAxis ?? const BuiAxisConfig(min: 0.0, label: 'Distance');
    final leavesAxis = BuiAxisConfig.categorical(leafNames);
    final xAxis = horizontal ? distAxis : leavesAxis;
    final yAxis = horizontal ? leavesAxis : distAxis;
    final xExtent = horizontal ? (0.0, maxHeight * 1.06) : (-0.5, count - 0.5);
    final yExtent = horizontal ? (-0.5, count - 0.5) : (0.0, maxHeight * 1.06);

    return BuiCartesianChartScaffold(
      semanticLabel: semanticLabel,
      semanticSummary:
          '$count leaves, $wanted clusters (${linkage.name} linkage)',
      xAxis: xAxis,
      yAxis: yAxis,
      xExtent: xExtent,
      yExtent: yExtent,
      exactX: !horizontal,
      exactY: horizontal,
      enableZoomAndSelect: false,
      legendConfig: const BuiLegendConfig.hidden(),
      tooltipConfig: const BuiTooltipConfig.single(),
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController _,
          ) {
            final chartColors = layout.chartTheme.colors;
            final strokeW = 1.5 * layout.chartTheme.metrics.scale;
            for (final (grp, pts, _, _) in brackets) {
              final Color strokeColor;
              if (grp == null) {
                strokeColor = chartColors.neutral;
              } else if (wanted == 1) {
                strokeColor = color ?? chartColors.series(0);
              } else {
                strokeColor = chartColors.series(grp);
              }
              final path = Path();
              for (var k = 0; k < pts.length; k++) {
                final px = layout.mapDomain(pts[k].$1, pts[k].$2);
                if (k == 0) {
                  path.moveTo(px.dx, px.dy);
                } else {
                  path.lineTo(px.dx, px.dy);
                }
              }
              BuiAxesAndGridPainter.paintStyledPath(
                canvas,
                path,
                color: strokeColor,
                strokeWidth: strokeW,
              );
            }
          },
      resolveHover:
          (
            Offset localPos,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController _,
          ) {
            var bestDist = 14.0 * layout.chartTheme.metrics.scale;
            (int?, _DendroMerge, Offset)? hit;
            for (final (grp, _, merge, junction) in brackets) {
              final pt = layout.mapDomain(junction.$1, junction.$2);
              final d = (pt - localPos).distance;
              if (d < bestDist) {
                bestDist = d;
                hit = (grp, merge, pt);
              }
            }
            if (hit == null) return null;
            final chartColors = layout.chartTheme.colors;
            final accent = hit.$1 == null
                ? chartColors.neutral
                : (wanted == 1
                      ? (color ?? chartColors.series(0))
                      : chartColors.series(hit.$1!));
            return BuiTooltipPayload(
              localAnchor: hit.$3,
              viewportSize: layout.canvasBounds.size,
              title: hit.$1 != null ? 'Cluster ${hit.$1! + 1}' : 'Merge',
              accentColor: accent,
              rows: <BuiTooltipRow>[
                BuiTooltipRow(
                  label: 'Distance',
                  value: BuiChartFormat.trimmed(hit.$2.height),
                ),
              ],
            );
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (data.listenable != null) {
      return ListenableBuilder(
        listenable: data.listenable!,
        builder: (BuildContext context, _) => _buildCurrent(context),
      );
    }
    return _buildCurrent(context);
  }
}
