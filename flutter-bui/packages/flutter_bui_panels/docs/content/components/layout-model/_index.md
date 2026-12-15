---
title: Layout Model
weight: 3
description: "Pure-Dart immutable layout tree model, BuiLayoutBuilder DSL, document sanitization, and JSON persistence adapters."
---

The pure-Dart Layout Model defines the immutable `BuiLayoutDocument` tree, fluent `BuiLayoutBuilder` DSL, structural validation & sanitization, normalized geometry helpers, and pluggable JSON persistence adapters.

{{< cards cols="2" >}}
  {{< card link="bui-layout-document-and-nodes/" title="BuiLayoutDocument & Nodes" subtitle="Immutable BuiSplitNode, BuiPanelNode, BuiStageNode, BuiFloatingPanel, BuiHiddenPanel, BuiPanelRect, and sanitization." >}}
  {{< card link="bui-layout-builder-dsl/" title="BuiLayoutBuilder DSL" subtitle="Concise declarative blueprint helpers (row, column, stage, panel, view, float) compiled with BuiLayoutBuilder.createDocument." >}}
  {{< card link="layout-persistence/" title="Layout Persistence" subtitle="Schema-v1 JSON serialization, BuiMemoryLayoutPersistence, BuiFileLayoutPersistence, and version-gated debounced auto-save." >}}
{{< /cards >}}
