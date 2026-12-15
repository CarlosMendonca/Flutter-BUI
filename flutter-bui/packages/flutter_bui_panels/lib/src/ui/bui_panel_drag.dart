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

import '../controller/bui_panel_workspace_controller.dart';
import '../model/bui_layout_document.dart';
import '../model/bui_layout_resize.dart';
import '../model/bui_layout_spatial.dart';
import '../model/bui_layout_tree.dart';
import '../model/bui_layout_types.dart';

/// Minimum drag travel (logical pixels) before a press upgrades into a drag
/// (`THRESHOLD` in `drag.rs`).
const double kBuiPanelDragThreshold = 6.0;

/// Vertical slop (logical pixels) around a tab bar before dragging a tab tears
/// it out of horizontal tab-reorder mode (`TAB_DETACH` in `drag.rs`).
const double kBuiTabDetachSlop = 32.0;

/// Outer fraction used when hovering a floating panel over a docked panel's
/// edges (`OVERLAY_EDGE_BAND` in `drag.rs`).
const double kBuiOverlayEdgeBand = 0.14;

/// Minimum hit width around split seams (`MIN_SEAM_HIT_WIDTH` in `drag.rs`).
const double kBuiMinSeamHitWidth = 8.0;

/// Maximum pixel margin for edge-splitting an empty desktop stage
/// (`DESKTOP_SPLIT_MAX_PX` in `drag.rs`).
const double kBuiDesktopSplitMaxPx = 64.0;

/// Minimum floating panel dimensions when resizing (`resize_move` in `drag.rs`).
const double kBuiMinFloatWidth = 160.0;
const double kBuiMinFloatBodyHeight = 60.0;

/// 8-way resize edge/corner direction for floating panels (`ResizeDir` in `drag.rs`).
enum BuiResizeDirection {
  n('n', north: true),
  s('s', south: true),
  e('e', east: true),
  w('w', west: true),
  ne('ne', north: true, east: true),
  nw('nw', north: true, west: true),
  se('se', south: true, east: true),
  sw('sw', south: true, west: true);

  const BuiResizeDirection(
    this.code, {
    this.north = false,
    this.south = false,
    this.east = false,
    this.west = false,
  });

  final String code;
  final bool north;
  final bool south;
  final bool east;
  final bool west;

  MouseCursor get cursor => switch (this) {
    BuiResizeDirection.n ||
    BuiResizeDirection.s => SystemMouseCursors.resizeUpDown,
    BuiResizeDirection.e ||
    BuiResizeDirection.w => SystemMouseCursors.resizeLeftRight,
    BuiResizeDirection.ne ||
    BuiResizeDirection.sw => SystemMouseCursors.resizeUpRightDownLeft,
    BuiResizeDirection.nw ||
    BuiResizeDirection.se => SystemMouseCursors.resizeUpLeftDownRight,
  };

  String get semanticLabel => switch (this) {
    BuiResizeDirection.n => 'Resize floating panel top edge',
    BuiResizeDirection.s => 'Resize floating panel bottom edge',
    BuiResizeDirection.e => 'Resize floating panel right edge',
    BuiResizeDirection.w => 'Resize floating panel left edge',
    BuiResizeDirection.ne => 'Resize floating panel top-right corner',
    BuiResizeDirection.nw => 'Resize floating panel top-left corner',
    BuiResizeDirection.se => 'Resize floating panel bottom-right corner',
    BuiResizeDirection.sw => 'Resize floating panel bottom-left corner',
  };
}

/// Resolved drag-and-drop destination (`DropTarget` in `drag.rs`).
@immutable
sealed class BuiPanelDropTarget {
  const BuiPanelDropTarget();
}

/// Splits an existing docked node or inserts along a split seam.
@immutable
final class BuiDropTargetDock extends BuiPanelDropTarget {
  const BuiDropTargetDock({
    required this.spec,
    required this.previewRect,
    required this.label,
  });

  final BuiDockTargetSpec spec;
  final BuiPanelRect previewRect;
  final String label;
}

/// Joins an existing docked or floating panel as a tab.
@immutable
final class BuiDropTargetTab extends BuiPanelDropTarget {
  const BuiDropTargetTab({
    required this.panelId,
    required this.previewRect,
    this.insertIndex,
  });

  final String panelId;
  final int? insertIndex;
  final BuiPanelRect previewRect;
}

/// Docks into an empty [BuiStageNode].
@immutable
final class BuiDropTargetStage extends BuiPanelDropTarget {
  const BuiDropTargetStage({required this.stageId, required this.previewRect});

  final String stageId;
  final BuiPanelRect previewRect;
}

/// Tears off into (or repositions) a floating panel.
@immutable
final class BuiDropTargetFloat extends BuiPanelDropTarget {
  const BuiDropTargetFloat({required this.previewRect});

  final BuiPanelRect previewRect;
}

/// Active tab/panel drag-and-drop session state (`DragSession` in `drag.rs`).
class BuiPanelDragSession {
  BuiPanelDragSession({
    required this.pointerId,
    required this.sourcePanel,
    required this.movingViewId,
    required this.fromFloatingLayer,
    required this.startLocal,
    required this.sourceScreenRect,
    required this.tabBarRect,
    required this.tabRects,
  }) : currentLocal = startLocal,
       grabFractionX = sourceScreenRect.w > 0.0
           ? ((startLocal.dx - sourceScreenRect.x) / sourceScreenRect.w).clamp(
               0.1,
               0.9,
             )
           : 0.5,
       grabOffsetY = (startLocal.dy - sourceScreenRect.y).clamp(6.0, 26.0),
       sortOrder = List<String>.of(sourcePanel.views);

  final int pointerId;
  final BuiPanelNode sourcePanel;

  /// Non-null when dragging a specific tab; `null` when dragging a whole panel
  /// via its tab-bar background.
  final String? movingViewId;
  final BuiFloatingLayer? fromFloatingLayer;
  final Offset startLocal;
  final BuiPanelRect sourceScreenRect;
  final BuiPanelRect tabBarRect;

  /// Measured local rects for tabs in [sourcePanel] at drag start.
  final Map<String, BuiPanelRect> tabRects;

  final double grabFractionX;
  final double grabOffsetY;

  Offset currentLocal;
  bool active = false;
  bool isTabSorting = false;
  List<String> sortOrder;
  double tabDragDeltaX = 0.0;
  BuiPanelDropTarget? target;

  /// Whether dragging a single tab out of a panel with 2+ tabs.
  bool get isMultiTabDetach =>
      movingViewId != null && sourcePanel.views.length > 1;

  /// The ID passed into controller mutation methods (`dockPanel`, `floatPanel`,
  /// `applyDropTarget`).
  String get payloadId => isMultiTabDetach ? movingViewId! : sourcePanel.id;

  /// The list of view IDs being moved (used to enforce [BuiPanelAllow]).
  List<String> get movingViews =>
      isMultiTabDetach ? <String>[movingViewId!] : sourcePanel.views;

  /// Computes the floating preview rectangle anchored under [currentLocal].
  BuiPanelRect computeFloatingPreviewRect(Size viewport) {
    final w = math.min(
      math.max(sourceScreenRect.w, 220.0),
      viewport.width * 0.65,
    );
    final h = math.min(
      math.max(sourceScreenRect.h, 160.0),
      viewport.height * 0.65,
    );
    return BuiPanelRect(
      x: currentLocal.dx - w * grabFractionX,
      y: currentLocal.dy - grabOffsetY,
      w: w,
      h: h,
    );
  }
}

/// Active split-divider drag session (`DividerDrag` in `drag.rs`).
class BuiDividerDragSession {
  BuiDividerDragSession({
    required this.pointerId,
    required this.splitId,
    required this.index,
    required this.drag,
    required this.grabWorld,
    required this.splitWorldRect,
  });

  final int pointerId;
  final String splitId;
  final int index;
  final BuiBoundaryDrag drag;
  final double grabWorld;
  final BuiPanelRect splitWorldRect;
  double? snappedFraction;
}

/// Active floating-panel 8-way resize session (`FloatResize` in `drag.rs`).
class BuiFloatResizeSession {
  BuiFloatResizeSession({
    required this.pointerId,
    required this.panelId,
    required this.direction,
    required this.startScreenRect,
    required this.startLocal,
    required this.layer,
  });

  final int pointerId;
  final String panelId;
  final BuiResizeDirection direction;
  final BuiPanelRect startScreenRect;
  final Offset startLocal;
  final BuiFloatingLayer layer;
}

/// Detects outer edge band (`14%`) for dragging a floating window over a docked
/// panel (`overlay_edge` in `drag.rs`).
BuiPanelEdge? computeOverlayEdge((double, double) point, BuiPanelRect rect) {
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
  return edges.first.$2 <= kBuiOverlayEdgeBand ? edges.first.$1 : null;
}

/// Human-readable label for a drop-target edge preview.
String dropEdgeLabel(BuiPanelEdge edge) => switch (edge) {
  BuiPanelEdge.left => 'Split Left',
  BuiPanelEdge.right => 'Split Right',
  BuiPanelEdge.top => 'Split Top',
  BuiPanelEdge.bottom => 'Split Bottom',
};

/// Computes the screen rect of a floating panel given its normalized [rect]
/// and [layer].
BuiPanelRect computeFloatingScreenRect({
  required BuiPanelRect rect,
  required BuiFloatingLayer layer,
  required BuiPanelWorkspaceController controller,
  required BuiLayoutEntries entries,
  required (double, double) viewport,
}) {
  final container = _floatContainerRect(
    layer: layer,
    controller: controller,
    entries: entries,
    viewport: viewport,
  );
  return BuiPanelRect(
    x: container.x + rect.x * container.w,
    y: container.y + rect.y * container.h,
    w: rect.w * container.w,
    h: rect.h * container.h,
  );
}

/// Converts a screen-space rectangle back to normalized floating coordinates
/// for [layer].
BuiPanelRect screenRectToNormalizedFloat({
  required BuiPanelRect screenRect,
  required BuiFloatingLayer layer,
  required BuiPanelWorkspaceController controller,
  required BuiLayoutEntries entries,
  required (double, double) viewport,
}) {
  final container = _floatContainerRect(
    layer: layer,
    controller: controller,
    entries: entries,
    viewport: viewport,
  );
  final cw = math.max(1.0, container.w);
  final ch = math.max(1.0, container.h);
  return clampFloatRect(
    BuiPanelRect(
      x: (screenRect.x - container.x) / cw,
      y: (screenRect.y - container.y) / ch,
      w: screenRect.w / cw,
      h: screenRect.h / ch,
    ),
  );
}

BuiPanelRect _floatContainerRect({
  required BuiFloatingLayer layer,
  required BuiPanelWorkspaceController controller,
  required BuiLayoutEntries entries,
  required (double, double) viewport,
}) {
  if (layer == BuiFloatingLayer.overlay) {
    return BuiPanelRect(x: 0.0, y: 0.0, w: viewport.$1, h: viewport.$2);
  }
  final stage = findStageNode(controller.rawDocument.root);
  final stageWorld = stage == null
      ? BuiPanelRect.unit
      : (entries.rect(stage.id) ?? BuiPanelRect.unit);
  return controller.navigation.worldToScreen(
    stageWorld,
    viewport: viewport,
    gap: controller.options.gap,
  );
}

/// Resolves the active [BuiPanelDropTarget] at workspace-local [pointer]
/// respecting [BuiPanelAllow] rules (`resolve_target` + `filter_target` in
/// `drag.rs`).
BuiPanelDropTarget? resolvePanelDropTarget({
  required BuiPanelDragSession session,
  required Offset pointer,
  required BuiPanelWorkspaceController controller,
  required BuiLayoutEntries entries,
  required (double, double) viewport,
  required Map<String, BuiPanelRect> panelScreenRects,
  required Map<String, BuiPanelRect> tabScreenRects,
}) {
  final doc = controller.rawDocument;
  final nav = controller.navigation;
  final gap = controller.options.gap;
  final pad = gap / 2.0;
  final vw = viewport.$1;
  final vh = viewport.$2;
  final within =
      pointer.dx >= 0.0 &&
      pointer.dy >= 0.0 &&
      pointer.dx <= vw &&
      pointer.dy <= vh;
  final px = pointer.dx;
  final py = pointer.dy;
  final worldPt = nav.screenToWorld(px, py, viewport: viewport, gap: gap);
  final movingViews = session.movingViews;
  final excludedPanelId = session.isMultiTabDetach
      ? null
      : session.sourcePanel.id;
  final excludedHostId = session.isMultiTabDetach
      ? session.sourcePanel.id
      : null;
  final isFromFloat =
      session.fromFloatingLayer != null && !session.isMultiTabDetach;
  final stage = findStageNode(doc.root);
  final canFloat =
      controller.options.floatingLayer != null &&
      controller.isAllowed(movingViews, BuiPanelRegion.floating);

  BuiPanelRect floatPreview() =>
      session.computeFloatingPreviewRect(Size(vw, vh));

  BuiPanelRegion regionForDockedNode(String nodeId) {
    if (stage != null &&
        nodeId != stage.id &&
        findLayoutNode(stage, nodeId) != null) {
      return BuiPanelRegion.stage;
    }
    return BuiPanelRegion.side;
  }

  BuiPanelRect dockPreviewScreen(BuiDockTargetSpec spec) {
    if (spec.seam == null) {
      final targetWorld = entries.rect(spec.id);
      if (targetWorld != null) {
        final rects = computeDropRects(targetWorld, spec.edge);
        return nav.panelScreenRect(rects.slot, viewport: viewport, gap: gap);
      }
    }
    final placeholder = BuiPanelNode(
      id: '__bui-drop-preview',
      views: const <String>['__bui-drop-preview'],
      selected: '__bui-drop-preview',
    );
    final previewRoot = applyDockTarget(
      root: doc.root,
      target: spec,
      incoming: placeholder,
      splitId: '__bui-drop-split',
    );
    final previewEntries = computeLayoutRects(
      previewRoot,
      metrics: controller.pixelMetrics,
    );
    final slotWorld = previewEntries.rect(placeholder.id);
    if (slotWorld != null) {
      return nav.panelScreenRect(slotWorld, viewport: viewport, gap: gap);
    }
    final fallbackWorld = entries.rect(spec.id) ?? BuiPanelRect.unit;
    return nav.panelScreenRect(
      computeDropRects(fallbackWorld, spec.edge).slot,
      viewport: viewport,
      gap: gap,
    );
  }

  BuiDropTargetTab? hitTabBar(BuiPanelNode panel, BuiPanelRect screen) {
    final barHeight = controller.options.tabbarHeight;
    if (px < screen.x ||
        px > screen.right ||
        py < screen.y ||
        py > screen.y + barHeight) {
      return null;
    }
    var index = panel.views.length;
    for (var i = 0; i < panel.views.length; i++) {
      final r = tabScreenRects[panel.views[i]];
      if (r != null && px < r.x + r.w * 0.5) {
        index = i;
        break;
      }
    }
    return BuiDropTargetTab(
      panelId: panel.id,
      insertIndex: index,
      previewRect: screen,
    );
  }

  // Tear off into floating if pointer leaves workspace bounds.
  if (!within) {
    return canFloat ? BuiDropTargetFloat(previewRect: floatPreview()) : null;
  }

  // 1. Check overlay floating panels front-to-back.
  final overlays =
      doc.floating
          .where(
            (BuiFloatingPanel f) =>
                f.layer == BuiFloatingLayer.overlay &&
                f.panel.id != excludedPanelId,
          )
          .toList()
        ..sort((BuiFloatingPanel a, BuiFloatingPanel b) => b.z.compareTo(a.z));

  for (final BuiFloatingPanel f in overlays) {
    final screen = panelScreenRects[f.panel.id];
    if (screen == null || !screen.contains(px, py)) {
      continue;
    }
    if (f.panel.id == excludedHostId) {
      continue;
    }
    if (!controller.isAllowed(movingViews, BuiPanelRegion.floating)) {
      return null;
    }
    final tabHit = hitTabBar(f.panel, screen);
    if (tabHit != null) {
      return tabHit;
    }
    if (computeDropEdge((px, py), screen) == null) {
      return BuiDropTargetTab(panelId: f.panel.id, previewRect: screen);
    }
    return canFloat ? BuiDropTargetFloat(previewRect: floatPreview()) : null;
  }

  BuiPanelDropTarget? candidate;

  // 2. Check docked panels under pointer.
  String? hoveredPanelId;
  for (final String leafId in leafIdsOf(doc.root)) {
    if (leafId == excludedPanelId) {
      continue;
    }
    final world = entries.rect(leafId);
    if (world != null && world.contains(worldPt.$1, worldPt.$2)) {
      hoveredPanelId = leafId;
      break;
    }
  }

  if (hoveredPanelId != null) {
    final node = findLayoutNode(doc.root, hoveredPanelId);
    if (node is BuiPanelNode) {
      final world = entries.rect(hoveredPanelId) ?? BuiPanelRect.unit;
      final screen =
          panelScreenRects[hoveredPanelId] ??
          nav.panelScreenRect(world, viewport: viewport, gap: gap);
      final tabHit = hitTabBar(node, screen);
      if (tabHit != null && hoveredPanelId != excludedHostId) {
        if (controller.isAllowed(
          movingViews,
          regionForDockedNode(hoveredPanelId),
        )) {
          candidate = tabHit;
        }
      } else {
        final edge = isFromFloat
            ? computeOverlayEdge((px, py), screen)
            : computeDropEdge(worldPt, world);
        if (edge != null) {
          final region = regionForDockedNode(hoveredPanelId);
          if (controller.isAllowed(movingViews, region, isSplit: true)) {
            final spec = tileDropTarget(entries, hoveredPanelId, edge);
            candidate = BuiDropTargetDock(
              spec: spec,
              previewRect: dockPreviewScreen(spec),
              label: dropEdgeLabel(edge),
            );
          }
        } else if (isFromFloat) {
          if (canFloat) {
            candidate = BuiDropTargetFloat(previewRect: floatPreview());
          }
        } else if (hoveredPanelId != excludedHostId) {
          if (controller.isAllowed(
            movingViews,
            regionForDockedNode(hoveredPanelId),
          )) {
            candidate = BuiDropTargetTab(
              panelId: hoveredPanelId,
              previewRect: screen,
            );
          }
        } else if (canFloat) {
          // Single detached tab dragged down inside its own source panel center
          // tears off to float if outside the tab bar.
          if (py >
              screen.y + controller.options.tabbarHeight + kBuiTabDetachSlop) {
            candidate = BuiDropTargetFloat(previewRect: floatPreview());
          }
        }
      }
    }
  }

  // 3. Check split seams (gaps between docked siblings).
  final seamRadius = math.max(pad, kBuiMinSeamHitWidth / 2.0);
  var closestSeam = seamRadius;
  for (final BuiLayoutEntry entry in entries.values) {
    final kind = entry.kind;
    if (kind is! BuiSplitEntryKind) {
      continue;
    }
    final splitScreen = nav.worldToScreen(
      entry.rect,
      viewport: viewport,
      gap: gap,
    );
    if (!splitScreen.contains(px, py)) {
      continue;
    }
    if (!entries.leafIds(entry.id).any((String l) => l != excludedPanelId)) {
      continue;
    }
    for (var i = 1; i < kind.children.length; i++) {
      final childWorld = entries.rect(kind.children[i]);
      if (childWorld == null) {
        continue;
      }
      final childScreen = nav.worldToScreen(
        childWorld,
        viewport: viewport,
        gap: gap,
      );
      final dist = kind.axis == BuiSplitAxis.x
          ? (px - childScreen.x).abs()
          : (py - childScreen.y).abs();
      if (dist >= closestSeam) {
        continue;
      }
      final spec = seamTarget(entries, entry.id, i);
      if (spec == null) {
        continue;
      }
      final region = regionForDockedNode(entry.id);
      if (!controller.isAllowed(movingViews, region, isSplit: true)) {
        continue;
      }
      closestSeam = dist;
      candidate = BuiDropTargetDock(
        spec: spec,
        previewRect: dockPreviewScreen(spec),
        label: dropEdgeLabel(spec.edge),
      );
    }
  }

  // 4. Empty stage drop target.
  if (closestSeam == seamRadius && stage != null && stage.child == null) {
    final stageWorld = entries.rect(stage.id);
    if (stageWorld != null && stageWorld.contains(worldPt.$1, worldPt.$2)) {
      final s = nav.panelScreenRect(stageWorld, viewport: viewport, gap: gap);
      final distances =
          <(BuiPanelEdge, double)>[
            (BuiPanelEdge.left, px - s.x),
            (BuiPanelEdge.right, s.right - px),
            (BuiPanelEdge.top, py - s.y),
            (BuiPanelEdge.bottom, s.bottom - py),
          ]..sort(
            ((BuiPanelEdge, double) a, (BuiPanelEdge, double) b) =>
                a.$2.compareTo(b.$2),
          );
      final (BuiPanelEdge edge, double dist) = distances.first;
      final dim = edge.axis == BuiSplitAxis.x ? s.w : s.h;
      final nearEdge = dist <= math.min(kBuiDesktopSplitMaxPx, dim * 0.28);
      if (nearEdge &&
          controller.isAllowed(
            movingViews,
            BuiPanelRegion.side,
            isSplit: true,
          )) {
        final spec = tileDropTarget(entries, stage.id, edge);
        candidate = BuiDropTargetDock(
          spec: spec,
          previewRect: dockPreviewScreen(spec),
          label: dropEdgeLabel(edge),
        );
      } else if (controller.options.floatingLayer == BuiFloatingLayer.stage &&
          canFloat) {
        candidate = BuiDropTargetFloat(previewRect: floatPreview());
      } else if (controller.isAllowed(movingViews, BuiPanelRegion.stage)) {
        candidate = BuiDropTargetStage(stageId: stage.id, previewRect: s);
      }
    }
  }

  // 5. Viewport perimeter frame drop target.
  final groupId = nav.framed ?? doc.root?.id;
  if (groupId != null && nav.entries.contains(groupId)) {
    final frameSpec = frameDropTarget(
      entries: nav.entries,
      groupId: groupId,
      point: (px, py),
      width: vw,
      height: vh,
      radius: math.max(pad * 2.0, kBuiMinSeamHitWidth),
    );
    if (frameSpec != null &&
        nav.entries
            .leafIds(groupId)
            .any((String id) => id != excludedPanelId) &&
        controller.isAllowed(
          movingViews,
          regionForDockedNode(groupId),
          isSplit: true,
        )) {
      candidate = BuiDropTargetDock(
        spec: frameSpec,
        previewRect: dockPreviewScreen(frameSpec),
        label: dropEdgeLabel(frameSpec.edge),
      );
    }
  }

  // 6. Fallback to float when moving a floating panel or dragging over empty space.
  if (candidate == null &&
      canFloat &&
      (isFromFloat || hoveredPanelId == null)) {
    candidate = BuiDropTargetFloat(previewRect: floatPreview());
  }

  return candidate;
}

/// Commits a resolved [BuiPanelDropTarget] on [controller].
bool commitPanelDropTarget({
  required BuiPanelDragSession session,
  required BuiPanelDropTarget target,
  required BuiPanelWorkspaceController controller,
  required BuiLayoutEntries entries,
  required (double, double) viewport,
}) {
  final payload = session.payloadId;
  switch (target) {
    case BuiDropTargetTab(:final panelId, :final insertIndex):
      final ok = controller.dockPanel(
        payload,
        BuiDockInto(panel: panelId, index: insertIndex),
      );
      if (ok && session.movingViewId != null) {
        controller.focusView(session.movingViewId!);
      }
      return ok;

    case BuiDropTargetStage(:final stageId):
      final ok = controller.dockPanel(payload, BuiDockInto(panel: stageId));
      if (ok) {
        controller.focusView(
          session.movingViewId ?? session.sourcePanel.selected,
        );
      }
      return ok;

    case BuiDropTargetDock(:final spec):
      final ok = controller.applyDropTarget(payload, spec);
      if (ok) {
        controller.focusView(
          session.movingViewId ?? session.sourcePanel.selected,
        );
      }
      return ok;

    case BuiDropTargetFloat(:final previewRect):
      final layer =
          session.fromFloatingLayer ??
          controller.options.floatingLayer ??
          BuiFloatingLayer.overlay;
      final normalized = screenRectToNormalizedFloat(
        screenRect: previewRect,
        layer: layer,
        controller: controller,
        entries: entries,
        viewport: viewport,
      );
      if (session.fromFloatingLayer != null && !session.isMultiTabDetach) {
        return controller.updateFloatingRect(
          session.sourcePanel.id,
          normalized,
        );
      }
      final ok = controller.floatPanel(payload, rect: normalized, layer: layer);
      if (ok) {
        controller.focusView(
          session.movingViewId ?? session.sourcePanel.selected,
        );
      }
      return ok;
  }
}
