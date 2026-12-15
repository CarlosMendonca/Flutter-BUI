---
title: BuiPieMenuTrigger
weight: 5
description: "BuiPieMenuTrigger wraps any viewport or workspace subtree so pressing triggerKey (default Q) opens a radial BuiPieMenu centered at the cursor."
---

`BuiPieMenuTrigger` wraps any viewport or workspace subtree so pressing `triggerKey` (default `Q`) opens a radial `BuiPieMenu` centered at the cursor. It supports both Blender interaction idioms: **press-hold-flick-release** for instant muscle-memory execution and **tap-to-open** followed by click or `1`–`8` selection.

## Blender Interaction Parity

- Automatically tracks pointer coordinates over `child` so the pie menu opens right under the cursor.
- Can be disabled conditionally via `enabled: false`.

## Variations

### Hotkey Q Shading Pie Trigger

Focus the viewport card and tap or hold `Q` to summon the Shading pie menu.

{{< flutter-preview route="/menus/bui-pie-menu-trigger/shading-pie" height="260px" title="BuiPieMenuTrigger — Hotkey Q Shading Pie Trigger" mode="auto" >}}
```dart
BuiPieMenuTrigger(
  triggerKey: LogicalKeyboardKey.keyQ,
  title: 'Viewport Shading',
  items: <BuiPieItem?>[
    BuiPieItem(label: 'Wireframe', icon: BuiIcons.shadingWire, onSelected: onWire),
    BuiPieItem(label: 'Solid', icon: BuiIcons.shadingSolid, onSelected: onSolid),
    BuiPieItem(label: 'Material', icon: BuiIcons.shadingTexture, onSelected: onMat),
    BuiPieItem(label: 'Rendered', icon: BuiIcons.shadingRendered, onSelected: onRender),
  ],
  child: const ViewportSurface(),
);
```
{{< /flutter-preview >}}

### Custom Key Z Transform Pie

Bind any `LogicalKeyboardKey` (such as `Z`) for Pivot Point selection.

{{< flutter-preview route="/menus/bui-pie-menu-trigger/transform-pie" height="250px" title="BuiPieMenuTrigger — Custom Key Z Transform Pie" mode="click" >}}
```dart
BuiPieMenuTrigger(
  triggerKey: LogicalKeyboardKey.keyZ,
  title: 'Pivot Point',
  items: pivotItems,
  child: const ViewportSurface(),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `triggerKey` | `LogicalKeyboardKey` | `LogicalKeyboardKey.keyQ` | Keyboard shortcut summoning the pie menu. |
| `title` | `String?` | `null` | Optional center title displayed inside the pie menu. |
| `items` | `List<BuiPieItem?>` | **required** | Up to 8 radial slices. |
| `enabled` | `bool` | `true` | Enables or disables hotkey interception. |
| `child` | `Widget` | **required** | Interactive subtree monitored for cursor coordinates and hotkey presses. |
