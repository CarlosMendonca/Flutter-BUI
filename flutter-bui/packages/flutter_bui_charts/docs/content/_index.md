---
title: "flutter_bui_charts"
layout: docs
cascade:
  type: docs
description: "100% native Dart & Flutter charting suite with 80 studio charts, 867 runnable examples, 4 workspace dashboards, and Blender 5.x Dark/Light themes."
---

A **100% native Dart & Flutter** port of [BUI Charts](https://bui.preetham.top/charts) built on `flutter_bui`: **80 studio charts** (`7 Base` + `73 Derived`), **867 runnable interactive examples**, **4 multi-panel workspace dashboards**, and **8 core charting primitives** — zero C/C++ FFI, running across Linux, macOS, Windows, Web, Android, and iOS.

<div class="site-actions">
  {{< action-button href="getting-started/installation/" label="Get Started" variant="primary" >}}
  {{< action-button href="getting-started/all-80-charts/" label="Browse All 80 Charts" variant="secondary" >}}
  {{< action-button href="components/dashboards/" label="Workspace Dashboards" variant="secondary" >}}
  {{< action-button href="https://github.com/CarlosMendonca/Flutter-BUI" label="GitHub ↗" variant="secondary" >}}
</div>

{{< callout type="info" >}}
**Experimental Port:** This project is strictly an experiment in using **Gemini models** to port upstream [BUI](https://github.com/ppmpreetham/BUI) to native Dart and Flutter, and comes with **no guarantees or warranties**. Pull requests may be accepted on a **best-effort basis**; maintenance, PR reviews, testing, and triage are automated with the help of Gemini models ([Contributing](https://github.com/CarlosMendonca/Flutter-BUI/blob/main/CONTRIBUTING.md)).
{{< /callout >}}

<img src="images/demo-dark.webp" data-dark-src="images/demo-dark.webp" data-light-src="images/demo-light.webp" alt="flutter_bui_charts interactive showcase in Blender Dark and Light themes" style="width: 100%; border-radius: 0.625rem; border: 1px solid var(--bui-border); margin: 0.5rem 0 1.75rem;">

## Start Here

{{< cards cols="3" >}}
  {{< card link="getting-started/" title="Getting Started" subtitle="Install flutter_bui_charts, configure Blender Dark/Light themes, and explore all 80 charts." >}}
  {{< card link="components/dashboards/" title="Workspace Dashboards (4)" subtitle="Interactive multi-panel Blender workspaces for Checkout, Trading Desk, Factory Floor, and Operations." >}}
  {{< card link="components/primitives/" title="Core Primitives (8)" subtitle="Cartesian scaffold, crosshair & tooltip overlay, interactive legend, scene view, icons, and theme scopes." >}}
{{< /cards >}}

## All 11 Chart Families (80 Charts · 867 Examples)

Every chart page includes a single shared interactive Flutter Web stage paired with every runnable variation and its complete Dart API reference.

{{< cards cols="3" >}}
  {{< card link="components/core/" title="Core Charts (14)" subtitle="XY chart, trend, candlestick, heatmap, state timeline, flame graph, bar gauge, time series, histogram, status history, stat, gauge, traces, and node graph." >}}
  {{< card link="components/finance/" title="Finance Charts (4)" subtitle="Heikin-Ashi, Renko, Kagi, and Point & Figure price action." >}}
  {{< card link="components/quality/" title="Quality Charts (3)" subtitle="Pareto, Shewhart SPC control charts, and Bland-Altman method agreement." >}}
  {{< card link="components/category/" title="Category Charts (9)" subtitle="Lollipop, dumbbell, slope, bump, back-to-back, waterfall, bullet, funnel, and forest plots." >}}
  {{< card link="components/distribution/" title="Distribution Charts (4)" subtitle="Barcode rugs, beeswarm plots, ridgelines, and dense horizon bands." >}}
  {{< card link="components/matrix/" title="Matrix Charts (3)" subtitle="Spectrograms, attention weight matrices, and proportional waffle grids." >}}
  {{< card link="components/diagram/" title="Diagram Charts (12)" subtitle="HoneyComb, Ishikawa, Mekko, Venn, UpSet, warped waffle, word cloud, chord, Circos, arc diagram, sunburst, and sequence logos." >}}
  {{< card link="components/flow/" title="Flow, Tree & Profile Charts (9)" subtitle="Gantt schedules, Sankey, alluvial, Sankey funnel, dendrograms, icicle, spider, Nightingale rose, and parallel coordinates." >}}
  {{< card link="components/hybrid/" title="Hybrid Charts (2)" subtitle="Sankey matrix and treemap force circle-packed network views." >}}
  {{< card link="components/science/" title="Science Charts (14)" subtitle="Oscilloscope, efficient frontier, phase portrait, Poincaré map, bifurcation, H-R diagram, Ramachandran, Harker, root locus, radiation pattern, quiver, hodograph, Smith chart, and eye diagram." >}}
  {{< card link="components/earth/" title="Earth & Lab Science Charts (6)" subtitle="Ternary mixtures, ternary contours, Piper water chemistry, Stüve, tephigram soundings, and choropleth maps." >}}
{{< /cards >}}
