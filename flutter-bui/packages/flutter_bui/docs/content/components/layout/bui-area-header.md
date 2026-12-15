---
title: BuiAreaHeader
weight: 13
description: "BuiAreaHeader ports ED_region_header_layout (bk_cls_areaheader)."
---

`BuiAreaHeader` ports `ED_region_header_layout` (`bk_cls_areaheader`). It renders a `26px * scale` (`metrics.areaHeaderHeight`) horizontal strip styled with `theme.areaHeader`, `4px` item spacing, and seamless support for `BuiSpacer` / `BuiWeighted`.

## Blender Interaction Parity

- Automatically adapts flexible spacers when placed inside either bounded or unbounded horizontal layouts.
- Pairs naturally with flat `BuiIconButton`, `BuiPopover(emboss: false)`, and `BuiMenuButton(pulldown: true)`.

## Variations

### Viewport Editor Header Bar

Combine an editor icon, mode selector, flexible `BuiSpacer`, and shading icon strip.

{{< flutter-preview route="/layout/bui-area-header/viewport-header" height="180px" title="BuiAreaHeader — Viewport Editor Header Bar" mode="auto" >}}
```dart
BuiAreaHeader(
  children: <Widget>[
    const BuiIcon(BuiIcons.view3d),
    SizedBox(
      width: 118,
      child: BuiDropdown(items: const <String>['Object Mode', 'Edit Mode'], value: mode, onChanged: onMode),
    ),
    const BuiSpacer(),
    SizedBox(
      width: 112,
      child: BuiEnumRow(
        items: const <String>['Wire', 'Solid', 'Mat', 'Render'],
        icons: const <Object>[BuiIcons.shadingWire, BuiIcons.shadingSolid, BuiIcons.shadingTexture, BuiIcons.shadingRendered],
        iconOnly: true,
        value: shading,
        onChanged: onShading,
      ),
    ),
  ],
);
```
{{< /flutter-preview >}}

### Custom Background & Flexible Spacer

Tint `backgroundColor` to distinguish specialized render or diagnostic headers.

{{< flutter-preview route="/layout/bui-area-header/custom-tint" height="180px" title="BuiAreaHeader — Custom Background & Flexible Spacer" mode="click" >}}
```dart
BuiAreaHeader(
  backgroundColor: const Color(0xFF2B3A4E),
  children: <Widget>[
    const BuiLabel(text: 'Render Output Preview', icon: BuiIcons.renderStill, bold: true),
    const BuiSpacer(),
    BuiButton(text: 'Save EXR', icon: BuiIcons.fileTick, onPressed: () {}),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `children` | `List<Widget>` | **required** | Controls, menus, separators, and spacers placed in the header. |
| `backgroundColor` | `Color?` | `null` (`theme.areaHeader`) | Optional background color override. |
| `padding` | `EdgeInsetsGeometry?` | `null` | Optional horizontal/vertical padding override. |
