---
title: BuiIdSelector
weight: 1
description: "BuiIdSelector ports Blender's template_ID bar (IDSelector in templates.py)."
---

`BuiIdSelector` ports Blender's `template_ID` bar (`IDSelector` in `templates.py`). When unlinked (`value == null` or empty), it renders `[Browse Dropdown | + New]`; when linked, it switches seamlessly to the stitched bar `[Browse | Rename Field | UserCount? | FakeUser Shield | Duplicate | Unlink]`.

## Blender Interaction Parity

- Provides `BuiIdSelector.nextDuplicateName(current, existing)` implementing Blender's exact `.001` / `.002` unique suffix auto-increment.
- Shows the multi-user reference count segment automatically whenever `userCount > 1`.

## Variations

### Linked Material Datablock Bar

Browse existing materials, rename inline, toggle Fake User, duplicate with `.001` auto-numbering, or unlink.

{{< flutter-preview route="/templates/bui-id-selector/linked-datablock" height="220px" title="BuiIdSelector — Linked Material Datablock Bar" mode="auto" >}}
```dart
BuiIdSelector(
  items: materials,
  value: active,
  icon: BuiIcons.materialData,
  fakeUser: fakeUser,
  userCount: 3,
  onChanged: (String? next) => setState(() => active = next),
  onFakeUserChanged: (bool f) => setState(() => fakeUser = f),
  onDuplicate: (String copyName) => addMaterial(copyName),
  onUnlink: () => setState(() => active = null),
);
```
{{< /flutter-preview >}}

### Unlinked State (+ New)

When `value` is `null`, the bar compacts into `[Icon Browse | + New World]`.

{{< flutter-preview route="/templates/bui-id-selector/unlinked-new" height="210px" title="BuiIdSelector — Unlinked State (+ New)" mode="click" >}}
```dart
BuiIdSelector(
  items: worlds,
  value: activeWorld, // null initially
  icon: BuiIcons.world,
  newLabel: 'New World',
  onChanged: (String? next) => setState(() => activeWorld = next),
  onNew: () => createWorld(),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `items` | `List<String>` | `const <String>[]` | Available datablock names listed in the browse dropdown. |
| `value` | `String?` | `null` | Currently linked datablock name, or `null`/empty when unlinked. |
| `icon` | `Object?` | `null` | Datablock type icon (`BuiIcons.materialData`, `BuiIcons.world`, etc.). |
| `fakeUser` | `bool` | `false` | Highlights the Fake User shield toggle when `true`. |
| `userCount` | `int` | `1` | Displays the multi-user count segment when `> 1`. |
| `onChanged` | `ValueChanged<String?>?` | `null` | Called when selecting, renaming, duplicating, or unlinking. |
| `onNew` | `VoidCallback?` | `null` | Called when `+ New` is clicked while unlinked. |
| `onDuplicate` | `ValueChanged<String>?` | `null` | Called with the auto-incremented unique name when duplicating. |
| `onUnlink` | `VoidCallback?` | `null` | Called when the trailing `X` unlink button is pressed. |
| `onFakeUserChanged` | `ValueChanged<bool>?` | `null` | Called when the Fake User shield is toggled. |
| `enabled` | `bool` | `true` | Disables all bar actions when `false`. |
| `newLabel` | `String` | `'New'` | Button text shown in the unlinked state. |
