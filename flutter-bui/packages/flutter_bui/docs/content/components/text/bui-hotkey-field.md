---
title: BuiHotkeyField
weight: 3
description: "BuiHotkeyField ports Blender's Preferences Keymap capture button (theme.regular)."
---

`BuiHotkeyField` ports Blender's Preferences Keymap capture button (`theme.regular`). Clicking arms `'Press a key'` recording mode, ignores lone modifier presses (`Shift`, `Control`, `Alt`, `Meta`), formats key combinations canonically (`'Ctrl Shift A'`), clears on `Backspace`, and cancels cleanly on `Escape`.

## Blender Interaction Parity

- Records modifier combinations in consistent Blender order (`Ctrl`, `Shift`, `Alt`, `Meta`, key).
- Cancelling with `Escape` leaves the previous binding untouched.

## Variations

### Shortcut Capture

Click the hotkey button and press any key combination to rebind it.

{{< flutter-preview route="/text/bui-hotkey-field/basic" height="200px" title="BuiHotkeyField — Shortcut Capture" mode="auto" >}}
```dart
BuiHotkeyField(
  label: 'Add Mesh Menu',
  value: shortcut,
  onChanged: (String next) => setState(() => shortcut = next),
);
```
{{< /flutter-preview >}}

### Keymap Preferences Table

Stack multiple `BuiHotkeyField` rows inside a `BuiColumn` to build a Preferences Keymap editor.

{{< flutter-preview route="/text/bui-hotkey-field/keymap-list" height="230px" title="BuiHotkeyField — Keymap Preferences Table" mode="click" >}}
```dart
BuiColumn(
  children: <Widget>[
    BuiHotkeyField(label: 'Render Image', value: renderKey, onChanged: onRenderKey),
    BuiHotkeyField(label: 'Save File', value: saveKey, onChanged: onSaveKey),
    BuiHotkeyField(label: 'Shading Pie Menu', value: pieKey, onChanged: onPieKey),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Optional operator name displayed to the left of the capture button. |
| `value` | `String` | `''` | Current formatted shortcut string (e.g. `'Ctrl Shift A'`). |
| `enabled` | `bool` | `true` | Disables shortcut recording when `false`. |
| `onChanged` | `ValueChanged<String>?` | `null` | Called with the recorded shortcut string (or `''` when cleared with `Backspace`). |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
