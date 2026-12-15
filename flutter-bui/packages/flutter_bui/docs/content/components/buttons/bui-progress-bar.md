---
title: BuiProgressBar
weight: 5
description: "BuiProgressBar renders Blender's theme.progress track and fill bar."
---

`BuiProgressBar` renders Blender's `theme.progress` track and fill bar. When `text` is omitted, it automatically formats `'${(value * 100).round()}%'`; passing `text: ''` hides the label altogether. Set `indeterminate: true` for animated ongoing tasks (honoring `BuiScope.animationsEnabledOf`).

## Blender Interaction Parity

- Automatically clamps `value` to `[0.0, 1.0]`.
- Respects OS reduced-motion preferences when `indeterminate: true`.

## Variations

### Determinate Render Progress

Scrub the slider to watch both automatic percentage formatting and custom bake status text update live.

{{< flutter-preview route="/buttons/bui-progress-bar/determinate" height="210px" title="BuiProgressBar — Determinate Render Progress" mode="auto" >}}
```dart
BuiColumn(
  children: <Widget>[
    BuiProgressBar(value: progress),
    BuiProgressBar(value: progress, text: 'Baking Lightmap (${(progress * 128).round()} / 128)'),
  ],
);
```
{{< /flutter-preview >}}

### Indeterminate & Custom Labels

Use `indeterminate: true` for unknown durations or `text: ''` for a clean label-free bar.

{{< flutter-preview route="/buttons/bui-progress-bar/indeterminate" height="190px" title="BuiProgressBar — Indeterminate & Custom Labels" mode="click" >}}
```dart
const BuiColumn(
  children: <Widget>[
    BuiProgressBar(value: 0.0, indeterminate: true, text: 'Compiling Shaders…'),
    BuiProgressBar(value: 0.42, text: ''),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `value` | `double` | **required** | Normalized completion ratio in `[0.0, 1.0]`. |
| `text` | `String?` | `null` (`'XX%'`) | Custom centered label; `null` shows percentage, `''` hides text. |
| `indeterminate` | `bool` | `false` | Animates a sliding activity bar for tasks of unknown duration. |
