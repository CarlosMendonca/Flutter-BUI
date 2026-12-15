---
title: BuiDecorator
weight: 3
description: "BuiDecorator renders Blender's signature right-margin property keyframe indicator (• dot when unkeyed ↔ ◆ diamond when keyframed)."
---

`BuiDecorator` renders Blender's signature right-margin property keyframe indicator (`•` dot when unkeyed ↔ `◆` diamond when keyframed). It mixes in `BuiLayoutWeightHint` so it keeps its natural `1u` width automatically inside `BuiRow`.

## Blender Interaction Parity

- Participates in vertical drag-toggle sweeps (`sweepGroup: 'decorator'`) so you can keyframe an entire column of properties in one swipe.
- Supports hover `Backspace` reset to `defaultValue`.

## Variations

### Keyframe Sweep Column

Click and drag vertically down the dots/diamonds to keyframe multiple channels at once.

{{< flutter-preview route="/booleans/bui-decorator/keyframe-column" height="220px" title="BuiDecorator — Keyframe Sweep Column" mode="auto" >}}
```dart
BuiRow(
  children: <Widget>[
    const BuiLabel(text: 'Channel 1'),
    BuiDecorator(
      value: keyed,
      tooltip: 'Toggle Keyframe',
      onChanged: (bool v) => setState(() => keyed = v),
    ),
  ],
);
```
{{< /flutter-preview >}}

### Transform Property Rows

Place `BuiDecorator` right next to `BuiNumberSlider` inside `BuiRow`—no `BuiWeighted` wrapper required.

{{< flutter-preview route="/booleans/bui-decorator/property-rows" height="200px" title="BuiDecorator — Transform Property Rows" mode="click" >}}
```dart
BuiRow(
  children: <Widget>[
    BuiNumberSlider(label: 'Roughness', value: rough, onChanged: onRough),
    BuiDecorator(value: keyRough, onChanged: onKeyRough),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `value` | `bool` | **required** | `true` renders the keyframe diamond (`◆`); `false` renders the subtle dot (`•`). |
| `onChanged` | `ValueChanged<bool>?` | `null` | Called when clicked or swept. |
| `defaultValue` | `bool` | `false` | Reset target for hover `Backspace`. |
| `enabled` | `bool` | `true` | Disables interaction when `false`. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
