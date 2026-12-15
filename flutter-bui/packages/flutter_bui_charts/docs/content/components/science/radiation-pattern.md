---
title: "Radiation Pattern"
weight: 69
description: "How strongly an antenna sends or hears in each direction, drawn as a polar plot in decibels."
---

**Derived Chart · #69** · Family: [Science Charts](../) · Widget: `BuiRadiationPattern` · **10 runnable examples**

How strongly an antenna sends or hears in each direction, drawn as a polar plot in decibels.

{{< flutter-stage id="chart-stage" route="/chart/radiation-pattern?variant=0" height="460px" title="Radiation Pattern" subtitle="Dipole and array" >}}

## Overview

An antenna is not a lamp. A lamp sends light roughly everywhere and you are happy with that. A good antenna sends its energy where you want it and as little as possible elsewhere, and the picture that says how well it manages is the [radiation pattern](https://en.wikipedia.org/wiki/Radiation_pattern): stand at the antenna, face every direction in turn, and mark how much signal there is.

The shape is the product. A broad round blob is an omnidirectional antenna, good for a phone, useless for a link to a hilltop. A narrow main lobe with a ring of small side lobes is a dish. A lobe that points forward with almost nothing behind it is a directional antenna you can aim. Each of these shows up instantly in polar form, and almost none of it shows up in a table of numbers.

The plot is almost always in [decibels](https://en.wikipedia.org/wiki/Decibel), because the range is vast: the main lobe may be ten billion times stronger than the sidelobes, and on a linear scale they would not exist. The chart puts your gain figures on a decibel scale with the strongest direction at the rim and the floor at the centre, so every lobe, down to the ones you wish were not there, gets a place on the page.

Spokes every 30°, rings labelled in dB. A pattern that covers the full circle is closed and filled. Hover to read every pattern's gain at the nearest angle.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Dipole and array" subtitle="Gain in dB against angle; the array's narrow main lobe and side lobes show clearly." route="/chart/radiation-pattern?variant=0" open="true" >}}
Gain in dB against angle; the array's narrow main lobe and side lobes show clearly.

```dart
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="20 dB range" subtitle="A shallower range and filled patterns for near-omnidirectional antennas." route="/chart/radiation-pattern?variant=1" >}}
A shallower range and filled patterns for near-omnidirectional antennas.

```dart
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -20.0,
  levels: 4,
  fillOpacity: 0.25,
  series: [
    BuiTrendSeriesSpec(name: 'Omni', y: (l) => l.omni),
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Dipole" subtitle="A single figure-eight pattern from −30 to 0 dB." route="/chart/radiation-pattern?variant=2" >}}
A single figure-eight pattern from −30 to 0 dB.

```dart
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  max: 0.0,
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole, color: Color(0xFFD20F39)),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Array" subtitle="The four-element array over 40 dB with four rings." route="/chart/radiation-pattern?variant=3" >}}
The four-element array over 40 dB with four rings.

```dart
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -40.0,
  levels: 4,
  series: [
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array, color: Color(0xFF8839EF)),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Filled lobes" subtitle="fill_opacity 0.4 shades each pattern." route="/chart/radiation-pattern?variant=4" >}}
fill_opacity 0.4 shades each pattern.

```dart
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  fillOpacity: 0.4,
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Thick lines" subtitle="line_width 3 for a dipole against an omnidirectional reference." route="/chart/radiation-pattern?variant=5" >}}
line_width 3 for a dipole against an omnidirectional reference.

```dart
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  lineWidth: 3.0,
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: 'Omni', y: (l) => l.omni),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Twelve rings" subtitle="A 60 dB range with a fine grid." route="/chart/radiation-pattern?variant=6" >}}
A 60 dB range with a fine grid.

```dart
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -60.0,
  levels: 12,
  series: [
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Legend on the right" subtitle="Pattern names in a side legend." route="/chart/radiation-pattern?variant=7" >}}
Pattern names in a side legend.

```dart
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="No legend" subtitle="Legend hidden." route="/chart/radiation-pattern?variant=8" >}}
Legend hidden.

```dart
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  legend: const BuiLegendConfig.hidden(),
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="No tooltip" subtitle="Tooltip hidden." route="/chart/radiation-pattern?variant=9" >}}
Tooltip hidden.

```dart
BuiRadiationPattern<Lobe>(
  data: BuiDataset.list(lobes),
  angle: (l) => l.angle,
  min: -30.0,
  tooltip: const BuiTooltipConfig.hidden(),
  series: [
    BuiTrendSeriesSpec(name: 'Dipole', y: (l) => l.dipole),
    BuiTrendSeriesSpec(name: '4-element array', y: (l) => l.array),
  ],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiRadiationPattern`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `angle` | `double Function(T row)` | *required* | Callback or accessor for angle. |
| `series` | `List<BuiTrendSeriesSpec<T>>` | *required* | Series definitions configuring accessors, colors, and styling. |
| `min` | `double?` | `null` | Lower bound override for the value domain. |
| `max` | `double?` | `null` | Upper bound override for the value domain. |
| `levels` | `int` | `4` | Configures levels. |
| `fillOpacity` | `double` | `0.1` | Opacity applied to filled areas, bubbles, or shaded marks (`0.0` to `1.0`). |
| `lineWidth` | `double` | `2.0` | Stroke width in logical pixels for series lines and outlines. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Radiation Pattern chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You are comparing an antenna design against its specification: main lobe direction, beamwidth, sidelobe level, front-to-back ratio.
- You have two cuts of the same antenna, such as the E-plane and the H-plane, and want them drawn on the same axes.
- You are reviewing measurements from an anechoic chamber, or a simulation, and want to see where the unwanted lobes are.
- You want a picture that an RF engineer will read without a caption.

### When to Avoid

- You want the full three-dimensional pattern. A polar chart is one slice. You can draw several, but not a sphere.
- Your data are linear power or voltage. Convert to dB first, because the radial scale is linear in dB and will crush the small lobes.
- You want to compare values exactly. Rings are labelled in steps. A table or a plain [XY Chart](../../core/xy-chart/) of gain against angle is better for reading numbers.
- You are plotting something that is not directional. Categories arranged round a circle belong in a [Spider](../../flow/spider/) or a [Nightingale Rose](../../flow/nightingale-rose/), not a pattern.

## Reading & Practical Tips

- Find the main lobe: the longest petal, pointing in the direction of peak gain. Check that it points where you intended.
- Measure its width at the ring 3 dB below the peak. That is the half-power beamwidth.
- Look at the smaller petals. The tallest side lobe sets your sidelobe level, and the lobe opposite the main one is the back lobe, the front-to-back ratio being the gap between them.
- Hover to read the gain of every pattern at the nearest sample angle. Hover snaps to samples, so a coarse measurement will snap coarsely.
- **Angle convention.** Angles are in degrees, clockwise from the top. A pattern stored counter-clockwise from the right will look rotated and mirrored. Convert it before plotting.
- **Linear data in dB clothing.** If the values are linear power, the whole lobe looks like a thin spike and the sidelobes vanish. Convert with $10\log_{10}$ first.
- **Min and max chosen badly.** The defaults assume a peak near 0 dB and a 40 dB floor. A broad pattern of 8 dBi gain with a floor of minus 32 dBi has no detail near the rim. Set `min` and `max` explicitly.
- **Comparing plots with different scales.** Two patterns drawn with different floors look equally sharp but are not. Fix `min` and `max` for every plot in a comparison.

## Related Charts

- [Spider](../../flow/spider/): When the axes are categories and not angles in space, and you want a radar-style comparison.
- [Nightingale Rose](../../flow/nightingale-rose/): When you want polar bars for quantities that repeat around a circle, like months or compass directions.
- [Smith Chart](../../science/smith-chart/): When the question is how well the antenna is matched to its feed across frequency, not which way it points.

