---
title: BuiSeparator
weight: 7
description: "BuiSeparator inserts proportional whitespace (factor * metrics.unitDouble) between controls, optionally painting a crisp 1px theme.panelOutline hairline."
---

`BuiSeparator` inserts proportional whitespace (`factor * metrics.unitDouble`) between controls, optionally painting a crisp `1px` `theme.panelOutline` hairline when `line: true`. Pass `vertical: true` inside horizontal `BuiRow` or `BuiAreaHeader` bars.

## Blender Interaction Parity

- Mixes in `BuiLayoutWeightHint` so vertical dividers never stretch inside `BuiRow`.
- Matches Blender's `uiLayout::separator(factor=..., type='LINE')`.

## Variations

### Horizontal Rules & Factors

Combine `line: true` hairlines with blank `factor: 1.0` rhythm spacers.

{{< flutter-preview route="/buttons/bui-separator/horizontal-rules" height="210px" title="BuiSeparator — Horizontal Rules & Factors" mode="auto" >}}
```dart
const BuiBox(
  children: <Widget>[
    BuiLabel(text: 'Top Group', bold: true),
    BuiSeparator(factor: 0.5, line: true),
    BuiLabel(text: 'Middle Group'),
    BuiSeparator(factor: 1.0, line: false),
    BuiLabel(text: 'Bottom Group', dim: true),
  ],
);
```
{{< /flutter-preview >}}

### Vertical Header Divider

Use `vertical: true, line: true` to separate toolbar clusters in a `BuiAreaHeader`.

{{< flutter-preview route="/buttons/bui-separator/vertical-bar" height="180px" title="BuiSeparator — Vertical Header Divider" mode="click" >}}
```dart
BuiAreaHeader(
  children: <Widget>[
    BuiButton(text: 'Object Mode', onPressed: () {}),
    const BuiSeparator(vertical: true, line: true),
    BuiIconButton(icon: BuiIcons.shadingWire, onPressed: () {}),
    BuiIconButton(icon: BuiIcons.shadingSolid, onPressed: () {}),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `factor` | `double` | `0.5` | Multiplier applied to `metrics.unitDouble` (`20px * scale`). |
| `line` | `bool` | `false` | Paints a `1px` `theme.panelOutline` divider line when `true`. |
| `vertical` | `bool` | `false` | Renders a vertical divider for horizontal rows/headers when `true`. |
