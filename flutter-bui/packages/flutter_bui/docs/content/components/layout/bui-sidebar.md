---
title: BuiSidebar
weight: 10
description: "BuiSidebar ports Blender's 3D Viewport N-panel (panel_category_tabs_draw_all / bk_cls_sidebar)."
---

`BuiSidebar` ports Blender's 3D Viewport `N`-panel (`panel_category_tabs_draw_all` / `bk_cls_sidebar`). It pairs a collapsible drawer with a vertical `90°`-rotated category tab strip (`Item`, `Tool`, `View`).

## Blender Interaction Parity

- Clicking the already-active category tab collapses the drawer while keeping the vertical tab strip visible.
- Pressing `N` while hovered or focused toggles the drawer (unless a text field owns keyboard input).
- Can either receive explicit `tabs` or auto-group `panels` by each `BuiPanel.category`.

## Variations

### 3D Viewport N-Panel Sidebar

Explicit `BuiSidebarTab` categories with controlled `closed` state and `N` hotkey support.

{{< flutter-preview route="/layout/bui-sidebar/viewport-n-panel" height="260px" title="BuiSidebar — 3D Viewport N-Panel Sidebar" mode="auto" >}}
```dart
BuiSidebar(
  current: tab,
  closed: closed,
  drawerWidth: 220,
  onChanged: (int i) => setState(() => tab = i),
  onClosedChanged: (bool c) => setState(() => closed = c),
  tabs: <BuiSidebarTab>[
    BuiSidebarTab(label: 'Item', panels: <Widget>[TransformPanel()]),
    BuiSidebarTab(label: 'Tool', panels: <Widget>[ActiveToolPanel()]),
    BuiSidebarTab(label: 'View', panels: <Widget>[ClipRangePanel()]),
  ],
);
```
{{< /flutter-preview >}}

### Auto-Categorized Panels Sidebar

Omit `tabs` and pass `panels` tagged with `BuiPanel.category` to build category tabs automatically.

{{< flutter-preview route="/layout/bui-sidebar/auto-categorized" height="240px" title="BuiSidebar — Auto-Categorized Panels Sidebar" mode="click" >}}
```dart
const BuiSidebar(
  drawerWidth: 210,
  panels: <Widget>[
    BuiPanel(title: 'Location', category: 'Item', children: <Widget>[BuiLabel(text: 'X: 0.0')]),
    BuiPanel(title: 'Brush', category: 'Sculpt', children: <Widget>[BuiLabel(text: 'Clay Strips')]),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `tabs` | `List<BuiSidebarTab>` | `const <BuiSidebarTab>[]` | Explicit vertical category tabs. Auto-derived from `panels` when empty. |
| `panels` | `List<Widget>` | `const <Widget>[]` | List of `BuiPanel` widgets automatically grouped by `BuiPanel.category`. |
| `current` | `int` | `0` | Active category tab index. |
| `onChanged` | `ValueChanged<int>?` | `null` | Called when switching categories. |
| `closed` | `bool?` | `null` | Controlled collapsed drawer state when paired with `onClosedChanged`. |
| `defaultClosed` | `bool` | `false` | Initial collapsed state when uncontrolled. |
| `onClosedChanged` | `ValueChanged<bool>?` | `null` | Called when the drawer opens or closes. |
| `drawerWidth` | `double` | `240.0` | Logical width of the open drawer (scaled by `metrics.scale`). |
| `body` | `Widget?` | `null` | Optional body override for the active category. |
| `enabled` | `bool` | `true` | Disables sidebar controls when `false`. |
