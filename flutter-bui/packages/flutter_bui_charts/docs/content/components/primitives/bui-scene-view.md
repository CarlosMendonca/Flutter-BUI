---
title: "BuiSceneView"
weight: 7
description: "Interactive vector scene engine powering non-Cartesian diagrams with polygons, polylines, labels, hover notes, legends, and camera zoom."
---

`BuiSceneView` is the shared vector scene renderer behind radial, geographic, network, and diagram charts. Supply a pure `layout(BuiSceneFrame)` callback returning a `BuiChartScene` of filled polygons (`BuiSceneShape.filled`), polylines (`BuiSceneShape.line`), labels (`BuiSceneLabel`), and hover tooltips (`BuiSceneNote`) — `BuiSceneView` handles hit-testing, click focus, legend isolation, wheel/marquee camera zoom, double-click reset, and `Semantics`.

{{< flutter-preview route="/primitive/bui-scene-view?variant=0" height="380px" title="BuiSceneView Interactive Vector Scene" >}}
```dart
BuiSceneView(
  groups: const <String>['Compute', 'Storage', 'Network'],
  clickable: true,
  zoom: BuiSceneZoomMode.wheelAndDrag,
  semanticLabel: 'Vector scene view demonstration',
  layout: (BuiSceneFrame frame) {
    final scene = BuiChartScene();
    final tipIdx = scene.addNote(
      BuiSceneNote.simple(
        title: 'Compute',
        accent: frame.ink.colors.series(0),
        rows: [(frame.ink.colors.series(0), 'Share', '42%')],
      ),
    );
    scene.shapes.add(
      BuiSceneShape.filled(hexPolygonPoints, frame.ink.colors.series(0), tip: tipIdx),
    );
    scene.addLabel('Compute', centerOffset, align: TextAlign.center, color: frame.ink.text);
    return scene;
  },
)
```
{{< /flutter-preview >}}

## API Reference (`BuiSceneView`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `layout` | `BuiChartScene Function(BuiSceneFrame frame)` | *required* | Builds the vector shapes, labels, and tooltip notes for the current viewport size, theme ink, hidden groups, and focus index. |
| `groups` | `List<String>` | `const <String>[]` | Named legend groups supporting click-to-isolate and `Ctrl+Click` toggling. |
| `groupColors` | `List<Color>?` | `null` | Optional explicit colors overriding `chartTheme.colors.series(i)` for legend groups. |
| `legend` | `BuiLegendConfig?` | `null` | Legend configuration (defaults to `BuiLegendConfig.list()` when `groups` is non-empty). |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Popover tooltip configuration for hovered `BuiSceneNote` entries. |
| `clickable` | `bool` | `false` | Enables clicking a shape to toggle `frame.focus` for highlight/drill-down. |
| `zoom` | `BuiSceneZoomMode` | `BuiSceneZoomMode.off` | Camera interaction mode (`off`, `wheel`, or `wheelAndDrag`). |
| `uniformZoom` | `bool` | `true` | Keeps X and Y camera zoom factors uniform when framing a marquee selection. |
| `semanticLabel` | `String` | `'Chart'` | Accessible region label announced to screen readers. |
| `semanticSummary` | `String?` | `null` | Optional high-level summary value attached to the chart's semantics node. |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external controller sharing hover, camera, focus, and hidden series state. |
| `isEmpty` | `bool` | `false` | Displays `BuiChartEmptyState(message: emptyMessage)` when `true`. |
| `emptyMessage` | `String` | `'No data'` | Placeholder message shown when `isEmpty` is `true`. |
