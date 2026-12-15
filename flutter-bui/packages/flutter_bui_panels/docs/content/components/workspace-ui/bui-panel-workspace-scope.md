---
title: BuiPanelWorkspaceScope
weight: 3
description: "InheritedWidget exposing the active BuiPanelWorkspaceController to descendant widgets via BuiPanelWorkspaceScope.of and maybeOf."
---

`BuiPanelWorkspaceScope` is an `InheritedWidget` mounted automatically by `BuiPanelWorkspace` that exposes the nearest `BuiPanelWorkspaceController` to any descendant widget inside panel content or custom `chrome`.

## Reading the Controller from Descendant Views

Call `BuiPanelWorkspaceScope.of(context)` inside any view widget to open sibling views, toggle maximize/overview, inspect `focusedViewId`, or trigger workspace resets without manually threading controller references through constructors.

{{< flutter-preview route="/workspace-scope/descendant-actions" height="360px" title="Descendant Workspace Actions" mode="auto" >}}
```dart
class QuickLauncherView extends StatelessWidget {
  const QuickLauncherView({super.key});

  @override
  Widget build(BuildContext context) {
    final workspace = BuiPanelWorkspaceScope.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('Focused: ${workspace.focusedViewId ?? "none"}'),
        BuiButton(
          text: 'Open Inspector Float',
          onPressed: () => workspace.openView(
            'inspector',
            options: const BuiOpenViewOptions(
              placement: BuiPanelPlacement.float(),
            ),
          ),
        ),
      ],
    );
  }
}
```
{{< /flutter-preview >}}

## Safe Optional Lookup with `maybeOf`

When writing reusable widgets that may be rendered either inside a `BuiPanelWorkspace` or standalone in a dialog or preview card, use `BuiPanelWorkspaceScope.maybeOf(context)` to gracefully adapt behavior.

{{< flutter-preview route="/workspace-scope/maybe-of-fallback" height="320px" title="Safe maybeOf(context) Fallback" mode="click" >}}
```dart
class AdaptiveInspectorWidget extends StatelessWidget {
  const AdaptiveInspectorWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final workspace = BuiPanelWorkspaceScope.maybeOf(context);
    if (workspace == null) {
      return const Text('Standalone mode (no enclosing BuiPanelWorkspace)');
    }
    return Text('Connected to workspace (${workspace.views.length} live views)');
  }
}
```
{{< /flutter-preview >}}

## API Parameters & Methods

| Member | Type / Signature | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `controller` | `BuiPanelWorkspaceController` | *(required)* | Workspace controller exposed to descendants. |
| `child` | `Widget` | *(required)* | Descendant subtree that can look up `controller`. |
| `maybeOf(context)` | `static BuiPanelWorkspaceController?` | — | Returns the nearest enclosing controller, or `null` if none is present. |
| `of(context)` | `static BuiPanelWorkspaceController` | — | Returns the nearest enclosing controller and asserts in debug mode if missing. |
| `updateShouldNotify` | `bool` | `!identical(old.controller, controller)` | Notifies dependents only when the controller instance itself changes. |
