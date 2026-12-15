---
title: Views, Badges & Menus
weight: 2
description: "Register BuiPanelViewType definitions, customize tab titles, icons, and badges via BuiPanelViewHandle, and build panel context menus."
---

Every panel tab is backed by a registered `BuiPanelViewType` and receives a live `BuiPanelViewHandle` inside its `builder`. Together with `BuiViewRules`, `BuiPanelBadge`, `BuiPanelAccessoryBuilder`, and `BuiPanelMenuEntry`, views can dynamically update their tab chrome, constrain allowed dock regions, and extend context menus.

## Dynamic Titles, Icons, Badges & Params

Use `BuiPanelViewHandle` inside a view's `builder` (or `controller.setTitle`, `setIcon`, `setBadge`, `setParams`) to update tab chrome live without recreating the widget tree.

{{< flutter-preview route="/views-badges/dynamic-metadata" height="360px" title="Dynamic Titles, Icons & Badges" mode="auto" >}}
```dart
BuiPanelViewType(
  type: 'diagnostics',
  title: 'Problems',
  icon: BuiIcons.error,
  builder: (context, handle) => Column(
    children: <Widget>[
      BuiButton(
        text: 'Set Dot Badge',
        onPressed: () => handle.setBadge(const BuiPanelBadge.dot()),
      ),
      BuiButton(
        text: 'Set Count Badge',
        onPressed: () => handle.setBadge(const BuiPanelBadge.text('7')),
      ),
      BuiButton(
        text: 'Clear Badge',
        onPressed: () => handle.setBadge(null),
      ),
    ],
  ),
)
```
{{< /flutter-preview >}}

## View Rules, Tab-Bar Accessories & Custom Menus

Declare `BuiViewRules` (`allow`, `singleton`, `closable`, `tabbar`, `minSize`, `scaling`, `gestures`), add trailing buttons via `accessoryBuilder`, and inject per-view menu items with `menuBuilder` or rewrite all panel menus using `panelMenuCustomizer`.

{{< flutter-preview route="/views-badges/rules-and-menus" height="380px" title="View Rules, Accessories & Custom Menus" mode="click" >}}
```dart
BuiPanelViewType(
  type: 'inspector',
  title: 'Inspector',
  icon: BuiIcons.properties,
  rules: const BuiViewRules(
    singleton: true,
    closable: false,
    allow: BuiPanelAllow(stage: false, dock: true, float: true, split: true),
  ),
  accessoryBuilder: (context, handle) => BuiButton(
    text: 'Sync',
    onPressed: () => handle.setBadge(const BuiPanelBadge.dot()),
  ),
  menuBuilder: (info) => <BuiPanelMenuEntry>[
    BuiPanelMenuItem(
      id: 'reset-inspector',
      label: 'Reset ${info.title}',
      onSelected: () {},
    ),
  ],
  builder: (context, handle) => InspectorBody(handle: handle),
)
```
{{< /flutter-preview >}}

## API Parameters

### `BuiPanelViewType`

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `type` | `String` | *(required)* | Unique type identifier persisted in `BuiViewInstance.type`. |
| `title` | `String` | *(required)* | Default tab title when neither instance `title` nor `titleBuilder` is provided. |
| `builder` | `BuiPanelViewBuilder` | *(required)* | Widget builder `(BuildContext context, BuiPanelViewHandle handle)`. |
| `titleBuilder` | `String Function(Object? params)?` | `null` | Optional dynamic title resolver based on serialized view `params`. |
| `icon` | `BuiIconData?` | `null` | Default Blender icon rendered in tabs, compact tiles, and hidden chips. |
| `rules` | `BuiViewRules` | `const BuiViewRules()` | Placement, singleton, closability, tab bar, scaling, and gesture rules. |
| `accessoryBuilder` | `BuiPanelAccessoryBuilder?` | `null` | Optional trailing widget rendered on the right side of `BuiPanelTabBar`. |
| `menuBuilder` | `BuiPanelViewMenuBuilder?` | `null` | Optional callback prepending view-specific `BuiPanelMenuEntry` items to the panel menu. |

### `BuiViewRules` & `BuiPanelAllow`

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `placement` | `BuiPanelPlacement?` | `null` | Default placement used by `openView` when not overridden in `BuiOpenViewOptions`. |
| `allow` | `BuiPanelAllow` | `const BuiPanelAllow()` | Region permissions: `stage` (`true`), `dock` (`true`), `float` (`true`), `split` (`true`). |
| `singleton` | `bool` | `false` | When `true`, `BuiViewReuse.auto` reuses and focuses the existing view instead of opening a duplicate. |
| `closable` | `bool?` | `null` (`isClosable == true`) | Set to `false` to hide the tab close button and block non-forced closes. |
| `tabbar` | `BuiTabbarMode` | `BuiTabbarMode.always` | Single-tab strip presentation (`always`, `auto`, `never`, `overlay`). |
| `minSize` | `(double, double)?` | `null` | Minimum logical body size before `BuiPanelFrame` scales content down. |
| `scaling` | `BuiPanelScaling` | `BuiPanelScaling.interactive` | Content scaling behavior below `minSize` (`interactive`, `inert`, `off`). |
| `gestures` | `BuiGestureOwner` | `BuiGestureOwner.content` | Gesture ownership hint (`content`, `workspace`, `exclusive`). |

### `BuiPanelBadge`

| Constructor | Fields | Description |
| :--- | :--- | :--- |
| `BuiPanelBadge.dot()` | *(none)* | Renders a `7px` accented dot next to the tab title (`BuiPanelDotBadge`). |
| `BuiPanelBadge.text(label)` | `label` (`String`) | Renders a pill badge containing short count or status text (`BuiPanelTextBadge`). |
