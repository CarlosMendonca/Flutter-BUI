---
title: BuiLayoutDocument & Nodes
weight: 1
description: "Immutable BuiLayoutDocument, BuiSplitNode, BuiPanelNode, BuiStageNode, floating/hidden records, sanitization, and rect clamping."
---

`BuiLayoutDocument` is the immutable root data structure representing an entire workspace: its docked fractal tree (`root`), z-ordered `floating` panels, `hidden` panels with typed `BuiRestoreTarget`s, `views` metadata map (`Map<String, BuiViewInstance>`), and serialized `navigation` state (`BuiNavigationState`).

## Live Document Tree Inspector

Resize dividers, reorder tabs, float, or hide panels on the left and watch the live `BuiSplitNode` / `BuiStageNode` / `BuiPanelNode` hierarchy and normalized `weights` update on the right.

{{< flutter-preview route="/layout-model/tree-inspector" height="380px" title="Live BuiLayoutDocument Tree Inspector" mode="auto" >}}
```dart
final doc = BuiLayoutDocument(
  schema: BuiLayoutDocument.currentSchema,
  version: '1.0',
  root: BuiSplitNode(
    id: 'root',
    axis: BuiSplitAxis.x,
    weights: const <double>[0.3, 0.7],
    children: <BuiLayoutNode>[
      BuiPanelNode(
        id: 'left',
        views: const <String>['files'],
        selected: 'files',
      ),
      BuiStageNode(
        id: 'stage',
        child: BuiPanelNode(
          id: 'docs',
          views: const <String>['main.dart'],
          selected: 'main.dart',
        ),
      ),
    ],
  ),
  views: const <String, BuiViewInstance>{
    'files': BuiViewInstance(type: 'files', title: 'Files'),
    'main.dart': BuiViewInstance(type: 'editor', title: 'main.dart'),
  },
);
```
{{< /flutter-preview >}}

## Sanitization & `BuiPanelRect` Clamping

`sanitizeLayoutDocument(doc, isKnownType: ...)` (exported from `package:flutter_bui_panels/layout_ops.dart`) repairs untrusted or legacy documents by pruning unknown view types, duplicate panel/view IDs, empty panels, extra stages, and orphaned view records—while `clampFloatRect` guarantees every floating panel stays reachable inside `[0, 1]`.

{{< flutter-preview route="/layout-model/sanitize-and-rect" height="340px" title="Document Sanitization & Float Rect Clamping" mode="click" >}}
```dart
import 'package:flutter_bui_panels/layout_ops.dart';

final repaired = sanitizeLayoutDocument(
  untrustedDoc,
  isKnownType: (type) => registeredTypes.containsKey(type),
);

final safeRect = clampFloatRect(
  const BuiPanelRect(x: 1.4, y: -0.3, w: 0.4, h: 0.3),
);
```
{{< /flutter-preview >}}

## API Parameters

### `BuiLayoutDocument`

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `schema` | `int` | `BuiLayoutDocument.currentSchema` (`1`) | Wire schema integer checked on persistence load. |
| `version` | `String?` | `null` | Optional application layout version string for invalidating incompatible saved layouts. |
| `root` | `BuiLayoutNode?` | `null` | Root docked tree node (`BuiSplitNode`, `BuiPanelNode`, or `BuiStageNode`), or `null` when empty. |
| `floating` | `List<BuiFloatingPanel>` | `const []` | Z-ordered floating panels (`panel`, `rect`, `z`, `layer`). |
| `hidden` | `List<BuiHiddenPanel>` | `const []` | Hidden panels paired with a `BuiRestoreTarget` (`BuiRestoreDocked`, `BuiRestoreTab`, or `BuiRestoreFloating`). |
| `views` | `Map<String, BuiViewInstance>` | `const {}` | Canonical table mapping view IDs to `{ type, params, title }`. |
| `navigation` | `BuiNavigationState?` | `null` | Optional serialized camera framing leaves and saved `BuiFraming` presets. |

### Sealed `BuiLayoutNode` Subtypes

| Subtype | Parameters | Description |
| :--- | :--- | :--- |
| `BuiSplitNode` | `required id`, `required axis` (`BuiSplitAxis.x` / `.y`), `required weights`, `required children` | Proportional split container exposing normalized `ratios` summing to `1.0`. |
| `BuiPanelNode` | `required id`, `required views`, `required selected` | Tabbed leaf container holding ordered view IDs and the active `selected` (`activeView`) ID. |
| `BuiStageNode` | `required id`, `child` (`BuiLayoutNode?`) | Persistent central stage that remains in the tree even when `child == null`. |

### `BuiPanelRect`

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `x` | `double` | *(required)* | Left coordinate (normalized `0.0..1.0` or logical pixels depending on space). |
| `y` | `double` | *(required)* | Top coordinate. |
| `w` | `double` | *(required)* | Width; exposes `right`, `centerX`, `contains(px, py)`, `inset(delta)`, `lerp(to, t)`, and `approxEquals`. |
| `h` | `double` | *(required)* | Height; exposes `bottom`, `centerY`, `center`, `lo(axis)`, and `len(axis)`. |
