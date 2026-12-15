---
title: BuiPathField
weight: 2
description: "BuiPathField ports PathField (templates.py), joining a sanitized BuiTextField (BuiCorners.left) with a compact BuiIcons.fileFolder browse trigger (BuiCorners.right)."
---

`BuiPathField` ports `PathField` (`templates.py`), joining a sanitized `BuiTextField` (`BuiCorners.left`) with a compact `BuiIcons.fileFolder` browse trigger (`BuiCorners.right`). Pair `onBrowse` with `BuiFileDialog.openFile` or `BuiFileDialog.selectDirectory`.

## Blender Interaction Parity

- Automatically strips control characters (`\0`, `\r`, `\n`) and bounds paths to 4096 characters.
- Supports hover `Backspace` reset to `defaultValue`.

## Variations

### Image Texture File Path

Edit a relative Blender `//textures/...` path inline or click the folder button.

{{< flutter-preview route="/templates/bui-path-field/file-path" height="200px" title="BuiPathField — Image Texture File Path" mode="auto" >}}
```dart
BuiPathField(
  label: 'Texture',
  value: path,
  placeholder: '//textures/image.png',
  defaultValue: '//textures/albedo_4k.exr',
  onChanged: (String v) => setState(() => path = v),
  onBrowse: () => openFilePicker(),
);
```
{{< /flutter-preview >}}

### Render Output Directory Path

Set `directory: true` for render output folder pickers.

{{< flutter-preview route="/templates/bui-path-field/directory-output" height="200px" title="BuiPathField — Render Output Directory Path" mode="click" >}}
```dart
BuiPathField(
  label: 'Output',
  value: outDir,
  directory: true,
  placeholder: '/tmp/',
  onChanged: (String v) => setState(() => outDir = v),
  onBrowse: () => pickOutputDirectory(),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Optional label shown before the path input. |
| `value` | `String` | **required** | Current file or directory path. |
| `onChanged` | `ValueChanged<String>?` | `null` | Called when the edited path is committed. |
| `onBrowse` | `VoidCallback?` | `null` | Called when the trailing folder icon button is clicked. |
| `directory` | `bool` | `false` | Marks the field as targeting a directory path (semantics & tooltip hint). |
| `placeholder` | `String` | `''` | Hint path shown when empty. |
| `enabled` | `bool` | `true` | Disables editing and browsing when `false`. |
| `defaultValue` | `String` | `''` | Reset target restored on hover `Backspace`. |
