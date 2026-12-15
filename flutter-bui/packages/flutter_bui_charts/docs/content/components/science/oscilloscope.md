---
title: "Oscilloscope"
weight: 60
description: "A waveform held still by lining every sweep up on the same rising edge."
---

**Derived Chart · #60** · Family: [Science Charts](../) · Widget: `BuiOscilloscope` · **11 runnable examples**

A waveform held still by lining every sweep up on the same rising edge.

{{< flutter-stage id="chart-stage" route="/chart/oscilloscope?variant=0" height="460px" title="Oscilloscope" subtitle="Triggered" >}}

## Overview

Oscilloscope scans channel 1 for the first rising-edge crossing of trigger (`v_k < L <= v_{k+1}`), interpolates the exact crossing instant `t*`, anchors the `[t*, t* + span]` sweep window there, and renders multi-channel traces over a subdivided CRT graticule with trigger markers.

Time (s) X axis anchored at trigger instant t*, Volts Y axis, center CRT graticule tick subdivisions, dashed horizontal Trigger level line, vertical Trigger annotation, and multi-channel traces.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (11)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Triggered" subtitle="Two channels, starting at the first rising crossing of 0.5 V on CH1, 12 ms wide." route="/chart/oscilloscope?variant=0" open="true" >}}
Two channels, starting at the first rising crossing of 0.5 V on CH1, 12 ms wide.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture250Hz),
  x: (p) => p.time,
  trigger: 0.5,
  span: 0.012,
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Free running" subtitle="No trigger: the whole capture." route="/chart/oscilloscope?variant=1" >}}
No trigger: the whole capture.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture400Hz),
  x: (p) => p.time,
  series: [BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1, color: Color(0xFFDF8E1D))],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="1 kHz, 4 ms" subtitle="A fast signal triggered at zero over a short window." route="/chart/oscilloscope?variant=2" >}}
A fast signal triggered at zero over a short window.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture1kHz),
  x: (p) => p.time,
  trigger: 0,
  span: 0.004,
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="50 Hz, 40 ms" subtitle="A slow signal across a long window." route="/chart/oscilloscope?variant=3" >}}
A slow signal across a long window.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture50Hz),
  x: (p) => p.time,
  trigger: 0,
  span: 0.04,
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Trigger at 1.5 V" subtitle="A high threshold starts the sweep late on the rising edge." route="/chart/oscilloscope?variant=4" >}}
A high threshold starts the sweep late on the rising edge.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture150Hz),
  x: (p) => p.time,
  trigger: 1.5,
  span: 0.02,
  series: [BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1, color: Color(0xFFD20F39))],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Legend on the right" subtitle="Channel names in a side legend." route="/chart/oscilloscope?variant=5" >}}
Channel names in a side legend.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture250Hz),
  x: (p) => p.time,
  trigger: 0.5,
  span: 0.012,
  legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right),
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No legend" subtitle="Legend hidden for a cleaner trace." route="/chart/oscilloscope?variant=6" >}}
Legend hidden for a cleaner trace.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture250Hz),
  x: (p) => p.time,
  trigger: 0.5,
  span: 0.012,
  legend: BuiLegendConfig.hidden(),
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="No tooltip" subtitle="Tooltip hidden." route="/chart/oscilloscope?variant=7" >}}
Tooltip hidden.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture250Hz),
  x: (p) => p.time,
  trigger: 0.5,
  span: 0.012,
  tooltip: BuiTooltipConfig.hidden(),
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2),
  ],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Axis label" subtitle="A labelled voltage axis." route="/chart/oscilloscope?variant=8" >}}
A labelled voltage axis.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture250Hz),
  x: (p) => p.time,
  trigger: 0.5,
  span: 0.012,
  yAxis: BuiAxisConfig(label: 'Volts'),
  series: [BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1)],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Clock channel" subtitle="The square wave alone, free running over 10 ms." route="/chart/oscilloscope?variant=9" >}}
The square wave alone, free running over 10 ms.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture500Hz),
  x: (p) => p.time,
  span: 0.01,
  series: [BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2, color: Color(0xFF179299))],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Custom colours" subtitle="Each channel in its own colour." route="/chart/oscilloscope?variant=10" >}}
Each channel in its own colour.

```dart
BuiOscilloscope<Probe>(
  data: BuiDataset.list(capture300Hz),
  x: (p) => p.time,
  trigger: 0,
  span: 0.01,
  series: [
    BuiTrendSeriesSpec(name: 'CH1', y: (p) => p.ch1, color: Color(0xFF8839EF)),
    BuiTrendSeriesSpec(name: 'CH2', y: (p) => p.ch2, color: Color(0xFFFE640B)),
  ],
)
```
{{< /flutter-variant >}}

## API Reference (`BuiOscilloscope`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `x` | `double Function(T row)` | *required* | Accessor extracting the horizontal coordinate from each datum. |
| `series` | `List<BuiTrendSeriesSpec<T>>` | *required* | Series definitions configuring accessors, colors, and styling. |
| `trigger` | `double?` | `null` | Configures trigger. |
| `span` | `double?` | `null` | Configures span. |
| `xAxis` | `BuiAxisConfig?` | `null` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `yAxis` | `BuiAxisConfig?` | `null` | Vertical axis scale, ticks, label, and gridline configuration. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.multi()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `graticule` | `bool` | `true` | Controls whether graticule is enabled. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Oscilloscope chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have periodic or repeating waveforms (PWM, clock, audio, sensor excitation) and want a stationary cycle.
- You are inspecting edge rise time, overshoot, ringing, or inter-channel phase delay.
- You are replaying DAQ or logic-analyzer captures with bench-scope triggering.

### When to Avoid

- The signal is a non-repeating long-term metric — use Time Series.
- You want frequency-domain harmonic content — use Spectrogram.

## Reading & Practical Tips

- Locate the dashed horizontal Trigger line: channel 1 crosses upward right at the left edge.
- Count cycles across the known span to read period T and frequency 1/T.
- Compare secondary channels against channel 1 to measure propagation delay or phase shift.
- Channel 1 (the first series) is always the trigger source—put your reference signal first.
- Pick a trigger level on the steepest clean part of the rising edge, away from rail noise.
- If trigger is omitted or never crossed, the scope free-runs from the first sample.

## Related Charts

- [Eye Diagram](../../science/eye-diagram/): Folds hundreds of bit periods onto one window to reveal link noise and jitter.
- [Spectrogram](../../matrix/spectrogram/): Shows how frequency content evolves over time.
- [Time Series](../../core/time-series/): For long non-periodic operational recordings.

