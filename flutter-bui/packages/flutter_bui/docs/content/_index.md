---
title: flutter_bui Documentation
linkTitle: Overview
toc: false
cascade:
  type: docs
---

**`flutter_bui`** is a 100% native Dart and Flutter port of **BUI** (Blender's standalone UI toolkit) bringing Blender 5.x visual fidelity, high-density studio controls, 787 vector icons, inline math evaluation, and full accessibility to Linux, macOS, Windows, Web, Android, and iOS—with zero `libbui` C/C++ FFI runtime dependencies.

<div class="site-actions">
  {{< action-button href="getting-started/installation/" label="Get Started" variant="primary" >}}
  {{< action-button href="components/" label="Explore All 66 Components" variant="secondary" >}}
  {{< action-button href="playground/" label="Open Fullscreen Playground ↗" variant="secondary" >}}
  {{< action-button href="https://pub.dev/packages/flutter_bui" label="pub.dev" variant="secondary" >}}
</div>

{{< callout type="info" >}}
**Experimental Port:** This project is strictly an experiment in using **Gemini models** to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter, and comes with **no guarantees or warranties**. Pull requests may be accepted on a **best-effort basis**; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models ([Contributing](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/CONTRIBUTING.md)).
{{< /callout >}}

## Interactive Showcase Preview

Every component page in this documentation embeds live Flutter Web previews that synchronize automatically with the site's **Dark / Light** theme toggle and let you test Blender-style scrubbing, inline math evaluation, drag-toggle sweeps, pie menus, node editing, and virtualized scrolling directly in your browser.

<p>
  <img src="images/demo-dark.webp" data-dark-src="images/demo-dark.webp" data-light-src="images/demo-light.webp" alt="flutter_bui Blender 5.x Showcase" style="border-radius: 0.625rem; border: 1px solid var(--bui-border);" />
</p>

## Component Groups

Browse all 16 component groups covering 66 native Blender-styled widgets and utilities:

{{< cards cols="2" >}}
  {{< card link="components/core-and-theming/" title="Core & Theming (4)" subtitle="BuiApp, BuiScope, BuiIcon, and BuiStitchScope." >}}
  {{< card link="components/layout/" title="Layout & Containers (16)" subtitle="BuiColumn, BuiRow, BuiSplit, BuiGrid, BuiBox, BuiPanel, BuiPanelGroup, BuiTabs, BuiSideTabs, BuiSidebar, BuiScrollView, BuiSplitter, BuiAreaHeader, BuiArea, BuiWeighted, and BuiDisabledScope." >}}
  {{< card link="components/numbers/" title="Numbers & Vectors (3)" subtitle="Scrubbable BuiNumberField, BuiNumberSlider, and Alt-linked BuiVectorField with inline math evaluation." >}}
  {{< card link="components/text/" title="Text & Keymaps (4)" subtitle="BuiTextField, BuiSearchField, BuiHotkeyField, and multi-line BuiTextArea." >}}
  {{< card link="components/booleans/" title="Booleans & Toggles (4)" subtitle="Drag-sweepable BuiCheckbox, BuiToggle, BuiDecorator, and circular BuiRadio." >}}
  {{< card link="components/choices/" title="Choices & Enums (2)" subtitle="Fuzzy-searchable BuiDropdown and stitched segmented BuiEnumRow." >}}
  {{< card link="components/buttons/" title="Buttons & Feedback (8)" subtitle="BuiButton, BuiIconButton, BuiPopover, BuiLabel, BuiProgressBar, BuiMeter, BuiSeparator, and BuiSpacer." >}}
  {{< card link="components/color/" title="Color Controls (3)" subtitle="BuiColorSwatch, HSV/RGB/Hex BuiColorPicker with Eyedropper, and multi-stop BuiColorRamp." >}}
  {{< card link="components/curves-and-scopes/" title="Curves & Scopes (3)" subtitle="Monotone cubic BuiCurveMapping, Blinn-Phong BuiNormalBall, and RGB/Luma BuiHistogram." >}}
  {{< card link="components/menus/" title="Menus & Pie Menus (5)" subtitle="BuiMenu, BuiMenuBar, BuiMenuButton, radial BuiPieMenu, and hotkey BuiPieMenuTrigger." >}}
  {{< card link="components/views/" title="Data Views (3)" subtitle="Filterable BuiListView, Outliner BuiTreeView, and Asset Browser BuiGridView." >}}
  {{< card link="components/templates/" title="Templates (2)" subtitle="Datablock BuiIdSelector and stitched BuiPathField." >}}
  {{< card link="components/nodes/" title="Node Editor (1)" subtitle="Zoomable View2D BuiNodeEditor with Bezier noodles, inline sockets, and knife cut." >}}
  {{< card link="components/media-and-canvas/" title="Media & Canvas (3)" subtitle="Sanitized BuiImage, procedural/timeline BuiVideo, and retained-mode BuiCanvas." >}}
  {{< card link="components/file-browser/" title="File Browser (2)" subtitle="Embedded BuiFileBrowser and modal BuiFileDialog with memory or local providers." >}}
  {{< card link="components/virtualized/" title="Virtualized Views (3)" subtitle="1M+ row BuiDataTable, 10M+ row Fenwick BuiVirtualList, and streaming BuiChatList." >}}
{{< /cards >}}

## Getting Started

{{< cards cols="3" >}}
  {{< card link="getting-started/installation/" title="Installation & Setup" subtitle="Add flutter_bui, bootstrap BuiApp, and choose prefixed or unprefixed barrels." >}}
  {{< card link="getting-started/theming/" title="Theming & Metrics" subtitle="Blender 5.x Dark/Light presets, 20 BuiWidgetColors sets, scaling, and focus modes." >}}
  {{< card link="getting-started/icons-and-utilities/" title="Icons & Utilities" subtitle="787 vector BuiIcons, BuiExprEvaluator math engine, BuiStringSearch, and components.dart." >}}
{{< /cards >}}
