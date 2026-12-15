---
title: BuiToggle
weight: 2
description: "BuiToggle ports theme.toggle latching buttons."
---

`BuiToggle` ports `theme.toggle` latching buttons. It supports distinct `icon` / `iconOn` glyphs (such as `snapOff` ↔ `snapOn` or `unlocked` ↔ `locked`), flat `emboss: false` outliner styling, `BuiStitchScope` corner stitching, and `2px`-interpolated drag-toggle sweeping.

## Blender Interaction Parity

- Participates automatically in `BuiRow(align: true)` stitched toggle strips.
- Supports hover `Backspace` reset to `defaultValue`.

## Variations

### Embossed Dual-Icon Toggles

Stitched viewport toolbar toggles swapping between off/on icons.

{{< flutter-preview route="/booleans/bui-toggle/embossed-and-icons" height="190px" title="BuiToggle — Embossed Dual-Icon Toggles" mode="auto" >}}
```dart
BuiRow(
  align: true,
  children: <Widget>[
    BuiToggle(label: 'Snap', icon: BuiIcons.snapOff, iconOn: BuiIcons.snapOn, value: snap, onChanged: onSnap),
    BuiToggle(label: 'Gizmos', icon: BuiIcons.gizmo, value: gizmo, onChanged: onGizmo),
    BuiToggle(label: 'Lock', icon: BuiIcons.unlocked, iconOn: BuiIcons.locked, value: locked, onChanged: onLock),
  ],
);
```
{{< /flutter-preview >}}

### Flat Outliner Sweep Strip

Set `emboss: false` for compact icon-only viewport/outliner switches that sweep-toggle horizontally.

{{< flutter-preview route="/booleans/bui-toggle/flat-outliner" height="200px" title="BuiToggle — Flat Outliner Sweep Strip" mode="click" >}}
```dart
BuiToggle(
  icon: BuiIcons.hideOn,
  iconOn: BuiIcons.hideOff,
  emboss: false,
  value: visible,
  tooltip: 'Visibility',
  onChanged: (bool v) => setState(() => visible = v),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Optional text label displayed inside the toggle button. |
| `value` | `bool` | **required** | Current latched boolean state. |
| `onChanged` | `ValueChanged<bool>?` | `null` | Called when toggled by click or pointer sweep. |
| `icon` | `Object?` | `null` | Leading icon displayed when `value` is `false` (or both states if `iconOn` is null). |
| `iconOn` | `Object?` | `null` | Optional alternate icon displayed when `value` is `true`. |
| `emboss` | `bool` | `true` | Draws Blender roundbox chrome when `true`, or flat icon-only chrome when `false`. |
| `defaultValue` | `bool` | `false` | Reset target for hover `Backspace`. |
| `enabled` | `bool` | `true` | Disables interaction when `false`. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
