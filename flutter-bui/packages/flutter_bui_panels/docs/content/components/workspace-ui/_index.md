---
title: Workspace UI
weight: 1
description: "Interactive Blender-styled workspace widgets including BuiPanelWorkspace, panel frames, tab bars, menus, overlays, and resize handles."
---

The Workspace UI layer renders interactive Blender-styled dockable workspaces, declarative layout trees, inherited scopes, panel frames, tab bars, 8-way floating resize handles, cascading context menus, and workspace overlays.

{{< cards cols="2" >}}
  {{< card link="bui-panel-workspace/" title="BuiPanelWorkspace" subtitle="Root interactive workspace widget supporting splits, stage, floating windows, drag-and-drop, shortcuts, and camera navigation." >}}
  {{< card link="bui-declarative-panel-workspace/" title="BuiDeclarativePanelWorkspace" subtitle="Declarative widget host backing BuiPanelWorkspace.declarative with BuiPanelRow, BuiPanelColumn, BuiPanelStage, BuiPanelPane, and BuiPanelView." >}}
  {{< card link="bui-panel-workspace-scope/" title="BuiPanelWorkspaceScope" subtitle="InheritedWidget exposing the nearest BuiPanelWorkspaceController to descendant view widgets." >}}
  {{< card link="bui-panel-view-scope/" title="BuiPanelViewScope" subtitle="InheritedWidget exposing the enclosing panel view's BuiPanelViewHandle inside view content." >}}
  {{< card link="bui-panel-frame/" title="BuiPanelFrame" subtitle="Blender-styled docked or floating panel frame with focus border, elevation, compact icon collapse, and content scaling." >}}
  {{< card link="bui-panel-tab-bar/" title="BuiPanelTabBar" subtitle="Interactive tab strip supporting drag-reorder, icons, dot/text badges, dirty indicators, accessories, and overlay mode." >}}
  {{< card link="bui-floating-resize-handles/" title="BuiFloatingResizeHandles" subtitle="8-way edge and corner hit targets (N/S/E/W/NE/NW/SE/SW) with OS resize cursors for floating panels." >}}
  {{< card link="bui-panel-menu-overlay/" title="BuiPanelMenuOverlay" subtitle="Keyboard-navigable cascading context menu popup rendered for panel options and submenus." >}}
  {{< card link="bui-panel-drop-preview-overlay/" title="BuiPanelDropPreviewOverlay" subtitle="Translucent drop-slot highlight, action pill, and ghost card preview drawn during drag-and-drop." >}}
  {{< card link="bui-panel-undo-toast/" title="BuiPanelUndoToast" subtitle="Live-region bottom toast allowing one-click or shortcut restoration after closing a tab." >}}
  {{< card link="bui-hidden-panels-tray/" title="BuiHiddenPanelsTray" subtitle="Compact bottom-left restore tray listing hidden panels for one-click restoration." >}}
  {{< card link="bui-panel-shortcuts-overlay/" title="BuiPanelShortcutsOverlay" subtitle="Modal cheat-sheet displaying active keyboard bindings and pointer/camera gestures." >}}
  {{< card link="bui-free-nav-gesture-overlay/" title="BuiFreeNavGestureOverlay" subtitle="Marquee selection box and snap-preview frame rendered during Free Navigation camera gestures." >}}
{{< /cards >}}
