---
title: "Sequence Logo"
weight: 74
description: "Stacks of letters whose height says how conserved each position of a set of aligned sequences is."
---

**Derived Chart · #74** · Family: [Diagram Charts](../) · Widget: `BuiSequenceLogo` · **10 runnable examples**

Stacks of letters whose height says how conserved each position of a set of aligned sequences is.

{{< flutter-stage id="chart-stage" route="/chart/sequence-logo?variant=0" height="460px" title="Sequence Logo" subtitle="TATA box" >}}

## Overview

Imagine two hundred strings of DNA, each twenty letters long, all of which a protein happily binds to. You line them up and stare. Position 7 is almost always a G. Position 12 is a coin toss between A and T. Position 3 is whatever. A consensus sequence would say GATTACA-something and throw away everything you just noticed about the confidence at each spot.

A [sequence logo](https://en.wikipedia.org/wiki/Sequence_logo) keeps that confidence. At each position it draws a stack of the letters that occur there, each letter as tall as its frequency times the information the column carries, with the most common letter on top. The whole stack's height is a number in bits: how much the position tells you beyond random chance. Tall stacks are the places where evolution refused to compromise. Short, messy ones are the places it did not care. Thomas Schneider and Mike Stephens introduced the format in 1990 and it has appeared on the front of a remarkable number of papers since.

The logo is a bar chart that has swallowed its own labels. The letters *are* the bars, and the only thing you need to know to read it is that tall means "this position matters".

Each column stacks its letters, largest on top. In bits, a column's height is its information content, log₂(alphabet size) − entropy − correction, and letters split it by frequency. DNA and RNA letters are vector glyphs stretched to their height. Amino acids are coloured by chemistry. Gaps and unknown letters are skipped.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="TATA box" subtitle="Letter height is frequency × information; a column carries up to 2 bits. Hover a letter." route="/chart/sequence-logo?variant=0" open="true" >}}
Letter height is frequency × information; a column carries up to 2 bits. Hover a letter.

```dart
BuiSequenceLogo<String>(
  data: BuiDataset.list(tataBoxReads),
  sequence: (r) => r,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Probabilities" subtitle="units Probability stacks raw frequencies to 1." route="/chart/sequence-logo?variant=1" >}}
units Probability stacks raw frequencies to 1.

```dart
BuiSequenceLogo<String>(
  data: BuiDataset.list(tataBoxReads),
  sequence: (r) => r,
  units: BuiLogoUnits.probability,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Conserved motif" subtitle="Almost every column is near 2 bits." route="/chart/sequence-logo?variant=2" >}}
Almost every column is near 2 bits.

```dart
BuiSequenceLogo<String>(
  data: BuiDataset.list(conservedReads),
  sequence: (r) => r,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Variable sites" subtitle="Heavy mutation leaves little information." route="/chart/sequence-logo?variant=3" >}}
Heavy mutation leaves little information.

```dart
BuiSequenceLogo<String>(
  data: BuiDataset.list(variableReads),
  sequence: (r) => r,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="RNA" subtitle="U replaces T; the start codon stands out." route="/chart/sequence-logo?variant=4" >}}
U replaces T; the start codon stands out.

```dart
BuiSequenceLogo<String>(
  data: BuiDataset.list(const [
    'AUGGCU', 'AUGGCC', 'AUGGCA', 'AUGAAU', 'AUGGCU', 'AUGCCU',
  ]),
  sequence: (r) => r,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Protein" subtitle="Amino acids coloured by chemistry, up to 4.3 bits." route="/chart/sequence-logo?variant=5" >}}
Amino acids coloured by chemistry, up to 4.3 bits.

```dart
BuiSequenceLogo<String>(
  data: BuiDataset.list(const [
    'MKVLAAGIVG', 'MKVLSAGIVG', 'MRVLAAGLVG',
    'MKILAAGIVA', 'MKVLTAGIVG', 'MKVLAEGIVG',
  ]),
  sequence: (r) => r,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Custom numbering" subtitle="start −80 numbers positions from upstream." route="/chart/sequence-logo?variant=6" >}}
start −80 numbers positions from upstream.

```dart
BuiSequenceLogo<String>(
  data: BuiDataset.list(ccaatReads),
  sequence: (r) => r,
  start: -80,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="No small-sample correction" subtitle="correction false with five reads." route="/chart/sequence-logo?variant=7" >}}
correction false with five reads.

```dart
BuiSequenceLogo<String>(
  data: BuiDataset.list(gcBoxReads),
  sequence: (r) => r,
  correction: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Long alignment" subtitle="Position labels thin out to fit." route="/chart/sequence-logo?variant=8" >}}
Position labels thin out to fit.

```dart
BuiSequenceLogo<String>(
  data: BuiDataset.list(longReads),
  sequence: (r) => r,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Gaps" subtitle="Gap characters are skipped in the counts." route="/chart/sequence-logo?variant=9" >}}
Gap characters are skipped in the counts.

```dart
BuiSequenceLogo<String>(
  data: BuiDataset.list(const [
    'AC-GT', 'ACTGT', 'AC-GA', 'ACTGT', 'AC-GT', 'GCTGT',
  ]),
  sequence: (r) => r,
  alphabet: BuiLogoAlphabet.dna,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiSequenceLogo`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `sequence` | `String Function(T row)` | *required* | Callback or accessor for sequence. |
| `alphabet` | `BuiLogoAlphabet` | `BuiLogoAlphabet.auto` | Configures alphabet. |
| `units` | `BuiLogoUnits` | `BuiLogoUnits.bits` | Configures units. |
| `start` | `int` | `1` | Configures start. |
| `correction` | `bool` | `true` | Controls whether correction is enabled. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Sequence Logo chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You have a set of **aligned sequences** (binding sites, motifs, a protein family) and want to show which positions are conserved and what the variants are.
- A consensus string would hide the confidence. The logo shows it, and a position that is 60/40 does not get flattened to one letter.
- You want to see at a glance which positions matter: tall stacks are constrained, short ones are free.
- You are comparing motifs from different experiments. Put logos in the same units and the same scale and read the shapes.

### When to Avoid

- The sequences are not aligned. A logo assumes that column $j$ means the same thing in every row. Unaligned sequences produce confident nonsense.
- You have only a handful of sequences. The small-sample correction will flatten the logo, and any single mutation looks like a trend. Show the raw alignment instead.
- You need to show statistical significance. A logo is a summary, not a test.
- The sequences are very long (hundreds of positions). Letters shrink to nothing. Break the sequence into windows.

## Reading & Practical Tips

- Read the vertical axis: it is in bits and its top is the most any position can carry (2 bits for DNA, about 4.3 for protein).
- Look at stack height. A tall stack is a conserved position. A flat one means anything goes.
- Look inside a stack. The letter on top is the most common one, and a stack of two letters of roughly equal height is a position that can be either.
- Use the position numbers along the bottom, which start at `start` (default 1) and can be set to match a gene or a motif numbering.
- Hover a letter to see its frequency and its height in bits.
- **Alignment is your job.** The chart takes the position in the string as the column. A single insertion shifts everything after it and washes out the logo.
- **Gaps and other characters are ignored.** A dash or an N does not count as a letter in the column, which means a position full of gaps can look as conserved as a position full of data. Check the counts.
- **Few sequences, short logo.** The small-sample correction deliberately lowers the height when you have little data. Turn it off only if you know why.
- **Bits are against a uniform background.** There is no correction for an AT-rich or GC-rich genome, so a column of A in an AT-rich genome looks more informative than it is.
- **Units change the story.** With `Probability` the stack height is frequency, not information, and every column reaches the top.

## Related Charts

- [Heatmap](../../core/heatmap/): When you want to show the counts or frequencies behind each position as a grid.
- [Histogram](../../core/histogram/): When you only need the distribution of one value, not one stack per position.
- [Circos](../../diagram/circos/): When the sequences are whole genomes and the story is about links between positions.

