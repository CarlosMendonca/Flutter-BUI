---
title: BuiLayoutBuilder DSL
weight: 2
description: "Fluent BuiLayoutBuilder DSL (row, column, split, stage, panel, view, float) for authoring validated schema-v1 workspace documents."
---

`BuiLayoutBuilder` provides a concise, readable Dart DSL (`row`, `column`, `split`, `stage`, `panel`, `view`, `float`, and `createDocument`) for assembling normalized `BuiLayoutDocument` trees with deterministic auto-generated view IDs (`<type>-1`, `<type>-2`, ...) and compile-time structural validation.

## Building Multi-Preset Layouts with `BuiLayoutBuilder`

Switch between three presets compiled directly with `BuiLayoutBuilder.createDocument(...)`: **IDE Workbench**, **Studio 4-Quad**, and **Stage + Floating Inspector**.

{{< flutter-preview route="/layout-builder/presets" height="380px" title="BuiLayoutBuilder Layout Presets" mode="auto" >}}
```dart
final doc = BuiLayoutBuilder.createDocument(
  version: 'ide-v1',
  root: BuiLayoutBuilder.row(
    id: 'root-row',
    weights: const <double>[1.0, 2.5, 1.1],
    children: <BuiLayoutSpec>[
      BuiLayoutBuilder.view('files', id: 'files'),
      BuiLayoutBuilder.column(
        weights: const <double>[3.0, 1.2],
        children: <BuiLayoutSpec>[
          BuiLayoutBuilder.stage(
            child: BuiLayoutBuilder.panel(
              id: 'docs',
              selected: 0,
              views: <BuiViewSpec>[
                BuiLayoutBuilder.view('editor', id: 'main.dart', title: 'main.dart'),
                BuiLayoutBuilder.view('editor', id: 'theme.dart', title: 'theme.dart'),
              ],
            ),
          ),
          BuiLayoutBuilder.view('console', id: 'console'),
        ],
      ),
      BuiLayoutBuilder.view('inspector', id: 'inspector'),
    ],
  ),
);
```
{{< /flutter-preview >}}

## Structural Validation (`BuiLayoutError`)

`BuiLayoutBuilder.createDocument` validates structural invariants up front and throws a typed `BuiLayoutError` with `BuiLayoutErrorKind` when a blueprint contains a `duplicateView`, `multipleStages`, or a `nestedStage`.

{{< flutter-preview route="/layout-builder/validation" height="320px" title="BuiLayoutError Structural Validation" mode="click" >}}
```dart
try {
  BuiLayoutBuilder.createDocument(
    root: BuiLayoutBuilder.row(
      children: <BuiLayoutSpec>[
        BuiLayoutBuilder.stage(),
        BuiLayoutBuilder.stage(), // throws BuiLayoutErrorKind.multipleStages
      ],
    ),
  );
} on BuiLayoutError catch (error) {
  debugPrint('${error.kind}: $error');
}
```
{{< /flutter-preview >}}

## API Reference

### `BuiLayoutBuilder` Static Helpers

| Method | Parameters | Default | Description |
| :--- | :--- | :--- | :--- |
| `view(type, ...)` | `String type`, `{String? id, Object? params, String? title}` | `id: null, params: null, title: null` | Creates a `BuiViewSpec`; auto-assigns `<type>-N` if `id` is omitted. |
| `panel(...)` | `{required List<BuiViewSpec> views, String? id, int? selected}` | `id: null, selected: 0` | Creates a tabbed `BuiPanelSpec`. |
| `split(...)` | `{required BuiSplitAxis axis, required List<BuiLayoutSpec> children, String? id, List<double>? weights}` | `weights: equal 1.0` | Creates a `BuiSplitSpec` along `axis`. |
| `row(...)` | `{required List<BuiLayoutSpec> children, String? id, List<double>? weights}` | `weights: equal 1.0` | Shorthand for `split(axis: BuiSplitAxis.x, ...)`. |
| `column(...)` | `{required List<BuiLayoutSpec> children, String? id, List<double>? weights}` | `weights: equal 1.0` | Shorthand for `split(axis: BuiSplitAxis.y, ...)`. |
| `stage(...)` | `{String? id, BuiLayoutSpec? child}` | `id: 'stage', child: null` | Creates a persistent `BuiStageSpec` (at most one per document, never nested). |
| `float(...)` | `{required BuiPanelSpec panel, required BuiPanelRect rect, BuiFloatingLayer? layer}` | `layer: BuiFloatingLayer.overlay` | Creates a `BuiFloatSpec` clamped via `clampFloatRect`. |
| `createDocument(...)` | `{BuiLayoutSpec? root, List<BuiFloatSpec> floating = const [], String? version}` | `floating: const []` | Compiles, validates, and normalizes a complete `BuiLayoutDocument`. |

### `BuiLayoutErrorKind`

| Value | Trigger |
| :--- | :--- |
| `BuiLayoutErrorKind.duplicateView` | Two views in `root` or `floating` declare the same explicit `id`. |
| `BuiLayoutErrorKind.multipleStages` | More than one `BuiStageSpec` appears in `root`. |
| `BuiLayoutErrorKind.nestedStage` | A `BuiStageSpec` is nested inside another `BuiStageSpec`. |
