---
title: Installation
weight: 1
description: "Install flutter_bui, bootstrap a BuiApp without MaterialApp or CupertinoApp, and choose between prefixed or unprefixed barrel exports."
---

`flutter_bui` is a pure Dart/Flutter package requiring **Dart `^3.12.0`** and **Flutter `>=3.44.0`**. It runs on Linux, macOS, Windows, Web, Android, and iOS without linking any native `libbui` C/C++ libraries.

## Add the Dependency

```bash
flutter pub add flutter_bui
```

Or add it directly in `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_bui: ^0.4.1
```

## Minimal Application (`BuiApp`)

`BuiApp` wraps `WidgetsApp` and `BuiScope` so you do not need `MaterialApp` or `CupertinoApp`. It configures Blender's region background color, text selection highlight, `InterVariable` typography, hover shortcut registry, 128-entry coalescing undo stack, and overlay popup stack out of the box.

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

void main() => runApp(const MaterialInspectorApp());

class MaterialInspectorApp extends StatefulWidget {
  const MaterialInspectorApp({super.key});

  @override
  State<MaterialInspectorApp> createState() => _MaterialInspectorAppState();
}

class _MaterialInspectorAppState extends State<MaterialInspectorApp> {
  double _roughness = 0.35;
  bool _denoise = true;

  @override
  Widget build(BuildContext context) {
    return BuiApp(
      title: 'Material Inspector',
      theme: BuiThemeData.dark(),
      home: Padding(
        padding: const EdgeInsets.all(12),
        child: BuiPanel(
          title: 'Surface',
          children: <Widget>[
            BuiNumberSlider(
              label: 'Roughness',
              value: _roughness,
              min: 0.0,
              max: 1.0,
              onChanged: (double v) => setState(() => _roughness = v),
            ),
            BuiCheckbox(
              label: 'Viewport Denoising',
              value: _denoise,
              onChanged: (bool v) => setState(() => _denoise = v),
            ),
          ],
        ),
      ),
    );
  }
}
```

## Embedding Inside an Existing `MaterialApp`

If your application already uses `MaterialApp` or `CupertinoApp`, wrap only the studio region in [`BuiScope`](../../components/core-and-theming/bui-scope/):

```dart
BuiScope(
  theme: BuiThemeData.dark(),
  scale: 1.0,
  child: Container(
    color: BuiThemeData.dark().regionBg,
    child: const MyInspectorPanel(),
  ),
)
```

## Platform Notes

- **Desktop cursor warping**: Continuous-grab scrubbing on `BuiNumberField` and `BuiNumberSlider` optionally warps the cursor across screen edges on Windows (`user32.dll`), macOS (`CoreGraphics`), and X11 (`libX11`/`libgdk-3`), with automatic fallback on Wayland, Web, mobile, and `FLUTTER_TEST`.
- **Web & mobile**: All 66 widgets—including `BuiFileBrowser` (via `BuiMemoryFileSystemProvider`) and `BuiVideo` (via `BuiProceduralVideoController`)—run 100% natively on Flutter Web and mobile.
- **License**: `flutter_bui` is licensed under `GPL-3.0-or-later`, matching upstream BUI and Blender.
