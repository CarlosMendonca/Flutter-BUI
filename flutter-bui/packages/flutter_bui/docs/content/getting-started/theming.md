---
title: Theming & Ergonomics
weight: 2
description: "Configure Blender 5.x Dark and Light theme presets, 20 BuiWidgetColors sets, DPI scaling, high contrast, and keyboard focus modes."
---

`flutter_bui` ships verbatim **Blender 5.x Dark** (`BuiThemeData.dark()`) and **Blender 5.x Light** (`BuiThemeData.light()`) theme presets extracted directly from upstream `kit_theme_presets.c`.

## Switching Built-In Presets

Pass `theme` to `BuiApp` or any nested `BuiScope`, or look up a preset by name with `BuiThemeData.byName(...)`:

```dart
final BuiThemeData theme = isDark
    ? BuiThemeData.dark()
    : BuiThemeData.light();

BuiApp(
  theme: theme,
  scale: 1.0,
  home: const MyWorkspace(),
);
```

`BuiThemeData.byName` resolves `'dark'`, `'blender dark'`, `'light'`, and `'blender light'` (case-insensitive) and returns `null` for unknown names.

## Anatomy of `BuiThemeData`

Every `BuiThemeData` instance defines:

- **20 `BuiWidgetColors` sets**: `regular`, `tool`, `toggle`, `radio`, `option`, `textfield`, `num`, `numslider`, `menu`, `pulldown`, `menuBack`, `menuItem`, `listItem`, `box`, `scroll`, `progress`, `tooltip`, `tab`, `pieMenu`, and `curve`.
- **27 workspace & editor surface tokens**: `regionBg`, `headerBg`, `tabsBg`, `panelHeader`, `panelBack`, `panelSubBack`, `panelOutline`, `text`, `textHi`, `emboss`, `cursor`, `selection`, file-browser chrome (`fileBack`, `fileText`, `fileHeader`, `fileRowAlternate`), node-editor surfaces (`nodeBack`, `nodeGrid`, `nodeWire`, `nodeBody`, `nodeOutline`, `nodeSelected`, `nodeActive`), and area borders (`areaHeader`, `editorBorder`, `editorOutline`, `editorOutlineActive`).
- **Customizing with `copyWith` & `lerp`**: Override individual colors or animate smoothly between themes using `BuiThemeData.lerp(a, b, t)`.

```dart
final BuiThemeData customDark = BuiThemeData.dark().copyWith(
  toggle: BuiThemeData.dark().toggle.copyWith(
    innerSelected: const Color(0xFF3E8E7E),
  ),
);
```

## UI Scale (`BuiMetrics`)

Blender's layout grid is anchored to a `20px` logical control unit (`metrics.unitDouble`), scaled cleanly by `BuiApp.scale` / `BuiScope.scale`:

| Scale | Control Height (`1u`) | Recommended Environment |
| :--- | :--- | :--- |
| `0.9` | `18px` | Ultra-dense multi-monitor studio workstations |
| `1.0` | `20px` | Standard desktop Blender parity (default) |
| `1.2` – `1.35` | `24px` – `27px` | High-comfort desktop or touch/tablet workspaces |

## Focus Modes & Accessibility

- **`BuiFocusMode.blenderClassic`** *(default)*: Matches Blender's desktop ergonomics—hover shortcuts (`Ctrl+C`, `Ctrl+V`, `Backspace`, `-`, `Ctrl+Wheel`) fire under the pointer while `Tab` cycles text inputs.
- **`BuiFocusMode.fullAccessible`**: Enables full keyboard `Tab` traversal and visible focus rings across every interactive widget. Automatically activated whenever `MediaQuery.accessibleNavigationOf(context)` is `true`.
- **High contrast & reduced motion**: `BuiScope.themeOf(context)` automatically elevates borders and contrast when OS high-contrast mode is enabled, and `BuiScope.animationsEnabledOf(context)` respects `MediaQuery.disableAnimationsOf(context)`.
- **Touch configuration**: Pass `touchConfig: const BuiTouchConfig(...)` to enlarge hit targets on touch screens without distorting desktop density.
