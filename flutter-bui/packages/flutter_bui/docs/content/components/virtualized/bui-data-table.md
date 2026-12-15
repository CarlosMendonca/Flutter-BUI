---
title: BuiDataTable
weight: 1
description: "BuiDataTable ports Blender's Geometry Spreadsheet Editor (blenderui-table parity)."
---

`BuiDataTable` ports Blender's Geometry Spreadsheet Editor (`blenderui-table` parity). It renders only visible rows per frame, sorts numeric columns using unboxed `Float64List` + indirect `Int32List` indices, supports draggable column resize dividers, left-pinned columns, range selection, and `Ctrl+C` TSV clipboard copy.

## Blender Interaction Parity

- Click any column header to sort ascending/descending across 1,000,000 rows smoothly.
- Use `cellText` for zero-widget-allocation canvas rendering or `cellBuilder` for custom widgets on visible cells.

## Variations

### 1,000,000-Row Geometry Spreadsheet

Scroll, resize columns, and click numeric column headers to sort one million vertex records smoothly.

{{< flutter-preview route="/virtualized/bui-data-table/million-row-spreadsheet" height="340px" title="BuiDataTable — 1,000,000-Row Geometry Spreadsheet" mode="auto" >}}
```dart
BuiDataTable(
  rowCount: 1000000,
  columns: <BuiTableColumn>[
    BuiTableColumn(title: 'Vertex', width: 110, pinned: true, cellText: (int r) => 'v_$r'),
    BuiTableColumn(
      title: 'Position X',
      width: 100,
      numeric: true,
      cellText: (int r) => posX(r).toStringAsFixed(3),
      numericSortExtractor: posX,
    ),
  ],
  selectedRows: selected,
  onSelectionChanged: (Set<int> next) => setState(() => selected = next),
);
```
{{< /flutter-preview >}}

### Pinned Column & Live Filter

Bind `BuiSearchField` to `BuiDataTable.filterQuery` with a pinned Datablock column.

{{< flutter-preview route="/virtualized/bui-data-table/filterable-pinned" height="340px" title="BuiDataTable — Pinned Column & Live Filter" mode="click" >}}
```dart
BuiDataTable(
  rowCount: 2500,
  columns: columns,
  filterQuery: query,
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `rowCount` | `int` | **required** | Total logical row count (scales cleanly past `1,000,000`). |
| `columns` | `List<BuiTableColumn>` | **required** | Column definitions (`title`, `width`, `pinned`, `numeric`, `cellText`, `cellBuilder`, sort extractors). |
| `rowHeight` | `double` | `22.0` | Fixed logical height per row. |
| `headerHeight` | `double` | `24.0` | Height of the sticky header row. |
| `showRowNumbers` | `bool` | `true` | Displays the frozen left row-index gutter. |
| `selectable` | `bool` | `true` | Enables row & range selection and `Ctrl+C` TSV copy. |
| `selectedRows` | `Set<int>?` | `null` | Controlled set of selected logical row indices. |
| `onSelectionChanged` | `ValueChanged<Set<int>>?` | `null` | Called whenever row selection changes. |
| `onRowActivated` | `ValueChanged<int>?` | `null` | Called on row double-click or `Enter`. |
| `filterQuery` | `String` | `''` | Live case-insensitive substring filter applied across row text. |
| `semanticLabel` | `String?` | `null` | Screen-reader label. |
