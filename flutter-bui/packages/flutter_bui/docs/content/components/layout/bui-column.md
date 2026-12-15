---
title: BuiColumn
weight: 1
description: "BuiColumn ports uiLayout::column (bk_cls_column in kit_widgets.c)."
---

`BuiColumn` ports `uiLayout::column` (`bk_cls_column` in `kit_widgets.c`). It spaces children by `metrics.spaceY` (`4px * scale`) by default, or switches to `0px` gaps with automatic `BuiStitchScope` corner masks and `suppressBottomEmboss` when `align: true`.

## Blender Interaction Parity

- Supports an optional Blender-style `heading` label rendered above the column.
- Setting `enabled: false` wraps the column in `BuiDisabledScope` without double-dimming nested controls.

## Variations

### Standard Spaced Column

Vertical stack with a section heading and default Blender vertical spacing.

{{< flutter-preview route="/layout/bui-column/basic" height="240px" title="BuiColumn — Standard Spaced Column" mode="auto" >}}
```dart
BuiColumn(
  heading: 'Camera Lens',
  children: <Widget>[
    BuiNumberField(label: 'Focal Length', value: fov, suffix: ' mm', onChanged: onFov),
    BuiCheckbox(label: 'Depth of Field', value: dof, onChanged: onDof),
    BuiButton(text: 'Frame Camera Bounds', icon: BuiIcons.cameraData, onPressed: () {}),
  ],
);
```
{{< /flutter-preview >}}

### Aligned Corner-Stitched Column

Enable `align: true` to stitch stacked inputs into a single unified Blender block.

{{< flutter-preview route="/layout/bui-column/aligned-heading" height="220px" title="BuiColumn — Aligned Corner-Stitched Column" mode="click" >}}
```dart
BuiColumn(
  heading: 'Dimensions',
  align: true,
  children: <Widget>[
    BuiNumberField(label: 'X', value: x, suffix: ' m', onChanged: onX),
    BuiNumberField(label: 'Y', value: y, suffix: ' m', onChanged: onY),
    BuiNumberField(label: 'Z', value: z, suffix: ' m', onChanged: onZ),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `children` | `List<Widget>` | `const <Widget>[]` | Vertically stacked child widgets. |
| `align` | `bool` | `false` | Stitches children with `0px` gaps, `BuiStitchScope` corners, and bottom emboss suppression. |
| `spacing` | `double?` | `null` (`metrics.spaceY`) | Optional vertical gap override when `align` is `false`. |
| `padding` | `EdgeInsetsGeometry?` | `null` | Optional inner padding around the column. |
| `heading` | `String?` | `null` | Optional heading label placed above the first child. |
| `enabled` | `bool` | `true` | Propagates `BuiDisabledScope` when `false`. |
| `crossAxisAlignment` | `CrossAxisAlignment` | `CrossAxisAlignment.stretch` | Horizontal alignment of children within the column. |
| `mainAxisSize` | `MainAxisSize` | `MainAxisSize.min` | Vertical sizing behavior (`min` or `max`). |
