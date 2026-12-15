---
title: BuiSearchField
weight: 2
description: "BuiSearchField is a specialized BuiTextField pre-configured with a search icon, clear button, live filtering, and optional recent-search history."
---

`BuiSearchField` is a specialized `BuiTextField` pre-configured with `BuiIcons.viewzoom`, `clearable: true`, and `live: true` by default—designed to pair directly with `BuiStringSearch` or `BuiDataTable.filterQuery`.

## Blender Interaction Parity

- Matches Blender's Outliner, Properties, and Asset Browser filter boxes.
- Set `live: false` with `onSubmitted` for explicit search submission workflows.

## Variations

### Live Fuzzy Filter

Pair `BuiSearchField` with `BuiStringSearch` to fuzzy-filter Blender modifiers on every keystroke.

{{< flutter-preview route="/text/bui-search-field/live-filter" height="280px" title="BuiSearchField — Live Fuzzy Filter" mode="auto" >}}
```dart
BuiSearchField(
  value: query,
  placeholder: 'Filter modifiers…',
  onChanged: (String v) => setState(() => query = v),
);
```
{{< /flutter-preview >}}

### Submit-Triggered Search

Set `live: false` and handle `onSubmitted` to defer heavy queries until `Enter`.

{{< flutter-preview route="/text/bui-search-field/submit-only" height="190px" title="BuiSearchField — Submit-Triggered Search" mode="click" >}}
```dart
BuiSearchField(
  value: value,
  live: false,
  placeholder: 'Search datablocks & press Enter…',
  onChanged: (String v) => setState(() => value = v),
  onSubmitted: (String v) => runSearch(v),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `value` | `String` | `''` | Current search query string. |
| `placeholder` | `String` | `'Search'` | Placeholder text shown when empty. |
| `live` | `bool` | `true` | Fires `onChanged` on every keystroke when `true`. |
| `enabled` | `bool` | `true` | Disables input when `false`. |
| `onChanged` | `ValueChanged<String>?` | `null` | Called whenever the query updates. |
| `onSubmitted` | `ValueChanged<String>?` | `null` | Called when the user presses `Enter`. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
