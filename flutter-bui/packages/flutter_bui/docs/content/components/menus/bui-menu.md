---
title: BuiMenu
weight: 1
description: "BuiMenu ports BK_menu (kit_menus.c)."
---

`BuiMenu` ports `BK_menu` (`kit_menus.c`). Summon it imperatively at any global offset with `BuiMenu.show(...)` or render it inline. Opening a menu lets users immediately start typing to flatten nested submenus (`"Submenu ▸ Item"`) via `BuiStringSearch` and `BuiRecentSearchCache`.

## Blender Interaction Parity

- Supports `BuiMenuItem`, `BuiMenuItem.section(...)`, `BuiMenuItem.separator()`, right-aligned shortcut hints, checkboxes, and hover-opened submenus.
- Full keyboard support: `ArrowUp`/`Down`/`Left`/`Right`, `Enter`, `Backspace`, and `Escape`.

## Variations

### Context Menu Popup & Inline Preview

Launch a floating overlay context menu via `BuiMenu.show` or inspect an inline `BuiMenu`.

{{< flutter-preview route="/menus/bui-menu/inline-and-popup" height="290px" title="BuiMenu — Context Menu Popup & Inline Preview" mode="auto" >}}
```dart
BuiMenu.show(
  context: context,
  position: globalOffset,
  title: 'Object Context Menu',
  items: <BuiMenuItem>[
    const BuiMenuItem.section('Object Actions'),
    BuiMenuItem(label: 'Duplicate Objects', icon: BuiIcons.duplicate, shortcut: 'Shift D', onSelected: onDup),
    const BuiMenuItem.separator(),
    BuiMenuItem(label: 'Delete', icon: BuiIcons.trash, shortcut: 'X', onSelected: onDelete),
  ],
);
```
{{< /flutter-preview >}}

### Nested Submenus & Checkboxes

Hover `Add Mesh` to cascade its submenu, toggle checkboxes, or type `'sun'` to fuzzy-find nested actions.

{{< flutter-preview route="/menus/bui-menu/submenus-and-checks" height="260px" title="BuiMenu — Nested Submenus & Checkboxes" mode="click" >}}
```dart
BuiMenuButton(
  text: 'Open Nested Menu',
  icon: BuiIcons.add,
  items: <BuiMenuItem>[
    BuiMenuItem(
      label: 'Add Mesh',
      icon: BuiIcons.meshCube,
      submenu: <BuiMenuItem>[
        BuiMenuItem(label: 'Cube', icon: BuiIcons.meshCube, onSelected: onCube),
        BuiMenuItem(label: 'Sun Light', icon: BuiIcons.lightSun, onSelected: onSun),
      ],
    ),
    const BuiMenuItem.separator(),
    BuiMenuItem(label: 'Auto Smooth Normals', checked: autoSmooth, onCheckedChanged: onAutoSmooth),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `items` | `List<BuiMenuItem>` | **required** | Ordered actions, `section` headers, `separator` dividers, checkboxes, and submenus. |
| `title` | `String?` | `null` | Optional top heading rendered inside the menu box. |
| `minWidth` | `double?` | `null` | Minimum logical width of the menu surface. |
| `onDismissRequest` | `VoidCallback?` | `null` | Callback fired when an inline menu requests dismissal. |
