---
title: BuiHiddenPanelsTray
weight: 11
description: "Compact floating pill bar listing hidden panels for one-click restoration to their original docked, tabbed, or floating locations."
---

`BuiHiddenPanelsTray` renders a compact floating pill bar anchored at `Alignment.bottomLeft` whenever `controller.hiddenPanels` is non-empty. Each hidden panel appears as a clickable chip with its icon and selected tab title, restoring the panel back to its remembered `BuiRestoreTarget` (`BuiRestoreDocked`, `BuiRestoreTab`, or `BuiRestoreFloating`).

## Workspace Hide & One-Click Restore

Hide any panel via its `•••` menu (**Hide**) or the toolbar button, then click any chip in `BuiHiddenPanelsTray` to restore it to its prior split edge, parent tab strip, or floating rectangle.

{{< flutter-preview route="/hidden-tray/restore-workflow" height="360px" title="Built-In Hidden Panels Tray" mode="auto" >}}
```dart
BuiPanelWorkspace(
  controller: controller,
  showHiddenPanelsTray: true,
)
```
{{< /flutter-preview >}}

## Standalone `BuiHiddenPanelsTray`

Set `showHiddenPanelsTray: false` on `BuiPanelWorkspace` and mount `BuiHiddenPanelsTray` manually when you want to place the restore tray inside a custom status bar or external overlay.

{{< flutter-preview route="/hidden-tray/standalone" height="320px" title="Standalone BuiHiddenPanelsTray" mode="click" >}}
```dart
ListenableBuilder(
  listenable: controller,
  builder: (context, _) => BuiHiddenPanelsTray(
    controller: controller,
    palette: BuiPanelPalette.of(context),
  ),
)
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `controller` | `BuiPanelWorkspaceController` | *(required)* | Controller read for `hiddenPanels`, `titleOf(...)`, `iconOf(...)`, and invoked via `restorePanel(panelId)`. |
| `palette` | `BuiPanelPalette` | *(required)* | Resolved panel palette providing `menuBack`, `menuBorder`, `tabbar`, `border`, `accent`, `accentContrast`, `text`, and `textMuted`. |

> **Note:** When `controller.hiddenPanels` is empty, `BuiHiddenPanelsTray` automatically returns `const SizedBox.shrink()`.
