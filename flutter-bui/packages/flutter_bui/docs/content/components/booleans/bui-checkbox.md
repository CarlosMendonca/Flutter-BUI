---
title: BuiCheckbox
weight: 1
description: "BuiCheckbox ports theme.option checkboxes with immediate primary-press toggling and Blender's signature drag-toggle sweep."
---

`BuiCheckbox` ports `theme.option` checkboxes with immediate primary-press toggling and Blender's signature **drag-toggle sweep**: click one checkbox and drag vertically across siblings to set them all to the same state in a single undoable gesture.

## Blender Interaction Parity

- Use `BuiCheckbox.tristate` (or `mixed: true`) to render Blender's indeterminate dash for multi-object selection.
- Supports hover `Backspace` reset to `defaultValue`.

## Variations

### Drag-Sweep Checkboxes

Press on any Render Pass checkbox and drag vertically across the list to sweep-toggle them all at once.

{{< flutter-preview route="/booleans/bui-checkbox/drag-sweep" height="250px" title="BuiCheckbox — Drag-Sweep Checkboxes" mode="auto" >}}
```dart
BuiColumn(
  heading: 'Render Passes',
  children: <Widget>[
    BuiCheckbox(label: 'Combined', value: combined, onChanged: onCombined),
    BuiCheckbox(label: 'Z-Depth', value: zDepth, onChanged: onZDepth),
    BuiCheckbox(label: 'Normal', value: normal, onChanged: onNormal),
  ],
);
```
{{< /flutter-preview >}}

### Tristate & Mixed State

Use `BuiCheckbox.tristate` to summarize mixed child booleans with an indeterminate dash.

{{< flutter-preview route="/booleans/bui-checkbox/tristate" height="210px" title="BuiCheckbox — Tristate & Mixed State" mode="click" >}}
```dart
BuiCheckbox.tristate(
  label: 'All Selected Meshes',
  triValue: allState, // true, false, or null (mixed)
  onChanged: (bool? next) => setAll(next ?? true),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `value` | `bool` | **required** | Checked boolean state (use `triValue` in `BuiCheckbox.tristate`). |
| `onChanged` | `ValueChanged<bool>?` | `null` | Called on press or drag-sweep (`ValueChanged<bool?>?` in `.tristate`). |
| `label` | `String` | `''` | Label displayed to the right of the checkbox box. |
| `mixed` | `bool` | `false` | Renders the indeterminate dash state in the default constructor. |
| `defaultValue` | `bool` | `false` | Reset target restored on hover `Backspace`. |
| `enabled` | `bool` | `true` | Disables interaction when `false`. |
| `tooltip` | `String?` | `null` | Delayed Blender hover tooltip. |
