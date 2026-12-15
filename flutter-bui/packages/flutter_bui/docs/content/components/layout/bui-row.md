---
title: BuiRow
weight: 2
description: "BuiRow ports uiLayout::row (bk_cls_row in kit_widgets.c)."
---

`BuiRow` ports `uiLayout::row` (`bk_cls_row` in `kit_widgets.c`). Standard children share horizontal space equally (`weight: 1.0`), while compact controls like `BuiIconButton` and `BuiDecorator` (or explicit `BuiWeighted(weight: 0)`) keep their intrinsic width.

## Blender Interaction Parity

- Uses `BuiCorners.snapAlignedSpans` when `align: true` so adjacent controls never show fractional sub-pixel seams.
- Automatically respects `BuiLayoutWeightHint` on `BuiIconButton`, `BuiDecorator`, `BuiSeparator`, and `BuiSpacer`.

## Variations

### Equal-Weight Horizontal Row

Distribute action buttons evenly across the available width.

{{< flutter-preview route="/layout/bui-row/basic" height="180px" title="BuiRow — Equal-Weight Horizontal Row" mode="auto" >}}
```dart
BuiRow(
  children: <Widget>[
    BuiButton(text: 'Apply', icon: BuiIcons.checkmark, onPressed: () {}),
    BuiButton(text: 'Duplicate', icon: BuiIcons.duplicate, onPressed: () {}),
    BuiButton(text: 'Delete', icon: BuiIcons.trash, onPressed: () {}),
  ],
);
```
{{< /flutter-preview >}}

### Stitched Aligned Strip

Enable `align: true` to join sibling toggles into a single segmented strip.

{{< flutter-preview route="/layout/bui-row/aligned-stitched" height="180px" title="BuiRow — Stitched Aligned Strip" mode="click" >}}
```dart
BuiRow(
  align: true,
  children: <Widget>[
    BuiToggle(label: 'Lock X', value: lockX, onChanged: onX),
    BuiToggle(label: 'Lock Y', value: lockY, onChanged: onY),
    BuiToggle(label: 'Lock Z', value: lockZ, onChanged: onZ),
  ],
);
```
{{< /flutter-preview >}}

### Mixed Intrinsic & Flex Weights

Combine an expanding `BuiNumberSlider` with intrinsic-width `BuiIconButton` and `BuiDecorator` controls.

{{< flutter-preview route="/layout/bui-row/weighted-controls" height="180px" title="BuiRow — Mixed Intrinsic & Flex Weights" mode="click" >}}
```dart
BuiRow(
  children: <Widget>[
    BuiNumberSlider(label: 'Roughness', value: rough, onChanged: onRough),
    BuiIconButton(icon: BuiIcons.fileRefresh, tooltip: 'Reset', onPressed: onReset),
    BuiDecorator(value: keyed, onChanged: onKeyed),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `children` | `List<Widget>` | `const <Widget>[]` | Horizontally arranged widgets. |
| `align` | `bool` | `false` | Removes gaps, stitches outer corners, and snaps cumulative spans to integer pixels. |
| `spacing` | `double?` | `null` (`metrics.spaceX`) | Optional horizontal gap override when `align` is `false`. |
| `padding` | `EdgeInsetsGeometry?` | `null` | Optional inner padding around the row. |
| `enabled` | `bool` | `true` | Disables all descendants via `BuiDisabledScope` when `false`. |
| `crossAxisAlignment` | `CrossAxisAlignment` | `CrossAxisAlignment.center` | Vertical alignment of children in the row. |
