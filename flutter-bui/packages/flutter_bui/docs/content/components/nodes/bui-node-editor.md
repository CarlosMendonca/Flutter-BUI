---
title: BuiNodeEditor
weight: 1
description: "BuiNodeEditor ports Blender's space_node (bk_cls_nodeeditor in kit_nodes.c)."
---

`BuiNodeEditor` ports Blender's `space_node` (`bk_cls_nodeeditor` in `kit_nodes.c`). It renders a `theme.nodeBack` infinite canvas with a 3-level zooming View2D dot grid (`0.15x..4.0x`), 24-segment cubic Bezier noodles with socket-color gradients, all 16 `BuiNodeClass` header colors, all 24 `BuiSocketType` colors/shapes, and interactive inline controls on unlinked input sockets.

## Blender Interaction Parity

- **Canvas navigation**: Middle-drag / `Space+LMB` pan, scroll wheel / `Ctrl+MMB` zoom around cursor, `Home`/`F` frame all.
- **Graph editing**: Multi-node move (`Ctrl` grid snap), dashed marquee box-select, magnetic socket link & unplug re-routing, and **`Ctrl+RMB` (`Alt+RMB`) Red Knife Link-Cut**.
- **Shortcuts**: `A` select all, `Alt+A` deselect, `H` collapse, `M` mute, `X`/`Delete` remove selected, plus full `BuiUndoStack` integration.

## Variations

### Principled Shader Node Graph

Drag nodes, rewire Bezier noodles between sockets, scrub inline unlinked `defaultValue` sliders, or zoom with the scroll wheel.

{{< flutter-preview route="/nodes/bui-node-editor/shader-graph" height="380px" title="BuiNodeEditor — Principled Shader Node Graph" mode="auto" >}}
```dart
BuiNodeEditor(
  nodes: nodes,
  links: links,
  initialZoom: 0.9,
  onNodesChanged: (List<BuiGraphNode> n) => setState(() => nodes = n),
  onLinksChanged: (List<BuiNodeLink> l) => setState(() => links = l),
);
```
{{< /flutter-preview >}}

### Geometry Nodes Pipeline

Combine `BuiNodeClass.geometry` headers, teal `BuiSocketType.geometry` sockets, and increased `noodleCurving`.

{{< flutter-preview route="/nodes/bui-node-editor/geometry-nodes" height="360px" title="BuiNodeEditor — Geometry Nodes Pipeline" mode="click" >}}
```dart
BuiNodeEditor(
  nodes: geometryNodes,
  links: geometryLinks,
  initialZoom: 0.9,
  noodleCurving: 6.0,
  onNodesChanged: onNodes,
  onLinksChanged: onLinks,
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `nodes` | `List<BuiGraphNode>` | **required** | Nodes positioned in graph coordinates with `inputs`, `outputs`, and optional `customBody`. |
| `links` | `List<BuiNodeLink>` | `const <BuiNodeLink>[]` | Directed connections between output and input socket IDs. |
| `onNodesChanged` | `ValueChanged<List<BuiGraphNode>>?` | `null` | Called on node move, selection, collapse, mute, or deletion. |
| `onLinksChanged` | `ValueChanged<List<BuiNodeLink>>?` | `null` | Called when noodles are connected, unplugged, or knife-cut. |
| `onSocketValueChanged` | `void Function(String nodeId, String socketId, Object? value)?` | `null` | Called when an inline unlinked input socket value changes. |
| `initialZoom` | `double` | `1.0` | Starting View2D zoom scale. |
| `initialPan` | `Offset?` | `null` | Optional initial canvas pan offset. |
| `minZoom` | `double` | `0.15` | Minimum zoom factor. |
| `maxZoom` | `double` | `4.0` | Maximum zoom factor. |
| `noodleCurving` | `double` | `4.0` | Cubic Bezier tangent curvature (`0.0` = straight lines, `4.0`–`10.0` = Blender curves). |
| `enabled` | `bool` | `true` | Locks graph interaction when `false`. |
| `semanticLabel` | `String?` | `null` | Screen-reader region label. |
