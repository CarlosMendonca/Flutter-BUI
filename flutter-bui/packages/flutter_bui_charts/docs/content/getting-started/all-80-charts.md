---
title: "All 80 Charts Catalog"
linkTitle: "All 80 Charts"
weight: 30
description: "Complete searchable reference table of all 80 flutter_bui_charts widgets across 11 families (867 runnable examples)."
---

`flutter_bui_charts` ships **80 charts** (`7 Base` + `73 Derived`) organized into **11 families** with **867 runnable examples** and **4 multi-panel workspace dashboards**.

## Summary by Family

| Family | Charts | Examples | Focus |
| :--- | :---: | :---: | :--- |
| [Core Charts](../../components/core/) | 14 | 198 | Scatter, trends, candlesticks, heatmaps, timelines, flame graphs, gauges, traces and node graphs. |
| [Finance Charts](../../components/finance/) | 4 | 40 | Price trends without the noise. |
| [Quality Charts](../../components/quality/) | 3 | 30 | Causes, process stability, method agreement. |
| [Category Charts](../../components/category/) | 9 | 90 | One bar, dot or line per named item. |
| [Distribution Charts](../../components/distribution/) | 4 | 40 | Every value, distribution shapes, dense series. |
| [Matrix Charts](../../components/matrix/) | 3 | 30 | Frequencies over time, weight matrices, shares of a whole. |
| [Diagram Charts](../../components/diagram/) | 12 | 120 | Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text. |
| [Flow, Tree & Profile Charts](../../components/flow/) | 9 | 90 | Plans, flows, funnels, trees, clusters and multi-measure profiles. |
| [Hybrid Charts](../../components/hybrid/) | 2 | 23 | Flows between two sets with exact values, and grouped networks sized by value. |
| [Science Charts](../../components/science/) | 14 | 146 | Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links. |
| [Earth & Lab Science Charts](../../components/earth/) | 6 | 60 | Three-part mixtures, water chemistry, atmospheric soundings, maps. |

## Complete 80-Chart Directory

| # | Chart | Widget Class | Tier | Family | Examples | Description |
| :---: | :--- | :--- | :---: | :--- | :---: | :--- |
| 1 | [XY Chart](../../components/core/xy-chart/) | `BuiXyChart` | Base | [Core](../../components/core/) | 17 | Points, lines or bubbles placed by two numbers, with size and colour for a third and fourth. |
| 2 | [Trend](../../components/core/trend/) | `BuiTrend` | Base | [Core](../../components/core/) | 18 | Lines, areas, bars and steps over an ordered numeric x, with stacking, thresholds and two axes. |
| 3 | [Candlestick](../../components/core/candlestick/) | `BuiCandlestick` | Base | [Core](../../components/core/) | 12 | Open, high, low and close for each period, drawn as one candle, with volume underneath. |
| 4 | [Heatmap](../../components/core/heatmap/) | `BuiHeatmap` | Base | [Core](../../components/core/) | 14 | A grid of cells shaded by count or value: either a distribution over time, or a value for every pair of two categories. |
| 5 | [State Timeline](../../components/core/state-timeline/) | `BuiStateTimeline` | Base | [Core](../../components/core/) | 14 | One lane per thing, with coloured blocks showing which state it was in and for how long. |
| 6 | [Flame Graph](../../components/core/flame-graph/) | `BuiFlameGraph` | Base | [Core](../../components/core/) | 16 | A profile drawn as stacked boxes: width is time spent, height is call depth, and the wide ones are your problem. |
| 7 | [Bar Gauge](../../components/core/bar-gauge/) | `BuiBarGauge` | Base | [Core](../../components/core/) | 14 | A filled bar for each value against a known range, coloured by how close it is to trouble. |
| 8 | [Time Series](../../components/core/time-series/) | `BuiTimeSeries` | Derived | [Core](../../components/core/) | 14 | Trend with a clock: lines, areas and bars over time, with annotations, timezones and yesterday drawn underneath. |
| 9 | [Histogram](../../components/core/histogram/) | `BuiHistogramChart` | Derived | [Core](../../components/core/) | 13 | Counts of values per bucket, so you can see the shape of a whole distribution at once. |
| 10 | [Status History](../../components/core/status-history/) | `BuiStatusHistory` | Derived | [Core](../../components/core/) | 12 | A grid with one cell per sample and one row per thing, coloured by the result of each check. |
| 11 | [Stat](../../components/core/stat/) | `BuiStat` | Derived | [Core](../../components/core/) | 14 | One big number, how it got there, and whether it has moved since you last looked. |
| 12 | [Gauge](../../components/core/gauge/) | `BuiGauge` | Derived | [Core](../../components/core/) | 13 | A value on a dial, between a minimum and a maximum, with the limits marked on the rim. |
| 13 | [HoneyComb](../../components/diagram/honeycomb/) | `BuiHoneyComb` | Derived | [Diagram](../../components/diagram/) | 10 | A hexagon per thing, coloured by how it is doing, packed to fill the panel. |
| 14 | [Traces](../../components/core/traces/) | `BuiTraces` | Derived | [Core](../../components/core/) | 14 | One request, drawn as nested bars across every service it touched. |
| 15 | [Node Graph](../../components/core/node-graph/) | `BuiNodeGraph` | Derived | [Core](../../components/core/) | 13 | Services as circles, calls as arrows, and the health of each one drawn around its edge. |
| 16 | [Heikin-Ashi](../../components/finance/heikin-ashi/) | `BuiHeikinAshi` | Derived | [Finance](../../components/finance/) | 10 | Candlesticks that each remember the one before, so a trend looks like a run of one colour. |
| 17 | [Renko](../../components/finance/renko/) | `BuiRenko` | Derived | [Finance](../../components/finance/) | 10 | A chart that only draws a brick when the price has moved a fixed amount, and ignores the clock. |
| 18 | [Kagi](../../components/finance/kagi/) | `BuiKagi` | Derived | [Finance](../../components/finance/) | 10 | One connected line that changes direction only when the price reverses by a set amount, thick when demand is winning. |
| 19 | [Point & Figure](../../components/finance/point-figure/) | `BuiPointFigure` | Derived | [Finance](../../components/finance/) | 10 | Columns of X for rising prices and O for falling ones, each mark a fixed-size box of movement. |
| 20 | [Pareto](../../components/quality/pareto/) | `BuiPareto` | Derived | [Quality](../../components/quality/) | 10 | Bars sorted from biggest to smallest, with a running total that shows where the problem really lives. |
| 21 | [Ishikawa](../../components/diagram/ishikawa/) | `BuiIshikawa` | Derived | [Diagram](../../components/diagram/) | 10 | A fishbone diagram: one problem at the head, its possible causes sorted onto bones. |
| 22 | [Control Chart](../../components/quality/control-chart/) | `BuiControlChart` | Derived | [Quality](../../components/quality/) | 10 | A time series with a centre line and control limits that tell you when a point is more than noise. |
| 23 | [Bland-Altman](../../components/quality/bland-altman/) | `BuiBlandAltman` | Derived | [Quality](../../components/quality/) | 10 | Plots the difference between two measurement methods against their average, with the limits within which they agree. |
| 24 | [Lollipop](../../components/category/lollipop/) | `BuiLollipop` | Derived | [Category](../../components/category/) | 10 | A bar chart with the bars replaced by a thin stick and a dot, for many items or long names. |
| 25 | [Dumbbell](../../components/category/dumbbell/) | `BuiDumbbell` | Derived | [Category](../../components/category/) | 10 | Two dots per item joined by a bar, so the gap between start and end is the thing you see. |
| 26 | [Slope](../../components/category/slope/) | `BuiSlope` | Derived | [Category](../../components/category/) | 10 | One line per item between two moments, so you can see who rose, who fell and who crossed whom. |
| 27 | [Bump](../../components/category/bump/) | `BuiBump` | Derived | [Category](../../components/category/) | 10 | Shows how each item's rank changes from one period to the next, ignoring the underlying values. |
| 28 | [Back-to-Back](../../components/category/back-to-back/) | `BuiBackToBack` | Derived | [Category](../../components/category/) | 10 | Two sets of horizontal bars growing in opposite directions from a shared centre line. |
| 29 | [Waterfall](../../components/category/waterfall/) | `BuiWaterfall` | Derived | [Category](../../components/category/) | 10 | Shows how a starting value becomes an ending value through a series of increases and decreases. |
| 30 | [Bullet](../../components/category/bullet/) | `BuiBullet` | Derived | [Category](../../components/category/) | 10 | A compact bar showing one measure against a target and three performance bands. |
| 31 | [Funnel](../../components/category/funnel/) | `BuiFunnel` | Derived | [Category](../../components/category/) | 10 | Centered bars, one per stage, so you can see how many are left at every step. |
| 32 | [Mekko](../../components/diagram/mekko/) | `BuiMekko` | Derived | [Diagram](../../components/diagram/) | 10 | A stacked bar where the width of each column carries information too. |
| 33 | [Forest](../../components/category/forest/) | `BuiForest` | Derived | [Category](../../components/category/) | 10 | One estimate and its confidence interval per row, against a line of no effect. |
| 34 | [Barcode](../../components/distribution/barcode/) | `BuiBarcode` | Derived | [Distribution](../../components/distribution/) | 10 | Every value as a thin tick on a number line, one strip per group. |
| 35 | [Beeswarm](../../components/distribution/beeswarm/) | `BuiBeeswarm` | Derived | [Distribution](../../components/distribution/) | 10 | Every value as a dot, nudged sideways just enough that no two dots overlap. |
| 36 | [Ridgeline](../../components/distribution/ridgeline/) | `BuiRidgeline` | Derived | [Distribution](../../components/distribution/) | 10 | Stacked, overlapping density curves, one per group, on a shared axis. |
| 37 | [Horizon](../../components/distribution/horizon/) | `BuiHorizon` | Derived | [Distribution](../../components/distribution/) | 10 | A line chart sliced into bands and folded down, so a dozen series fit where one used to. |
| 38 | [Spectrogram](../../components/matrix/spectrogram/) | `BuiSpectrogram` | Derived | [Matrix](../../components/matrix/) | 10 | A signal's frequencies over time: time across, frequency up, power as colour. |
| 39 | [Attention Map](../../components/matrix/attention-map/) | `BuiAttentionMap` | Derived | [Matrix](../../components/matrix/) | 10 | A grid of weights between queries and keys, one cell per pair, darker where the weight is higher. |
| 40 | [Waffle](../../components/matrix/waffle/) | `BuiWaffle` | Derived | [Matrix](../../components/matrix/) | 10 | A grid of squares, filled in order, so a share of a whole is something you can count. |
| 41 | [Venn](../../components/diagram/venn/) | `BuiVenn` | Derived | [Diagram](../../components/diagram/) | 10 | Overlapping circles whose areas and overlaps are sized to the number of items in each set. |
| 42 | [UpSet](../../components/diagram/upset/) | `BuiUpSet` | Derived | [Diagram](../../components/diagram/) | 10 | A bar chart of set intersections, with a dot matrix underneath saying which sets each bar belongs to. |
| 43 | [Warped Waffle](../../components/diagram/warped-waffle/) | `BuiWarpedWaffle` | Derived | [Diagram](../../components/diagram/) | 10 | A waffle chart bent into a ring: a fixed number of cells, shared out by value, filled around the circle. |
| 44 | [Word Cloud](../../components/diagram/word-cloud/) | `BuiWordCloud` | Derived | [Diagram](../../components/diagram/) | 10 | Words sized by weight and packed outward from the centre along a spiral, so the biggest ones win the middle. |
| 45 | [Gantt](../../components/flow/gantt/) | `BuiGantt` | Derived | [Flow & Profile](../../components/flow/) | 10 | One horizontal bar per task, positioned by start and end on a shared time axis. |
| 46 | [Sankey](../../components/flow/sankey/) | `BuiSankey` | Derived | [Flow & Profile](../../components/flow/) | 10 | Nodes joined by ribbons whose width is the amount that flows between them. |
| 47 | [Sankey Matrix](../../components/hybrid/sankey-matrix/) | `BuiSankeyMatrix` | Derived | [Hybrid](../../components/hybrid/) | 11 | A grid of squares sized by value, with a shrinking band behind each row showing how its total is spent as you move acro… |
| 48 | [Treemap Force](../../components/hybrid/treemap-force/) | `BuiTreemapForce` | Derived | [Hybrid](../../components/hybrid/) | 12 | A treemap of groups, with each group’s items drawn as circles that cluster by their links. |
| 49 | [Chord Diagram](../../components/diagram/chord-diagram/) | `BuiChordDiagram` | Derived | [Diagram](../../components/diagram/) | 10 | Groups arranged on a circle, with ribbons showing how much flows between each pair, in both directions. |
| 50 | [Circos](../../components/diagram/circos/) | `BuiCircos` | Derived | [Diagram](../../components/diagram/) | 10 | Segments laid out end to end on a circle, with histogram tracks inside and ribbons linking positions on them. |
| 51 | [Arc Diagram](../../components/diagram/arc-diagram/) | `BuiArcDiagram` | Derived | [Diagram](../../components/diagram/) | 10 | Nodes on a single line, with a half-circle arc for every link between them. |
| 52 | [Alluvial](../../components/flow/alluvial/) | `BuiAlluvial` | Derived | [Flow & Profile](../../components/flow/) | 10 | Follow groups of items through several stages, one coloured band per origin. |
| 53 | [Sankey Funnel](../../components/flow/sankey-funnel/) | `BuiSankeyFunnel` | Derived | [Flow & Profile](../../components/flow/) | 10 | A conversion funnel fed by several channels, with the leak at every step drawn as its own band. |
| 54 | [Dendrogram](../../components/flow/dendrogram/) | `BuiDendrogram` | Derived | [Flow & Profile](../../components/flow/) | 10 | A tree that shows which rows are most alike, built by repeatedly merging the two closest groups. |
| 55 | [Icicle](../../components/flow/icicle/) | `BuiIcicle` | Derived | [Flow & Profile](../../components/flow/) | 10 | A tree drawn as stacked rows of blocks, root at the top, each block as wide as the value it holds. |
| 56 | [Sunburst](../../components/diagram/sunburst/) | `BuiSunburst` | Derived | [Diagram](../../components/diagram/) | 10 | A hierarchy as concentric rings, where each slice's angle is its share of its parent. |
| 57 | [Spider](../../components/flow/spider/) | `BuiSpider` | Derived | [Flow & Profile](../../components/flow/) | 10 | Several measures on spokes around a centre, joined into one polygon per thing you are comparing. |
| 58 | [Nightingale Rose](../../components/flow/nightingale-rose/) | `BuiNightingaleRose` | Derived | [Flow & Profile](../../components/flow/) | 10 | A polar bar chart: one wedge per period or direction, stacked by cause, with area that follows the value. |
| 59 | [Parallel Coordinates](../../components/flow/parallel-coordinates/) | `BuiParallelCoordinates` | Derived | [Flow & Profile](../../components/flow/) | 10 | One vertical axis per measure and one polyline per row, so patterns across many measures show up as bundles of lines. |
| 60 | [Oscilloscope](../../components/science/oscilloscope/) | `BuiOscilloscope` | Derived | [Science](../../components/science/) | 11 | A waveform held still by lining every sweep up on the same rising edge. |
| 61 | [Efficient Frontier](../../components/science/efficient-frontier/) | `BuiEfficientFrontier` | Derived | [Science](../../components/science/) | 11 | Every portfolio you could build from your assets, with the best ones traced as a curve. |
| 62 | [Phase Portrait](../../components/science/phase-portrait/) | `BuiPhasePortrait` | Derived | [Science](../../components/science/) | 10 | The arrows a differential equation draws on the plane, plus the paths that follow them. |
| 63 | [Poincaré Map](../../components/science/poincare-map/) | `BuiPoincareMap` | Derived | [Science](../../components/science/) | 10 | Each value plotted against the one that follows it, so the sequence draws its own rule. |
| 64 | [Bifurcation](../../components/science/bifurcation/) | `BuiBifurcation` | Derived | [Science](../../components/science/) | 10 | Where a repeated rule ends up, plotted for every value of its parameter. |
| 65 | [H-R Diagram](../../components/science/h-r-diagram/) | `BuiHrDiagram` | Derived | [Science](../../components/science/) | 11 | Stars placed by temperature and brightness, where their whole life story turns out to be a map. |
| 66 | [Ramachandran](../../components/science/ramachandran/) | `BuiRamachandran` | Derived | [Science](../../components/science/) | 10 | The two backbone angles of every amino-acid residue, on one square that shows which folds are possible. |
| 67 | [Harker](../../components/science/harker/) | `BuiHarker` | Derived | [Science](../../components/science/) | 10 | A grid of scatter plots, one per oxide, each against silica, for reading how a rock suite evolved. |
| 68 | [Root Locus](../../components/science/root-locus/) | `BuiRootLocus` | Derived | [Science](../../components/science/) | 12 | The paths the closed-loop poles take across the complex plane as the feedback gain is turned up. |
| 69 | [Radiation Pattern](../../components/science/radiation-pattern/) | `BuiRadiationPattern` | Derived | [Science](../../components/science/) | 10 | How strongly an antenna sends or hears in each direction, drawn as a polar plot in decibels. |
| 70 | [Quiver](../../components/science/quiver/) | `BuiQuiver` | Derived | [Science](../../components/science/) | 11 | A grid of little arrows showing which way a field points and how hard it pushes at each spot. |
| 71 | [Hodograph](../../components/science/hodograph/) | `BuiHodograph` | Derived | [Science](../../components/science/) | 10 | The tip of a wind vector traced from the ground upward, drawn on rings of speed around calm. |
| 72 | [Smith Chart](../../components/science/smith-chart/) | `BuiSmithChart` | Derived | [Science](../../components/science/) | 10 | Every possible impedance squeezed inside one circle, so matching an antenna becomes a walk instead of an algebra proble… |
| 73 | [Eye Diagram](../../components/science/eye-diagram/) | `BuiEyeDiagram` | Derived | [Science](../../components/science/) | 10 | A bit stream folded onto itself so thousands of transitions can be judged at once by how open the gap in the middle is. |
| 74 | [Sequence Logo](../../components/diagram/sequence-logo/) | `BuiSequenceLogo` | Derived | [Diagram](../../components/diagram/) | 10 | Stacks of letters whose height says how conserved each position of a set of aligned sequences is. |
| 75 | [Ternary](../../components/earth/ternary/) | `BuiTernary` | Derived | [Earth & Lab](../../components/earth/) | 10 | Three parts that add up to a whole, plotted as a point inside a triangle. |
| 76 | [Ternary Contour](../../components/earth/ternary-contour/) | `BuiTernaryContour` | Derived | [Earth & Lab](../../components/earth/) | 10 | A colour map and contour lines over every possible three-part mixture, for a property you can compute but not afford to… |
| 77 | [Piper](../../components/earth/piper/) | `BuiPiper` | Derived | [Earth & Lab](../../components/earth/) | 10 | Six ions, three plots and one diamond: the fingerprint of a water sample, and a map of what it has mixed with. |
| 78 | [Stüve](../../components/earth/stuve/) | `BuiStuve` | Derived | [Earth & Lab](../../components/earth/) | 10 | A weather balloon’s temperature and dew point against pressure, on a grid where dry air rises along straight lines. |
| 79 | [Tephigram](../../components/earth/tephigram/) | `BuiTephigram` | Derived | [Earth & Lab](../../components/earth/) | 10 | A sounding on a grid of temperature against entropy, where equal areas stand for equal energy. |
| 80 | [Choropleth](../../components/earth/choropleth/) | `BuiChoropleth` | Derived | [Earth & Lab](../../components/earth/) | 10 | A map with each region filled in a colour that stands for its value. |

