---
title: BuiColorSwatch
weight: 1
description: "BuiColorSwatch ports BK_color_button (kit_color.c)."
---

`BuiColorSwatch` ports `BK_color_button` (`kit_color.c`). When `alpha: true` and `color.a < 1.0`, it paints Blender's split preview (left half opaque RGB, right half alpha composited over a checkerboard). Clicking opens a floating `BuiColorPicker` popover.

## Blender Interaction Parity

- Supports hover-first `Ctrl+C` (copies hex/RGBA), `Ctrl+V` (parses hex or float tuples), and `Backspace` reset to `defaultColor`.
- Includes `BuiColorSwatch.rgba` convenience factory for `[r, g, b]` / `[r, g, b, a]` normalized float lists.

## Variations

### Split Alpha Swatches & Popover

Click either swatch to open the floating `BuiColorPicker` popover; hover and press `Ctrl+C` / `Ctrl+V` to copy between swatches.

{{< flutter-preview route="/color/bui-color-swatch/basic-and-alpha" height="260px" title="BuiColorSwatch — Split Alpha Swatches & Popover" mode="auto" >}}
```dart
BuiColumn(
  children: <Widget>[
    BuiColorSwatch(label: 'Base Color', color: base, alpha: false, onChanged: onBase),
    BuiColorSwatch(label: 'Glass Tint', color: glass, alpha: true, onChanged: onGlass),
  ],
);
```
{{< /flutter-preview >}}

### Float RGBA Factory & Reset Default

Bind directly to shader-friendly `List<double>` RGBA floats with `BuiColorSwatch.rgba`.

{{< flutter-preview route="/color/bui-color-swatch/rgba-factory" height="220px" title="BuiColorSwatch — Float RGBA Factory & Reset Default" mode="click" >}}
```dart
BuiColorSwatch.rgba(
  label: 'Emission (Float RGBA)',
  rgba: rgba,
  defaultRgba: const <double>[1.0, 1.0, 1.0, 1.0],
  onRgbaChanged: (List<double> next) => setState(() => rgba = next),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Optional label displayed alongside the color swatch. |
| `color` | `Color` | **required** | Current Flutter `Color` value (`rgba` in `BuiColorSwatch.rgba`). |
| `onChanged` | `ValueChanged<Color>?` | `null` | Called as the user picks or pastes a new color. |
| `alpha` | `bool` | `true` | Enables split alpha checkerboard preview and alpha slider inside the popover. |
| `pickerMode` | `BuiColorPickerMode` | `BuiColorPickerMode.circle` | Color picker geometry used inside the popover (`circle` or `square`). |
| `enabled` | `bool` | `true` | Disables opening the picker when `false`. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
| `defaultColor` | `Color` | `const Color(0xFFFFFFFF)` | Reset target restored on hover `Backspace`. |
