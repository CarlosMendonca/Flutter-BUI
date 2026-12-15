---
title: BuiDropdown
weight: 1
description: "BuiDropdown ports Blender's theme.menu + floating theme.menuBack popup selector."
---

`BuiDropdown` ports Blender's `theme.menu` + floating `theme.menuBack` popup selector. It supports both single-gesture **press-drag-release** and **click-open** picking, instant `BuiStringSearch` fuzzy type-to-search (boosted by `BuiRecentSearchCache`), keyboard arrows, and hover `Ctrl+Wheel` cycling.

## Blender Interaction Parity

- Pass `iconOnly: true` with `icons` for compact editor-header icon pickers.
- Automatically records selection changes into `BuiUndoStack` and resets to `defaultValue` on hover `Backspace`.

## Variations

### Type-to-Search Dropdown

Open the View Transform menu and start typing (`agx`, `film`) to fuzzy-filter items, or scroll with `Ctrl+Wheel`.

{{< flutter-preview route="/choices/bui-dropdown/basic" height="220px" title="BuiDropdown — Type-to-Search Dropdown" mode="auto" >}}
```dart
BuiDropdown(
  label: 'View Transform',
  items: const <String>['AgX', 'Filmic', 'Standard', 'Raw'],
  value: mode,
  defaultValue: 0,
  onChanged: (int idx) => setState(() => mode = idx),
);
```
{{< /flutter-preview >}}

### Icon-Annotated Dropdown

Attach a parallel `icons` list to show icons on both the closed button and popup menu items.

{{< flutter-preview route="/choices/bui-dropdown/with-icons" height="220px" title="BuiDropdown — Icon-Annotated Dropdown" mode="click" >}}
```dart
BuiDropdown(
  label: 'Viewport Shading',
  items: const <String>['Wireframe', 'Solid', 'Material Preview', 'Rendered'],
  icons: const <Object>[BuiIcons.shadingWire, BuiIcons.shadingSolid, BuiIcons.shadingTexture, BuiIcons.shadingRendered],
  value: shading,
  onChanged: (int idx) => setState(() => shading = idx),
);
```
{{< /flutter-preview >}}

### Compact Icon-Only Header Picker

Set `iconOnly: true` to display only the active icon + chevron inside a `BuiAreaHeader`.

{{< flutter-preview route="/choices/bui-dropdown/icon-only" height="210px" title="BuiDropdown — Compact Icon-Only Header Picker" mode="click" >}}
```dart
BuiDropdown(
  items: const <String>['3D Viewport', 'Shader Editor', 'Outliner'],
  icons: const <Object>[BuiIcons.view3d, BuiIcons.nodeMaterial, BuiIcons.outlinerCollection],
  iconOnly: true,
  value: selected,
  onChanged: (int idx) => setState(() => selected = idx),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Optional label displayed before the selector. |
| `items` | `List<String>` | **required** | Ordered list of selectable option labels. |
| `value` | `int` | **required** | Zero-based index of the active option in `items`. |
| `onChanged` | `ValueChanged<int>?` | `null` | Called with the newly picked index. |
| `icons` | `List<Object?>?` | `null` | Optional per-item icons (`BuiIconData` or Blender string names). |
| `iconOnly` | `bool` | `false` | Renders only the active icon and dropdown chevron on the trigger button. |
| `defaultValue` | `int?` | `null` | Reset target restored on hover `Backspace`. |
| `enabled` | `bool` | `true` | Disables opening and cycling when `false`. |
| `tooltip` | `String?` | `null` | Delayed hover tooltip. |
