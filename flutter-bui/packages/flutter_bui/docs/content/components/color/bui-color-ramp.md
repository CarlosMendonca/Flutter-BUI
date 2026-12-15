---
title: BuiColorRamp
weight: 3
description: "BuiColorRamp ports BK_color_ramp and BK_ramp_evaluate (kit_color.c)."
---

`BuiColorRamp` ports `BK_color_ramp` and `BK_ramp_evaluate` (`kit_color.c`). Add, delete, drag, and recolor stops directly on the gradient bar, switch interpolation modes (`linear`, `ease`, `bSpline`, `constant`), and evaluate any `t` in `[0.0, 1.0]` programmatically with `BuiColorRamp.evaluate(t, stops, interpolation)`.

## Blender Interaction Parity

- Exact cubic B-spline and `3t² - 2t³` ease formulas matching Blender's shader `ColorRamp` node.
- Includes built-in stop position numeric editor and `BuiColorSwatch` editor for the active stop.

## Variations

### Multi-Stop Gradient Editor

Drag stop handles along the ramp, add/remove stops with `+` / `-`, and click the active swatch to recolor.

{{< flutter-preview route="/color/bui-color-ramp/linear-gradient" height="280px" title="BuiColorRamp — Multi-Stop Gradient Editor" mode="auto" >}}
```dart
BuiColorRamp(
  stops: stops,
  interpolation: interp,
  onChanged: (List<BuiColorStop> s) => setState(() => stops = s),
  onInterpolationChanged: (BuiRampInterpolation m) => setState(() => interp = m),
);
```
{{< /flutter-preview >}}

### Constant, Ease & B-Spline Modes

Start in `BuiRampInterpolation.constant` for toon-shading bands and switch interpolation modes live.

{{< flutter-preview route="/color/bui-color-ramp/interpolation-modes" height="280px" title="BuiColorRamp — Constant, Ease & B-Spline Modes" mode="click" >}}
```dart
BuiColorRamp(
  stops: const <BuiColorStop>[
    BuiColorStop.pos(0.0, Color(0xFF2B2D42)),
    BuiColorStop.pos(0.35, Color(0xFFEF233C)),
    BuiColorStop.pos(0.7, Color(0xFFFFB703)),
    BuiColorStop.pos(1.0, Color(0xFFF8F9FA)),
  ],
  interpolation: BuiRampInterpolation.constant,
  onChanged: onStops,
  onInterpolationChanged: onInterp,
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `stops` | `List<BuiColorStop>` | **required** | Ordered list of `BuiColorStop(position, color)` stops (`0.0..1.0`). |
| `onChanged` | `ValueChanged<List<BuiColorStop>>?` | `null` | Called whenever stops are added, removed, moved, or recolored. |
| `onStopsChanged` | `ValueChanged<List<BuiColorStop>>?` | `null` | Alias callback also invoked when stops change. |
| `interpolation` | `BuiRampInterpolation` | `BuiRampInterpolation.linear` | Interpolation curve (`linear`, `ease`, `bSpline`, or `constant`). |
| `onInterpolationChanged` | `ValueChanged<BuiRampInterpolation>?` | `null` | Called when the user switches interpolation mode in the toolbar. |
| `alpha` | `bool` | `true` | Enables alpha editing on stop colors and checkerboard preview. |
| `enabled` | `bool` | `true` | Disables stop editing when `false`. |
