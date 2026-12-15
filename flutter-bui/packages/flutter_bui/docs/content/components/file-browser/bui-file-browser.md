---
title: BuiFileBrowser
weight: 1
description: "BuiFileBrowser ports Blender's space_file (kit_filebrowser.c)."
---

`BuiFileBrowser` ports Blender's `space_file` (`kit_filebrowser.c`). It defaults to `BuiMemoryFileSystemProvider` (seeded with a studio project tree) so it runs safely on Web, sandboxes, and widget tests with zero host disk access—or pass `BuiLocalFileSystemProvider(sandboxRoot: ...)` on desktop.

## Blender Interaction Parity

- Supports `verticalList` (sortable Name / Modified / Size headers), `horizontalColumns`, and `thumbnails` view modes.
- Includes collapsible Volumes / System / Bookmarks / Recent sidebar, history Back/Forward, New Folder, hidden-file toggle, glob filter presets, and inline overwrite confirmation in `saveFile` mode.

## Variations

### In-Memory File Browser (List View)

Navigate directories, switch view modes, filter by `*.blend` or images, and bookmark folders—all 100% on Web via `BuiMemoryFileSystemProvider`.

{{< flutter-preview route="/file-browser/bui-file-browser/open-list" height="420px" title="BuiFileBrowser — In-Memory File Browser (List View)" mode="auto" >}}
```dart
BuiFileBrowser(
  provider: BuiMemoryFileSystemProvider(),
  mode: BuiFileDialogMode.openFile,
  initialViewMode: BuiFileViewMode.verticalList,
  filters: const <BuiFileFilterGroup>[
    BuiFileFilterGroup(label: 'All Files', patterns: <String>['*']),
    BuiFileFilterGroup(label: 'Blender Projects', patterns: <String>['*.blend']),
  ],
  onConfirm: (List<String> paths) => openPaths(paths),
);
```
{{< /flutter-preview >}}

### Thumbnail Grid & Save Mode

Open in `BuiFileViewMode.thumbnails` with `BuiFileDialogMode.saveFile` and inline overwrite confirmation.

{{< flutter-preview route="/file-browser/bui-file-browser/thumbnails-and-save" height="420px" title="BuiFileBrowser — Thumbnail Grid & Save Mode" mode="click" >}}
```dart
BuiFileBrowser(
  provider: BuiMemoryFileSystemProvider(),
  mode: BuiFileDialogMode.saveFile,
  initialFileName: 'shot_010_final.blend',
  initialViewMode: BuiFileViewMode.thumbnails,
  confirmLabel: 'Save Blend',
  onConfirm: (List<String> paths) => saveTo(paths.first),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `mode` | `BuiFileDialogMode` | `BuiFileDialogMode.openFile` | Selection mode: `openFile`, `openFiles`, `saveFile`, or `selectDirectory`. |
| `provider` | `BuiFileSystemProvider?` | `null` (`BuiMemoryFileSystemProvider`) | Filesystem backend (`BuiMemoryFileSystemProvider` or `BuiLocalFileSystemProvider`). |
| `initialDirectory` | `String?` | `null` (`provider.initialDirectory`) | Starting directory path. |
| `initialFileName` | `String` | `''` | Prefilled filename in the bottom action bar. |
| `initialViewMode` | `BuiFileViewMode` | `BuiFileViewMode.verticalList` | Initial display layout (`verticalList`, `horizontalColumns`, or `thumbnails`). |
| `initialSortColumn` | `BuiFileSortColumn` | `BuiFileSortColumn.name` | Initial sort column (`name`, `modified`, or `size`). |
| `initialSortAscending` | `bool` | `true` | Initial sort direction. |
| `initialShowHidden` | `bool` | `false` | Shows dot-prefixed hidden entries when `true`. |
| `filters` | `List<BuiFileFilterGroup>` | `const <BuiFileFilterGroup>[]` | Selectable glob/extension filter presets. |
| `initialFilterIndex` | `int` | `0` | Active index in `filters`. |
| `showSidebar` | `bool` | `true` | Shows the left Volumes/System/Bookmarks/Recent rail. |
| `showActionBar` | `bool` | `true` | Shows the bottom filename input and Confirm/Cancel bar. |
| `confirmLabel` | `String?` | `null` | Custom label overriding the default confirm button text. |
| `onConfirm` | `ValueChanged<List<String>>?` | `null` | Invoked with canonicalized selected path(s) on confirmation. |
| `onCancel` | `VoidCallback?` | `null` | Invoked when cancelled. |
| `onDirectoryChanged` | `ValueChanged<String>?` | `null` | Called whenever the active directory changes. |
| `onSelectionChanged` | `ValueChanged<List<BuiFileEntry>>?` | `null` | Called whenever the highlighted file selection changes. |
