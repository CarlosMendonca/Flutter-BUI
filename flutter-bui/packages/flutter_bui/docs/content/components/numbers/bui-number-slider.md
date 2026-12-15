---
title: BuiNumberSlider
weight: 2
description: "BuiNumberSlider ports Blender's theme.numslider control with proportional fill bar, Shift precision scrubbing, inline math evaluation, and cursor warp."
---

`BuiNumberSlider` ports Blender's `theme.numslider` control with `USE_CONT_MOUSE_CORRECT` release cursor warping, proportional fill bar visualization, `Shift` `0.05x` precision scaling, `Ctrl` snapping, and inline `BuiExprEvaluator` math editing.

## Blender Interaction Parity

- The fill bar spans `[softMin ?? min, softMax ?? max]`, allowing typed values beyond the soft bar up to hard `[min, max]`.
- Supports hover `Ctrl+C`/`V`, `Backspace` reset to `defaultValue`, and full `BuiUndoStack` coalescing.

## Variations

### Factor Fill Sliders

Standard `0.0..1.0` PBR shader factor sliders with `Shift` fine scrubbing.

{{< flutter-preview route="/numbers/bui-number-slider/basic" height="220px" title="BuiNumberSlider — Factor Fill Sliders" mode="auto" >}}
```dart
BuiColumn(
  children: <Widget>[
    BuiNumberSlider(label: 'Metallic', value: metallic, defaultValue: 0.0, onChanged: onMetallic),
    BuiNumberSlider(label: 'Roughness', value: roughness, defaultValue: 0.5, onChanged: onRoughness),
    BuiNumberSlider(label: 'Coat Weight', value: coat, defaultValue: 0.0, onChanged: onCoat),
  ],
);
```
{{< /flutter-preview >}}

### Soft & Hard Limits

Map the slider track to `softMin: 1.0..softMax: 2.5` while permitting typed IOR values up to `10.0`.

{{< flutter-preview route="/numbers/bui-number-slider/soft-hard-bounds" height="200px" title="BuiNumberSlider — Soft & Hard Limits" mode="click" >}}
```dart
BuiNumberSlider(
  label: 'IOR',
  value: ior,
  min: 1.0,
  max: 10.0,
  softMin: 1.0,
  softMax: 2.5,
  defaultValue: 1.45,
  onChanged: (double v) => setState(() => ior = v),
);
```
{{< /flutter-preview >}}

### Integer & Percentage

Combine `isInt: true` and `suffix: '%'` for resolution scale and compression controls.

{{< flutter-preview route="/numbers/bui-number-slider/integer-percent" height="210px" title="BuiNumberSlider — Integer & Percentage" mode="click" >}}
```dart
BuiNumberSlider(
  label: 'Resolution Scale',
  value: scalePct,
  min: 10,
  max: 200,
  softMax: 100,
  isInt: true,
  suffix: '%',
  defaultValue: 100,
  onChanged: (double v) => setState(() => scalePct = v),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Label rendered on the left side of the fill track. |
| `value` | `double` | **required** | Current slider value. |
| `onChanged` | `ValueChanged<double>?` | `null` | Invoked continuously while dragging or when committing a typed value. |
| `min` | `double` | `0.0` | Hard minimum value. |
| `max` | `double` | `1.0` | Hard maximum value. |
| `softMin` | `double?` | `null` | Optional visual fill and drag lower bound. |
| `softMax` | `double?` | `null` | Optional visual fill and drag upper bound. |
| `step` | `double` | `1.0` | Step size used for keyboard nudges and `Ctrl` snapping. |
| `precision` | `int` | `3` | Decimal places displayed when `isInt` is `false`. |
| `isInt` | `bool` | `false` | Formats and rounds values as integers. |
| `suffix` | `String` | `''` | Unit suffix appended to the displayed value. |
| `defaultValue` | `double?` | `null` | Reset target for hover `Backspace` / context menu Reset. |
| `enabled` | `bool` | `true` | Disables interaction when `false`. |
| `tooltip` | `String?` | `null` | Delayed hover tooltip. |
| `onAltLinkedDelta` | `ValueChanged<double>?` | `null` | Receives delta adjustments when `Alt` is held. |
