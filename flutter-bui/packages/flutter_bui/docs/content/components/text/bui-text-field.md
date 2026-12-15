---
title: BuiTextField
weight: 1
description: "BuiTextField renders a theme.textfield single-line input with Blender's edit semantics."
---

`BuiTextField` renders a `theme.textfield` single-line input with Blender's edit semantics: by default (`live: false`), `onChanged` commits on `Enter` or focus loss while `Esc` cancels and restores the pre-edit value. Enabling `live: true` emits every keystroke with coalesced undo support.

## Blender Interaction Parity

- Password mode (`password: true`) renders `BuiTypography.passwordBullet`, marks `Semantics(obscured: true)`, and blocks hover `Ctrl+C` copying.
- Supports leading icons (`icon`) and an optional trailing `BuiIcons.x` clear button (`clearable: true`).

## Variations

### Commit on Enter / Esc Cancel

Default Blender commit behavior: type a new object name and press `Enter` to commit or `Esc` to revert.

{{< flutter-preview route="/text/bui-text-field/basic" height="200px" title="BuiTextField — Commit on Enter / Esc Cancel" mode="auto" >}}
```dart
BuiTextField(
  label: 'Object Name',
  icon: BuiIcons.meshCube,
  value: name,
  placeholder: 'Enter object name…',
  onChanged: (String v) => setState(() => name = v),
);
```
{{< /flutter-preview >}}

### Live Mode & Clear Button

Combine `live: true` and `clearable: true` for instant feedback and one-click clearing.

{{< flutter-preview route="/text/bui-text-field/live-and-clearable" height="200px" title="BuiTextField — Live Mode & Clear Button" mode="click" >}}
```dart
BuiTextField(
  label: 'Asset Tag',
  icon: BuiIcons.filter,
  value: tag,
  live: true,
  clearable: true,
  onChanged: (String v) => setState(() => tag = v),
);
```
{{< /flutter-preview >}}

### Obscured Password Field

Mask secrets with `password: true` while automatically disabling hover clipboard leakage.

{{< flutter-preview route="/text/bui-text-field/password" height="200px" title="BuiTextField — Obscured Password Field" mode="click" >}}
```dart
BuiTextField(
  label: 'API Token',
  icon: BuiIcons.locked,
  value: token,
  password: true,
  live: true,
  onChanged: (String v) => setState(() => token = v),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Optional prefix label rendered alongside the input. |
| `value` | `String` | `''` | Current text value. |
| `placeholder` | `String` | `''` | Hint text displayed when `value` is empty. |
| `icon` | `Object?` | `null` | Optional leading `BuiIconData` or Blender icon string. |
| `password` | `bool` | `false` | Obscures characters and disables hover `Ctrl+C` copy. |
| `live` | `bool` | `false` | Emits `onChanged` on every keystroke when `true`, or on `Enter`/blur when `false`. |
| `enabled` | `bool` | `true` | Disables editing when `false`. |
| `onChanged` | `ValueChanged<String>?` | `null` | Called with the committed or live text value. |
| `onSubmitted` | `ValueChanged<String>?` | `null` | Called specifically when the user presses `Enter`. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
| `clearable` | `bool` | `false` | Shows a trailing `BuiIcons.x` clear button whenever the field is non-empty. |
