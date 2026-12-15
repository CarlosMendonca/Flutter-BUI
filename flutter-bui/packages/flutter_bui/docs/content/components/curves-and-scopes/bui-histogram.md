---
title: BuiHistogram
weight: 3
description: "BuiHistogram ports BK_histogram (kit_color.c)."
---

`BuiHistogram` ports `BK_histogram` (`kit_color.c`). Pass normalized `[0.0..1.0]` `bins` with `channels: 1` for a crisp white luma trace or `channels: 3` (interleaved `[r0, g0, b0, ...]`) for additive `BlendMode.plus` RGB overlap over Blender's `4×4` scope grid.

## Blender Interaction Parity

- Draws both a `0.35` alpha area fill and a `0.90` alpha anti-aliased polyline for maximum legibility.
- Zero allocation overhead for live exposure sliders and real-time color grading.

## Variations

### Single-Channel Luma Scope

Scrub the exposure slider to watch the luma distribution shift smoothly in real time.

{{< flutter-preview route="/curves-and-scopes/bui-histogram/luma-scope" height="240px" title="BuiHistogram — Single-Channel Luma Scope" mode="auto" >}}
```dart
BuiHistogram(
  bins: lumaBins, // normalized 0.0..1.0
  channels: 1,
  heightUnits: 6.0,
);
```
{{< /flutter-preview >}}

### Additive RGB Parade Scope

Pass interleaved `[r, g, b, ...]` values with `channels: 3` for additive RGB blending.

{{< flutter-preview route="/curves-and-scopes/bui-histogram/rgb-additive" height="220px" title="BuiHistogram — Additive RGB Parade Scope" mode="click" >}}
```dart
BuiHistogram(
  bins: interleavedRgbBins, // length = 3 * binCount
  channels: 3,
  heightUnits: 6.5,
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `bins` | `List<double>` | **required** | Normalized `[0.0..1.0]` bin heights (interleaved RGB triples when `channels == 3`). |
| `channels` | `int` | `1` | `1` for monochrome luma, or `3` for additive RGB. |
| `heightUnits` | `double` | `5.0` | Scope height in Blender logical units. |
