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

/// Low-level pure layout tree, document, spatial navigation, resize, motion,
/// keymap, and drag/menu helper functions for `flutter_bui_panels`.
///
/// Most applications only need `package:flutter_bui_panels/flutter_bui_panels.dart`,
/// which exports the high-level `Bui*` workspace widgets, controller, layout
/// model, and navigation classes. Import this secondary barrel when writing
/// custom layout transformations, spatial queries, or unit tests directly
/// against the pure layout engine functions.
library;

export 'src/controller/bui_panel_view_type.dart' show tidyPanelMenuEntries;
export 'src/model/bui_layout_document.dart'
    show
        addTabToPanel,
        allDocumentPanels,
        allViewIds,
        clampFloatRect,
        closeViewInDocument,
        detachViewFromDocument,
        floatPanelInDocument,
        generatePanelUid,
        hidePanelInDocument,
        insertPanelInDocument,
        locatePanel,
        panelOfView,
        parentSplitOf,
        raiseFloatingPanel,
        removePanelFromDocument,
        reorderPanelTabs,
        restorePanelInDocument,
        restoreTargetForPanel,
        sanitizeLayoutDocument,
        selectViewInDocument,
        updatePanelInDocument;
export 'src/model/bui_layout_resize.dart'
    show snapDividerPosition, startBoundaryDrag;
export 'src/model/bui_layout_spatial.dart'
    show
        applyDockTarget,
        bestFitNode,
        computeDropEdge,
        computeDropRects,
        computeFocusLayout,
        findNeighborNode,
        frameDropTarget,
        frameLeaves,
        hierarchyStep,
        insertAtSeam,
        maximizeTransition,
        navNode,
        navParent,
        rangeId,
        recordNavVisit,
        rectangleCamera,
        savedFrameDestination,
        seamTarget,
        tileDropTarget;
export 'src/model/bui_layout_tree.dart'
    show
        computeLayoutRects,
        containsLayoutNode,
        distributeWeights,
        findLayoutNode,
        findStageNode,
        insertLayoutNodeBeside,
        leafIdsOf,
        normalizeLayoutNode,
        panelsOf,
        removeLayoutNode,
        replaceLayoutNode,
        resizeSplitBoundary,
        sumDoubles;
export 'src/nav/bui_panel_motion.dart'
    show cubicBezier, dockEase, easeOutQuint, rubberBand;
export 'src/nav/bui_panels_keymap.dart' show normalizePanelKey;
export 'src/ui/bui_panel_chrome.dart' show computeEffectiveBarMode;
export 'src/ui/bui_panel_drag.dart'
    show
        commitPanelDropTarget,
        computeFloatingScreenRect,
        computeOverlayEdge,
        dropEdgeLabel,
        resolvePanelDropTarget,
        screenRectToNormalizedFloat;
export 'src/ui/bui_panel_menu.dart'
    show iconForBuiltinPanelMenuId, toBuiMenuItems;
