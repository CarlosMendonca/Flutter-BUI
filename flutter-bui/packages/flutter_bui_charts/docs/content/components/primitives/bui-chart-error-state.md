---
title: "BuiChartErrorState"
weight: 5
description: "Centered validation and domain-error placeholder pairing a warning stroke icon with accessible message text."
---

`BuiChartErrorState` renders a warning `BuiChartControlIconName.triangleAlert` glyph alongside an accessible validation message whenever chart input violates invariants (such as unsorted X values on `BuiTrend` or non-positive values on a logarithmic scale).

{{< flutter-preview route="/primitive/bui-chart-error-state?variant=0" height="240px" title="BuiChartErrorState" >}}
```dart
const BuiChartErrorState(
  message: 'Values must be in ascending order along the X axis.',
)
```
{{< /flutter-preview >}}

## API Reference (`BuiChartErrorState`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `message` | `String` | *required* | Validation or error message rendered next to the warning triangle icon and announced via `Semantics`. |
