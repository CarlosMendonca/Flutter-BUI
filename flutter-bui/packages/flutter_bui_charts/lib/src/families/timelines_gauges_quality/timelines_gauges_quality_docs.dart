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

/// Editorial documentation for `#5` `state-timeline` (`website/src/data/charts/state-timeline.ts`).
const BuiChartDocSpec kStateTimelineDoc = BuiChartDocSpec(
  tagline:
      'One lane per thing, with coloured blocks showing which state it was in and for how long.',
  summary:
      'Some data is not a number: a service is healthy, degraded, or down; a machine is idle, running, or faulted; a feature flag is on or off. '
      'A state timeline drops the numeric Y axis and plots one lane per component with coloured duration blocks running left to right across time.',
  anatomy:
      'Blocks are constructed from timestamped samples, merging neighbouring samples that resolve to the same state into a single continuous bar, '
      'with configurable missing-value gaps (`spanNulls`), silence timeouts (`insertNulls`), pagination (`perPage`), and interactive zoom.',
  useWhen: <String>[
    'The data is categorical over time: up/down, running/idle, 200/404/500, on/off.',
    'You have a number that represents a discrete threshold band, such as CPU in normal, high, and critical levels.',
    'You want to compare many lanes at once and spot correlated state transitions.',
    'How long each state lasted matters, not just how often it occurred.',
  ],
  avoidWhen: <String>[
    'Each sample is a separate scheduled result where every check matters — use Status History instead.',
    'You care about the continuous shape of a numeric signal — use Trend or Time Series.',
    'There are more than about eight distinct states, making colours hard to distinguish.',
    'You need exact tabular durations rather than visual timeline proportions.',
  ],
  reading: <String>[
    'Scan each lane for its dominant colour — that is the normal operating state, and everything else is an exception.',
    'Look for vertical alignment across lanes: blocks changing at the same timestamp usually share a root cause.',
    'Note thin repeating slivers, which reveal flapping services.',
    'Hover for exact state, start timestamp, and duration, or drag across lanes to zoom in time.',
  ],
  tips: <String>[
    'Share one `BuiValueMappings` instance across lanes so the legend lists each state once.',
    'Missing samples leave a gap by default; set `spanNulls` if null means no change, or `insertNulls` if silence implies a timeout.',
    'Turn `mergeValues: false` when every sample represents a discrete event.',
    'Enable in-block value labels (`showValue`) so readers do not rely on colour alone.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Samples to segments',
      formula:
          'segment_m = [t_a, t_b),   K(s_a) = K(s_{a+1}) = ... = K(s_{b-1}) != K(s_b)',
      note:
          'Two samples belong to the same state when their resolved mapping, threshold step, or value key K(s) matches.',
    ),
    BuiChartMathBlock(
      name: 'Gaps and silence timeouts',
      formula: 'end = t_{i-1} + tau   if t_i - t_{i-1} > tau',
      note:
          'Null values close the open segment unless bridged by spanNulls; insertNulls closes segments after silence tau.',
    ),
  ],
  story: BuiChartStory(
    who: 'Seven red slivers (Tallinn)',
    year: 'Operations',
    body:
        'An on-call engineer investigating intermittent 90-second checkout degradations plotted checkout, database, payment gateway, and cache lanes on a shared StateTimeline. '
        'Seven 40-second red slivers on the cache lane lined up immediately before every amber block on checkout, revealing an autoscaler recycling cache nodes on brief memory spikes.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'status-history',
      why:
          'When each sample is a result and neighbours should stay as separate cells.',
    ),
    BuiChartRelatedRef(
      slug: 'gantt',
      why:
          'When blocks are planned tasks with start and end dates rather than observed states.',
    ),
    BuiChartRelatedRef(
      slug: 'heatmap',
      why: 'When you have counts or distributions instead of discrete states.',
    ),
    BuiChartRelatedRef(
      slug: 'trend',
      why: 'When the numeric curve matters more than threshold bands.',
    ),
  ],
);

/// Editorial documentation for `#7` `bar-gauge` (`website/src/data/charts/bar-gauge.ts`).
const BuiChartDocSpec kBarGaugeDoc = BuiChartDocSpec(
  tagline:
      'A filled bar for each value against a known range, coloured by how close it is to trouble.',
  summary:
      'Where a bar chart asks how big each item is, a bar gauge asks how full each item is between a known minimum and maximum: disk at 83%, error budget at 12%, or queue depth against capacity.',
  anatomy:
      'Supports three display modes — smooth threshold `gradient`, studio-meter segmented `lcd` cells, and flat `basic` bars with a crisp leading edge — arranged as horizontal rows or vertical columns.',
  useWhen: <String>[
    'Each value has a known capacity or range and you care how full it is.',
    'You are comparing many hosts, disks, or services against shared threshold limits.',
    'Readers need a fast visual verdict (good, warning, critical) before reading exact digits.',
    'You want to reduce each field of a BuiDataFrame to its latest, mean, or peak scalar.',
  ],
  avoidWhen: <String>[
    'Values have no natural maximum — use a plain category chart instead of inventing a cap.',
    'How a metric evolved over time is the story — use Trend or Time Series.',
    'A single metric needs both a target marker and qualitative background bands — use Bullet.',
  ],
  reading: <String>[
    'Check the colour first to see which threshold band a bar has crossed.',
    'Compare bar lengths along the shared `[min, max]` scale across rows or columns.',
    'In Retro LCD mode, count lit cells at a glance from across a room.',
    'Hover any bar for its exact formatted value and fill percentage.',
  ],
  tips: <String>[
    'Use `BuiThresholds.percentage` when thresholds should scale automatically with `min` and `max`.',
    'Set `valueMode: BuiBarValueMode.text` when pale threshold colours reduce label contrast.',
    'Reserve `BuiGaugeColor.palette()` for distinguishing categories, not for good/bad judgements.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Normalized fill length',
      formula: 'f = clamp((v - a) / (b - a), 0, 1),   length = f * E',
      note:
          'Maps value v inside [a, b] onto pixel extent E along either horizontal or vertical tracks.',
    ),
    BuiChartMathBlock(
      name: 'Retro LCD quantization',
      formula: 'n = floor(E / 12),   cell k lit <=> a + (b - a) * (k / n) <= v',
      note:
          'Divides track extent E into discrete ~12 px cells, tinting each cell by the threshold at its own position.',
    ),
  ],
  story: BuiChartStory(
    who: 'Forty-one hosts and a quiet red bar (Valparaiso)',
    year: 'Cluster ops',
    body:
        'After a scratch disk silently hit 100% mid-simulation, a storage administrator replaced a 41-row text table with an LCD BarGauge wall monitor using 70% amber and 85% red thresholds. '
        'Eleven climbing amber bars stood out from the corridor doorway, preventing any further lost runs.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'gauge',
      why: 'One value on a dial when a single metric deserves the whole panel.',
    ),
    BuiChartRelatedRef(
      slug: 'bullet',
      why:
          'One bar with a comparative target marker and qualitative ranges behind it.',
    ),
    BuiChartRelatedRef(
      slug: 'stat',
      why:
          'When you want the headline number large with a sparkline behind it.',
    ),
  ],
);

/// Editorial documentation for `#10` `status-history` (`website/src/data/charts/status-history.ts`).
const BuiChartDocSpec kStatusHistoryDoc = BuiChartDocSpec(
  tagline:
      'A grid with one cell per sample and one row per thing, coloured by the result of each check.',
  summary:
      'Status History renders scheduled checks, CI runs, or periodic totals as a matrix of discrete cells — one row per service or job and one cell per sample — without ever merging neighbours.',
  anatomy:
      'Each sample `(x_i, s_i)` occupies a cell centred on `x_i` sized by `colWidth` and `rowHeight`, coloured via value mappings, thresholds, or continuous schemes, with pagination and drag-to-zoom.',
  useWhen: <String>[
    'Each sample is a discrete check or job outcome (passed, retried, failed).',
    'You want to scan dozens of rows for an anomalous cell or vertical failure stripe.',
    'The count of checks matters, so ten consecutive passes should remain ten distinct cells.',
    'The horizontal axis represents build numbers, test runs, or days of the week.',
  ],
  avoidWhen: <String>[
    'States persist continuously until changed — use State Timeline to merge equal runs.',
    'The continuous trajectory of a number matters — use Trend.',
    'Each row has thousands of samples that would shrink cells below a pixel — use Heatmap.',
  ],
  reading: <String>[
    'Scan across a row for exceptions against its normal baseline colour.',
    'Scan down a column: a vertical stripe of red cells signals a shared incident across rows.',
    'Look for periodic rhythms such as every seventh column or every nightly window.',
    'Hover a cell or enable `BuiTooltipConfig.multi()` to inspect all rows at one sample.',
  ],
  tips: <String>[
    'Adjust `colWidth` and `rowHeight` (`1.0` for a gapless mosaic, `< 1.0` for separated tiles).',
    'Override `mappings` or `thresholds` per `BuiStateRowSpec` when mixing booleans and numeric loads.',
    'Pair colour with short mapped text labels on compact grids for colour-vision accessibility.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Normalized scheme tone',
      formula: 't = clamp((v - v_min) / (v_max - v_min), 0, 1)',
      note:
          'Maps numeric sample v into [0, 1] on the active colour ramp when no mapping overrides it.',
    ),
  ],
  story: BuiChartStory(
    who: 'The Sunday that kept failing (Lagos)',
    year: 'Platform ops',
    body:
        'Replacing 3,100 unread failure emails with a 34-job by 90-day StatusHistory grid immediately exposed a vertical red stripe every seventh cell across eleven jobs: '
        'a 02:00 Sunday database snapshot locking tables for six minutes.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'state-timeline',
      why:
          'When states last until they change and neighbours should merge into blocks.',
    ),
    BuiChartRelatedRef(
      slug: 'heatmap',
      why: 'When cells hold binned counts on a continuous colour scale.',
    ),
    BuiChartRelatedRef(
      slug: 'waffle',
      why: 'When you want a proportional grid of units rather than a history.',
    ),
    BuiChartRelatedRef(
      slug: 'gantt',
      why: 'When rows are planned tasks with explicit start and end times.',
    ),
  ],
);

/// Editorial documentation for `#11` `stat` (`website/src/data/charts/stat.ts`).
const BuiChartDocSpec kStatDoc = BuiChartDocSpec(
  tagline:
      'One big number, how it got there, and whether it has moved since you last looked.',
  summary:
      'The Stat panel reduces each series or DataFrame field to a headline KPI figure sized to fill its tile, paired with threshold or value-mapped colour, optional first-to-last percent change, and an embedded sparkline.',
  anatomy:
      'Automatically adapts each tile across four responsive layouts (`WideChart`, `WideText`, `StackedChart`, `StackedText`) and aligns font sizes across multi-tile grids.',
  useWhen: <String>[
    'You have one headline question per tile: current CPU, orders today, open incidents, or p99 latency.',
    'Viewers read wall monitors from a distance (`backgroundSolid` colour mode).',
    'You want a compact KPI row or grid with directional sparkline context.',
    'Status codes (`200`, `429`, `503`) should map to readable words and colours.',
  ],
  avoidWhen: <String>[
    'Readers need calibrated axes and timestamps on the curve — use Time Series.',
    'The metric must be judged visually against hard min/max dial bounds — use Gauge.',
    'Dozens of items need length-based ranking on a shared baseline — use Bar Gauge.',
  ],
  reading: <String>[
    'Read the headline value first, then check its threshold colour.',
    'Glance at the sparkline for recent trajectory (note each tile auto-scales its own sparkline Y range).',
    'Read the arrow and percentage for first-to-last change over the window.',
  ],
  tips: <String>[
    'Use `BuiPercentChangeColor.inverted` for error rate, latency, or backlog where an increase is bad.',
    'Pick `BuiGaugeReduce.calc(BuiCalc.mean)` or `BuiCalc.max` explicitly when `last` does not tell the whole story.',
    'Set `wideLayout: false` when you always want titles stacked above values regardless of aspect ratio.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Series reduction & percent change',
      formula: 'v = reduce(y_1, ..., y_n),   Delta = ((y_b - y_a) / y_a) * 100',
      note:
          'Reduces finite values via Last, Mean, Max, etc.; Delta compares first finite reading y_a to last finite reading y_b.',
    ),
  ],
  story: BuiChartStory(
    who: 'The dashboard nobody had to open',
    year: 'Support ops',
    body:
        'Replacing an eleven-panel dashboard with four solid-background Stat tiles (open tickets, median first response, aged backlog, and daily volume with inverted change polarity) '
        'cut eight minutes of squinting out of morning stand-up and drove median response times from 41 down to 27 minutes.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'gauge',
      why: 'When the number sits inside a physical or rated min/max range.',
    ),
    BuiChartRelatedRef(
      slug: 'bar-gauge',
      why: 'When comparing many values side by side on a shared linear scale.',
    ),
    BuiChartRelatedRef(
      slug: 'time-series',
      why: 'When the historical curve and its axes are the primary focus.',
    ),
  ],
);

/// Editorial documentation for `#12` `gauge` (`website/src/data/charts/gauge.ts`).
const BuiChartDocSpec kGaugeDoc = BuiChartDocSpec(
  tagline:
      'A value on a dial, between a minimum and a maximum, with the limits marked on the rim.',
  summary:
      'Gauge renders one or more values on a classic 220° horseshoe arc or 360° circular ring, pairing the main value arc with an outer threshold band ring, optional rim labels, segmented ticks, glows, bidirectional neutral anchors, and a smooth sparkline.',
  anatomy:
      'Computes concentric radii from available tile dimensions so rim labels, threshold bands, rounded endcaps, center value/name text, and bottom sparklines never collide.',
  useWhen: <String>[
    'A metric has physical or rated `[min, max]` limits: temperature, pressure, battery, or CPU.',
    'Viewers need to see how much headroom remains before the next threshold band.',
    'Values swing positive and negative around a reference point (`neutral: 0`).',
    'A dashboard highlights a small group of key resource dials.',
  ],
  avoidWhen: <String>[
    'The maximum is arbitrary — an invented 0..1000 dial wastes ink.',
    'Detailed historical variation matters more than current position — use Time Series.',
    'You need to rank twenty or more items accurately — use Bar Gauge.',
  ],
  reading: <String>[
    'Read the fitted center value first, then note the filled arc colour and angle.',
    'Compare the filled tip against the thin outer threshold ring to see distance to warning/critical limits.',
    'When `neutral` is set, observe whether the arc sweeps left (below neutral) or right (above neutral).',
  ],
  tips: <String>[
    'Enable `showThresholdLabels: true` when operators need exact numeric limits printed around the rim.',
    'Keep `segmentCount` at or below ~24 so individual segments stay crisp on compact tiles.',
    'Use `BuiGaugeEffects.all()` sparingly on dark hero displays rather than dense grids.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Arc sweep & neutral point',
      formula:
          'f = clamp((v - a) / (b - a), 0, 1),   start = min(f, f_n) * theta,   len = |f - f_n| * theta',
      note:
          'theta is 220 deg for GaugeShape.gauge (starting at 250 deg) and 360 deg for GaugeShape.circle.',
    ),
  ],
  story: BuiChartStory(
    who: 'A tank, a dial, a Sunday',
    year: 'Brewery cooling',
    body:
        'Four fermentation tanks wired to BUI Gauges over 10..30 °C with rim threshold labels at 14, 18, 21, and 24 °C let a passing brewer catch Tank 3 creeping past 22 °C on a Sunday afternoon, '
        'eliminating spoiled batches for the entire season.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'stat',
      why:
          'When you only need the big number and sparkline without dial geometry.',
    ),
    BuiChartRelatedRef(
      slug: 'bar-gauge',
      why: 'When comparing many items on aligned linear bars.',
    ),
    BuiChartRelatedRef(
      slug: 'bullet',
      why:
          'When you need a compact strip with a target marker and qualitative bands.',
    ),
  ],
);

/// Editorial documentation for `#20` `pareto` (`website/src/data/charts/pareto.ts`).
const BuiChartDocSpec kParetoDoc = BuiChartDocSpec(
  tagline:
      'Bars sorted from biggest to smallest, with a running total that shows where the problem really lives.',
  summary:
      'Named after Vilfredo Pareto and popularized in quality engineering by Joseph Juran, the Pareto chart separates the vital few causes from the trivial many by pairing descending count bars on the left axis with a 0..100% cumulative curve and cutoff line on the right axis.',
  anatomy:
      'Automatically sorts input categories largest-first, plots bars against the left Y scale, overlays a cumulative percentage polyline with point markers against a right-hand 0..100% axis, and draws a dashed horizontal cutoff at `threshold` (default 80%).',
  useWhen: <String>[
    'You have defect counts, downtime minutes, customer complaints, or cost categories and need to prioritize fixes.',
    'You want to demonstrate visually that a handful of causes drive most of the impact.',
    'Categories are discrete, mutually exclusive, and additive.',
  ],
  avoidWhen: <String>[
    'Categories have an inherent order such as months or age brackets — use Histogram or a bar chart.',
    'Values are rates or averages that cannot be summed meaningfully into 100%.',
    'Single incidents are double-counted across multiple overlapping categories.',
  ],
  reading: <String>[
    'Read the tallest bars on the left to identify the largest individual contributors.',
    'Check the slope of the cumulative curve: a steep initial rise confirms a strong vital-few concentration.',
    'Find where the cumulative curve crosses the dashed threshold line — bars to the left form your priority list.',
  ],
  tips: <String>[
    'Weight by cost or lost minutes rather than raw count when rare failures are much more expensive.',
    'Bucket dozens of single-occurrence tail items into an "Other" category to keep labels legible.',
    'Adjust `threshold` (`70`, `80`, `90`, `95`) to match your engineering target.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Cumulative share & cutoff index',
      formula:
          'c_k = 100 * sum_{i=1..k} max(v_(i), 0) / T,   k* = min { k : c_k >= threshold }',
      note:
          'Values v_(1) >= ... >= v_(n) are sorted descending with total T = sum(v_i).',
    ),
  ],
  story: BuiChartStory(
    who: 'Forty-one kinds of wrong',
    year: 'PCB quality',
    body:
        'Plotting 2,300 PCB inspection rejections across 41 defect codes on a Pareto chart showed the cumulative line crossing 80% at bar five. '
        'Focusing Monday engineering reviews on those five causes cut board rejection rates from 6.4% down to 1.8%.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'histogram',
      why:
          'When X is a continuous numeric variable rather than ranked categories.',
    ),
    BuiChartRelatedRef(
      slug: 'control-chart',
      why: 'When checking whether a process is stable over time.',
    ),
    BuiChartRelatedRef(
      slug: 'ishikawa',
      why: 'When brainstorming root-cause branches behind the top Pareto bar.',
    ),
  ],
);

/// Editorial documentation for `#22` `control-chart` (`website/src/data/charts/control-chart.ts`).
const BuiChartDocSpec kControlChartDoc = BuiChartDocSpec(
  tagline:
      'A time series with a centre line and control limits that tell you when a point is more than noise.',
  summary:
      'Walter Shewhart\'s Individuals control chart distinguishes normal common-cause process wobble from special-cause shifts by plotting sequential measurements against a centre line and ±Lσ limits estimated from consecutive moving ranges.',
  anatomy:
      'Plots measurements over X/time with a solid `Centre` line, dashed `UCL` and `LCL` lines (`±3σ` default), optional dotted `±1σ` and `±2σ` Nelson-rule zones, and enlarged red markers on out-of-control points.',
  useWhen: <String>[
    'You monitor sequential measurements (part dimensions, batch yields, job durations, latency) and need an objective rule for when to intervene.',
    'You want to verify whether a process change shifted the mean or reduced variation against historical `center` and `sigma`.',
    'You want to prevent teams from overreacting to ordinary random noise inside the limits.',
  ],
  avoidWhen: <String>[
    'Observations have no sequential order — use Histogram.',
    'Strong seasonal cycles dominate the signal — deseasonalize or chart residuals first.',
    'You are comparing agreement between two instruments — use Bland-Altman.',
  ],
  reading: <String>[
    'Treat ordinary wiggles inside UCL and LCL as expected common-cause variation.',
    'Investigate red out-of-control markers strictly outside the dashed limits.',
    'Watch for sustained runs on one side of the centre line or multiple consecutive points beyond ±2σ zones.',
  ],
  tips: <String>[
    'Lock `center` and `sigma` to a known stable baseline period so a later shift does not inflate its own limits.',
    'Do not confuse statistical control limits (what the process does) with customer specification limits.',
    'Avoid feeding pre-smoothed rolling averages, which shrink consecutive differences and tighten limits artificially.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Moving-range sigma & Shewhart limits',
      formula:
          'MR_bar = (1 / (n - 1)) * sum |x_i - x_{i-1}|,   sigma_hat = MR_bar / 1.128,   UCL/LCL = x_bar +- L * sigma_hat',
      note:
          'Using consecutive moving ranges with d_2 = 1.128 estimates short-term noise without inflating on step shifts.',
    ),
  ],
  story: BuiChartStory(
    who: 'The Thursday that was just Thursday',
    year: 'Delivery ops',
    body:
        'Plotting 90 days of daily median delivery times on a ControlChart showed a 33.1-minute Thursday sitting well inside the 35.2-minute UCL, halting a panic vendor rewrite — '
        'while cleanly catching a genuine river-routing regression three weeks later.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'time-series',
      why:
          'When viewing metrics and annotations without statistical control limits.',
    ),
    BuiChartRelatedRef(
      slug: 'pareto',
      why:
          'To rank which defect categories caused an out-of-control excursion.',
    ),
    BuiChartRelatedRef(
      slug: 'bland-altman',
      why: 'When testing whether two measurement devices agree.',
    ),
  ],
);

/// Editorial documentation for `#23` `bland-altman` (`website/src/data/charts/bland-altman.ts`).
const BuiChartDocSpec kBlandAltmanDoc = BuiChartDocSpec(
  tagline:
      'Plots the difference between two measurement methods against their average, with the limits within which they agree.',
  summary:
      'Introduced by Martin Bland and Douglas Altman in 1986, this plot evaluates whether two instruments, assays, or algorithms agree by plotting each pair\'s difference `A − B` against its mean `(A + B) / 2`, rather than relying on correlation.',
  anatomy:
      'Draws one scatter point per paired sample, a solid horizontal `Bias` line at the mean difference, and two dashed Limits of Agreement at `bias ± z·SD` (`z = 1.96` default for 95% agreement).',
  useWhen: <String>[
    'Comparing a new sensor, clinical device, or estimator against an established method on the same samples.',
    'Quantifying systematic offset (bias) and worst-case disagreement in native measurement units.',
    'Detecting proportional bias or heteroscedastic fan-out across the measurement range.',
  ],
  avoidWhen: <String>[
    'The two variables measure different quantities or units.',
    'Differences are heavily skewed without log/ratio transformation.',
    'Sample count is tiny (fewer than ~15 pairs leaves wide uncertainty on limits).',
  ],
  reading: <String>[
    'Check how far the solid Bias line sits from zero to spot constant over- or under-reading.',
    'Judge whether the vertical span between the two dashed Limits of Agreement is clinically or operationally acceptable.',
    'Inspect cloud shape: a slope indicates proportional bias; a funnel indicates magnitude-dependent noise.',
  ],
  tips: <String>[
    'Pass `aLabel` and `bLabel` so X (`Mean of A and B`) and Y (`A − B`) axes document the subtraction direction clearly.',
    'Use `agreement: 2.58` for 99% limits or `1.645` for one-sided 95% checks.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Mean-difference coordinates & Limits of Agreement',
      formula:
          'm_i = (a_i + b_i) / 2,   d_i = a_i - b_i,   LoA = d_bar +- z * sqrt(sum (d_i - d_bar)^2 / (n - 1))',
      note: 'Default z = 1.96 encloses ~95% of Gaussian method differences.',
    ),
  ],
  story: BuiChartStory(
    who: 'Correlation 0.97, bias eleven',
    year: 'Clinical lab',
    body:
        'Eighty paired haemoglobin samples had r = 0.97 on a scatter plot, yet BlandAltman revealed a −11 g/L bias and a −24 to +2 g/L agreement band that fanned out at high levels — '
        'guiding safe adoption for low-range bedside triage while vendor calibration was updated.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'xy-chart',
      why: 'For pairing raw A-vs-B scatter alongside the difference plot.',
    ),
    BuiChartRelatedRef(
      slug: 'control-chart',
      why:
          'Mean and standard-deviation limits applied to one process over time.',
    ),
    BuiChartRelatedRef(
      slug: 'forest',
      why:
          'Comparing effect estimates and confidence intervals across multiple studies.',
    ),
  ],
);

/// Editorial documentation for `#45` `gantt` (`website/src/data/charts/gantt.ts`).
const BuiChartDocSpec kGanttDoc = BuiChartDocSpec(
  tagline:
      'One horizontal bar per task, positioned by start and end on a shared time axis.',
  summary:
      'Popularized by Henry Gantt (and independently developed earlier by Karol Adamiecki), the Gantt chart lays project tasks, sprints, construction trades, or migration phases onto a shared horizontal timeline so overlaps, handoffs, and slack are immediately visible.',
  anatomy:
      'Places one lane per task in input order, draws half-open `[start, end)` interval bars coloured by `group` (workstream/team) or task `name`, and pairs them with a calendar time axis, interactive legend, and drag-to-zoom.',
  useWhen: <String>[
    'Communicating what runs when across a release plan, sprint, conference, or maintenance window.',
    'Exposing resource contention where multiple tasks overlap on the same dates.',
    'Grouping tasks visually by team, phase, or workstream via colour.',
  ],
  avoidWhen: <String>[
    'Hundreds of fine-grained tasks would compress rows to single pixels — summarize into milestones first.',
    'Complex directed dependency graphs are the main story — use Node Graph or Sankey.',
    'Each lane transitions repeatedly among states over time — use State Timeline.',
  ],
  reading: <String>[
    'Read left and right bar edges against the bottom calendar axis for start, end, and duration.',
    'Scan vertically at any date to see all concurrent work in progress.',
    'Spot gaps (schedule slack) and stacked overlaps (team contention).',
  ],
  tips: <String>[
    'Ensure `start` and `end` use the same units as `xAxis` (epoch milliseconds by default).',
    'Order rows chronologically by `start` to produce the classic cascading waterfall schedule.',
    'Adjust `rowHeight` (`0.3` slim bars to `0.95` dense bars) to match schedule density.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Half-open interval projection',
      formula:
          'x_i = ((s_i - t_min) / (t_max - t_min)) * W,   w_i = ((e_i - s_i) / (t_max - t_min)) * W',
      note: 'Each task occupies [s_i, e_i) linearly across plot width W.',
    ),
  ],
  story: BuiChartStory(
    who: 'The six weeks that were really nine',
    year: 'Warehouse migration',
    body:
        'Lining eleven spreadsheet rows up on a Gantt chart immediately revealed that data migration and integration testing overlapped for two weeks on the same three engineers, '
        'allowing leadership to move cutover to a realistic nine-week schedule that shipped on time.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'state-timeline',
      why:
          'When each lane changes state many times rather than holding one task interval.',
    ),
    BuiChartRelatedRef(
      slug: 'traces',
      why: 'When intervals represent nested spans of a distributed request.',
    ),
    BuiChartRelatedRef(
      slug: 'sankey',
      why:
          'When visualizing flow magnitudes between stages rather than calendar dates.',
    ),
  ],
);
