---
title: BuiPanelShortcutsOverlay
weight: 12
description: "Modal keyboard shortcut cheat-sheet displaying active BuiPanelsKeymap bindings grouped by navigation and panel commands."
---

`BuiPanelShortcutsOverlay` displays a modal cheat-sheet of all bound `BuiPanelCommand` keyboard shortcuts (automatically formatted via `controller.keymap.formatBinding(cmd, isMac: controller.options.isMac)`) alongside contextual **Pointer & Camera** gestures tailored to the active `BuiNavigationMode`.

## Docked Mode Cheat-Sheet & Platform Formatting

Toggle between Windows/Linux (`Ctrl+Shift+Enter`) and macOS (`⇧⌘↩`) formatting, or rebind commands on `controller.keymap` and watch `BuiPanelShortcutsOverlay` reflect the updated bindings immediately.

{{< flutter-preview route="/shortcuts-overlay/docked" height="380px" title="Docked Shortcuts Overlay" mode="auto" >}}
```dart
BuiPanelShortcutsOverlay(
  controller: controller,
  palette: BuiPanelPalette.of(context),
  onDismiss: () => controller.executeCommand(BuiPanelCommand.shortcutsToggle),
)
```
{{< /flutter-preview >}}

## Free Navigation Mode Gestures

When `controller.navigationMode == BuiNavigationMode.free`, `BuiPanelShortcutsOverlay` automatically expands the **Pointer & Camera** column to include camera pan (`Middle drag / Space+drag`), zoom (`Ctrl+Scroll / Pinch`), and marquee framing (`Ctrl+Shift+drag`).

{{< flutter-preview route="/shortcuts-overlay/free-camera" height="380px" title="Free Navigation Shortcuts Overlay" mode="click" >}}
```dart
final controller = BuiPanelWorkspaceController(
  types: types,
  options: BuiWorkspaceOptions(
    navigationMode: BuiNavigationMode.free,
    isMac: false,
  ),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `controller` | `BuiPanelWorkspaceController` | *(required)* | Controller supplying `keymap`, `options.isMac`, and `navigationMode`. |
| `palette` | `BuiPanelPalette` | *(required)* | Resolved Blender Dark/Light panel palette for card surface, keycap pills, and borders. |
| `onDismiss` | `VoidCallback` | *(required)* | Invoked when tapping the dimmed modal backdrop (`BuiPanelKeys.shortcutsOverlay`). |
