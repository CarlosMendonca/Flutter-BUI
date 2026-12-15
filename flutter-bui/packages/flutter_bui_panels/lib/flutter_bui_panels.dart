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

/// Native 100% Dart/Flutter dockable panel workspace engine and UI toolkit,
/// porting BUI Panels (`https://bui.preetham.top/panels`).
///
/// Provides the interactive workspace widgets ([BuiPanelWorkspace],
/// [BuiDeclarativePanelWorkspace], panel chrome, tab bars, drag-and-drop
/// overlays, floating resize handles, free-navigation gesture overlay, context
/// menus, shortcuts sheet, hidden-panels tray, and undo toast), reactive
/// [BuiPanelWorkspaceController], layout document model and builder DSL,
/// JSON serialization and persistence, spatial navigation and free-camera
/// engine, and rebindable keymap.
///
/// For low-level pure layout tree, spatial, resize, motion, and drag helper
/// functions, import `package:flutter_bui_panels/layout_ops.dart`.
library;

export 'src/controller/controller.dart' hide tidyPanelMenuEntries;
export 'src/model/model.dart'
    hide
        addTabToPanel,
        allDocumentPanels,
        allViewIds,
        applyDockTarget,
        bestFitNode,
        clampFloatRect,
        closeViewInDocument,
        computeDropEdge,
        computeDropRects,
        computeFocusLayout,
        computeLayoutRects,
        containsLayoutNode,
        detachViewFromDocument,
        distributeWeights,
        findLayoutNode,
        findNeighborNode,
        findStageNode,
        floatPanelInDocument,
        frameDropTarget,
        frameLeaves,
        generatePanelUid,
        hidePanelInDocument,
        hierarchyStep,
        insertAtSeam,
        insertLayoutNodeBeside,
        insertPanelInDocument,
        leafIdsOf,
        locatePanel,
        maximizeTransition,
        navNode,
        navParent,
        normalizeLayoutNode,
        panelOfView,
        panelsOf,
        parentSplitOf,
        raiseFloatingPanel,
        rangeId,
        recordNavVisit,
        rectangleCamera,
        removeLayoutNode,
        removePanelFromDocument,
        reorderPanelTabs,
        replaceLayoutNode,
        resizeSplitBoundary,
        restorePanelInDocument,
        restoreTargetForPanel,
        sanitizeLayoutDocument,
        savedFrameDestination,
        seamTarget,
        selectViewInDocument,
        snapDividerPosition,
        startBoundaryDrag,
        sumDoubles,
        tileDropTarget,
        updatePanelInDocument;
export 'src/nav/nav.dart'
    hide cubicBezier, dockEase, easeOutQuint, normalizePanelKey, rubberBand;
export 'src/ui/ui.dart'
    hide
        commitPanelDropTarget,
        computeEffectiveBarMode,
        computeFloatingScreenRect,
        computeOverlayEdge,
        dropEdgeLabel,
        iconForBuiltinPanelMenuId,
        resolvePanelDropTarget,
        screenRectToNormalizedFloat,
        toBuiMenuItems;
