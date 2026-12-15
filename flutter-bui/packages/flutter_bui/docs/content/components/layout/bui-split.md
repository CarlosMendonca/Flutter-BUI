---
title: BuiSplit
weight: 3
description: "BuiSplit ports uiLayout::split (bk_cls_split in kit_widgets.c), the signature layout behind Blender's Properties Editor."
---

`BuiSplit` ports `uiLayout::split` (`bk_cls_split` in `kit_widgets.c`), the signature layout behind Blender's Properties Editor. By default it allocates `40%` (`factor: 0.4`) to `left` and `60%` to `right`, separated by `metrics.columnSpace` (`8px`).

## Blender Interaction Parity

- Clamps `factor` safely to `0.05..0.95`.
- Supports `align: true` to remove the center column gap and stitch the left and right controls seamlessly.

## Variations

### 40/60 Property Label Split

Right-aligned property labels paired with dropdown and numeric editors.

{{< flutter-preview route="/layout/bui-split/property-split" height="220px" title="BuiSplit — 40/60 Property Label Split" mode="auto" >}}
```dart
BuiSplit(
  left: const BuiLabel(text: 'Render Engine', align: TextAlign.right),
  right: BuiDropdown(
    items: const <String>['Cycles', 'EEVEE Next', 'Workbench'],
    value: engine,
    onChanged: (int idx) => setState(() => engine = idx),
  ),
);
```
{{< /flutter-preview >}}

### Custom Factor & Aligned Split

Adjust the split ratio dynamically and stitch both halves with `align: true`.

{{< flutter-preview route="/layout/bui-split/aligned-factor" height="220px" title="BuiSplit — Custom Factor & Aligned Split" mode="click" >}}
```dart
BuiSplit(
  factor: 0.35,
  align: true,
  left: BuiButton(text: 'Scale', onPressed: () {}),
  right: BuiNumberField(value: value, onChanged: onValue),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `left` | `Widget` | **required** | Leading widget allocated `factor` of the row width. |
| `right` | `Widget` | **required** | Trailing widget allocated `1 - factor` of the row width. |
| `factor` | `double` | `0.4` | Fraction of `(availableWidth - gap)` assigned to `left` (`0.05..0.95`). |
| `align` | `bool` | `false` | Joins `left` and `right` with `0px` gap and corner stitching. |
| `enabled` | `bool` | `true` | Disables both halves via `BuiDisabledScope` when `false`. |
