---
title: BuiApp
weight: 1
description: "BuiApp is the top-level application shell matching upstream bui.App."
---

`BuiApp` is the top-level application shell matching upstream `bui.App`. It wraps `WidgetsApp` and `BuiScope` so desktop, web, and mobile apps get Blender's region background color, text selection highlight, `InterVariable` typography, localization delegates (for `EditableText`), hover shortcuts, and 128-entry coalescing undo stack without needing `MaterialApp`.

## Blender Interaction Parity

- Defaults to `BuiThemeData.dark()` (`Blender_Dark.xml`) and `BuiFocusMode.blenderClassic`.
- Automatically switches to `BuiFocusMode.fullAccessible` when OS screen-reader navigation is enabled.
- Supplies a single root `Overlay` and `BuiScope` LIFO popup stack for menus, dropdowns, popovers, and color pickers.

## Variations

### Minimal BuiApp Shell

Bootstraps a dark-themed Blender surface inspector directly inside `BuiApp`.

{{< flutter-preview route="/core-and-theming/bui-app/basic" height="260px" title="BuiApp — Minimal BuiApp Shell" mode="auto" >}}
```dart
BuiApp(
  title: 'Material Inspector',
  theme: BuiThemeData.dark(),
  home: BuiPanel(
    title: 'Surface',
    icon: BuiIcons.materialData,
    children: <Widget>[
      BuiNumberSlider(
        label: 'Roughness',
        value: roughness,
        onChanged: (double v) => setState(() => roughness = v),
      ),
      BuiCheckbox(
        label: 'Viewport Denoising',
        value: denoise,
        onChanged: (bool v) => setState(() => denoise = v),
      ),
    ],
  ),
);
```
{{< /flutter-preview >}}

### UI Scale & Accessible Focus

Adjust global UI density with `scale` and enable keyboard `Tab` focus rings with `BuiFocusMode.fullAccessible`.

{{< flutter-preview route="/core-and-theming/bui-app/scaled-and-accessible" height="300px" title="BuiApp — UI Scale & Accessible Focus" mode="click" >}}
```dart
BuiApp(
  title: 'Accessible Studio App',
  theme: BuiThemeData.dark(),
  scale: 1.15,
  focusMode: BuiFocusMode.fullAccessible,
  home: const RenderSettingsView(),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `title` | `String` | `'BUI Application'` | Window and task-switcher title passed to `WidgetsApp`. |
| `theme` | `BuiThemeData?` | `null` (`dark()`) | Active Blender theme preset (`BuiThemeData.dark()`, `.light()`, or customized copy). |
| `scale` | `double` | `1.0` | Global UI scale factor multiplying Blender's `20px` logical unit (`BuiMetrics`). |
| `focusMode` | `BuiFocusMode` | `BuiFocusMode.blenderClassic` | Desktop hover-first classic mode or `fullAccessible` full-widget `Tab` traversal. |
| `touchConfig` | `BuiTouchConfig` | `const BuiTouchConfig()` | Optional touch target enlargement settings for tablets and mobile devices. |
| `animationsEnabled` | `bool` | `true` | Toggles panel, scrollbar, and progress animations (also respects OS reduced-motion). |
| `undoStack` | `BuiUndoStack?` | `null` | Optional external 128-entry coalescing undo stack (`Ctrl+Z` / `Ctrl+Shift+Z`). |
| `pointerLockDelegate` | `BuiPointerLockDelegate?` | `null` | Optional custom desktop cursor-warping delegate for continuous-grab scrubbing. |
| `debugShowCheckedModeBanner` | `bool` | `false` | Shows Flutter's debug banner when `true`. |
| `home` | `Widget` | **required** | Root widget displayed inside the `BuiApp` navigator and `BuiScope`. |
