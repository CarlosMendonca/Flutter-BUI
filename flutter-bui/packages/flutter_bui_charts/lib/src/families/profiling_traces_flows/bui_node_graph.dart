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

import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../../core/core.dart';

// ============================================================================
// Node Graph Models (`addons/bui-charts/src/node_graph/`)
// NOTE: Named BuiNodeGraphNode / BuiNodeGraphEdge to never collide with
// flutter_bui's BuiGraphNode!
// ============================================================================

/// Placement algorithm for [BuiNodeGraph] (`NodeLayout` in `node_graph/mod.rs`).
enum BuiNodeGraphLayout {
  layered('Layered'),
  force('Force'),
  grid('Grid');

  const BuiNodeGraphLayout(this.label);

  final String label;
}

/// Colored arc segment definition on node perimeters (`ArcSection`).
@immutable
class BuiNodeGraphArcSection {
  const BuiNodeGraphArcSection(this.name, this.color);

  final String name;
  final Color color;
}

/// Optional numeric stat formatters for nodes and edges (`StatFormats`).
@immutable
class BuiNodeGraphStatFormats {
  const BuiNodeGraphStatFormats({
    this.nodeMain,
    this.nodeSecondary,
    this.edgeMain,
    this.edgeSecondary,
  });

  final String Function(double value)? nodeMain;
  final String Function(double value)? nodeSecondary;
  final String Function(double value)? edgeMain;
  final String Function(double value)? edgeSecondary;

  BuiNodeGraphStatFormats withNodeMain(String Function(double value) fmt) =>
      BuiNodeGraphStatFormats(
        nodeMain: fmt,
        nodeSecondary: nodeSecondary,
        edgeMain: edgeMain,
        edgeSecondary: edgeSecondary,
      );

  BuiNodeGraphStatFormats withNodeSecondary(
    String Function(double value) fmt,
  ) => BuiNodeGraphStatFormats(
    nodeMain: nodeMain,
    nodeSecondary: fmt,
    edgeMain: edgeMain,
    edgeSecondary: edgeSecondary,
  );

  BuiNodeGraphStatFormats withEdgeMain(String Function(double value) fmt) =>
      BuiNodeGraphStatFormats(
        nodeMain: nodeMain,
        nodeSecondary: nodeSecondary,
        edgeMain: fmt,
        edgeSecondary: edgeSecondary,
      );

  BuiNodeGraphStatFormats withEdgeSecondary(
    String Function(double value) fmt,
  ) => BuiNodeGraphStatFormats(
    nodeMain: nodeMain,
    nodeSecondary: nodeSecondary,
    edgeMain: edgeMain,
    edgeSecondary: fmt,
  );

  String formatStat(BuiStateValue stat, String Function(double value)? custom) {
    if (stat.isNull) return '';
    if (stat.finiteNumber != null && custom != null) {
      return custom(stat.finiteNumber!);
    }
    return stat.displayText;
  }
}

/// Service/stage node model for [BuiNodeGraph] (`GraphNode` in `node_graph/data.rs`).
@immutable
class BuiNodeGraphNode {
  const BuiNodeGraphNode(
    this.id, {
    String? title,
    this.subTitle = '',
    this.mainStat = const BuiStateValue.nullValue(),
    this.secondaryStat = const BuiStateValue.nullValue(),
    this.arcs = const <double>[],
    this.color,
    this.radius,
    this.highlighted = false,
    this.details = const <(String, String)>[],
  }) : title = title ?? id;

  final String id;
  final String title;
  final String subTitle;
  final BuiStateValue mainStat;
  final BuiStateValue secondaryStat;
  final List<double> arcs;
  final Color? color;
  final double? radius;
  final bool highlighted;
  final List<(String, String)> details;

  BuiNodeGraphNode _copy({
    String? title,
    String? subTitle,
    BuiStateValue? mainStat,
    BuiStateValue? secondaryStat,
    List<double>? arcs,
    Color? color,
    bool clearColor = false,
    double? radius,
    bool? highlighted,
    List<(String, String)>? details,
  }) {
    return BuiNodeGraphNode(
      id,
      title: title ?? this.title,
      subTitle: subTitle ?? this.subTitle,
      mainStat: mainStat ?? this.mainStat,
      secondaryStat: secondaryStat ?? this.secondaryStat,
      arcs: arcs ?? this.arcs,
      color: clearColor ? null : (color ?? this.color),
      radius: radius ?? this.radius,
      highlighted: highlighted ?? this.highlighted,
      details: details ?? this.details,
    );
  }

  BuiNodeGraphNode withTitle(String nextTitle) => _copy(title: nextTitle);

  BuiNodeGraphNode withSubTitle(String nextSubTitle) =>
      _copy(subTitle: nextSubTitle);

  BuiNodeGraphNode withMainStat(Object? value) =>
      _copy(mainStat: BuiStateValue.fromObject(value));

  BuiNodeGraphNode withSecondaryStat(Object? value) =>
      _copy(secondaryStat: BuiStateValue.fromObject(value));

  BuiNodeGraphNode withArcs(List<double> nextArcs) =>
      _copy(arcs: List<double>.unmodifiable(nextArcs));

  BuiNodeGraphNode withColor(Color? nextColor) =>
      _copy(color: nextColor, clearColor: nextColor == null);

  BuiNodeGraphNode withRadius(double nextRadius) => _copy(radius: nextRadius);

  BuiNodeGraphNode withHighlighted(bool value) => _copy(highlighted: value);

  BuiNodeGraphNode withDetail(String label, String value) =>
      _copy(details: <(String, String)>[...details, (label, value)]);
}

/// Directed call/dependency edge model for [BuiNodeGraph] (`GraphEdge` in `node_graph/data.rs`).
@immutable
class BuiNodeGraphEdge {
  const BuiNodeGraphEdge(
    this.source,
    this.target, {
    String? id,
    this.mainStat = const BuiStateValue.nullValue(),
    this.secondaryStat = const BuiStateValue.nullValue(),
    this.thickness = 1.5,
    this.color,
    this.dashed = false,
    this.highlighted = false,
    this.details = const <(String, String)>[],
  }) : id = id ?? '$source->$target';

  final String id;
  final String source;
  final String target;
  final BuiStateValue mainStat;
  final BuiStateValue secondaryStat;
  final double thickness;
  final Color? color;
  final bool dashed;
  final bool highlighted;
  final List<(String, String)> details;

  BuiNodeGraphEdge _copy({
    BuiStateValue? mainStat,
    BuiStateValue? secondaryStat,
    double? thickness,
    Color? color,
    bool? dashed,
    bool? highlighted,
    List<(String, String)>? details,
  }) {
    return BuiNodeGraphEdge(
      source,
      target,
      id: id,
      mainStat: mainStat ?? this.mainStat,
      secondaryStat: secondaryStat ?? this.secondaryStat,
      thickness: thickness ?? this.thickness,
      color: color ?? this.color,
      dashed: dashed ?? this.dashed,
      highlighted: highlighted ?? this.highlighted,
      details: details ?? this.details,
    );
  }

  BuiNodeGraphEdge withMainStat(Object? value) =>
      _copy(mainStat: BuiStateValue.fromObject(value));

  BuiNodeGraphEdge withSecondaryStat(Object? value) =>
      _copy(secondaryStat: BuiStateValue.fromObject(value));

  BuiNodeGraphEdge withThickness(double value) => _copy(thickness: value);

  BuiNodeGraphEdge withColor(Color value) => _copy(color: value);

  BuiNodeGraphEdge withDashed(bool value) => _copy(dashed: value);

  BuiNodeGraphEdge withHighlighted(bool value) => _copy(highlighted: value);

  BuiNodeGraphEdge withDetail(String label, String value) =>
      _copy(details: <(String, String)>[...details, (label, value)]);
}

// ============================================================================
// Graph Layout & Node-Limit Capping Engine (`node_graph/layout.rs`)
// ============================================================================

@immutable
class _PlacedNode {
  const _PlacedNode({
    required this.index,
    required this.node,
    required this.position,
    required this.radius,
    this.markerAnchorId,
    this.collapsedCount = 0,
  });

  final int index;
  final BuiNodeGraphNode node;
  final Offset position;
  final double radius;
  final String? markerAnchorId;
  final int collapsedCount;

  bool get isMarker => markerAnchorId != null;
}

@immutable
class _PlacedEdge {
  const _PlacedEdge({
    required this.index,
    required this.edge,
    required this.sourceIdx,
    required this.targetIdx,
    required this.backEdge,
  });

  final int index;
  final BuiNodeGraphEdge edge;
  final int sourceIdx;
  final int targetIdx;
  final bool backEdge;
}

@immutable
class _GraphScene {
  const _GraphScene({
    required this.nodes,
    required this.edges,
    required this.bounds,
  });

  final List<_PlacedNode> nodes;
  final List<_PlacedEdge> edges;
  final Rect bounds;
}

abstract final class _NodeGraphEngine {
  static const double defaultRadius = 40.0;
  static const double layerXStep = 160.0;
  static const double layerYStep = 140.0;

  static _GraphScene compute({
    required List<BuiNodeGraphNode> rawNodes,
    required List<BuiNodeGraphEdge> rawEdges,
    required BuiNodeGraphLayout layout,
    required int nodeLimit,
    String? anchorNodeId,
    int? gridSortArcIndex,
    bool gridSortDesc = true,
  }) {
    if (rawNodes.isEmpty) {
      return const _GraphScene(
        nodes: <_PlacedNode>[],
        edges: <_PlacedEdge>[],
        bounds: Rect.fromLTWH(-100, -100, 200, 200),
      );
    }

    final capped = _applyNodeLimit(
      rawNodes: rawNodes,
      rawEdges: rawEdges,
      limit: math.max(2, nodeLimit),
      anchorId: anchorNodeId,
    );

    final nodes = capped.nodes;
    final edges = capped.edges;
    final n = nodes.length;
    final idToIdx = <String, int>{
      for (var i = 0; i < n; i++) nodes[i].$1.id: i,
    };

    final validEdges = <(int, int, BuiNodeGraphEdge)>[];
    for (final e in edges) {
      final u = idToIdx[e.source];
      final v = idToIdx[e.target];
      if (u != null && v != null && u != v) {
        validEdges.add((u, v, e));
      }
    }

    final (positions, backEdges) = switch (layout) {
      BuiNodeGraphLayout.layered => _layoutLayered(nodes, validEdges),
      BuiNodeGraphLayout.force => _layoutForce(nodes, validEdges),
      BuiNodeGraphLayout.grid => _layoutGrid(
        nodes,
        sortArcIndex: gridSortArcIndex,
        sortDesc: gridSortDesc,
      ),
    };

    final placedNodes = <_PlacedNode>[];
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < n; i++) {
      final (node, markerAnchor, count) = nodes[i];
      final r = (node.radius ?? defaultRadius).clamp(18.0, 90.0);
      final pos = positions[i];
      placedNodes.add(
        _PlacedNode(
          index: i,
          node: node,
          position: pos,
          radius: r,
          markerAnchorId: markerAnchor,
          collapsedCount: count,
        ),
      );
      minX = math.min(minX, pos.dx - r - 30.0);
      maxX = math.max(maxX, pos.dx + r + 30.0);
      minY = math.min(minY, pos.dy - r - 24.0);
      maxY = math.max(maxY, pos.dy + r + 42.0);
    }

    final placedEdges = <_PlacedEdge>[
      for (var i = 0; i < validEdges.length; i++)
        _PlacedEdge(
          index: i,
          edge: validEdges[i].$3,
          sourceIdx: validEdges[i].$1,
          targetIdx: validEdges[i].$2,
          backEdge: backEdges.contains(i),
        ),
    ];

    final bounds = minX.isFinite
        ? Rect.fromLTRB(
            minX,
            minY,
            math.max(minX + 120, maxX),
            math.max(minY + 120, maxY),
          )
        : const Rect.fromLTWH(-100, -100, 200, 200);

    return _GraphScene(nodes: placedNodes, edges: placedEdges, bounds: bounds);
  }

  static ({
    List<(BuiNodeGraphNode, String?, int)> nodes,
    List<BuiNodeGraphEdge> edges,
  })
  _applyNodeLimit({
    required List<BuiNodeGraphNode> rawNodes,
    required List<BuiNodeGraphEdge> rawEdges,
    required int limit,
    required String? anchorId,
  }) {
    if (rawNodes.length <= limit && anchorId == null) {
      return (
        nodes: <(BuiNodeGraphNode, String?, int)>[
          for (final n in rawNodes) (n, null, 0),
        ],
        edges: rawEdges,
      );
    }

    final idToRaw = <String, int>{
      for (var i = 0; i < rawNodes.length; i++) rawNodes[i].id: i,
    };
    final adj = List<List<int>>.generate(rawNodes.length, (_) => <int>[]);
    final inDeg = List<int>.filled(rawNodes.length, 0);
    for (final e in rawEdges) {
      final u = idToRaw[e.source];
      final v = idToRaw[e.target];
      if (u != null && v != null && u != v) {
        adj[u].add(v);
        inDeg[v]++;
      }
    }

    final queue = Queue<int>();
    final kept = <int>{};
    if (anchorId != null && idToRaw.containsKey(anchorId)) {
      final start = idToRaw[anchorId]!;
      queue.add(start);
      kept.add(start);
    } else {
      for (var i = 0; i < rawNodes.length && kept.length < limit; i++) {
        if (inDeg[i] == 0) {
          queue.add(i);
          kept.add(i);
        }
      }
      if (kept.isEmpty && rawNodes.isNotEmpty) {
        queue.add(0);
        kept.add(0);
      }
    }

    while (queue.isNotEmpty && kept.length < limit) {
      final cur = queue.removeFirst();
      for (final nxt in adj[cur]) {
        if (kept.length >= limit) break;
        if (kept.add(nxt)) {
          queue.add(nxt);
        }
      }
    }

    int countReachableHidden(int start) {
      final seen = <int>{start};
      final q = Queue<int>()..add(start);
      while (q.isNotEmpty && seen.length <= 101) {
        final u = q.removeFirst();
        for (final v in adj[u]) {
          if (!kept.contains(v) && seen.add(v)) {
            q.add(v);
          }
        }
      }
      return seen.length;
    }

    final outNodes = <(BuiNodeGraphNode, String?, int)>[
      for (var i = 0; i < rawNodes.length; i++)
        if (kept.contains(i)) (rawNodes[i], null, 0),
    ];
    final outEdges = <BuiNodeGraphEdge>[];
    final markerForFrontier = <int, String>{};

    for (final e in rawEdges) {
      final u = idToRaw[e.source];
      final v = idToRaw[e.target];
      if (u == null || v == null || u == v) continue;
      if (kept.contains(u) && kept.contains(v)) {
        outEdges.add(e);
      } else if (kept.contains(u) && !kept.contains(v)) {
        final markerId = markerForFrontier.putIfAbsent(v, () {
          final hiddenCount = countReachableHidden(v);
          final countText = hiddenCount > 100
              ? '>100 nodes'
              : '$hiddenCount nodes';
          final mId = '__marker_${rawNodes[v].id}';
          outNodes.add((
            BuiNodeGraphNode(
              mId,
              title: countText,
              mainStat: BuiStateValue.text('+$hiddenCount'),
              subTitle: 'Click to explore',
            ),
            rawNodes[v].id,
            hiddenCount,
          ));
          return mId;
        });
        outEdges.add(BuiNodeGraphEdge(e.source, markerId, dashed: true));
      }
    }

    return (nodes: outNodes, edges: outEdges);
  }

  static (List<Offset>, Set<int>) _layoutLayered(
    List<(BuiNodeGraphNode, String?, int)> nodes,
    List<(int, int, BuiNodeGraphEdge)> edges,
  ) {
    final n = nodes.length;
    final outAdj = List<List<(int, int)>>.generate(n, (_) => <(int, int)>[]);
    for (var idx = 0; idx < edges.length; idx++) {
      outAdj[edges[idx].$1].add((edges[idx].$2, idx));
    }

    // 1. Break cycles via DFS back-edge detection.
    final state = List<int>.filled(n, 0); // 0=unvisited, 1=active, 2=done
    final backEdges = <int>{};
    void dfs(int u) {
      state[u] = 1;
      for (final (v, edgeIdx) in outAdj[u]) {
        if (state[v] == 1) {
          backEdges.add(edgeIdx);
        } else if (state[v] == 0) {
          dfs(v);
        }
      }
      state[u] = 2;
    }

    for (var i = 0; i < n; i++) {
      if (state[i] == 0) dfs(i);
    }

    // 2. Longest-path layer assignment on DAG (with back-edges reversed).
    final dagPred = List<List<int>>.generate(n, (_) => <int>[]);
    final dagSucc = List<List<int>>.generate(n, (_) => <int>[]);
    final inDeg = List<int>.filled(n, 0);
    for (var idx = 0; idx < edges.length; idx++) {
      var (u, v, _) = edges[idx];
      if (backEdges.contains(idx)) {
        final tmp = u;
        u = v;
        v = tmp;
      }
      dagSucc[u].add(v);
      dagPred[v].add(u);
      inDeg[v]++;
    }

    final layers = List<int>.filled(n, 0);
    final q = Queue<int>();
    for (var i = 0; i < n; i++) {
      if (inDeg[i] == 0) q.add(i);
    }
    while (q.isNotEmpty) {
      final u = q.removeFirst();
      for (final v in dagSucc[u]) {
        if (layers[u] + 1 > layers[v]) {
          layers[v] = layers[u] + 1;
        }
        inDeg[v]--;
        if (inDeg[v] == 0) q.add(v);
      }
    }

    var maxLayer = 0;
    for (final l in layers) {
      if (l > maxLayer) maxLayer = l;
    }

    final columns = List<List<int>>.generate(maxLayer + 1, (_) => <int>[]);
    for (var i = 0; i < n; i++) {
      columns[layers[i]].add(i);
    }

    // 3. 12 alternating barycenter sweeps to reduce crossings.
    final orderInLayer = List<int>.filled(n, 0);
    void syncOrder(int col) {
      final list = columns[col];
      for (var k = 0; k < list.length; k++) {
        orderInLayer[list[k]] = k;
      }
    }

    for (var c = 0; c <= maxLayer; c++) {
      syncOrder(c);
    }

    for (var sweep = 0; sweep < 12; sweep++) {
      if (sweep.isEven) {
        for (var c = 1; c <= maxLayer; c++) {
          columns[c].sort((int a, int b) {
            final ka = _barycenter(dagPred[a], orderInLayer, a);
            final kb = _barycenter(dagPred[b], orderInLayer, b);
            return ka.compareTo(kb);
          });
          syncOrder(c);
        }
      } else {
        for (var c = maxLayer - 1; c >= 0; c--) {
          columns[c].sort((int a, int b) {
            final ka = _barycenter(dagSucc[a], orderInLayer, a);
            final kb = _barycenter(dagSucc[b], orderInLayer, b);
            return ka.compareTo(kb);
          });
          syncOrder(c);
        }
      }
    }

    // 4. Vertical coordinates + 8 neighbor relaxation passes.
    final ys = List<double>.filled(n, 0.0);
    for (var c = 0; c <= maxLayer; c++) {
      final col = columns[c];
      final offset = -(col.length - 1) * layerYStep * 0.5;
      for (var k = 0; k < col.length; k++) {
        ys[col[k]] = offset + k * layerYStep;
      }
    }

    for (var pass = 0; pass < 8; pass++) {
      for (var c = 0; c <= maxLayer; c++) {
        final col = columns[c];
        for (final v in col) {
          final neighbors = <int>[...dagPred[v], ...dagSucc[v]];
          if (neighbors.isNotEmpty) {
            var sum = 0.0;
            for (final nb in neighbors) {
              sum += ys[nb];
            }
            ys[v] = ys[v] * 0.4 + (sum / neighbors.length) * 0.6;
          }
        }
        // Enforce non-overlap within column.
        for (var k = 1; k < col.length; k++) {
          final prev = col[k - 1];
          final cur = col[k];
          if (ys[cur] < ys[prev] + layerYStep) {
            ys[cur] = ys[prev] + layerYStep;
          }
        }
      }
    }

    final xMid = maxLayer * layerXStep * 0.5;
    var ySum = 0.0;
    for (final y in ys) {
      ySum += y;
    }
    final yMid = n > 0 ? ySum / n : 0.0;

    return (
      List<Offset>.generate(
        n,
        (int i) => Offset(layers[i] * layerXStep - xMid, ys[i] - yMid),
        growable: false,
      ),
      backEdges,
    );
  }

  static double _barycenter(
    List<int> neighbors,
    List<int> orderInLayer,
    int fallbackIndex,
  ) {
    if (neighbors.isEmpty) return orderInLayer[fallbackIndex].toDouble();
    var sum = 0.0;
    for (final nb in neighbors) {
      sum += orderInLayer[nb];
    }
    return sum / neighbors.length;
  }

  static (List<Offset>, Set<int>) _layoutForce(
    List<(BuiNodeGraphNode, String?, int)> nodes,
    List<(int, int, BuiNodeGraphEdge)> edges,
  ) {
    final n = nodes.length;
    final (seedPos, backEdges) = _layoutLayered(nodes, edges);
    final xs = List<double>.generate(n, (int i) => seedPos[i].dx);
    final ys = List<double>.generate(n, (int i) => seedPos[i].dy);
    final vx = List<double>.filled(n, 0.0);
    final vy = List<double>.filled(n, 0.0);

    const restLen = 150.0;
    const collideDist = 105.0;
    const decay = 0.6;

    for (var tick = 0; tick < 240; tick++) {
      final alpha = 1.0 - tick / 240.0;
      for (final (u, v, _) in edges) {
        final dx = xs[v] - xs[u];
        final dy = ys[v] - ys[u];
        final d = math.max(1.0, math.sqrt(dx * dx + dy * dy));
        final force = (d - restLen) * 0.08 * alpha / d;
        final fx = dx * force;
        final fy = dy * force;
        vx[u] += fx;
        vy[u] += fy;
        vx[v] -= fx;
        vy[v] -= fy;
      }

      for (var i = 0; i < n; i++) {
        // Gentle centering + horizontal rank memory so roots stay leftward.
        vx[i] += (seedPos[i].dx * 0.75 - xs[i]) * 0.02 * alpha;
        vy[i] += (-ys[i]) * 0.008 * alpha;
        for (var j = i + 1; j < n; j++) {
          var dx = xs[j] - xs[i];
          var dy = ys[j] - ys[i];
          if (dx == 0.0 && dy == 0.0) {
            dx = 0.5;
            dy = 0.3;
          }
          final d2 = dx * dx + dy * dy;
          if (d2 < collideDist * collideDist) {
            final d = math.max(1.0, math.sqrt(d2));
            final push = (collideDist - d) * 0.35 / d;
            vx[i] -= dx * push;
            vy[i] -= dy * push;
            vx[j] += dx * push;
            vy[j] += dy * push;
          }
        }
      }

      for (var i = 0; i < n; i++) {
        vx[i] *= decay;
        vy[i] *= decay;
        xs[i] += vx[i];
        ys[i] += vy[i];
      }
    }

    return (
      List<Offset>.generate(
        n,
        (int i) => Offset(xs[i], ys[i]),
        growable: false,
      ),
      backEdges,
    );
  }

  static (List<Offset>, Set<int>) _layoutGrid(
    List<(BuiNodeGraphNode, String?, int)> nodes, {
    required int? sortArcIndex,
    required bool sortDesc,
  }) {
    final n = nodes.length;
    final indices = List<int>.generate(n, (int i) => i);
    if (sortArcIndex != null) {
      indices.sort((int a, int b) {
        final av = sortArcIndex < nodes[a].$1.arcs.length
            ? nodes[a].$1.arcs[sortArcIndex]
            : 0.0;
        final bv = sortArcIndex < nodes[b].$1.arcs.length
            ? nodes[b].$1.arcs[sortArcIndex]
            : 0.0;
        return sortDesc ? bv.compareTo(av) : av.compareTo(bv);
      });
    }

    final cols = math.max(1, math.sqrt(n).ceil());
    final rows = (n / cols).ceil();
    const stepX = 145.0;
    const stepY = 140.0;
    final positions = List<Offset>.filled(n, Offset.zero);
    for (var slot = 0; slot < n; slot++) {
      final nodeIdx = indices[slot];
      final col = slot % cols;
      final row = slot ~/ cols;
      positions[nodeIdx] = Offset(
        (col - (cols - 1) * 0.5) * stepX,
        (row - (rows - 1) * 0.5) * stepY,
      );
    }
    return (positions, const <int>{});
  }
}

// ============================================================================
// BuiNodeGraph Widget (`#15` `node-graph`)
// ============================================================================

/// Interactive service/dependency node graph with layered, force, and sortable
/// grid layouts, health perimeter arcs, neighbor focus, and node-limit folding
/// (`NodeGraph` in `addons/bui-charts/src/node_graph/`).
class BuiNodeGraph extends StatefulWidget {
  const BuiNodeGraph({
    super.key,
    this.nodes = const <BuiNodeGraphNode>[],
    this.edges = const <BuiNodeGraphEdge>[],
    this.listenableNodes,
    this.listenableEdges,
    this.arcs = const <BuiNodeGraphArcSection>[],
    this.layout = BuiNodeGraphLayout.layered,
    this.nodeLimit = 200,
    this.zoomMode = BuiZoomMode.cooperative,
    this.legend = true,
    this.formats = const BuiNodeGraphStatFormats(),
    this.onNodeClick,
    this.onEdgeClick,
    this.semanticLabel = 'Node Graph',
  });

  final List<BuiNodeGraphNode> nodes;
  final List<BuiNodeGraphEdge> edges;
  final ValueListenable<List<BuiNodeGraphNode>>? listenableNodes;
  final ValueListenable<List<BuiNodeGraphEdge>>? listenableEdges;
  final List<BuiNodeGraphArcSection> arcs;
  final BuiNodeGraphLayout layout;
  final int nodeLimit;
  final BuiZoomMode zoomMode;
  final bool legend;
  final BuiNodeGraphStatFormats formats;
  final ValueChanged<BuiNodeGraphNode>? onNodeClick;
  final ValueChanged<BuiNodeGraphEdge>? onEdgeClick;
  final String semanticLabel;

  @override
  State<BuiNodeGraph> createState() => _BuiNodeGraphState();
}

class _BuiNodeGraphState extends State<BuiNodeGraph> {
  late BuiNodeGraphLayout _layout = widget.layout;
  String? _anchorNodeId;
  int? _gridSortArcIndex;
  bool _gridSortDesc = true;

  double _zoom = 1.0;
  Offset _pan = Offset.zero;
  int? _hoveredNodeIdx;
  int? _hoveredEdgeIdx;
  int? _selectedNodeIdx;
  int? _selectedEdgeIdx;

  List<BuiNodeGraphNode> get _effectiveNodes =>
      widget.listenableNodes?.value ?? widget.nodes;

  List<BuiNodeGraphEdge> get _effectiveEdges =>
      widget.listenableEdges?.value ?? widget.edges;

  @override
  void initState() {
    super.initState();
    widget.listenableNodes?.addListener(_onLiveChanged);
    widget.listenableEdges?.addListener(_onLiveChanged);
  }

  @override
  void didUpdateWidget(BuiNodeGraph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenableNodes != widget.listenableNodes) {
      oldWidget.listenableNodes?.removeListener(_onLiveChanged);
      widget.listenableNodes?.addListener(_onLiveChanged);
    }
    if (oldWidget.listenableEdges != widget.listenableEdges) {
      oldWidget.listenableEdges?.removeListener(_onLiveChanged);
      widget.listenableEdges?.addListener(_onLiveChanged);
    }
    if (oldWidget.layout != widget.layout) {
      _layout = widget.layout;
    }
  }

  @override
  void dispose() {
    widget.listenableNodes?.removeListener(_onLiveChanged);
    widget.listenableEdges?.removeListener(_onLiveChanged);
    super.dispose();
  }

  void _onLiveChanged() {
    if (mounted) setState(() {});
  }

  void _resetCamera() {
    setState(() {
      _zoom = 1.0;
      _pan = Offset.zero;
      _selectedNodeIdx = null;
      _selectedEdgeIdx = null;
    });
  }

  ({double scaleFactor, Offset center}) _fitTransform(
    _GraphScene scene,
    Size canvasSize,
  ) {
    final bw = math.max(1.0, scene.bounds.width);
    final bh = math.max(1.0, scene.bounds.height);
    final fit = math.min(
      (canvasSize.width * 0.90) / bw,
      (canvasSize.height * 0.86) / bh,
    );
    final k = (fit.clamp(0.18, 1.15)) * _zoom;
    final cx = canvasSize.width * 0.5 - scene.bounds.center.dx * k + _pan.dx;
    final cy = canvasSize.height * 0.5 - scene.bounds.center.dy * k + _pan.dy;
    return (scaleFactor: k, center: Offset(cx, cy));
  }

  int? _hitNode(
    Offset localPos,
    _GraphScene scene,
    ({double scaleFactor, Offset center}) xform,
  ) {
    for (var i = scene.nodes.length - 1; i >= 0; i--) {
      final n = scene.nodes[i];
      final screenPos = n.position * xform.scaleFactor + xform.center;
      final screenR = math.max(10.0, n.radius * xform.scaleFactor);
      if ((localPos - screenPos).distance <= screenR) {
        return i;
      }
    }
    return null;
  }

  int? _hitEdge(
    Offset localPos,
    _GraphScene scene,
    ({double scaleFactor, Offset center}) xform,
  ) {
    var bestDist = 9.0;
    int? bestIdx;
    for (var i = 0; i < scene.edges.length; i++) {
      final e = scene.edges[i];
      final a =
          scene.nodes[e.sourceIdx].position * xform.scaleFactor + xform.center;
      final b =
          scene.nodes[e.targetIdx].position * xform.scaleFactor + xform.center;
      final d = _distToSegment(localPos, a, b);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  static double _distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 <= 1e-6) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2).clamp(
      0.0,
      1.0,
    );
    final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
    return (p - proj).distance;
  }

  @override
  Widget build(BuildContext context) {
    final rawNodes = _effectiveNodes;
    final rawEdges = _effectiveEdges;
    if (rawNodes.isEmpty) {
      return BuiChartSemantics.wrapChart(
        context: context,
        chartLabel: widget.semanticLabel,
        summaryValue: 'Empty node graph',
        child: const BuiChartEmptyState(message: 'No nodes'),
      );
    }

    final chartTheme = BuiChartTheme.of(context);
    final scale = chartTheme.metrics.scale;
    final scene = _NodeGraphEngine.compute(
      rawNodes: rawNodes,
      rawEdges: rawEdges,
      layout: _layout,
      nodeLimit: widget.nodeLimit,
      anchorNodeId: _anchorNodeId,
      gridSortArcIndex: _gridSortArcIndex,
      gridSortDesc: _gridSortDesc,
    );

    return BuiChartSemantics.wrapChart(
      context: context,
      chartLabel: widget.semanticLabel,
      summaryValue:
          '${rawNodes.length} nodes, ${rawEdges.length} edges (${_layout.label} layout)',
      onResetZoom: (_zoom != 1.0 || _pan != Offset.zero) ? _resetCamera : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final canvasSize = Size(
                  math.max(1.0, box.maxWidth),
                  math.max(1.0, box.maxHeight),
                );
                final xform = _fitTransform(scene, canvasSize);

                final semanticMarks = <BuiSemanticMark>[
                  for (var i = 0; i < math.min(24, scene.nodes.length); i++)
                    BuiSemanticMark(
                      bounds: Rect.fromCircle(
                        center:
                            scene.nodes[i].position * xform.scaleFactor +
                            xform.center,
                        radius: math.max(
                          8.0,
                          scene.nodes[i].radius * xform.scaleFactor,
                        ),
                      ),
                      label: 'Node ${scene.nodes[i].node.title}',
                      value: widget.formats.formatStat(
                        scene.nodes[i].node.mainStat,
                        widget.formats.nodeMain,
                      ),
                      onTap: () => _handleNodeTap(scene, i),
                    ),
                ];

                return Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Listener(
                      onPointerSignal: (PointerSignalEvent event) {
                        if (event is! PointerScrollEvent) return;
                        if (widget.zoomMode == BuiZoomMode.off) return;
                        final hw = HardwareKeyboard.instance;
                        final ctrl = hw.isControlPressed || hw.isMetaPressed;
                        if (widget.zoomMode == BuiZoomMode.cooperative &&
                            !ctrl) {
                          return;
                        }
                        final factor = math.exp(
                          (-event.scrollDelta.dy * 0.003).clamp(-0.4, 0.4),
                        );
                        setState(() {
                          _zoom = (_zoom * factor).clamp(0.3, 5.0);
                        });
                      },
                      child: MouseRegion(
                        cursor:
                            (_hoveredNodeIdx != null || _hoveredEdgeIdx != null)
                            ? SystemMouseCursors.click
                            : SystemMouseCursors.grab,
                        onHover: (PointerHoverEvent e) {
                          final nHit = _hitNode(e.localPosition, scene, xform);
                          final eHit = nHit == null
                              ? _hitEdge(e.localPosition, scene, xform)
                              : null;
                          if (nHit != _hoveredNodeIdx ||
                              eHit != _hoveredEdgeIdx) {
                            setState(() {
                              _hoveredNodeIdx = nHit;
                              _hoveredEdgeIdx = eHit;
                            });
                          }
                        },
                        onExit: (_) {
                          if (_hoveredNodeIdx != null ||
                              _hoveredEdgeIdx != null) {
                            setState(() {
                              _hoveredNodeIdx = null;
                              _hoveredEdgeIdx = null;
                            });
                          }
                        },
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanUpdate: (DragUpdateDetails d) {
                            setState(() => _pan += d.delta);
                          },
                          onTapUp: (TapUpDetails d) {
                            final nHit = _hitNode(
                              d.localPosition,
                              scene,
                              xform,
                            );
                            if (nHit != null) {
                              _handleNodeTap(scene, nHit);
                              return;
                            }
                            final eHit = _hitEdge(
                              d.localPosition,
                              scene,
                              xform,
                            );
                            if (eHit != null) {
                              _handleEdgeTap(scene, eHit);
                              return;
                            }
                            if (_selectedNodeIdx != null ||
                                _selectedEdgeIdx != null) {
                              setState(() {
                                _selectedNodeIdx = null;
                                _selectedEdgeIdx = null;
                              });
                            }
                          },
                          child: ClipRect(
                            child: CustomPaint(
                              size: canvasSize,
                              painter: _NodeGraphPainter(
                                scene: scene,
                                xform: xform,
                                arcs: widget.arcs,
                                formats: widget.formats,
                                hoveredNodeIdx: _hoveredNodeIdx,
                                hoveredEdgeIdx: _hoveredEdgeIdx,
                                chartTheme: chartTheme,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (final mark in semanticMarks)
                      if (mark.bounds.width > 0 && mark.bounds.height > 0)
                        Positioned.fromRect(
                          rect: mark.bounds,
                          child: Semantics(
                            container: true,
                            button: true,
                            label: mark.label,
                            value: mark.value,
                            onTap: mark.onTap,
                            child: const SizedBox.expand(),
                          ),
                        ),
                    Positioned(
                      top: 6.0 * scale,
                      right: 6.0 * scale,
                      child: _buildToolbar(chartTheme),
                    ),
                    if (_anchorNodeId != null)
                      Positioned(
                        top: 6.0 * scale,
                        left: 6.0 * scale,
                        child: _GraphCtrlBtn(
                          label: '← Root view',
                          active: true,
                          chartTheme: chartTheme,
                          onTap: () => setState(() {
                            _anchorNodeId = null;
                            _resetCamera();
                          }),
                        ),
                      ),
                    if (_selectedNodeIdx != null &&
                        _selectedNodeIdx! < scene.nodes.length)
                      Positioned(
                        left: 8.0 * scale,
                        bottom: 8.0 * scale,
                        child: _buildNodePopover(
                          scene.nodes[_selectedNodeIdx!].node,
                          chartTheme,
                        ),
                      ),
                    if (_selectedEdgeIdx != null &&
                        _selectedEdgeIdx! < scene.edges.length)
                      Positioned(
                        left: 8.0 * scale,
                        bottom: 8.0 * scale,
                        child: _buildEdgePopover(
                          scene.edges[_selectedEdgeIdx!].edge,
                          chartTheme,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          if (widget.legend && widget.arcs.isNotEmpty)
            _buildArcLegend(chartTheme),
        ],
      ),
    );
  }

  void _handleNodeTap(_GraphScene scene, int nodeIdx) {
    final placed = scene.nodes[nodeIdx];
    if (placed.isMarker && placed.markerAnchorId != null) {
      setState(() {
        _anchorNodeId = placed.markerAnchorId;
        _zoom = 1.0;
        _pan = Offset.zero;
        _selectedNodeIdx = null;
        _selectedEdgeIdx = null;
      });
      return;
    }
    if (widget.onNodeClick != null) {
      widget.onNodeClick!(placed.node);
      return;
    }
    setState(() {
      _selectedEdgeIdx = null;
      _selectedNodeIdx = _selectedNodeIdx == nodeIdx ? null : nodeIdx;
    });
  }

  void _handleEdgeTap(_GraphScene scene, int edgeIdx) {
    final placed = scene.edges[edgeIdx];
    if (widget.onEdgeClick != null) {
      widget.onEdgeClick!(placed.edge);
      return;
    }
    setState(() {
      _selectedNodeIdx = null;
      _selectedEdgeIdx = _selectedEdgeIdx == edgeIdx ? null : edgeIdx;
    });
  }

  Widget _buildToolbar(BuiChartTheme chartTheme) {
    final scale = chartTheme.metrics.scale;
    return Wrap(
      spacing: 4.0 * scale,
      children: <Widget>[
        _GraphCtrlBtn(
          label: '+',
          chartTheme: chartTheme,
          onTap: () => setState(() => _zoom = (_zoom * 1.25).clamp(0.3, 5.0)),
        ),
        _GraphCtrlBtn(
          label: '−',
          chartTheme: chartTheme,
          onTap: () => setState(() => _zoom = (_zoom / 1.25).clamp(0.3, 5.0)),
        ),
        if (_zoom != 1.0 || _pan != Offset.zero)
          _GraphCtrlBtn(
            label: 'Reset',
            chartTheme: chartTheme,
            onTap: _resetCamera,
          ),
        for (final mode in BuiNodeGraphLayout.values)
          _GraphCtrlBtn(
            label: mode.label,
            active: _layout == mode,
            chartTheme: chartTheme,
            onTap: () => setState(() {
              _layout = mode;
              _zoom = 1.0;
              _pan = Offset.zero;
            }),
          ),
      ],
    );
  }

  Widget _buildArcLegend(BuiChartTheme chartTheme) {
    final scale = chartTheme.metrics.scale;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 8.0 * scale,
        vertical: 4.0 * scale,
      ),
      child: Wrap(
        spacing: 14.0 * scale,
        runSpacing: 4.0 * scale,
        children: <Widget>[
          for (var i = 0; i < widget.arcs.length; i++)
            MouseRegion(
              cursor: _layout == BuiNodeGraphLayout.grid
                  ? SystemMouseCursors.click
                  : MouseCursor.defer,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() {
                    _layout = BuiNodeGraphLayout.grid;
                    if (_gridSortArcIndex == i) {
                      _gridSortDesc = !_gridSortDesc;
                    } else {
                      _gridSortArcIndex = i;
                      _gridSortDesc = true;
                    }
                  });
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 12.0 * scale,
                      height: 4.0 * scale,
                      decoration: BoxDecoration(
                        color: widget.arcs[i].color,
                        borderRadius: BorderRadius.circular(2.0 * scale),
                      ),
                    ),
                    SizedBox(width: 5.0 * scale),
                    Text(
                      '${widget.arcs[i].name}'
                      '${_layout == BuiNodeGraphLayout.grid && _gridSortArcIndex == i ? (_gridSortDesc ? ' ↓' : ' ↑') : ''}',
                      style: BuiTypography.style(
                        metrics: chartTheme.metrics,
                        color: chartTheme.frame.foreground,
                        fontSizeOverride: 10.5 * scale,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNodePopover(BuiNodeGraphNode node, BuiChartTheme chartTheme) {
    final mainTxt = widget.formats.formatStat(
      node.mainStat,
      widget.formats.nodeMain,
    );
    final secTxt = widget.formats.formatStat(
      node.secondaryStat,
      widget.formats.nodeSecondary,
    );
    return _DetailPopoverCard(
      title: node.title,
      subtitle: node.subTitle,
      rows: <(String, String)>[
        if (mainTxt.isNotEmpty) ('Primary', mainTxt),
        if (secTxt.isNotEmpty) ('Secondary', secTxt),
        for (var i = 0; i < math.min(node.arcs.length, widget.arcs.length); i++)
          (
            widget.arcs[i].name,
            '${BuiChartFormat.fixed(node.arcs[i] * 100.0, 1)}%',
          ),
        ...node.details,
      ],
      chartTheme: chartTheme,
      onClose: () => setState(() => _selectedNodeIdx = null),
    );
  }

  Widget _buildEdgePopover(BuiNodeGraphEdge edge, BuiChartTheme chartTheme) {
    final mainTxt = widget.formats.formatStat(
      edge.mainStat,
      widget.formats.edgeMain,
    );
    final secTxt = widget.formats.formatStat(
      edge.secondaryStat,
      widget.formats.edgeSecondary,
    );
    return _DetailPopoverCard(
      title: '${edge.source} → ${edge.target}',
      subtitle: '',
      rows: <(String, String)>[
        if (mainTxt.isNotEmpty) ('Primary', mainTxt),
        if (secTxt.isNotEmpty) ('Secondary', secTxt),
        ...edge.details,
      ],
      chartTheme: chartTheme,
      onClose: () => setState(() => _selectedEdgeIdx = null),
    );
  }
}

// ============================================================================
// Node Graph Canvas Painter & Compact Controls
// ============================================================================

class _NodeGraphPainter extends CustomPainter {
  const _NodeGraphPainter({
    required this.scene,
    required this.xform,
    required this.arcs,
    required this.formats,
    required this.hoveredNodeIdx,
    required this.hoveredEdgeIdx,
    required this.chartTheme,
  });

  final _GraphScene scene;
  final ({double scaleFactor, Offset center}) xform;
  final List<BuiNodeGraphArcSection> arcs;
  final BuiNodeGraphStatFormats formats;
  final int? hoveredNodeIdx;
  final int? hoveredEdgeIdx;
  final BuiChartTheme chartTheme;

  @override
  void paint(Canvas canvas, Size size) {
    final k = xform.scaleFactor;
    final uiScale = chartTheme.metrics.scale;

    final focusedNodes = <int>{};
    final focusedEdges = <int>{};
    final hasFocus = hoveredNodeIdx != null || hoveredEdgeIdx != null;
    if (hoveredNodeIdx != null) {
      focusedNodes.add(hoveredNodeIdx!);
      for (var i = 0; i < scene.edges.length; i++) {
        final e = scene.edges[i];
        if (e.sourceIdx == hoveredNodeIdx || e.targetIdx == hoveredNodeIdx) {
          focusedEdges.add(i);
          focusedNodes.add(e.sourceIdx);
          focusedNodes.add(e.targetIdx);
        }
      }
    } else if (hoveredEdgeIdx != null && hoveredEdgeIdx! < scene.edges.length) {
      final e = scene.edges[hoveredEdgeIdx!];
      focusedEdges.add(hoveredEdgeIdx!);
      focusedNodes
        ..add(e.sourceIdx)
        ..add(e.targetIdx);
    }

    // 1. Paint directed edges.
    for (var i = 0; i < scene.edges.length; i++) {
      final pe = scene.edges[i];
      final src = scene.nodes[pe.sourceIdx];
      final dst = scene.nodes[pe.targetIdx];
      final p0 = src.position * k + xform.center;
      final p1 = dst.position * k + xform.center;
      final dir = p1 - p0;
      final dist = dir.distance;
      if (dist <= 1.0) continue;

      final unit = dir / dist;
      final start = p0 + unit * (src.radius * k);
      final end = p1 - unit * (dst.radius * k + 2.0 * uiScale);
      if ((end - start).distance <= 2.0) continue;

      final active = !hasFocus || focusedEdges.contains(i);
      final alpha = active ? 0.90 : 0.30;
      final baseColor =
          pe.edge.color ??
          (pe.edge.highlighted
              ? chartTheme.frame.danger
              : chartTheme.frame.mutedForeground);
      final edgeColor = baseColor.withValues(alpha: alpha);
      final strokeW =
          (pe.edge.thickness * uiScale * (pe.edge.highlighted ? 1.35 : 1.0))
              .clamp(1.0, 6.0);

      final path = Path()..moveTo(start.dx, start.dy);
      Offset midPoint = (start + end) * 0.5;
      Offset arrowDir = unit;
      if (pe.backEdge) {
        final normal = Offset(-unit.dy, unit.dx);
        final ctrl = midPoint + normal * (36.0 * k);
        path.quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
        midPoint = Offset(
          0.25 * start.dx + 0.5 * ctrl.dx + 0.25 * end.dx,
          0.25 * start.dy + 0.5 * ctrl.dy + 0.25 * end.dy,
        );
        final tangent = end - ctrl;
        final tLen = tangent.distance;
        if (tLen > 1e-3) arrowDir = tangent / tLen;
      } else {
        path.lineTo(end.dx, end.dy);
      }

      BuiAxesAndGridPainter.paintStyledPath(
        canvas,
        path,
        color: edgeColor,
        strokeWidth: strokeW,
        lineStyle: pe.edge.dashed
            ? const BuiLineStyle.dash(<double>[6.0, 5.0])
            : BuiLineStyle.solidStyle,
      );

      // Arrowhead at target perimeter.
      final headLen = (7.5 * uiScale).clamp(5.0, 11.0);
      final perp = Offset(-arrowDir.dy, arrowDir.dx);
      final base = end - arrowDir * headLen;
      final arrowPath = Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(
          base.dx + perp.dx * headLen * 0.48,
          base.dy + perp.dy * headLen * 0.48,
        )
        ..lineTo(
          base.dx - perp.dx * headLen * 0.48,
          base.dy - perp.dy * headLen * 0.48,
        )
        ..close();
      canvas.drawPath(arrowPath, Paint()..color = edgeColor);

      // Edge stat pill when hovered or neighbor-focused.
      if (hasFocus && focusedEdges.contains(i)) {
        final mStat = formats.formatStat(pe.edge.mainStat, formats.edgeMain);
        final sStat = formats.formatStat(
          pe.edge.secondaryStat,
          formats.edgeSecondary,
        );
        final pillText = (mStat.isNotEmpty && sStat.isNotEmpty)
            ? '$mStat · $sStat'
            : (mStat.isNotEmpty ? mStat : sStat);
        if (pillText.isNotEmpty) {
          final tw = BuiTypography.measureWidth(
            pillText,
            metrics: chartTheme.metrics,
            fontSizeOverride: 9.5 * uiScale,
          );
          final pillRect = RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: midPoint,
              width: tw + 10.0 * uiScale,
              height: 15.0 * uiScale,
            ),
            Radius.circular(3.0 * uiScale),
          );
          canvas.drawRRect(pillRect, Paint()..color = chartTheme.frame.popover);
          canvas.drawRRect(
            pillRect,
            Paint()
              ..color = chartTheme.frame.border
              ..style = PaintingStyle.stroke
              ..strokeWidth = chartTheme.metrics.px,
          );
          BuiAxesAndGridPainter.paintChartText(
            canvas,
            pillText,
            Offset(midPoint.dx, midPoint.dy - 5.0 * uiScale),
            metrics: chartTheme.metrics,
            color: chartTheme.frame.popoverForeground,
            fontSize: 9.5 * uiScale,
            align: TextAlign.center,
          );
        }
      }
    }

    // 2. Paint circular nodes + perimeter health arcs + stats + titles.
    for (var i = 0; i < scene.nodes.length; i++) {
      final pn = scene.nodes[i];
      final node = pn.node;
      final center = pn.position * k + xform.center;
      final r = math.max(12.0, pn.radius * k);
      final active = !hasFocus || focusedNodes.contains(i);
      final alpha = active ? 1.0 : 0.42;

      if (node.highlighted) {
        canvas.drawCircle(
          center,
          r + 5.0 * uiScale,
          Paint()
            ..color = chartTheme.frame.danger.withValues(alpha: 0.25 * alpha),
        );
      }

      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = chartTheme.frame.secondary.withValues(alpha: 0.94 * alpha),
      );

      final ringW = math.max(2.0, 3.6 * uiScale * math.min(1.1, k + 0.25));
      if (pn.isMarker) {
        final markerPath = Path()
          ..addOval(Rect.fromCircle(center: center, radius: r));
        BuiAxesAndGridPainter.paintStyledPath(
          canvas,
          markerPath,
          color: chartTheme.frame.primary.withValues(alpha: alpha),
          strokeWidth: ringW * 0.75,
          lineStyle: const BuiLineStyle.dash(<double>[5.0, 4.0]),
        );
      } else if (node.arcs.isNotEmpty && arcs.isNotEmpty) {
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..color = chartTheme.frame.border.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = ringW,
        );
        var startAngle = -math.pi * 0.5;
        var usedFrac = 0.0;
        final arcRect = Rect.fromCircle(center: center, radius: r);
        for (var a = 0; a < math.min(node.arcs.length, arcs.length); a++) {
          final share = node.arcs[a].clamp(0.0, 1.0 - usedFrac);
          if (share <= 0.0) continue;
          final sweep = share * math.pi * 2.0;
          canvas.drawArc(
            arcRect,
            startAngle,
            sweep,
            false,
            Paint()
              ..color = arcs[a].color.withValues(alpha: alpha)
              ..style = PaintingStyle.stroke
              ..strokeWidth = ringW
              ..strokeCap = StrokeCap.butt,
          );
          startAngle += sweep;
          usedFrac += share;
          if (usedFrac >= 1.0 - 1e-6) break;
        }
      } else {
        final outline =
            node.color ??
            (node.highlighted
                ? chartTheme.frame.danger
                : chartTheme.colors.series(i));
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..color = outline.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = ringW,
        );
      }

      if (r >= 16.0) {
        final mainTxt = formats.formatStat(node.mainStat, formats.nodeMain);
        final secTxt = formats.formatStat(
          node.secondaryStat,
          formats.nodeSecondary,
        );
        final statSize = (10.0 * uiScale * math.min(1.05, k + 0.35)).clamp(
          7.5,
          12.0 * uiScale,
        );
        if (mainTxt.isNotEmpty && secTxt.isNotEmpty) {
          BuiAxesAndGridPainter.paintChartText(
            canvas,
            mainTxt,
            Offset(center.dx, center.dy - statSize - 1.0),
            metrics: chartTheme.metrics,
            color: chartTheme.frame.foreground.withValues(alpha: alpha),
            fontSize: statSize,
            bold: true,
            align: TextAlign.center,
          );
          BuiAxesAndGridPainter.paintChartText(
            canvas,
            secTxt,
            Offset(center.dx, center.dy + 1.0),
            metrics: chartTheme.metrics,
            color: chartTheme.frame.mutedForeground.withValues(alpha: alpha),
            fontSize: statSize * 0.9,
            align: TextAlign.center,
          );
        } else if (mainTxt.isNotEmpty) {
          BuiAxesAndGridPainter.paintChartText(
            canvas,
            mainTxt,
            Offset(center.dx, center.dy - statSize * 0.55),
            metrics: chartTheme.metrics,
            color: chartTheme.frame.foreground.withValues(alpha: alpha),
            fontSize: statSize,
            bold: true,
            align: TextAlign.center,
          );
        }
      }

      final titleSize = (10.5 * uiScale * math.min(1.0, k + 0.4)).clamp(
        8.0,
        11.5 * uiScale,
      );
      BuiAxesAndGridPainter.paintChartText(
        canvas,
        node.title,
        Offset(center.dx, center.dy + r + 4.0 * uiScale),
        metrics: chartTheme.metrics,
        color: chartTheme.frame.foreground.withValues(alpha: alpha),
        fontSize: titleSize,
        bold: node.highlighted,
        align: TextAlign.center,
      );
      if (node.subTitle.isNotEmpty && k >= 0.45) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          node.subTitle,
          Offset(center.dx, center.dy + r + 4.0 * uiScale + titleSize + 1.5),
          metrics: chartTheme.metrics,
          color: chartTheme.frame.mutedForeground.withValues(alpha: alpha),
          fontSize: titleSize * 0.88,
          align: TextAlign.center,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_NodeGraphPainter oldDelegate) =>
      oldDelegate.scene != scene ||
      oldDelegate.xform != xform ||
      oldDelegate.arcs != arcs ||
      oldDelegate.hoveredNodeIdx != hoveredNodeIdx ||
      oldDelegate.hoveredEdgeIdx != hoveredEdgeIdx ||
      oldDelegate.chartTheme != chartTheme;
}

class _GraphCtrlBtn extends StatelessWidget {
  const _GraphCtrlBtn({
    required this.label,
    required this.chartTheme,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: 22.0 * scale,
            padding: EdgeInsets.symmetric(horizontal: 7.0 * scale),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active
                  ? chartTheme.frame.primary.withValues(alpha: 0.25)
                  : chartTheme.frame.popover.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: active
                    ? chartTheme.frame.primary
                    : chartTheme.frame.border,
              ),
            ),
            child: Text(
              label,
              style: BuiTypography.style(
                metrics: chartTheme.metrics,
                color: chartTheme.frame.foreground,
                fontSizeOverride: 10.0 * scale,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailPopoverCard extends StatelessWidget {
  const _DetailPopoverCard({
    required this.title,
    required this.subtitle,
    required this.rows,
    required this.chartTheme,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final List<(String, String)> rows;
  final BuiChartTheme chartTheme;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    final textStyle = BuiTypography.style(
      metrics: chartTheme.metrics,
      color: chartTheme.frame.popoverForeground,
      fontSizeOverride: 10.5 * scale,
    );
    return Container(
      constraints: BoxConstraints(
        minWidth: 160.0 * scale,
        maxWidth: 240.0 * scale,
      ),
      padding: EdgeInsets.all(8.0 * scale),
      decoration: BoxDecoration(
        color: chartTheme.frame.popover,
        borderRadius: BorderRadius.circular(4.0 * scale),
        border: Border.all(color: chartTheme.frame.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: textStyle.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              GestureDetector(
                onTap: onClose,
                child: BuiChartControlIcon(
                  name: BuiChartControlIconName.close,
                  color: chartTheme.frame.popoverMuted,
                  size: 11.0 * scale,
                ),
              ),
            ],
          ),
          if (subtitle.isNotEmpty)
            Text(
              subtitle,
              style: textStyle.copyWith(
                color: chartTheme.frame.popoverMuted,
                fontSize: 9.5 * scale,
              ),
            ),
          if (rows.isNotEmpty) SizedBox(height: 5.0 * scale),
          for (final (k, v) in rows)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 1.0 * scale),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    k,
                    style: textStyle.copyWith(
                      color: chartTheme.frame.popoverMuted,
                    ),
                  ),
                  SizedBox(width: 8.0 * scale),
                  Flexible(
                    child: Text(
                      v,
                      textAlign: TextAlign.right,
                      style: textStyle,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
