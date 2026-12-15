---
title: "BuiChartEmptyState"
weight: 4
description: "Centered theme-aware empty-dataset placeholder with screen-reader Semantics."
---

`BuiChartEmptyState` displays a centered muted status message using the active `BuiChartTheme` typography and scale whenever a dataset or filter returns zero plottable rows.

{{< flutter-preview route="/primitive/bui-chart-empty-state?variant=0" height="240px" title="BuiChartEmptyState" >}}
```dart
const BuiChartEmptyState(
  message: 'No metrics matched filter "region=eu-west-1" in the last 15m.',
)
```
{{< /flutter-preview >}}

## API Reference (`BuiChartEmptyState`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `message` | `String` | `'No data'` | Centered muted placeholder text exposed to both visual layout and `Semantics`. |
