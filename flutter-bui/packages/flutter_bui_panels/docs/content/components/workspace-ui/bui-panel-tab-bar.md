---
title: BuiPanelTabBar
weight: 6
description: "Scrollable panel tab strip supporting drag reordering, badges, close buttons, overlay mode, and compact layouts."
---

`BuiPanelTabBar` renders the horizontally scrollable tab strip at the top of a `BuiPanelFrame`. Each tab supports an icon, truncated title, `BuiPanelBadge` (`dot` or `text`), an amber dirty dot when a close guard blocks closure, middle-click close, secondary-click context menus, trailing `accessoryBuilder` widgets, floating dock button, and the three-dots options menu trigger.

## Tabs, Badges, Dirty Guards & Accessories

Inspect standard multi-tab chrome with active top accent stripe, `BuiPanelBadge.dot()`, `BuiPanelBadge.text('12')`, a close-guarded tab displaying the dirty indicator, and a custom trailing `accessoryBuilder`.

{{< flutter-preview route="/tab-bar/standard-and-badges" height="320px" title="Tab Bar with Badges, Dirty Dots & Accessories" mode="auto" >}}
```dart
BuiPanelTabBar(
  panel: panelNode,
  controller: controller,
  palette: BuiPanelPalette.of(context),
  isFocused: true,
  isFloating: false,
  isOverlay: false,
  compact: false,
  tabKeys: tabKeys,
  dragSession: null,
  onTabPointerDown: (panel, viewId, event) {
    if (viewId != null) controller.focusView(viewId);
  },
  onOpenMenu: (panelId, pos, {event}) {},
  onCloseView: (viewId, {event}) => controller.closeView(viewId),
  onToggleDock: ({event}) => controller.toggleDock(panelNode.id),
)
```
{{< /flutter-preview >}}

## Tab-Bar Presentation Modes (`BuiTabbarMode`)

`computeEffectiveBarMode` (exported from `package:flutter_bui_panels/layout_ops.dart`) maps each view's `BuiTabbarMode` (`always`, `auto`, `overlay`, `never`) into `BuiEffectiveBarMode` (`normal`, `overlay`, `hidden`). Multi-tab panels automatically display the normal strip unless all views declare `BuiTabbarMode.never`.

{{< flutter-preview route="/tab-bar/modes" height="340px" title="BuiTabbarMode: always, auto, overlay & never" mode="click" >}}
```dart
import 'package:flutter_bui_panels/layout_ops.dart';

final mode = computeEffectiveBarMode(
  panel: panelNode,
  controller: controller,
  isLifted: false,
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `panel` | `BuiPanelNode` | *(required)* | Panel node whose `views` and `selected` tab are displayed. |
| `controller` | `BuiPanelWorkspaceController` | *(required)* | Controller supplying titles, icons, badges, close guards, accessories, and rules. |
| `palette` | `BuiPanelPalette` | *(required)* | Resolved Blender Dark/Light panel palette. |
| `isFocused` | `bool` | *(required)* | Highlights the selected tab with a `2px` top `palette.accent` indicator when `true`. |
| `isFloating` | `bool` | *(required)* | Shows the `areaDock` quick-dock button when the panel is allowed to dock in `BuiPanelRegion.side`. |
| `isOverlay` | `bool` | *(required)* | Renders transparent tab-bar chrome overlaid on top of view content (`BuiTabbarMode.overlay`). |
| `compact` | `bool` | *(required)* | Collapses tab labels, badges, close buttons, and accessories when space is tight (`< 150px` wide). |
| `tabKeys` | `Map<String, GlobalKey>` | *(required)* | Map populated with one `GlobalKey` per view ID for tab geometry measurement. |
| `dragSession` | `BuiPanelDragSession?` | *(required)* | Active drag session used to translate the dragged tab horizontally (`dragDeltaX`) and reflect live `sortOrder`. |
| `onTabPointerDown` | `BuiTabPointerDownCallback` | *(required)* | Called on primary press on a tab (`viewId != null`) or empty bar space (`viewId == null`). |
| `onOpenMenu` | `BuiOpenPanelMenuCallback` | *(required)* | Called on right-click or pressing the three-dots menu icon. |
| `onCloseView` | `BuiCloseViewCallback` | *(required)* | Called on tab close button click or middle-mouse click on a closable tab. |
| `onToggleDock` | `BuiToggleDockCallback` | *(required)* | Called when clicking the dock button on a floating panel. |
