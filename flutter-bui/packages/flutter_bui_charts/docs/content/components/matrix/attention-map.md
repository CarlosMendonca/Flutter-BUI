---
title: "Attention Map"
weight: 39
description: "A grid of weights between queries and keys, one cell per pair, darker where the weight is higher."
---

**Derived Chart · #39** · Family: [Matrix Charts](../) · Widget: `BuiAttentionMap` · **10 runnable examples**

A grid of weights between queries and keys, one cell per pair, darker where the weight is higher.

{{< flutter-stage id="chart-stage" route="/chart/attention-map?variant=0" height="460px" title="Attention Map" subtitle="Self-attention" >}}

## Overview

When a language model reads "the animal didn't cross the street because it was too tired", something inside it has to decide what "it" refers to. That decision is made by attention: for every word, the model computes how much to look at every other word. Those numbers form a table, one row per word doing the looking and one column per word being looked at. An attention map is that table, coloured.

The picture is simple and, since the transformer architecture arrived in 2017, it has become the first thing people draw when they want to look inside a model. Row by row, you can see which tokens a token leaned on. A bright diagonal means "I mostly look at myself". A bright column means "everybody looks at this one word", which is frequently the first token or a full stop, to the endless amusement of people who hoped it would be profound.

The chart is useful beyond language models: any matrix of non-negative weights between two lists of labels fits. Translation alignments, co-occurrence tables, routing weights in a mixture of experts. If it is rows of things that look at columns of things, this is how you see it.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Self-attention" subtitle="Each token's attention over the sentence; values shown in the cells." route="/chart/attention-map?variant=0" open="true" >}}
Each token's attention over the sentence; values shown in the cells.

```dart
BuiAttentionMap(
  tokens: ['The', 'cat', 'sat', 'on', 'the', 'mat', '.'],
  weights: weights,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Causal mask" subtitle="Tokens only attend to earlier tokens." route="/chart/attention-map?variant=1" >}}
Tokens only attend to earlier tokens.

```dart
BuiAttentionMap(
  tokens: sentence,
  weights: causalWeights,
  scheme: BuiHeatmapScheme.purples,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Cross-attention" subtitle="French queries attending to English keys." route="/chart/attention-map?variant=2" >}}
French queries attending to English keys.

```dart
BuiAttentionMap(
  tokens: ['The', 'cat', 'is', 'sitting'],
  queries: ['Le', 'chat', 'est', 'assis'],
  weights: matrix,
  scheme: BuiHeatmapScheme.oranges,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Red scheme" subtitle="The same self-attention in a warm sequential scheme." route="/chart/attention-map?variant=3" >}}
The same self-attention in a warm sequential scheme.

```dart
BuiAttentionMap(
  tokens: sentence,
  weights: weights,
  scheme: BuiHeatmapScheme.reds,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Without values" subtitle="show_values off for a cleaner picture." route="/chart/attention-map?variant=4" >}}
show_values off for a cleaner picture.

```dart
BuiAttentionMap(
  tokens: sentence,
  weights: weights,
  scheme: BuiHeatmapScheme.viridis,
  showValues: false,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Four tokens" subtitle="A tiny causal map with large cells." route="/chart/attention-map?variant=5" >}}
A tiny causal map with large cells.

```dart
BuiAttentionMap(
  tokens: ['Yes', 'we', 'can', '!'],
  weights: weights,
  scheme: BuiHeatmapScheme.greens,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Thirteen tokens" subtitle="Past 12 columns the values hide by themselves." route="/chart/attention-map?variant=6" >}}
Past 12 columns the values hide by themselves.

```dart
BuiAttentionMap(
  tokens: thirteenTokens,
  weights: weights,
  scheme: BuiHeatmapScheme.cividis,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Special tokens" subtitle="A sentence pair with classification and separator tokens." route="/chart/attention-map?variant=7" >}}
A sentence pair with classification and separator tokens.

```dart
BuiAttentionMap(
  tokens: ['[CLS]', 'good', 'movie', '[SEP]', 'bad', 'plot', '[SEP]'],
  weights: weights,
  scheme: BuiHeatmapScheme.magma,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Two queries" subtitle="A rectangular map: two summary queries over seven keys." route="/chart/attention-map?variant=8" >}}
A rectangular map: two summary queries over seven keys.

```dart
BuiAttentionMap(
  tokens: ['Rain', 'fell', 'all', 'night', 'and', 'rivers', 'rose'],
  queries: ['[CLS]', '[SUM]'],
  weights: matrix,
  scheme: BuiHeatmapScheme.purples,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="German to English" subtitle="Word alignment with a Turbo scheme." route="/chart/attention-map?variant=9" >}}
Word alignment with a Turbo scheme.

```dart
BuiAttentionMap(
  tokens: ['I', 'am', 'hungry', '.'],
  queries: ['Ich', 'habe', 'Hunger'],
  weights: matrix,
  scheme: BuiHeatmapScheme.turbo,
)
```
{{< /flutter-variant >}}

## API Reference (`BuiAttentionMap`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `tokens` | `List<String>` | *required* | Configures tokens. |
| `queries` | `List<String>?` | `null` | Configures queries. |
| `weights` | `List<double>` | *required* | Configures weights. |
| `scheme` | `BuiHeatmapScheme` | `BuiHeatmapScheme.blues` | Built-in `d3-scale-chromatic` color scheme (`BuiHeatmapScheme`) mapped across values. |
| `showValues` | `bool?` | `null` | Renders formatted numeric value labels directly on marks when enabled. |
| `tooltip` | `BuiHeatmapTooltip` | `const BuiHeatmapTooltip.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `legend` | `BuiHeatmapLegend` | `const BuiHeatmapLegend.shown()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `semanticLabel` | `String` | `'Attention Map'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You want to see which input tokens a model attended to while producing each output or hidden state.
- You have a matrix of relationships between two lists of labelled items, for instance source and target words in a translation alignment.
- You are debugging a single head or a short sequence, up to a few dozen tokens, where each cell is still readable.
- You teach, or write, about transformers and want a picture of attention that is honest about being a table.

### When to Avoid

- The sequence has hundreds of tokens. Cells shrink to dots and the labels overlap. Average over heads, pool, or pick a window.
- You need to say what the model *relies on*. Attention weights are not an explanation of the output, and [the literature has argued about this](https://arxiv.org/abs/1902.10186) for years. Treat the map as a hint, not as evidence.
- The rows are not comparable to each other. A matrix of raw scores with different scales per row will light up the largest row and hide the rest. Normalise first.
- The matrix has negative entries that matter. The colour scheme is sequential, so sign is not shown. Use a diverging scheme in a [heatmap](../../core/heatmap/).

## Reading & Practical Tips

- Rows are queries, columns are keys. Read along a row to see where that token looked.
- A dark diagonal means tokens attend to themselves. A dark band just below it means they attend to the previous token.
- A dark column means one key is a magnet for everyone else. Check whether it is the first token or a delimiter before you get excited.
- In a causal model the cells above the diagonal are empty or zero, because tokens cannot look at the future. A triangle is the correct picture.
- Hover a cell for its query, key and weight.
- **Attention is not explanation.** A high weight says the model mixed that token's value in strongly, not that it caused the answer. Be careful what you claim from a map.
- **Which head, which layer?** Models have dozens of heads, and each map is one of them. Averaging them is common and hides the sharp heads. Say which one you are showing.
- **Rows and columns swapped.** Weights go row by row, one row per query. If your matrix is transposed the picture still draws, but the story it tells is the reverse.
- **Long sequences with values on.** Beyond 12 columns the numbers are hidden for a reason. Forcing them on with `show_values` gives you an unreadable grid.

## Related Charts

- [Heatmap](../../core/heatmap/): When the grid is values over time and value buckets, or you need a diverging colour scale.
- [Sankey Matrix](../../hybrid/sankey-matrix/): When you also want to see the flows between rows and columns, with exact values.
- [Chord Diagram](../../diagram/chord-diagram/): When the matrix is a small set of relationships between the same items and a circle reads better.

