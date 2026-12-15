// Copyright 2026 Carlos Mendonça
//
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import '../core/bui_chart_catalog_models.dart';
import '../dashboards/dashboards_registry.dart';
import '../families/category_comparison/category_comparison_registry.dart';
import '../families/diagrams_polar_sets/diagrams_polar_sets_registry.dart';
import '../families/profiling_traces_flows/profiling_traces_flows_registry.dart';
import '../families/science_earth/science_earth_registry.dart';
import '../families/timelines_gauges_quality/timelines_gauges_quality_registry.dart';
import '../families/trend_finance/trend_finance_registry.dart';
import '../families/xy_heatmap_distribution/xy_heatmap_distribution_registry.dart';

/// Canonical metadata index for all 80 charts (`7 Base` + `73 Derived`,
/// `867` runnable examples) in upstream `registry.json` order (`1..80`).
const List<BuiCanonicalChartMeta>
kBuiCanonicalChartIndex = <BuiCanonicalChartMeta>[
  BuiCanonicalChartMeta(
    order: 1,
    slug: 'xy-chart',
    name: 'XY Chart',
    tag: 'XYChart',
    dartClassName: 'BuiXyChart',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb: 'numeric x against numeric y: scatter plots, bubbles, paths',
    expectedExampleCount: 17,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 2,
    slug: 'trend',
    name: 'Trend',
    tag: 'Trend',
    dartClassName: 'BuiTrend',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb:
        'series against a numeric x that only goes up: speed, distance, load',
    expectedExampleCount: 18,
    sliceOwner: 'trend_finance',
  ),
  BuiCanonicalChartMeta(
    order: 3,
    slug: 'candlestick',
    name: 'Candlestick',
    tag: 'Candlestick',
    dartClassName: 'BuiCandlestick',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb: 'open, high, low and close per period, with volume',
    expectedExampleCount: 12,
    sliceOwner: 'trend_finance',
  ),
  BuiCanonicalChartMeta(
    order: 4,
    slug: 'heatmap',
    name: 'Heatmap',
    tag: 'Heatmap',
    dartClassName: 'BuiHeatmap',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb:
        'how values are spread over time and value: latency, sizes, day × hour grids',
    expectedExampleCount: 14,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 5,
    slug: 'state-timeline',
    name: 'State Timeline',
    tag: 'StateTimeline',
    dartClassName: 'BuiStateTimeline',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb: 'which state each thing was in over time: up/down, modes, levels',
    expectedExampleCount: 14,
    sliceOwner: 'timelines_gauges_quality',
  ),
  BuiCanonicalChartMeta(
    order: 6,
    slug: 'flame-graph',
    name: 'Flame Graph',
    tag: 'FlameGraph',
    dartClassName: 'BuiFlameGraph',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb: 'CPU, memory and time profiles, and before/after comparisons',
    expectedExampleCount: 16,
    sliceOwner: 'profiling_traces_flows',
  ),
  BuiCanonicalChartMeta(
    order: 7,
    slug: 'bar-gauge',
    name: 'Bar Gauge',
    tag: 'BarGauge',
    dartClassName: 'BuiBarGauge',
    group: BuiChartGroup.base,
    family: BuiChartFamily.core,
    blurb: 'how full each value is between a minimum and a maximum',
    expectedExampleCount: 14,
    sliceOwner: 'timelines_gauges_quality',
  ),
  BuiCanonicalChartMeta(
    order: 8,
    slug: 'time-series',
    name: 'Time Series',
    tag: 'TimeSeries',
    dartClassName: 'BuiTimeSeries',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'values over time, with annotations, exemplars and time compare',
    expectedExampleCount: 14,
    sliceOwner: 'trend_finance',
  ),
  BuiCanonicalChartMeta(
    order: 9,
    slug: 'histogram',
    name: 'Histogram',
    tag: 'Histogram',
    dartClassName: 'BuiHistogramChart',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'how values are spread: counts per bucket',
    expectedExampleCount: 13,
    sliceOwner: 'trend_finance',
  ),
  BuiCanonicalChartMeta(
    order: 10,
    slug: 'status-history',
    name: 'Status History',
    tag: 'StatusHistory',
    dartClassName: 'BuiStatusHistory',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'a grid of samples: checks, jobs or totals, one cell each',
    expectedExampleCount: 12,
    sliceOwner: 'timelines_gauges_quality',
  ),
  BuiCanonicalChartMeta(
    order: 11,
    slug: 'stat',
    name: 'Stat',
    tag: 'Stat',
    dartClassName: 'BuiStat',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'one big number per value, with its history and change',
    expectedExampleCount: 14,
    sliceOwner: 'timelines_gauges_quality',
  ),
  BuiCanonicalChartMeta(
    order: 12,
    slug: 'gauge',
    name: 'Gauge',
    tag: 'Gauge',
    dartClassName: 'BuiGauge',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'a value on an arc or ring against its range and thresholds',
    expectedExampleCount: 13,
    sliceOwner: 'timelines_gauges_quality',
  ),
  BuiCanonicalChartMeta(
    order: 13,
    slug: 'honeycomb',
    name: 'HoneyComb',
    tag: 'HoneyComb',
    dartClassName: 'BuiHoneyComb',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 14,
    slug: 'traces',
    name: 'Traces',
    tag: 'Traces',
    dartClassName: 'BuiTraces',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'one distributed trace: spans across services on a timeline',
    expectedExampleCount: 14,
    sliceOwner: 'profiling_traces_flows',
  ),
  BuiCanonicalChartMeta(
    order: 15,
    slug: 'node-graph',
    name: 'Node Graph',
    tag: 'NodeGraph',
    dartClassName: 'BuiNodeGraph',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.core,
    blurb: 'services and the calls between them, with health arcs',
    expectedExampleCount: 13,
    sliceOwner: 'profiling_traces_flows',
  ),
  BuiCanonicalChartMeta(
    order: 16,
    slug: 'heikin-ashi',
    name: 'Heikin-Ashi',
    tag: 'HeikinAshi',
    dartClassName: 'BuiHeikinAshi',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.finance,
    blurb: 'Price trends without the noise.',
    expectedExampleCount: 10,
    sliceOwner: 'trend_finance',
  ),
  BuiCanonicalChartMeta(
    order: 17,
    slug: 'renko',
    name: 'Renko',
    tag: 'Renko',
    dartClassName: 'BuiRenko',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.finance,
    blurb: 'Price trends without the noise.',
    expectedExampleCount: 10,
    sliceOwner: 'trend_finance',
  ),
  BuiCanonicalChartMeta(
    order: 18,
    slug: 'kagi',
    name: 'Kagi',
    tag: 'Kagi',
    dartClassName: 'BuiKagi',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.finance,
    blurb: 'Price trends without the noise.',
    expectedExampleCount: 10,
    sliceOwner: 'trend_finance',
  ),
  BuiCanonicalChartMeta(
    order: 19,
    slug: 'point-figure',
    name: 'Point & Figure',
    tag: 'PointFigure',
    dartClassName: 'BuiPointFigure',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.finance,
    blurb: 'Price trends without the noise.',
    expectedExampleCount: 10,
    sliceOwner: 'trend_finance',
  ),
  BuiCanonicalChartMeta(
    order: 20,
    slug: 'pareto',
    name: 'Pareto',
    tag: 'Pareto',
    dartClassName: 'BuiPareto',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.quality,
    blurb: 'Causes, process stability, method agreement.',
    expectedExampleCount: 10,
    sliceOwner: 'timelines_gauges_quality',
  ),
  BuiCanonicalChartMeta(
    order: 21,
    slug: 'ishikawa',
    name: 'Ishikawa',
    tag: 'Ishikawa',
    dartClassName: 'BuiIshikawa',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 22,
    slug: 'control-chart',
    name: 'Control Chart',
    tag: 'ControlChart',
    dartClassName: 'BuiControlChart',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.quality,
    blurb: 'Causes, process stability, method agreement.',
    expectedExampleCount: 10,
    sliceOwner: 'timelines_gauges_quality',
  ),
  BuiCanonicalChartMeta(
    order: 23,
    slug: 'bland-altman',
    name: 'Bland-Altman',
    tag: 'BlandAltman',
    dartClassName: 'BuiBlandAltman',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.quality,
    blurb: 'Causes, process stability, method agreement.',
    expectedExampleCount: 10,
    sliceOwner: 'timelines_gauges_quality',
  ),
  BuiCanonicalChartMeta(
    order: 24,
    slug: 'lollipop',
    name: 'Lollipop',
    tag: 'Lollipop',
    dartClassName: 'BuiLollipop',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: 'One bar, dot or line per named item.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 25,
    slug: 'dumbbell',
    name: 'Dumbbell',
    tag: 'Dumbbell',
    dartClassName: 'BuiDumbbell',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: 'One bar, dot or line per named item.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 26,
    slug: 'slope',
    name: 'Slope',
    tag: 'Slope',
    dartClassName: 'BuiSlope',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: 'One bar, dot or line per named item.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 27,
    slug: 'bump',
    name: 'Bump',
    tag: 'Bump',
    dartClassName: 'BuiBump',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: 'One bar, dot or line per named item.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 28,
    slug: 'back-to-back',
    name: 'Back-to-Back',
    tag: 'BackToBack',
    dartClassName: 'BuiBackToBack',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: 'One bar, dot or line per named item.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 29,
    slug: 'waterfall',
    name: 'Waterfall',
    tag: 'Waterfall',
    dartClassName: 'BuiWaterfall',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: 'One bar, dot or line per named item.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 30,
    slug: 'bullet',
    name: 'Bullet',
    tag: 'Bullet',
    dartClassName: 'BuiBullet',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: 'One bar, dot or line per named item.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 31,
    slug: 'funnel',
    name: 'Funnel',
    tag: 'Funnel',
    dartClassName: 'BuiFunnel',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: 'One bar, dot or line per named item.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 32,
    slug: 'mekko',
    name: 'Mekko',
    tag: 'Mekko',
    dartClassName: 'BuiMekko',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 33,
    slug: 'forest',
    name: 'Forest',
    tag: 'Forest',
    dartClassName: 'BuiForest',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: 'One bar, dot or line per named item.',
    expectedExampleCount: 10,
    sliceOwner: 'category_comparison',
  ),
  BuiCanonicalChartMeta(
    order: 34,
    slug: 'barcode',
    name: 'Barcode',
    tag: 'Barcode',
    dartClassName: 'BuiBarcode',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.distribution,
    blurb: 'Every value, distribution shapes, dense series.',
    expectedExampleCount: 10,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 35,
    slug: 'beeswarm',
    name: 'Beeswarm',
    tag: 'Beeswarm',
    dartClassName: 'BuiBeeswarm',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.distribution,
    blurb: 'Every value, distribution shapes, dense series.',
    expectedExampleCount: 10,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 36,
    slug: 'ridgeline',
    name: 'Ridgeline',
    tag: 'Ridgeline',
    dartClassName: 'BuiRidgeline',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.distribution,
    blurb: 'Every value, distribution shapes, dense series.',
    expectedExampleCount: 10,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 37,
    slug: 'horizon',
    name: 'Horizon',
    tag: 'Horizon',
    dartClassName: 'BuiHorizon',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.distribution,
    blurb: 'Every value, distribution shapes, dense series.',
    expectedExampleCount: 10,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 38,
    slug: 'spectrogram',
    name: 'Spectrogram',
    tag: 'Spectrogram',
    dartClassName: 'BuiSpectrogram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.matrix,
    blurb: 'Frequencies over time, weight matrices, shares of a whole.',
    expectedExampleCount: 10,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 39,
    slug: 'attention-map',
    name: 'Attention Map',
    tag: 'AttentionMap',
    dartClassName: 'BuiAttentionMap',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.matrix,
    blurb: 'Frequencies over time, weight matrices, shares of a whole.',
    expectedExampleCount: 10,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 40,
    slug: 'waffle',
    name: 'Waffle',
    tag: 'Waffle',
    dartClassName: 'BuiWaffle',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.matrix,
    blurb: 'Frequencies over time, weight matrices, shares of a whole.',
    expectedExampleCount: 10,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 41,
    slug: 'venn',
    name: 'Venn',
    tag: 'Venn',
    dartClassName: 'BuiVenn',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 42,
    slug: 'upset',
    name: 'UpSet',
    tag: 'UpSet',
    dartClassName: 'BuiUpSet',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 43,
    slug: 'warped-waffle',
    name: 'Warped Waffle',
    tag: 'WarpedWaffle',
    dartClassName: 'BuiWarpedWaffle',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 44,
    slug: 'word-cloud',
    name: 'Word Cloud',
    tag: 'WordCloud',
    dartClassName: 'BuiWordCloud',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 45,
    slug: 'gantt',
    name: 'Gantt',
    tag: 'Gantt',
    dartClassName: 'BuiGantt',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    expectedExampleCount: 10,
    sliceOwner: 'timelines_gauges_quality',
  ),
  BuiCanonicalChartMeta(
    order: 46,
    slug: 'sankey',
    name: 'Sankey',
    tag: 'Sankey',
    dartClassName: 'BuiSankey',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    expectedExampleCount: 10,
    sliceOwner: 'profiling_traces_flows',
  ),
  BuiCanonicalChartMeta(
    order: 47,
    slug: 'sankey-matrix',
    name: 'Sankey Matrix',
    tag: 'SankeyMatrix',
    dartClassName: 'BuiSankeyMatrix',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.hybrid,
    blurb:
        'Flows between two sets with exact values, and grouped networks sized by value.',
    expectedExampleCount: 11,
    sliceOwner: 'profiling_traces_flows',
  ),
  BuiCanonicalChartMeta(
    order: 48,
    slug: 'treemap-force',
    name: 'Treemap Force',
    tag: 'TreemapForce',
    dartClassName: 'BuiTreemapForce',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.hybrid,
    blurb:
        'Flows between two sets with exact values, and grouped networks sized by value.',
    expectedExampleCount: 12,
    sliceOwner: 'profiling_traces_flows',
  ),
  BuiCanonicalChartMeta(
    order: 49,
    slug: 'chord-diagram',
    name: 'Chord Diagram',
    tag: 'ChordDiagram',
    dartClassName: 'BuiChordDiagram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 50,
    slug: 'circos',
    name: 'Circos',
    tag: 'Circos',
    dartClassName: 'BuiCircos',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 51,
    slug: 'arc-diagram',
    name: 'Arc Diagram',
    tag: 'ArcDiagram',
    dartClassName: 'BuiArcDiagram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 52,
    slug: 'alluvial',
    name: 'Alluvial',
    tag: 'Alluvial',
    dartClassName: 'BuiAlluvial',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    expectedExampleCount: 10,
    sliceOwner: 'profiling_traces_flows',
  ),
  BuiCanonicalChartMeta(
    order: 53,
    slug: 'sankey-funnel',
    name: 'Sankey Funnel',
    tag: 'SankeyFunnel',
    dartClassName: 'BuiSankeyFunnel',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    expectedExampleCount: 10,
    sliceOwner: 'profiling_traces_flows',
  ),
  BuiCanonicalChartMeta(
    order: 54,
    slug: 'dendrogram',
    name: 'Dendrogram',
    tag: 'Dendrogram',
    dartClassName: 'BuiDendrogram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    expectedExampleCount: 10,
    sliceOwner: 'profiling_traces_flows',
  ),
  BuiCanonicalChartMeta(
    order: 55,
    slug: 'icicle',
    name: 'Icicle',
    tag: 'Icicle',
    dartClassName: 'BuiIcicle',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    expectedExampleCount: 10,
    sliceOwner: 'profiling_traces_flows',
  ),
  BuiCanonicalChartMeta(
    order: 56,
    slug: 'sunburst',
    name: 'Sunburst',
    tag: 'Sunburst',
    dartClassName: 'BuiSunburst',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 57,
    slug: 'spider',
    name: 'Spider',
    tag: 'Spider',
    dartClassName: 'BuiSpider',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 58,
    slug: 'nightingale-rose',
    name: 'Nightingale Rose',
    tag: 'NightingaleRose',
    dartClassName: 'BuiNightingaleRose',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 59,
    slug: 'parallel-coordinates',
    name: 'Parallel Coordinates',
    tag: 'ParallelCoordinates',
    dartClassName: 'BuiParallelCoordinates',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.flow,
    blurb: 'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 60,
    slug: 'oscilloscope',
    name: 'Oscilloscope',
    tag: 'Oscilloscope',
    dartClassName: 'BuiOscilloscope',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 11,
    sliceOwner: 'trend_finance',
  ),
  BuiCanonicalChartMeta(
    order: 61,
    slug: 'efficient-frontier',
    name: 'Efficient Frontier',
    tag: 'EfficientFrontier',
    dartClassName: 'BuiEfficientFrontier',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 11,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 62,
    slug: 'phase-portrait',
    name: 'Phase Portrait',
    tag: 'PhasePortrait',
    dartClassName: 'BuiPhasePortrait',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 63,
    slug: 'poincare-map',
    name: 'Poincaré Map',
    tag: 'PoincareMap',
    dartClassName: 'BuiPoincareMap',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 64,
    slug: 'bifurcation',
    name: 'Bifurcation',
    tag: 'Bifurcation',
    dartClassName: 'BuiBifurcation',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 65,
    slug: 'h-r-diagram',
    name: 'H-R Diagram',
    tag: 'HrDiagram',
    dartClassName: 'BuiHrDiagram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 11,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 66,
    slug: 'ramachandran',
    name: 'Ramachandran',
    tag: 'Ramachandran',
    dartClassName: 'BuiRamachandran',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 10,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 67,
    slug: 'harker',
    name: 'Harker',
    tag: 'Harker',
    dartClassName: 'BuiHarker',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 10,
    sliceOwner: 'xy_heatmap_distribution',
  ),
  BuiCanonicalChartMeta(
    order: 68,
    slug: 'root-locus',
    name: 'Root Locus',
    tag: 'RootLocus',
    dartClassName: 'BuiRootLocus',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 12,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 69,
    slug: 'radiation-pattern',
    name: 'Radiation Pattern',
    tag: 'RadiationPattern',
    dartClassName: 'BuiRadiationPattern',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 70,
    slug: 'quiver',
    name: 'Quiver',
    tag: 'Quiver',
    dartClassName: 'BuiQuiver',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 11,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 71,
    slug: 'hodograph',
    name: 'Hodograph',
    tag: 'Hodograph',
    dartClassName: 'BuiHodograph',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 72,
    slug: 'smith-chart',
    name: 'Smith Chart',
    tag: 'SmithChart',
    dartClassName: 'BuiSmithChart',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 73,
    slug: 'eye-diagram',
    name: 'Eye Diagram',
    tag: 'EyeDiagram',
    dartClassName: 'BuiEyeDiagram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.science,
    blurb:
        'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
    expectedExampleCount: 10,
    sliceOwner: 'trend_finance',
  ),
  BuiCanonicalChartMeta(
    order: 74,
    slug: 'sequence-logo',
    name: 'Sequence Logo',
    tag: 'SequenceLogo',
    dartClassName: 'BuiSequenceLogo',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb:
        'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
    expectedExampleCount: 10,
    sliceOwner: 'diagrams_polar_sets',
  ),
  BuiCanonicalChartMeta(
    order: 75,
    slug: 'ternary',
    name: 'Ternary',
    tag: 'Ternary',
    dartClassName: 'BuiTernary',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.earth,
    blurb: 'Three-part mixtures, water chemistry, atmospheric soundings, maps.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 76,
    slug: 'ternary-contour',
    name: 'Ternary Contour',
    tag: 'TernaryContour',
    dartClassName: 'BuiTernaryContour',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.earth,
    blurb: 'Three-part mixtures, water chemistry, atmospheric soundings, maps.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 77,
    slug: 'piper',
    name: 'Piper',
    tag: 'Piper',
    dartClassName: 'BuiPiper',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.earth,
    blurb: 'Three-part mixtures, water chemistry, atmospheric soundings, maps.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 78,
    slug: 'stuve',
    name: 'Stüve',
    tag: 'Stuve',
    dartClassName: 'BuiStuve',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.earth,
    blurb: 'Three-part mixtures, water chemistry, atmospheric soundings, maps.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 79,
    slug: 'tephigram',
    name: 'Tephigram',
    tag: 'Tephigram',
    dartClassName: 'BuiTephigram',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.earth,
    blurb: 'Three-part mixtures, water chemistry, atmospheric soundings, maps.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
  BuiCanonicalChartMeta(
    order: 80,
    slug: 'choropleth',
    name: 'Choropleth',
    tag: 'Choropleth',
    dartClassName: 'BuiChoropleth',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.earth,
    blurb: 'Three-part mixtures, water chemistry, atmospheric soundings, maps.',
    expectedExampleCount: 10,
    sliceOwner: 'science_earth',
  ),
];

/// All 10 domain groupings from `website/src/data/charts/domains.ts`.
const List<BuiChartDomainSpec> kBuiChartDomains = <BuiChartDomainSpec>[
  BuiChartDomainSpec(
    id: 'operations',
    title: 'Operations and reliability',
    blurb:
        'You run something that has to stay up, and you want to see what it is doing right now and what it did at 3 a.m.',
    chartSlugs: <String>[
      'time-series',
      'trend',
      'heatmap',
      'histogram',
      'state-timeline',
      'status-history',
      'flame-graph',
      'icicle',
      'traces',
      'node-graph',
      'honeycomb',
      'stat',
      'gauge',
      'bar-gauge',
      'gantt',
    ],
  ),
  BuiChartDomainSpec(
    id: 'finance',
    title: 'Finance and trading',
    blurb:
        'Prices, returns, risk and the quarterly meeting where someone asks why the number moved.',
    chartSlugs: <String>[
      'candlestick',
      'heikin-ashi',
      'renko',
      'kagi',
      'point-figure',
      'efficient-frontier',
      'waterfall',
      'horizon',
      'mekko',
      'bump',
      'slope',
      'dumbbell',
    ],
  ),
  BuiChartDomainSpec(
    id: 'manufacturing',
    title: 'Manufacturing and quality',
    blurb:
        'Process control, defects and finding the one machine that is quietly ruining your Tuesday.',
    chartSlugs: <String>[
      'control-chart',
      'pareto',
      'ishikawa',
      'histogram',
      'bland-altman',
      'bullet',
      'gauge',
      'bar-gauge',
      'state-timeline',
      'oscilloscope',
    ],
  ),
  BuiChartDomainSpec(
    id: 'product',
    title: 'Product and marketing analytics',
    blurb:
        'Funnels, journeys, segments and the slow realisation that nobody reads the dashboard.',
    chartSlugs: <String>[
      'funnel',
      'sankey',
      'sankey-funnel',
      'sankey-matrix',
      'alluvial',
      'mekko',
      'waffle',
      'word-cloud',
      'lollipop',
      'back-to-back',
      'slope',
      'dumbbell',
      'bump',
      'upset',
      'venn',
    ],
  ),
  BuiChartDomainSpec(
    id: 'statistics',
    title: 'Statistics and research',
    blurb:
        'Distributions, agreement between methods, effect sizes and honest uncertainty.',
    chartSlugs: <String>[
      'histogram',
      'barcode',
      'beeswarm',
      'ridgeline',
      'horizon',
      'forest',
      'bland-altman',
      'dendrogram',
      'parallel-coordinates',
      'attention-map',
      'venn',
      'upset',
      'efficient-frontier',
    ],
  ),
  BuiChartDomainSpec(
    id: 'electronics',
    title: 'Electronics, signals and control',
    blurb:
        'Waveforms, spectra, links that must stay open, and loops that must stay stable.',
    chartSlugs: <String>[
      'oscilloscope',
      'spectrogram',
      'eye-diagram',
      'smith-chart',
      'root-locus',
      'radiation-pattern',
      'hodograph',
      'phase-portrait',
      'poincare-map',
      'bifurcation',
      'quiver',
    ],
  ),
  BuiChartDomainSpec(
    id: 'life-science',
    title: 'Biology and chemistry',
    blurb:
        'Genomes, protein shapes, conserved letters and the chemistry of water.',
    chartSlugs: <String>[
      'sequence-logo',
      'ramachandran',
      'circos',
      'upset',
      'venn',
      'dendrogram',
      'ternary',
      'piper',
    ],
  ),
  BuiChartDomainSpec(
    id: 'earth',
    title: 'Earth, weather and geology',
    blurb:
        'Soundings, rocks, groundwater and maps where the colours stand for something.',
    chartSlugs: <String>[
      'stuve',
      'tephigram',
      'ternary',
      'ternary-contour',
      'piper',
      'harker',
      'choropleth',
    ],
  ),
  BuiChartDomainSpec(
    id: 'physics',
    title: 'Physics and astronomy',
    blurb:
        'Stars, orbits, chaos and what happens when you nudge a system and watch.',
    chartSlugs: <String>[
      'h-r-diagram',
      'phase-portrait',
      'poincare-map',
      'bifurcation',
      'quiver',
      'hodograph',
      'radiation-pattern',
    ],
  ),
  BuiChartDomainSpec(
    id: 'teams',
    title: 'Projects, people and structure',
    blurb:
        'Who depends on whom, what is the plan and where do the arrows cross.',
    chartSlugs: <String>[
      'gantt',
      'ishikawa',
      'chord-diagram',
      'arc-diagram',
      'treemap-force',
      'sunburst',
      'icicle',
      'dendrogram',
      'nightingale-rose',
      'spider',
      'sankey',
    ],
  ),
];

/// All 15 question-driven intent groupings from `website/src/data/charts/intents.ts`.
const List<BuiChartIntentSpec> kBuiChartIntents = <BuiChartIntentSpec>[
  BuiChartIntentSpec(
    id: 'compare',
    question: 'I want to compare things',
    blurb:
        'Same measure, different items. The eye is good at lengths and positions, so these charts lean on both.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'lollipop',
        when:
            'You have a long list of categories and bars would be a wall of ink.',
      ),
      BuiChartIntentPick(
        slug: 'dumbbell',
        when: 'Each item has a before and an after, and the gap is the story.',
      ),
      BuiChartIntentPick(
        slug: 'slope',
        when: 'Two moments, many items, and you want to see who crossed whom.',
      ),
      BuiChartIntentPick(
        slug: 'bump',
        when: 'Rank matters more than the value, and it changes over time.',
      ),
      BuiChartIntentPick(
        slug: 'back-to-back',
        when:
            'Two groups share the same categories, such as men and women by age band.',
      ),
      BuiChartIntentPick(
        slug: 'bullet',
        when: 'Each value has a target and some qualitative ranges to sit in.',
      ),
      BuiChartIntentPick(
        slug: 'spider',
        when:
            'One item scored on several measures, and you want to see its shape against another.',
      ),
      BuiChartIntentPick(
        slug: 'bar-gauge',
        when:
            'You want to show how full each value is between a minimum and a maximum.',
      ),
      BuiChartIntentPick(
        slug: 'forest',
        when:
            'Every row is an estimate with a confidence interval, such as a study.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'parts',
    question: 'I want to show parts of a whole',
    blurb:
        'Shares, mixes and breakdowns. Pie charts are on holiday. These are the people covering for them.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'mekko',
        when: 'The size of each group matters as much as its internal mix.',
      ),
      BuiChartIntentPick(
        slug: 'waffle',
        when: 'You want people to count units, such as 63 out of 100 users.',
      ),
      BuiChartIntentPick(
        slug: 'warped-waffle',
        when:
            'A waffle, but bent into a ring when the page needs to feel like a dashboard.',
      ),
      BuiChartIntentPick(
        slug: 'sunburst',
        when:
            'The whole splits into parts, which split into parts, a few levels deep.',
      ),
      BuiChartIntentPick(
        slug: 'icicle',
        when:
            'The hierarchy is deep or the names are long and need room to breathe.',
      ),
      BuiChartIntentPick(
        slug: 'treemap-force',
        when:
            'Groups have sizes and the items inside are also linked to each other.',
      ),
      BuiChartIntentPick(
        slug: 'ternary',
        when:
            'Every observation is a mixture of exactly three components that sum to one.',
      ),
      BuiChartIntentPick(
        slug: 'nightingale-rose',
        when:
            'The parts repeat around a cycle, like months or hours of the day.',
      ),
      BuiChartIntentPick(
        slug: 'funnel',
        when:
            'Each stage keeps only some of the previous stage, and you want to see the leak.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'time',
    question: 'I want to see something change over time',
    blurb:
        'A line is the default for good reason. These are the options for when the default is not enough.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'time-series',
        when:
            'One or more measurements over time, with annotations or a comparison to last week.',
      ),
      BuiChartIntentPick(
        slug: 'trend',
        when:
            'The x-axis is not time but still only goes up, such as distance or load.',
      ),
      BuiChartIntentPick(
        slug: 'horizon',
        when:
            'Many series, little height, and you still want to see the shape of each.',
      ),
      BuiChartIntentPick(
        slug: 'state-timeline',
        when:
            'A thing is in one of a few states, and you care how long each lasted.',
      ),
      BuiChartIntentPick(
        slug: 'status-history',
        when: 'A grid of checks or jobs over time, one cell each.',
      ),
      BuiChartIntentPick(
        slug: 'gantt',
        when: 'Tasks with a start and an end, and who is waiting for whom.',
      ),
      BuiChartIntentPick(
        slug: 'heatmap',
        when:
            'Time on one axis and a value range on the other, and the counts are the story.',
      ),
      BuiChartIntentPick(
        slug: 'bump',
        when: 'The question is who was ahead, not by how much.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'distribution',
    question: 'I want to see how values are spread',
    blurb:
        'Averages hide things. These charts show the whole crowd, including the person standing awkwardly at the back.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'histogram',
        when: 'One variable, one picture, counts per bucket.',
      ),
      BuiChartIntentPick(
        slug: 'barcode',
        when:
            'You want to see every value as a tick, without binning anything.',
      ),
      BuiChartIntentPick(
        slug: 'beeswarm',
        when:
            'Every point deserves to be seen, grouped by category, with no overlaps.',
      ),
      BuiChartIntentPick(
        slug: 'ridgeline',
        when:
            'You want to compare the shapes of many distributions, stacked like mountains.',
      ),
      BuiChartIntentPick(
        slug: 'heatmap',
        when:
            'A distribution that changes over time, so every column is a histogram.',
      ),
      BuiChartIntentPick(
        slug: 'control-chart',
        when: 'Is this process still behaving, or has something changed?',
      ),
      BuiChartIntentPick(
        slug: 'bland-altman',
        when:
            'Two methods measure the same thing and you want to know if they agree.',
      ),
      BuiChartIntentPick(
        slug: 'spectrogram',
        when: "A signal's frequencies as they change over time.",
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'relationship',
    question: 'I want to see how variables relate',
    blurb: 'Correlation, trade-off and structure. Draw it before you fit it.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'xy-chart',
        when: 'Two numeric variables, optionally a third as size or colour.',
      ),
      BuiChartIntentPick(
        slug: 'parallel-coordinates',
        when:
            'Many variables per item, and you want to see which items run alike.',
      ),
      BuiChartIntentPick(
        slug: 'efficient-frontier',
        when: 'Risk against return, and the edge of what is possible.',
      ),
      BuiChartIntentPick(
        slug: 'attention-map',
        when: 'A matrix of weights, such as which token looks at which token.',
      ),
      BuiChartIntentPick(
        slug: 'h-r-diagram',
        when:
            'A scatter whose shape is the whole point: stars, by temperature and brightness.',
      ),
      BuiChartIntentPick(
        slug: 'ternary-contour',
        when: 'A value that changes across the three-part mixture triangle.',
      ),
      BuiChartIntentPick(
        slug: 'dendrogram',
        when: 'You want to see which items cluster together, and how tightly.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'flows',
    question: 'I want to show flows and connections',
    blurb:
        "Things moving from here to there, or being linked to each other. Arrows are cheap. Clarity isn't.",
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'sankey',
        when:
            'Quantities flow through stages and you want to see where they go.',
      ),
      BuiChartIntentPick(
        slug: 'sankey-funnel',
        when: 'A funnel in which you also care where the drop-offs went.',
      ),
      BuiChartIntentPick(
        slug: 'sankey-matrix',
        when:
            'A Sankey that got too tangled, and you want exact values per pair.',
      ),
      BuiChartIntentPick(
        slug: 'alluvial',
        when: 'Groups change membership between a few moments in time.',
      ),
      BuiChartIntentPick(
        slug: 'chord-diagram',
        when: 'Flows between every pair of groups, in both directions.',
      ),
      BuiChartIntentPick(
        slug: 'arc-diagram',
        when:
            'Links between items in a meaningful order, such as time or position.',
      ),
      BuiChartIntentPick(
        slug: 'circos',
        when: 'Links between positions on long segments, like a genome.',
      ),
      BuiChartIntentPick(
        slug: 'node-graph',
        when: 'Services and the calls between them, with health at a glance.',
      ),
      BuiChartIntentPick(
        slug: 'treemap-force',
        when: 'A graph whose nodes also belong to groups of different sizes.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'sets',
    question: 'I want to see how groups overlap',
    blurb: 'Who is in A, who is in B, and who is awkwardly in both.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'venn',
        when: 'Two or three sets, where the shapes can be exact.',
      ),
      BuiChartIntentPick(
        slug: 'upset',
        when: 'Four or more sets, or you need to read exact combination sizes.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'hierarchy',
    question: 'I want to see a hierarchy or a profile',
    blurb: 'Things inside things inside things.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'flame-graph',
        when: 'Where does a program spend its time, call by call?',
      ),
      BuiChartIntentPick(
        slug: 'icicle',
        when: 'Same as a flame graph, but the tree is anything you like.',
      ),
      BuiChartIntentPick(
        slug: 'sunburst',
        when: 'A compact tree with a few levels and shares at each.',
      ),
      BuiChartIntentPick(
        slug: 'dendrogram',
        when:
            'A tree of merges, with the height of each merge meaning something.',
      ),
      BuiChartIntentPick(
        slug: 'traces',
        when: 'One request, many services, and where the time went.',
      ),
      BuiChartIntentPick(
        slug: 'ishikawa',
        when: 'A problem with a list of possible causes, grouped by category.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'number',
    question: 'I want to show one number',
    blurb: 'A dashboard is mostly numbers in costumes.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'stat',
        when: 'A big number with its history and its change.',
      ),
      BuiChartIntentPick(
        slug: 'gauge',
        when: 'A value on a scale with thresholds that mean something.',
      ),
      BuiChartIntentPick(
        slug: 'bar-gauge',
        when: 'Several values, each against its own range.',
      ),
      BuiChartIntentPick(
        slug: 'bullet',
        when: 'A value against a target, with qualitative bands behind it.',
      ),
      BuiChartIntentPick(
        slug: 'honeycomb',
        when: 'Many numbers, each one a cell, coloured by state.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'prices',
    question: 'I want to chart prices',
    blurb:
        'There are five ways to draw the same market. Each one is a different opinion about time.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'candlestick',
        when: 'Open, high, low and close per period, with volume.',
      ),
      BuiChartIntentPick(
        slug: 'heikin-ashi',
        when:
            'You want candles that smooth over the noise and make trends easier to see.',
      ),
      BuiChartIntentPick(
        slug: 'renko',
        when:
            'Time is a distraction and only price moves of a set size matter.',
      ),
      BuiChartIntentPick(
        slug: 'kagi',
        when:
            'Reversals matter, and you want thick and thin lines to mark the regime.',
      ),
      BuiChartIntentPick(
        slug: 'point-figure',
        when:
            'A column of Xs and Os, because someone in your trading room insists.',
      ),
      BuiChartIntentPick(
        slug: 'waterfall',
        when: 'Starting value, a list of gains and losses, ending value.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'signals',
    question: 'I work with signals and control',
    blurb:
        'Waveforms, spectra and the stability of things that feed back on themselves.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'oscilloscope',
        when: 'A waveform, triggered and drawn like the real instrument.',
      ),
      BuiChartIntentPick(
        slug: 'spectrogram',
        when: 'Frequency content over time.',
      ),
      BuiChartIntentPick(
        slug: 'eye-diagram',
        when:
            'A high-speed link, and whether its bits can still be told apart.',
      ),
      BuiChartIntentPick(
        slug: 'smith-chart',
        when: 'Impedance and matching on a transmission line.',
      ),
      BuiChartIntentPick(
        slug: 'root-locus',
        when: 'How the poles of a loop move when you turn the gain.',
      ),
      BuiChartIntentPick(
        slug: 'radiation-pattern',
        when: 'How an antenna sends power in different directions.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'dynamics',
    question: 'I study dynamics and chaos',
    blurb: 'When a system has a state and rules for how the state changes.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'phase-portrait',
        when: 'The trajectories of a system in its state space.',
      ),
      BuiChartIntentPick(
        slug: 'poincare-map',
        when: 'A continuous system sampled once per cycle.',
      ),
      BuiChartIntentPick(
        slug: 'bifurcation',
        when: 'How long-term behaviour changes as a parameter is turned.',
      ),
      BuiChartIntentPick(
        slug: 'quiver',
        when: 'A vector field drawn as little arrows.',
      ),
      BuiChartIntentPick(
        slug: 'hodograph',
        when: "The path of a vector's tip, such as wind with height.",
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'earth',
    question: 'I work with earth, weather and geology',
    blurb: 'Maps, soundings and the chemistry of rocks and water.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'choropleth',
        when: 'A value per region, shaded on a map.',
      ),
      BuiChartIntentPick(
        slug: 'stuve',
        when: 'An atmospheric sounding on straight isotherms and adiabats.',
      ),
      BuiChartIntentPick(
        slug: 'tephigram',
        when: 'The same sounding, on the diagram your forecasters grew up on.',
      ),
      BuiChartIntentPick(
        slug: 'piper',
        when: 'Groundwater chemistry, with all the major ions in one picture.',
      ),
      BuiChartIntentPick(
        slug: 'harker',
        when: 'How oxides change as magma gets more evolved.',
      ),
      BuiChartIntentPick(
        slug: 'ternary',
        when: 'A mix of three things, such as sand, silt and clay.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'life',
    question: 'I work with biology and text',
    blurb: 'Letters, structures and words.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'sequence-logo',
        when: 'Which letters are conserved at each position of an alignment?',
      ),
      BuiChartIntentPick(
        slug: 'ramachandran',
        when: 'The backbone angles of a protein.',
      ),
      BuiChartIntentPick(
        slug: 'circos',
        when: 'A genome with links, rings and coverage tracks.',
      ),
      BuiChartIntentPick(
        slug: 'word-cloud',
        when: 'A first impression of which words come up most.',
      ),
    ],
  ),
  BuiChartIntentSpec(
    id: 'causes',
    question: 'I am hunting for a cause',
    blurb:
        'Something is wrong, and you need to find out what before the meeting.',
    picks: <BuiChartIntentPick>[
      BuiChartIntentPick(
        slug: 'pareto',
        when:
            'A few causes make most of the trouble, and you want to see which.',
      ),
      BuiChartIntentPick(
        slug: 'ishikawa',
        when:
            'You need to brainstorm causes by category before you measure them.',
      ),
      BuiChartIntentPick(
        slug: 'control-chart',
        when: 'You need to know whether the process changed or just wobbled.',
      ),
      BuiChartIntentPick(
        slug: 'flame-graph',
        when: 'The thing that is slow is a program.',
      ),
      BuiChartIntentPick(
        slug: 'traces',
        when: 'The thing that is slow is a request across services.',
      ),
    ],
  ),
];

/// Central chart & dashboard catalog aggregating all disjoint Stage-2 slice
/// registries without any shared file collisions.
abstract final class BuiChartRegistry {
  static List<BuiChartSpec>? _cachedCharts;
  static Map<String, BuiChartSpec>? _cachedBySlug;
  static List<BuiDashboardSpec>? _cachedDashboards;

  /// Canonical expected chart count (`80`: `7 Base` + `73 Derived`).
  static const int canonicalChartCount = 80;

  /// Canonical expected runnable example count (`867`).
  static const int canonicalExampleCount = 867;

  /// Clears memoized registries (useful in tests).
  static void invalidateCache() {
    _cachedCharts = null;
    _cachedBySlug = null;
    _cachedDashboards = null;
  }

  /// All registered [BuiChartSpec] entries sorted in canonical order (`1..80`).
  static List<BuiChartSpec> get allCharts {
    if (_cachedCharts != null) return _cachedCharts!;
    final merged = <BuiChartSpec>[
      ...buildTrendFinanceCharts(),
      ...buildXyHeatmapDistributionCharts(),
      ...buildTimelinesGaugesQualityCharts(),
      ...buildProfilingTracesFlowsCharts(),
      ...buildCategoryComparisonCharts(),
      ...buildDiagramsPolarSetsCharts(),
      ...buildScienceEarthCharts(),
    ]..sort((BuiChartSpec a, BuiChartSpec b) => a.order.compareTo(b.order));
    return _cachedCharts = List<BuiChartSpec>.unmodifiable(merged);
  }

  /// Registered `Base` charts (`order` `1..7`).
  static List<BuiChartSpec> get baseCharts => <BuiChartSpec>[
    for (final c in allCharts)
      if (c.group == BuiChartGroup.base) c,
  ];

  /// Registered `Derived` charts (`order` `8..80`).
  static List<BuiChartSpec> get derivedCharts => <BuiChartSpec>[
    for (final c in allCharts)
      if (c.group == BuiChartGroup.derived) c,
  ];

  /// Registered multi-panel workspace dashboards (`4` workspaces in Slice 8).
  static List<BuiDashboardSpec> get dashboards => _cachedDashboards ??=
      List<BuiDashboardSpec>.unmodifiable(buildWorkspaceDashboards());

  /// Looks up a registered [BuiChartSpec] by URL [slug] (e.g. `'time-series'`).
  static BuiChartSpec? bySlug(String slug) {
    final map = _cachedBySlug ??= <String, BuiChartSpec>{
      for (final c in allCharts) c.slug: c,
    };
    return map[slug];
  }

  /// Returns all registered charts belonging to [family].
  static List<BuiChartSpec> byFamily(BuiChartFamily family) => <BuiChartSpec>[
    for (final c in allCharts)
      if (c.family == family) c,
  ];

  /// Total runnable [BuiChartExample] count across all registered charts.
  static int get totalExamples {
    var sum = 0;
    for (final c in allCharts) {
      sum += c.examples.length;
    }
    return sum;
  }

  /// Canonical slugs not yet registered in `allCharts`.
  static List<String> get missingCanonicalSlugs {
    final present = <String>{for (final c in allCharts) c.slug};
    return <String>[
      for (final meta in kBuiCanonicalChartIndex)
        if (!present.contains(meta.slug)) meta.slug,
    ];
  }
}
