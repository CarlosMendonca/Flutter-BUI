---
title: BuiArea
weight: 14
description: "BuiArea ports Blender's ScrArea (Area in BUI)."
---

`BuiArea` ports Blender's `ScrArea` (`Area` in BUI). It combines a `BuiAreaHeader`, the leading Editor Type icon-dropdown button (opening the full 4-column **General / Animation / Scripting / Data** popover with all 23 `BuiEditorType` entries), custom `headerWidgets`, and per-editor `editorBuilders`.

## Blender Interaction Parity

- Supports all 23 official Blender `BuiEditorType` editors grouped into 4 categories.
- Works in controlled (`editor` + `onEditorChanged`) or uncontrolled (`defaultEditor`) mode.

## Variations

### 23-Editor Blender Type Switcher

Click the top-left editor icon to open the 4-column Blender Editor Type menu and switch editors live.

{{< flutter-preview route="/layout/bui-area/editor-switcher" height="260px" title="BuiArea — 23-Editor Blender Type Switcher" mode="auto" >}}
```dart
BuiArea(
  editor: editor,
  onEditorChanged: (BuiEditorType next) => setState(() => editor = next),
  headerWidgets: <Widget>[
    BuiLabel(text: editor.label, bold: true),
    const BuiSpacer(),
    BuiLabel(text: editor.category.label, dim: true),
  ],
  editorBuilders: <BuiEditorType, WidgetBuilder>{
    BuiEditorType.view3d: (BuildContext _) => const ViewportCanvas(),
    BuiEditorType.shaderEditor: (BuildContext _) => const ShaderCanvas(),
  },
);
```
{{< /flutter-preview >}}

### Area with Custom Header Controls

Use uncontrolled `defaultEditor` with pinned header toggles and a fallback `body`.

{{< flutter-preview route="/layout/bui-area/custom-header" height="250px" title="BuiArea — Area with Custom Header Controls" mode="click" >}}
```dart
BuiArea(
  defaultEditor: BuiEditorType.properties,
  headerWidgets: <Widget>[
    const BuiLabel(text: 'Properties', bold: true),
    const BuiSpacer(),
    BuiToggle(label: 'Pin', icon: BuiIcons.unpinned, iconOn: BuiIcons.pinned, value: pinned, onChanged: onPin),
  ],
  body: const PropertiesPanel(),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `editor` | `BuiEditorType` | `BuiEditorType.view3d` | Active editor type (controlled when `onEditorChanged` is set). |
| `defaultEditor` | `BuiEditorType?` | `null` | Initial editor type when uncontrolled. |
| `onEditorChanged` | `ValueChanged<BuiEditorType>?` | `null` | Called when the user selects another `BuiEditorType`. |
| `headerWidgets` | `List<Widget>` | `const <Widget>[]` | Additional widgets placed after the Editor Type switcher in the header. |
| `body` | `Widget?` | `null` | Fallback body when `editorBuilders` has no entry for the active editor. |
| `editorBuilders` | `Map<BuiEditorType, WidgetBuilder>?` | `null` | Optional map building custom content per `BuiEditorType`. |
| `headerBackgroundColor` | `Color?` | `null` | Optional override for the header bar color. |
| `enabled` | `bool` | `true` | Disables the area header switcher and body when `false`. |
