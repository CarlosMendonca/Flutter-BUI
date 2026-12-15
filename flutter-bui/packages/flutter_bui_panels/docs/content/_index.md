---
title: flutter_bui_panels
toc: false
cascade:
  type: docs
---

**`flutter_bui_panels`** is a 100% native Dart and Flutter dockable panel workspace engine built on `flutter_bui`. Compose fractal split trees, a persistent central stage, tabbed panes with badges and close guards, 8-way resizable floating windows, critically damped spatial camera navigation, and schema-v1 JSON layout persistence—with zero C/C++ FFI.

<div class="site-actions">
  {{< action-button href="getting-started/installation/" label="Get Started" variant="primary" >}}
  {{< action-button href="components/" label="Explore Components" variant="secondary" >}}
  {{< action-button href="https://github.com/CarlosMendonca/Flutter-BUI/tree/main/flutter-bui/packages/flutter_bui_panels" label="GitHub" variant="secondary" >}}
</div>

{{< callout type="info" >}}
**Experimental Port:** This project is strictly an experiment in using **Gemini models** to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter, and comes with **no guarantees or warranties**. Pull requests may be accepted on a **best-effort basis**; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models ([Contributing](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/CONTRIBUTING.md)).
{{< /callout >}}

<p>
  <img src="images/demo-dark.webp" data-dark-src="images/demo-dark.webp" data-light-src="images/demo-light.webp" alt="flutter_bui_panels Blender 5.x Showcase" style="border-radius: 0.625rem; border: 1px solid var(--bui-border);" />
</p>

{{< flutter-preview route="/" height="440px" title="Interactive Workspace Workbench" mode="auto" >}}
```dart
BuiPanelWorkspace.declarative(
  children: <BuiPanelLayoutElement>[
    BuiPanelRow(
      weights: const <double>[1.0, 2.6, 1.1],
      children: <BuiPanelLayoutElement>[
        BuiPanelPane(
          id: 'left',
          views: <BuiPanelView>[
            BuiPanelView(
              id: 'files',
              title: 'Files',
              icon: BuiIcons.fileFolder,
              child: const FilesTree(),
            ),
          ],
        ),
        BuiPanelStage(
          child: BuiPanelPane(
            id: 'editors',
            views: <BuiPanelView>[
              BuiPanelView(
                id: 'main.dart',
                title: 'main.dart',
                icon: BuiIcons.fileText,
                badge: const BuiPanelBadge.dot(),
                child: const CodeEditor(),
              ),
            ],
          ),
        ),
        BuiPanelPane(
          id: 'right',
          views: <BuiPanelView>[
            BuiPanelView(
              id: 'inspector',
              title: 'Inspector',
              icon: BuiIcons.properties,
              child: const InspectorPane(),
            ),
          ],
        ),
      ],
    ),
  ],
)
```
{{< /flutter-preview >}}

## Explore by Feature Group

{{< cards cols="2" >}}
  {{< card link="getting-started/" title="Getting Started" subtitle="Install flutter_bui_panels and learn how fractal split trees, stages, floats, and persistence fit together." >}}
  {{< card link="components/workspace-ui/" title="Workspace UI (13 Widgets)" subtitle="BuiPanelWorkspace, declarative markup, scopes, panel chrome, tab bars, menus, overlays, and resize handles." >}}
  {{< card link="components/controller-and-events/" title="Controller & Events" subtitle="Imperative BuiPanelWorkspaceController, dynamic view handles, badges, menus, events, and close guards." >}}
  {{< card link="components/layout-model/" title="Layout Model & Persistence" subtitle="Immutable BuiLayoutDocument trees, BuiLayoutBuilder DSL, sanitization, and JSON persistence adapters." >}}
  {{< card link="components/navigation-and-keymap/" title="Navigation & Keymap" subtitle="Free-camera spring physics, pan/zoom/marquee framing, saved framings, and rebindable BuiPanelsKeymap." >}}
{{< /cards >}}

## Highlights

- **Zero symbol collisions with `flutter_bui`**: The declarative tabbed container is named `BuiPanelPane` (distinct from `flutter_bui`'s collapsible `BuiPanel` inspector section), so both packages import side by side cleanly.
- **Imperative or declarative ergonomics**: Drive layouts programmatically via `BuiPanelWorkspaceController` and `BuiLayoutBuilder`, or compose widget trees inline with `BuiPanelWorkspace.declarative(...)`.
- **Full desktop interaction model**: Drag tabs to reorder, merge, edge-split, or tear off into floating windows; hold `Shift` on split dividers to snap to quarters/thirds (`25%`, `33.3%`, `50%`, `66.7%`, `75%`); double-click dividers to equalize; double-click tab bars to frame/maximize.
- **Blender 5.x Dark & Light theme parity**: `BuiPanelPalette.of(context)` derives every surface, tab, border, divider, menu, and drop highlight automatically from `BuiScope.themeOf(context)`.
