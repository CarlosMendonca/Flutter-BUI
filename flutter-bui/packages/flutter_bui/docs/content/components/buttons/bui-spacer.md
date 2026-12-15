---
title: BuiSpacer
weight: 8
description: "BuiSpacer provides a flexible expanding gap or a fixed-extent spacer inside BuiRow, BuiColumn, and BuiAreaHeader layouts."
---

`BuiSpacer` provides either a flexible expanding gap (when `width` and `height` are omitted inside `BuiRow`, `BuiColumn`, `BuiAreaHeader`, or Flutter `Row`/`Column`) or a fixed `SizedBox` gap when `width` or `height` is provided.

## Blender Interaction Parity

- Mixes in `BuiLayoutWeightHint` so `const BuiSpacer()` pushes trailing header widgets cleanly to the right edge.

## Variations

### Flexible Row & Header Push

Push an Export action flush to the right side of a `BuiAreaHeader` with `const BuiSpacer()`.

{{< flutter-preview route="/buttons/bui-spacer/flexible-alignment" height="180px" title="BuiSpacer — Flexible Row & Header Push" mode="auto" >}}
```dart
BuiAreaHeader(
  children: <Widget>[
    const BuiLabel(text: 'Left Title', icon: BuiIcons.sceneData),
    const BuiSpacer(),
    BuiButton(text: 'Export', icon: BuiIcons.fileTick, onPressed: () {}),
  ],
);
```
{{< /flutter-preview >}}

### Fixed Width & Height Gaps

Pass explicit `width` or `height` for deterministic spacing between control clusters.

{{< flutter-preview route="/buttons/bui-spacer/fixed-gaps" height="190px" title="BuiSpacer — Fixed Width & Height Gaps" mode="click" >}}
```dart
BuiRow(
  children: <Widget>[
    BuiButton(text: 'A', onPressed: () {}),
    const BuiSpacer(width: 24),
    BuiButton(text: 'B', onPressed: () {}),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `weight` | `double` | `1.0` | Proportional flex weight when both `width` and `height` are `null`. |
| `width` | `double?` | `null` | Fixed logical width when specified. |
| `height` | `double?` | `null` | Fixed logical height when specified. |
