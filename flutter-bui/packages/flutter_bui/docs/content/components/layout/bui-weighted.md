---
title: BuiWeighted
weight: 15
description: "BuiWeighted controls how a child participates in BuiRow, BuiColumn, and BuiAreaHeader space distribution."
---

`BuiWeighted` controls how a child participates in `BuiRow`, `BuiColumn`, and `BuiAreaHeader` space distribution. Pass `weight: 0` to keep a widget's natural intrinsic size (ideal for labels, icon buttons, and decorators) or any positive number (`weight: 2.0`) for proportional flex sizing.

## Blender Interaction Parity

- Translates `weight > 0` into `flex = (weight * 1000).round()` inside `BuiRow` and `BuiAreaHeader`.
- Preserves `BuiStitchScope` corner stitching seamlessly through `BuiRow(align: true)`.

## Variations

### Proportional Flex Ratios (1 : 2 : 1)

Give a primary button twice the width of flanking controls inside an aligned `BuiRow`.

{{< flutter-preview route="/layout/bui-weighted/proportional-row" height="180px" title="BuiWeighted — Proportional Flex Ratios (1 : 2 : 1)" mode="auto" >}}
```dart
BuiRow(
  align: true,
  children: <Widget>[
    BuiWeighted(weight: 1, child: BuiButton(text: '1x', onPressed: () {})),
    BuiWeighted(weight: 2, child: BuiButton(text: '2x Primary', onPressed: () {})),
    BuiWeighted(weight: 1, child: BuiButton(text: '1x', onPressed: () {})),
  ],
);
```
{{< /flutter-preview >}}

### Intrinsic Weight 0 + Expanding Control

Keep a label and reset button at natural intrinsic width while the text input fills remaining space.

{{< flutter-preview route="/layout/bui-weighted/fixed-and-flex" height="180px" title="BuiWeighted — Intrinsic Weight 0 + Expanding Control" mode="click" >}}
```dart
BuiRow(
  children: <Widget>[
    const BuiWeighted(weight: 0, child: BuiLabel(text: 'Name:', bold: true)),
    BuiWeighted(weight: 1, child: BuiTextField(value: name, live: true, onChanged: onName)),
    BuiWeighted(weight: 0, child: BuiIconButton(icon: BuiIcons.fileRefresh, onPressed: onReset)),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `weight` | `double` | `1.0` | Non-negative flex weight (`0.0` = natural intrinsic size; `> 0` = proportional flex). |
| `child` | `Widget` | **required** | Wrapped child widget. |
