---
title: Architecture
weight: 2
description: "Understand how flutter_bui_panels separates immutable BuiLayoutDocument trees, BuiPanelWorkspaceController state, and Flutter widgets."
---

`flutter_bui_panels` separates pure, immutable layout data from reactive workspace state and Flutter widget rendering. This keeps drag-and-drop, spatial navigation, layout sanitization, and JSON persistence deterministic and 100% unit-testable.

## Four Layered Subsystems

| Layer | Key Types | Responsibility |
| :--- | :--- | :--- |
| **Layout Model** | `BuiLayoutDocument`, `BuiLayoutNode`, `BuiLayoutBuilder`, `BuiLayoutPersistence` | Immutable fractal split trees, stage/panel nodes, normalized geometry (`[0, 1] x [0, 1]`), minimum-aware boundary resize graphs, sanitization, and schema-v1 JSON serialization. |
| **Navigation & Keymap** | `BuiPanelNavigationEngine`, `BuiRectSpring`, `BuiPanelsKeymap`, `BuiGestureKeys` | Critically damped camera spring (`stiffness: 210`, `damping: 29`), world-to-screen mapping, overview/maximize framing, history stack, 2D directional focus, and cross-platform command shortcuts. |
| **Workspace Controller** | `BuiPanelWorkspaceController`, `BuiPanelViewType`, `BuiPanelViewHandle`, `BuiWorkspaceEvent` | `ChangeNotifier` state machine coordinating view registration, placement rules (`BuiViewRules`), close guards, undo stack (up to 20 closed tabs), panel context menus, and debounced persistence. |
| **Workspace UI** | `BuiPanelWorkspace`, `BuiDeclarativePanelWorkspace`, `BuiPanelFrame`, `BuiPanelTabBar`, overlays | Interactive Flutter widgets rendering split dividers, drag-and-drop drop previews, 8-way floating resize handles, cascading context menus, hidden restore tray, undo toast, and shortcut cheat-sheets. |

## Fractal Split Trees

Docked panels live inside a recursive tree rooted at `BuiLayoutDocument.root`. Every node is a sealed subtype of `BuiLayoutNode`:

1. **`BuiSplitNode`**: Divides its bounding rectangle along `BuiSplitAxis.x` (horizontal row) or `BuiSplitAxis.y` (vertical column) according to proportional `weights`. Same-axis nested splits flatten automatically during normalization.
2. **`BuiPanelNode`**: A tabbed leaf holding an ordered list of view IDs (`views`) and the active tab ID (`selected`). Every view ID resolves into `BuiLayoutDocument.views` (`Map<String, BuiViewInstance>`).
3. **`BuiStageNode`**: An optional persistent central document area (at most one per document, never nested). Unlike regular splits—which collapse when their last panel closes—an empty `BuiStageNode` stays anchored in the tree and renders `BuiPanelWorkspace.stageEmpty`.

```text
BuiLayoutDocument (schema: 1)
├── root: BuiSplitNode(axis: x, weights: [0.22, 0.56, 0.22])
│   ├── BuiPanelNode(id: "left", views: ["files", "outline"])
│   ├── BuiStageNode(id: "stage")
│   │   └── BuiPanelNode(id: "docs", views: ["main.dart", "theme.dart"])
│   └── BuiPanelNode(id: "right", views: ["inspector"])
├── floating: [BuiFloatingPanel(layer: overlay, z: 1, rect: 0.62, 0.14, 0.32, 0.42)]
├── hidden: [BuiHiddenPanel(restore: BuiRestoreDocked(...))]
├── views: { "files": BuiViewInstance(type: "files"), ... }
└── navigation: BuiNavigationState(frame: [...], framings: [...])
```

## Central Stage & Placement Rules

Every registered `BuiPanelViewType` declares `BuiViewRules`, which govern how users and controller calls may place or split its views:

- **`BuiPanelAllow(stage, dock, float, split)`**: Restricts whether a view can live in the central stage, side docks, floating layers, or split beside another panel. Drag-and-drop hit testing enforces these rules live before showing a drop preview.
- **`BuiPanelPlacement`**: Default destination when opening a view (`stage`, `side`, `tab`, `float`, `floatAt`, `beside`, or `into`).
- **`singleton` & `BuiViewReuse`**: Prevents duplicate instances (`auto`, `type`, `params`, or `none`) and automatically reveals/restores hidden or background tabs.

## Floating Panels (`overlay` vs. `stage`)

Floating windows (`BuiFloatingPanel`) store normalized `[0, 1]` rectangles (`BuiPanelRect`), z-index stacking order (`z`), and a `BuiFloatingLayer`:

- **`BuiFloatingLayer.overlay`**: Positioned relative to the full workspace viewport and rendered above docked panels, unaffected by camera pan/zoom.
- **`BuiFloatingLayer.stage`**: Positioned relative to the `BuiStageNode` bounds in world space, transforming alongside the spatial camera.

Every floating panel supports 8-way edge/corner resizing (`BuiFloatingResizeHandles`), drag-to-reposition, z-raising on pointer down, and re-docking by dragging onto any docked panel's outer `14%` edge band or tab bar.

## Hidden Panels & Undo Stack

- **Hiding (`hidePanel`)**: Moves a panel (or a single detached tab) into `BuiLayoutDocument.hidden` alongside a typed `BuiRestoreTarget` (`BuiRestoreDocked`, `BuiRestoreTab`, or `BuiRestoreFloating`). `BuiHiddenPanelsTray` lists hidden panels for one-click restoration.
- **Closing (`closeView`)**: Checks `rules.isClosable` and all registered `BuiPanelCloseGuard` callbacks unless `force: true`. Closed tabs push onto a 20-entry undo stack; the most recent close preserves an exact document snapshot so `undoClose()` (`Mod+Shift+T`) restores the split tree verbatim.

## Persistence & Schema-v1 JSON

`BuiLayoutDocument.toJson()` / `fromJson()` serialize the entire layout tree, floating panels, hidden panels, view params, and saved camera framings using schema version `1`.

- **`BuiMemoryLayoutPersistence`**: Zero-I/O in-memory adapter ideal for tests, web playgrounds, and ephemeral workspaces.
- **`BuiFileLayoutPersistence`**: Native file-system adapter on desktop/mobile IO platforms (with a safe stub on Web).
- **Debounced auto-save**: Configure `persistence`, `persistVersion`, and `persistDebounce` (default `120ms`) on `BuiWorkspaceOptions`; the controller automatically persists changes and rejects mismatched schema/version payloads cleanly on load.
