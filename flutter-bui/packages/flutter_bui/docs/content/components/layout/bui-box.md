---
title: BuiBox
weight: 5
description: "BuiBox ports uiLayout::box (bk_cls_box in kit_widgets.c)."
---

`BuiBox` ports `uiLayout::box` (`bk_cls_box` in `kit_widgets.c`). It renders a subtly recessed surface using `theme.box` via `BuiWidgetPainter.paintWidgetBase` with `6px * scale` default padding, participating in outer `BuiStitchScope` corners while resetting inner corners for its children.

## Blender Interaction Parity

- Accepts either a single `child` or a vertical list of `children` (with optional `align: true` stitching).
- Commonly used for modifier cards, status readouts, and grouped settings inside panels.

## Variations

### Recessed Modifier Box

Group related modifier parameters inside a classic Blender recessed container.

{{< flutter-preview route="/layout/bui-box/recessed-group" height="230px" title="BuiBox — Recessed Modifier Box" mode="auto" >}}
```dart
BuiBox(
  children: <Widget>[
    const BuiLabel(text: 'Subdivision Surface', icon: BuiIcons.modifier, bold: true),
    BuiNumberField(label: 'Levels Viewport', value: levels, isInt: true, onChanged: onLevels),
    BuiCheckbox(label: 'Optimal Display', value: optimal, onChanged: onOptimal),
  ],
);
```
{{< /flutter-preview >}}

### Custom Tint & Aligned Children

Combine `backgroundColor`, custom `padding`, and `align: true` for highlighted action groups.

{{< flutter-preview route="/layout/bui-box/custom-background" height="200px" title="BuiBox — Custom Tint & Aligned Children" mode="click" >}}
```dart
BuiBox(
  align: true,
  backgroundColor: const Color(0x224772B3),
  padding: const EdgeInsets.all(10),
  children: <Widget>[
    BuiButton(text: 'Import glTF 2.0', onPressed: () {}),
    BuiButton(text: 'Export glTF 2.0', onPressed: () {}),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `children` | `List<Widget>` | `const <Widget>[]` | Vertical list of children laid out inside the box. |
| `child` | `Widget?` | `null` | Single child widget rendered instead of `children` when provided. |
| `align` | `bool` | `false` | Stitches `children` vertically with `0px` gaps. |
| `spacing` | `double?` | `null` (`metrics.spaceY`) | Vertical spacing between `children` when `align` is `false`. |
| `padding` | `EdgeInsetsGeometry?` | `null` (`metrics.boxPadding`) | Inner box padding (`6px * scale` by default). |
| `enabled` | `bool` | `true` | Disables descendants via `BuiDisabledScope` when `false`. |
| `backgroundColor` | `Color?` | `null` (`theme.box.inner`) | Optional override fill color for the recessed container. |
