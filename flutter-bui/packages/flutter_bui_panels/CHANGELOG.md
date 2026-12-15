# Changelog

All notable changes to `flutter_bui_panels` will be documented in this file.

## 0.4.1

- Added the interactive `BuiPanelWorkspace` widget UI (tabbed and floating panels, draggable split dividers, spatial drop-target overlays, built-in workspace menus, camera navigation, and undo toasts) along with the interactive Showcase App in `example/`.
- Upgraded Flutter SDK target to `3.50.3` (Dart `3.14.3`, `environment: sdk: ^3.12.0`, `flutter: '>=3.44.0'`) and updated dependencies (`flutter_bui: ^0.4.1`, `collection: ^1.19.1`, `meta: ^1.16.0`, `flutter_lints: ^6.0.0`).
- Removed CocoaPods references from `example/macos/` (Swift Package Manager only).
- Synced upstream `BUI` reference submodule to `4037f759` and cleaned up `dart doc --validate-links` warnings and README links.

## 0.4.0

- Initial public `pub.dev` release of `flutter_bui_panels`, a 100% native Dart & Flutter port of BUI Panels (`addons/bui-panels`) with zero `libbui` C/C++ FFI dependencies.
- Added the full layout document model (`BuiLayoutDocument`, `BuiLayoutNode`, `BuiSplitNode`, `BuiStageNode`, `BuiPanelNode`, `BuiFloatingPanel`, `BuiHiddenPanel`, `BuiViewInstance`, `BuiPanelAllow`), deterministic `BuiLayoutBuilder` DSL, upstream `layout.json` schema serialization, tree normalization, constrained divider drag solver (`BuiBoundaryDrag`), spatial drop-target math, and pluggable `BuiLayoutPersistence` (memory and file adapters).
- Added the navigation and camera engine (`BuiNavigationMode.docked` and `BuiNavigationMode.free`, panel/group framing, maximize/restore sessions, back/forward history, overview mode, step-out, 2D geometric directional focus navigation, free-camera pan/zoom/swipe with spring physics and rubber-banding, and rebindable `BuiPanelsKeymap`).
- Added `BuiPanelWorkspaceController`, `BuiPanelViewType`, `BuiPanelViewHandle` (dynamic title, icon, badge, close guards), `BuiWorkspaceEvent` broadcast stream, placement-rule enforcement, and closed-tab undo stack with toast state.
