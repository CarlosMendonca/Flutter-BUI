---
title: BuiPanelUndoToast
weight: 10
description: "Accessible bottom-center live-region toast allowing users to reopen a recently closed panel tab with one click."
---

`BuiPanelUndoToast` is a bottom-center pill notification announced as a `Semantics(liveRegion: true)` banner whenever a user closes a tab. It displays the closed view's title, an accented **Undo** pill with an optional platform-formatted shortcut hint (such as `Ctrl+Shift+T` or `⇧⌘T`), and a dismiss button.

## Standalone Undo Toast

Mount `BuiPanelUndoToast` inside any `Stack` to customize placement or pair it with custom close flows. Toggle the shortcut hint (`Ctrl+Shift+T` vs `⇧⌘T`) or trigger Undo and Dismiss below.

{{< flutter-preview route="/undo-toast/standalone" height="300px" title="Standalone BuiPanelUndoToast" mode="auto" >}}
```dart
BuiPanelUndoToast(
  toast: const BuiUndoToastState(
    viewId: 'shader.glsl',
    title: 'shader.glsl',
  ),
  palette: BuiPanelPalette.of(context),
  shortcutHint: controller.keymap.formatBinding(
    BuiPanelCommand.viewReopen,
    isMac: controller.options.isMac,
  ),
  onUndo: controller.undoClose,
  onDismiss: controller.dismissUndoToast,
)
```
{{< /flutter-preview >}}

## Live Close & Exact Tree Snapshot Undo

Close any tab in the workspace below (click `×`, middle-click the tab, or press `Ctrl+W`). `BuiPanelWorkspace` shows `BuiPanelUndoToast` for `BuiWorkspaceOptions.undoToastDuration` (default `5s`), and clicking **Undo** restores the exact pre-close split geometry.

{{< flutter-preview route="/undo-toast/live-close-undo" height="360px" title="Live Tab Close & Undo Restoration" mode="click" >}}
```dart
final controller = BuiPanelWorkspaceController(
  types: types,
  options: BuiWorkspaceOptions(
    initialDocument: doc,
    undoToastDuration: const Duration(seconds: 6),
  ),
);

BuiPanelWorkspace(
  controller: controller,
  showUndoToast: true,
)
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `toast` | `BuiUndoToastState` | *(required)* | Immutable record containing `viewId` and `title` of the most recently closed tab. |
| `palette` | `BuiPanelPalette` | *(required)* | Resolved panel palette providing `toastBackground`, `toastText`, `accent`, `accentContrast`, and `shadow`. |
| `shortcutHint` | `String?` | *(required)* | Optional formatted shortcut string rendered inside the Undo pill (pass `null` to omit). |
| `onUndo` | `VoidCallback` | *(required)* | Invoked when the user clicks the Undo button (`BuiPanelKeys.undoButton`). |
| `onDismiss` | `VoidCallback` | *(required)* | Invoked when the user clicks the dismiss `×` icon. |
