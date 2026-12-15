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

import 'dart:convert';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'bui_layout_tree.dart';
import 'bui_layout_types.dart';

const ListEquality<String> _kStringListEq = ListEquality<String>();

/// Encodes a contiguous sibling-range framing ID (`range_id` in `model/spatial.rs`).
String rangeId(String splitId, List<String> children) {
  final parts = <String>[splitId, ...children];
  return 'range:${jsonEncode(parts)}';
}

/// Computes layout rects augmented with contiguous sibling ranges for splits
/// containing 3+ children (`focus_layout` in `model/spatial.rs`).
BuiLayoutEntries computeFocusLayout(
  BuiLayoutNode? root, {
  BuiLayoutMetrics? metrics,
}) {
  final entries = computeLayoutRects(root, metrics: metrics);
  final splits = <(String, BuiSplitAxis, List<double>, List<String>)>[];
  for (final BuiLayoutEntry e in entries.values) {
    final kind = e.kind;
    if (kind is BuiSplitEntryKind && kind.children.length >= 3) {
      splits.add((e.id, kind.axis, kind.weights, kind.children));
    }
  }
  for (final (
        String splitId,
        BuiSplitAxis axis,
        List<double> weights,
        List<String> children,
      )
      in splits) {
    for (var start = 0; start < children.length - 1; start++) {
      for (var end = start + 2; end <= children.length; end++) {
        if (start == 0 && end == children.length) {
          continue;
        }
        final kids = children.sublist(start, end);
        final first = entries.rect(kids.first);
        final last = entries.rect(kids.last);
        if (first == null || last == null) {
          continue;
        }
        final ws = weights.sublist(start, end);
        final total = sumDoubles(ws);
        entries.insert(
          BuiLayoutEntry(
            id: rangeId(splitId, kids),
            kind: BuiSplitEntryKind(
              axis: axis,
              weights: ws.map((double w) => w / total).toList(),
              children: kids,
            ),
            rect: BuiPanelRect(
              x: first.x,
              y: first.y,
              w: last.right - first.x,
              h: last.bottom - first.y,
            ),
            parent: splitId,
            isRange: true,
          ),
        );
      }
    }
  }
  return entries;
}

/// Finds the first ancestor of [id] whose rectangle strictly differs from [id]
/// (`nav_parent` in `model/spatial.rs`).
String? navParent(BuiLayoutEntries entries, String id) {
  final entry = entries.get(id);
  if (entry == null) {
    return null;
  }
  var at = entry.parent;
  while (at != null) {
    final parent = entries.get(at);
    if (parent == null) {
      return null;
    }
    if (!parent.rect.approxEquals(entry.rect, 1e-9)) {
      return at;
    }
    at = parent.parent;
  }
  return null;
}

/// Unwraps non-empty stage wrappers to their child (`nav_node` in `model/spatial.rs`).
String navNode(BuiLayoutEntries entries, String id) {
  var current = id;
  while (true) {
    final kind = entries.get(current)?.kind;
    if (kind is BuiStageEntryKind && kind.child != null) {
      current = kind.child!;
    } else {
      return current;
    }
  }
}

/// Finds the layout node whose rect best matches [camera] (`best_fit` in `model/spatial.rs`).
String? bestFitNode(BuiPanelRect camera, BuiLayoutEntries entries) =>
    _fitAmong(camera, entries, (_) => true);

String? _fitAmong(
  BuiPanelRect camera,
  BuiLayoutEntries entries,
  bool Function(BuiPanelRect rect) keep,
) {
  String? best;
  var bestScore = double.infinity;
  for (final BuiLayoutEntry e in entries.values) {
    if (e.kind is BuiStageEntryKind &&
        (e.kind as BuiStageEntryKind).child != null) {
      continue;
    }
    if (!keep(e.rect)) {
      continue;
    }
    final r = e.rect;
    final size =
        math.log(r.w / camera.w).abs() + math.log(r.h / camera.h).abs();
    final dx = (r.x + r.w / 2.0 - camera.x - camera.w / 2.0) / camera.w;
    final dy = (r.y + r.h / 2.0 - camera.y - camera.h / 2.0) / camera.h;
    final distance = math.sqrt(dx * dx + dy * dy);
    final score = size + distance * 2.5;
    if (score < bestScore) {
      best = e.id;
      bestScore = score;
    }
  }
  return best;
}

/// 2D geometric directional navigation (`neighbor` in `model/spatial.rs`).
///
/// Pass `(dx, dy)` in `{(-1, 0), (1, 0), (0, -1), (0, 1)}`.
String? findNeighborNode(
  BuiLayoutEntries entries,
  BuiPanelRect from,
  double dx,
  double dy,
) {
  const eps = 1e-6;
  final target = from.copyWith(
    x: from.x + dx * from.w,
    y: from.y + dy * from.h,
  );
  return _fitAmong(target, entries, (BuiPanelRect r) {
    final beyond =
        (dx <= 0.0 || r.x >= from.right - eps) &&
        (dx >= 0.0 || r.right <= from.x + eps) &&
        (dy <= 0.0 || r.y >= from.bottom - eps) &&
        (dy >= 0.0 || r.bottom <= from.y + eps);
    final overlaps = dx == 0.0
        ? (r.x < from.right - eps && r.right > from.x + eps)
        : (r.y < from.bottom - eps && r.bottom > from.y + eps);
    return beyond && overlaps;
  });
}

/// Direction for stepping through the split hierarchy (`Step` in `model/spatial.rs`).
enum BuiHierarchyStep { stepIn, stepOut }

/// Steps one level in or out of the layout hierarchy around [worldPoint]
/// (`hierarchy_step` in `model/spatial.rs`).
String hierarchyStep(
  BuiLayoutEntries entries,
  String focused,
  BuiHierarchyStep direction,
  (double, double) worldPoint,
) {
  final id = navNode(entries, focused);
  final entry = entries.get(id);
  if (entry == null) {
    return focused;
  }
  if (direction == BuiHierarchyStep.stepOut) {
    return navParent(entries, id) ?? id;
  }
  final kind = entry.kind;
  if (kind is! BuiSplitEntryKind) {
    return id;
  }
  final coordinate = kind.axis == BuiSplitAxis.x
      ? worldPoint.$1
      : worldPoint.$2;
  for (var i = 0; i < kind.children.length - 1; i++) {
    final child = kind.children[i];
    final r = entries.rect(child);
    if (r != null) {
      final end = kind.axis == BuiSplitAxis.x ? r.right : r.bottom;
      if (coordinate < end) {
        return navNode(entries, child);
      }
    }
  }
  return navNode(entries, kind.children.last);
}

/// Finds the smallest node or range containing all surviving [ids]
/// (`frame_leaves` in `model/spatial.rs`).
String? frameLeaves(BuiLayoutNode? root, List<String> ids) {
  if (root == null) {
    return null;
  }
  final entries = computeFocusLayout(root);
  final wanted = ids.where(entries.contains).toList(growable: false);
  var best = entries.get(root.id);
  if (best == null) {
    return null;
  }
  for (final BuiLayoutEntry entry in entries.values) {
    if (entry.kind is BuiStageEntryKind &&
        (entry.kind as BuiStageEntryKind).child != null) {
      continue;
    }
    if (entry.rect.w * entry.rect.h < best!.rect.w * best.rect.h &&
        wanted.every((String id) => entries.containsNode(entry.id, id))) {
      best = entry;
    }
  }
  return best?.id;
}

/// Maps a marquee selection `[a, b]` in viewport coordinates into world camera
/// space (`rectangle_camera` in `model/spatial.rs`).
BuiPanelRect rectangleCamera(
  (double, double) a,
  (double, double) b,
  BuiPanelRect viewport,
  BuiPanelRect camera,
) {
  double clamp01(double v) => v.clamp(0.0, 1.0);
  final ax = clamp01((a.$1 - viewport.x) / viewport.w);
  final ay = clamp01((a.$2 - viewport.y) / viewport.h);
  final bx = clamp01((b.$1 - viewport.x) / viewport.w);
  final by = clamp01((b.$2 - viewport.y) / viewport.h);
  return BuiPanelRect(
    x: camera.x + math.min(ax, bx) * camera.w,
    y: camera.y + math.min(ay, by) * camera.h,
    w: (bx - ax).abs() * camera.w,
    h: (by - ay).abs() * camera.h,
  );
}

/// Entry in the back/forward navigation history stack (`Visit` in `model/spatial.rs`).
@immutable
class BuiNavVisit {
  BuiNavVisit({required this.id, required List<String> leaves})
    : leaves = List<String>.unmodifiable(leaves);

  final String id;
  final List<String> leaves;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiNavVisit &&
          other.id == id &&
          _kStringListEq.equals(other.leaves, leaves));

  @override
  int get hashCode => Object.hash(id, _kStringListEq.hash(leaves));
}

/// Appends [visit] onto [visits] at [index], truncating forward history
/// (`record_visit` in `model/spatial.rs`).
(List<BuiNavVisit>, int) recordNavVisit(
  List<BuiNavVisit> visits,
  int index,
  BuiNavVisit visit,
) {
  if (index >= 0 && index < visits.length && visits[index] == visit) {
    return (visits, index);
  }
  final truncated = index >= 0 && index + 1 <= visits.length
      ? visits.sublist(0, index + 1)
      : List<BuiNavVisit>.of(visits);
  truncated.add(visit);
  return (truncated, truncated.length - 1);
}

/// Resolves the best surviving node for a previously saved set of [leaves]
/// (`saved_frame_destination` in `model/spatial.rs`).
String? savedFrameDestination(BuiLayoutNode? root, List<String> leaves) {
  final entries = computeLayoutRects(root);
  final surviving = leaves.where(entries.contains).toList(growable: false);
  if (surviving.isEmpty) {
    return null;
  }
  return frameLeaves(root, surviving);
}

/// Tracks the return breadcrumb when a panel is toggled to maximized view
/// (`MaximizeSession` in `model/spatial.rs`).
@immutable
class BuiMaximizeSession {
  BuiMaximizeSession({required this.id, required List<String> returnPath})
    : returnPath = List<String>.unmodifiable(returnPath);

  final String id;
  final List<String> returnPath;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiMaximizeSession &&
          other.id == id &&
          _kStringListEq.equals(other.returnPath, returnPath));

  @override
  int get hashCode => Object.hash(id, _kStringListEq.hash(returnPath));
}

/// Computes the next framed node and maximize session when toggling maximize
/// on [id] (`maximize_transition` in `model/spatial.rs`).
(String, BuiMaximizeSession?) maximizeTransition({
  required BuiLayoutEntries entries,
  required String rootId,
  required String focused,
  required String id,
  BuiMaximizeSession? session,
}) {
  if (focused == id) {
    String destination;
    if (session != null && session.id == id) {
      destination = session.returnPath.firstWhere(
        (String key) => key != id && entries.contains(key),
        orElse: () => rootId,
      );
    } else {
      destination = navParent(entries, id) ?? rootId;
    }
    return (destination, null);
  }
  final returnPath = <String>[];
  String? at = focused;
  while (at != null) {
    returnPath.add(at);
    at = entries.get(at)?.parent;
  }
  return (id, BuiMaximizeSession(id: id, returnPath: returnPath));
}

/// Describes a seam inside a split container for drag-and-drop insertion
/// (`SplitSeam` in `model/spatial.rs`).
@immutable
class BuiSplitSeam {
  BuiSplitSeam({
    required this.axis,
    required List<String> leaves,
    required List<String> before,
  }) : leaves = List<String>.unmodifiable(leaves),
       before = List<String>.unmodifiable(before);

  final BuiSplitAxis axis;
  final List<String> leaves;
  final List<String> before;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiSplitSeam &&
          other.axis == axis &&
          _kStringListEq.equals(other.leaves, leaves) &&
          _kStringListEq.equals(other.before, before));

  @override
  int get hashCode => Object.hash(
    axis,
    _kStringListEq.hash(leaves),
    _kStringListEq.hash(before),
  );
}

/// Spatial dock target resolved during drag-and-drop (`DockTargetSpec` in `model/spatial.rs`).
@immutable
class BuiDockTargetSpec {
  const BuiDockTargetSpec({
    required this.id,
    required this.edge,
    this.seam,
    this.boundary,
  });

  final String id;
  final BuiPanelEdge edge;
  final BuiSplitSeam? seam;
  final int? boundary;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiDockTargetSpec &&
          other.id == id &&
          other.edge == edge &&
          other.seam == seam &&
          other.boundary == boundary);

  @override
  int get hashCode => Object.hash(id, edge, seam, boundary);
}

/// Detects whether [point] falls within the outer 28% edge band of [rect]
/// (`drop_edge` in `model/spatial.rs`).
BuiPanelEdge? computeDropEdge((double, double) point, BuiPanelRect rect) {
  if (rect.w <= 0.0 || rect.h <= 0.0) {
    return null;
  }
  final x = (point.$1 - rect.x) / rect.w;
  final y = (point.$2 - rect.y) / rect.h;
  if (x < 0.0 || x > 1.0 || y < 0.0 || y > 1.0) {
    return null;
  }
  final edges =
      <(BuiPanelEdge, double)>[
        (BuiPanelEdge.left, x),
        (BuiPanelEdge.right, 1.0 - x),
        (BuiPanelEdge.top, y),
        (BuiPanelEdge.bottom, 1.0 - y),
      ]..sort(
        ((BuiPanelEdge, double) a, (BuiPanelEdge, double) b) =>
            a.$2.compareTo(b.$2),
      );
  return edges.first.$2 <= 0.28 ? edges.first.$1 : null;
}

/// Preview geometry when splitting `rect` along an edge (`DropRects` in `model/spatial.rs`).
@immutable
class BuiDropRects {
  const BuiDropRects({
    required this.slot,
    required this.remaining,
    required this.collapsed,
  });

  final BuiPanelRect slot;
  final BuiPanelRect remaining;
  final BuiPanelRect collapsed;
}

/// Computes preview split rectangles for dropping on [edge] of [rect]
/// (`drop_rects` in `model/spatial.rs`).
BuiDropRects computeDropRects(BuiPanelRect rect, BuiPanelEdge edge) {
  if (edge.axis == BuiSplitAxis.x) {
    final halfW = rect.w / 2.0;
    if (edge == BuiPanelEdge.left) {
      return BuiDropRects(
        slot: rect.copyWith(w: halfW),
        remaining: rect.copyWith(x: rect.x + halfW, w: halfW),
        collapsed: rect.copyWith(w: 0.0),
      );
    }
    return BuiDropRects(
      slot: rect.copyWith(x: rect.x + halfW, w: halfW),
      remaining: rect.copyWith(w: halfW),
      collapsed: rect.copyWith(x: rect.x + rect.w, w: 0.0),
    );
  }
  final halfH = rect.h / 2.0;
  if (edge == BuiPanelEdge.top) {
    return BuiDropRects(
      slot: rect.copyWith(h: halfH),
      remaining: rect.copyWith(y: rect.y + halfH, h: halfH),
      collapsed: rect.copyWith(h: 0.0),
    );
  }
  return BuiDropRects(
    slot: rect.copyWith(y: rect.y + halfH, h: halfH),
    remaining: rect.copyWith(h: halfH),
    collapsed: rect.copyWith(y: rect.y + rect.h, h: 0.0),
  );
}

/// Builds a [BuiDockTargetSpec] targeting divider [boundary] of [splitId]
/// (`seam_target` in `model/spatial.rs`).
BuiDockTargetSpec? seamTarget(
  BuiLayoutEntries entries,
  String splitId,
  int boundary,
) {
  final kind = entries.get(splitId)?.kind;
  if (kind is! BuiSplitEntryKind) {
    return null;
  }
  final clamped = math.min(boundary, kind.children.length);
  final before = <String>[
    for (var i = 0; i < clamped; i++) ...entries.leafIds(kind.children[i]),
  ];
  return BuiDockTargetSpec(
    id: splitId,
    edge: kind.axis == BuiSplitAxis.x ? BuiPanelEdge.left : BuiPanelEdge.top,
    boundary: boundary,
    seam: BuiSplitSeam(
      axis: kind.axis,
      leaves: entries.leafIds(splitId),
      before: before,
    ),
  );
}

/// Resolves a tile-edge drop target, promoting to a parent split seam when
/// aligned (`tile_drop_target` in `model/spatial.rs`).
BuiDockTargetSpec tileDropTarget(
  BuiLayoutEntries entries,
  String id,
  BuiPanelEdge edge,
) {
  final parentId = entries.get(id)?.parent;
  if (parentId != null) {
    final parentKind = entries.get(parentId)?.kind;
    if (parentKind is BuiSplitEntryKind && parentKind.axis == edge.axis) {
      final index = parentKind.children.indexOf(id);
      if (index >= 0) {
        final offset =
            (edge == BuiPanelEdge.right || edge == BuiPanelEdge.bottom) ? 1 : 0;
        final spec = seamTarget(entries, parentId, index + offset);
        if (spec != null) {
          return spec;
        }
      }
    }
  }
  return BuiDockTargetSpec(id: id, edge: edge);
}

/// Resolves a viewport-perimeter drop target within [radius] pixels
/// (`frame_drop_target` in `model/spatial.rs`).
BuiDockTargetSpec? frameDropTarget({
  required BuiLayoutEntries entries,
  required String groupId,
  required (double, double) point,
  required double width,
  required double height,
  required double radius,
}) {
  if (point.$1 < 0.0 ||
      point.$2 < 0.0 ||
      point.$1 > width ||
      point.$2 > height) {
    return null;
  }
  final distances =
      <(BuiPanelEdge, double)>[
        (BuiPanelEdge.left, point.$1),
        (BuiPanelEdge.right, width - point.$1),
        (BuiPanelEdge.top, point.$2),
        (BuiPanelEdge.bottom, height - point.$2),
      ]..sort(
        ((BuiPanelEdge, double) a, (BuiPanelEdge, double) b) =>
            a.$2.compareTo(b.$2),
      );
  final (BuiPanelEdge edge, double distance) = distances.first;
  if (distance > radius) {
    return null;
  }
  final axis = edge.axis;
  final after = edge == BuiPanelEdge.right || edge == BuiPanelEdge.bottom;
  final groupKind = entries.get(groupId)?.kind;
  final inner = groupKind is BuiStageEntryKind && groupKind.child != null
      ? groupKind.child!
      : groupId;
  final innerKind = entries.get(inner)?.kind;
  if (innerKind is BuiSplitEntryKind && innerKind.axis == axis) {
    return seamTarget(entries, inner, after ? innerKind.children.length : 0);
  }
  final leaves = entries.leafIds(groupId);
  return BuiDockTargetSpec(
    id: groupId,
    edge: edge,
    seam: BuiSplitSeam(
      axis: axis,
      before: after ? leaves : const <String>[],
      leaves: leaves,
    ),
  );
}

bool _holdsAll(BuiLayoutNode node, Set<String> surviving) {
  final ids = leafIdsOf(node).toSet();
  return surviving.every(ids.contains);
}

BuiLayoutNode _insertSeamRec(
  BuiLayoutNode node,
  Set<String> surviving,
  BuiSplitSeam seam,
  BuiLayoutNode incoming,
  String splitId,
) {
  if (node is BuiStageNode &&
      node.child != null &&
      _holdsAll(node.child!, surviving) &&
      !surviving.contains(node.id)) {
    return node.copyWith(
      child: _insertSeamRec(node.child!, surviving, seam, incoming, splitId),
    );
  }
  if (node is BuiSplitNode) {
    final childIndex = node.children.indexWhere(
      (BuiLayoutNode c) => _holdsAll(c, surviving),
    );
    if (childIndex >= 0) {
      final nextChildren = List<BuiLayoutNode>.of(node.children);
      nextChildren[childIndex] = _insertSeamRec(
        nextChildren[childIndex],
        surviving,
        seam,
        incoming,
        splitId,
      );
      return node.copyWith(children: nextChildren);
    }
    if (node.axis == seam.axis) {
      var index = node.children.indexWhere(
        (BuiLayoutNode c) =>
            leafIdsOf(c).any((String id) => !seam.before.contains(id)),
      );
      if (index < 0) {
        index = node.children.length;
      }
      final total = sumDoubles(node.weights);
      final share = 1.0 / (node.children.length + 1);
      final nextWeights = node.weights
          .map((double w) => w / total * (1.0 - share))
          .toList();
      nextWeights.insert(index, share);
      final nextChildren = List<BuiLayoutNode>.of(node.children)
        ..insert(index, incoming);
      return node.copyWith(weights: nextWeights, children: nextChildren);
    }
  }
  final before = !surviving.any(seam.before.contains);
  final edge = switch ((seam.axis, before)) {
    (BuiSplitAxis.x, true) => BuiPanelEdge.left,
    (BuiSplitAxis.x, false) => BuiPanelEdge.right,
    (BuiSplitAxis.y, true) => BuiPanelEdge.top,
    (BuiSplitAxis.y, false) => BuiPanelEdge.bottom,
  };
  return insertLayoutNodeBeside(
    root: node,
    target: node.id,
    incoming: incoming,
    edge: edge,
    splitId: splitId,
  );
}

/// Inserts [incoming] at [seam] inside [root] (`insert_at_seam` in `model/spatial.rs`).
BuiLayoutNode insertAtSeam({
  required BuiLayoutNode root,
  required BuiSplitSeam seam,
  required BuiLayoutNode incoming,
  required String splitId,
}) {
  final surviving = leafIdsOf(root).where(seam.leaves.contains).toSet();
  if (surviving.isEmpty) {
    return root;
  }
  final inserted = _insertSeamRec(root, surviving, seam, incoming, splitId);
  return normalizeLayoutNode(inserted) ?? root;
}

/// Applies [target] to insert [incoming] into [root] (`apply_dock_target` in `model/spatial.rs`).
BuiLayoutNode applyDockTarget({
  required BuiLayoutNode? root,
  required BuiDockTargetSpec target,
  required BuiLayoutNode incoming,
  required String splitId,
}) {
  if (root == null) {
    return incoming;
  }
  final seam = target.seam;
  if (seam != null) {
    return insertAtSeam(
      root: root,
      seam: seam,
      incoming: incoming,
      splitId: splitId,
    );
  }
  return insertLayoutNodeBeside(
    root: root,
    target: target.id,
    incoming: incoming,
    edge: target.edge,
    splitId: splitId,
  );
}
