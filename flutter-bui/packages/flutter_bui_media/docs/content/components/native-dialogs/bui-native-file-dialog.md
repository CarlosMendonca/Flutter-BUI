---
title: BuiNativeFileDialog
description: Static cross-platform OS file, multi-file, save location, and directory pickers backed by package:file_selector with input/output sanitization.
weight: 1
---

`BuiNativeFileDialog` is an `abstract final class` providing one-line static wrappers around `package:file_selector` for opening single files, selecting multiple files, choosing save destinations, and picking directories.

Every method trims optional string arguments, drops inputs or return paths containing null bytes (`\x00`), and catches platform exceptions so unsupported pickers or user cancellations resolve cleanly to `null` (or an empty `List<String>` for `openFiles`).

## Open, Multi-Select, Save & Directory Workbench

Explore all four `BuiNativeFileDialog` operations below. Use **Simulated Studio** mode for instant deterministic results inside the embedded preview, or switch to **Live Browser Picker** to invoke `file_selector` directly in your browser (note that browsers do not support `selectDirectory`, which safely returns `null`).

{{< flutter-preview route="/dialogs/workbench" height="430px" title="Native File Dialog Workbench" mode="auto" >}}
```dart
// 1. Single-file open
final scenePath = await BuiNativeFileDialog.openFile(
  typeGroups: const <BuiFileTypeGroup>[BuiFileTypeGroup.blenderFiles],
  confirmButtonText: 'Open Scene',
);

// 2. Multi-file import
final assets = await BuiNativeFileDialog.openFiles(
  typeGroups: const <BuiFileTypeGroup>[
    BuiFileTypeGroup.threeDAssets,
    BuiFileTypeGroup.images,
  ],
  confirmButtonText: 'Import Assets',
);

// 3. Save destination
final exportPath = await BuiNativeFileDialog.saveFile(
  typeGroups: const <BuiFileTypeGroup>[BuiFileTypeGroup.videos],
  suggestedName: 'cycles_turntable_review.mp4',
  confirmButtonText: 'Save Render',
  canCreateDirectories: true,
);

// 4. Directory picker
final renderDir = await BuiNativeFileDialog.selectDirectory(
  confirmButtonText: 'Select Render Folder',
  canCreateDirectories: true,
);
```
{{< /flutter-preview >}}

## Media Player Open & Export Workflow

Combine `BuiNativeFileDialog.openFile` with `BuiVideoPlayerController.open` and `BuiNativeFileDialog.saveFile` / `selectDirectory` to wire a complete Blender Video Sequencer review panel.

{{< flutter-preview route="/dialogs/workflow" height="410px" title="Media Open & Export Workflow" mode="auto" >}}
```dart
Future<void> openSelectedVideo(BuiVideoPlayerController controller) async {
  final path = await BuiNativeFileDialog.openFile(
    typeGroups: const <BuiFileTypeGroup>[BuiFileTypeGroup.videos],
    confirmButtonText: 'Open Video',
  );
  if (path != null) {
    await controller.open(path, play: true);
  }
}
```
{{< /flutter-preview >}}

## API Reference

### Static Methods

| Method | Return Type | Parameters | Behavior & Platform Notes |
| :--- | :--- | :--- | :--- |
| `openFile` | `Future<String?>` | `List<BuiFileTypeGroup> typeGroups = const []`<br>`String? initialDirectory`<br>`String? confirmButtonText` | Opens the OS single-file picker (`file_selector.openFile`). Returns the sanitized file path or `null` if cancelled or unsupported. |
| `openFiles` | `Future<List<String>>` | `List<BuiFileTypeGroup> typeGroups = const []`<br>`String? initialDirectory`<br>`String? confirmButtonText` | Opens the OS multi-file picker (`file_selector.openFiles`). Returns sanitized chosen paths or `const <String>[]` if cancelled. |
| `saveFile` | `Future<String?>` | `List<BuiFileTypeGroup> typeGroups = const []`<br>`String? initialDirectory`<br>`String? suggestedName`<br>`String? confirmButtonText`<br>`bool? canCreateDirectories` | Opens the OS save-file dialog (`file_selector.getSaveLocation`). Returns destination path or `null` if cancelled or unsupported. |
| `selectDirectory` | `Future<String?>` | `String? initialDirectory`<br>`String? confirmButtonText`<br>`bool? canCreateDirectories` | Opens the OS folder picker (`file_selector.getDirectoryPath`). Supported on macOS, Windows, Linux, and Android; returns `null` safely on Web. |

### Sanitization Rules

- Optional arguments (`initialDirectory`, `suggestedName`, `confirmButtonText`) are trimmed; empty strings and strings containing `\x00` are converted to `null` before invoking `file_selector`.
- Returned paths that are `null`, empty, or contain `\x00` are filtered out (`null` for single-path methods, omitted from the list in `openFiles`).
- Any `MissingPluginException`, `PlatformException`, `UnimplementedError`, or `UnsupportedError` thrown by the host platform is caught and returned as cancellation (`null` or `const <String>[]`).
