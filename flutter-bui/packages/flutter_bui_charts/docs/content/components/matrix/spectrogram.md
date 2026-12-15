---
title: "Spectrogram"
weight: 38
description: "A signal's frequencies over time: time across, frequency up, power as colour."
---

**Derived Chart · #38** · Family: [Matrix Charts](../) · Widget: `BuiSpectrogram` · **10 runnable examples**

A signal's frequencies over time: time across, frequency up, power as colour.

{{< flutter-stage id="chart-stage" route="/chart/spectrogram?variant=0" height="460px" title="Spectrogram" subtitle="Rising tone" >}}

## Overview

A waveform tells you how loud something was and when. It tells you almost nothing about what it was. A flute and a trombone playing the same note at the same volume draw similar-looking squiggles, and a human can tell them apart in a tenth of a second. The information is in the frequencies, and a [spectrogram](https://en.wikipedia.org/wiki/Spectrogram) is the picture of those.

Spectrograms have been around since the 1940s, when Bell Labs built a machine that turned speech into a visible pattern, and a book titled *Visible Speech* was published on the premise that people could be trained to read it. (Few were. It turns out that listening is quicker.) Today the same picture is the front end of speech recognition, bird-song identification, vibration analysis in machines, and the sonar of almost anything.

The reading is straightforward once you have seen a few. A steady note is a horizontal line. A siren is a diagonal. A drum hit is a vertical smear from bottom to top, because a click contains every frequency at once. The difficulty is not the reading but the one setting that changes what you see: the window.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Rising tone" subtitle="A chirp from 50 to 400 Hz over a constant 120 Hz hum, in dB." route="/chart/spectrogram?variant=0" open="true" >}}
A chirp from 50 to 400 Hz over a constant 120 Hz hum, in dB.

```dart
BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Longer windows" subtitle="512-sample windows: sharper frequencies, blurrier time." route="/chart/spectrogram?variant=1" >}}
512-sample windows: sharper frequencies, blurrier time.

```dart
BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 512,
  overlap: 0.75,
  scheme: BuiHeatmapScheme.viridis,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Short windows" subtitle="64-sample windows: sharper time, blurrier frequencies." route="/chart/spectrogram?variant=2" >}}
64-sample windows: sharper time, blurrier frequencies.

```dart
BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 64,
  overlap: 0.0,
  scheme: BuiHeatmapScheme.inferno,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Turbo scheme" subtitle="The default window with a rainbow scheme that separates power levels." route="/chart/spectrogram?variant=3" >}}
The default window with a rainbow scheme that separates power levels.

```dart
BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  scheme: BuiHeatmapScheme.turbo,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Half a second" subtitle="A short capture with 128-sample windows." route="/chart/spectrogram?variant=4" >}}
A short capture with 128-sample windows.

```dart
BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(0.5, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 128,
  scheme: BuiHeatmapScheme.cividis,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="4 kHz sampling" subtitle="A higher sample rate with 1024-sample windows and 90% overlap." route="/chart/spectrogram?variant=5" >}}
A higher sample rate with 1024-sample windows and 90% overlap.

```dart
BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(1.0, 4000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 1024,
  overlap: 0.9,
  scheme: BuiHeatmapScheme.magma,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Long recording" subtitle="Six seconds at 500 Hz in greyscale." route="/chart/spectrogram?variant=6" >}}
Six seconds at 500 Hz in greyscale.

```dart
BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(6.0, 500.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  scheme: BuiHeatmapScheme.greys,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="No overlap" subtitle="Windows that do not repeat, so each time step shows as a block." route="/chart/spectrogram?variant=7" >}}
Windows that do not repeat, so each time step shows as a block.

```dart
BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 128,
  overlap: 0.0,
  scheme: BuiHeatmapScheme.blues,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="95% overlap" subtitle="Nearly every sample starts a new window for a smooth picture." route="/chart/spectrogram?variant=8" >}}
Nearly every sample starts a new window for a smooth picture.

```dart
BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(2.0, 1000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  overlap: 0.95,
  scheme: BuiHeatmapScheme.purples,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Very long windows" subtitle="2048-sample windows resolve the hum and the sweep as separate lines." route="/chart/spectrogram?variant=9" >}}
2048-sample windows resolve the hum and the sweep as separate lines.

```dart
BuiSpectrogram<Sample>(
  data: BuiDataset.list(chirp(4.0, 2000.0)),
  x: (s) => s.time,
  value: (s) => s.value,
  windowSize: 2048,
  scheme: BuiHeatmapScheme.plasma,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiSpectrogram`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `x` | `double Function(T row)` | *required* | Accessor extracting the horizontal coordinate from each datum. |
| `value` | `double Function(T row)` | *required* | Callback or accessor for value. |
| `windowSize` | `int` | `256` | Configures window size. |
| `overlap` | `double` | `0.5` | Configures overlap. |
| `scheme` | `BuiHeatmapScheme` | `BuiHeatmapScheme.magma` | Built-in `d3-scale-chromatic` color scheme (`BuiHeatmapScheme`) mapped across values. |
| `xAxis` | `BuiAxisConfig?` | `null` | Horizontal axis scale, ticks, label, and gridline configuration. |
| `yAxis` | `BuiAxisConfig?` | `null` | Vertical axis scale, ticks, label, and gridline configuration. |
| `tooltip` | `BuiHeatmapTooltip` | `const BuiHeatmapTooltip.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `legend` | `BuiHeatmapLegend` | `const BuiHeatmapLegend.shown()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `semanticLabel` | `String` | `'Spectrogram'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You have a signal sampled at a steady rate and the question is *which frequencies, when*: audio, vibration, EEG, radio, a heartbeat, a turbine.
- You are looking for events that are hard to see in the waveform: a bearing starting to whine, a bird call under traffic noise.
- You want to see a trend in the frequency content: pitch gliding, a harmonic fading, a hum that comes and goes.
- You need to compare two recordings by structure rather than by loudness.

### When to Avoid

- The signal is not evenly sampled. The chart takes the median step and assumes it holds. Resample first or the frequency axis is fiction.
- You only need the overall spectrum. A single spectrum, not a function of time, is clearer as a [line](../../core/trend/) of power against frequency.
- You care about phase. A spectrogram keeps the magnitude and throws the phase away.
- The signal is very short (fewer samples than the window). There are no full windows, so nothing is drawn.

## Reading & Practical Tips

- Time runs left to right in seconds, frequency runs bottom to top in Hz, and the top of the axis is half the sample rate.
- The default colour scheme is magma: dark is quiet, bright is loud. Values are in dB, so a step of 10 is ten times the power.
- A horizontal line is a steady tone. A stack of evenly spaced lines is a note with its harmonics.
- A diagonal is a sweep (rising or falling pitch). A vertical stripe is a click or an onset.
- Hover a cell to read its time, frequency and level in dB.
- **Window size is a choice, not a default to ignore.** A 256-sample window at 8 kHz resolves about 31 Hz and lasts 32 ms. If your tones are closer than that, they will fuse into one, if your events are shorter, they will smear. Try both before you conclude anything.
- **Wrong time units.** The frequency axis is only in Hz if your `x` is in seconds. Pass milliseconds and every frequency is 1000 times too small.
- **[Aliasing](https://en.wikipedia.org/wiki/Aliasing).** Anything above half the sample rate folds back into the picture as a lower frequency. The spectrogram cannot tell you it did. Filter before sampling.
- **Reading dB as linear.** A cell that looks twice as bright is not twice the energy. Ten decibels is a factor of ten in power, so small colour changes can be large physical ones.

## Related Charts

- [Heatmap](../../core/heatmap/): When your grid is already time against value buckets and you do not need a Fourier transform.
- [Oscilloscope](../../science/oscilloscope/): When you want the waveform itself in time, not its frequencies.
- [Eye Diagram](../../science/eye-diagram/): When the signal is a high-speed digital link and you want to see its timing margin.

