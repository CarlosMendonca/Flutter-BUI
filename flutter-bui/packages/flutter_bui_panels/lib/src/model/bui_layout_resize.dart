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

import 'bui_layout_tree.dart';
import 'bui_layout_types.dart';

/// Standard divider snap fractions when holding Shift (`DIVIDER_SNAPS` in `drag.rs`).
const List<double> kBuiDividerSnaps = <double>[
  0.25,
  1.0 / 3.0,
  0.5,
  2.0 / 3.0,
  0.75,
];

/// Snaps [position] to the closest fraction in [snaps] when within [threshold].
double snapDividerPosition(
  double position, {
  List<double> snaps = kBuiDividerSnaps,
  double threshold = 0.025,
}) {
  var best = position;
  var bestDist = threshold;
  for (final double s in snaps) {
    final dist = (position - s).abs();
    if (dist <= bestDist) {
      bestDist = dist;
      best = s;
    }
  }
  return best;
}

class _ResizeGroup {
  const _ResizeGroup({
    required this.nodeId,
    required this.ids,
    required this.cramped,
  });

  final String nodeId;
  final List<int> ids;
  final bool cramped;
}

class _ResizeGraph {
  _ResizeGraph({
    required this.entries,
    required this.metrics,
    required this.axis,
    required this.pixels,
  });

  final BuiLayoutEntries entries;
  final BuiPixelMetrics metrics;
  final BuiSplitAxis axis;
  final double pixels;

  final List<double> pos = <double>[];
  final List<List<(int, double)>> next = <List<(int, double)>>[];
  final List<List<(int, double)>> prev = <List<(int, double)>>[];
  final List<_ResizeGroup> groups = <_ResizeGroup>[];

  int position(double at) {
    pos.add(at);
    next.add(<(int, double)>[]);
    prev.add(<(int, double)>[]);
    return pos.length - 1;
  }

  void atLeast(int from, int to, double gap) {
    next[from].add((to, gap));
    prev[to].add((from, gap));
  }

  double scaleOf(String id) => entries.get(id)?.scale ?? 1.0;

  double minOf(BuiLayoutNode node) =>
      metrics.minExtent(node, axis) * scaleOf(node.id) / pixels;

  bool crampedAlong(BuiSplitNode node) {
    final own = scaleOf(node.id);
    final factor = scaleOf(node.children.first.id) / own;
    if (factor >= 1.0 - 1e-9) {
      return false;
    }
    final rect = entries.rect(node.id) ?? BuiPanelRect.unit;
    final size = rect.len(axis) * pixels / own;
    var need = 0.0;
    for (final BuiLayoutNode c in node.children) {
      need += metrics.minExtent(c, axis);
    }
    return size / need <= factor + 1e-9;
  }

  void walk(BuiLayoutNode node, int a, int b) {
    switch (node) {
      case BuiPanelNode():
        atLeast(a, b, minOf(node));
      case BuiStageNode(:final child):
        if (child != null) {
          walk(child, a, b);
        } else {
          atLeast(a, b, minOf(node));
        }
      case BuiSplitNode(:final id, :final axis, :final children):
        if (axis != this.axis) {
          for (final BuiLayoutNode c in children) {
            walk(c, a, b);
          }
          return;
        }
        final ids = <int>[a];
        for (var i = 1; i < children.length; i++) {
          final lo = entries.rect(children[i].id)?.lo(this.axis) ?? 0.0;
          ids.add(position(lo));
        }
        ids.add(b);
        groups.add(
          _ResizeGroup(nodeId: id, ids: ids, cramped: crampedAlong(node)),
        );
        for (var i = 0; i < children.length; i++) {
          walk(children[i], ids[i], ids[i + 1]);
        }
    }
  }
}

List<int> _topologicalOrder(List<List<(int, double)>> next) {
  final incoming = List<int>.filled(next.length, 0);
  for (final List<(int, double)> edges in next) {
    for (final (int to, _) in edges) {
      incoming[to] += 1;
    }
  }
  final queue = Queue<int>();
  for (var v = 0; v < incoming.length; v++) {
    if (incoming[v] == 0) {
      queue.add(v);
    }
  }
  final order = <int>[];
  while (queue.isNotEmpty) {
    final u = queue.removeFirst();
    order.add(u);
    for (final (int to, _) in next[u]) {
      incoming[to] -= 1;
      if (incoming[to] == 0) {
        queue.add(to);
      }
    }
  }
  return order;
}

BuiLayoutNode _reweighTree(
  BuiLayoutNode node,
  Map<String, List<double>> newWeights,
) {
  return switch (node) {
    BuiPanelNode() => node,
    BuiStageNode(:final id, :final child) => BuiStageNode(
      id: id,
      child: child == null ? null : _reweighTree(child, newWeights),
    ),
    BuiSplitNode(:final id, :final axis, :final weights, :final children) =>
      BuiSplitNode(
        id: id,
        axis: axis,
        weights: newWeights[id] ?? weights,
        children: children
            .map((BuiLayoutNode c) => _reweighTree(c, newWeights))
            .toList(),
      ),
  };
}

/// Interactive divider drag solver that pushes neighboring splits while
/// honoring minimum panel extents (`BoundaryDrag` in `model/resize.rs`).
class BuiBoundaryDrag {
  BuiBoundaryDrag._({
    required this.axis,
    required this.start,
    required this.min,
    required this.max,
    required this._root,
    required this._metrics,
    required this._groups,
    required this._pos,
    required this._ahead,
    required this._behind,
    required this._handle,
    required this._reachMin,
    required this._reachMax,
    required this._beside,
  });

  final BuiSplitAxis axis;
  final double start;
  double min;
  double max;

  final BuiLayoutNode _root;
  final BuiPixelMetrics _metrics;
  final List<_ResizeGroup> _groups;
  final List<double> _pos;
  final List<double> _ahead;
  final List<double> _behind;
  final int _handle;
  final double _reachMin;
  final double _reachMax;
  final String _beside;

  BuiLayoutNode? _solve(double p) {
    final moved = List<double>.generate(_pos.length, (int v) {
      final at = _pos[v];
      if (p >= start) {
        if (_ahead[v] > double.negativeInfinity) {
          return math.max(at, p + _ahead[v]);
        }
        return at;
      }
      if (_behind[v] > double.negativeInfinity) {
        return math.min(at, p - _behind[v]);
      }
      return at;
    });
    moved[_handle] = p;

    final updatedWeights = <String, List<double>>{};
    for (final _ResizeGroup g in _groups) {
      final before = <double>[];
      final after = <double>[];
      for (var i = 0; i < g.ids.length - 1; i++) {
        before.add(_pos[g.ids[i + 1]] - _pos[g.ids[i]]);
        after.add(moved[g.ids[i + 1]] - moved[g.ids[i]]);
      }
      final total = sumDoubles(after);
      final was = sumDoubles(before);
      var unchanged = true;
      for (var i = 0; i < after.length; i++) {
        if ((after[i] / total - before[i] / was).abs() >= 1e-12) {
          unchanged = false;
          break;
        }
      }
      if (unchanged) {
        continue;
      }
      if (g.cramped) {
        var interiorStatic = true;
        for (var i = 1; i < g.ids.length - 1; i++) {
          if (moved[g.ids[i]] != _pos[g.ids[i]]) {
            interiorStatic = false;
            break;
          }
        }
        if (interiorStatic) {
          continue;
        }
      }
      updatedWeights[g.nodeId] = after
          .map((double a) => a / total)
          .toList(growable: false);
    }
    if (updatedWeights.isEmpty) {
      return null;
    }
    return _reweighTree(_root, updatedWeights);
  }

  double _landed(BuiLayoutNode? layout) {
    if (layout == null) {
      return start;
    }
    final rects = computeLayoutRects(layout, metrics: _metrics);
    return rects.rect(_beside)?.lo(axis) ?? start;
  }

  /// Solves the updated layout root when the divider is dragged to normalized
  /// coordinate [target].
  BuiLayoutNode to(double target) {
    final p = target.clamp(min, max);
    final guess = _solve(p.clamp(_reachMin, _reachMax));
    if ((_landed(guess) - p).abs() < 1e-9) {
      return guess ?? _root;
    }
    var below = p >= start ? start : _reachMin;
    var above = p >= start ? _reachMax : start;
    for (var i = 0; i < 50; i++) {
      if (above - below <= 1e-12) {
        break;
      }
      final mid = (below + above) / 2.0;
      if (_landed(_solve(mid)) < p) {
        below = mid;
      } else {
        above = mid;
      }
    }
    return _solve(p >= start ? above : below) ?? _root;
  }
}

/// Initializes a [BuiBoundaryDrag] for divider [index] of [splitId]
/// (`drag_boundary` in `model/resize.rs`).
BuiBoundaryDrag? startBoundaryDrag({
  required BuiLayoutNode root,
  required BuiPixelMetrics metrics,
  required String splitId,
  required int index,
}) {
  final entries = computeLayoutRects(root, metrics: metrics);
  final dragged = entries.get(splitId);
  if (dragged == null) {
    return null;
  }
  final kind = dragged.kind;
  if (kind is! BuiSplitEntryKind ||
      index < 0 ||
      index + 1 >= kind.children.length) {
    return null;
  }
  final axis = kind.axis;
  final pixels = axis == BuiSplitAxis.x ? metrics.width : metrics.height;
  if (pixels <= 0.0) {
    return null;
  }

  final graph = _ResizeGraph(
    entries: entries,
    metrics: metrics,
    axis: axis,
    pixels: pixels,
  );
  final rootRect = entries.rect(root.id);
  if (rootRect == null) {
    return null;
  }
  final first = graph.position(rootRect.lo(axis));
  final last = graph.position(rootRect.lo(axis) + rootRect.len(axis));
  graph.walk(root, first, last);

  _ResizeGroup? targetGroup;
  for (final _ResizeGroup g in graph.groups) {
    if (g.nodeId == splitId) {
      targetGroup = g;
      break;
    }
  }
  if (targetGroup == null) {
    return null;
  }
  final handle = targetGroup.ids[index + 1];
  final order = _topologicalOrder(graph.next);

  final ahead = List<double>.filled(graph.pos.length, double.negativeInfinity);
  ahead[handle] = 0.0;
  for (final int u in order) {
    if (ahead[u] > double.negativeInfinity) {
      for (final (int to, double gap) in graph.next[u]) {
        ahead[to] = math.max(ahead[to], ahead[u] + gap);
      }
    }
  }

  final behind = List<double>.filled(graph.pos.length, double.negativeInfinity);
  behind[handle] = 0.0;
  for (var i = order.length - 1; i >= 0; i--) {
    final u = order[i];
    if (behind[u] > double.negativeInfinity) {
      for (final (int from, double gap) in graph.prev[u]) {
        behind[from] = math.max(behind[from], behind[u] + gap);
      }
    }
  }

  final start = graph.pos[handle];
  final reachMax = math.max(start, graph.pos[last] - ahead[last]);
  final reachMin = math.min(start, graph.pos[first] + behind[first]);

  final drag = BuiBoundaryDrag._(
    axis: axis,
    start: start,
    min: start,
    max: start,
    root: root,
    metrics: metrics,
    groups: graph.groups,
    pos: graph.pos,
    ahead: ahead,
    behind: behind,
    handle: handle,
    reachMin: reachMin,
    reachMax: reachMax,
    beside: kind.children[index + 1],
  );
  drag.min = reachMin == start
      ? start
      : math.min(start, drag._landed(drag._solve(reachMin)));
  drag.max = reachMax == start
      ? start
      : math.max(start, drag._landed(drag._solve(reachMax)));
  return drag;
}
