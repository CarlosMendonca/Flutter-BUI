---
title: BuiPanelFrame
weight: 5
description: "Blender-styled docked and floating panel container with tab strip, focus ring, content scaling, and drop-target affordances."
---

`BuiPanelFrame` renders an individual Blender-styled docked or floating panel surface, complete with rounded borders, focus ring highlight, floating/lifted elevation shadow, embedded `BuiPanelTabBar`, `BuiPanelViewScope` wrapping, minimum-size content scaling, and automatic compact icon-tile collapse when squeezed below `112 x 52` logical pixels.

## Docked, Focused, and Floating States

Toggle `isFocused`, `isFloating`, `isLifted`, and `opacity` to inspect how `BuiPanelFrame` adapts its border width (`1.5px` focused vs `1.0px` default), border color (`palette.borderFocused` vs `palette.border`), and drop shadows.

{{< flutter-preview route="/panel-frame/docked-and-floating" height="360px" title="Docked, Focused & Floating Panel Frames" mode="auto" >}}
```dart
BuiPanelFrame(
  panel: panelNode,
  rect: const BuiPanelRect(x: 0, y: 0, w: 320, h: 240),
  controller: controller,
  palette: BuiPanelPalette.of(context),
  isFocused: true,
  isFloating: true,
  isLifted: false,
  tabKeys: tabKeys,
  dragSession: null,
  onPanelPointerDown: (_) {},
  onTabPointerDown: (panel, viewId, event) {},
  onOpenMenu: (panelId, pos, {event}) {},
  onCloseView: (viewId, {event}) {},
  onToggleDock: ({event}) {},
)
```
{{< /flutter-preview >}}

## Content Scaling & Compact Tile Collapse

When a view specifies `BuiViewRules(minSize: (420, 260), scaling: BuiPanelScaling.interactive)`, `BuiPanelFrame` scales the body cleanly via `OverflowBox` + `Transform.scale`. Shrink the frame below `112px` wide or `52px` tall to see it collapse into a compact icon tile.

{{< flutter-preview route="/panel-frame/scaling-and-compact" height="360px" title="Content Scaling & Compact Tile Collapse" mode="click" >}}
```dart
BuiPanelViewType(
  type: 'inspector',
  title: 'Inspector',
  icon: BuiIcons.properties,
  rules: const BuiViewRules(
    minSize: (380.0, 220.0),
    scaling: BuiPanelScaling.interactive,
  ),
  builder: (context, handle) => InspectorBody(scale: handle.scale),
)
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `panel` | `BuiPanelNode` | *(required)* | Immutable panel node specifying `id`, `views`, and `selected` tab. |
| `rect` | `BuiPanelRect` | *(required)* | Screen-space bounding rectangle used for compact/frame-only thresholds and body scaling. |
| `controller` | `BuiPanelWorkspaceController` | *(required)* | Workspace controller resolving view types, titles, icons, badges, and rules. |
| `palette` | `BuiPanelPalette` | *(required)* | Resolved Blender Dark/Light palette from `BuiPanelPalette.of(context)`. |
| `isFocused` | `bool` | *(required)* | Whether this panel currently owns workspace focus (applies `borderFocused` and active tab accent bar). |
| `isFloating` | `bool` | *(required)* | Whether this panel is rendered in a floating layer (applies elevation shadow and dock icon). |
| `isLifted` | `bool` | *(required)* | Whether the panel is actively lifted during drag-and-drop (forces tab bar visible and deeper shadow). |
| `tabKeys` | `Map<String, GlobalKey>` | *(required)* | Shared key map used to measure individual tab rectangles during drag-reorder and drop hit-testing. |
| `dragSession` | `BuiPanelDragSession?` | *(required)* | Active drag session, if any, used to preview live horizontal tab reordering. |
| `onPanelPointerDown` | `ValueChanged<PointerDownEvent>` | *(required)* | Invoked when the user clicks anywhere inside the panel frame (raises float & focuses panel). |
| `onTabPointerDown` | `BuiTabPointerDownCallback` | *(required)* | Invoked when pressing a tab or tab-bar background to select, double-click maximize, or start a drag. |
| `onOpenMenu` | `BuiOpenPanelMenuCallback` | *(required)* | Invoked when opening the panel options menu (three-dots button or secondary-click). |
| `onCloseView` | `BuiCloseViewCallback` | *(required)* | Invoked when closing a view via the tab close button or middle-click. |
| `onToggleDock` | `BuiToggleDockCallback` | *(required)* | Invoked when clicking the dock icon on a floating panel. |
| `opacity` | `double` | `1.0` | Visual opacity applied to the entire panel frame (for example dimmed source during drag). |
