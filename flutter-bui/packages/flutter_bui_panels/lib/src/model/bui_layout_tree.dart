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

import 'package:meta/meta.dart';

import 'bui_layout_types.dart';

/// Sums a list of doubles.
double sumDoubles(Iterable<double> values) {
  var total = 0.0;
  for (final double v in values) {
    total += v;
  }
  return total;
}

/// Discriminated node metadata stored in [BuiLayoutEntries] (`Kind` in `model/tree.rs`).
@immutable
sealed class BuiLayoutEntryKind {
  const BuiLayoutEntryKind();
}

/// Entry kind marker for a leaf [BuiPanelNode].
@immutable
final class BuiPanelEntryKind extends BuiLayoutEntryKind {
  const BuiPanelEntryKind();
}

/// Entry kind marker for a [BuiStageNode] referencing its optional [child] ID.
@immutable
final class BuiStageEntryKind extends BuiLayoutEntryKind {
  const BuiStageEntryKind({this.child});

  final String? child;
}

/// Entry kind marker for a [BuiSplitNode] recording its [axis], [weights], and [children] IDs.
@immutable
final class BuiSplitEntryKind extends BuiLayoutEntryKind {
  BuiSplitEntryKind({
    required this.axis,
    required List<double> weights,
    required List<String> children,
  }) : weights = List<double>.unmodifiable(weights),
       children = List<String>.unmodifiable(children);

  final BuiSplitAxis axis;
  final List<double> weights;
  final List<String> children;
}

/// Computed layout geometry for one node or sibling range (`Entry` in `model/tree.rs`).
@immutable
class BuiLayoutEntry {
  const BuiLayoutEntry({
    required this.id,
    required this.kind,
    required this.rect,
    this.parent,
    this.scale = 1.0,
    this.isRange = false,
  });

  final String id;
  final BuiLayoutEntryKind kind;
  final BuiPanelRect rect;
  final String? parent;
  final double scale;
  final bool isRange;
}

/// Ordered lookup table of laid-out node rectangles (`Entries` in `model/tree.rs`).
class BuiLayoutEntries {
  final Map<String, BuiLayoutEntry> _map = <String, BuiLayoutEntry>{};
  final List<String> _order = <String>[];

  BuiLayoutEntry? get(String id) => _map[id];
  bool contains(String id) => _map.containsKey(id);
  BuiPanelRect? rect(String id) => _map[id]?.rect;
  int get length => _map.length;
  bool get isEmpty => _map.isEmpty;
  bool get isNotEmpty => _map.isNotEmpty;
  List<String> get ids => List<String>.unmodifiable(_order);

  Iterable<BuiLayoutEntry> get values sync* {
    for (final String id in _order) {
      final entry = _map[id];
      if (entry != null) {
        yield entry;
      }
    }
  }

  void insert(BuiLayoutEntry entry) {
    if (!_map.containsKey(entry.id)) {
      _order.add(entry.id);
    }
    _map[entry.id] = entry;
  }

  List<String> leafIds(String id) {
    final out = <String>[];
    _collectLeaves(id, out);
    return out;
  }

  void _collectLeaves(String id, List<String> out) {
    final entry = _map[id];
    if (entry == null) {
      return;
    }
    switch (entry.kind) {
      case BuiPanelEntryKind():
      case BuiStageEntryKind(child: null):
        out.add(entry.id);
      case BuiStageEntryKind(child: final String child):
        _collectLeaves(child, out);
      case BuiSplitEntryKind(children: final List<String> children):
        for (final String c in children) {
          _collectLeaves(c, out);
        }
    }
  }

  bool containsNode(String ancestor, String id) {
    if (ancestor == id) {
      return true;
    }
    final kind = _map[ancestor]?.kind;
    return switch (kind) {
      BuiStageEntryKind(child: final String child) => containsNode(child, id),
      BuiSplitEntryKind(children: final List<String> children) => children.any(
        (String c) => containsNode(c, id),
      ),
      _ => false,
    };
  }
}

/// Viewport and minimum-extent provider for layout computation (`Metrics` in `model/tree.rs`).
abstract interface class BuiLayoutMetrics {
  double get width;
  double get height;
  double minExtent(BuiLayoutNode node, BuiSplitAxis axis);
}

/// Standard pixel-space layout metrics (`PixelMetrics` in `model/tree.rs`).
@immutable
class BuiPixelMetrics implements BuiLayoutMetrics {
  const BuiPixelMetrics({
    required this.width,
    required this.height,
    this.gap = 6.0,
    this.tabbarHeight = 34.0,
    this.panelMinWidth = 80.0,
  });

  @override
  final double width;

  @override
  final double height;

  final double gap;
  final double tabbarHeight;
  final double panelMinWidth;

  @override
  double minExtent(BuiLayoutNode node, BuiSplitAxis axis) {
    final double base;
    if (node is BuiStageNode && node.child == null) {
      base = 120.0;
    } else if (axis == BuiSplitAxis.x) {
      base = panelMinWidth;
    } else {
      base = tabbarHeight + 28.0;
    }
    return base + gap;
  }
}

BuiLayoutEntryKind _kindOf(BuiLayoutNode node, [List<double>? weights]) {
  return switch (node) {
    BuiPanelNode() => const BuiPanelEntryKind(),
    BuiStageNode(:final child) => BuiStageEntryKind(child: child?.id),
    BuiSplitNode(:final axis, :final weights, :final children) =>
      BuiSplitEntryKind(
        axis: axis,
        weights: weights,
        children: children.map((BuiLayoutNode c) => c.id).toList(),
      ),
  }.let((BuiLayoutEntryKind kind) {
    if (weights != null && node is BuiSplitNode) {
      return BuiSplitEntryKind(
        axis: node.axis,
        weights: weights,
        children: node.children.map((BuiLayoutNode c) => c.id).toList(),
      );
    }
    return kind;
  });
}

extension _LetExt<T> on T {
  R let<R>(R Function(T value) fn) => fn(this);
}

/// Computes normalized layout rectangles for every node in [root]
/// (`layout_rects` in `model/tree.rs`).
BuiLayoutEntries computeLayoutRects(
  BuiLayoutNode? root, {
  BuiLayoutMetrics? metrics,
}) {
  final out = BuiLayoutEntries();
  if (root != null) {
    if (metrics == null || metrics.width <= 0.0 || metrics.height <= 0.0) {
      _byWeights(root, BuiPanelRect.unit, null, out);
    } else {
      _withMinimums(
        root,
        BuiPanelRect.unit,
        (metrics.width, metrics.height),
        1.0,
        null,
        metrics,
        out,
      );
    }
  }
  return out;
}

BuiPanelRect _sliceRect(
  BuiPanelRect rect,
  BuiSplitAxis axis,
  double offset,
  double share,
) {
  return switch (axis) {
    BuiSplitAxis.x => rect.copyWith(
      x: rect.x + offset * rect.w,
      w: rect.w * share,
    ),
    BuiSplitAxis.y => rect.copyWith(
      y: rect.y + offset * rect.h,
      h: rect.h * share,
    ),
  };
}

void _byWeights(
  BuiLayoutNode node,
  BuiPanelRect rect,
  String? parent,
  BuiLayoutEntries out,
) {
  out.insert(
    BuiLayoutEntry(
      id: node.id,
      kind: _kindOf(node),
      rect: rect,
      parent: parent,
    ),
  );
  switch (node) {
    case BuiStageNode(:final id, :final child):
      if (child != null) {
        _byWeights(child, rect, id, out);
      }
    case BuiSplitNode(:final id, :final axis, :final weights, :final children):
      final total = sumDoubles(weights);
      var offset = 0.0;
      for (var i = 0; i < children.length; i++) {
        final w = i < weights.length ? weights[i] : 1.0;
        final share = total > 0.0 ? w / total : 1.0 / children.length;
        _byWeights(children[i], _sliceRect(rect, axis, offset, share), id, out);
        offset += share;
      }
    case BuiPanelNode():
      break;
  }
}

void _withMinimums(
  BuiLayoutNode node,
  BuiPanelRect rect,
  (double, double) size,
  double scale,
  String? parent,
  BuiLayoutMetrics metrics,
  BuiLayoutEntries out,
) {
  void insertLeaf() {
    out.insert(
      BuiLayoutEntry(
        id: node.id,
        kind: _kindOf(node),
        rect: rect,
        parent: parent,
        scale: scale,
      ),
    );
  }

  switch (node) {
    case BuiPanelNode():
      insertLeaf();
    case BuiStageNode(:final id, :final child):
      insertLeaf();
      if (child != null) {
        _withMinimums(child, rect, size, scale, id, metrics, out);
      }
    case BuiSplitNode(:final id, :final axis, :final weights, :final children):
      final alongX = axis == BuiSplitAxis.x;
      double pick((double, double) s) => alongX ? s.$1 : s.$2;
      final cross = axis.cross;
      final mins = children
          .map((BuiLayoutNode c) => metrics.minExtent(c, axis))
          .toList(growable: false);
      final needAlong = sumDoubles(mins);
      var needAcross = 0.0;
      for (final BuiLayoutNode c in children) {
        needAcross = math.max(needAcross, metrics.minExtent(c, cross));
      }
      final sizeAlong = pick(size);
      final sizeAcross = alongX ? size.$2 : size.$1;
      var sFactor = 1.0;
      if (needAlong > 0.0) {
        sFactor = math.min(sFactor, sizeAlong / needAlong);
      }
      if (needAcross > 0.0) {
        sFactor = math.min(sFactor, sizeAcross / needAcross);
      }
      if (sFactor <= 0.0 || !sFactor.isFinite) {
        sFactor = 1e-6;
      }
      final natural = (size.$1 / sFactor, size.$2 / sFactor);
      final naturalAlong = pick(natural);
      final extents = distributeWeights(naturalAlong, weights, mins);
      final fractions = extents
          .map((double e) => e / naturalAlong)
          .toList(growable: false);

      out.insert(
        BuiLayoutEntry(
          id: id,
          kind: _kindOf(node, fractions),
          rect: rect,
          parent: parent,
          scale: scale,
        ),
      );
      var offset = 0.0;
      for (var i = 0; i < children.length; i++) {
        final childSize = alongX
            ? (extents[i], natural.$2)
            : (natural.$1, extents[i]);
        _withMinimums(
          children[i],
          _sliceRect(rect, axis, offset, fractions[i]),
          childSize,
          scale * sFactor,
          id,
          metrics,
          out,
        );
        offset += fractions[i];
      }
  }
}

/// Water-filling distribution of [total] across [weights] subject to lower
/// bounds [mins] (`distribute` in `model/tree.rs`).
List<double> distributeWeights(
  double total,
  List<double> weights,
  List<double> mins,
) {
  final n = weights.length;
  final fixed = List<bool>.filled(n, false);
  while (true) {
    final free = <int>[];
    var fixedSum = 0.0;
    for (var i = 0; i < n; i++) {
      if (fixed[i]) {
        fixedSum += mins[i];
      } else {
        free.add(i);
      }
    }
    final left = total - fixedSum;
    var freeWeight = 0.0;
    for (final int i in free) {
      freeWeight += weights[i];
    }
    final extents = List<double>.generate(n, (int i) {
      if (fixed[i]) {
        return mins[i];
      }
      if (freeWeight > 0.0) {
        return left * weights[i] / freeWeight;
      }
      return left / free.length;
    });
    final under = <int>[];
    for (final int i in free) {
      if (extents[i] < mins[i] - 1e-9) {
        under.add(i);
      }
    }
    if (under.isEmpty) {
      return extents;
    }
    for (final int i in under) {
      fixed[i] = true;
    }
  }
}

/// Finds a node by [id] anywhere in [node].
BuiLayoutNode? findLayoutNode(BuiLayoutNode? node, String id) {
  if (node == null) {
    return null;
  }
  if (node.id == id) {
    return node;
  }
  return switch (node) {
    BuiPanelNode() => null,
    BuiStageNode(:final child) => findLayoutNode(child, id),
    BuiSplitNode(:final children) => () {
      for (final BuiLayoutNode c in children) {
        final found = findLayoutNode(c, id);
        if (found != null) {
          return found;
        }
      }
      return null;
    }(),
  };
}

/// Collects all [BuiPanelNode] leaves under [node] in depth-first order.
List<BuiPanelNode> panelsOf(BuiLayoutNode? node) {
  final out = <BuiPanelNode>[];
  void visit(BuiLayoutNode? n) {
    switch (n) {
      case null:
        return;
      case BuiPanelNode():
        out.add(n);
      case BuiStageNode(:final child):
        visit(child);
      case BuiSplitNode(:final children):
        for (final BuiLayoutNode c in children) {
          visit(c);
        }
    }
  }

  visit(node);
  return out;
}

/// Finds the unique [BuiStageNode] in [node], if present.
BuiStageNode? findStageNode(BuiLayoutNode? node) {
  return switch (node) {
    null => null,
    BuiStageNode() => node,
    BuiPanelNode() => null,
    BuiSplitNode(:final children) => () {
      for (final BuiLayoutNode c in children) {
        final found = findStageNode(c);
        if (found != null) {
          return found;
        }
      }
      return null;
    }(),
  };
}

/// Returns IDs of all leaf nodes (panels and empty stages) in [node].
List<String> leafIdsOf(BuiLayoutNode? node) {
  return switch (node) {
    null => const <String>[],
    BuiPanelNode(:final id) => <String>[id],
    BuiStageNode(:final id, :final child) =>
      child != null ? leafIdsOf(child) : <String>[id],
    BuiSplitNode(:final children) => <String>[
      for (final BuiLayoutNode c in children) ...leafIdsOf(c),
    ],
  };
}

/// Whether [node] contains a node with [id].
bool containsLayoutNode(BuiLayoutNode node, String id) =>
    findLayoutNode(node, id) != null;

/// Normalizes a layout tree: drops empty panels, flattens aligned nested
/// splits, collapses single-child splits, and normalizes split weights to sum
/// to `1.0` (`normalize` in `model/tree.rs`).
BuiLayoutNode? normalizeLayoutNode(BuiLayoutNode node) {
  switch (node) {
    case BuiPanelNode(:final views):
      return views.isEmpty ? null : node;
    case BuiStageNode(:final id, :final child):
      final normalizedChild = child == null ? null : normalizeLayoutNode(child);
      return BuiStageNode(id: id, child: normalizedChild);
    case BuiSplitNode(:final id, :final axis, :final weights, :final children):
      final outChildren = <BuiLayoutNode>[];
      final outWeights = <double>[];
      for (var i = 0; i < children.length; i++) {
        final raw = i < weights.length ? weights[i] : double.nan;
        final weight = raw.isFinite && raw > 0.0 ? raw : 1e-3;
        final next = normalizeLayoutNode(children[i]);
        if (next == null) {
          continue;
        }
        if (next is BuiSplitNode && next.axis == axis) {
          final innerTotal = sumDoubles(next.weights);
          for (var j = 0; j < next.children.length; j++) {
            outChildren.add(next.children[j]);
            outWeights.add(weight * next.weights[j] / innerTotal);
          }
        } else {
          outChildren.add(next);
          outWeights.add(weight);
        }
      }
      if (outChildren.isEmpty) {
        return null;
      }
      if (outChildren.length == 1) {
        return outChildren.first;
      }
      final total = sumDoubles(outWeights);
      return BuiSplitNode(
        id: id,
        axis: axis,
        weights: outWeights.map((double w) => w / total).toList(),
        children: outChildren,
      );
  }
}

/// Removes node [id] from [root], redistributing its weight to the adjacent
/// sibling while never deleting a [BuiStageNode] (`remove_node` in `model/tree.rs`).
BuiLayoutNode? removeLayoutNode(BuiLayoutNode? root, String id) {
  if (root == null) {
    return null;
  }
  if (findLayoutNode(root, id) == null) {
    return root;
  }
  return _removeInner(root, id);
}

BuiLayoutNode? _removeInner(BuiLayoutNode root, String targetId) {
  if (root.id == targetId) {
    return root.isStage ? root : null;
  }
  switch (root) {
    case BuiPanelNode():
      return root;
    case BuiStageNode(:final id, :final child):
      if (child == null) {
        return root;
      }
      final nextChild = child.id == targetId
          ? null
          : _removeInner(child, targetId);
      return BuiStageNode(id: id, child: nextChild);
    case BuiSplitNode(:final id, :final axis, :final weights, :final children):
      final directIndex = children.indexWhere(
        (BuiLayoutNode c) => c.id == targetId,
      );
      if (directIndex >= 0) {
        if (children[directIndex].isStage) {
          return root;
        }
        final nextChildren = List<BuiLayoutNode>.of(children)
          ..removeAt(directIndex);
        final nextWeights = List<double>.of(weights);
        final removed = nextWeights.removeAt(directIndex);
        if (nextChildren.isEmpty) {
          return null;
        }
        final at = math.min(directIndex, nextWeights.length - 1);
        nextWeights[at] += removed;
        return normalizeLayoutNode(
          BuiSplitNode(
            id: id,
            axis: axis,
            weights: nextWeights,
            children: nextChildren,
          ),
        );
      }
      final outChildren = <BuiLayoutNode>[];
      final outWeights = <double>[];
      for (var i = 0; i < children.length; i++) {
        final next = _removeInner(children[i], targetId);
        if (next != null) {
          outChildren.add(next);
          outWeights.add(weights[i]);
        } else if (outWeights.isNotEmpty) {
          outWeights[outWeights.length - 1] += weights[i];
        }
      }
      if (outChildren.isEmpty) {
        return null;
      }
      return normalizeLayoutNode(
        BuiSplitNode(
          id: id,
          axis: axis,
          weights: outWeights,
          children: outChildren,
        ),
      );
  }
}

/// Inserts [incoming] beside [target] along [edge] with weight [share]
/// (`insert_beside` in `model/tree.rs`).
BuiLayoutNode insertLayoutNodeBeside({
  required BuiLayoutNode? root,
  required String target,
  required BuiLayoutNode incoming,
  required BuiPanelEdge edge,
  required String splitId,
  double share = 0.5,
}) {
  if (root == null) {
    return incoming;
  }
  final clampedShare = share.clamp(0.1, 0.9);
  return _insertRec(root, target, incoming, edge, splitId, clampedShare);
}

BuiLayoutNode _insertRec(
  BuiLayoutNode root,
  String target,
  BuiLayoutNode incoming,
  BuiPanelEdge edge,
  String splitId,
  double share,
) {
  if (root.id == target) {
    final weights = edge.isBefore
        ? <double>[share, 1.0 - share]
        : <double>[1.0 - share, share];
    final children = edge.isBefore
        ? <BuiLayoutNode>[incoming, root]
        : <BuiLayoutNode>[root, incoming];
    final wrapped = BuiSplitNode(
      id: splitId,
      axis: edge.axis,
      weights: weights,
      children: children,
    );
    return normalizeLayoutNode(wrapped)!;
  }
  return switch (root) {
    BuiPanelNode() => root,
    BuiStageNode(:final id, :final child) => BuiStageNode(
      id: id,
      child: child == null
          ? null
          : _insertRec(child, target, incoming, edge, splitId, share),
    ),
    BuiSplitNode(:final id, :final axis, :final weights, :final children) =>
      normalizeLayoutNode(
        BuiSplitNode(
          id: id,
          axis: axis,
          weights: weights,
          children: children
              .map(
                (BuiLayoutNode c) =>
                    _insertRec(c, target, incoming, edge, splitId, share),
              )
              .toList(),
        ),
      )!,
  };
}

/// Replaces node [id] in [root] with [replacement] (`replace_node` in `model/tree.rs`).
BuiLayoutNode? replaceLayoutNode(
  BuiLayoutNode? root,
  String id,
  BuiLayoutNode replacement,
) {
  if (root == null) {
    return null;
  }
  if (findLayoutNode(root, id) == null) {
    return root;
  }
  return _replaceRec(root, id, replacement);
}

BuiLayoutNode _replaceRec(
  BuiLayoutNode root,
  String targetId,
  BuiLayoutNode replacement,
) {
  if (root.id == targetId) {
    return replacement;
  }
  return switch (root) {
    BuiPanelNode() => root,
    BuiStageNode(:final id, :final child) => BuiStageNode(
      id: id,
      child: child == null ? null : _replaceRec(child, targetId, replacement),
    ),
    BuiSplitNode(:final id, :final axis, :final weights, :final children) =>
      BuiSplitNode(
        id: id,
        axis: axis,
        weights: weights,
        children: children
            .map((BuiLayoutNode c) => _replaceRec(c, targetId, replacement))
            .toList(),
      ),
  };
}

/// Resizes boundary [index] (between `children[index]` and `children[index + 1]`)
/// of [split] to normalized [position] (`resize_boundary` in `model/tree.rs`).
BuiSplitNode resizeSplitBoundary(
  BuiSplitNode split,
  int index,
  double position,
  double Function(int childIndex) minFraction,
) {
  final total = sumDoubles(split.weights);
  final normalized = split.weights
      .map((double w) => w / total)
      .toList(growable: false);
  final start = sumDoubles(normalized.sublist(0, index));
  final pair = normalized[index] + normalized[index + 1];
  final lo = math.min(minFraction(index), pair / 2.0);
  final hi = pair - math.min(minFraction(index + 1), pair / 2.0);
  final left = (position - start).clamp(lo, hi);
  final next = List<double>.of(normalized);
  next[index] = left;
  next[index + 1] = pair - left;
  return split.copyWith(weights: next);
}
