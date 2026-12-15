# Changelog

All notable changes to `flutter_bui_charts` will be documented in this file.

## 0.4.1

- Upgraded Flutter SDK target to `3.50.3` (Dart `3.14.3`, `environment: sdk: ^3.12.0`, `flutter: '>=3.44.0'`), updated dependencies (`flutter_bui: ^0.4.1`, `collection: ^1.19.1`, `meta: ^1.16.0`, `flutter_lints: ^6.0.0`), and removed deprecated `package:flutter/material.dart` imports so `flutter_bui_charts` depends purely on `package:flutter/widgets.dart`.
- Removed CocoaPods references from `example/macos/` (Swift Package Manager only).
- Synced upstream `BUI` reference submodule to `4037f759` and cleaned up `dart doc --validate-links` warnings and README links.

## 0.4.0

- Initial public `pub.dev` release of `flutter_bui_charts`, a 100% native Dart & Flutter port of BUI Charts with zero `libbui` C/C++ FFI dependencies.
- Added all 80 chart widgets (`7 Base` + `73 Derived`) across all 11 BUI Charts families (*Core*, *Finance*, *Quality*, *Category*, *Distribution*, *Matrix*, *Diagram*, *Flow/Tree/Profile*, *Hybrid*, *Science*, and *Earth & Lab Science*).
- Added `BuiChartRegistry` with all 867 deterministic runnable examples, 4 multi-panel workspace dashboards, 15 intent pickers (`kBuiChartIntents`), 10 domain collections (`kBuiChartDomains`), and editorial documentation specs (`BuiChartDocSpec`).
- Added dual-layer Blender Dark/Light + Catppuccin Mocha/Latte theming, 11 `BuiChartScheme` LUTs, custom JSON theme parsing, and all 38 `d3-scale-chromatic` `BuiHeatmapScheme` scientific palettes.
- Added scale, axis, reducer (`BuiCalc`), formatting (`BuiChartFormat`), threshold (`BuiThresholds`), value mapping (`BuiValueMappings`), hover focus dimming, crosshair popovers, legend filtering, zoom/pan, and `Semantics` accessibility support.
- Included the interactive 80-chart / 867-example Showcase App in `example/`.
