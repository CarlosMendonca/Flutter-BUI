---
title: BuiDisabledScope
weight: 16
description: "BuiDisabledScope ports Blender's container-level NODE_ENABLED flag (kit_widgets.c)."
---

`BuiDisabledScope` ports Blender's container-level `NODE_ENABLED` flag (`kit_widgets.c`). When `enabled: false`, it applies `IgnorePointer`, `ExcludeFocus`, disabled `Semantics`, and `0.5` alpha dimming exactly once—so nested disabled containers never stack into unreadable `0.25` opacity.

## Blender Interaction Parity

- Used internally by `BuiColumn`, `BuiRow`, `BuiBox`, `BuiPanel`, `BuiSplit`, and `BuiGrid` when `enabled: false`.
- Query active state anywhere via `BuiDisabledScope.isEnabled(context)`.

## Variations

### Subtree Enable / Disable Switch

Gate an entire group of controls behind a single master feature toggle.

{{< flutter-preview route="/layout/bui-disabled-scope/interactive-toggle" height="220px" title="BuiDisabledScope — Subtree Enable / Disable Switch" mode="auto" >}}
```dart
BuiColumn(
  children: <Widget>[
    BuiCheckbox(
      label: 'Enable Motion Blur Controls',
      value: enabled,
      onChanged: (bool v) => setState(() => enabled = v),
    ),
    BuiDisabledScope(
      enabled: enabled,
      child: BuiBox(
        children: <Widget>[
          BuiNumberSlider(label: 'Shutter', value: shutter, onChanged: onShutter),
          BuiButton(text: 'Bake Velocity', onPressed: () {}),
        ],
      ),
    ),
  ],
);
```
{{< /flutter-preview >}}

### No Double-Dimming Nested Scopes

Nesting `BuiDisabledScope(enabled: false)` preserves a clean single `0.5x` visual dim.

{{< flutter-preview route="/layout/bui-disabled-scope/nested-regions" height="200px" title="BuiDisabledScope — No Double-Dimming Nested Scopes" mode="click" >}}
```dart
BuiDisabledScope(
  enabled: false,
  child: BuiBox(
    children: <Widget>[
      const BuiLabel(text: 'Outer Disabled Scope'),
      BuiDisabledScope(
        enabled: false,
        child: BuiButton(text: 'Inner Disabled Button', onPressed: () {}),
      ),
    ],
  ),
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `enabled` | `bool` | **required** | When `false`, disables pointer events, focus, and dims the subtree by `0.5x`. |
| `child` | `Widget` | **required** | Descendant subtree affected by the disabled state. |
