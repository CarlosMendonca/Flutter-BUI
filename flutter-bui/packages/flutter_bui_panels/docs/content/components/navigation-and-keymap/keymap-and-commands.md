---
title: Keymap & Commands
weight: 2
description: "Platform-aware BuiPanelsKeymap mapping all 18 BuiPanelCommand actions with custom rebinding, unbinding, and gesture modifier keys."
---

`BuiPanelsKeymap` maps all 18 `BuiPanelCommand` actions to platform-aware key combinations (`Mod` resolves to `Cmd` on macOS and `Ctrl` on Linux/Windows), supports comma-separated fallback chords, and pairs with `BuiGestureKeys` for free-camera modifier chords.

## Interactive Command Palette & Platform Formatting

Click any command button below to execute `controller.executeCommand(cmd)` directly against the live workspace, and switch between Windows/Linux (`Ctrl`) and macOS (`⌘`) formatting via `BuiPanelsKeymap.formatBinding(cmd, isMac: ...)`.

{{< flutter-preview route="/keymap/command-palette" height="380px" title="Command Palette & Shortcut Formatting" mode="auto" >}}
```dart
// Execute any workspace command programmatically
controller.executeCommand(BuiPanelCommand.frameToggle);
controller.executeCommand(BuiPanelCommand.navigationOverview);
controller.executeCommand(BuiPanelCommand.shortcutsToggle);

// Format for display in menus or toolbars
final hint = controller.keymap.formatBinding(
  BuiPanelCommand.viewClose,
  isMac: controller.options.isMac,
); // 'Ctrl+W' or '⌘W'
```
{{< /flutter-preview >}}

## Rebinding Shortcuts & `BuiGestureKeys`

`BuiPanelsKeymap` is immutable—use `rebind`, `unbind`, or `mergedWith` to produce an updated keymap and apply it via `controller.setKeymap(...)` or `BuiPanelWorkspace(keymap: ...)`.

{{< flutter-preview route="/keymap/rebind-and-gestures" height="360px" title="Live Keymap Rebinding & Gesture Chords" mode="click" >}}
```dart
final customKeymap = BuiPanelsKeymap.defaults().mergedWith(
  const <BuiPanelCommand, String?>{
    BuiPanelCommand.panelFloat: 'Mod+Alt+F',
    BuiPanelCommand.panelHide: 'Mod+Alt+H',
    BuiPanelCommand.viewClose: 'Mod+Shift+W',
  },
);

controller.setKeymap(customKeymap);
```
{{< /flutter-preview >}}

## API Reference

### Default `BuiPanelsKeymap.defaults()` Bindings

| Command (`BuiPanelCommand`) | Label | Default Binding |
| :--- | :--- | :--- |
| `frameToggle` | Frame panel | `Mod+Shift+Enter` |
| `navigationBack` | Back | `Mod+Alt+ArrowLeft` |
| `navigationForward` | Forward | `Mod+Alt+ArrowRight` |
| `navigationOverview` | Overview | `Mod+Alt+ArrowUp,Mod+0` |
| `navigationStepOut` | Step out | `Escape` |
| `navigationLeft` | Panel to the left | `Alt+Shift+ArrowLeft` |
| `navigationRight` | Panel to the right | `Alt+Shift+ArrowRight` |
| `navigationUp` | Panel above | `Alt+Shift+ArrowUp` |
| `navigationDown` | Panel below | `Alt+Shift+ArrowDown` |
| `shortcutsToggle` | Shortcuts | `Mod+Shift+/,Mod+?,Mod+Shift+?` |
| `panelNext` | Next panel | `F6` |
| `panelPrevious` | Previous panel | `Shift+F6` |
| `tabNext` | Next tab | `Mod+Tab` |
| `tabPrevious` | Previous tab | `Mod+Shift+Tab` |
| `viewClose` | Close tab | `Mod+W` |
| `viewReopen` | Reopen closed tab | `Mod+Shift+T` |
| `panelFloat` | Float panel | `null` *(unbound)* |
| `panelHide` | Hide panel | `null` *(unbound)* |

### `BuiPanelsKeymap` & `BuiGestureKeys` Parameters

| Type / Member | Parameters / Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `BuiPanelsKeymap(bindings)` | `Map<BuiPanelCommand, String?>` | `BuiPanelsKeymap.defaults()` | Immutable command-to-combo map (`mergedWith`, `rebind`, `unbind`, `matchingCommands`, `formatBinding`). |
| `BuiPanelKeystroke` | `{required String key, BuiKeyModifiers modifiers}` | `modifiers: BuiKeyModifiers.none` | Platform-agnostic keystroke matched against combos via `normalizePanelKey`. |
| `BuiGestureKeys.pan` | `List<String>` | `const []` | Optional key chords enabling pointer pan in free mode. |
| `BuiGestureKeys.scale` | `List<String>` | `const ['space']` | Key chords for scale/pan camera drag (`Space`). |
| `BuiGestureKeys.rect` | `List<String>` | `const ['Mod+Alt+Shift', 'Mod+Shift']` | Modifier chords for marquee-rect framing. |
| `BuiGestureKeys.step` | `List<String>` | `const ['Mod+Alt']` | Modifier chords for hierarchical step-in/step-out. |
| `BuiGestureKeys.touchScale` | `List<String>` | `const ['Ctrl']` | Modifier chord for wheel/touch pinch scaling. |
