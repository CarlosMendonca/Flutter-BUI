---
title: BuiCurveMapping
weight: 1
description: "BuiCurveMapping ports BK_curve_mapping (kit_color.c)."
---

`BuiCurveMapping` ports `BK_curve_mapping` (`kit_color.c`). Its static `BuiCurveMapping.evaluate(x, points)` implements an exact Fritsch–Carlson monotone cubic Hermite spline so curves never overshoot between monotone control points and clamp flat outside endpoints.

## Blender Interaction Parity

- Click anywhere on the curve canvas to insert a control point, drag to shape, press `X` or `Delete` to remove, and switch `C` / `R` / `G` / `B` channels.
- Works in multi-channel (`channelPoints` + `onChannelsChanged`) or single-channel (`points` + `onPointsChanged`) mode.

## Variations

### Multi-Channel C / R / G / B Curves

Switch between Combined (`C`), Red (`R`), Green (`G`), and Blue (`B`) color-grading splines.

{{< flutter-preview route="/curves-and-scopes/bui-curve-mapping/rgb-curves" height="300px" title="BuiCurveMapping — Multi-Channel C / R / G / B Curves" mode="auto" >}}
```dart
BuiCurveMapping(
  channelPoints: channels,
  heightUnits: 7.5,
  onChannelsChanged: (Map<int, List<Offset>> next) => setState(() => channels = next),
);
```
{{< /flutter-preview >}}

### Single-Channel Sculpt Falloff

Configure a single named channel for brush or procedural falloff curves.

{{< flutter-preview route="/curves-and-scopes/bui-curve-mapping/single-falloff" height="280px" title="BuiCurveMapping — Single-Channel Sculpt Falloff" mode="click" >}}
```dart
BuiCurveMapping(
  channels: const <String>['Falloff'],
  points: points,
  heightUnits: 7.0,
  onPointsChanged: (List<Offset> next) => setState(() => points = next),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `channels` | `List<String>` | `const <String>['C', 'R', 'G', 'B']` | Channel tab labels displayed along the top bar. |
| `channelPoints` | `Map<int, List<Offset>>?` | `null` | Per-channel normalized `[0..1]` control point lists. |
| `points` | `List<Offset>?` | `null` | Convenience point list for single-channel curves. |
| `onChannelsChanged` | `ValueChanged<Map<int, List<Offset>>>?` | `null` | Called whenever any channel's control points change. |
| `onPointsChanged` | `ValueChanged<List<Offset>>?` | `null` | Called with the active channel's updated control points. |
| `heightUnits` | `double` | `8.0` | Canvas height in Blender logical units (`heightUnits * metrics.unitDouble`). |
| `enabled` | `bool` | `true` | Disables curve editing when `false`. |
