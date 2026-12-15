# Changelog

All notable changes to `flutter_bui` will be documented in this file.

## 0.4.1

- Ported upstream BUI PR #79 (`4037f759`) to `BuiTreeView`: added optional `rowHeight` (`row_h`) and `indent` (`indent`) metrics that govern row layout, scrolling, hit-testing, hierarchy guide lines, keyboard navigation, and restriction drag-sweep columns while defaulting to Blender's `metrics.unitDouble` and `0.7 * unit`.
- Added host-drawn row-mark hooks (`BuiTreeView.rowIconBuilder`, `BuiTreeView.disclosureBuilder`, `BuiTreeRowIconContext`, `BuiTreeRowMarkPart`, `BuiTreeRowIconBuilder`, plus `BuiTreeItem.iconWidget`) matching upstream `BK_tree_set_row_icon`, with unprefixed aliases exported in `package:flutter_bui/components.dart` and full backwards compatibility for existing `BuiTreeItem.icon` callers.
- Upgraded Flutter SDK target to `3.50.3` (Dart `3.14.3`, `environment: sdk: ^3.12.0`, `flutter: '>=3.44.0'`), upgraded dependencies to latest stable (`flutter_svg: ^2.6.0`, `vector_graphics: ^1.3.2`, `ffi: ^2.2.0`, `collection: ^1.19.1`, `meta: ^1.16.0`, `path: ^1.9.1`, `flutter_lints: ^6.0.0`), regenerated `bui_icons.bin` with `vector_graphics_compiler 1.3.8`, and removed deprecated `package:flutter/material.dart` imports so `flutter_bui` depends purely on `package:flutter/widgets.dart`.
- Decoupled `example/` from `flutter_bui_media` (App #18 now showcases built-in `BuiProceduralVideoController` + modal `BuiFileDialog`), removed the obsolete Linux ALSA `volume_controller` stub, and aligned the macOS runner on 100% CocoaPods-free Swift Package Manager (`FlutterGeneratedPluginSwiftPackage`, `MACOSX_DEPLOYMENT_TARGET = 12.0`).
- Synced upstream `BUI` reference submodule to `4037f759` and cleaned up `dart doc --validate-links` warnings and README links.

## 0.4.0

- Initial public `pub.dev` release of `flutter_bui`, a 100% native Dart & Flutter port of Blender's standalone BUI widget toolkit with zero `libbui` C/C++ FFI dependencies.
- Added all 45+ Blender 5.x UI components across layout, numbers, text, booleans, choices, buttons, media, data views, menus, pie menus, rich editors, node editor, file browser, and virtualized widgets (`BuiDataTable`, `BuiVirtualList`, `BuiChatList`).
- Added dual public barrel exports: prefixed `package:flutter_bui/flutter_bui.dart` and unprefixed `package:flutter_bui/components.dart`.
- Added verbatim Dark and Light `BuiThemeData` presets, 3-layer roundbox widget painting (`BuiWidgetPainter`), 4-corner layout stitching (`BuiStitchScope`), embedded `InterVariable` typography, and all 787 Blender vector/procedural icons.
- Added Blender micro-interactions: inline Python-like math expression evaluation (`BuiExprEvaluator`), fuzzy search (`BuiStringSearch`), pure-Dart `dart:ffi` OS cursor-warp scrubbing (`BuiPointerLockDelegate`) with safe stubs on Web/Wayland/mobile/tests, coalescing `BuiUndoStack`, and full `Semantics` accessibility (`BuiFocusMode.blenderClassic` and `BuiFocusMode.fullAccessible`).
- Included the unified 18-app interactive BUI Showcase Gallery in `example/`.
