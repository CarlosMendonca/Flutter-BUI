---
title: BuiColorPicker
weight: 2
description: "BuiColorPicker ports kit_color.c for standalone embedding or popover hosting."
---

`BuiColorPicker` ports `kit_color.c` for standalone embedding or popover hosting. It combines a smooth 2D HSV wheel + luminance bar (or a 2D Saturation/Value square + horizontal Hue strip), segmented `RGB` / `HSV` / `HSL` scrubbable channel sliders, a direct hex input field, and `BuiScope`'s in-window `RepaintBoundary` Eyedropper sampler.

## Blender Interaction Parity

- Supports `Shift` precision dragging on both the 2D HSV wheel and channel sliders.
- Integrates directly with `BuiUndoStack` so every color drag coalesces into a single undo entry.

## Variations

### HSV Circle Wheel & Alpha

Full Blender circular HSV wheel, luminance slider, `RGB`/`HSV`/`HSL` tabs, hex field, alpha slider, and Eyedropper.

{{< flutter-preview route="/color/bui-color-picker/circle-mode" height="420px" title="BuiColorPicker — HSV Circle Wheel & Alpha" mode="auto" >}}
```dart
BuiColorPicker(
  color: color,
  mode: BuiColorPickerMode.circle,
  alpha: true,
  onChanged: (Color c) => setState(() => color = c),
);
```
{{< /flutter-preview >}}

### Square SV + Hue Picker

Set `mode: BuiColorPickerMode.square` for a 2D Saturation/Value square paired with a horizontal rainbow Hue strip alongside the `RGB`/`HSV`/`HSL` sliders, hex input, alpha bar, and Eyedropper.

{{< flutter-preview route="/color/bui-color-picker/square-mode" height="420px" title="BuiColorPicker — Square SV + Hue Picker" mode="click" >}}
```dart
BuiColorPicker(
  color: color,
  mode: BuiColorPickerMode.square,
  alpha: true,
  onChanged: (Color c) => setState(() => color = c),
);
```
{{< /flutter-preview >}}

### Opaque RGB / HSV / HSL Picker

Set `alpha: false` for opaque surface materials without an alpha slider.

{{< flutter-preview route="/color/bui-color-picker/opaque-mode" height="390px" title="BuiColorPicker — Opaque RGB / HSV / HSL Picker" mode="click" >}}
```dart
BuiColorPicker(
  color: color,
  mode: BuiColorPickerMode.circle,
  alpha: false,
  onChanged: (Color c) => setState(() => color = c),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `color` | `Color` | **required** | Current color value. |
| `onChanged` | `ValueChanged<Color>?` | `null` | Called as the wheel, sliders, hex field, or eyedropper updates the color. |
| `alpha` | `bool` | `true` | Displays the alpha channel slider and 8-digit hex support when `true`. |
| `mode` | `BuiColorPickerMode` | `BuiColorPickerMode.circle` | 2D picker layout (`BuiColorPickerMode.circle` or `.square`). |
| `enabled` | `bool` | `true` | Disables all picker controls when `false`. |
