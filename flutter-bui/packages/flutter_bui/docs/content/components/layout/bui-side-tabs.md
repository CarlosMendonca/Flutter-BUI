---
title: BuiSideTabs
weight: 9
description: "BuiSideTabs ports Blender's PROPERTIES_PT_navigation_bar (bk_cls_sidetabs)."
---

`BuiSideTabs` ports Blender's `PROPERTIES_PT_navigation_bar` (`bk_cls_sidetabs`). The active icon pill rounds its left corners and extends flush into the right-hand region background, while `null` entries insert Blender's compact section gaps.

## Blender Interaction Parity

- Insert `null` inside `tabs` to group related editor icons (e.g. Render/World vs Object/Mesh).
- Hover over the vertical rail and scroll with `Ctrl+Wheel` to skip `null` gaps and cycle pages.

## Variations

### Properties Vertical Icon Rail

Classic Blender Properties Editor icon navigation paired with region panels.

{{< flutter-preview route="/layout/bui-side-tabs/properties-rail" height="240px" title="BuiSideTabs — Properties Vertical Icon Rail" mode="auto" >}}
```dart
BuiSideTabs(
  current: current,
  onChanged: (int idx) => setState(() => current = idx),
  tabs: const <BuiSideTab?>[
    BuiSideTab(icon: BuiIcons.sceneData, tooltip: 'Scene', content: ScenePanel()),
    BuiSideTab(icon: BuiIcons.modifier, tooltip: 'Modifiers', content: ModifierPanel()),
    BuiSideTab(icon: BuiIcons.materialData, tooltip: 'Materials', content: MaterialPanel()),
  ],
);
```
{{< /flutter-preview >}}

### Grouped Tabs with Null Dividers

Pass `null` entries between `BuiSideTab` groups to mirror Blender's scene/object divider spacing.

{{< flutter-preview route="/layout/bui-side-tabs/grouped-sections" height="260px" title="BuiSideTabs — Grouped Tabs with Null Dividers" mode="click" >}}
```dart
BuiSideTabs(
  current: current,
  onChanged: (int idx) => setState(() => current = idx),
  tabs: const <BuiSideTab?>[
    BuiSideTab(icon: BuiIcons.renderStill, tooltip: 'Render', content: RenderView()),
    BuiSideTab(icon: BuiIcons.world, tooltip: 'World', content: WorldView()),
    null,
    BuiSideTab(icon: BuiIcons.objectData, tooltip: 'Object', content: ObjectView()),
    BuiSideTab(icon: BuiIcons.meshCube, tooltip: 'Mesh', content: MeshView()),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `tabs` | `List<BuiSideTab?>` | **required** | List of `BuiSideTab(icon, tooltip, content)` entries; `null` renders a group gap. |
| `current` | `int` | `0` | Index into `tabs` (skipping `null` dividers) of the active page. |
| `onChanged` | `ValueChanged<int>?` | `null` | Called with the next active index when changed. |
| `body` | `Widget?` | `null` | Optional body override replacing `tabs[current]?.content`. |
| `enabled` | `bool` | `true` | Disables tab rail interaction when `false`. |
