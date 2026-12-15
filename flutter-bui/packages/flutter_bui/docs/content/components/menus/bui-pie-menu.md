---
title: BuiPieMenu
weight: 4
description: "BuiPieMenu ports BK_pie_menu (kit_menus.c), arranging up to 8 BuiPieItem slices around a central origin (W, E, S, N, NW, NE, SW, SE)."
---

`BuiPieMenu` ports `BK_pie_menu` (`kit_menus.c`), arranging up to 8 `BuiPieItem` slices around a central origin (`W, E, S, N, NW, NE, SW, SE`). Summon it imperatively with `BuiPieMenu.show(...)`, render it inline, or bind it to a hotkey with `BuiPieMenuTrigger`.

## Blender Interaction Parity

- Honors explicit `BuiPieDirection` slots or fills sequential slots `0..7`, preserving `null` holes cleanly.
- Supports `1`–`8` numeric slice shortcuts and central dead-zone cancel.

## Variations

### 8-Slice Radial Pie Menu

Interactive inline pie menu highlighting the active shading slice.

{{< flutter-preview route="/menus/bui-pie-menu/static-radial" height="280px" title="BuiPieMenu — 8-Slice Radial Pie Menu" mode="auto" >}}
```dart
BuiPieMenu(
  title: 'Shading',
  activeSlot: activeSlot,
  onSelectSlot: (int slot) => setState(() => activeSlot = slot),
  items: const <BuiPieItem?>[
    BuiPieItem(label: 'Wireframe', icon: BuiIcons.shadingWire, direction: BuiPieDirection.west),
    BuiPieItem(label: 'Solid', icon: BuiIcons.shadingSolid, direction: BuiPieDirection.east),
    BuiPieItem(label: 'Material', icon: BuiIcons.shadingTexture, direction: BuiPieDirection.south),
    BuiPieItem(label: 'Rendered', icon: BuiIcons.shadingRendered, direction: BuiPieDirection.north),
  ],
);
```
{{< /flutter-preview >}}

### Imperative BuiPieMenu.show

Click the button to summon a modal radial `BuiPieMenu` centered at the trigger.

{{< flutter-preview route="/menus/bui-pie-menu/imperative-show" height="270px" title="BuiPieMenu — Imperative BuiPieMenu.show" mode="click" >}}
```dart
BuiPieMenu.show(
  context: context,
  origin: centerGlobalOffset,
  title: 'Quick Mode',
  items: <BuiPieItem?>[
    BuiPieItem(label: 'Object', icon: BuiIcons.objectData, onSelected: onObject),
    BuiPieItem(label: 'Edit', icon: BuiIcons.meshCube, onSelected: onEdit),
    BuiPieItem(label: 'Sculpt', icon: BuiIcons.brushData, onSelected: onSculpt),
    BuiPieItem(label: 'Camera', icon: BuiIcons.cameraData, onSelected: onCamera),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `items` | `List<BuiPieItem?>` | **required** | Up to 8 radial `BuiPieItem` entries (`null` preserves empty slots). |
| `title` | `String?` | `null` | Optional center title label. |
| `activeSlot` | `int` | `-1` | Currently highlighted slot index (`0..7`), or `-1` when neutral. |
| `cursorOffset` | `Offset?` | `null` | Optional pointer vector from pie center for drawing the directional indicator. |
| `onSelectSlot` | `ValueChanged<int>?` | `null` | Called when a slice is clicked on an inline `BuiPieMenu`. |
