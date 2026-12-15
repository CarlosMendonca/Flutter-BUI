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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/core.dart';

const double _kStaggerRatio = 0.15;
const double _kLabelSpace = 120.0;
const double _kMinRibbon = 1.0;
const double _kStageHeader = 22.0;

/// Horizontal column alignment for Sankey-family flow diagrams (`SankeyAlign`
/// in `addons/bui-charts/src/derived/sankey.rs`).
enum BuiSankeyAlign { left, right, center, justify }

@immutable
class _SankeyInputLink {
  const _SankeyInputLink(this.source, this.target, this.value);

  final int source;
  final int target;
  final double value;
}

class _SankeyNodeLayout {
  _SankeyNodeLayout(this.index);

  final int index;
  double value = 0.0;
  int depth = 0;
  int height = 0;
  int layer = 0;
  double x0 = 0.0;
  double x1 = 0.0;
  double y0 = 0.0;
  double y1 = 0.0;
  final List<int> sourceLinks = <int>[];
  final List<int> targetLinks = <int>[];
}

class _SankeyLinkLayout {
  _SankeyLinkLayout({
    required this.index,
    required this.source,
    required this.target,
    required this.value,
  });

  final int index;
  final int source;
  final int target;
  final double value;
  double y0 = 0.0;
  double y1 = 0.0;
  double width = 0.0;
  double sourceWidth = 0.0;
  double targetWidth = 0.0;
}

class _SankeyGraph {
  _SankeyGraph({required this.nodes, required this.links});

  final List<_SankeyNodeLayout> nodes;
  final List<_SankeyLinkLayout> links;

  int get layerCount {
    var maxLayer = 0;
    for (final n in nodes) {
      if (n.layer + 1 > maxLayer) maxLayer = n.layer + 1;
    }
    return maxLayer;
  }
}

class _SankeyLayoutEngine {
  const _SankeyLayoutEngine({
    required this.nodeWidth,
    required this.nodePadding,
    required this.align,
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
  });

  static const int iterations = 6;

  final double nodeWidth;
  final double nodePadding;
  final BuiSankeyAlign align;
  final double x0;
  final double y0;
  final double x1;
  final double y1;

  _SankeyGraph compute(int nodeCount, List<_SankeyInputLink> inputLinks) {
    if (nodeCount <= 0) {
      return _SankeyGraph(
        nodes: const <_SankeyNodeLayout>[],
        links: const <_SankeyLinkLayout>[],
      );
    }

    // Break cycles deterministically if callers pass cyclic flow rows so the
    // widget stays resilient and never throws on arbitrary data.
    final safeLinks = _acyclicLinks(nodeCount, inputLinks);

    final graph = _SankeyGraph(
      nodes: List<_SankeyNodeLayout>.generate(
        nodeCount,
        _SankeyNodeLayout.new,
        growable: false,
      ),
      links: <_SankeyLinkLayout>[
        for (var i = 0; i < safeLinks.length; i++)
          _SankeyLinkLayout(
            index: i,
            source: safeLinks[i].source,
            target: safeLinks[i].target,
            value: safeLinks[i].value,
          ),
      ],
    );

    for (var i = 0; i < graph.links.length; i++) {
      final link = graph.links[i];
      graph.nodes[link.source].sourceLinks.add(i);
      graph.nodes[link.target].targetLinks.add(i);
    }

    for (final node in graph.nodes) {
      var outSum = 0.0;
      for (final l in node.sourceLinks) {
        outSum += graph.links[l].value;
      }
      var inSum = 0.0;
      for (final l in node.targetLinks) {
        inSum += graph.links[l].value;
      }
      node.value = math.max(outSum, inSum);
    }

    _computeNodeRanks(graph);
    _computeNodeLayers(graph);

    final layers = graph.layerCount;
    final columns = List<List<int>>.generate(layers, (_) => <int>[]);
    for (final node in graph.nodes) {
      columns[node.layer].add(node.index);
    }

    _computeNodeBreadths(graph, columns);
    _computeLinkBreadths(graph);
    _centerColumns(graph);
    _staggerFlatColumns(graph);
    return graph;
  }

  static List<_SankeyInputLink> _acyclicLinks(
    int nodeCount,
    List<_SankeyInputLink> links,
  ) {
    final adj = List<List<int>>.generate(nodeCount, (_) => <int>[]);
    bool reaches(int start, int goal) {
      final visited = List<bool>.filled(nodeCount, false);
      final stack = <int>[start];
      visited[start] = true;
      while (stack.isNotEmpty) {
        final cur = stack.removeLast();
        if (cur == goal) return true;
        for (final nxt in adj[cur]) {
          if (!visited[nxt]) {
            visited[nxt] = true;
            stack.add(nxt);
          }
        }
      }
      return false;
    }

    final kept = <_SankeyInputLink>[];
    for (final link in links) {
      if (link.source < 0 ||
          link.source >= nodeCount ||
          link.target < 0 ||
          link.target >= nodeCount ||
          link.source == link.target) {
        continue;
      }
      if (reaches(link.target, link.source)) {
        continue;
      }
      adj[link.source].add(link.target);
      kept.add(link);
    }
    return kept;
  }

  void _computeNodeRanks(_SankeyGraph graph) {
    final n = graph.nodes.length;
    final incoming = <int>[
      for (final node in graph.nodes) node.targetLinks.length,
    ];
    final order = <int>[
      for (var i = 0; i < n; i++)
        if (incoming[i] == 0) i,
    ];
    final depths = List<int>.filled(n, 0);
    var visited = 0;
    while (visited < order.length) {
      final idx = order[visited++];
      final nextDepth = depths[idx] + 1;
      for (final linkIdx in graph.nodes[idx].sourceLinks) {
        final target = graph.links[linkIdx].target;
        if (nextDepth > depths[target]) depths[target] = nextDepth;
        incoming[target]--;
        if (incoming[target] == 0) {
          order.add(target);
        }
      }
    }
    final heights = List<int>.filled(n, 0);
    for (var i = order.length - 1; i >= 0; i--) {
      final idx = order[i];
      for (final linkIdx in graph.nodes[idx].sourceLinks) {
        final target = graph.links[linkIdx].target;
        if (heights[target] + 1 > heights[idx]) {
          heights[idx] = heights[target] + 1;
        }
      }
    }
    for (var i = 0; i < n; i++) {
      graph.nodes[i].depth = depths[i];
      graph.nodes[i].height = heights[i];
    }
  }

  int _alignLayer(_SankeyGraph graph, int index, int layerTotal) {
    final node = graph.nodes[index];
    switch (align) {
      case BuiSankeyAlign.left:
        return node.depth;
      case BuiSankeyAlign.right:
        return math.max(0, layerTotal - 1 - node.height);
      case BuiSankeyAlign.justify:
        return node.sourceLinks.isEmpty
            ? math.max(0, layerTotal - 1)
            : node.depth;
      case BuiSankeyAlign.center:
        if (node.targetLinks.isNotEmpty) return node.depth;
        if (node.sourceLinks.isNotEmpty) {
          var minDepth = layerTotal;
          for (final l in node.sourceLinks) {
            final d = graph.nodes[graph.links[l].target].depth;
            if (d < minDepth) minDepth = d;
          }
          return math.max(0, minDepth - 1);
        }
        return 0;
    }
  }

  void _computeNodeLayers(_SankeyGraph graph) {
    var n = 0;
    for (final node in graph.nodes) {
      if (node.depth + 1 > n) n = node.depth + 1;
    }
    final kx = n > 1 ? (x1 - x0 - nodeWidth) / (n - 1) : 0.0;
    for (var i = 0; i < graph.nodes.length; i++) {
      final layer = n > 0 ? math.min(n - 1, _alignLayer(graph, i, n)) : 0;
      final node = graph.nodes[i];
      node.layer = layer;
      node.x0 = x0 + layer * kx;
      node.x1 = node.x0 + nodeWidth;
    }
  }

  void _computeNodeBreadths(_SankeyGraph graph, List<List<int>> columns) {
    var maxColLen = 0;
    for (final col in columns) {
      if (col.length > maxColLen) maxColLen = col.length;
    }
    final py = maxColLen > 1
        ? math.min(nodePadding, (y1 - y0) / (maxColLen - 1))
        : nodePadding;

    var ky = double.infinity;
    for (final col in columns) {
      var valSum = 0.0;
      for (final idx in col) {
        valSum += graph.nodes[idx].value;
      }
      if (valSum > 0.0) {
        final k = (y1 - y0 - (col.length - 1) * py) / valSum;
        if (k < ky) ky = k;
      }
    }
    if (!ky.isFinite || ky < 0.0) ky = 0.0;

    for (final col in columns) {
      var y = y0;
      for (final idx in col) {
        final h = graph.nodes[idx].value * ky;
        graph.nodes[idx].y0 = y;
        graph.nodes[idx].y1 = y + h;
        y = graph.nodes[idx].y1 + py;
      }
      final leftover = (y1 - y + py) / (col.length + 1);
      for (var i = 0; i < col.length; i++) {
        final node = graph.nodes[col[i]];
        final dy = leftover * (i + 1);
        node.y0 += dy;
        node.y1 += dy;
      }
    }

    for (final link in graph.links) {
      link.width = link.value * ky;
    }
    for (final col in columns) {
      for (final idx in col) {
        _sortSourceLinks(graph, idx);
        _sortTargetLinks(graph, idx);
      }
    }

    for (var iter = 0; iter < iterations; iter++) {
      final alpha = math.pow(0.99, iter).toDouble();
      final beta = math.max(1.0 - alpha, (iter + 1) / iterations);
      _relaxRightToLeft(graph, columns, alpha, beta, py);
      _relaxLeftToRight(graph, columns, alpha, beta, py);
    }
  }

  void _relaxLeftToRight(
    _SankeyGraph graph,
    List<List<int>> columns,
    double alpha,
    double beta,
    double py,
  ) {
    for (var c = 1; c < columns.length; c++) {
      final col = columns[c];
      for (final target in col) {
        var y = 0.0;
        var w = 0.0;
        for (final linkIdx in graph.nodes[target].targetLinks) {
          final link = graph.links[linkIdx];
          final v =
              link.value *
              (graph.nodes[target].layer - graph.nodes[link.source].layer);
          y += _targetTop(graph, link.source, target, py) * v;
          w += v;
        }
        if (w <= 0.0) continue;
        final dy = (y / w - graph.nodes[target].y0) * alpha;
        graph.nodes[target].y0 += dy;
        graph.nodes[target].y1 += dy;
        _reorderNodeLinks(graph, target);
      }
      col.sort(
        (int a, int b) => graph.nodes[a].y0.compareTo(graph.nodes[b].y0),
      );
      _resolveCollisions(graph, col, beta, py);
    }
  }

  void _relaxRightToLeft(
    _SankeyGraph graph,
    List<List<int>> columns,
    double alpha,
    double beta,
    double py,
  ) {
    for (var c = columns.length - 2; c >= 0; c--) {
      final col = columns[c];
      for (final source in col) {
        var y = 0.0;
        var w = 0.0;
        for (final linkIdx in graph.nodes[source].sourceLinks) {
          final link = graph.links[linkIdx];
          final v =
              link.value *
              (graph.nodes[link.target].layer - graph.nodes[source].layer);
          y += _sourceTop(graph, source, link.target, py) * v;
          w += v;
        }
        if (w <= 0.0) continue;
        final dy = (y / w - graph.nodes[source].y0) * alpha;
        graph.nodes[source].y0 += dy;
        graph.nodes[source].y1 += dy;
        _reorderNodeLinks(graph, source);
      }
      col.sort(
        (int a, int b) => graph.nodes[a].y0.compareTo(graph.nodes[b].y0),
      );
      _resolveCollisions(graph, col, beta, py);
    }
  }

  void _resolveCollisions(
    _SankeyGraph graph,
    List<int> col,
    double beta,
    double py,
  ) {
    if (col.isEmpty) return;
    final mid = col.length >> 1;
    final subjectY0 = graph.nodes[col[mid]].y0;
    final subjectY1 = graph.nodes[col[mid]].y1;
    _pushUp(graph, col.sublist(0, mid), subjectY0 - py, beta, py);
    _pushDown(graph, col.sublist(mid + 1), subjectY1 + py, beta, py);
    _pushUp(graph, col, y1, beta, py);
    _pushDown(graph, col, y0, beta, py);
  }

  static void _pushDown(
    _SankeyGraph graph,
    List<int> col,
    double startY,
    double alpha,
    double py,
  ) {
    var y = startY;
    for (final idx in col) {
      final node = graph.nodes[idx];
      final dy = (y - node.y0) * alpha;
      if (dy > 1e-6) {
        node.y0 += dy;
        node.y1 += dy;
      }
      y = node.y1 + py;
    }
  }

  static void _pushUp(
    _SankeyGraph graph,
    List<int> col,
    double startY,
    double alpha,
    double py,
  ) {
    var y = startY;
    for (var i = col.length - 1; i >= 0; i--) {
      final node = graph.nodes[col[i]];
      final dy = (node.y1 - y) * alpha;
      if (dy > 1e-6) {
        node.y0 -= dy;
        node.y1 -= dy;
      }
      y = node.y0 - py;
    }
  }

  static double _targetTop(
    _SankeyGraph graph,
    int source,
    int target,
    double py,
  ) {
    final sNode = graph.nodes[source];
    var y = sNode.y0 - math.max(0, sNode.sourceLinks.length - 1) * py * 0.5;
    for (final l in sNode.sourceLinks) {
      final link = graph.links[l];
      if (link.target == target) break;
      y += link.width + py;
    }
    for (final l in graph.nodes[target].targetLinks) {
      final link = graph.links[l];
      if (link.source == source) break;
      y -= link.width;
    }
    return y;
  }

  static double _sourceTop(
    _SankeyGraph graph,
    int source,
    int target,
    double py,
  ) {
    final tNode = graph.nodes[target];
    var y = tNode.y0 - math.max(0, tNode.targetLinks.length - 1) * py * 0.5;
    for (final l in tNode.targetLinks) {
      final link = graph.links[l];
      if (link.source == source) break;
      y += link.width + py;
    }
    for (final l in graph.nodes[source].sourceLinks) {
      final link = graph.links[l];
      if (link.target == target) break;
      y -= link.width;
    }
    return y;
  }

  static void _sortSourceLinks(_SankeyGraph graph, int index) {
    graph.nodes[index].sourceLinks.sort((int a, int b) {
      final ya = graph.nodes[graph.links[a].target].y0;
      final yb = graph.nodes[graph.links[b].target].y0;
      final cmp = ya.compareTo(yb);
      return cmp != 0 ? cmp : a.compareTo(b);
    });
  }

  static void _sortTargetLinks(_SankeyGraph graph, int index) {
    graph.nodes[index].targetLinks.sort((int a, int b) {
      final ya = graph.nodes[graph.links[a].source].y0;
      final yb = graph.nodes[graph.links[b].source].y0;
      final cmp = ya.compareTo(yb);
      return cmp != 0 ? cmp : a.compareTo(b);
    });
  }

  static void _reorderNodeLinks(_SankeyGraph graph, int index) {
    for (final l in graph.nodes[index].targetLinks) {
      _sortSourceLinks(graph, graph.links[l].source);
    }
    for (final l in graph.nodes[index].sourceLinks) {
      _sortTargetLinks(graph, graph.links[l].target);
    }
  }

  static void _computeLinkBreadths(_SankeyGraph graph) {
    for (final node in graph.nodes) {
      final nodeH = node.y1 - node.y0;
      var outSum = 0.0;
      for (final l in node.sourceLinks) {
        outSum += graph.links[l].value;
      }
      var curY0 = node.y0;
      for (final l in node.sourceLinks) {
        final link = graph.links[l];
        final w = outSum > 0.0 ? (link.value / outSum) * nodeH : 0.0;
        link.sourceWidth = w;
        link.y0 = curY0 + w * 0.5;
        curY0 += w;
      }

      var inSum = 0.0;
      for (final l in node.targetLinks) {
        inSum += graph.links[l].value;
      }
      var curY1 = node.y0;
      for (final l in node.targetLinks) {
        final link = graph.links[l];
        final w = inSum > 0.0 ? (link.value / inSum) * nodeH : 0.0;
        link.targetWidth = w;
        link.y1 = curY1 + w * 0.5;
        curY1 += w;
      }
    }
  }

  void _centerColumns(_SankeyGraph graph) {
    final layers = graph.layerCount;
    if (layers == 0) return;
    final lo = List<double>.filled(layers, double.infinity);
    final hi = List<double>.filled(layers, double.negativeInfinity);
    for (final n in graph.nodes) {
      if (n.y0 < lo[n.layer]) lo[n.layer] = n.y0;
      if (n.y1 > hi[n.layer]) hi[n.layer] = n.y1;
    }
    final offsets = List<double>.generate(
      layers,
      (int l) => (lo[l].isFinite && hi[l] > lo[l])
          ? (y0 + y1 - lo[l] - hi[l]) * 0.5
          : 0.0,
      growable: false,
    );
    _applyLayerOffsets(graph, offsets);
  }

  void _staggerFlatColumns(_SankeyGraph graph) {
    final layers = graph.layerCount;
    if (layers < 2) return;
    final counts = List<int>.filled(layers, 0);
    final single = List<int>.filled(layers, -1);
    for (final n in graph.nodes) {
      counts[n.layer]++;
      single[n.layer] = n.index;
    }
    final heights = List<double>.generate(
      layers,
      (int l) => counts[l] == 1
          ? graph.nodes[single[l]].y1 - graph.nodes[single[l]].y0
          : 0.0,
    );
    final offsets = List<double>.filled(layers, 0.0);
    var run = 0;
    for (var l = 1; l < layers; l++) {
      final flat =
          counts[l] == 1 &&
          counts[l - 1] == 1 &&
          (heights[l] - heights[l - 1]).abs() < 1e-3;
      if (flat) {
        run++;
        if (run.isOdd) {
          final slack = math.max(0.0, y1 - y0 - heights[l]);
          offsets[l] = math.min(heights[l] * _kStaggerRatio, slack * 0.5);
        }
      } else {
        run = 0;
      }
    }
    _applyLayerOffsets(graph, offsets);
  }

  static void _applyLayerOffsets(_SankeyGraph graph, List<double> offsets) {
    for (final n in graph.nodes) {
      final dy = offsets[n.layer];
      n.y0 += dy;
      n.y1 += dy;
    }
    for (final l in graph.links) {
      l.y0 += offsets[graph.nodes[l.source].layer];
      l.y1 += offsets[graph.nodes[l.target].layer];
    }
  }
}

Path _buildRibbonPath(
  _SankeyNodeLayout source,
  _SankeyNodeLayout target,
  _SankeyLinkLayout link,
  double minWidth,
) {
  final sh = math.max(minWidth, link.sourceWidth) * 0.5;
  final th = math.max(minWidth, link.targetWidth) * 0.5;
  final sx = source.x1;
  final tx = target.x0;
  final mx = (sx + tx) * 0.5;
  return Path()
    ..moveTo(sx, link.y0 - sh)
    ..cubicTo(mx, link.y0 - sh, mx, link.y1 - th, tx, link.y1 - th)
    ..lineTo(tx, link.y1 + th)
    ..cubicTo(mx, link.y1 + th, mx, link.y0 + sh, sx, link.y0 + sh)
    ..close();
}

// ============================================================================
// Shared Flow Graph Builder & Interactive Canvas (`derived/flow.rs`)
// ============================================================================

class _BuiltFlows {
  _BuiltFlows({
    required this.names,
    required this.stages,
    required this.nodeStages,
    required this.nodeTints,
    required this.links,
    required this.linkTints,
    required this.values,
  });

  final List<String> names;
  final List<String> stages;
  final List<int> nodeStages;
  final List<int> nodeTints;
  final List<_SankeyInputLink> links;
  final List<int> linkTints;
  final List<double> values;

  bool get isEmpty => names.isEmpty || links.isEmpty;
}

class _FlowGraphBuilder {
  final List<String> _names = <String>[];
  final List<int> _nodeStages = <int>[];
  final List<int> _nodeTints = <int>[];
  final List<(int, int)> _linkPairs = <(int, int)>[];
  final List<int> _linkTints = <int>[];
  final List<double> _values = <double>[];

  final Map<(int, String), int> _nodes = <(int, String), int>{};
  final Map<String, int> _tints = <String, int>{};
  final Map<(int, int, int), int> _pairs = <(int, int, int), int>{};

  int tint(String label) => _tints.putIfAbsent(label, () => _tints.length);

  int node(int stage, String label, {int? tintOverride}) {
    return _nodes.putIfAbsent((stage, label), () {
      final idx = _names.length;
      _names.add(label);
      _nodeStages.add(stage);
      _nodeTints.add(tintOverride ?? idx);
      return idx;
    });
  }

  void addLink(int from, int to, int linkTint, double amount) {
    if (from == to || !amount.isFinite || amount <= 0.0) return;
    final slot = _pairs.putIfAbsent((from, to, linkTint), () {
      _linkPairs.add((from, to));
      _linkTints.add(linkTint);
      _values.add(0.0);
      return _values.length - 1;
    });
    _values[slot] += amount;
  }

  _BuiltFlows finish({List<String> stages = const <String>[]}) {
    final builtLinks = <_SankeyInputLink>[
      for (var i = 0; i < _linkPairs.length; i++)
        _SankeyInputLink(_linkPairs[i].$1, _linkPairs[i].$2, _values[i]),
    ];
    return _BuiltFlows(
      names: List<String>.unmodifiable(_names),
      stages: List<String>.unmodifiable(stages),
      nodeStages: List<int>.unmodifiable(_nodeStages),
      nodeTints: List<int>.unmodifiable(_nodeTints),
      links: List<_SankeyInputLink>.unmodifiable(builtLinks),
      linkTints: List<int>.unmodifiable(_linkTints),
      values: List<double>.unmodifiable(_values),
    );
  }
}

enum _FlowHoverKind { node, link }

class _FlowSurface extends StatefulWidget {
  const _FlowSurface({
    required this.flows,
    required this.align,
    required this.nodeWidth,
    required this.nodePadding,
    required this.linkOpacity,
    required this.tooltip,
    required this.semanticLabel,
    this.listenable,
    required this.rebuildFlows,
  });

  final _BuiltFlows flows;
  final BuiSankeyAlign align;
  final double nodeWidth;
  final double nodePadding;
  final double linkOpacity;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;
  final Listenable? listenable;
  final _BuiltFlows Function() rebuildFlows;

  @override
  State<_FlowSurface> createState() => _FlowSurfaceState();
}

class _FlowSurfaceState extends State<_FlowSurface> {
  final BuiChartInteractionController _controller =
      BuiChartInteractionController();
  (_FlowHoverKind, int)? _hoveredTarget;
  late _BuiltFlows _flows = widget.flows;

  @override
  void initState() {
    super.initState();
    widget.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(_FlowSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable) {
      oldWidget.listenable?.removeListener(_onDataChanged);
      widget.listenable?.addListener(_onDataChanged);
    }
    _flows = widget.rebuildFlows();
  }

  @override
  void dispose() {
    widget.listenable?.removeListener(_onDataChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onDataChanged() {
    if (!mounted) return;
    setState(() {
      _flows = widget.rebuildFlows();
      _hoveredTarget = null;
      _controller.clearHover();
    });
  }

  (_FlowHoverKind, int)? _hitTest(
    _SankeyGraph graph,
    Offset cursor,
    double scale,
  ) {
    for (var i = 0; i < graph.nodes.length; i++) {
      final n = graph.nodes[i];
      if (cursor.dx >= n.x0 - 2.0 &&
          cursor.dx <= n.x1 + 2.0 &&
          cursor.dy >= n.y0 - 1.0 &&
          cursor.dy <= n.y1 + 1.0) {
        return (_FlowHoverKind.node, i);
      }
    }
    for (var i = 0; i < graph.links.length; i++) {
      final l = graph.links[i];
      final source = graph.nodes[l.source];
      final target = graph.nodes[l.target];
      final span = target.x0 - source.x1;
      if (span <= 0.0 || cursor.dx < source.x1 || cursor.dx > target.x0) {
        continue;
      }
      final t = (cursor.dx - source.x1) / span;
      final ease = t * t * (3.0 - 2.0 * t);
      final middle = l.y0 + (l.y1 - l.y0) * ease;
      final half =
          math.max(
            _kMinRibbon * scale,
            l.sourceWidth + (l.targetWidth - l.sourceWidth) * t,
          ) *
          0.5;
      if ((cursor.dy - middle).abs() <= half + 1.5) {
        return (_FlowHoverKind.link, i);
      }
    }
    return null;
  }

  BuiTooltipPayload? _buildTooltip(
    (_FlowHoverKind, int) target,
    _SankeyGraph graph,
    Offset anchor,
    Size viewportSize,
    BuiChartTheme chartTheme,
  ) {
    double sumLinks(List<int> indices) {
      var s = 0.0;
      for (final idx in indices) {
        if (idx >= 0 && idx < _flows.values.length) s += _flows.values[idx];
      }
      return s;
    }

    final String title;
    final double amount;
    final Color accent;

    if (target.$1 == _FlowHoverKind.node) {
      final idx = target.$2;
      if (idx < 0 || idx >= graph.nodes.length) return null;
      final laid = graph.nodes[idx];
      title = _flows.names[idx];
      amount = math.max(sumLinks(laid.targetLinks), sumLinks(laid.sourceLinks));
      accent = chartTheme.colors.series(_flows.nodeTints[idx]);
    } else {
      final idx = target.$2;
      if (idx < 0 || idx >= graph.links.length) return null;
      final laid = graph.links[idx];
      title = '${_flows.names[laid.source]} → ${_flows.names[laid.target]}';
      amount = _flows.values[idx];
      accent = chartTheme.colors.series(_flows.linkTints[idx]);
    }

    return BuiTooltipPayload(
      localAnchor: anchor,
      viewportSize: viewportSize,
      title: title,
      accentColor: accent,
      rows: <BuiTooltipRow>[
        BuiTooltipRow(
          label: 'Value',
          value: BuiChartFormat.trimmed(amount),
          numericValue: amount,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_flows.isEmpty) {
      return BuiChartSemantics.wrapChart(
        context: context,
        chartLabel: widget.semanticLabel,
        summaryValue: 'Empty flow chart',
        child: const BuiChartEmptyState(),
      );
    }

    final chartTheme = BuiChartTheme.of(context);
    final scale = chartTheme.metrics.scale;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final w = math.max(
          1.0,
          constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0,
        );
        final h = math.max(
          1.0,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 240.0,
        );
        final canvasSize = Size(w, h);
        final canvasBounds = Offset.zero & canvasSize;

        final topInset = (_flows.stages.isEmpty ? 6.0 : _kStageHeader) * scale;
        final sideMargin = math.min(w * 0.18, (_kLabelSpace * 0.25) * scale);
        final engine = _SankeyLayoutEngine(
          nodeWidth: widget.nodeWidth * scale,
          nodePadding: widget.nodePadding * scale,
          align: widget.align,
          x0: sideMargin,
          y0: topInset,
          x1: math.max(sideMargin + 1.0, w - sideMargin),
          y1: math.max(topInset + 1.0, h - 6.0 * scale),
        );
        final graph = engine.compute(_flows.names.length, _flows.links);

        final semanticMarks = <BuiSemanticMark>[];
        if (graph.nodes.length <= 64) {
          for (var i = 0; i < graph.nodes.length; i++) {
            final n = graph.nodes[i];
            final rect = Rect.fromLTRB(
              n.x0,
              n.y0,
              math.max(n.x0 + 2.0, n.x1),
              math.max(n.y0 + 2.0, n.y1),
            ).intersect(canvasBounds);
            if (rect.width > 0 && rect.height > 0) {
              final captured = i;
              semanticMarks.add(
                BuiSemanticMark(
                  bounds: rect,
                  label: _flows.names[i],
                  value: BuiChartFormat.trimmed(n.value),
                  onTap: () {
                    final target = (_FlowHoverKind.node, captured);
                    final anchor = rect.center;
                    setState(() => _hoveredTarget = target);
                    _controller.setHover(
                      localPosition: anchor,
                      pointIndex: captured,
                      tooltip: _buildTooltip(
                        target,
                        graph,
                        anchor,
                        canvasSize,
                        chartTheme,
                      ),
                    );
                  },
                ),
              );
            }
          }
        }

        final surface = Stack(
          fit: StackFit.passthrough,
          children: <Widget>[
            CustomPaint(
              size: canvasSize,
              painter: _FlowCanvasPainter(
                flows: _flows,
                graph: graph,
                hoveredTarget: _hoveredTarget,
                linkOpacity: widget.linkOpacity,
                chartTheme: chartTheme,
              ),
            ),
            BuiChartCrosshairAndTooltipOverlay(
              controller: _controller,
              plotRect: canvasBounds,
              tooltipConfig: widget.tooltip,
            ),
          ],
        );

        return BuiChartSemantics.wrapChart(
          context: context,
          chartLabel: widget.semanticLabel,
          summaryValue:
              '${graph.nodes.length} nodes, ${graph.links.length} flows',
          marks: semanticMarks,
          onKeyEvent: (FocusNode _, KeyEvent event) {
            return _controller.handlePointStepKey(
              event,
              pointCount: graph.nodes.length,
              onActivateIndex: (int nextIdx) {
                final n = graph.nodes[nextIdx];
                final anchor = Offset((n.x0 + n.x1) * 0.5, (n.y0 + n.y1) * 0.5);
                final target = (_FlowHoverKind.node, nextIdx);
                setState(() => _hoveredTarget = target);
                _controller.setHover(
                  localPosition: anchor,
                  pointIndex: nextIdx,
                  tooltip: _buildTooltip(
                    target,
                    graph,
                    anchor,
                    canvasSize,
                    chartTheme,
                  ),
                );
              },
            );
          },
          child: MouseRegion(
            onHover: (PointerHoverEvent e) {
              final hit = _hitTest(graph, e.localPosition, scale);
              if (_hoveredTarget != hit) {
                setState(() => _hoveredTarget = hit);
              }
              if (hit == null) {
                _controller.clearHover();
              } else {
                _controller.setHover(
                  localPosition: e.localPosition,
                  tooltip: _buildTooltip(
                    hit,
                    graph,
                    e.localPosition,
                    canvasSize,
                    chartTheme,
                  ),
                );
              }
            },
            onExit: (_) {
              if (_hoveredTarget != null) {
                setState(() => _hoveredTarget = null);
              }
              _controller.clearHover();
            },
            child: surface,
          ),
        );
      },
    );
  }
}

class _FlowCanvasPainter extends CustomPainter {
  const _FlowCanvasPainter({
    required this.flows,
    required this.graph,
    required this.hoveredTarget,
    required this.linkOpacity,
    required this.chartTheme,
  });

  final _BuiltFlows flows;
  final _SankeyGraph graph;
  final (_FlowHoverKind, int)? hoveredTarget;
  final double linkOpacity;
  final BuiChartTheme chartTheme;

  bool _isLinkActive(int linkIndex) {
    final hover = hoveredTarget;
    if (hover == null) return true;
    if (hover.$1 == _FlowHoverKind.link) return hover.$2 == linkIndex;
    final link = graph.links[linkIndex];
    return link.source == hover.$2 || link.target == hover.$2;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (graph.nodes.isEmpty) return;
    final scale = chartTheme.metrics.scale;
    final fontSize =
        BuiAxisLabelsLayout.textSize * scale * chartTheme.metrics.textScale;

    final linkPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    for (var i = 0; i < graph.links.length; i++) {
      final link = graph.links[i];
      final source = graph.nodes[link.source];
      final target = graph.nodes[link.target];
      final alpha = _isLinkActive(i) ? linkOpacity : linkOpacity * 0.35;
      final tint = flows.linkTints[i];
      linkPaint.color = chartTheme.colors
          .series(tint)
          .withValues(alpha: alpha.clamp(0.0, 1.0));
      canvas.drawPath(
        _buildRibbonPath(source, target, link, _kMinRibbon * scale),
        linkPaint,
      );
    }

    final nodePaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < graph.nodes.length; i++) {
      final node = graph.nodes[i];
      final rect = Rect.fromLTRB(
        node.x0,
        node.y0,
        node.x1,
        math.max(node.y0 + 1.0, node.y1),
      );
      nodePaint.color = chartTheme.colors.series(flows.nodeTints[i]);
      canvas.drawRect(rect, nodePaint);

      final midY = (node.y0 + node.y1) * 0.5 - fontSize * 0.55;
      final onLeftHalf = node.x0 < size.width * 0.5;
      final textX = onLeftHalf ? node.x1 + 6.0 * scale : node.x0 - 6.0 * scale;
      final align = onLeftHalf ? TextAlign.left : TextAlign.right;
      BuiAxesAndGridPainter.paintChartText(
        canvas,
        flows.names[i],
        Offset(textX, midY),
        metrics: chartTheme.metrics,
        color: chartTheme.frame.foreground,
        fontSize: fontSize,
        align: align,
        clampHorizontalBounds: (2.0 * scale, size.width - 2.0 * scale),
      );
    }

    for (var stage = 0; stage < flows.stages.length; stage++) {
      double? colCenterX;
      for (var i = 0; i < graph.nodes.length; i++) {
        if (flows.nodeStages[i] == stage) {
          final cx = (graph.nodes[i].x0 + graph.nodes[i].x1) * 0.5;
          if (colCenterX == null || cx < colCenterX) colCenterX = cx;
        }
      }
      if (colCenterX != null && colCenterX.isFinite) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          flows.stages[stage],
          Offset(colCenterX, 2.0 * scale),
          metrics: chartTheme.metrics,
          color: chartTheme.frame.mutedForeground,
          fontSize: fontSize,
          align: TextAlign.center,
          clampHorizontalBounds: (2.0 * scale, size.width - 2.0 * scale),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FlowCanvasPainter oldDelegate) =>
      oldDelegate.flows != flows ||
      oldDelegate.graph != graph ||
      oldDelegate.hoveredTarget != hoveredTarget ||
      oldDelegate.linkOpacity != linkOpacity ||
      oldDelegate.chartTheme != chartTheme;
}

// ============================================================================
// 1. BuiSankey (`#46` `sankey`)
// ============================================================================

/// Sankey flow diagram ported 1:1 from `sankey` in
/// `addons/bui-charts/src/derived/flow.rs`.
class BuiSankey<T> extends StatelessWidget {
  const BuiSankey({
    super.key,
    required this.data,
    required this.source,
    required this.target,
    required this.value,
    this.nodeWidth = 12.0,
    this.nodePadding = 12.0,
    this.linkOpacity = 0.4,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Sankey',
  });

  final BuiDataset<T> data;
  final String Function(T row) source;
  final String Function(T row) target;
  final double Function(T row) value;
  final double nodeWidth;
  final double nodePadding;
  final double linkOpacity;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;

  _BuiltFlows _buildFlows() {
    final builder = _FlowGraphBuilder();
    for (final item in data.rows) {
      final from = builder.node(0, source(item));
      final to = builder.node(0, target(item));
      builder.addLink(from, to, from, value(item));
    }
    return builder.finish();
  }

  @override
  Widget build(BuildContext context) {
    return _FlowSurface(
      flows: _buildFlows(),
      align: BuiSankeyAlign.justify,
      nodeWidth: nodeWidth,
      nodePadding: nodePadding,
      linkOpacity: linkOpacity,
      tooltip: tooltip,
      semanticLabel: semanticLabel,
      listenable: data.listenable,
      rebuildFlows: _buildFlows,
    );
  }
}

// ============================================================================
// 2. BuiAlluvial (`#52` `alluvial`)
// ============================================================================

/// Multi-stage categorical Alluvial flow diagram ported 1:1 from `alluvial` in
/// `addons/bui-charts/src/derived/flow.rs`.
class BuiAlluvial<T> extends StatelessWidget {
  const BuiAlluvial({
    super.key,
    required this.data,
    required this.stages,
    this.value,
    this.nodeWidth = 12.0,
    this.nodePadding = 12.0,
    this.linkOpacity = 0.4,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Alluvial',
  });

  final BuiDataset<T> data;
  final List<BuiAlluvialStageSpec<T>> stages;
  final double Function(T row)? value;
  final double nodeWidth;
  final double nodePadding;
  final double linkOpacity;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;

  _BuiltFlows _buildFlows() {
    final builder = _FlowGraphBuilder();
    if (stages.isNotEmpty) {
      final firstStage = stages.first;
      for (final item in data.rows) {
        final amount = value != null ? value!(item) : 1.0;
        final originTint = builder.tint(firstStage.value(item));
        int? prevNode;
        for (var s = 0; s < stages.length; s++) {
          final label = stages[s].value(item);
          final nodeTint = builder.tint(label);
          final curNode = builder.node(s, label, tintOverride: nodeTint);
          if (prevNode != null) {
            builder.addLink(prevNode, curNode, originTint, amount);
          }
          prevNode = curNode;
        }
      }
    }
    return builder.finish(stages: <String>[for (final s in stages) s.name]);
  }

  @override
  Widget build(BuildContext context) {
    return _FlowSurface(
      flows: _buildFlows(),
      align: BuiSankeyAlign.justify,
      nodeWidth: nodeWidth,
      nodePadding: nodePadding,
      linkOpacity: linkOpacity,
      tooltip: tooltip,
      semanticLabel: semanticLabel,
      listenable: data.listenable,
      rebuildFlows: _buildFlows,
    );
  }
}

// ============================================================================
// 3. BuiSankeyFunnel (`#53` `sankey-funnel`)
// ============================================================================

/// Multi-channel Sankey conversion funnel with per-stage drop-off bands ported
/// 1:1 from `sankey_funnel` in `addons/bui-charts/src/derived/flow.rs`.
class BuiSankeyFunnel<T> extends StatelessWidget {
  const BuiSankeyFunnel({
    super.key,
    required this.data,
    required this.stages,
    required this.name,
    required this.value,
    this.sourceLabel = 'Source',
    this.dropLabel = 'Dropped',
    this.drops = true,
    this.nodeWidth = 12.0,
    this.nodePadding = 12.0,
    this.linkOpacity = 0.4,
    this.tooltip = const BuiTooltipConfig.single(),
    this.semanticLabel = 'Sankey Funnel',
  });

  final BuiDataset<T> data;
  final List<String> stages;
  final String Function(T row) name;
  final double Function(T row, int stageIndex) value;
  final String sourceLabel;
  final String dropLabel;
  final bool drops;
  final double nodeWidth;
  final double nodePadding;
  final double linkOpacity;
  final BuiTooltipConfig tooltip;
  final String semanticLabel;

  _BuiltFlows _buildFlows() {
    final builder = _FlowGraphBuilder();
    final rows = data.rows;
    final channelCount = rows.length;

    for (var ch = 0; ch < channelCount; ch++) {
      final item = rows[ch];
      final entryNode = builder.node(0, name(item), tintOverride: ch);
      var prevNode = entryNode;
      var prevReached = double.infinity;

      for (var s = 0; s < stages.length; s++) {
        final raw = value(item, s);
        final reached = raw.isFinite
            ? math.max(0.0, math.min(raw, prevReached))
            : 0.0;
        final stageNode = builder.node(
          s + 1,
          stages[s],
          tintOverride: channelCount + s,
        );
        builder.addLink(prevNode, stageNode, ch, reached);
        if (drops && s > 0) {
          final lost = prevReached - reached;
          final sinkLabel = '$dropLabel after ${stages[s - 1]}';
          final sinkNode = builder.node(
            s + 1,
            sinkLabel,
            tintOverride: channelCount + stages.length,
          );
          builder.addLink(prevNode, sinkNode, ch, lost);
        }
        prevNode = stageNode;
        prevReached = reached;
      }
    }

    return builder.finish(stages: <String>[sourceLabel, ...stages]);
  }

  @override
  Widget build(BuildContext context) {
    return _FlowSurface(
      flows: _buildFlows(),
      align: BuiSankeyAlign.left,
      nodeWidth: nodeWidth,
      nodePadding: nodePadding,
      linkOpacity: linkOpacity,
      tooltip: tooltip,
      semanticLabel: semanticLabel,
      listenable: data.listenable,
      rebuildFlows: _buildFlows,
    );
  }
}
