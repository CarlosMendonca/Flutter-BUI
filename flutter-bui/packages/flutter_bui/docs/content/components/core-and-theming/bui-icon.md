---
title: BuiIcon
weight: 3
description: "BuiIcon renders vector glyphs from the bundled assets/icons/bui_icons.bin atlas (vector_graphics bytecode)."
---

`BuiIcon` renders vector glyphs from the bundled `assets/icons/bui_icons.bin` atlas (`vector_graphics` bytecode). It accepts either a compile-time `BuiIconData` constant (`BuiIcons.meshCube`) or an upstream Blender string identifier (`'MESH_CUBE'`).

## Blender Interaction Parity

- Supports all 787 icons extracted from upstream `kit_icons_svg.c`.
- Automatically sizes to `metrics.iconSize` (`14px * scale`) when `size` is omitted.
- Applies `BuiScope.themeOf(context).text` tint by default so icons stay crisp across Dark, Light, and High Contrast themes.

## Variations

### Typed & String Icon Lookup

Mix typed `BuiIcons.*` constants and uppercase Blender icon names interchangeably.

{{< flutter-preview route="/core-and-theming/bui-icon/catalog" height="290px" title="BuiIcon — Typed & String Icon Lookup" mode="auto" >}}
```dart
BuiRow(
  children: const <Widget>[
    BuiIcon(BuiIcons.meshCube, size: 20),
    BuiIcon(BuiIcons.sceneData, size: 20),
    BuiIcon('RENDER_STILL', size: 20),
  ],
);
```
{{< /flutter-preview >}}

### Sizing, Tint & Opacity

Scale vector glyphs cleanly to any size with custom colors and opacity.

{{< flutter-preview route="/core-and-theming/bui-icon/sizing-and-tint" height="260px" title="BuiIcon — Sizing, Tint & Opacity" mode="click" >}}
```dart
BuiIcon(
  BuiIcons.lightSun,
  size: 28,
  color: const Color(0xFFF2C94C),
  opacity: 0.9,
  semanticLabel: 'Sun Light',
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `icon` | `Object?` | **required** (positional) | A `BuiIconData` constant (`BuiIcons.meshCube`) or Blender string name (`'MESH_CUBE'`). |
| `size` | `double?` | `null` (`metrics.iconSize`) | Logical width and height of the square glyph. |
| `color` | `Color?` | `null` (`theme.text`) | Optional override color tinting the vector icon. |
| `opacity` | `double` | `1.0` | Multiplier applied to the icon's alpha channel (`0.0..1.0`). |
| `semanticLabel` | `String?` | `null` | Optional accessibility label announced to screen readers. |
