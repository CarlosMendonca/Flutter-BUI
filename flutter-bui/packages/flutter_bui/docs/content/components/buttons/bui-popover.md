---
title: BuiPopover
weight: 3
description: "BuiPopover renders a theme.menu / theme.pulldown button that opens a floating theme.menuBack panel built lazily by childBuilder."
---

`BuiPopover` renders a `theme.menu` / `theme.pulldown` button that opens a floating `theme.menuBack` panel built lazily by `childBuilder`. Because it integrates with `BuiScope`'s LIFO popup stack, controls inside the popover can safely open nested dropdowns, menus, or color pickers.

## Blender Interaction Parity

- Automatically clamps inside Flutter's root `Overlay` bounds and dismisses cleanly on outside click or `Escape`.
- Set `emboss: false` for Blender 3D Viewport header popovers (Shading, Overlays, Gizmos).

## Variations

### Interactive Popover Panel

Click to open a floating shading settings panel with live sliders and checkboxes.

{{< flutter-preview route="/buttons/bui-popover/shading-settings" height="260px" title="BuiPopover — Interactive Popover Panel" mode="auto" >}}
```dart
BuiPopover(
  text: 'Viewport Shading',
  icon: BuiIcons.shadingSolid,
  width: 240,
  childBuilder: (BuildContext context) => BuiColumn(
    heading: 'Shading Options',
    children: <Widget>[
      BuiNumberSlider(label: 'Cavity Ridge', value: cavity, onChanged: onCavity),
      BuiCheckbox(label: 'Backface Culling', value: backface, onChanged: onBackface),
    ],
  ),
);
```
{{< /flutter-preview >}}

### Flat Area-Header Popover

Embed `BuiPopover(emboss: false)` inside a `BuiAreaHeader` for Blender-style viewport overlay popovers.

{{< flutter-preview route="/buttons/bui-popover/flat-header-popover" height="230px" title="BuiPopover — Flat Area-Header Popover" mode="click" >}}
```dart
BuiAreaHeader(
  children: <Widget>[
    const BuiLabel(text: '3D Viewport', icon: BuiIcons.view3d),
    const BuiSpacer(),
    BuiPopover(
      text: 'Overlays',
      icon: BuiIcons.overlay,
      emboss: false,
      width: 210,
      childBuilder: (BuildContext context) => const OverlayControls(),
    ),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `text` | `String` | `''` | Label text on the popover trigger button. |
| `icon` | `Object?` | `null` | Optional leading icon on the trigger button. |
| `width` | `double?` | `null` | Optional explicit logical width for the floating popover panel. |
| `childBuilder` | `WidgetBuilder` | **required** | Builder creating the interactive widget subtree inside the popover. |
| `emboss` | `bool` | `true` | Draws button chrome when `true`; flat header trigger when `false`. |
| `enabled` | `bool` | `true` | Disables opening when `false`. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
