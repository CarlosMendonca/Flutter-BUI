---
title: BuiFileDialog
weight: 2
description: "BuiFileDialog presents BuiFileBrowser inside a shadowed modal window inheriting the caller's BuiScope theme, scale, and focus mode."
---

`BuiFileDialog` is an `abstract final class` presenting `BuiFileBrowser` inside a shadowed modal window inheriting the caller's `BuiScope` theme, scale, and accessibility mode. It returns `Future<List<String>?>` (or `Future<String?>` on single-path helpers) resolving to `null` if cancelled.

## Blender Interaction Parity

- Mirrors Blender's `WM_event_add_fileselect` modal window with automatic viewport clamping (`preferredSize`).
- Works identically on Web, desktop, and mobile when backed by `BuiMemoryFileSystemProvider` or `BuiLocalFileSystemProvider`.

## Variations

### Modal Open & Save File Dialogs

Launch modal `BuiFileDialog.openFile` and `BuiFileDialog.saveFile` windows directly inside the preview.

{{< flutter-preview route="/file-browser/bui-file-dialog/open-and-save" height="420px" title="BuiFileDialog — Modal Open & Save File Dialogs" mode="auto" >}}
```dart
final String? path = await BuiFileDialog.openFile(
  context,
  provider: BuiMemoryFileSystemProvider(),
  title: 'Open Scene',
);

final String? dest = await BuiFileDialog.saveFile(
  context,
  provider: provider,
  initialFileName: 'scene_v2.blend',
  title: 'Save Scene As',
);
```
{{< /flutter-preview >}}

### Multi-Select & Directory Dialogs

Use `BuiFileDialog.openFiles` (thumbnail mode) and `BuiFileDialog.selectDirectory` for batch imports and render outputs.

{{< flutter-preview route="/file-browser/bui-file-dialog/directory-and-multi" height="420px" title="BuiFileDialog — Multi-Select & Directory Dialogs" mode="click" >}}
```dart
final List<String>? files = await BuiFileDialog.openFiles(
  context,
  provider: provider,
  initialViewMode: BuiFileViewMode.thumbnails,
  title: 'Import Textures',
);

final String? dir = await BuiFileDialog.selectDirectory(
  context,
  provider: provider,
  title: 'Render Output Folder',
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `context` | `BuildContext` | **required** (positional) | BuildContext providing the `Navigator` and inherited `BuiScope`. |
| `mode` | `BuiFileDialogMode` | `BuiFileDialogMode.openFile` | Dialog mode (`show` only; preset by `openFile`, `openFiles`, `saveFile`, `selectDirectory`). |
| `provider` | `BuiFileSystemProvider?` | `null` (`BuiMemoryFileSystemProvider`) | Filesystem backend powering the dialog. |
| `initialDirectory` | `String?` | `null` | Starting directory path. |
| `initialFileName` | `String` | `''` (`'untitled.blend'` in `saveFile`) | Initial filename in save mode. |
| `initialViewMode` | `BuiFileViewMode` | `BuiFileViewMode.verticalList` | Initial listing view mode. |
| `filters` | `List<BuiFileFilterGroup>` | `const <BuiFileFilterGroup>[]` | Optional glob/extension filter presets. |
| `initialFilterIndex` | `int` | `0` | Initially active filter preset index (`show`). |
| `title` | `String?` | `null` (mode default) | Title shown in the modal window header bar. |
| `confirmLabel` | `String?` | `null` | Optional confirm button label override (`show`). |
| `preferredSize` | `Size` | `const Size(860, 540)` | Target dialog window dimensions clamped to available viewport (`show`). |
| `barrierDismissible` | `bool` | `true` | Allows dismissing the modal by clicking outside (`show`). |
