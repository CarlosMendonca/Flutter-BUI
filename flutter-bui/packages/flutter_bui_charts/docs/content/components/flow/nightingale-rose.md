---
title: "Nightingale Rose"
weight: 58
description: "A polar bar chart: one wedge per period or direction, stacked by cause, with area that follows the value."
---

**Derived Chart · #58** · Family: [Flow, Tree & Profile Charts](../) · Widget: `BuiNightingaleRose` · **10 runnable examples**

A polar bar chart: one wedge per period or direction, stacked by cause, with area that follows the value.

{{< flutter-stage id="chart-stage" route="/chart/nightingale-rose?variant=0" height="460px" title="Nightingale Rose" subtitle="Causes of death" >}}

## Overview

In 1858 [Florence Nightingale](https://en.wikipedia.org/wiki/Florence_Nightingale) had a problem that was not medical. The British Army had lost far more men to disease in the Crimean War than to the enemy, and the people who could change that, ministers and committee members, did not read tables. She drew them a picture instead: a ring of wedges, one for each month, with the area of each wedge standing for the number of deaths. The big blue wedges were deaths from preventable disease, and they dwarfed everything else.

She called them wedges. History has called them coxcombs, polar area diagrams and, most often, Nightingale roses. Whatever the name, the form is a bar chart bent around a circle. Each period gets a sector, the sectors stack from the centre outward by cause, and because the circle is the natural shape of a year or a day or a compass, the picture shows the cycle as well as the size.

A rose is for data that repeats. Twelve months, twenty-four hours, eight wind directions: things that come back to where they started. Put those on a line and you cut the cycle at an arbitrary point. Wrap them around a circle and January sits next to December, which is the only honest place for it.

Rows are stacked outwards in each sector. Each wedge's area follows its value: the radius grows with the square root, as in Nightingale's original. It shares the polar painter, legend and tooltip with `<Spider>`.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (10)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Causes of death" subtitle="Florence Nightingale's 1854–55 data: wedge area, not radius, grows with deaths; hover a month." route="/chart/nightingale-rose?variant=0" open="true" >}}
Florence Nightingale's 1854–55 data: wedge area, not radius, grows with deaths; hover a month.

```dart
BuiNightingaleRose<Cause>(
  data: BuiDataset.list(crimeaCauses),
  sectors: const ['Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', 'Jan', 'Feb', 'Mar'],
  name: (c) => c.name,
  value: (c, month) => c.deaths[month],
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="One cause" subtitle="Deaths from disease alone, lighter and without a legend." route="/chart/nightingale-rose?variant=1" >}}
Deaths from disease alone, lighter and without a legend.

```dart
BuiNightingaleRose<Cause>(
  data: BuiDataset.list([crimeaCauses.first]),
  sectors: crimeaMonths,
  name: (c) => c.name,
  value: (c, month) => c.deaths[month],
  levels: 3,
  fillOpacity: 0.6,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="Dense rings" subtitle="Eight grid rings and solid wedges." route="/chart/nightingale-rose?variant=2" >}}
Eight grid rings and solid wedges.

```dart
BuiNightingaleRose<Cause>(
  data: BuiDataset.list(crimeaCauses),
  sectors: crimeaMonths,
  name: (c) => c.name,
  value: (c, month) => c.deaths[month],
  levels: 8,
  fillOpacity: 1.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="Monthly rainfall" subtitle="Three climates stacked per month, with the legend on the right." route="/chart/nightingale-rose?variant=3" >}}
Three climates stacked per month, with the legend on the right.

```dart
BuiNightingaleRose<Series>(
  data: BuiDataset.list(rainfallByCity),
  sectors: calendarMonths,
  name: (s) => s.name,
  value: (s, month) => s.values[month],
  legend: const BuiLegendConfig.list(placement: BuiLegendPlacement.right),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Home energy" subtitle="Heating, cooling and lighting through the year." route="/chart/nightingale-rose?variant=4" >}}
Heating, cooling and lighting through the year.

```dart
BuiNightingaleRose<Series>(
  data: BuiDataset.list(homeEnergy),
  sectors: calendarMonths,
  name: (s) => s.name,
  value: (s, month) => s.values[month],
  levels: 5,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="Weekday visits" subtitle="Seven wedges for web and app traffic." route="/chart/nightingale-rose?variant=5" >}}
Seven wedges for web and app traffic.

```dart
BuiNightingaleRose<Series>(
  data: BuiDataset.list(weekdayTraffic),
  sectors: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  name: (s) => s.name,
  value: (s, day) => s.values[day],
  fillOpacity: 0.7,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="Seasonal sales" subtitle="Four wedges, one per season." route="/chart/nightingale-rose?variant=6" >}}
Four wedges, one per season.

```dart
BuiNightingaleRose<Series>(
  data: BuiDataset.list(seasonalSales),
  sectors: const ['Spring', 'Summer', 'Autumn', 'Winter'],
  name: (s) => s.name,
  value: (s, season) => s.values[season],
  levels: 3,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Fixed maximum" subtitle="The rim fixed at a stacked total of 500." route="/chart/nightingale-rose?variant=7" >}}
The rim fixed at a stacked total of 500.

```dart
BuiNightingaleRose<Cause>(
  data: BuiDataset.list(crimeaCauses),
  sectors: crimeaMonths,
  name: (c) => c.name,
  value: (c, month) => c.deaths[month],
  max: 500.0,
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="No tooltip" subtitle="Hovering a wedge shows nothing." route="/chart/nightingale-rose?variant=8" >}}
Hovering a wedge shows nothing.

```dart
BuiNightingaleRose<Cause>(
  data: BuiDataset.list(crimeaCauses),
  sectors: crimeaMonths,
  name: (c) => c.name,
  value: (c, month) => c.deaths[month],
  tooltip: const BuiTooltipConfig.hidden(),
)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Emergency calls" subtitle="Eight three-hour blocks, solid wedges and no legend." route="/chart/nightingale-rose?variant=9" >}}
Eight three-hour blocks, solid wedges and no legend.

```dart
BuiNightingaleRose<Series>(
  data: BuiDataset.list(emergencyCalls),
  sectors: const ['00–03', '03–06', '06–09', '09–12', '12–15', '15–18', '18–21', '21–24'],
  name: (s) => s.name,
  value: (s, block) => s.values[block],
  levels: 2,
  fillOpacity: 1.0,
  legend: const BuiLegendConfig.hidden(),
)
```
{{< /flutter-variant >}}

## API Reference (`BuiNightingaleRose`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data` | `BuiDataset<T>` | *required* | Input dataset (`BuiDataset` or typed series rows) plotted by the chart. |
| `sectors` | `List<String>` | *required* | Configures sectors. |
| `name` | `String Function(T row)` | *required* | Callback or accessor for name. |
| `value` | `double Function(T row, int sectorIndex)` | *required* | Callback or accessor for value. |
| `max` | `double?` | `null` | Upper bound override for the value domain. |
| `levels` | `int` | `4` | Configures levels. |
| `fillOpacity` | `double` | `0.85` | Opacity applied to filled areas, bubbles, or shaded marks (`0.0` to `1.0`). |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `semanticLabel` | `String` | `'Nightingale Rose chart'` | Accessible label announced to screen readers via Flutter `Semantics`. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |

## Design Guidance

### When to Use

- The categories are **cyclic**: months, hours of the day, days of the week, compass directions. The wrap-around is the point.
- You want a composition inside each period too, such as deaths by cause, sales by channel, rainfall by storm type.
- You have between six and twenty-four sectors. Fewer is a pie. More is a hedgehog.
- Your audience is more likely to remember a picture than a table, and the story is about a cause that grows and shrinks through the cycle.

### When to Avoid

- The categories are not cyclic. Use a bar chart: it is easier to read and does not pretend the first and last are neighbours.
- You need accurate comparison between sectors. Lengths on a radial layout are harder to judge than lengths on a straight baseline.
- There is one wedge much bigger than the rest. Because the radius is a square root, it compresses the large values, which is honest and sometimes disappointing.
- You have many series. Beyond four or five, stacked wedges become a shuffle of thin slices.

## Reading & Practical Tips

- Find the starting sector and its direction. The sectors are in the order you gave them, going once round the circle.
- Judge each wedge by its *area*. Do not compare radii directly: a wedge that reaches twice as far holds about four times the value.
- Read the stack from the centre outward. The innermost colour is the first series. Its share of a sector is easiest to judge because everything else stacks on it.
- Look for the sectors that jut out. Those are the peaks of the cycle, and the colours show what causes them.
- Hover a sector for its values. Click a legend entry to hide a series or isolate one.
- **Read area, not radius.** Because radius is the square root of the stacked value, a wedge that is twice the value is about 1.4 times as long. Judge by area.
- **Series order changes the look.** The first series is innermost and easiest to measure. Put the one you care most about first.
- **Equal radius steps, not equal value steps.** The faint rings are evenly spaced in radius. They are a guide, not a scale, so use hover for numbers.
- **Negative and zero values are not drawn.** Only finite positive values make a wedge.
- **Default max follows the tallest sector.** If you compare two roses, set `max` yourself so they share a scale.

## Related Charts

- [Spider](../../flow/spider/): When the spokes are not a cycle and you want to compare profiles, not stack causes.
- [Sunburst](../../diagram/sunburst/): When the stack inside each wedge is itself a hierarchy.
- [Mekko](../../diagram/mekko/): When the periods are not cyclic and you want area to carry the answer in a rectangle.

