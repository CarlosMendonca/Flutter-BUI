---
title: BuiTabs
weight: 8
description: "BuiTabs ports bk_cls_tabs (kit_widgets.c)."
---

`BuiTabs` ports `bk_cls_tabs` (`kit_widgets.c`). The active tab uses `theme.tab.innerSelected == theme.regionBg` with rounded top corners and square bottom corners so it merges seamlessly into the active content surface.

## Blender Interaction Parity

- Supports `Ctrl+Wheel` tab cycling while hovering over the tab strip.
- Supports `ArrowLeft` / `ArrowRight` keyboard navigation in accessible focus mode.

## Variations

### Horizontal Top Tabs

Switch between Layout, Shading, and Rendering panes with per-tab `content`.

{{< flutter-preview route="/layout/bui-tabs/basic" height="220px" title="BuiTabs — Horizontal Top Tabs" mode="auto" >}}
```dart
BuiTabs(
  current: index,
  onChanged: (int i) => setState(() => index = i),
  tabs: const <BuiTab>[
    BuiTab(label: 'Layout', content: LayoutPane()),
    BuiTab(label: 'Shading', content: ShadingPane()),
    BuiTab(label: 'Rendering', content: RenderingPane()),
  ],
);
```
{{< /flutter-preview >}}

### Icon-Annotated Workspace Tabs

Add leading `BuiIcons` to each `BuiTab` for instant visual scanning.

{{< flutter-preview route="/layout/bui-tabs/icon-tabs" height="220px" title="BuiTabs — Icon-Annotated Workspace Tabs" mode="click" >}}
```dart
BuiTabs(
  current: index,
  onChanged: (int i) => setState(() => index = i),
  tabs: const <BuiTab>[
    BuiTab(label: 'Scene', icon: BuiIcons.sceneData, content: ScenePane()),
    BuiTab(label: 'Material', icon: BuiIcons.materialData, content: MaterialPane()),
    BuiTab(label: 'World', icon: BuiIcons.world, content: WorldPane()),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `tabs` | `List<BuiTab>` | **required** | Ordered list of `BuiTab(label, icon, content, tooltip)` entries. |
| `current` | `int` | `0` | Zero-based index of the active tab. |
| `onChanged` | `ValueChanged<int>?` | `null` | Called when the user clicks or cycles to another tab. |
| `body` | `Widget?` | `null` | Optional custom content widget overriding `tabs[current].content`. |
| `enabled` | `bool` | `true` | Disables tab interaction when `false`. |
