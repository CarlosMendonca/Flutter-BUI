---
title: BuiGridView
weight: 3
description: "BuiGridView ports bk_cls_gridview (kit_views.c)."
---

`BuiGridView` ports `bk_cls_gridview` (`kit_views.c`). It lays out responsive square preview tiles inside a recessed `theme.box` with View2D proximity scrolling, 2D `Left`/`Right`/`Up`/`Down`/`Home`/`End` keyboard navigation, and double-click / `Enter` activation.

## Blender Interaction Parity

- Each `BuiGridItem` can preview an `ImageProvider`, an RGBA `previewColor` (with alpha checkerboard), or a large vector `icon`.
- Renders truncated centered titles and optional secondary `subtitle` metadata.

## Variations

### Asset Browser Icon Grid

Click tiles to select or double-click / press `Enter` to activate an asset.

{{< flutter-preview route="/views/bui-grid-view/asset-browser" height="280px" title="BuiGridView — Asset Browser Icon Grid" mode="auto" >}}
```dart
BuiGridView(
  items: const <BuiGridItem>[
    BuiGridItem(label: 'Cube Rig', icon: BuiIcons.meshCube, subtitle: '2.4k tris'),
    BuiGridItem(label: 'Studio Cam', icon: BuiIcons.cameraData, subtitle: '50 mm'),
    BuiGridItem(label: 'Key Sun', icon: BuiIcons.lightSun, subtitle: '5500 K'),
  ],
  selectedIndex: selected,
  rows: 2.3,
  tileUnits: 4.5,
  onSelected: (int idx) => setState(() => selected = idx),
  onActivate: (int idx) => openAsset(idx),
);
```
{{< /flutter-preview >}}

### Material Swatch Preview Grid

Use `BuiGridItem(previewColor: ...)` to display opaque and translucent color palettes.

{{< flutter-preview route="/views/bui-grid-view/color-swatches" height="260px" title="BuiGridView — Material Swatch Preview Grid" mode="click" >}}
```dart
BuiGridView(
  items: const <BuiGridItem>[
    BuiGridItem(label: 'Blender Blue', previewColor: Color(0xFF4772B3)),
    BuiGridItem(label: 'Frosted Glass', previewColor: Color(0x8864D2FF)),
  ],
  selectedIndex: selected,
  onSelected: (int idx) => setState(() => selected = idx),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `items` | `List<BuiGridItem>` | **required** | List of `BuiGridItem(label, icon, previewColor, image, subtitle, data)` tiles. |
| `selectedIndex` | `int` | `-1` | Index of the selected tile (`-1` for none). |
| `onSelected` | `ValueChanged<int>?` | `null` | Called when a tile is clicked or navigated to via arrow keys. |
| `onActivate` | `ValueChanged<int>?` | `null` | Called on double-click or `Enter` activation. |
| `tileUnits` | `double` | `4.2` | Tile edge size in Blender logical units. |
| `rows` | `double` | `3.0` | Visible viewport height in tile rows. |
| `enabled` | `bool` | `true` | Disables interaction when `false`. |
| `semanticLabel` | `String?` | `null` | Screen-reader region label. |
