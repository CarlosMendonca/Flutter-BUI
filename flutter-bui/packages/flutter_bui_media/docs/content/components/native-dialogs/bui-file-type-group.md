---
title: BuiFileTypeGroup
description: Immutable file-type filter specification and Blender studio presets for BuiNativeFileDialog with automatic extension normalization.
weight: 2
---

`BuiFileTypeGroup` is an `@immutable` typed file-filter specification passed to `BuiNativeFileDialog` methods. It converts cleanly to `package:file_selector`'s `XTypeGroup` via `toXTypeGroup()`, normalizing extensions automatically.

## Studio File-Type Presets

`BuiFileTypeGroup` includes five `static const` presets tailored for Blender, 3D production pipelines, video review, and automation workflows: `blenderFiles`, `threeDAssets`, `images`, `videos`, and `pythonScripts`.

{{< flutter-preview route="/file-types/presets" height="400px" title="Studio File-Type Presets" mode="auto" >}}
```dart
// Pass one or more presets directly to BuiNativeFileDialog:
final path = await BuiNativeFileDialog.openFile(
  typeGroups: const <BuiFileTypeGroup>[
    BuiFileTypeGroup.blenderFiles,
    BuiFileTypeGroup.threeDAssets,
    BuiFileTypeGroup.images,
    BuiFileTypeGroup.videos,
    BuiFileTypeGroup.pythonScripts,
  ],
);
```
{{< /flutter-preview >}}

## Custom Filter & Extension Normalization

Define custom `BuiFileTypeGroup` filters using extensions (with or without leading `.`), MIME types, and Apple Uniform Type Identifiers (`uniformTypeIdentifiers`). Calling `toXTypeGroup()` trims whitespace, strips leading dots from each extension, removes blank entries, and maps empty lists to `null` as expected by `file_selector.XTypeGroup`.

{{< flutter-preview route="/file-types/custom" height="420px" title="Custom Filter Normalization" mode="auto" >}}
```dart
const openExrGroup = BuiFileTypeGroup(
  label: 'OpenEXR Passes',
  extensions: <String>['.exr', ' hdr ', 'cxr'],
  mimeTypes: <String>['image/x-exr'],
  uniformTypeIdentifiers: <String>['com.ilm.openexr-image'],
);

// Normalized extensions become ['exr', 'hdr', 'cxr']:
final xGroup = openExrGroup.toXTypeGroup();
```
{{< /flutter-preview >}}

## API Reference

### Constructor Parameters & Properties

| Property | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | *(required)* | Human-readable filter label shown in the OS file picker dropdown. |
| `extensions` | `List<String>` | `const <String>[]` | Accepted filename extensions with or without leading dots (e.g. `'blend'` or `'.blend'`). |
| `mimeTypes` | `List<String>` | `const <String>[]` | Optional MIME types used on Web, Android, and Linux portals (e.g. `'video/mp4'`). |
| `uniformTypeIdentifiers` | `List<String>` | `const <String>[]` | Optional Apple UTIs used by macOS and iOS pickers (e.g. `'public.movie'`). |

### Static Presets

| Preset | Label | Extensions |
| :--- | :--- | :--- |
| `BuiFileTypeGroup.blenderFiles` | `'Blender Files'` | `blend`, `blend1` |
| `BuiFileTypeGroup.threeDAssets` | `'3D Assets'` | `gltf`, `glb`, `fbx`, `obj`, `usd`, `usda`, `usdc`, `abc`, `stl`, `ply` |
| `BuiFileTypeGroup.images` | `'Images'` | `png`, `jpg`, `jpeg`, `exr`, `hdr`, `webp`, `tif`, `tiff`, `tga`, `bmp` |
| `BuiFileTypeGroup.videos` | `'Video Files'` | `mp4`, `mov`, `mkv`, `webm`, `avi`, `mxf` |
| `BuiFileTypeGroup.pythonScripts` | `'Python Scripts'` | `py` |

### Methods

| Method | Signature | Description |
| :--- | :--- | :--- |
| `toXTypeGroup` | `XTypeGroup toXTypeGroup()` | Converts this filter into `package:file_selector`'s `XTypeGroup`, trimming whitespace, stripping leading `.` characters from extensions, omitting blank entries, and passing `null` for empty lists. |
