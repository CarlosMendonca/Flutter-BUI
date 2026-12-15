---
title: BuiPanel
weight: 6
description: "BuiPanel ports interface_panel.cc (bk_cls_panel)."
---

`BuiPanel` ports `interface_panel.cc` (`bk_cls_panel`). It supports controlled (`collapsed` + `onToggle`) or uncontrolled (`defaultCollapsed`) state, `0.30s` `sqrt(t)` smooth collapse/expand animation, automatic nested sub-panel styling, drag-sweep toggling across stacked headers, `Ctrl+Click` solo-expand, and drag-grip reordering inside `BuiPanelGroup`.

## Blender Interaction Parity

- Automatically detects nesting inside another `BuiPanel` and applies sub-panel styling (`theme.panelSubBack`, indented, grip hidden).
- Supports interactive `headerWidgets` (such as master enable checkboxes) placed inline in the disclosure header.

## Variations

### Collapsible Region Panel

Click the header to smoothly collapse or expand the shader controls.

{{< flutter-preview route="/layout/bui-panel/collapsible" height="230px" title="BuiPanel — Collapsible Region Panel" mode="auto" >}}
```dart
BuiPanel(
  title: 'Principled BSDF',
  icon: BuiIcons.materialData,
  children: <Widget>[
    BuiNumberSlider(label: 'Metallic', value: metallic, onChanged: onMetallic),
    BuiNumberSlider(label: 'Roughness', value: roughness, onChanged: onRoughness),
  ],
);
```
{{< /flutter-preview >}}

### Header Checkbox & Nested Sub-Panel

Combine inline `headerWidgets` with a nested `BuiPanel(isSubPanel: true)`.

{{< flutter-preview route="/layout/bui-panel/header-widgets-and-subpanel" height="280px" title="BuiPanel — Header Checkbox & Nested Sub-Panel" mode="click" >}}
```dart
BuiPanel(
  title: 'Sampling',
  icon: BuiIcons.sceneData,
  headerWidgets: <Widget>[
    BuiCheckbox(value: denoise, onChanged: onDenoise),
  ],
  children: <Widget>[
    BuiNumberField(label: 'Max Samples', value: samples, isInt: true, onChanged: onSamples),
    BuiPanel(
      title: 'Adaptive Sampling',
      isSubPanel: true,
      children: <Widget>[
        BuiNumberSlider(label: 'Noise Threshold', value: threshold, min: 0.001, max: 0.2, onChanged: onThreshold),
      ],
    ),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `title` | `String` | **required** | Title displayed in the panel header bar. |
| `children` | `List<Widget>` | `const <Widget>[]` | Widgets displayed inside the panel body when expanded. |
| `collapsed` | `bool?` | `null` | Controlled collapsed state (when paired with `onToggle`), or initial state when uncontrolled. |
| `defaultCollapsed` | `bool` | `false` | Initial collapsed state when `collapsed` is omitted. |
| `icon` | `Object?` | `null` | Optional leading `BuiIconData` or Blender icon name. |
| `headerWidgets` | `List<Widget>` | `const <Widget>[]` | Interactive controls placed in the panel header before the title. |
| `category` | `String?` | `null` | Category tab name used when auto-grouping panels inside `BuiSidebar`. |
| `isSubPanel` | `bool` | `false` | Forces sub-panel visual style (also auto-detected when nested inside a `BuiPanel`). |
| `showGrip` | `bool?` | `null` (`!isSubPanel`) | Controls visibility of the right-hand `2×4` drag-reorder grip dots. |
| `onToggle` | `ValueChanged<bool>?` | `null` | Called with the next `collapsed` state when toggled. |
| `enabled` | `bool` | `true` | Disables panel body controls when `false`. |
