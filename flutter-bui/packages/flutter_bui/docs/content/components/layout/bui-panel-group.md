---
title: BuiPanelGroup
weight: 7
description: "BuiPanelGroup coordinates sibling BuiPanel widgets to provide two signature Blender Properties Editor behaviors."
---

`BuiPanelGroup` coordinates sibling `BuiPanel` widgets to provide two signature Blender Properties Editor behaviors: **`Ctrl+Click` solo-expand** (expanding one panel while collapsing all siblings) and **drag-grip reordering** via `onReorder`.

## Blender Interaction Parity

- Dragging the `2×4` right-hand grip dots highlights the target drop slot and invokes `onReorder(oldIndex, newIndex)`.
- Clicking and sweeping vertically across panel headers toggles multiple panels in one pointer gesture.

## Variations

### Drag-Reorder & Ctrl+Click Solo

Reorder panels by their right-hand grip dots or `Ctrl+Click` any header to solo-expand.

{{< flutter-preview route="/layout/bui-panel-group/solo-and-reorder" height="300px" title="BuiPanelGroup — Drag-Reorder & Ctrl+Click Solo" mode="auto" >}}
```dart
BuiPanelGroup(
  onReorder: (int oldIndex, int newIndex) {
    setState(() {
      final item = order.removeAt(oldIndex);
      order.insert(newIndex, item);
    });
  },
  children: <Widget>[
    for (final title in order)
      BuiPanel(key: ValueKey<String>(title), title: title, children: const <Widget>[]),
  ],
);
```
{{< /flutter-preview >}}

### Compact Properties Stack

Tighten inter-panel `spacing` and start secondary sections collapsed with `defaultCollapsed: true`.

{{< flutter-preview route="/layout/bui-panel-group/compact-stack" height="260px" title="BuiPanelGroup — Compact Properties Stack" mode="click" >}}
```dart
const BuiPanelGroup(
  spacing: 2,
  children: <Widget>[
    BuiPanel(title: 'Output Format', children: <Widget>[BuiLabel(text: 'OpenEXR MultiLayer')]),
    BuiPanel(title: 'Color Management', defaultCollapsed: true, children: <Widget>[BuiLabel(text: 'AgX')]),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `children` | `List<Widget>` | **required** | List of `BuiPanel` widgets managed by the group. |
| `spacing` | `double?` | `null` (`metrics.spaceY`) | Vertical gap between adjacent panels. |
| `padding` | `EdgeInsetsGeometry?` | `null` | Optional outer padding around the stack. |
| `onReorder` | `void Function(int oldIndex, int newIndex)?` | `null` | Callback invoked when the user drags a panel grip to a new index. |
| `enabled` | `bool` | `true` | Disables all panels in the group when `false`. |
