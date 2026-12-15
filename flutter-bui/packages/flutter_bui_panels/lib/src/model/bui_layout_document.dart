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

import 'bui_layout_tree.dart';
import 'bui_layout_types.dart';

int _uidCounter = 0;
final math.Random _uidRandom = math.Random();

/// Generates a unique panel/split/view identifier with [prefix]
/// (`uid` in `model/document.rs`).
String generatePanelUid(String prefix) {
  final n = _uidCounter++;
  final salt = _uidRandom.nextInt(0x100000);
  return '$prefix-${salt.toRadixString(16).padLeft(5, '0')}${n.toRadixString(16)}';
}

/// Returns every panel in [doc] (docked, floating, and hidden).
List<BuiPanelNode> allDocumentPanels(BuiLayoutDocument doc) => <BuiPanelNode>[
  ...panelsOf(doc.root),
  for (final BuiFloatingPanel f in doc.floating) f.panel,
  for (final BuiHiddenPanel h in doc.hidden) h.panel,
];

/// Locates [panelId] in [doc] across docked, floating, and hidden collections.
BuiPanelLocation? locatePanel(BuiLayoutDocument doc, String panelId) {
  final found = findLayoutNode(doc.root, panelId);
  if (found is BuiPanelNode) {
    return BuiPanelLocation(panel: found, kind: BuiPanelLocationKind.docked);
  }
  for (final BuiFloatingPanel f in doc.floating) {
    if (f.panel.id == panelId) {
      return BuiPanelLocation(
        panel: f.panel,
        kind: BuiPanelLocationKind.floating,
        floatingPanel: f,
      );
    }
  }
  for (final BuiHiddenPanel h in doc.hidden) {
    if (h.panel.id == panelId) {
      return BuiPanelLocation(
        panel: h.panel,
        kind: BuiPanelLocationKind.hidden,
        restoreTarget: h.restore,
      );
    }
  }
  return null;
}

/// Finds the panel containing [viewId] anywhere in [doc].
BuiPanelNode? panelOfView(BuiLayoutDocument doc, String viewId) {
  for (final BuiPanelNode panel in allDocumentPanels(doc)) {
    if (panel.views.contains(viewId)) {
      return panel;
    }
  }
  return null;
}

/// Lists all view IDs present in any panel of [doc].
List<String> allViewIds(BuiLayoutDocument doc) => <String>[
  for (final BuiPanelNode panel in allDocumentPanels(doc)) ...panel.views,
];

/// Replaces [panel] inside [doc], removing it if its [BuiPanelNode.views] is empty.
BuiLayoutDocument updatePanelInDocument(
  BuiLayoutDocument doc,
  BuiPanelNode panel,
) {
  if (panel.views.isEmpty) {
    return removePanelFromDocument(doc, panel.id);
  }
  final normalized = panel.views.contains(panel.selected)
      ? panel
      : panel.copyWith(selected: panel.views.first);
  final loc = locatePanel(doc, normalized.id);
  if (loc == null) {
    return doc;
  }
  return switch (loc.kind) {
    BuiPanelLocationKind.docked => doc.copyWith(
      root: replaceLayoutNode(doc.root, normalized.id, normalized),
      clearRoot: replaceLayoutNode(doc.root, normalized.id, normalized) == null,
    ),
    BuiPanelLocationKind.floating => doc.copyWith(
      floating: doc.floating
          .map(
            (BuiFloatingPanel f) =>
                f.panel.id == normalized.id ? f.copyWith(panel: normalized) : f,
          )
          .toList(),
    ),
    BuiPanelLocationKind.hidden => doc.copyWith(
      hidden: doc.hidden
          .map(
            (BuiHiddenPanel h) =>
                h.panel.id == normalized.id ? h.copyWith(panel: normalized) : h,
          )
          .toList(),
    ),
  };
}

/// Removes [panelId] from docked, floating, or hidden collections.
BuiLayoutDocument removePanelFromDocument(
  BuiLayoutDocument doc,
  String panelId,
) {
  final loc = locatePanel(doc, panelId);
  if (loc == null) {
    return doc;
  }
  switch (loc.kind) {
    case BuiPanelLocationKind.docked:
      final nextRoot = removeLayoutNode(doc.root, panelId);
      return doc.copyWith(root: nextRoot, clearRoot: nextRoot == null);
    case BuiPanelLocationKind.floating:
      return doc.copyWith(
        floating: doc.floating
            .where((BuiFloatingPanel f) => f.panel.id != panelId)
            .toList(),
      );
    case BuiPanelLocationKind.hidden:
      return doc.copyWith(
        hidden: doc.hidden
            .where((BuiHiddenPanel h) => h.panel.id != panelId)
            .toList(),
      );
  }
}

/// Detaches [viewId] from its panel (keeping its [BuiViewInstance] record).
BuiLayoutDocument detachViewFromDocument(BuiLayoutDocument doc, String viewId) {
  final panel = panelOfView(doc, viewId);
  if (panel == null) {
    return doc;
  }
  final views = panel.views.where((String v) => v != viewId).toList();
  var selected = panel.selected;
  if (selected == viewId) {
    final index = panel.views.indexOf(viewId);
    if (views.isEmpty) {
      selected = '';
    } else {
      final clamped = math.min(math.max(index, 0), views.length - 1);
      selected = views[clamped];
    }
  }
  return updatePanelInDocument(
    doc,
    BuiPanelNode(id: panel.id, views: views, selected: selected),
  );
}

/// Detaches [viewId] from its panel and removes its record from `doc.views`.
BuiLayoutDocument closeViewInDocument(BuiLayoutDocument doc, String viewId) {
  final detached = detachViewFromDocument(doc, viewId);
  if (!detached.views.containsKey(viewId)) {
    return detached;
  }
  final nextViews = Map<String, BuiViewInstance>.of(detached.views)
    ..remove(viewId);
  return detached.copyWith(views: nextViews);
}

/// Selects [viewId] within its owning panel.
BuiLayoutDocument selectViewInDocument(BuiLayoutDocument doc, String viewId) {
  final panel = panelOfView(doc, viewId);
  if (panel == null || panel.selected == viewId) {
    return doc;
  }
  return updatePanelInDocument(doc, panel.copyWith(selected: viewId));
}

/// Adds [viewId] to [panelId] at optional [index].
BuiLayoutDocument addTabToPanel(
  BuiLayoutDocument doc,
  String panelId,
  String viewId, {
  int? index,
  bool select = true,
}) {
  final loc = locatePanel(doc, panelId);
  if (loc == null) {
    return doc;
  }
  final panel = loc.panel;
  final views = panel.views.where((String v) => v != viewId).toList();
  final at = index == null ? views.length : index.clamp(0, views.length);
  views.insert(at, viewId);
  final selected = (select || panel.selected.isEmpty) ? viewId : panel.selected;
  return updatePanelInDocument(
    doc,
    BuiPanelNode(id: panel.id, views: views, selected: selected),
  );
}

/// Reorders tabs in [panelId] to match [order] (must be a permutation of existing views).
BuiLayoutDocument reorderPanelTabs(
  BuiLayoutDocument doc,
  String panelId,
  List<String> order,
) {
  final loc = locatePanel(doc, panelId);
  if (loc == null) {
    return doc;
  }
  final panel = loc.panel;
  if (order.length != panel.views.length ||
      order.toSet().length != panel.views.length ||
      order.any((String id) => !panel.views.contains(id))) {
    return doc;
  }
  return updatePanelInDocument(doc, panel.copyWith(views: order));
}

/// Inserts [panel] into [doc] according to [target] (`insert_panel` in `model/document.rs`).
BuiLayoutDocument insertPanelInDocument(
  BuiLayoutDocument doc,
  BuiPanelNode panel,
  BuiDockTarget target,
) {
  switch (target) {
    case BuiDockInto(panel: final String into, :final index):
      final node = findLayoutNode(doc.root, into);
      if (node is BuiStageNode) {
        if (node.child == null) {
          final nextRoot = replaceLayoutNode(
            doc.root,
            node.id,
            BuiStageNode(id: node.id, child: panel),
          );
          return doc.copyWith(root: nextRoot, clearRoot: nextRoot == null);
        }
        final stagePanels = panelsOf(node.child);
        if (stagePanels.isNotEmpty) {
          return _mergeInto(doc, panel, stagePanels.first.id, index);
        }
      }
      return _mergeInto(doc, panel, into, index);
    case BuiDockBeside(:final beside, :final edge, :final share):
      final root = doc.root;
      if (root == null) {
        return doc.copyWith(root: panel);
      }
      if (findLayoutNode(root, beside) == null) {
        return insertPanelInDocument(
          doc,
          panel,
          BuiDockBeside(beside: root.id, edge: edge),
        );
      }
      final nextRoot = insertLayoutNodeBeside(
        root: root,
        target: beside,
        incoming: panel,
        edge: edge,
        splitId: generatePanelUid('split'),
        share: share ?? 0.5,
      );
      return doc.copyWith(root: nextRoot);
  }
}

BuiLayoutDocument _mergeInto(
  BuiLayoutDocument doc,
  BuiPanelNode panel,
  String into,
  int? index,
) {
  final loc = locatePanel(doc, into);
  if (loc == null) {
    return doc;
  }
  final target = loc.panel;
  final views = List<String>.of(target.views);
  final at = (index ?? views.length).clamp(0, views.length);
  for (var offset = 0; offset < panel.views.length; offset++) {
    final v = panel.views[offset];
    if (!views.contains(v)) {
      views.insert(at + offset, v);
    }
  }
  return updatePanelInDocument(
    doc,
    BuiPanelNode(id: target.id, views: views, selected: panel.selected),
  );
}

/// Clamps a normalized floating panel rectangle so it stays reachable
/// (`clamp_float` in `model/document.rs`).
BuiPanelRect clampFloatRect(BuiPanelRect rect) {
  final w = rect.w.clamp(0.02, 1.0);
  final h = rect.h.clamp(0.02, 1.0);
  return BuiPanelRect(
    x: rect.x.clamp(-w + 0.05, 1.0 - math.min(w, 0.05)),
    y: rect.y.clamp(0.0, 1.0 - math.min(h, 0.05)),
    w: w,
    h: h,
  );
}

/// Moves or adds [panel] into `doc.floating` on top of the z-stack.
BuiLayoutDocument floatPanelInDocument(
  BuiLayoutDocument doc,
  BuiPanelNode panel,
  BuiPanelRect rect,
  BuiFloatingLayer layer,
) {
  final without = removePanelFromDocument(doc, panel.id);
  var maxZ = 0;
  for (final BuiFloatingPanel f in without.floating) {
    if (f.z > maxZ) {
      maxZ = f.z;
    }
  }
  return without.copyWith(
    floating: <BuiFloatingPanel>[
      ...without.floating,
      BuiFloatingPanel(
        panel: panel,
        rect: clampFloatRect(rect),
        z: maxZ + 1,
        layer: layer,
      ),
    ],
  );
}

/// Raises floating [panelId] to the top of the z-stack.
BuiLayoutDocument raiseFloatingPanel(BuiLayoutDocument doc, String panelId) {
  var top = 0;
  BuiFloatingPanel? target;
  for (final BuiFloatingPanel f in doc.floating) {
    if (f.z > top) {
      top = f.z;
    }
    if (f.panel.id == panelId) {
      target = f;
    }
  }
  if (target == null || target.z == top) {
    return doc;
  }
  return doc.copyWith(
    floating: doc.floating
        .map(
          (BuiFloatingPanel f) =>
              f.panel.id == panelId ? f.copyWith(z: top + 1) : f,
        )
        .toList(),
  );
}

/// Finds the direct parent [BuiSplitNode] of [id] in [root].
BuiSplitNode? parentSplitOf(BuiLayoutNode? root, String id) {
  return switch (root) {
    null || BuiPanelNode() => null,
    BuiStageNode(:final child) => parentSplitOf(child, id),
    BuiSplitNode(:final children) => () {
      if (children.any((BuiLayoutNode c) => c.id == id)) {
        return root;
      }
      for (final BuiLayoutNode c in children) {
        final found = parentSplitOf(c, id);
        if (found != null) {
          return found;
        }
      }
      return null;
    }(),
  };
}

/// Computes the restore target to remember when hiding [panelId].
BuiRestoreTarget? restoreTargetForPanel(BuiLayoutDocument doc, String panelId) {
  final loc = locatePanel(doc, panelId);
  if (loc == null) {
    return null;
  }
  switch (loc.kind) {
    case BuiPanelLocationKind.floating:
      final f = loc.floatingPanel!;
      return BuiRestoreFloating(rect: f.rect, layer: f.layer);
    case BuiPanelLocationKind.hidden:
      return loc.restoreTarget;
    case BuiPanelLocationKind.docked:
      final parent = parentSplitOf(doc.root, panelId);
      if (parent == null) {
        final stage = findStageNode(doc.root);
        if (stage != null && stage.child?.id == panelId) {
          return BuiRestoreTab(panel: stage.id);
        }
        return BuiRestoreDocked(
          beside: doc.root?.id ?? '',
          edge: BuiPanelEdge.left,
          share: 0.5,
        );
      }
      final index = parent.children.indexWhere(
        (BuiLayoutNode c) => c.id == panelId,
      );
      if (index < 0) {
        return null;
      }
      final after = index + 1 < parent.children.length;
      final neighbourIndex = after ? index + 1 : index - 1;
      final neighbour = parent.children[neighbourIndex];
      final own = parent.weights[index];
      final share = own / (own + parent.weights[neighbourIndex]);
      final edge = switch ((parent.axis, after)) {
        (BuiSplitAxis.x, true) => BuiPanelEdge.left,
        (BuiSplitAxis.x, false) => BuiPanelEdge.right,
        (BuiSplitAxis.y, true) => BuiPanelEdge.top,
        (BuiSplitAxis.y, false) => BuiPanelEdge.bottom,
      };
      return BuiRestoreDocked(beside: neighbour.id, edge: edge, share: share);
  }
}

/// Hides [panelId], recording its [BuiRestoreTarget] in [BuiLayoutDocument.hidden].
BuiLayoutDocument hidePanelInDocument(BuiLayoutDocument doc, String panelId) {
  final loc = locatePanel(doc, panelId);
  if (loc == null || loc.kind == BuiPanelLocationKind.hidden) {
    return doc;
  }
  final restore = restoreTargetForPanel(doc, panelId);
  if (restore == null) {
    return doc;
  }
  final without = removePanelFromDocument(doc, panelId);
  return without.copyWith(
    hidden: <BuiHiddenPanel>[
      ...without.hidden,
      BuiHiddenPanel(panel: loc.panel, restore: restore),
    ],
  );
}

/// Restores hidden [panelId] back into [doc] (`restore_panel` in `model/document.rs`).
BuiLayoutDocument restorePanelInDocument(
  BuiLayoutDocument doc,
  String panelId, {
  BuiFloatingLayer fallbackLayer = BuiFloatingLayer.overlay,
}) {
  BuiHiddenPanel? hidden;
  for (final BuiHiddenPanel h in doc.hidden) {
    if (h.panel.id == panelId) {
      hidden = h;
      break;
    }
  }
  if (hidden == null) {
    return doc;
  }
  final without = doc.copyWith(
    hidden: doc.hidden
        .where((BuiHiddenPanel h) => h.panel.id != panelId)
        .toList(),
  );
  final panel = hidden.panel;
  final restore = hidden.restore;

  switch (restore) {
    case BuiRestoreFloating(:final rect, :final layer):
      return floatPanelInDocument(without, panel, rect, layer);
    case BuiRestoreTab(panel: final String into):
      final loc = locatePanel(without, into);
      final live = loc != null && loc.kind != BuiPanelLocationKind.hidden;
      final isStage = findLayoutNode(without.root, into) is BuiStageNode;
      if (live || isStage) {
        return insertPanelInDocument(without, panel, BuiDockInto(panel: into));
      }
    case BuiRestoreDocked(:final beside, :final edge, :final share):
      if (findLayoutNode(without.root, beside) != null) {
        return insertPanelInDocument(
          without,
          panel,
          BuiDockBeside(beside: beside, edge: edge, share: share),
        );
      }
  }
  if (without.root != null) {
    return floatPanelInDocument(
      without,
      panel,
      const BuiPanelRect(x: 0.25, y: 0.2, w: 0.5, h: 0.6),
      fallbackLayer,
    );
  }
  return without.copyWith(root: panel);
}

class _Sanitizer {
  _Sanitizer({required this.views, required this.isKnownType});

  final Map<String, BuiViewInstance> views;
  final bool Function(String type) isKnownType;
  final Set<String> seenViews = <String>{};
  final Set<String> seenPanels = <String>{};
  int stages = 0;

  bool keep(String id) {
    final record = views[id];
    if (record == null) {
      return false;
    }
    if (seenViews.contains(id) || !isKnownType(record.type)) {
      return false;
    }
    seenViews.add(id);
    return true;
  }

  BuiPanelNode? sanitizePanel(BuiPanelNode panel) {
    if (!seenPanels.add(panel.id)) {
      return null;
    }
    final kept = panel.views.where(keep).toList();
    if (kept.isEmpty) {
      return null;
    }
    final selected = kept.contains(panel.selected)
        ? panel.selected
        : kept.first;
    return BuiPanelNode(id: panel.id, views: kept, selected: selected);
  }

  BuiLayoutNode? sanitizeNode(BuiLayoutNode node) {
    switch (node) {
      case BuiPanelNode():
        return sanitizePanel(node);
      case BuiStageNode(:final id, :final child):
        stages += 1;
        if (stages > 1) {
          return child == null ? null : sanitizeNode(child);
        }
        var nextChild = child == null ? null : sanitizeNode(child);
        if (nextChild != null && nextChild.isStage) {
          nextChild = null;
        }
        return BuiStageNode(id: id, child: nextChild);
      case BuiSplitNode(
        :final id,
        :final axis,
        :final weights,
        :final children,
      ):
        final outChildren = <BuiLayoutNode>[];
        final outWeights = <double>[];
        for (var i = 0; i < children.length; i++) {
          final fixed = sanitizeNode(children[i]);
          if (fixed != null) {
            outChildren.add(fixed);
            final w = i < weights.length ? weights[i] : 1.0;
            outWeights.add(w.isFinite && w > 0.0 ? w : 1.0);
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
}

/// Validates and repairs [input]: drops unknown view types, duplicate IDs,
/// empty panels, extra stages, and orphaned view records (`sanitize` in `model/document.rs`).
BuiLayoutDocument sanitizeLayoutDocument(
  BuiLayoutDocument input, {
  bool Function(String type)? isKnownType,
}) {
  final sanitizer = _Sanitizer(
    views: input.views,
    isKnownType: isKnownType ?? (_) => true,
  );
  final rawRoot = input.root == null
      ? null
      : sanitizer.sanitizeNode(input.root!);
  final root = rawRoot == null ? null : normalizeLayoutNode(rawRoot);

  final floating = <BuiFloatingPanel>[];
  for (final BuiFloatingPanel f in input.floating) {
    final p = sanitizer.sanitizePanel(f.panel);
    if (p != null) {
      floating.add(
        BuiFloatingPanel(
          panel: p,
          rect: clampFloatRect(f.rect),
          z: f.z,
          layer: f.layer,
        ),
      );
    }
  }

  final hidden = <BuiHiddenPanel>[];
  for (final BuiHiddenPanel h in input.hidden) {
    final p = sanitizer.sanitizePanel(h.panel);
    if (p != null) {
      hidden.add(BuiHiddenPanel(panel: p, restore: h.restore));
    }
  }

  final views = <String, BuiViewInstance>{
    for (final MapEntry<String, BuiViewInstance> entry in input.views.entries)
      if (sanitizer.seenViews.contains(entry.key)) entry.key: entry.value,
  };

  return BuiLayoutDocument(
    schema: BuiLayoutDocument.currentSchema,
    version: input.version,
    root: root,
    floating: floating,
    hidden: hidden,
    views: views,
    navigation: input.navigation,
  );
}
