---
title: "BuiChartLegend"
weight: 3
description: "Interactive list and table chart legend with click-to-isolate, Ctrl/Cmd+Click multi-toggle, sorting, and live summary calculations."
---

`BuiChartLegend` renders clickable series swatches in either compact **list** mode or aligned **table** mode with tabular summary columns (`min`, `mean`, `max`, `last`, `sum`, `count`, and more via `BuiCalcSet`). Clicking an item isolates that series; `Ctrl+Click` (`Cmd+Click` on macOS) toggles individual series in place.

{{< flutter-preview route="/primitive/bui-chart-legend?variant=0" height="340px" title="Interactive BuiChartLegend (List & Table Modes)" >}}
```dart
BuiChartLegend(
  config: BuiLegendConfig(
    mode: BuiLegendMode.table,
    wrap: true,
    calcs: BuiCalcSet.of(const <BuiCalc>[
      BuiCalc.min,
      BuiCalc.mean,
      BuiCalc.max,
      BuiCalc.last,
    ]),
  ),
  entries: <BuiLegendSeriesEntry>[
    BuiLegendSeriesEntry(
      index: 0,
      name: 'API Gateway',
      color: theme.colors.series(0),
      values: const <double>[18.4, 21.2, 24.8, 19.6, 22.1],
    ),
    BuiLegendSeriesEntry(
      index: 1,
      name: 'Auth Service',
      color: theme.colors.series(1),
      values: const <double>[8.2, 9.5, 11.1, 8.9, 9.7],
    ),
  ],
  onToggleSeries: (int index, {required bool append}) {
    // Isolate or toggle series visibility.
  },
)
```
{{< /flutter-preview >}}

## API Reference (`BuiChartLegend`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `config` | `BuiLegendConfig` | *required* | Configures `mode` (`list`, `table`, `hidden`), `placement` (`bottom`, `right`), `calcs`, `sortBy`, `sortDesc`, `width`, `limit`, and `wrap`. |
| `entries` | `List<BuiLegendSeriesEntry>` | *required* | Series swatches, names, hidden state, numeric values for calcs, and optional value formatter. |
| `onToggleSeries` | `void Function(int index, {required bool append})?` | `null` | Callback fired on tap (`append: false` to isolate, `append: true` when `Ctrl`/`Cmd` is held). |
