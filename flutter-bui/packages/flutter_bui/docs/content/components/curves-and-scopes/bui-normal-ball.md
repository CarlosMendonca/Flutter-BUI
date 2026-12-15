---
title: BuiNormalBall
weight: 2
description: "BuiNormalBall ports Blender's UNITVEC direction sphere (BK_normal_ball)."
---

`BuiNormalBall` ports Blender's `UNITVEC` direction sphere (`BK_normal_ball`). Drag across the shaded hemisphere to aim a normalized `(nx, ny, nz)` 3D vector smoothly (`Shift` applies `0.15x` precision), or double-click / press `Backspace` to reset to `(0.0, 0.0, 1.0)`.

## Blender Interaction Parity

- Outputs a guaranteed unit-length Dart record `(double, double, double)`.
- Integrates directly with `BuiUndoStack` for undoable lighting and normal vector adjustments.

## Variations

### Interactive Blinn-Phong Normal Ball

Drag the sphere to aim the sun vector live, hold `Shift` for fine precision, or double-click to reset.

{{< flutter-preview route="/curves-and-scopes/bui-normal-ball/unit-normal" height="240px" title="BuiNormalBall — Interactive Blinn-Phong Normal Ball" mode="auto" >}}
```dart
BuiNormalBall(
  label: 'Sun Direction',
  normal: normal, // (double, double, double)
  sizeUnits: 5.5,
  onChanged: ((double, double, double) next) => setState(() => normal = next),
);
```
{{< /flutter-preview >}}

### Dual Key / Rim Light Directions

Place two compact `BuiNormalBall` spheres side by side for multi-light studio rigs.

{{< flutter-preview route="/curves-and-scopes/bui-normal-ball/compact-pair" height="220px" title="BuiNormalBall — Dual Key / Rim Light Directions" mode="click" >}}
```dart
Row(
  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  children: <Widget>[
    BuiNormalBall(label: 'Key Light', normal: keyLight, sizeUnits: 4.5, onChanged: onKey),
    BuiNormalBall(label: 'Rim Light', normal: rimLight, sizeUnits: 4.5, onChanged: onRim),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Optional caption rendered below the sphere. |
| `normal` | `(double, double, double)` | **required** | 3D unit direction record `(nx, ny, nz)`. |
| `onChanged` | `ValueChanged<(double, double, double)>?` | `null` | Called continuously as the user aims the vector. |
| `sizeUnits` | `double` | `4.0` | Sphere diameter in Blender units (`sizeUnits * metrics.unitDouble`). |
| `enabled` | `bool` | `true` | Disables dragging when `false`. |
