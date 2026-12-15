---
title: BuiPanelWorkspaceController
weight: 1
description: "Central ChangeNotifier managing layout mutations, view opening/closing, floating and hidden panels, undo history, and camera commands."
---

`BuiPanelWorkspaceController` is the central `ChangeNotifier` driving every `BuiPanelWorkspace`. It owns the sanitized `BuiLayoutDocument`, registered `BuiPanelViewType` map, `BuiPanelNavigationEngine`, focus tracking, close guards, 20-step undo stack, panel context menu builder, and debounced persistence scheduler.

## Opening Views, Placement Strategies & Reuse Policies

Call `controller.openView(type, options: BuiOpenViewOptions(...))` to place views into the central `stage`, a `side` split, the focused `tab` strip, `beside` a specific node, `into` a specific panel, or as a cascading `float` window. Control deduplication via `BuiViewReuse` (`auto`, `none`, `type`, `params`).

{{< flutter-preview route="/controller/open-and-placement" height="380px" title="Opening Views & Placement Strategies" mode="auto" >}}
```dart
controller.openView(
  'editor',
  options: const BuiOpenViewOptions(
    title: 'shader.glsl',
    params: <String, Object?>{'path': 'shaders/shader.glsl'},
    placement: BuiPanelPlacement.stage(),
    reuse: BuiViewReuse.params,
  ),
);
```
{{< /flutter-preview >}}

## Docking, Floating, Hiding, Splitting & Equalizing

Use imperative methods (`floatPanel`, `dockPanel`, `toggleDock`, `hidePanel`, `restorePanel`, `splitView`, `moveViewToPanel`, `equalizeSplit`, and `reset`) to reorganize panels programmatically while enforcing `BuiPanelAllow` placement rules.

{{< flutter-preview route="/controller/dock-float-hide" height="380px" title="Dock, Float, Hide, Split & Equalize" mode="click" >}}
```dart
// Float a docked panel or re-dock a floating one
controller.toggleDock('inspector');

// Split the focused view horizontally beside its current panel
controller.splitView(
  controller.focusedViewId!,
  edge: BuiPanelEdge.right,
  share: 0.4,
);

// Equalize all children of a split node
controller.equalizeSplit('root-split');
```
{{< /flutter-preview >}}

## API Parameters

### Constructor (`BuiPanelWorkspaceController`)

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `types` | `Map<String, BuiPanelViewType>` | `const {}` | Initial registry mapping view type names to builders and rules. |
| `options` | `BuiWorkspaceOptions?` | `BuiWorkspaceOptions()` | Workspace behavior, metrics, keymap, default layout, and persistence configuration. |

### `BuiWorkspaceOptions`

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `floatingLayer` | `BuiFloatingLayer?` | `BuiFloatingLayer.overlay` | Default floating layer (`overlay` or `stage`), or `null` to disable floating panels. |
| `navigationMode` | `BuiNavigationMode` | `BuiNavigationMode.docked` | Spatial navigation mode (`off`, `docked`, or `free`). |
| `reducedMotion` | `bool` | `false` | Disables camera spring animations and jumps directly to framing targets. |
| `keymap` | `BuiPanelsKeymap?` | `BuiPanelsKeymap.defaults()` | Rebindable command shortcut map. |
| `gestureKeys` | `BuiGestureKeys?` | `BuiGestureKeys.defaults()` | Modifier/key chords for free-camera gestures. |
| `panelMenuMode` | `BuiPanelMenuMode` | `BuiPanelMenuMode.standard` | Enables built-in panel context menu entries (`standard`) or disables them (`off`). |
| `panelMenuCustomizer` | `BuiPanelMenuCustomizer?` | `null` | Optional callback rewriting assembled panel context menu entries. |
| `undoToastDuration` | `Duration` | `Duration(seconds: 5)` | Visibility duration of `BuiPanelUndoToast`; set to `Duration.zero` to disable toast auto-show. |
| `defaultLayout` | `BuiLayoutDocument?` | `null` | Baseline layout restored by `controller.reset()`. |
| `initialDocument` | `BuiLayoutDocument?` | `null` | Initial layout mounted on startup (falls back to `defaultLayout` or empty). |
| `persistence` | `BuiLayoutPersistence?` | `null` | Optional persistence adapter (`BuiMemoryLayoutPersistence` or `BuiFileLayoutPersistence`). |
| `persistVersion` | `String?` | `null` | Optional application layout version tag validated during `loadPersisted()`. |
| `persistDebounce` | `Duration` | `Duration(milliseconds: 120)` | Debounce window before auto-saving document mutations. |
| `gap` | `double` | `6.0` | Logical pixel gap between docked split panels. |
| `tabbarHeight` | `double` | `34.0` | Logical pixel height of `BuiPanelTabBar`. |
| `panelMinWidth` | `double` | `80.0` | Minimum panel width honored by split layout and boundary resize drags. |
| `detailSize` | `double` | `48.0` | Minimum pixel detail threshold used by spatial layout calculations. |
| `detailOutlineDepth` | `int` | `2` | Maximum nested outline depth rendered when zoomed far out. |
| `isMac` | `bool` | `false` | Controls `Mod` key resolution (`Cmd` vs `Ctrl`) and shortcut display glyphs. |

### `BuiOpenViewOptions`

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `params` | `Object?` | `null` | Serializable JSON-compatible parameters stored on `BuiViewInstance`. |
| `id` | `String?` | `null` | Explicit view ID; auto-generated via `generatePanelUid(type)` when omitted. |
| `title` | `String?` | `null` | Optional per-instance title overriding `BuiPanelViewType.resolveTitle(params)`. |
| `placement` | `BuiPanelPlacement?` | `null` | Placement override (`stage`, `side`, `tab`, `float`, `floatAt`, `beside`, `into`). |
| `reuse` | `BuiViewReuse` | `BuiViewReuse.auto` | Deduplication policy (`auto` reuses singletons by type; `none`, `type`, `params`). |
| `focus` | `bool` | `true` | Whether to focus and reveal the opened or reused view. |
