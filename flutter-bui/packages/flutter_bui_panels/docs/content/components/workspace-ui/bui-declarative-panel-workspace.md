---
title: BuiDeclarativePanelWorkspace
weight: 2
description: "Declarative widget DSL (BuiPanelRow, BuiPanelColumn, BuiPanelStage, BuiPanelPane, BuiPanelView) compiled automatically into a live workspace."
---

`BuiDeclarativePanelWorkspace` (also exposed via `BuiPanelWorkspace.declarative(...)`) compiles a declarative tree of `BuiPanelRow`, `BuiPanelColumn`, `BuiPanelStage`, `BuiPanelPane`, `BuiPanelFloat`, and `BuiPanelView` elements into a live `BuiLayoutDocument` and manages view registration, dynamic titles, badges, and close guards automatically.

## Declarative Split Tree & Stage

Compose nested horizontal and vertical splits with proportional `weights` and a persistent `BuiPanelStage` without manually creating a `BuiPanelWorkspaceController`.

{{< flutter-preview route="/declarative/ide-tree" height="380px" title="Declarative IDE Split Tree" mode="auto" >}}
```dart
BuiPanelWorkspace.declarative(
  children: <BuiPanelLayoutElement>[
    BuiPanelRow(
      weights: const <double>[1.0, 2.4, 1.1],
      children: <BuiPanelLayoutElement>[
        BuiPanelPane(
          id: 'left',
          views: <BuiPanelView>[
            BuiPanelView(
              id: 'files',
              title: 'Files',
              icon: BuiIcons.fileFolder,
              child: const FilesView(),
            ),
          ],
        ),
        BuiPanelStage(
          child: BuiPanelPane(
            id: 'docs',
            views: <BuiPanelView>[
              BuiPanelView(
                id: 'scene.dart',
                title: 'scene.dart',
                icon: BuiIcons.fileText,
                child: const EditorView(),
              ),
            ],
          ),
        ),
        BuiPanelPane(
          id: 'right',
          views: <BuiPanelView>[
            BuiPanelView(
              id: 'props',
              title: 'Properties',
              icon: BuiIcons.properties,
              child: const PropertiesView(),
            ),
          ],
        ),
      ],
    ),
  ],
)
```
{{< /flutter-preview >}}

## Declarative Floating Panels, Badges, and Close Guards

Pass `floating: [BuiPanelFloat(...)]` to mount initial floating windows, and bind `badge` and `canClose` directly on `BuiPanelView` so Flutter rebuilds synchronize tab metadata automatically.

{{< flutter-preview route="/declarative/floating-and-badges" height="380px" title="Declarative Floats, Badges & Close Guards" mode="click" >}}
```dart
BuiDeclarativePanelWorkspace(
  children: <BuiPanelLayoutElement>[
    BuiPanelPane(
      id: 'main',
      views: <BuiPanelView>[
        BuiPanelView(
          id: 'draft',
          title: isDirty ? 'draft.md *' : 'draft.md',
          icon: BuiIcons.fileText,
          badge: isDirty ? const BuiPanelBadge.dot() : null,
          canClose: () => !isDirty,
          child: DraftEditor(isDirty: isDirty),
        ),
      ],
    ),
  ],
  floating: <BuiPanelFloat>[
    BuiPanelFloat(
      rect: const BuiPanelRect(x: 0.56, y: 0.14, w: 0.38, h: 0.52),
      panel: BuiPanelPane(
        id: 'palette',
        views: <BuiPanelView>[
          BuiPanelView(
            id: 'tools',
            title: 'Tool Shelf',
            icon: BuiIcons.toolSettings,
            badge: const BuiPanelBadge.text('3'),
            child: const ToolShelf(),
          ),
        ],
      ),
    ),
  ],
)
```
{{< /flutter-preview >}}

## External Controller Integration

Supply an optional `controller` to `BuiDeclarativePanelWorkspace` to combine declarative layout markup with imperative commands like `toggleMaximize`, `reset`, or `hidePanel` from an external toolbar.

{{< flutter-preview route="/declarative/controlled" height="380px" title="Declarative Workspace with External Controller" mode="click" >}}
```dart
BuiDeclarativePanelWorkspace(
  controller: externalController,
  children: <BuiPanelLayoutElement>[
    BuiPanelRow(
      children: <BuiPanelLayoutElement>[
        BuiPanelPane(
          id: 'left',
          views: <BuiPanelView>[
            BuiPanelView(
              id: 'assets',
              title: 'Assets',
              icon: BuiIcons.assetManager,
              builder: (context, handle) => AssetsBrowser(handle: handle),
            ),
          ],
        ),
        BuiPanelStage(
          child: BuiPanelPane(
            id: 'viewport',
            views: <BuiPanelView>[
              BuiPanelView(
                id: 'scene',
                title: 'Viewport',
                icon: BuiIcons.view3d,
                child: const ViewportSurface(),
              ),
            ],
          ),
        ),
      ],
    ),
  ],
)
```
{{< /flutter-preview >}}

## API Parameters

### `BuiDeclarativePanelWorkspace`

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `key` | `Key?` | `null` | Optional widget key. |
| `controller` | `BuiPanelWorkspaceController?` | `null` | Optional external controller. If omitted, an internal controller is created and disposed automatically. |
| `options` | `BuiWorkspaceOptions?` | `null` | Base workspace options used when creating an internal controller. |
| `keymap` | `BuiPanelsKeymap?` | `null` | Optional keymap override applied to the workspace. |
| `children` | `List<BuiPanelLayoutElement>` | *(required)* | Root declarative elements (`BuiPanelRow`, `BuiPanelColumn`, `BuiPanelStage`, `BuiPanelPane`). Multiple roots wrap automatically in a `BuiSplitAxis.x` row. |
| `floating` | `List<BuiPanelFloat>` | `const []` | Optional list of declarative floating panels positioned with normalized `BuiPanelRect`s. |
| `backdrop` | `Widget?` | `null` | Optional widget rendered behind the stage backdrop. |
| `stageEmpty` | `Widget?` | `null` | Optional widget rendered inside an empty `BuiStageNode`. |
| `empty` | `Widget?` | `null` | Optional widget rendered when no panels are open. |
| `chrome` | `Widget?` | `null` | Optional HUD overlay rendered above workspace panels. |
| `showHiddenPanelsTray` | `bool` | `true` | Whether to display `BuiHiddenPanelsTray`. |
| `showUndoToast` | `bool` | `true` | Whether to display `BuiPanelUndoToast`. |
| `enableKeyboardShortcuts` | `bool` | `true` | Whether workspace keyboard shortcuts are enabled. |
| `autofocus` | `bool` | `false` | Whether the workspace requests focus on mount. |

### Declarative Elements (`BuiPanelLayoutElement`, `BuiPanelFloat`, `BuiPanelView`)

| Type | Parameters | Description |
| :--- | :--- | :--- |
| `BuiPanelRow` | `id`, `weights`, `required children` | Horizontal (`BuiSplitAxis.x`) split container. |
| `BuiPanelColumn` | `id`, `weights`, `required children` | Vertical (`BuiSplitAxis.y`) split container. |
| `BuiPanelStage` | `id`, `child` | Persistent central stage wrapper. |
| `BuiPanelPane` | `id`, `selectedIndex`, `required views` | Tabbed panel container (named `BuiPanelPane` to avoid collision with `flutter_bui`'s `BuiPanel`). |
| `BuiPanelFloat` | `required rect`, `required panel`, `layer` | Floating panel entry (`BuiFloatingLayer.overlay` or `.stage`). |
| `BuiPanelView` | `required id`, `title`, `icon`, `badge`, `rules`, `child`, `builder`, `accessoryBuilder`, `menuBuilder`, `canClose` | Declarative view tab; requires either `child` or `builder`. |
