---
title: "Eye Diagram"
weight: 73
description: "A bit stream folded onto itself so thousands of transitions can be judged at once by how open the gap in the middle is."
---

**Derived Chart · #73** · Family: [Science Charts](../) · Widget: `BuiEyeDiagram` · **10 runnable examples**

A bit stream folded onto itself so thousands of transitions can be judged at once by how open the gap in the middle is.

{{< flutter-stage id="chart-stage" route="/chart/eye-diagram?variant=0" height="460px" title="Eye Diagram" subtitle="Clean NRZ" >}}

## Overview

Eye Diagram folds a high-speed serial waveform (NRZ or PAM4) modulo `spans * period` onto a shared unit-interval window with exact edge interpolation across wraps, stacking translucent persistence traces above an optional threshold-crossing timing jitter histogram.

Upper folded waveform persistence pane over `[0, spans * period]` (height = voltage margin, width = timing margin) paired with a lower threshold-crossing histogram strip quantifying edge jitter.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Clean NRZ" subtitle="400 random bits folded on two unit intervals; the strip below counts threshold crossings." route="/chart/eye-diagram?variant=0" open="true" >}}
400 random bits folded on two unit intervals; the strip below counts threshold crossings.

```dart
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(cleanNrz),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Noisy link" subtitle="Vertical noise closes the eye." route="/chart/eye-diagram?variant=1" >}}
Vertical noise closes the eye.

```dart
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(noisyNrz),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Slow edges" subtitle="Inter-symbol interference smears the transitions." route="/chart/eye-diagram?variant=2" >}}
Inter-symbol interference smears the transitions.

```dart
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(isiNrz),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Timing jitter" subtitle="Wide crossings and a wider jitter histogram." route="/chart/eye-diagram?variant=3" >}}
Wide crossings and a wider jitter histogram.

```dart
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(jitteryNrz),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
  bins: 80,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="PAM4" subtitle="Four levels give three eyes." route="/chart/eye-diagram?variant=4" >}}
Four levels give three eyes.

```dart
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(pam4Samples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
  threshold: 0.5,
  color: Color(0xFF8839EF),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Three unit intervals" subtitle="spans 3." route="/chart/eye-diagram?variant=5" >}}
spans 3.

```dart
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(nrzSamples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
  spans: 3,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Crossing at the edge" subtitle="offset 0 puts the crossings at the edges." route="/chart/eye-diagram?variant=6" >}}
offset 0 puts the crossings at the edges.

```dart
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(nrzSamples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="No histogram" subtitle="jitter false hides the strip." route="/chart/eye-diagram?variant=7" >}}
jitter false hides the strip.

```dart
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(nrzSamples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
  jitter: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Low opacity" subtitle="Faint traces build up a density picture." route="/chart/eye-diagram?variant=8" >}}
Faint traces build up a density picture.

```dart
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(nrzSamples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 1.0,
  offset: 0.5,
  traceOpacity: 0.08,
  color: Color(0xFF179299),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Labelled units" subtitle="Axis labels in ns and V." route="/chart/eye-diagram?variant=9" >}}
Axis labels in ns and V.

```dart
BuiEyeDiagram<Sample>(
  data: BuiDataset.list(nsSamples),
  x: (s) => s.time,
  value: (s) => s.volts,
  period: 0.8,
  offset: 0.4,
  xAxis: BuiAxisConfig(label: 'ns'),
  yAxis: BuiAxisConfig(label: 'V'),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiEyeDiagram`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `x` | `double Function(T row)` | *required* | Accessor extracting the horizontal coordinate from each datum. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `period` | `double` | *required* | Configures period. |
| `offset` | `double` | `0.0` | Configures offset. |
| `spans` | `int` | `2` | Configures spans. |
| `threshold` | `double?` | `null` | Configures threshold. |
| `jitter` | `bool` | `true` | Controls whether jitter is enabled. |
| `bins` | `int` | `60` | Number of histogram or density bins along the distribution axis. |
| `traceOpacity` | `double` | `0.25` | Configures trace opacity. |
| `color` | `Color?` | `null` | Configures color. |
| `heatmapPersistence` | `bool` | `false` | Controls whether heatmap persistence is enabled. |
| `scheme` | `BuiHeatmapScheme` | `BuiHeatmapScheme.turbo` | Built-in `d3-scale-chromatic` color scheme (`BuiHeatmapScheme`) mapped across values. |
| `xAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `yAxis` | `BuiAxisConfig` | `const BuiAxisConfig()` | Vertical axis scale, ticks, label, and gridline configuration. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Eye diagram chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- Judging signal integrity on high-speed serial links, clocks, memory buses, NRZ, or PAM4 channels.
- Separating vertical amplitude noise (thick rails) from horizontal timing jitter and ISI (wide or bimodal crossings).
- Comparing equalizer settings, cables, or channel losses across hundreds of bit transitions at once.

### When to Avoid

- Symbol period is unknown or non-periodic — traces will smear horizontally.
- You need to locate the exact timestamp of a single isolated glitch — use Oscilloscope or Time Series.

## Reading & Practical Tips

- Inspect the central eye opening: vertical height is noise margin; horizontal width is sampling timing margin.
- Fuzzy top/bottom rails indicate voltage noise; sloped slow transitions closing the eye indicate bandwidth limitation (ISI).
- Read the bottom Crossings strip: narrow spikes mean low jitter; wide or double-humped peaks reveal data-dependent jitter.
- Use offset = period / 2 to center the eye opening in the window, or offset = 0 to center transitions.
- For PAM4 signals, three stacked vertical eyes appear between the four symbol rails.
- Pass jitter: false when you want full height dedicated solely to the persistence traces.

## Related Charts

- [Oscilloscope](../../science/oscilloscope/): Views waveforms unfolded in sequential time from a single trigger.
- [Smith Chart](../../science/smith-chart/): Inspects RF impedance matching and reflections on high-frequency lines.
- [Spectrogram](../../matrix/spectrogram/): Inspects spectral content and interference frequencies.

