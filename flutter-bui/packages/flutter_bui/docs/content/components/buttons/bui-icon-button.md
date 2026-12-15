---
title: BuiIconButton
weight: 2
description: "BuiIconButton renders a square 1u × 1u icon button (emboss: false by default)."
---

`BuiIconButton` renders a square `1u × 1u` icon button (`emboss: false` by default). It mixes in `BuiLayoutWeightHint` (`defaultRowWeight: 0`) so it keeps its natural compact width inside `BuiRow` and `BuiAreaHeader`, and automatically derives its accessibility label from `tooltip ?? icon.semanticLabel`.

## Blender Interaction Parity

- Matches Blender's outliner, header, and list-view side action icons.
- Set `emboss: true` and `depress: true` for standalone or latched toolbar icon buttons.

## Variations

### Flat Header Icon Strip

Default `emboss: false` icon actions sitting flush on the right side of a `BuiAreaHeader`.

{{< flutter-preview route="/buttons/bui-icon-button/flat-toolbar" height="190px" title="BuiIconButton — Flat Header Icon Strip" mode="auto" >}}
```dart
BuiAreaHeader(
  children: <Widget>[
    const BuiLabel(text: 'Asset Actions', bold: true),
    const BuiSpacer(),
    BuiIconButton(icon: BuiIcons.add, tooltip: 'Add Slot', onPressed: onAdd),
    BuiIconButton(icon: BuiIcons.duplicate, tooltip: 'Duplicate', onPressed: onDup),
    BuiIconButton(icon: BuiIcons.trash, tooltip: 'Delete', onPressed: onDelete),
  ],
);
```
{{< /flutter-preview >}}

### Embossed & Depressed States

Compare embossed, depressed (latched), and disabled icon button chrome.

{{< flutter-preview route="/buttons/bui-icon-button/embossed-depressed" height="190px" title="BuiIconButton — Embossed & Depressed States" mode="click" >}}
```dart
BuiIconButton(
  icon: pinned ? BuiIcons.pinned : BuiIcons.unpinned,
  emboss: true,
  depress: pinned,
  tooltip: 'Toggle Pin',
  onPressed: () => setState(() => pinned = !pinned),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `icon` | `Object` | **required** | `BuiIconData` constant or Blender icon string name. |
| `onPressed` | `VoidCallback?` | `null` | Callback invoked on tap/activation. |
| `emboss` | `bool` | `false` | Paints roundbox background and border when `true`; flat until hover when `false`. |
| `depress` | `bool` | `false` | Paints the active/selected depressed state. |
| `enabled` | `bool` | `true` | Disables interaction when `false`. |
| `tooltip` | `String?` | `null` | Hover tooltip and accessibility label. |
