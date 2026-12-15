---
title: BuiTreeView
weight: 2
description: "BuiTreeView ports Blender's Outliner (bk_cls_tree in kit_views.c)."
---

`BuiTreeView` ports Blender's Outliner (`bk_cls_tree` in `kit_views.c`). It features alternating `theme.fileRowAlternate` zebra stripes, vertical hierarchy guide lines, `Shift+Click` recursive expand/collapse, Outliner category-tinted icons, right-hand restriction columns (`hide`, `select`, `render`) supporting vertical drag-sweeps, `F2` rename, `H` hide shortcut, and host-extensible `rowIconBuilder` / `disclosureBuilder` hooks.

## Blender Interaction Parity

- Customize `rowHeight` and `indent` metrics cleanly—layout, hit-testing, hierarchy lines, and sweep columns all stay synchronized.
- Accepts either `roots` or `items` alias and `onColumnToggle` or `onToggle` alias.

## Variations

### Blender Scene Outliner

Expand/collapse collections (`Shift+Click` for recursive), rename with `F2`, and drag vertically down the eye/arrow/camera columns to sweep-toggle.

{{< flutter-preview route="/views/bui-tree-view/scene-outliner" height="290px" title="BuiTreeView — Blender Scene Outliner" mode="auto" >}}
```dart
BuiTreeView(
  roots: roots,
  selectedId: selectedId,
  rows: 7.5,
  onSelected: (BuiTreeItem item) => setState(() => selectedId = item.id),
  onExpandedChanged: (BuiTreeItem item, bool expanded, bool recursive) => toggleExpand(item, expanded),
  onColumnToggle: (BuiTreeItem item, String key, bool val) => toggleFlag(item, key, val),
  onRename: (BuiTreeItem item, String next) => renameItem(item, next),
);
```
{{< /flutter-preview >}}

### Custom Row Height, Indent & Badges

Omit restriction `columns`, disable zebra stripes, and tune `rowHeight` / `indent` for project explorers.

{{< flutter-preview route="/views/bui-tree-view/custom-metrics-and-icons" height="230px" title="BuiTreeView — Custom Row Height, Indent & Badges" mode="click" >}}
```dart
BuiTreeView(
  roots: projectTree,
  selectedId: selected,
  columns: const <BuiTreeColumn>[],
  rows: 5.5,
  rowHeight: 24.0,
  indent: 18.0,
  showZebraStripes: false,
  onSelected: (BuiTreeItem item) => setState(() => selected = item.id),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `roots / items` | `List<BuiTreeItem>?` | `const <BuiTreeItem>[]` | Top-level hierarchical tree items (`items` is an accepted alias for `roots`). |
| `selectedId` | `String?` | `null` | ID of the active tree item. |
| `onSelected` | `ValueChanged<BuiTreeItem>?` | `null` | Called when an item is selected. |
| `onExpandedChanged` | `void Function(BuiTreeItem, bool expanded, bool recursive)?` | `null` | Called when a parent disclosure chevron is toggled (`recursive` is `true` on `Shift+Click`). |
| `onColumnToggle / onToggle` | `void Function(BuiTreeItem, String columnKey, bool value)?` | `null` | Called when a restriction column toggle is clicked or drag-swept. |
| `onRename` | `void Function(BuiTreeItem, String newLabel)?` | `null` | Enables double-click / `F2` inline rename. |
| `columns` | `List<BuiTreeColumn>` | `[hide, select, render]` | Right-aligned restriction toggle columns. |
| `rows` | `double` | `8.0` | Visible viewport height in row units. |
| `rowHeight` | `double?` | `null` (`metrics.unitDouble`) | Optional custom row height in logical pixels. |
| `indent` | `double?` | `null` (`metrics.subPanelIndent`) | Optional per-depth horizontal indent step. |
| `rowIconBuilder` | `BuiTreeRowIconBuilder?` | `null` | Optional custom builder replacing each row's leading icon. |
| `disclosureBuilder` | `BuiTreeRowIconBuilder?` | `null` | Optional custom builder replacing parent disclosure chevrons. |
| `enabled` | `bool` | `true` | Disables interaction when `false`. |
| `showZebraStripes` | `bool` | `true` | Alternates `theme.fileRowAlternate` row shading. |
| `showHierarchyLines` | `bool` | `true` | Draws vertical hierarchy guide lines beneath expanded parents. |
| `semanticLabel` | `String?` | `null` | Screen-reader region label. |
