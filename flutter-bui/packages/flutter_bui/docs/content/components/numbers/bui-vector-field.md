---
title: BuiVectorField
weight: 3
description: "BuiVectorField composes 2–4 stitched BuiNumberField or BuiNumberSlider controls (X, Y, Z, W) with Alt-linked scrubbing and vector clipboard shortcuts."
---

`BuiVectorField` composes 2, 3, or 4 stitched `BuiNumberField` or `BuiNumberSlider` controls (`X`, `Y`, `Z`, `W` or custom `axes`) with Blender's **`Alt`-linked editing** (hold `Alt` while scrubbing or typing to update every component simultaneously) and **`Ctrl+Alt+C` / `Ctrl+Alt+V`** full-tuple clipboard operations.

## Blender Interaction Parity

- Vertical drag-sweeping across stacked axes edits all swept components in a single pointer drag.
- Supports vertical stacked blocks (`vertical: true`) or horizontal joined strips (`vertical: false`).

## Variations

### Vertical Stitched XYZ

Classic Blender Transform Location stack—hold `Alt` to drag all three axes together.

{{< flutter-preview route="/numbers/bui-vector-field/vertical-xyz" height="230px" title="BuiVectorField — Vertical Stitched XYZ" mode="auto" >}}
```dart
BuiVectorField(
  label: 'Location',
  values: location,
  suffix: ' m',
  defaultValues: const <double>[0.0, 0.0, 0.0],
  onChanged: (List<double> next) => setState(() => location = next),
);
```
{{< /flutter-preview >}}

### Horizontal Sliders

Switch to `vertical: false` and `slider: true` for compact horizontal factor vectors.

{{< flutter-preview route="/numbers/bui-vector-field/horizontal-sliders" height="190px" title="BuiVectorField — Horizontal Sliders" mode="click" >}}
```dart
BuiVectorField(
  label: 'Scale',
  values: scale,
  vertical: false,
  slider: true,
  min: 0.0,
  max: 4.0,
  onChanged: (List<double> next) => setState(() => scale = next),
);
```
{{< /flutter-preview >}}

### 4D Quaternion / Custom Axes

Customize component labels with `axes: 'WXYZ'` for 4-component rotation quaternions.

{{< flutter-preview route="/numbers/bui-vector-field/rgba-4d" height="240px" title="BuiVectorField — 4D Quaternion / Custom Axes" mode="click" >}}
```dart
BuiVectorField(
  label: 'Rotation Quaternion',
  axes: 'WXYZ',
  values: quat,
  min: -1.0,
  max: 1.0,
  slider: true,
  onChanged: (List<double> next) => setState(() => quat = next),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Optional heading label above the vector components. |
| `values` | `List<double>` | **required** | Ordered numeric vector components (length determines axis count). |
| `onChanged` | `ValueChanged<List<double>>?` | `null` | Called with a new list whenever any component changes. |
| `axes` | `String` | `'XYZW'` | Per-axis single-character labels sliced up to `values.length`. |
| `vertical` | `bool` | `true` | Stacks axes vertically when `true`, or horizontally when `false`. |
| `slider` | `bool` | `false` | Renders `BuiNumberSlider` cells instead of `BuiNumberField` cells when `true`. |
| `min` | `double` | `-double.infinity` | Hard minimum applied to all components. |
| `max` | `double` | `double.infinity` | Hard maximum applied to all components. |
| `softMin` | `double?` | `null` | Optional soft scrubbing lower bound. |
| `softMax` | `double?` | `null` | Optional soft scrubbing upper bound. |
| `step` | `double` | `1.0` | Step increment for arrows and wheel nudging. |
| `precision` | `int` | `3` | Decimal places displayed per axis. |
| `isInt` | `bool` | `false` | Formats all axes as integers. |
| `suffix` | `String` | `''` | Unit suffix displayed on each component. |
| `defaultValues` | `List<double>?` | `null` | Per-axis reset targets restored on `Backspace`. |
| `enabled` | `bool` | `true` | Disables all component fields when `false`. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
