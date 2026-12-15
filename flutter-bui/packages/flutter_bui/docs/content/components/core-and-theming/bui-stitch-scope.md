---
title: BuiStitchScope
weight: 4
description: "BuiStitchScope implements Blender's 4-corner button stitching and ST_ALIGN_DOWN bottom emboss suppression."
---

`BuiStitchScope` implements Blender's 4-corner button stitching and `ST_ALIGN_DOWN` bottom emboss suppression. `BuiRow(align: true)`, `BuiColumn(align: true)`, and `BuiGrid(align: true)` inject it automatically, and you can also wrap custom layouts directly with `BuiStitchScope`.

## Blender Interaction Parity

- Uses `BuiCorners` bitmasks (`all`, `none`, `left`, `right`, `top`, `bottom`, `topLeft`, `topRight`, `bottomLeft`, `bottomRight`).
- Setting `suppressBottomEmboss: true` removes the 1px drop highlight between vertically stacked aligned widgets so seams stay razor sharp.

## Variations

### Horizontal Corner Stitching

Join arbitrary controls into a seamless horizontal capsule using `BuiCorners.left`, `.none`, and `.right`.

{{< flutter-preview route="/core-and-theming/bui-stitch-scope/horizontal" height="200px" title="BuiStitchScope — Horizontal Corner Stitching" mode="auto" >}}
```dart
Row(
  children: <Widget>[
    Expanded(
      child: BuiStitchScope(
        corners: BuiCorners.left,
        child: BuiButton(text: 'Left Cap', onPressed: () {}),
      ),
    ),
    Expanded(
      child: BuiStitchScope(
        corners: BuiCorners.none,
        child: BuiButton(text: 'Middle', onPressed: () {}),
      ),
    ),
    Expanded(
      child: BuiStitchScope(
        corners: BuiCorners.right,
        child: BuiButton(text: 'Right Cap', onPressed: () {}),
      ),
    ),
  ],
);
```
{{< /flutter-preview >}}

### Vertical Emboss Suppression

Stack number fields seamlessly with `suppressBottomEmboss: true` on non-final rows.

{{< flutter-preview route="/core-and-theming/bui-stitch-scope/vertical" height="220px" title="BuiStitchScope — Vertical Emboss Suppression" mode="click" >}}
```dart
Column(
  mainAxisSize: MainAxisSize.min,
  children: <Widget>[
    BuiStitchScope(
      corners: BuiCorners.top,
      suppressBottomEmboss: true,
      child: BuiNumberField(label: 'X', value: x, onChanged: onX),
    ),
    BuiStitchScope(
      corners: BuiCorners.bottom,
      child: BuiNumberField(label: 'Y', value: y, onChanged: onY),
    ),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `corners` | `int` | **required** | `BuiCorners` bitmask specifying which of the four corners are rounded. |
| `suppressBottomEmboss` | `bool` | `false` | Suppresses the bottom 1px emboss rim when stacked above another aligned control. |
| `child` | `Widget` | **required** | Control or subtree receiving the stitching mask. |
