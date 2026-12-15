---
title: "Word Cloud"
weight: 44
description: "Words sized by weight and packed outward from the centre along a spiral, so the biggest ones win the middle."
---

**Derived Chart · #44** · Family: [Diagram Charts](../) · Widget: `BuiWordCloud` · **10 runnable examples**

Words sized by weight and packed outward from the centre along a spiral, so the biggest ones win the middle.

{{< flutter-stage id="chart-stage" route="/chart/word-cloud?variant=0" height="460px" title="Word Cloud" subtitle="Rust topics" >}}

## Overview

A word cloud is the chart you make when you have 4,000 free-text survey answers and a meeting in twenty minutes. It does not answer a question. It gives you a first impression of the pile, and for that purpose it is brilliant: in under a second you can see that people mostly wrote about "price" and "support", and you can stop pretending you read all of them.

[Tag clouds](https://en.wikipedia.org/wiki/Tag_cloud) became familiar in the mid-2000s when photo and bookmarking sites started showing the most popular tags in bigger type, and the form went mainstream a few years later with tools like Wordle, which made it easy to produce a poster out of any text. Designers promptly overused it, data people promptly complained, and both groups were a little bit right.

The honest position is somewhere in the middle. A word cloud is a bad way to compare numbers and a good way to show texture. Treat it as the cover page of an analysis, not the analysis itself, and it earns its place.

Font size grows with the square root of weight. Words are placed heaviest first along a spiral from the centre, stretched to the chart's shape, and skipped if they don't fit. Words are horizontal.

Zoom: hold Ctrl (Cmd on macOS) and scroll, or pinch on a trackpad, to zoom about the pointer. Drag to pan once zoomed in, and double-click to reset.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Rust topics" subtitle="Size grows with weight and colour shows the topic; hover a word." route="/chart/word-cloud?variant=0" open="true" >}}
Size grows with weight and colour shows the topic; hover a word.

```dart
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  group: (t) => t.topic,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Ungrouped" subtitle="Without a group, words cycle through the palette." route="/chart/word-cloud?variant=1" >}}
Without a group, words cycle through the palette.

```dart
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Top ten" subtitle="max_words 10." route="/chart/word-cloud?variant=2" >}}
max_words 10.

```dart
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  maxWords: 10,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Narrow size range" subtitle="font_range 14–22." route="/chart/word-cloud?variant=3" >}}
font_range 14–22.

```dart
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  fontRange: const (14.0, 22.0),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Wide size range" subtitle="font_range 9–80." route="/chart/word-cloud?variant=4" >}}
font_range 9–80.

```dart
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  fontRange: const (9.0, 80.0),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Legend on the right" subtitle="Click a topic to hide its words." route="/chart/word-cloud?variant=5" >}}
Click a topic to hide its words.

```dart
BuiWordCloud<Term>(
  data: BuiDataset.list(rustTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  group: (t) => t.topic,
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Review feedback" subtitle="Positive and negative phrases." route="/chart/word-cloud?variant=6" >}}
Positive and negative phrases.

```dart
BuiWordCloud<Term>(
  data: BuiDataset.list(feedbackTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
  group: (t) => t.topic,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Repeated words" subtitle="Each row is placed separately." route="/chart/word-cloud?variant=7" >}}
Each row is placed separately.

```dart
BuiWordCloud<Term>(
  data: BuiDataset.list(greekTerms),
  word: (t) => t.word,
  weight: (t) => t.weight,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Wide and short" subtitle="The spiral stretches to the shape." route="/chart/word-cloud?variant=8" >}}
The spiral stretches to the shape.

```dart
SizedBox(
  height: 192,
  child: BuiWordCloud<Term>(
    data: BuiDataset.list(rustTerms),
    word: (t) => t.word,
    weight: (t) => t.weight,
    group: (t) => t.topic,
  ),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Narrow" subtitle="A narrow container." route="/chart/word-cloud?variant=9" >}}
A narrow container.

```dart
Center(
  child: SizedBox(
    width: 320,
    child: BuiWordCloud<Term>(
      data: BuiDataset.list(rustTerms),
      word: (t) => t.word,
      weight: (t) => t.weight,
    ),
  ),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiWordCloud`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `word` | `String Function(T row)` | *required* | Callback or accessor for word. |
| `weight` | `double Function(T row)` | *required* | Callback or accessor for weight. |
| `group` | `String Function(T row)?` | `null` | Callback or accessor for group. |
| `maxWords` | `int` | `120` | Configures max words. |
| `fontRange` | `(double, double)` | `const (11.0, 52.0)` | Configures font range. |
| `legend` | `BuiLegendConfig?` | `null` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.wheel` | Camera wheel and marquee drag-zoom interaction mode. |
| `semanticLabel` | `String` | `'Word Cloud chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- You want a **first look at text**: survey answers, support tickets, review titles, search queries. It tells you what the pile is about.
- The audience is general and the goal is to make a theme visible, not to make a case. A cloud makes a good cover for a report.
- You have pre-counted terms, perhaps with a group such as sentiment or product line, and want to see how different groups use different words.

### When to Avoid

- The numbers matter. Longer words look bigger at the same size, and the reader cannot tell 412 from 380. Use a sorted bar chart.
- You need to compare two clouds. Sizes are relative to each cloud's own maximum, so a big word in one is not a big word in the other.
- Your text has not been cleaned. Raw counts are topped by "the", "and" and "of", which makes for a very accurate and very dull picture.
- The order matters. A cloud has no axis and no sequence, so it cannot show change over time.

## Reading & Practical Tips

- Look at the biggest words first: the layout puts them in the middle, and they are the most frequent terms.
- Notice the second tier. Often the interesting words are two or three sizes down, once the obvious ones are out of the way.
- If words are coloured by group, use the legend to see which group a colour is and click to hide a group. The rest re-pack and re-scale.
- Hover a word for its exact weight. Do not trust the size to tell you that.
- **Size is a square-root scale.** Doubling a weight does not double the font. Sizes are rank-like, so two words can look similar while differing by a lot.
- **Long words look more important.** A word with eleven letters covers more ink than one with three even at the same weight. This is built into the chart type.
- **Words can be dropped.** After the 120-word limit (change with `max_words`), and for any word that does not find a free spot. A missing word is not a word with weight zero.
- **Stop words and duplicates.** Pass counted, cleaned terms. "Run", "runs" and "running" are three words unless you merge them before counting.
- **Colour means nothing without a group.** In ungrouped clouds the colours cycle by rank. Do not read a pattern into them.

## Related Charts

- [Treemap Force](../../hybrid/treemap-force/): When your terms belong to groups and you want sizes that can actually be compared, with links between them.
- [Sunburst](../../diagram/sunburst/): When terms form a hierarchy such as category, subcategory and keyword.
- [Waffle](../../matrix/waffle/): When a few categories matter and you want the reader to count, not guess.

