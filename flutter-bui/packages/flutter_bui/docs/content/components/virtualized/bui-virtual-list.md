---
title: BuiVirtualList
weight: 2
description: "BuiVirtualList uses a BuiFenwickHeightIndex for O(log N) variable-height offset lookup and O(visibleItems) virtualized rendering up to millions of rows."
---

`BuiVirtualList` is backed by `BuiFenwickHeightIndex` (`blenderui-vlist` parity), achieving `O(log N)` prefix-sum offset lookup and `O(visibleItems)` widget instantiation across 10,000,000+ variable-height rows. Measured heights update dynamically while preserving exact `(anchorIndex, anchorPixelOffset)` stability with zero visual jumping.

## Blender Interaction Parity

- Supports programmatic jumps via `BuiVirtualListController` (`jumpToIndex`, `jumpToBottom`, `jumpTo`).
- Set `stickyBottom: true` for live render logs and console tails.

## Variations

### 10,000,000-Row Fenwick List

Jump instantaneously to row #0, #5,000,000, or the end of a ten-million-item variable-height list.

{{< flutter-preview route="/virtualized/bui-virtual-list/ten-million-rows" height="320px" title="BuiVirtualList — 10,000,000-Row Fenwick List" mode="auto" >}}
```dart
BuiVirtualList(
  controller: controller,
  itemCount: 10000000,
  estimatedItemHeight: 28,
  itemBuilder: (BuildContext context, int index) {
    return BuiLabel(text: 'Row #${index + 1}');
  },
);
```
{{< /flutter-preview >}}

### Sticky-Bottom Render Log Tail

Enable `stickyBottom: true` so appended log entries auto-follow while pinned to the bottom.

{{< flutter-preview route="/virtualized/bui-virtual-list/sticky-log-tail" height="300px" title="BuiVirtualList — Sticky-Bottom Render Log Tail" mode="click" >}}
```dart
BuiVirtualList(
  controller: controller,
  itemCount: lines.length,
  stickyBottom: true,
  estimatedItemHeight: 24,
  itemBuilder: (BuildContext context, int i) => BuiLabel(text: lines[i]),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `itemCount` | `int` | **required** | Total number of virtualized items (supports `10,000,000+`). |
| `itemBuilder` | `IndexedWidgetBuilder` | **required** | Builder called only for currently visible + overscan items. |
| `controller` | `BuiVirtualListController?` | `null` | Controller for `jumpTo`, `jumpToIndex`, `jumpToBottom`, and scroll inspection. |
| `estimatedItemHeight` | `double` | `28.0` | Default height estimate before each item is measured. |
| `itemHeightEstimate` | `double Function(int index)?` | `null` | Optional per-index height estimator for even smoother scrollbar proportions. |
| `overscanPixels` | `double` | `160.0` | Extra off-screen buffer built above and below the viewport. |
| `stickyBottom` | `bool` | `false` | Automatically stays pinned to the end when new items arrive. |
| `padding` | `EdgeInsets` | `EdgeInsets.zero` | Inner viewport padding. |
| `semanticLabel` | `String?` | `null` | Screen-reader label. |
| `onScrollChanged` | `ValueChanged<double>?` | `null` | Called as scroll offset changes. |
| `onAtBottomChanged` | `ValueChanged<bool>?` | `null` | Called when the list enters or leaves the bottom sticky zone. |
