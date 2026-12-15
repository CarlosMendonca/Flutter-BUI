---
title: "Core Charting Primitives"
linkTitle: "Primitives"
weight: 2
description: "Shared Cartesian scaffolds, crosshair & tooltip overlays, interactive legends, empty/error states, vector icons, vector scene views, and chart theme scopes."
sidebar:
  open: false
---

All 80 charts in `flutter_bui_charts` are built atop these **8 reusable charting primitives**, which are also exported directly so you can craft custom studio visualizations with full Blender Dark/Light parity, zoom/pan, legends, and accessibility.

{{< cards cols="2" >}}
  {{< card link="bui-cartesian-chart-scaffold/" title="BuiCartesianChartScaffold" subtitle="Reusable Cartesian scaffold wiring axes, gridlines, clipped plotting, zoom/pan, legends, and Semantics." >}}
  {{< card link="bui-chart-crosshair-and-tooltip-overlay/" title="BuiChartCrosshairAndTooltipOverlay" subtitle="Non-interactive overlay rendering crosshairs, drag marquees, and quadrant-aware Blender tooltips." >}}
  {{< card link="bui-chart-legend/" title="BuiChartLegend" subtitle="Interactive list and table legend with click-to-isolate, Ctrl+Click multi-toggle, and summary calculations." >}}
  {{< card link="bui-chart-empty-state/" title="BuiChartEmptyState" subtitle="Centered theme-aware empty-dataset placeholder with screen-reader Semantics." >}}
  {{< card link="bui-chart-error-state/" title="BuiChartErrorState" subtitle="Centered validation warning state pairing triangleAlert stroke icon with muted typography." >}}
  {{< card link="bui-chart-control-icon/" title="BuiChartControlIcon" subtitle="All 22 crisp 24×24 vector stroke control icons ported from BUI Charts." >}}
  {{< card link="bui-scene-view/" title="BuiSceneView" subtitle="Vector scene renderer for non-Cartesian diagrams with polygons, labels, hover notes, and camera zoom." >}}
  {{< card link="bui-chart-theme-scope/" title="BuiChartThemeScope" subtitle="InheritedWidget subtree override supplying custom BuiChartThemeData and JSON-parsed palettes." >}}
{{< /cards >}}
