---
title: BuiPanelWorkspace
weight: 1
description: "Primary dockable panel workspace widget with drag-and-drop docking, divider snapping, floating windows, and spatial camera navigation."
---

`BuiPanelWorkspace` is the primary interactive workspace widget in `flutter_bui_panels`. Driven by a `BuiPanelWorkspaceController`, it renders docked fractal split trees, a persistent central stage, tabbed panels with badges and close guards, Shift-snap split dividers, full drag-and-drop docking/tear-off, 8-way resizable floating windows, context menus, keyboard shortcuts, and Overview / Free Camera navigation.

## Docked IDE Workspace

Bind a `BuiPanelWorkspaceController` to `BuiPanelWorkspace`. Drag split dividers (hold `Shift` to snap to `25%`, `33.3%`, `50%`, `66.7%`, `75%`; double-click to equalize), reorder tabs, drag tabs to panel edges to split, or double-click a tab bar to maximize/frame a panel.

{{< flutter-preview route="/workspace/docked-ide" height="380px" title="Docked IDE Workspace" mode="auto" >}}
```dart
BuiPanelWorkspace(
  controller: controller,
  showHiddenPanelsTray: true,
  showUndoToast: true,
  enableKeyboardShortcuts: true,
)
```
{{< /flutter-preview >}}

## Custom Backdrop, Empty Slots, and Chrome HUD

Use `backdrop`, `stageEmpty`, `empty`, and `chrome` to brand empty states or overlay custom HUD controls directly above the workspace without wrapping extra `Stack` layers.

{{< flutter-preview route="/workspace/custom-chrome" height="380px" title="Custom Slots & HUD Chrome" mode="click" >}}
```dart
BuiPanelWorkspace(
  controller: controller,
  backdrop: const CustomGridBackdrop(),
  stageEmpty: const Center(child: Text('Stage is empty — open a document')),
  empty: const Center(child: Text('No open panels — click Reset')),
  chrome: Align(
    alignment: Alignment.topRight,
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: BuiButton(text: 'Reset', onPressed: controller.reset),
    ),
  ),
)
```
{{< /flutter-preview >}}

## Floating Panels, Hidden Tray, and Undo Toast

Toggle built-in overlays via `showHiddenPanelsTray` and `showUndoToast`. Floating panels can be moved by dragging their tab bar, resized from any of 8 edges/corners, or re-docked onto any panel edge.

{{< flutter-preview route="/workspace/floating-and-tray" height="380px" title="Floating Panels, Hidden Tray & Undo Toast" mode="click" >}}
```dart
BuiPanelWorkspace(
  controller: controller,
  showHiddenPanelsTray: true,
  showUndoToast: true,
)
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `controller` | `BuiPanelWorkspaceController` | *(required)* | Reactive workspace controller managing layout document, view types, focus, drag targets, and camera state. |
| `keymap` | `BuiPanelsKeymap?` | `null` | Optional keymap override applied to `controller` on mount and updates. |
| `backdrop` | `Widget?` | `null` | Optional widget rendered behind the stage backdrop surface. |
| `stageEmpty` | `Widget?` | `null` | Optional placeholder widget shown inside an empty `BuiStageNode`. |
| `empty` | `Widget?` | `null` | Optional placeholder widget shown when the workspace has no open docked or floating panels. |
| `chrome` | `Widget?` | `null` | Optional HUD/chrome widget overlaid above workspace panels. |
| `showHiddenPanelsTray` | `bool` | `true` | Whether to render the built-in `BuiHiddenPanelsTray` when one or more panels are hidden. |
| `showUndoToast` | `bool` | `true` | Whether to render the built-in `BuiPanelUndoToast` after closing a tab. |
| `enableKeyboardShortcuts` | `bool` | `true` | Whether to capture and dispatch workspace keyboard commands via `BuiPanelsKeymap`. |
| `autofocus` | `bool` | `false` | Whether the workspace `FocusNode` requests focus automatically on mount. |

### Static Factory

`BuiPanelWorkspace.declarative(...)` delegates directly to [`BuiDeclarativePanelWorkspace`](../bui-declarative-panel-workspace/) for inline declarative widget composition.
