---
title: Workspace Events & Close Guards
weight: 3
description: "Subscribe to typed BuiWorkspaceEvent streams and register synchronous or asynchronous BuiPanelCloseGuard hooks before closing views."
---

`BuiPanelWorkspaceController.events` exposes a typed broadcast `Stream<BuiWorkspaceEvent>` for auditing layout mutations, view opens/closes, focus changes, and camera navigation. For unsaved editors, `BuiPanelCloseGuard` blocks accidental tab closes, displays an amber dirty indicator on the tab, and still permits programmatic `close(force: true)` overrides.

## Subscribing to `BuiWorkspaceEvent`

Pattern-match on the sealed `BuiWorkspaceEvent` hierarchy to log telemetry, sync external toolbars, or trigger custom persistence hooks.

{{< flutter-preview route="/events-guards/event-stream" height="360px" title="Live Workspace Event Stream" mode="auto" >}}
```dart
final sub = controller.events.listen((BuiWorkspaceEvent event) {
  switch (event) {
    case BuiWorkspaceOpenEvent(:final view):
      log('Opened ${view.id} in ${view.placement.name}');
    case BuiWorkspaceCloseEvent(:final view):
      log('Closed ${view.id}');
    case BuiWorkspaceFocusEvent(:final viewId):
      log('Focused $viewId');
    case BuiWorkspaceNavigateEvent(:final framedId):
      log('Framed ${framedId ?? "overview"}');
    case BuiWorkspaceChangeEvent(:final document):
      log('Document changed (${document.views.length} views)');
  }
});
```
{{< /flutter-preview >}}

## Close Guards, Dirty Indicators & Force Close

Register a guard via `handle.guardClose(() => !isDirty)` or `handle.addCloseGuard(...)`. While any guard returns `false`, `BuiPanelTabBar` renders an amber `BuiPanelKeys.tabDirty(viewId)` dot and blocks `closeView(viewId)` unless `force: true` is passed.

{{< flutter-preview route="/events-guards/close-guards" height="360px" title="Dirty Close Guards & Force Close" mode="click" >}}
```dart
// Register a primary close guard inside a stateful view
handle.guardClose(() => !hasUnsavedChanges);

// Attempt normal close (returns false while dirty)
final closed = controller.closeView(handle.viewId);

// Override close guards after user confirms "Discard Changes"
controller.closeView(handle.viewId, force: true);
```
{{< /flutter-preview >}}

## API Reference

### Sealed `BuiWorkspaceEvent` Subtypes

| Subtype | Payload | Type | Description |
| :--- | :--- | :--- | :--- |
| `BuiWorkspaceChangeEvent` | `document` | `BuiLayoutDocument` | Emitted whenever the workspace document or navigation snapshot changes. |
| `BuiWorkspaceOpenEvent` | `view` | `BuiPanelViewInfo` | Emitted when a new view ID enters the document. |
| `BuiWorkspaceCloseEvent` | `view` | `BuiPanelViewInfo` | Emitted when a view ID is removed from the document. |
| `BuiWorkspaceFocusEvent` | `viewId` | `String?` | Emitted when workspace focus moves to another view or clears. |
| `BuiWorkspaceNavigateEvent` | `framedId` | `String?` | Emitted when the camera frames a node (`framedId`) or returns to overview (`null`). |

### Close Guard & Undo Stack API

| Member | Signature | Default | Description |
| :--- | :--- | :--- | :--- |
| `BuiPanelCloseGuard` | `typedef bool Function()` | — | Return `false` to block user closes and display the tab's amber dirty dot. |
| `addCloseGuard` | `VoidCallback addCloseGuard(String viewId, BuiPanelCloseGuard guard)` | — | Appends an additional close guard and returns a disposer callback. |
| `setPrimaryCloseGuard` | `void setPrimaryCloseGuard(String viewId, BuiPanelCloseGuard? guard)` | `null` | Sets or clears the primary guard (exposed as `handle.guardClose(guard)`). |
| `clearCloseGuards` | `void clearCloseGuards(String viewId)` | — | Removes both primary and additive guards for `viewId`. |
| `canCloseView` | `bool canCloseView(String viewId)` | — | Returns `true` only if the view exists, `rules.isClosable`, and every guard returns `true`. |
| `closeView` | `bool closeView(String viewId, {bool force = false, bool recordUndo = true})` | `force: false, recordUndo: true` | Closes a view, pushing a `BuiClosedTabRecord` onto the 20-entry undo stack when `recordUndo` is `true`. |
| `undoClose` / `reopenClosed` | `BuiPanelViewInfo? undoClose()` | — | Restores the most recently closed tab (using an exact layout snapshot if the document has not diverged). |
