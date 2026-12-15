---
title: BuiMenuBar
weight: 2
description: "BuiMenuBar renders Blender's 26px theme.headerBg menu strip (File, Edit, Render, ...)."
---

`BuiMenuBar` renders Blender's `26px` `theme.headerBg` menu strip (`File`, `Edit`, `Render`, ...). While any menu is open, moving the pointer across sibling top-level labels immediately switches the active dropdown with zero extra clicks.

## Blender Interaction Parity

- Accepts `trailing` widgets (such as Scene/View Layer selectors or theme toggles) aligned flush to the right edge.

## Variations

### Blender Top Header Menu Bar

Click `File`, then glide horizontally across `Edit` and `Render` to switch menus seamlessly.

{{< flutter-preview route="/menus/bui-menu-bar/blender-topbar" height="240px" title="BuiMenuBar — Blender Top Header Menu Bar" mode="auto" >}}
```dart
BuiMenuBar(
  menus: <(String, List<BuiMenuItem>)>[
    ('File', <BuiMenuItem>[
      BuiMenuItem(label: 'New', icon: BuiIcons.fileNew, shortcut: 'Ctrl N', onSelected: onNew),
      BuiMenuItem(label: 'Open…', icon: BuiIcons.fileFolder, shortcut: 'Ctrl O', onSelected: onOpen),
    ]),
    ('Render', <BuiMenuItem>[
      BuiMenuItem(label: 'Render Image', icon: BuiIcons.renderStill, shortcut: 'F12', onSelected: onRender),
    ]),
  ],
);
```
{{< /flutter-preview >}}

### Menu Bar with Trailing Widgets

Add a right-aligned Scene dropdown using `trailing`.

{{< flutter-preview route="/menus/bui-menu-bar/trailing-controls" height="220px" title="BuiMenuBar — Menu Bar with Trailing Widgets" mode="click" >}}
```dart
BuiMenuBar(
  menus: <(String, List<BuiMenuItem>)>[('Workspace', workspaceItems)],
  trailing: <Widget>[
    SizedBox(
      width: 150,
      child: BuiDropdown(items: const <String>['Scene', 'Compositing'], value: scene, onChanged: onScene),
    ),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `menus` | `List<(String label, List<BuiMenuItem> items)>` | **required** | Ordered top-level menu labels paired with their `BuiMenuItem` lists. |
| `trailing` | `List<Widget>` | `const <Widget>[]` | Widgets placed on the right end of the menu bar. |
