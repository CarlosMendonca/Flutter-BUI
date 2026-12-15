---
title: Installation
weight: 1
description: "Add flutter_bui_panels to your Flutter project and mount your first declarative or controller-driven dockable workspace."
---

`flutter_bui_panels` runs 100% natively in Dart and Flutter across Linux, macOS, Windows, Web, iOS, and Android with zero native C/C++ FFI dependencies.

## Requirements

- **Dart SDK**: `^3.12.0`
- **Flutter SDK**: `>=3.44.0`
- **Peer dependency**: `flutter_bui` (`BuiApp` / `BuiScope` provides `BuiThemeData`, `BuiMetrics`, focus modes, and `BuiIcons`)

## Add Dependencies

```bash
flutter pub add flutter_bui flutter_bui_panels
```

Or add both packages manually to `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_bui: ^0.4.1
  flutter_bui_panels: ^0.4.1
```

## Quick Start (Declarative API)

Use `BuiPanelWorkspace.declarative(...)` when you want inline widget composition without writing a separate view registry:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';

void main() {
  runApp(
    BuiApp(
      title: 'BUI Panels Quick Start',
      theme: BuiThemeData.dark(),
      home: BuiPanelWorkspace.declarative(
        children: <BuiPanelLayoutElement>[
          BuiPanelRow(
            weights: const <double>[1.0, 3.0],
            children: <BuiPanelLayoutElement>[
              BuiPanelPane(
                id: 'sidebar',
                views: <BuiPanelView>[
                  BuiPanelView(
                    id: 'files',
                    title: 'Files',
                    icon: BuiIcons.fileFolder,
                    child: const Center(child: Text('Project Explorer')),
                  ),
                ],
              ),
              BuiPanelStage(
                child: BuiPanelPane(
                  id: 'editors',
                  views: <BuiPanelView>[
                    BuiPanelView(
                      id: 'main.dart',
                      title: 'main.dart',
                      icon: BuiIcons.fileText,
                      child: const Center(child: Text('Code Editor')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
```

## Quick Start (Controller-Driven API)

Use `BuiPanelWorkspaceController` and `BuiLayoutBuilder` when you want to register reusable view types, open/close views dynamically, subscribe to `controller.events`, or persist `layout.json`:

```dart
final doc = BuiLayoutBuilder.createDocument(
  root: BuiLayoutBuilder.row(
    weights: const <double>[1.0, 2.5],
    children: <BuiLayoutSpec>[
      BuiLayoutBuilder.view('files', id: 'files'),
      BuiLayoutBuilder.stage(
        child: BuiLayoutBuilder.view('editor', id: 'main.dart', title: 'main.dart'),
      ),
    ],
  ),
);

final controller = BuiPanelWorkspaceController(
  types: <String, BuiPanelViewType>{
    'files': BuiPanelViewType(
      type: 'files',
      title: 'Files',
      icon: BuiIcons.fileFolder,
      builder: (context, handle) => const Center(child: Text('Files')),
    ),
    'editor': BuiPanelViewType(
      type: 'editor',
      title: 'Editor',
      icon: BuiIcons.fileText,
      builder: (context, handle) => Center(child: Text(handle.title)),
    ),
  },
  options: BuiWorkspaceOptions(
    defaultLayout: doc,
    initialDocument: doc,
    persistence: BuiMemoryLayoutPersistence(),
  ),
);
```

## Theme & Symbol Notes

- **Automatic Dark & Light themes**: Wrap `BuiPanelWorkspace` inside `BuiApp` or `BuiScope`. `BuiPanelPalette.of(context)` derives all panel surfaces, tab bars, dividers, menus, and drop overlays from `BuiScope.themeOf(context)`.
- **Zero symbol collisions**: The declarative tabbed container is named `BuiPanelPane` (distinct from `flutter_bui`'s collapsible `BuiPanel` inspector section), so no `hide` clauses are needed.
