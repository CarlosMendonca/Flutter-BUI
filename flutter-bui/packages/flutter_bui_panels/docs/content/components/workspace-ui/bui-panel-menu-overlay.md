---
title: BuiPanelMenuOverlay
weight: 8
description: "Blender-styled cascading context menu popup with keyboard navigation, built-in actions, and per-view customizers."
---

`BuiPanelMenuOverlay` renders a Blender-styled cascading context menu popup with keyboard navigation (`ArrowUp`, `ArrowDown`, `ArrowRight`, `ArrowLeft`, `Enter`, `Space`, `Escape`), automatic viewport edge clamping, checkmarks, danger styling, shortcut hints, icons, and nested submenus driven by `BuiPanelMenuPopupState`.

## Cascading Context Menu & Keyboard Navigation

Open the menu overlay to hover or step with arrow keys into nested submenus (`Move to -> ...`), toggle checked items, or trigger danger actions. Clicking the translucent backdrop or pressing `Escape` dismisses the popup cleanly.

{{< flutter-preview route="/menu-overlay/cascading" height="360px" title="Cascading BuiPanelMenuOverlay" mode="auto" >}}
```dart
BuiPanelMenuOverlay(
  popup: BuiPanelMenuPopupState(
    panelId: 'editor-panel',
    anchor: const Offset(36, 36),
    entries: <BuiPanelMenuEntry>[
      BuiPanelMenuItem(
        id: BuiBuiltinMenuIds.maximize,
        label: 'Maximize',
        shortcut: 'Ctrl+Shift+Enter',
        onSelected: () => controller.toggleMaximize('editor-panel'),
      ),
      BuiPanelMenuItem(
        id: BuiBuiltinMenuIds.move,
        label: 'Move view to',
        submenu: <BuiPanelMenuEntry>[
          BuiPanelMenuItem(
            id: BuiBuiltinMenuIds.splitRight,
            label: 'New split right',
            onSelected: () {},
          ),
          BuiPanelMenuItem(
            id: BuiBuiltinMenuIds.splitBelow,
            label: 'New split below',
            onSelected: () {},
          ),
        ],
      ),
      const BuiPanelMenuSeparator(),
      BuiPanelMenuItem(
        id: BuiBuiltinMenuIds.close,
        label: 'Close Tab',
        shortcut: 'Ctrl+W',
        danger: true,
        onSelected: () {},
      ),
    ],
  ),
  viewport: viewportSize,
  palette: BuiPanelPalette.of(context),
  onDismiss: () => setState(() => popup = null),
)
```
{{< /flutter-preview >}}

## Per-View Menus & Workspace `panelMenuCustomizer`

Right-click any tab bar or click the `•••` icon in a `BuiPanelWorkspace` to inspect entries assembled from `BuiPanelViewType.menuBuilder`, built-in actions (`BuiBuiltinMenuIds`), and `BuiWorkspaceOptions.panelMenuCustomizer`—automatically cleaned by `tidyPanelMenuEntries`.

{{< flutter-preview route="/menu-overlay/customizer" height="360px" title="Workspace Panel Menu Customizer" mode="click" >}}
```dart
BuiWorkspaceOptions(
  panelMenuMode: BuiPanelMenuMode.standard,
  panelMenuCustomizer: (entries, context) => <BuiPanelMenuEntry>[
    BuiPanelMenuItem(
      id: 'pin',
      label: 'Log Region (${context.region.name})',
      onSelected: () {},
    ),
    const BuiPanelMenuSeparator(),
    ...entries,
  ],
)
```
{{< /flutter-preview >}}

## API Parameters

### `BuiPanelMenuOverlay`

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `popup` | `BuiPanelMenuPopupState` | *(required)* | Mutable popup state holding `panelId`, `entries`, `anchor`, active submenu `path`, and column layout helpers. |
| `viewport` | `Size` | *(required)* | Enclosing viewport size used to clamp cascading columns inside visible bounds and flip submenus leftward near the right edge. |
| `palette` | `BuiPanelPalette` | *(required)* | Resolved panel palette providing `menuBack`, `menuBorder`, `menuHover`, `menuText`, `menuTextSelected`, and `danger`. |
| `onDismiss` | `VoidCallback` | *(required)* | Invoked when clicking outside the menu, pressing `Escape` at the root level, or selecting a leaf action. |

### `BuiPanelMenuItem`

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | *(required)* | Visible menu row title. |
| `id` | `String?` | `null` | Optional identifier; built-in `BuiBuiltinMenuIds` automatically resolve matching Blender icons via `iconForBuiltinPanelMenuId`. |
| `shortcut` | `String?` | `null` | Optional right-aligned shortcut hint string. |
| `disabled` | `bool` | `false` | Disables pointer/keyboard activation and dims the row to `0.45` opacity. |
| `checked` | `bool?` | `null` | Renders a checkmark icon when `true` and exposes accessibility `checked` state. |
| `danger` | `bool` | `false` | Styles destructive actions with `palette.danger`. |
| `onSelected` | `VoidCallback?` | `null` | Action invoked after dismissing the menu on leaf selection. |
| `submenu` | `List<BuiPanelMenuEntry>` | `const []` | Nested menu entries opening a cascading submenu column. |
