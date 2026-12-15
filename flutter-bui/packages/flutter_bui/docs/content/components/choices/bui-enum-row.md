---
title: BuiEnumRow
weight: 2
description: "BuiEnumRow ports Blender's theme.radio segmented enum bar with pixel-snapped stitching, vertical stacking, and single- or multi-select modes."
---

`BuiEnumRow` ports Blender's `theme.radio` segmented enum bar with cumulative integer pixel snapping, optional vertical stacking (`vertical: true`), compact `iconOnly: true` strips, and both single-select (`value` / `onChanged`) and multi-select bitflag (`multiSelect: true`, `selectedValues` / `onMultiChanged`) modes.

## Blender Interaction Parity

- Supports hover `Ctrl+Wheel` cycling in single-select mode and `Backspace` reset to `defaultValue`.
- Eliminates fractional seams between segments via `BuiCorners.snapAlignedSpans`.

## Variations

### Horizontal Segmented Selector

Classic single-select Blender Transform Orientation strip.

{{< flutter-preview route="/choices/bui-enum-row/horizontal-single" height="190px" title="BuiEnumRow — Horizontal Segmented Selector" mode="auto" >}}
```dart
BuiEnumRow(
  label: 'Transform Orientation',
  items: const <String>['Global', 'Local', 'Normal', 'Gimbal'],
  value: space,
  onChanged: (int idx) => setState(() => space = idx),
);
```
{{< /flutter-preview >}}

### Multi-Select & Icon-Only Strip

Toggle multiple Mirror Axes with `multiSelect: true`, or build an icon-only Viewport Shading pill strip.

{{< flutter-preview route="/choices/bui-enum-row/multi-select-icons" height="220px" title="BuiEnumRow — Multi-Select & Icon-Only Strip" mode="click" >}}
```dart
BuiEnumRow(
  label: 'Mirror Axes',
  items: const <String>['X', 'Y', 'Z'],
  multiSelect: true,
  selectedValues: axes,
  onMultiChanged: (Set<int> next) => setState(() => axes = next),
);
```
{{< /flutter-preview >}}

### Vertical Stitched Enum Stack

Set `vertical: true` for stacked enum lists such as Light Type selectors.

{{< flutter-preview route="/choices/bui-enum-row/vertical-stack" height="240px" title="BuiEnumRow — Vertical Stitched Enum Stack" mode="click" >}}
```dart
BuiEnumRow(
  label: 'Light Type',
  items: const <String>['Point', 'Sun', 'Spot', 'Area'],
  vertical: true,
  value: lightType,
  onChanged: (int v) => setState(() => lightType = v),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Optional heading/prefix label. |
| `items` | `List<String>` | **required** | Ordered segment labels (also used for accessibility tooltips in `iconOnly` mode). |
| `value` | `int` | `0` | Active index in single-select mode. |
| `selectedValues` | `Set<int>?` | `null` | Set of active indices when `multiSelect` is `true`. |
| `onChanged` | `ValueChanged<int>?` | `null` | Called with the picked index in single-select mode. |
| `onMultiChanged` | `ValueChanged<Set<int>>?` | `null` | Called with the updated index set when `multiSelect` is `true`. |
| `icons` | `List<Object?>?` | `null` | Optional per-segment icons. |
| `vertical` | `bool` | `false` | Stacks segments vertically with `top`/`bottom` stitching when `true`. |
| `iconOnly` | `bool` | `false` | Hides text labels and displays icons only. |
| `multiSelect` | `bool` | `false` | Allows multiple segments to stay active simultaneously. |
| `defaultValue` | `int` | `0` | Default index restored on hover `Backspace`. |
| `enabled` | `bool` | `true` | Disables selection when `false`. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
