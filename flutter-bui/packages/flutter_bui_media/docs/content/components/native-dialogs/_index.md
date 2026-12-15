---
title: Native Dialogs
weight: 2
sidebar:
  open: true
---

Cross-platform OS file and directory pickers wrapped around `package:file_selector`, paired with immutable studio file-type filter presets.

## Why Use `BuiNativeFileDialog`?

- **Consistent cancellation semantics** — platform exceptions, unsupported mobile/web pickers, and user cancellations return `null` (or `const <String>[]` for `openFiles`) instead of throwing unhandled errors.
- **Automatic sanitization** — trims optional string arguments (`initialDirectory`, `suggestedName`, `confirmButtonText`) and rejects null bytes (`\x00`) on both input arguments and returned paths.
- **Studio filter presets** — `BuiFileTypeGroup` ships ready-made filter definitions for `.blend`, 3D interchange formats, HDR/raster images, video containers, and Python scripts, normalizing leading dots automatically.

{{< cards >}}
  {{< card link="bui-native-file-dialog/" title="BuiNativeFileDialog" subtitle="Single-file open, multi-file select, save location, and directory pickers with live workbench." icon="folder-open" >}}
  {{< card link="bui-file-type-group/" title="BuiFileTypeGroup" subtitle="5 built-in Blender/studio presets and custom extension, MIME, and Apple UTI normalization." icon="filter" >}}
{{< /cards >}}
