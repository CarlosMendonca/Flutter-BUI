---
title: BuiMenuButton
weight: 3
description: "BuiMenuButton anchors a floating BuiMenu to a Blender theme.menu or theme.pulldown trigger button with viewport clamping and keyboard support."
---

`BuiMenuButton` anchors a floating `BuiMenu` directly below (or above when near the bottom viewport edge) a `theme.menu` or `theme.pulldown` button, supporting both standard click-open and fast single-gesture press-drag-release selection.

## Blender Interaction Parity

- Set `pulldown: true` and `showChevron: false` for Blender header-bar menus (`View`, `Select`, `Add`).

## Variations

### Anchored Action Menu Button

Press and drag straight into the `Add Modifier` list or click to open.

{{< flutter-preview route="/menus/bui-menu-button/standard" height="240px" title="BuiMenuButton — Anchored Action Menu Button" mode="auto" >}}
```dart
BuiMenuButton(
  text: 'Add Modifier',
  icon: BuiIcons.modifier,
  menuTitle: 'Generate',
  items: <BuiMenuItem>[
    BuiMenuItem(label: 'Subdivision Surface', icon: BuiIcons.modifier, onSelected: onSubdiv),
    BuiMenuItem(label: 'Bevel', icon: BuiIcons.modifier, onSelected: onBevel),
  ],
);
```
{{< /flutter-preview >}}

### Pulldown Header Style

Use `pulldown: true` and `showChevron: false` inside `BuiAreaHeader`.

{{< flutter-preview route="/menus/bui-menu-button/pulldown-header" height="220px" title="BuiMenuButton — Pulldown Header Style" mode="click" >}}
```dart
BuiMenuButton(
  text: 'View',
  pulldown: true,
  showChevron: false,
  items: <BuiMenuItem>[
    BuiMenuItem(label: 'Frame Selected', shortcut: 'Numpad .', onSelected: onFrame),
    BuiMenuItem(label: 'Frame All', shortcut: 'Home', onSelected: onFrameAll),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `text` | `String` | `''` | Label displayed on the trigger button. |
| `items` | `List<BuiMenuItem>` | **required** | Items shown in the anchored `BuiMenu`. |
| `icon` | `Object?` | `null` | Optional leading icon on the button. |
| `emboss` | `bool` | `true` | Draws button chrome when `true`. |
| `enabled` | `bool` | `true` | Disables menu opening when `false`. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
| `menuTitle` | `String?` | `null` | Optional heading shown at the top of the opened menu. |
| `showChevron` | `bool` | `true` | Shows the small downward menu chevron when `true`. |
| `pulldown` | `bool` | `false` | Uses `theme.pulldown` header styling instead of `theme.menu`. |
