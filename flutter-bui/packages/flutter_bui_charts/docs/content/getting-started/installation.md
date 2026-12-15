---
title: "Installation & Quick Start"
linkTitle: "Installation"
weight: 10
description: "Add flutter_bui_charts to your Flutter project and render interactive studio visualizations."
---

## Requirements

- **Flutter** `>= 3.44.0`
- **Dart** `^3.12.0`
- Works natively on **Linux, macOS, Windows, Web, Android, and iOS** with zero C/C++ FFI dependencies.

## Add Dependencies

Install both `flutter_bui` (theme & studio widget primitives) and `flutter_bui_charts`:

```bash
flutter pub add flutter_bui flutter_bui_charts
```

Or add them manually to `pubspec.yaml`:

```yaml
dependencies:
  flutter_bui: ^0.4.1
  flutter_bui_charts: ^0.4.1
```

## Minimal Example

Wrap your app in `BuiApp` (which supplies `BuiScope` theme and typography metrics) and render any chart widget directly:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

void main() {
  const samples = <(double, double, double)>[
    (1, 24, 18),
    (2, 31, 22),
    (3, 28, 25),
    (4, 42, 33),
    (5, 49, 39),
    (6, 46, 37),
  ];

  runApp(
    BuiApp(
      title: 'Telemetry',
      theme: BuiThemeData.dark(),
      home: Padding(
        padding: const EdgeInsets.all(16),
        child: BuiTrend<(double, double, double)>(
          data: BuiDataset.list(samples),
          x: (row) => row.$1,
          lineWidth: 2.0,
          fillOpacity: 0.14,
          series: <BuiTrendSeriesSpec<(double, double, double)>>[
            BuiTrendSeriesSpec(name: 'Throughput', y: (row) => row.$2),
            BuiTrendSeriesSpec(name: 'Baseline', y: (row) => row.$3),
          ],
        ),
      ),
    ),
  );
}
```

## Accessing the Canonical Registry

All **80 charts**, **867 runnable examples**, and **4 workspace dashboards** are also programmatically accessible via `BuiChartRegistry`:

```dart
// Look up any chart by URL slug and render its hero preview:
final spec = BuiChartRegistry.bySlug('time-series')!;
final widget = spec.buildHero(context);

// Or list all 11 families and their registered charts:
final scienceCharts = BuiChartRegistry.byFamily(BuiChartFamily.science);
```

## Zero Symbol Collisions with `flutter_bui`

`flutter_bui` and `flutter_bui_charts` can always be imported side by side without `hide` clauses:

- Chart `#9` is exported as `BuiHistogramChart` (distinct from `flutter_bui`'s `BuiHistogram` image scope).
- Chart `#15` models are exported as `BuiNodeGraphNode` and `BuiNodeGraphEdge` (distinct from `flutter_bui`'s `BuiGraphNode`).

## Next Steps

- Learn how palettes, themes, and custom JSON overrides work in [Theming & Palettes](../theming-and-palettes/).
- Browse the complete directory in [All 80 Charts](../all-80-charts/).
- Explore interactive multi-panel layouts in [Workspace Dashboards](../../components/dashboards/).
