---
title: BuiButton
weight: 1
description: "BuiButton ports Blender's theme.tool operator button."
---

`BuiButton` ports Blender's `theme.tool` operator button. It fires `onPressed` on primary pointer release inside bounds, respects `BuiStitchScope` corner masks and emboss suppression, and offers `activeDefault`, `depress`, and flat `emboss: false` variants.

## Blender Interaction Parity

- Supports `Space` / `Enter` activation in accessible focus mode.
- Renders Blender's 3-layer roundbox gradient and subtle 1px bottom emboss highlight.

## Variations

### Standard, Active Default & Flat

Compare `activeDefault: true`, standard, latched `depress: true`, and borderless `emboss: false` operator buttons.

{{< flutter-preview route="/buttons/bui-button/variants" height="220px" title="BuiButton — Standard, Active Default & Flat" mode="auto" >}}
```dart
BuiColumn(
  children: <Widget>[
    BuiButton(text: 'Render Image', icon: BuiIcons.renderStill, activeDefault: true, onPressed: onRender),
    BuiRow(
      children: <Widget>[
        BuiButton(text: 'Standard', icon: BuiIcons.add, onPressed: () {}),
        BuiButton(text: 'Latched', depress: true, onPressed: () {}),
        BuiButton(text: 'Flat', emboss: false, onPressed: () {}),
      ],
    ),
  ],
);
```
{{< /flutter-preview >}}

### Stitched Operator Toolbar

Place `BuiButton` items inside `BuiRow(align: true)` with `depress` tracking the active tool.

{{< flutter-preview route="/buttons/bui-button/stitched-toolbar" height="190px" title="BuiButton — Stitched Operator Toolbar" mode="click" >}}
```dart
BuiRow(
  align: true,
  children: <Widget>[
    BuiButton(text: 'Select', depress: active == 0, onPressed: () => select(0)),
    BuiButton(text: 'Move', depress: active == 1, onPressed: () => select(1)),
    BuiButton(text: 'Rotate', depress: active == 2, onPressed: () => select(2)),
    BuiButton(text: 'Scale', depress: active == 3, onPressed: () => select(3)),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `text` | `String` | `''` | Button label text. |
| `onPressed` | `VoidCallback?` | `null` | Callback invoked on activation (passing `null` disables press behavior). |
| `icon` | `Object?` | `null` | Optional leading `BuiIconData` or Blender icon name. |
| `emboss` | `bool` | `true` | Draws button fill and border when `true`; renders flat until hovered when `false`. |
| `depress` | `bool` | `false` | Paints the button in its latched/active pressed state. |
| `activeDefault` | `bool` | `false` | Highlights the button as the dialog/form primary action. |
| `enabled` | `bool` | `true` | Disables interaction and dims the button when `false`. |
| `tooltip` | `String?` | `null` | Delayed Blender hover tooltip. |
