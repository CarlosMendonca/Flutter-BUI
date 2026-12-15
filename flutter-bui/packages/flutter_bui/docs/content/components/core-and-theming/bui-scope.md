---
title: BuiScope
weight: 2
description: "BuiScope mirrors upstream BKContext (kit_core.c)."
---

`BuiScope` mirrors upstream `BKContext` (`kit_core.c`). Embed it inside an existing `MaterialApp` or nest multiple `BuiScope` widgets to override theme, UI scale, focus mode, or undo isolation for specific panels.

## Blender Interaction Parity

- Coordinates hover-first shortcuts (`Ctrl+C`, `Ctrl+V`, `Backspace`, `-`, `Ctrl+Wheel`) via `BuiHoverRegistry`.
- Hosts `BuiPointerSweepArena` for `2px`-sampled checkbox/toggle/decorator drag-sweeps and vertical multi-number drags.
- Provides the modal `RepaintBoundary` Eyedropper sampler used by `BuiColorPicker` and a `0.5s` delayed Blender tooltip layer.

## Variations

### Nested Theme Override

Render side-by-side Blender Dark and Blender Light subtrees inside a single application.

{{< flutter-preview route="/core-and-theming/bui-scope/nested-theme" height="260px" title="BuiScope — Nested Theme Override" mode="auto" >}}
```dart
BuiRow(
  spacing: 12,
  children: <Widget>[
    BuiScope(
      theme: BuiThemeData.dark(),
      child: const ExposureControls(),
    ),
    BuiScope(
      theme: BuiThemeData.light(),
      child: const ExposureControls(),
    ),
  ],
);
```
{{< /flutter-preview >}}

### Dynamic UI Scale Scope

Switch a nested subtree between compact (`0.9x`), studio (`1.0x`), and touch (`1.25x`) scale densities.

{{< flutter-preview route="/core-and-theming/bui-scope/ui-scale" height="260px" title="BuiScope — Dynamic UI Scale Scope" mode="click" >}}
```dart
BuiScope(
  theme: BuiScope.themeOf(context),
  scale: 1.25,
  child: BuiBox(
    children: <Widget>[
      BuiButton(text: 'Add', icon: BuiIcons.add, onPressed: () {}),
    ],
  ),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `theme` | `BuiThemeData?` | `null` (`dark()`) | Theme supplied to descendants via `BuiScope.themeOf(context)`. |
| `scale` | `double` | `1.0` | UI scale multiplier exposed through `BuiScope.metricsOf(context)`. |
| `focusMode` | `BuiFocusMode` | `BuiFocusMode.blenderClassic` | Focus traversal mode for descendants. |
| `touchConfig` | `BuiTouchConfig` | `const BuiTouchConfig()` | Touch ergonomics configuration for descendant controls. |
| `animationsEnabled` | `bool` | `true` | Enables or disables subtree micro-animations. |
| `undoStack` | `BuiUndoStack?` | `null` | Optional custom undo stack instance for this scope. |
| `pointerLockDelegate` | `BuiPointerLockDelegate?` | `null` | Optional cursor-warping delegate overriding the platform default. |
| `recentSearchCache` | `BuiRecentSearchCache?` | `null` | Optional shared 64-entry MRU cache boosting recent dropdown/menu picks. |
| `child` | `Widget` | **required** | Descendant widget tree wrapped by this scope. |
