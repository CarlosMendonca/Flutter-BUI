---
title: BuiPanelViewScope
weight: 4
description: "InheritedWidget exposing each panel view's BuiPanelViewHandle for updating titles, icons, badges, params, and close guards."
---

`BuiPanelViewScope` is an `InheritedWidget` wrapped around every view body by `BuiPanelFrame`. It provides the enclosing view's `BuiPanelViewHandle` so deeply nested child widgets can mutate their own tab title, icon, badge, params, close guard, or visibility without prop drilling.

## Controlling Tab Metadata via `BuiPanelViewScope.of(context)`

Any nested widget inside a panel view can look up its `BuiPanelViewHandle` to update `setTitle`, `setBadge`, `setIcon`, `setParams`, `hide()`, or `close()`.

{{< flutter-preview route="/view-scope/handle-controls" height="360px" title="Self-Mutating View via BuiPanelViewScope" mode="auto" >}}
```dart
class DeepViewControls extends StatelessWidget {
  const DeepViewControls({super.key});

  @override
  Widget build(BuildContext context) {
    final handle = BuiPanelViewScope.of(context);
    return Wrap(
      spacing: 8,
      children: <Widget>[
        BuiButton(
          text: 'Rename Tab',
          onPressed: () => handle.setTitle('Renamed View'),
        ),
        BuiButton(
          text: 'Set Text Badge',
          onPressed: () => handle.setBadge(const BuiPanelBadge.text('4')),
        ),
        BuiButton(
          text: 'Hide Panel',
          onPressed: handle.hide,
        ),
      ],
    );
  }
}
```
{{< /flutter-preview >}}

## Reading Scale & Overlay Titlebar Insets

When a panel uses `BuiTabbarMode.overlay` or content scaling (`BuiViewRules.minSize`), `BuiPanelViewScope.of(context)` exposes `handle.scale` and `handle.titlebar` (`BuiPanelTitlebarMetrics.height` and `insetEnd`) so headers never collide with overlay controls.

{{< flutter-preview route="/view-scope/overlay-metrics" height="340px" title="Overlay Titlebar Metrics & Scale" mode="click" >}}
```dart
class OverlayAwareHeader extends StatelessWidget {
  const OverlayAwareHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final handle = BuiPanelViewScope.of(context);
    final metrics = handle.titlebar;
    return Padding(
      padding: EdgeInsets.only(right: metrics.insetEnd),
      child: Text(
        '${handle.title} • scale ${handle.scale.toStringAsFixed(2)} • '
        'barH ${metrics.height.toStringAsFixed(0)}px',
      ),
    );
  }
}
```
{{< /flutter-preview >}}

## API Parameters & Methods

| Member | Type / Signature | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `handle` | `BuiPanelViewHandle` | *(required)* | Imperative handle bound to the enclosing view ID. |
| `child` | `Widget` | *(required)* | Descendant view widget tree. |
| `maybeOf(context)` | `static BuiPanelViewHandle?` | — | Returns the enclosing view handle, or `null` outside a panel view. |
| `of(context)` | `static BuiPanelViewHandle` | — | Returns the enclosing view handle and asserts in debug mode if missing. |
| `updateShouldNotify` | `bool` | `oldWidget.handle.viewId != handle.viewId` | Notifies dependents when the scoped `viewId` changes. |
