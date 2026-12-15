---
title: BuiRadio
weight: 4
description: "BuiRadio<T> renders a crisp circular radio indicator (theme.radio) with a filled inner dot whenever value == groupValue."
---

`BuiRadio<T>` renders a crisp circular radio indicator (`theme.radio`) with a filled inner dot whenever `value == groupValue`. Use it for mutually exclusive option lists where verbose labels benefit from vertical readability.

## Blender Interaction Parity

- Generic over any equality-comparable value type `T`.
- Supports full screen-reader `Semantics(inMutuallyExclusiveGroup: true, checked: isSelected)`.

## Variations

### Radio Option Group

Mutually exclusive render engine selection using `BuiRadio<String>`.

{{< flutter-preview route="/booleans/bui-radio/render-engine" height="230px" title="BuiRadio — Radio Option Group" mode="auto" >}}
```dart
BuiColumn(
  heading: 'Render Engine',
  children: <Widget>[
    BuiRadio<String>(label: 'Cycles', value: 'cycles', groupValue: engine, onChanged: onEngine),
    BuiRadio<String>(label: 'EEVEE Next', value: 'eevee', groupValue: engine, onChanged: onEngine),
    BuiRadio<String>(label: 'Workbench', value: 'workbench', groupValue: engine, onChanged: onEngine),
  ],
);
```
{{< /flutter-preview >}}

### Conditional & Disabled Options

Disable unavailable hardware choices individually with `enabled: false`.

{{< flutter-preview route="/booleans/bui-radio/disabled-option" height="220px" title="BuiRadio — Conditional & Disabled Options" mode="click" >}}
```dart
BuiRadio<int>(
  label: 'Cluster Farm (Offline)',
  value: 2,
  groupValue: device,
  enabled: false,
  onChanged: onDevice,
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `value` | `T` | **required** | Value represented by this radio option. |
| `groupValue` | `T?` | **required** | Currently selected value of the radio group. |
| `onChanged` | `ValueChanged<T>?` | `null` | Called with `value` when selected. |
| `label` | `String` | `''` | Label displayed next to the circular indicator. |
| `enabled` | `bool` | `true` | Disables this option when `false`. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
