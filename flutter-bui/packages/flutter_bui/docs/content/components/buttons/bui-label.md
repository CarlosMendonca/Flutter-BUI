---
title: BuiLabel
weight: 4
description: "BuiLabel renders static InterVariable text scaled by BuiScope.metricsOf(context) with an optional leading BuiIcon."
---

`BuiLabel` renders static `InterVariable` text scaled by `BuiScope.metricsOf(context)` with an optional leading `BuiIcon`. Setting `dim: true` scales both text and icon alpha by `0.55` for secondary metadata.

## Blender Interaction Parity

- Matches Blender's `uiItemL` label alignment inside `BuiSplit` (`TextAlign.right`) and panels.
- Automatically inherits `theme.text` (or `theme.textHi` when appropriate) across Dark and Light themes.

## Variations

### Regular, Bold, Dim & Icons

Standard label hierarchy combining regular, bold section headings, and dimmed metadata.

{{< flutter-preview route="/buttons/bui-label/styles" height="200px" title="BuiLabel — Regular, Bold, Dim & Icons" mode="auto" >}}
```dart
const BuiColumn(
  children: <Widget>[
    BuiLabel(text: 'Standard Blender UI Label'),
    BuiLabel(text: 'Bold Section Heading', icon: BuiIcons.sceneData, bold: true),
    BuiLabel(text: 'Dimmed secondary metadata', icon: BuiIcons.info, dim: true),
  ],
);
```
{{< /flutter-preview >}}

### Alignment & Status Colors

Customize `align` and semantic `color` overrides for callouts and status bars.

{{< flutter-preview route="/buttons/bui-label/alignment-and-colors" height="200px" title="BuiLabel — Alignment & Status Colors" mode="click" >}}
```dart
const BuiBox(
  children: <Widget>[
    BuiLabel(text: 'Left Aligned', align: TextAlign.left),
    BuiLabel(text: 'Center Accent', align: TextAlign.center, color: Color(0xFF5E8FD6), bold: true),
    BuiLabel(text: 'Right Warning', align: TextAlign.right, color: Color(0xFFD69E2E)),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `text` | `String` | **required** | Text content rendered with `InterVariable`. |
| `icon` | `Object?` | `null` | Optional leading `BuiIconData` or Blender icon string. |
| `align` | `TextAlign` | `TextAlign.left` | Horizontal text alignment within available bounds. |
| `color` | `Color?` | `null` (`theme.text`) | Optional override color. |
| `bold` | `bool` | `false` | Uses semi-bold/bold typography weight when `true`. |
| `dim` | `bool` | `false` | Scales text and icon alpha to `0.55` when `true`. |
