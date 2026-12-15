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

import '../../core/bui_chart_catalog_models.dart';

/// Documentation metadata for `#6` `flame-graph` (`BuiFlameGraph`).
const BuiChartDocSpec kFlameGraphDoc = BuiChartDocSpec(
  tagline:
      'A profile drawn as stacked boxes: width is time spent, height is call depth, and the wide ones are your problem.',
  summary:
      'Brendan Gregg invented the flame graph around 2011 to turn thousands of stack samples into a single picture of where CPU time, wall time, or memory goes. Shared stack prefixes merge, each callee stacks atop its caller, and width encodes sample share so hot paths become wide plateaus.',
  anatomy:
      'Horizontal width encodes cumulative sample share; vertical rows show stack depth; uncovered horizontal space on a parent frame represents self time; optional Top Table, Call Tree, and Sandwich callers/callees panes provide exact tabular and bidirectional inspection.',
  useWhen: <String>[
    'You need to find where a program spends CPU time, wall time, memory or allocations from stack samples.',
    'You want to compare two builds with a differential profile colouring relative regressions and speedups.',
    'The profile has hundreds of thousands of samples and needs interactive zoom into hot subtrees.',
    'A flat top table is not enough because you need to know who called the expensive function and what it called.',
  ],
  avoidWhen: <String>[
    'You have measurements over time rather than stack samples — use Trend or Time Series.',
    'The hierarchy is a set of static categories with sizes — Icicle or Sunburst is a closer fit.',
    'The profile has very few samples (e.g. 40 samples), where widths mostly reflect sampling noise.',
  ],
  reading: <String>[
    'Read width first: it is the share of the profile that includes a function and its callees. Height is depth, not cost.',
    'Look for wide boxes with nothing on top of them — that uncovered span is self time and usually the real hot spot.',
    'Click a frame to focus on it or open the Sandwich view to see all callers and callees across the profile.',
  ],
  tips: <String>[
    'Width is not self time: check what sits above a wide frame before optimising it.',
    'Left-to-right sibling order is not a timeline — do not read chronological sequence into the horizontal axis.',
    'Construct BuiProfile once and pass it or wrap it in a ValueListenable rather than re-parsing folded text every build.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Layout from samples & self time',
      formula: 'self_n = v_n - sum_{c in children(n)} v_c',
      note:
          'Each node starts where its previous sibling ends (or at its parent start) and spans v_n / T of the total width.',
    ),
    BuiChartMathBlock(
      name: 'Differential profile share delta',
      formula: 'Delta = clamp(100 * (p_r - p_l) / p_l, -100, 100)',
      note:
          'Compares percentage shares p_l and p_r across baseline and comparison runs so unequal capture durations stay comparable.',
    ),
  ],
  story: BuiChartStory(
    who: 'Brendan Gregg',
    year: '2011',
    body:
        'Invented while investigating a production performance issue at Joyent: merging identical stack prefixes turned tens of thousands of unreadable stack traces into an interactive skyline where a single misplaced regex compilation inside a tight loop stood out immediately as a 71% plateau.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'icicle',
      why:
          'The same block layout hanging downward from root at top for non-stack hierarchies.',
    ),
    BuiChartRelatedRef(
      slug: 'sunburst',
      why: 'A radial hierarchy of sizes on concentric rings for shallow trees.',
    ),
    BuiChartRelatedRef(
      slug: 'traces',
      why:
          'When you have individual timed requests across services on a real clock.',
    ),
  ],
);

/// Documentation metadata for `#14` `traces` (`BuiTraces`).
const BuiChartDocSpec kTracesDoc = BuiChartDocSpec(
  tagline: 'One request, drawn as nested bars across every service it touched.',
  summary:
      'A distributed trace waterfall records each unit of work across microservices as a timed span with parent causality, descending from Google Dapper, Zipkin, Jaeger, and OpenTelemetry.',
  anatomy:
      'Left tree column shows indented service and operation names; right timeline places span bars on a shared microsecond clock with critical-path highlights, overview minimap zoom, filter chips, and inline expandable span attribute/log/exception cards.',
  useWhen: <String>[
    'You are chasing latency across multiple services and need to see where time went in a specific request.',
    'You have Jaeger or OpenTelemetry OTLP JSON exports to inspect directly via BuiTrace.fromJaegerJson or fromOtlpJson.',
    'You want to separate active work from waiting using the backward-walk Critical Path highlight and filter.',
    'You are debugging distributed failures and want tags, events, process attributes, and stack traces in context.',
  ],
  avoidWhen: <String>[
    'You want latency distributions across thousands of requests — use Histogram or Heatmap.',
    'You want aggregated service-to-service topology independent of one request — use Node Graph.',
    'You want in-process CPU sample breakdowns rather than timed RPC spans — use Flame Graph.',
  ],
  reading: <String>[
    'Read the header for root operation, total duration, service/span counts, and the first-error alert banner.',
    'Scan bars top-to-bottom: staircase steps indicate sequential blocking calls; vertically aligned bars run in parallel.',
    'Toggle Critical Path to isolate spans whose speedup would directly shorten total end-to-end latency.',
  ],
  tips: <String>[
    'Clock skew between hosts can make child spans appear slightly outside parent bounds.',
    'Spans with a start timestamp of 0 are ignored during trace construction.',
    'Drag horizontally on the overview minimap or timeline ruler to zoom into dense microsecond bursts.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Timeline span projection',
      formula:
          'x_s = W * (t_s - w_0) / (w_1 - w_0),  l_s = W * d_s / (w_1 - w_0)',
      note:
          'Maps microsecond start t_s and duration d_s onto visible window [w_0, w_1].',
    ),
    BuiChartMathBlock(
      name: 'Critical path backward walk',
      formula: 'T = max_s(t_s + d_s) - min_s(t_s)',
      note:
          'Walks backward from root end into the latest-finishing valid child clipped to its parent interval.',
    ),
  ],
  story: BuiChartStory(
    who: 'Sigelman et al. (Google Dapper)',
    year: '2010',
    body:
        'Google’s Dapper paper standardized causal span trees across distributed RPCs, enabling engineers to spot sequential N+1 call loops inside a single slow request within seconds.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'node-graph',
      why: 'Shows the aggregated call topology and health of the whole system.',
    ),
    BuiChartRelatedRef(
      slug: 'flame-graph',
      why: 'Shows sampled CPU/memory call stacks within a single process.',
    ),
    BuiChartRelatedRef(
      slug: 'gantt',
      why:
          'Draws planned task schedules rather than recorded distributed spans.',
    ),
  ],
);

/// Documentation metadata for `#15` `node-graph` (`BuiNodeGraph`).
const BuiChartDocSpec kNodeGraphDoc = BuiChartDocSpec(
  tagline:
      'Services as circles, calls as arrows, and the health of each one drawn around its edge.',
  summary:
      'Ported from Grafana’s Node Graph panel, each node displays primary and secondary metrics inside a circle surrounded by proportional health arcs, connected by directed call arrows in layered, force-directed, or sortable grid layouts.',
  anatomy:
      'Circular service nodes with clockwise perimeter health arcs and dual stats; directed solid/dashed arrows with hover stat pills; top-right zoom & layout controls; node-limit frontier markers for large topologies.',
  useWhen: <String>[
    'You want to see how services depend on each other alongside request rate and error share in one map.',
    'You are triaging an incident where a red error arc and incoming arrows immediately point to the failing downstream.',
    'Your data forms a dependency graph, pipeline DAG, or lineage network.',
  ],
  avoidWhen: <String>[
    'You are inspecting one timed request — use Traces.',
    'Edge widths must strictly conserve flow volume — use Sankey.',
    'A few groups have dense bidirectional matrix flows — use Chord Diagram or Sankey Matrix.',
  ],
  reading: <String>[
    'In Layered layout, roots sit on the left and calls flow rightward across hop columns.',
    'Scan node perimeters first: segmented green/red arcs show success vs error share before reading numbers.',
    'Hover any node or edge to dim non-neighbours and reveal call latency/rate pills; click for detail popovers.',
  ],
  tips: <String>[
    'Perimeter arc values represent fractions in [0, 1] summing to at most 1.0.',
    'When node count exceeds nodeLimit, frontier subgraphs collapse into clickable "+N nodes" markers.',
    'In Grid mode, click an arc item in the bottom legend to sort nodes by that metric.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Sugiyama longest-path layering & barycenter ordering',
      formula:
          'L(v) = max_{u in pred(v)} (L(u) + 1),  key(v) = mean_{u in N(v)} order(u)',
      note:
          'Cycles are temporarily reversed via DFS, nodes are placed in longest-path columns, and 12 alternating sweeps reduce edge crossings.',
    ),
    BuiChartMathBlock(
      name: 'Perimeter health arcs',
      formula: 'sweep_i = 360 deg * a_i,  sum_i a_i <= 1',
      note: 'Drawn clockwise starting from 12 o’clock.',
    ),
  ],
  story: BuiChartStory(
    who: 'Kozo Sugiyama & Grafana Labs',
    year: '1981 / 2020',
    body:
        'Combines Sugiyama’s layered digraph drawing with Grafana’s operational telemetry rings so live architecture maps reflect real traffic and error rates instead of stale whiteboard diagrams.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'traces',
      why:
          'Inspects a single request across time rather than aggregated topology.',
    ),
    BuiChartRelatedRef(
      slug: 'sankey',
      why: 'Encodes conserved flow magnitudes in ribbon widths.',
    ),
    BuiChartRelatedRef(
      slug: 'chord-diagram',
      why: 'Compares dense bidirectional flows among a compact set of groups.',
    ),
  ],
);

/// Documentation metadata for `#46` `sankey` (`BuiSankey`).
const BuiChartDocSpec kSankeyDoc = BuiChartDocSpec(
  tagline:
      'Nodes joined by ribbons whose width is the amount that flows between them.',
  summary:
      'Named after Captain Matthew Sankey’s 1898 steam-engine efficiency diagram, Sankey charts conserve flow width from sources on the left to sinks on the right so dominant paths and losses stand out immediately.',
  anatomy:
      'Vertical node bars arranged in justified topological columns, joined by smooth cubic S-curve ribbons scaled by a single global pixels-per-unit factor.',
  useWhen: <String>[
    'You want to show where a conserved quantity goes: money through a budget, energy through a grid, or traffic through pages.',
    'Losses and splits across stages are central to the story.',
    'Flows form a directed acyclic graph from sources to sinks.',
  ],
  avoidWhen: <String>[
    'Flows contain cycles or bidirectional pairs — use Chord Diagram.',
    'You need exact numerical lookup across many source-target pairs — use Sankey Matrix.',
    'Data consists of per-item multi-stage categorical trajectories — use Alluvial.',
  ],
  reading: <String>[
    'Read left to right from sources to justified sinks.',
    'Compare ribbon widths (never lengths or slopes): one scale factor governs the entire canvas.',
    'Hover a node or ribbon to inspect exact flow totals and dim unrelated paths.',
  ],
  tips: <String>[
    'Nodes are matched by name across rows; use distinct stage names if stages represent separate steps.',
    'Ribbon color inherits from its source node.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Node throughput & global width scale',
      formula:
          'f(n) = max(sum_{e->n} v_e, sum_{n->e} v_e),  k = min_c (H - (n_c - 1)p) / sum_{n in c} f(n)',
      note:
          'Six alternating relaxation sweeps align connected nodes vertically and resolve column overlaps.',
    ),
  ],
  story: BuiChartStory(
    who: 'Captain Matthew H. P. R. Sankey',
    year: '1898',
    body:
        'Introduced in the Minutes of Proceedings of the Institution of Civil Engineers to contrast useful work against waste heat in steam engines, building on Charles Minard’s 1869 flow band maps.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'alluvial',
      why:
          'Follows categorical cohorts across ordered stages coloured by origin.',
    ),
    BuiChartRelatedRef(
      slug: 'sankey-matrix',
      why:
          'Replaces crossing ribbons with an exact grid of area-scaled squares and depleting row bands.',
    ),
    BuiChartRelatedRef(
      slug: 'sankey-funnel',
      why:
          'Specialises flow layout for multi-channel conversion funnels with explicit drop-off sinks.',
    ),
  ],
);

/// Documentation metadata for `#47` `sankey-matrix` (`BuiSankeyMatrix`).
const BuiChartDocSpec kSankeyMatrixDoc = BuiChartDocSpec(
  tagline:
      'A grid of squares sized by value, with a shrinking band behind each row showing how its total is spent as you move across.',
  summary:
      'Pairs a crossover-free origin-by-destination matrix of area-proportional squares with depleting horizontal flow bands and column-total header bars.',
  anatomy:
      'Source labels on the left, destination labels and total bars along the top, cell squares scaled by square root of value, and a pale row flow band narrowing left-to-right as each cell spends part of the row total.',
  useWhen: <String>[
    'You want a two-sided flow diagram where readers can compare exact numbers across rows and columns without crossing ribbons.',
    'Many source-target pairs are populated and a traditional Sankey would tangle.',
  ],
  avoidWhen: <String>[
    'Flows pass through three or more sequential stages — use Alluvial or Sankey.',
    'Colour-only encoding without flow depletion bands suffices — use Heatmap.',
  ],
  reading: <String>[
    'Read across a row to see where an origin spends its total; square area encodes flow magnitude.',
    'Watch the pale band behind each row narrow as flow is allocated across columns.',
    'Click legend entries to hide/isolate rows and dynamically rescale the remaining matrix.',
  ],
  tips: <String>[
    'Square side grows with sqrt(value) so visual area remains strictly proportional to value.',
    'Hover any square for exact shares of its row, column, and grand total.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Area-proportional cell square & depleting band',
      formula:
          's_{ij} = c * sqrt(v_{ij} / max_{kl} v_{kl}),  remaining_i(j) = R_i - sum_{k <= j} v_{ik}',
      note:
          'Row totals R_i, column totals C_j, and grand total T recompute automatically when legend series toggle.',
    ),
  ],
  story: BuiChartStory(
    who: 'Hybrid Flow-Matrix Visualization',
    year: '2014',
    body:
        'Developed to bridge executive Sankey overviews and financial crosstabs so procurement and traffic analysts can read exact pair amounts without losing sight of row-level budget depletion.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'sankey',
      why: 'Uses continuous ribbons across arbitrary multi-hop stages.',
    ),
    BuiChartRelatedRef(
      slug: 'heatmap',
      why: 'Encodes matrix magnitudes by colour tone rather than square area.',
    ),
  ],
);

/// Documentation metadata for `#48` `treemap-force` (`BuiTreemapForce`).
const BuiChartDocSpec kTreemapForceDoc = BuiChartDocSpec(
  tagline:
      'A treemap of groups, with each group’s items drawn as circles that cluster by their links.',
  summary:
      'Combines Bruls-Huizing-van Wijk squarified treemap cells for group totals with a bounded spring-and-collision force simulation of linked item circles inside each group pen.',
  anatomy:
      'Outer squarified group rectangles sized by summed group value; inner circles sized by within-group share; straight weighted link lines pulling coupled nodes toward shared borders.',
  useWhen: <String>[
    'Items belong to groups with meaningful total sizes AND individual items have cross-group or intra-group dependency links.',
    'You want to spot cross-team or cross-module coupling without sacrificing treemap space efficiency.',
  ],
  avoidWhen: <String>[
    'Items have no links — use Sunburst or a plain categorical chart.',
    'Groups contain hundreds of tiny items without aggregation.',
  ],
  reading: <String>[
    'Compare outer rectangle areas first to judge group totals.',
    'Compare circle sizes within each group pen, then trace lines crossing cell borders to spot inter-group dependencies.',
    'Click legend items to hide groups and repack remaining cells.',
  ],
  tips: <String>[
    'BuiForceLink source and target index into data.rows in input order.',
    'Tune distance and iterations to control cluster tightness.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Squarified aspect ratio & bounded spring step',
      formula:
          'A_g = (G_g / sum_h G_h) * W * H,  Delta = 0.3 * alpha * k * (d - (r_a + r_b + dist)) / d',
      note:
          'Initialised on a deterministic golden-angle spiral and clamped to each group pen on every tick.',
    ),
  ],
  story: BuiChartStory(
    who: 'Bruls, Huizing & van Wijk + Force-in-a-Box',
    year: '2000 / 2011',
    body:
        'Unites squarified treemaps (2000) with Force-in-a-Box group-constrained network layouts (Rodgers, Dwyer & Marriott) so microservice ownership and cross-team call pressure appear in a single view.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'node-graph',
      why:
          'Focuses on directed call topology and health rings without area-sized group pens.',
    ),
    BuiChartRelatedRef(
      slug: 'sunburst',
      why:
          'Shows nested multi-level hierarchies when item-to-item links are absent.',
    ),
  ],
);

/// Documentation metadata for `#52` `alluvial` (`BuiAlluvial`).
const BuiChartDocSpec kAlluvialDoc = BuiChartDocSpec(
  tagline:
      'Follow groups of items through several stages, one coloured band per origin.',
  summary:
      'Popularised by Rosvall and Bergstrom (2010), an alluvial diagram aggregates item-level stage categories into multi-column ribbons that retain their first-stage origin colour all the way across.',
  anatomy:
      'Named stage columns from left to right; stacked category bars sized by item count or weight; smooth cubic ribbons tinted by each cohort’s stage-1 category.',
  useWhen: <String>[
    'You have one record per item/cohort with categorical states across 2 to 5 ordered stages.',
    'You want to see both where cohorts start and how they redistribute across subsequent steps.',
  ],
  avoidWhen: <String>[
    'Data is already a free-form source-target link table — use Sankey.',
    'Any stage has dozens of tiny categories without grouping into "Other".',
  ],
  reading: <String>[
    'Pick a colour in the leftmost column and follow its ribbons rightward to see where that starting cohort lands.',
    'Crossing fat ribbons highlight major category transitions; level ribbons show stability.',
  ],
  tips: <String>[
    'Stage order follows the stages list order; put your anchor cohort variable first to colour bands by it.',
    'Omit value to count each row as 1, or supply value for pre-aggregated cohort counts.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Origin-keyed cohort aggregation & smoothstep ribbon',
      formula:
          'L(a, b, o) = sum_{i : (c_{i,s}, c_{i,s+1}, c_{i,1}) = (a,b,o)} w_i',
      note:
          'Preserves origin identity o across intermediate stage transitions.',
    ),
  ],
  story: BuiChartStory(
    who: 'Martin Rosvall & Carl T. Bergstrom',
    year: '2010',
    body:
        'Introduced in PLOS ONE ("Mapping Change in Large Networks") to reveal structural cluster transitions across time slices using origin-coloured flow bands.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'sankey',
      why:
          'Takes pre-built source/target links across arbitrary DAG topologies.',
    ),
    BuiChartRelatedRef(
      slug: 'sankey-funnel',
      why:
          'Tracks monotonically shrinking multi-channel conversion steps with explicit drop-off sinks.',
    ),
  ],
);

/// Documentation metadata for `#53` `sankey-funnel` (`BuiSankeyFunnel`).
const BuiChartDocSpec kSankeyFunnelDoc = BuiChartDocSpec(
  tagline:
      'A conversion funnel fed by several channels, with the leak at every step drawn as its own band.',
  summary:
      'Combines multi-channel entry cohorts on the left with sequential conversion stages across the middle and per-stage drop-off sinks peeling downward in each channel’s colour.',
  anatomy:
      'Entry channel nodes in column 0, shared conversion stage nodes in columns 1..K, continuing ribbons, and optional "Dropped after <stage>" sink nodes collecting step-by-step attrition.',
  useWhen: <String>[
    'Multiple acquisition channels or devices feed a shared multi-step funnel and you need to see which channel leaks at which step.',
    'Flat conversion percentage tables hide absolute volume vs drop-off magnitude.',
  ],
  avoidWhen: <String>[
    'Only a single channel exists and drop-off bands are unnecessary — use Funnel.',
    'Counts are non-monotonic cohorts rather than nested funnel steps.',
  ],
  reading: <String>[
    'Compare leftmost channel heights for entry volume.',
    'Inspect "Dropped after" boxes at each step: a box dominated by one colour pinpoints a channel-specific bottleneck.',
  ],
  tips: <String>[
    'Stage counts are automatically clamped to be non-negative and non-increasing per channel.',
    'Set drops: false to show only surviving flows.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Monotonic stage clamping & step loss',
      formula:
          'r(c, k) = max(0, min(n(c, k), r(c, k - 1))),  loss(c, k) = r(c, k - 1) - r(c, k)',
      note:
          'Guarantees conservation between continuing flow and drop-off sinks at every step k >= 1.',
    ),
  ],
  story: BuiChartStory(
    who: 'Captain Sankey & Growth Analytics',
    year: '1898 / 2015',
    body:
        'Applies Sankey’s waste-heat loss branches directly to product conversion funnels so lost users become visible colored bands rather than silent bar shrinkage.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'funnel',
      why:
          'Simpler single-series conversion bars when entry channels are not split.',
    ),
    BuiChartRelatedRef(
      slug: 'alluvial',
      why:
          'General categorical transitions when items switch categories rather than dropping out.',
    ),
  ],
);

/// Documentation metadata for `#54` `dendrogram` (`BuiDendrogram`).
const BuiChartDocSpec kDendrogramDoc = BuiChartDocSpec(
  tagline:
      'A tree that shows which rows are most alike, built by repeatedly merging the two closest groups.',
  summary:
      'Performs agglomerative hierarchical clustering directly on row feature vectors using Euclidean distance and Lance-Williams linkage updates (Single, Complete, Average, or Ward), colouring subtrees below any chosen cluster cut.',
  anatomy:
      'Labelled leaves along the categorical axis; orthogonal U-shaped merge brackets positioned at exact merge distance heights; neutral links above the cut and categorical cluster colours below.',
  useWhen: <String>[
    'You want to discover natural groupings among rows without committing to k in advance.',
    'You want to compare Single, Complete, Average, and Ward linkages on multivariate items.',
  ],
  avoidWhen: <String>[
    'Features have wildly different unnormalised units — rescale features first.',
    'Row count is in the thousands where labels cannot fit and O(n^3) clustering is unsuitable.',
  ],
  reading: <String>[
    'Trace two leaves to their lowest common U-bracket: lower join height means greater similarity.',
    'Look for long vertical (or horizontal) stretches without merges to identify clean cluster cuts.',
  ],
  tips: <String>[
    'Only join height encodes similarity; adjacent leaf order does not imply closeness across separate subtrees.',
    'Set horizontal: true when leaf labels are long country, city, or species names.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Euclidean distance & Lance-Williams Ward update',
      formula:
          'd^2_Ward = ((n_A + n_C) d^2_{AC} + (n_B + n_C) d^2_{BC} - n_C d^2_{AB}) / (n_A + n_B + n_C)',
      note:
          'Supports Single (min), Complete (max), Average (UPGMA), and Ward variance-minimising linkage.',
    ),
  ],
  story: BuiChartStory(
    who: 'Sokal & Michener / Joe H. Ward Jr.',
    year: '1958 / 1963',
    body:
        'Born in numerical taxonomy and generalized by Ward’s minimum-variance criterion and Lance & Williams’ unified recurrence (1967).',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'heatmap',
      why:
          'Displays the underlying feature matrix values alongside clustered rows.',
    ),
    BuiChartRelatedRef(
      slug: 'icicle',
      why:
          'Renders known size hierarchies rather than distance-discovered cluster trees.',
    ),
    BuiChartRelatedRef(
      slug: 'parallel-coordinates',
      why: 'Shows per-feature profiles across grouped items.',
    ),
  ],
);

/// Documentation metadata for `#55` `icicle` (`BuiIcicle`).
const BuiChartDocSpec kIcicleDoc = BuiChartDocSpec(
  tagline:
      'A tree drawn as stacked rows of blocks, root at the top, each block as wide as the value it holds.',
  summary:
      'Described by Kruskal and Landwehr (1983), an icicle plot places the root across the full width at the top and hangs children downward in aligned level rows proportional to value, supporting click-to-zoom and search.',
  anatomy:
      'Top-down level rows of uniform height where horizontal width encodes share of the active root; optional search and reset header bar; hover tooltips and click context menu.',
  useWhen: <String>[
    'You have a tree with sizes (disk usage, allocator bytes, compiler phases, query plans) and want root-at-top orientation.',
    'The hierarchy is deep or irregular and readers want width comparisons across branches at the same depth.',
  ],
  avoidWhen: <String>[
    'You need Top Table, Call Tree, Sandwich view, or differential profile comparison — use Flame Graph.',
    'The hierarchy is shallow and compact area packing is preferred — use Treemap Force or Sunburst.',
  ],
  reading: <String>[
    'Start at the root row on top and scan downward row-by-row; wide columns reaching deep rows pinpoint heavy branches.',
    'Click any block to focus/zoom it to full width; double-click or press Reset to return to the root.',
  ],
  tips: <String>[
    'Width (not area) encodes magnitude because all depth rows share uniform height.',
    'Enable header: true to add live text search and one-click reset.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Top-down partition width',
      formula: 'w(v) = W * T(v) / T(root),  y(v) = depth(v) * h',
      note:
          'Any gap beneath a parent row represents the parent’s own self value S(v).',
    ),
  ],
  story: BuiChartStory(
    who: 'Joseph B. Kruskal & James M. Landwehr',
    year: '1983',
    body:
        'Published in The American Statistician ("Icicle Plots: Better Displays for Hierarchical Clustering") and later adopted across disk-space analyzers and build profilers.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'flame-graph',
      why:
          'Adds Top Table, Call Tree, Sandwich callers/callees, and differential profiles.',
    ),
    BuiChartRelatedRef(
      slug: 'sunburst',
      why: 'Wraps the same partition hierarchy into concentric rings.',
    ),
    BuiChartRelatedRef(
      slug: 'treemap-force',
      why: 'Packs groups into area-proportional rectangles with network links.',
    ),
  ],
);
