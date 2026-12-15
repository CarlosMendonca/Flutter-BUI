---
title: BuiListView
weight: 1
description: "BuiListView ports Blender's UIList (template_list / bk_cls_list)."
---

`BuiListView` ports Blender's `UIList` (`template_list` / `bk_cls_list`). It renders a recessed `theme.box` list with leading category-tinted icons, trailing metadata badges, View2D proximity scrollbar, double-click/`F2` inline rename, expandable filter + A–Z sort bar, and a centered `2×4` bottom drag handle that dynamically resizes visible `rows`.

## Blender Interaction Parity

- Full keyboard navigation (`Up`, `Down`, `Home`, `End`, `F2` rename, `Enter` commit, `Esc` cancel).
- Disable `filterable`, `sortable`, or `resizable` individually for compact fixed lists.

## Variations

### Filterable, Renameable UIList

Double-click or press `F2` to rename material slots, expand the bottom filter/sort bar, or drag the bottom grip to resize.

{{< flutter-preview route="/views/bui-list-view/material-slots" height="280px" title="BuiListView — Filterable, Renameable UIList" mode="auto" >}}
```dart
BuiListView(
  items: slots,
  selectedIndex: selected,
  icons: List<Object>.filled(slots.length, BuiIcons.materialData),
  trailingLabels: const <String>['3u', '2u', '1u'],
  rows: 5.5,
  onSelected: (int idx) => setState(() => selected = idx),
  onRename: (int idx, String next) => setState(() => slots[idx] = next),
);
```
{{< /flutter-preview >}}

### Compact Vertex Group List

Turn off `filterable`, `sortable`, and `resizable` for sleek embedded lists.

{{< flutter-preview route="/views/bui-list-view/compact-readonly" height="220px" title="BuiListView — Compact Vertex Group List" mode="click" >}}
```dart
BuiListView(
  items: groups,
  selectedIndex: selected,
  rows: 4.5,
  filterable: false,
  sortable: false,
  resizable: false,
  onSelected: (int idx) => setState(() => selected = idx),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `items` | `List<String>` | **required** | Row labels displayed in the list. |
| `selectedIndex` | `int` | `-1` | Zero-based active row index (`-1` for none). |
| `onSelected` | `ValueChanged<int>?` | `null` | Called when the user selects a row. |
| `onRename` | `void Function(int index, String newName)?` | `null` | Enables double-click / `F2` inline rename when provided. |
| `icons` | `List<Object?>?` | `null` | Optional per-row icons. |
| `trailingLabels` | `List<String?>?` | `null` | Optional right-aligned metadata badges per row. |
| `rows` | `double` | `5.0` | Initial visible row height (`rows * metrics.unitDouble`). |
| `filterable` | `bool` | `true` | Shows the expandable fuzzy filter input bar. |
| `sortable` | `bool` | `true` | Shows A–Z and invert-sort buttons inside the filter bar. |
| `resizable` | `bool` | `true` | Shows the bottom `2×4` grip handle for resizing visible rows. |
| `enabled` | `bool` | `true` | Disables interaction when `false`. |
| `semanticLabel` | `String?` | `null` | Screen-reader region label. |
