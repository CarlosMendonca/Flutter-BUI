---
title: BuiGrid
weight: 4
description: "BuiGrid ports uiLayout::grid_flow (bk_cls_grid in kit_widgets.c)."
---

`BuiGrid` ports `uiLayout::grid_flow` (`bk_cls_grid` in `kit_widgets.c`). It lays out children across `columns` even tracks and—when `align: true`—stitches corners across both axes (`topLeft`, `topRight`, `bottomLeft`, `bottomRight`, interior `0`) with integer-snapped column boundaries.

## Blender Interaction Parity

- Suppresses bottom emboss on all non-final rows when `align: true`.
- Ideal for 3×3 / 4×4 transform matrices, tool palettes, and icon grids.

## Variations

### Multi-Column Control Grid

Standard spaced 3-column grid of Blender operator buttons.

{{< flutter-preview route="/layout/bui-grid/standard" height="210px" title="BuiGrid — Multi-Column Control Grid" mode="auto" >}}
```dart
BuiGrid(
  columns: 3,
  children: <Widget>[
    BuiButton(text: 'Cube', icon: BuiIcons.meshCube, onPressed: () {}),
    BuiButton(text: 'Sphere', icon: BuiIcons.meshCube, onPressed: () {}),
    BuiButton(text: 'Cylinder', icon: BuiIcons.meshCube, onPressed: () {}),
  ],
);
```
{{< /flutter-preview >}}

### 2D Corner-Stitched Matrix

Use `align: true` to stitch a 3×3 matrix of scrubbable `BuiNumberField` cells with zero interior seams.

{{< flutter-preview route="/layout/bui-grid/stitched-matrix" height="220px" title="BuiGrid — 2D Corner-Stitched Matrix" mode="click" >}}
```dart
BuiGrid(
  columns: 3,
  align: true,
  children: <Widget>[
    for (var i = 0; i < 9; i++)
      BuiNumberField(
        value: matrix[i],
        precision: 2,
        onChanged: (double v) => setState(() => matrix[i] = v),
      ),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `children` | `List<Widget>` | `const <Widget>[]` | Row-major grid cells. |
| `columns` | `int` | `2` | Number of columns per row. |
| `align` | `bool` | `false` | Stitches cells across both axes with `0px` gaps and integer column snapping. |
| `evenColumns` | `bool` | `true` | Gives all columns equal horizontal width. |
| `rowSpacing` | `double?` | `null` (`metrics.spaceY`) | Vertical spacing between rows when `align` is `false`. |
| `columnSpacing` | `double?` | `null` (`metrics.spaceX`) | Horizontal spacing between columns when `align` is `false`. |
| `padding` | `EdgeInsetsGeometry?` | `null` | Optional inner padding around the grid. |
| `enabled` | `bool` | `true` | Disables all grid cells via `BuiDisabledScope` when `false`. |
