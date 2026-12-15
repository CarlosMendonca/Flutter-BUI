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

/// Complete editorial documentation specs for all 12 Slice 5 charts, ported
/// from `BUI/website/src/data/charts/<slug>.ts` & `<slug>.json`.
abstract final class CategoryComparisonDocs {
  static const BuiChartDocSpec honeycomb = BuiChartDocSpec(
    tagline:
        'A hexagon per thing, coloured by how it is doing, packed to fill the panel.',
    summary:
        'A rack of servers is a surprisingly hard thing to draw. Each host gets a pointy-top hexagon cell, coloured from your threshold steps, and packed into offset rows so the entire panel is filled without axes to decode.\n\n'
        'Your eye lands on out-of-range cells in a fraction of a second while hexagons tile cleanly with uniform gaps.',
    anatomy:
        'Hexagons in offset rows, coloured by threshold, with the value and name inside when they fit. Missing values are greyed out.',
    useWhen: <String>[
      'You have tens to a few hundred similar things (hosts, pods, sensors, stores) and want the state of the whole set at a glance.',
      'The question is "which ones are out of range?", not "what is the exact value?".',
      'You have natural thresholds, such as good under 80% and bad above, and a colour per step is enough resolution.',
      'You need the layout to adapt to whatever size the panel is: the grid shape recomputes itself.',
    ],
    avoidWhen: <String>[
      'You need to compare values precisely. Colour is a poor measuring tool — use Bar Gauge or Lollipop.',
      'The order of items carries meaning, such as time — use Status History for samples over time.',
      'You have thousands of cells where each becomes a few pixels — use Heatmap instead.',
      'You want to see a distribution — use Histogram.',
    ],
    reading: <String>[
      'Look at the colour field first. A mostly uniform panel is good news; ask which cells stand out.',
      'Find the outliers. Order is data order, so sort your data (by region, rack, or value) if you want outliers to cluster.',
      'Read the labels where they fit: the value on top and the name below. Hover smaller cells for full details.',
      'Grey cells have no finite value — treat non-reporting hosts separately from healthy ones.',
    ],
    tips: <String>[
      'Data order is layout order: cells fill left to right, row by row.',
      'Odd rows shift right by half a cell, so vertical alignment does not imply a shared column.',
      'Resizing reflows the grid unless columns is fixed explicitly.',
      'Default thresholds are good below 80 and bad above; invert them for metrics like free disk or battery.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Packing hexagons into a rectangle',
        formula:
            r'R(c) = \min\!\left(\frac{W}{\sqrt{3}\,(c + \tfrac12)},\; \frac{H}{1.5\,r + 0.5}\right), \quad r = \lceil n/c \rceil',
        note:
            'Tries every column count c from 1 to n (unless fixed via columns) and chooses the c that maximizes circumradius R.',
      ),
      BuiChartMathBlock(
        name: 'Percentage thresholds',
        formula: r'\text{threshold}(p\%) = a + \frac{p}{100}\,(b - a)',
        note:
            'Percentage threshold steps map across [min, max] (0..100 by default); non-finite values render in 40% neutral grey.',
      ),
    ],
    story: BuiChartStory(
      who: 'Two hundred and eleven smoke detectors',
      year: 'Cold-storage fleet',
      body:
          'Rosalind replaced a 211-row morning temperature spreadsheet across cold-storage warehouses with a HoneyComb wall monitor sorted by site and thresholded at -18°C and -15°C. On the second night a stuck defrost cycle lit a three-cell amber-red patch in warehouse four at -14.2°C, letting the shift supervisor reset it immediately instead of discovering it a day late.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'status-history',
        why: 'When you need the state of each item over time, not just now.',
      ),
      BuiChartRelatedRef(
        slug: 'waffle',
        why:
            'When you need to count units that make up a share, not diagnose individual items.',
      ),
      BuiChartRelatedRef(
        slug: 'bar-gauge',
        why: 'When values need to be compared by length rather than colour.',
      ),
    ],
  );

  static const BuiChartDocSpec ishikawa = BuiChartDocSpec(
    tagline:
        'A fishbone diagram: one problem at the head, its possible causes sorted onto bones.',
    summary:
        'Named after Kaoru Ishikawa, who popularised it in the 1960s for factory-floor root-cause analysis. The effect sits in the head box on the right, the central spine runs into it, angled bones represent cause categories, and horizontal ribs list specific candidate causes.\n\n'
        'It does not count or weight causes — it organizes hypotheses so teams can see both crowded theories and neglected categories.',
    anatomy:
        'Central horizontal spine ending in an arrowhead and head effect box, with the first half of categories angled above the spine and the remainder below, each carrying evenly spaced horizontal cause ribs.',
    useWhen: <String>[
      'You are brainstorming causes of one specific measurable problem with a team.',
      'You need a shared picture for an incident post-mortem or 6M/8P quality review.',
      'You want a record of what was considered, where empty or sparse bones highlight blind spots.',
    ],
    avoidWhen: <String>[
      'You already have occurrence counts for each cause — use Pareto to rank the vital few.',
      'The head describes a vague complaint rather than a single testable effect.',
      'Causes form multi-hop chains or feedback loops — use Node Graph.',
      'You have more than about eight categories.',
    ],
    reading: <String>[
      'Start at the head on the right: that is the effect under investigation.',
      'Read each angled bone as a category question and its horizontal ribs as candidate causes.',
      'Do not treat rib count as likelihood — hover any bone to inspect all abbreviated causes.',
    ],
    tips: <String>[
      'State the head effect as a specific measurable defect such as "Oversized bores".',
      'Categories appear in first-appearance order, with the first half placed above the spine.',
      'Keep cause labels concise; long labels truncate with an ellipsis and expand on hover.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Spine slot spacing & reach',
        formula:
            r'g = \frac{L - 20}{\lceil n/2 \rceil}, \qquad \text{reach} = \max(\tfrac{H}{2} - 28,\; 20)',
        note:
            'Categories split into upper ceil(n/2) and lower floor(n/2) halves, leaning back by 0.55 of their vertical reach.',
      ),
      BuiChartMathBlock(
        name: 'Rib placement along each bone',
        formula: r't_r = \frac{r}{m + 1}, \qquad r = 1, \dots, m',
        note:
            'Places m ribs evenly along the interior of each bone without touching either endpoint.',
      ),
    ],
    story: BuiChartStory(
      who: 'Forty-one theories and a Tuesday',
      year: 'Foundry quality review',
      body:
          'When pump housings began arriving 0.08 mm over bore tolerance, forty-one whiteboard theories clustered around tooling while Measurement held a single rib: "gauge". Recalibrating the bore gauge revealed a 0.07 mm low drift, cutting scrap from 11% to under 2%.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'pareto',
        why:
            'Once you have counts for each cause, ranks them and shows the vital few.',
      ),
      BuiChartRelatedRef(
        slug: 'control-chart',
        why:
            'Checks whether the effect is a real process shift or ordinary noise.',
      ),
      BuiChartRelatedRef(
        slug: 'node-graph',
        why: 'When causes feed other causes across multiple levels.',
      ),
    ],
  );

  static const BuiChartDocSpec lollipop = BuiChartDocSpec(
    tagline:
        'A bar chart with the bars replaced by a thin stick and a dot, for many items or long names.',
    summary:
        'Keeps the single quantity a bar encodes — distance from a zero baseline — while shedding heavy bar fill so fifteen to sixty categories stay light and legible.\n\n'
        'Defaults to horizontal orientation so long category labels read naturally down the left margin.',
    anatomy:
        'One baseline-anchored 2 px stem and circular endpoint dot per category slot, optionally sorted ascending or descending with optional value labels.',
    useWhen: <String>[
      'You have 15 to 60 categories where solid bars would form a heavy wall of ink.',
      'Category names are long (stations, file paths, survey items) and benefit from horizontal layout.',
      'You want a ranked distribution where sorted dots trace a clear shoulder and tail.',
    ],
    avoidWhen: <String>[
      'You only have three or four categories where standard bars are bolder.',
      'You need to compare two values per item — use Dumbbell.',
      'The axis cannot start at zero and stick length would misrepresent ratios.',
    ],
    reading: <String>[
      'Read the dot center against the value axis; the stick ties it back to the baseline.',
      'Scan down sorted dots to spot shoulders, breaks, and outliers.',
      'Hover any row for the exact category name and formatted value.',
    ],
    tips: <String>[
      'Pass sort (ascending or descending) unless categories have an intrinsic order like months.',
      'Reduce pointSize when plotting dense lists so neighbouring dots do not touch.',
      'Be explicit when setting a non-zero axis minimum.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Slot ordering and baseline stem',
        formula:
            r'\text{slot}(i) = \operatorname{rank}_{\text{sort}}(v_i), \quad \text{stick} = [0, v_i], \quad \text{dot} = v_i',
        note:
            'Orders rows by sort and draws a thin stem from the axis baseline to the dot at v_i.',
      ),
    ],
    story: BuiChartStory(
      who: 'Fifty-two ways to be late',
      year: 'Regional rail operations',
      body:
          'Sorting 52 rail stations horizontally in a Lollipop chart eliminated rotated labels and immediately exposed an eight-station shoulder above 4,000 delay minutes, guiding platform upgrades that cut delays by a third.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'dumbbell',
        why:
            'When each item has two values and the gap between them is the point.',
      ),
      BuiChartRelatedRef(
        slug: 'bar-gauge',
        why: 'When each bar shows fullness between a minimum and maximum.',
      ),
      BuiChartRelatedRef(
        slug: 'pareto',
        why: 'When a descending ranking needs a cumulative percentage curve.',
      ),
    ],
  );

  static const BuiChartDocSpec dumbbell = BuiChartDocSpec(
    tagline:
        'Two dots per item joined by a bar, so the gap between start and end is the thing you see.',
    summary:
        'Replaces clustered bar pairs with a single row per category: one dot for start, one dot for end, and a neutral span bar connecting them.\n\n'
        'Bar length directly encodes magnitude of change while dot positions preserve absolute levels on a shared axis.',
    anatomy:
        'Two coloured endpoint markers connected by a 3 px neutral span per category row, sorted by the end value when sort is enabled.',
    useWhen: <String>[
      'Each item has two comparable values (before/after, plan/actual, low/high) and the gap matters.',
      'You want to rank items by where they finished while still seeing where each started.',
      'Clustered bars would obscure small changes atop large baseline values.',
    ],
    avoidWhen: <String>[
      'Each item has three or more measures — use Parallel Coordinates.',
      'Only direction and rank crossings matter across a handful of items — use Slope.',
      'Start and end are measured in incompatible units.',
    ],
    reading: <String>[
      'Check the legend first to see which colour marks Start and which marks End.',
      'Compare span lengths to spot the largest movements, and check dot order for reversals.',
      'Hover any row to read start, end, and signed change together.',
    ],
    tips: <String>[
      'sort orders rows by the end value.',
      'Use startLabel and endLabel (e.g. "2010" / "2020" or "Plan" / "Actual") so endpoints are self-explanatory.',
      'Tighten valueAxis.min when values cluster far above zero.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Paired span interval',
        formula:
            r'\text{span}_i = [\min(a_i, b_i),\ \max(a_i, b_i)], \qquad \Delta_i = |b_i - a_i|',
        note:
            'Draws the neutral connector regardless of sign while preserving endpoint identity via dot colour.',
      ),
    ],
    story: BuiChartStory(
      who: 'The raise that went the wrong way',
      year: 'People analytics audit',
      body:
          'Plotting median pay before and after an annual review across 34 job families revealed three spans pointing left — roles accidentally regraded downward by a misaligned spreadsheet sort — catching 61 underpaid staff within two weeks.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'slope',
        why: 'When direction and rank crossings matter across fewer items.',
      ),
      BuiChartRelatedRef(
        slug: 'lollipop',
        why: 'When you have one value per item rather than two.',
      ),
      BuiChartRelatedRef(
        slug: 'forest',
        why: 'When the span is a confidence interval around a point estimate.',
      ),
    ],
  );

  static const BuiChartDocSpec slope = BuiChartDocSpec(
    tagline:
        'One line per item between two moments, so you can see who rose, who fell and who crossed whom.',
    summary:
        'Popularised by Edward Tufte as the slopegraph, a Slope chart places two moments on vertical rails and draws one straight segment per item between them.\n\n'
        'Upward and downward trajectories, steepness, and rank-swapping crossings jump out immediately without mental subtraction.',
    anatomy:
        'Two categorical X positions (x = 0 and x = 1 padded to [-0.25, 1.25]), endpoint dots and optional value labels on both rails, coloured by sign of change or series palette.',
    useWhen: <String>[
      'Comparing 5 to 20 items across exactly two moments or conditions.',
      'Rank crossings and direction of movement are the primary story.',
    ],
    avoidWhen: <String>[
      'You have three or more periods — use Bump for ranks or Time Series for values.',
      'More than 20 items cause severe line and label collisions.',
      'Items span wildly different orders of magnitude.',
    ],
    reading: <String>[
      'Read only the two vertical rails; the segment between them simply connects the pair.',
      'With colorByChange enabled, green lines rose and red lines fell; crossings mark rank swaps.',
      'Click legend entries to isolate individual items.',
    ],
    tips: <String>[
      'Set colorByChange: false when an increase is undesirable (e.g. latency, cost, churn).',
      'Slope steepness reflects absolute change on the shared linear Y axis.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Two-point segment & directional tint',
        formula:
            r'\ell_i(x) = a_i + (b_i - a_i)x,\quad x \in \{0,1\},\quad \Delta_i = b_i - a_i',
        note:
            'Colours by sign of Delta_i (good for >= 0, bad for < 0) when colorByChange is true.',
      ),
    ],
    story: BuiChartStory(
      who: 'Nine regions, one quiet disaster',
      year: 'Quarterly ARR review',
      body:
          'Turning an approved 9-region ARR table into a Slope chart exposed the Nordics line plunging in red across two smaller regions due to an unflagged lapsed reseller contract masked by overall company growth.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'bump',
        why: 'Tracks rank order across many periods instead of two.',
      ),
      BuiChartRelatedRef(
        slug: 'dumbbell',
        why:
            'Measures exact gaps across many ranked rows without crossing lines.',
      ),
      BuiChartRelatedRef(
        slug: 'time-series',
        why: 'Shows all intermediate observations over time.',
      ),
    ],
  );

  static const BuiChartDocSpec bump = BuiChartDocSpec(
    tagline:
        'Shows how each item\'s rank changes from one period to the next, ignoring the underlying values.',
    summary:
        'Converts raw period scores into integer ranks (1 at the top) and connects each contender across periods with thick monotone-smoothed curves and period markers.\n\n'
        'Every crossing represents an overtake, turning multi-round standings into an effortless visual narrative.',
    anatomy:
        'Reversed integer Rank Y axis [0.5 .. n + 0.5], period X axis, 12 px rank dots, Fritsch-Carlson smooth S-curves (or straight segments), and an interactive contender legend.',
    useWhen: <String>[
      'Order is the story: league standings, benchmark leaderboards, popularity rankings.',
      'You have 3 to 12 contenders across 4 or more periods.',
    ],
    avoidWhen: <String>[
      'Score margins between ranks matter — use Time Series.',
      'There are only two periods — use Slope.',
      'Dozens of contenders turn crossings into a dense braid.',
    ],
    reading: <String>[
      'Follow one contender left to right; rank 1 sits at the top of the plot.',
      'Steep jumps mark multi-place climbs or drops; crossings mark overtakes.',
      'Hiding an item via the legend clears visual clutter without altering true ranks.',
    ],
    tips: <String>[
      'Set highestFirst: false when lower numbers win (lap times, golf, latency).',
      'Equal scores break ties deterministically by first appearance in the dataset.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Within-period competition ranking',
        formula: r'r_i(t) = 1 + \#\{\, j : v_j(t) \succ v_i(t) \,\}',
        note:
            'Ranks finite scores in each period t with reversed Y domain [0.5, n + 0.5] and monotone cubic tangents.',
      ),
    ],
    story: BuiChartStory(
      who: 'Seven weeks in fourth place',
      year: 'School chess league',
      body:
          'Plotting eight school chess teams in a Bump chart showed Hillcrest holding a rock-steady fourth-place shelf while the top three swapped places repeatedly, prompting a fixed-board lineup that earned third place.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'slope',
        why: 'Two-period comparison preserving raw values at both ends.',
      ),
      BuiChartRelatedRef(
        slug: 'time-series',
        why:
            'When raw magnitudes rather than ordinal positions carry the story.',
      ),
      BuiChartRelatedRef(
        slug: 'alluvial',
        why: 'When items move between discrete categories across stages.',
      ),
    ],
  );

  static const BuiChartDocSpec backToBack = BuiChartDocSpec(
    tagline:
        'Two sets of horizontal bars growing in opposite directions from a shared centre line.',
    summary:
        'Classic population-pyramid layout placing shared categories along the vertical axis while growing one group left and the other group right from a symmetric zero spine.\n\n'
        'Tick labels format absolute magnitudes on both sides so left-versus-right balance and overall demographic silhouette read instantaneously.',
    anatomy:
        'Zero-centered symmetric X axis formatted with absolute magnitudes, categorical Y rows in input order, left bars negated from 0, and right bars extending positively from 0.',
    useWhen: <String>[
      'Comparing two groups row-by-row across shared ordered bands (age pyramids, Yes/No votes, imports/exports, survey split).',
      'Both individual row asymmetries and overall distribution silhouette matter.',
    ],
    avoidWhen: <String>[
      'The two sides use incompatible units or scales.',
      'Values themselves can be negative — use Waterfall or standard bars.',
      'More than two groups are being compared.',
    ],
    reading: <String>[
      'Locate the central zero divider first; both sides measure positive magnitudes outward.',
      'Compare left and right bar lengths within each row and scan the overall silhouette.',
    ],
    tips: <String>[
      'Pass non-negative magnitudes for both left and right; the chart negates left internally.',
      'Compare percentages rather than raw counts when total group sizes differ sharply.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Mirrored domain & magnitude ticks',
        formula:
            r'x_i^{\text{left}} = -l_i, \quad x_i^{\text{right}} = r_i, \quad \text{label}(x) = |x|',
        note:
            'Symmetric [-M, +M] scale keeps x = 0 centered while tick labels display non-negative magnitudes.',
      ),
    ],
    story: BuiChartStory(
      who: 'The pyramid with a missing floor',
      year: 'Rural health district',
      body:
          'Drawing census age bands in a Back-to-Back pyramid revealed a sharp waist in 25–34-year-old men that a 30-cell table had hidden for years, unlocking housing and apprenticeship funding that restored volunteer fire crews.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'dumbbell',
        why: 'Compares two values per row on one shared positive direction.',
      ),
      BuiChartRelatedRef(
        slug: 'mekko',
        why: 'Shows both category size and segment split simultaneously.',
      ),
      BuiChartRelatedRef(
        slug: 'histogram',
        why: 'Bins a single numeric distribution across intervals.',
      ),
    ],
  );

  static const BuiChartDocSpec waterfall = BuiChartDocSpec(
    tagline:
        'Shows how a starting value becomes an ending value through a series of increases and decreases.',
    summary:
        'Also known as a bridge chart, Waterfall turns an arithmetic reconciliation into floating steps: each bar begins where the previous step ended, rising for gains and falling for losses, before landing on an optional closing total bar anchored at zero.',
    anatomy:
        'Floating step bars spanning [min(S_{i-1}, S_i), max(S_{i-1}, S_i)] with step connectors, coloured by Increase, Decrease, and Total, in vertical (default) or horizontal orientation.',
    useWhen: <String>[
      'Explaining how signed contributions bridge an opening figure or zero to a closing figure (P&L, cash flow, headcount, inventory, emissions).',
      'Your audience will immediately ask "what drove the net change?".',
    ],
    avoidWhen: <String>[
      'Steps are non-additive ratios, averages, or percentages.',
      'More than ~12 tiny steps obscure the major drivers — group the tail into "Other".',
    ],
    reading: <String>[
      'Read from the first step sequentially; green bars add, red bars subtract (or custom colours).',
      'Watch whether floating bars dip across the zero baseline.',
      'The closing Total bar sits on zero and equals the net sum of all preceding steps.',
    ],
    tips: <String>[
      'Pass signed deltas, not pre-accumulated running totals.',
      'Set total: false for open-ended cash-flow series without a summary bar.',
      'Swap increase and decrease colours when reductions are good (e.g. emissions cuts).',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Running sum & floating bar bounds',
        formula:
            r'S_i = S_{i-1} + \delta_i,\quad S_0 = 0,\quad \text{bar}_i = [\min(S_{i-1}, S_i),\ \max(S_{i-1}, S_i)]',
        note:
            'Appends a closing total bar [min(S_n, 0), max(S_n, 0)] when total is enabled.',
      ),
    ],
    story: BuiChartStory(
      who: 'The 300k that left in March',
      year: 'Manufacturing P&L review',
      body:
          'Operating profit rose by 0.3M, hiding a 0.7M lost customer behind a 0.9M one-off timber windfall. Drawing the 11 movements as a Waterfall put the giant red bar beside the green windfall, sparking two hotel contracts that rebuilt recurring orders.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'funnel',
        why:
            'Shows remaining volume at each sequential stage rather than signed deltas.',
      ),
      BuiChartRelatedRef(
        slug: 'dumbbell',
        why: 'Shows start-to-end gaps across many independent items.',
      ),
      BuiChartRelatedRef(
        slug: 'sankey',
        why: 'Splits flows across branching sources and destinations.',
      ),
    ],
  );

  static const BuiChartDocSpec bullet = BuiChartDocSpec(
    tagline:
        'A compact bar showing one measure against a target and three performance bands.',
    summary:
        'Designed by Stephen Few to replace space-hungry dashboard dials, a Bullet graph packs an actual measure bar, a perpendicular target marker, and poor/fair/satisfactory qualitative shading into a single crisp strip.',
    anatomy:
        'Three nested neutral background bands ([poor, fair, satisfactory] at 75% slot thickness), a 30% inner measure bar, and a 60% perpendicular target tick.',
    useWhen: <String>[
      'Reporting multiple KPIs side-by-side against targets and qualitative thresholds.',
      'Building high-density operational or executive dashboards.',
    ],
    avoidWhen: <String>[
      'Metrics have neither targets nor qualitative bands — use Lollipop or Bar Gauge.',
      'Unnormalised metrics differ by orders of magnitude on one shared axis — scale to % of range first.',
    ],
    reading: <String>[
      'Compare the coloured measure bar against the perpendicular target tick.',
      'Check which grey background band (dark = poor, medium = fair, light = satisfactory) contains the bar tip.',
    ],
    tips: <String>[
      'Supply ranges in ascending order [poor, fair, satisfactory].',
      'Normalise heterogeneous KPIs to percentages when stacking them on one shared scale.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Qualitative bands & target tick thickness',
        formula:
            r'\text{poor}=[0,b_1],\ \text{fair}=(b_1,b_2],\ \text{sat}=(b_2,b_3],\ \varepsilon = 0.006\,M',
        note:
            'Layers cumulative neutral bars from widest (lightest) to narrowest (darkest) behind the measure bar.',
      ),
    ],
    story: BuiChartStory(
      who: 'Six dials, one red number',
      year: 'Support operations dashboard',
      body:
          'Replacing six glossy speedometer gauges with a compact six-row Bullet panel immediately highlighted ticket backlog stuck in the dark poor band short of target, leading to late-shift staffing that met SLA by quarter end.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'gauge',
        why: 'Single-metric radial arc when space allows.',
      ),
      BuiChartRelatedRef(
        slug: 'bar-gauge',
        why:
            'Shows fullness across thresholded bars without qualitative bands.',
      ),
      BuiChartRelatedRef(
        slug: 'stat',
        why: 'Highlights a big KPI figure alongside a sparkline trend.',
      ),
    ],
  );

  static const BuiChartDocSpec funnel = BuiChartDocSpec(
    tagline:
        'Centered bars, one per stage, so you can see how many are left at every step.',
    summary:
        'Turns sequential conversion counts into a centered silhouette: every stage bar is as long as its remaining volume and centered on a shared midline so pinches and steep leaks stand out without arithmetic.',
    anatomy:
        'Stages ordered along the category axis at 85% slot thickness, centered at widest / 2 with a hidden numeric axis and in-bar/adjacent count callouts.',
    useWhen: <String>[
      'Tracking sequential stage counts across 3 to 8 steps (signup, checkout, hiring, support triage).',
      'Aligning a team on which stage leaks the most relative to the prior step.',
    ],
    avoidWhen: <String>[
      'Categories are unordered peers rather than sequential stages — use Lollipop.',
      'Drop-off destinations branch into named paths — use Sankey Funnel.',
    ],
    reading: <String>[
      'Compare each stage bar\'s width ratio against the bar immediately above it.',
      'Hover any stage to read exact count, share of initial volume, and step-to-step conversion.',
    ],
    tips: <String>[
      'Count the same unit (users or sessions) at every stage so ratios remain valid.',
      'Pass a single color when stage hue should not imply categorical grouping.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Midline centering offset',
        formula:
            r'v_{\max} = \max_i v_i, \qquad o_i = \frac{v_{\max} - v_i}{2}, \qquad \text{bar}_i = [o_i,\ o_i + v_i]',
        note: 'Places every stage midpoint at v_max / 2.',
      ),
    ],
    story: BuiChartStory(
      who: 'Forty-one percent of Tuesday',
      year: 'E-commerce conversion',
      body:
          'Putting five weekly conversion rows into a centered Funnel exposed a dramatic neck between Cart and Checkout caused by surprise shipping fees; showing estimated shipping in the cart lifted paid orders by 38%.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'sankey-funnel',
        why: 'Draws explicit drop-off bands alongside surviving flows.',
      ),
      BuiChartRelatedRef(
        slug: 'waterfall',
        why: 'Draws stage losses and gains as floating signed deltas.',
      ),
      BuiChartRelatedRef(
        slug: 'lollipop',
        why: 'Compares non-sequential category magnitudes.',
      ),
    ],
  );

  static const BuiChartDocSpec mekko = BuiChartDocSpec(
    tagline:
        'A stacked bar where the width of each column carries information too.',
    summary:
        'Also called a Marimekko chart, Mekko answers "how big is each category?" via column width and "what is its mix?" via 100% stacked segment heights — making every block\'s 2D area proportional to its share of the grand total.',
    anatomy:
        '0%..100% vertical share scale, variable-width columns separated by configurable gap, outlined segment blocks with in-cell percentage labels, column totals below, and interactive segment legend rescaling.',
    useWhen: <String>[
      'Both category size and internal composition matter together (regional market share, department spend mix, channel breakdown).',
      'Categories vary substantially in total volume.',
    ],
    avoidWhen: <String>[
      'All columns have nearly identical totals — a standard 100% stacked bar is simpler.',
      'Data contains negative values or more than ~7 segments.',
    ],
    reading: <String>[
      'Scan column widths first to see where most of the market or budget lives.',
      'Follow one segment colour across columns to compare mix, and judge block area for overall share.',
      'Click legend segments to toggle them; remaining segments and columns dynamically re-normalise.',
    ],
    tips: <String>[
      'Place the primary segment of interest first so it rests on the flat 0% baseline.',
      'Set gap: 0 to join columns into a continuous mosaic.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Joint probability factorization',
        formula:
            r'T_i = \sum_j v_{ij},\quad T = \sum_i T_i,\quad \frac{v_{ij}}{T} = \frac{T_i}{T} \times \frac{v_{ij}}{T_i}',
        note:
            'Column width scales with T_i / T and block height scales with v_{ij} / T_i.',
      ),
    ],
    story: BuiChartStory(
      who: 'The 18% that wasn\'t',
      year: 'Regional market share review',
      body:
          'Equal-width 100% bars made an 18% share in Asia look comparable to a 12% share in Africa; switching to Mekko showed Asia occupying half the slide width and refocused strategy on the largest market.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'waffle',
        why: 'Displays part-to-whole shares as countable unit cells.',
      ),
      BuiChartRelatedRef(
        slug: 'sunburst',
        why: 'Displays multi-level nested hierarchies radially.',
      ),
      BuiChartRelatedRef(
        slug: 'sankey-matrix',
        why: 'Connects two categorical dimensions with explicit flow ribbons.',
      ),
    ],
  );

  static const BuiChartDocSpec forest = BuiChartDocSpec(
    tagline:
        'One estimate and its confidence interval per row, against a line of no effect.',
    summary:
        'The canonical visualization of meta-analysis and subgroup effect estimation: each study row displays a horizontal confidence whisker [low, high] and a precision-weighted square at the point estimate against a vertical dashed reference line of no effect.',
    anatomy:
        'Study rows ordered top-to-bottom on Y, linear or logarithmic X value axis, dashed reference line at nullValue, horizontal CI whiskers, and [6..20] px weighted squares (or summary diamond).',
    useWhen: <String>[
      'Comparing effect estimates and confidence intervals across clinical trials, A/B site experiments, or patient subgroups.',
      'Testing consistency across studies relative to a null reference (1.0 for ratios, 0.0 for differences).',
    ],
    avoidWhen: <String>[
      'You have raw sample observations rather than estimates and intervals — use Beeswarm or Histogram.',
      'Intervals represent inconsistent uncertainty definitions across rows.',
    ],
    reading: <String>[
      'Find the dashed vertical reference line first (1.0 for hazard/odds/risk ratios, 0.0 for differences).',
      'Check which study whiskers cross the null line and how closely whiskers overlap across rows.',
      'Square area reflects study weight/sample size; Overall summary rows render as pooled diamonds.',
    ],
    tips: <String>[
      'Always use BuiScaleKind.log(base: 10) with nullValue: 1.0 for multiplicative ratios so 0.5x and 2.0x sit equidistant from 1.0.',
      'Pass study sample size or inverse variance via weight to scale squares proportionately.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Inverse-variance weighting & log-ratio symmetry',
        formula:
            r'w_i = \frac{1}{\sigma_i^2}, \qquad \log \mathrm{HR}_i \pm 1.96\,\mathrm{SE}_i \implies \mathrm{HR}_i \cdot e^{\pm 1.96\,\mathrm{SE}_i}',
        note:
            'Logarithmic scaling renders multiplicative confidence bounds symmetric around the point estimate.',
      ),
    ],
    story: BuiChartStory(
      who: 'Seven hospitals, one dashed line',
      year: 'Sepsis alert meta-analysis',
      body:
          'Plotting 30-day mortality odds ratios across seven hospitals on a log-scale Forest plot showed five large sites consistently left of 1.0 and two small sites with wide intervals, securing network-wide rollout approval the same afternoon.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'dumbbell',
        why:
            'Compares paired start/end values rather than uncertainty intervals.',
      ),
      BuiChartRelatedRef(
        slug: 'lollipop',
        why: 'Displays point estimates when uncertainty intervals are absent.',
      ),
      BuiChartRelatedRef(
        slug: 'bland-altman',
        why:
            'Evaluates measurement agreement and limits of bias between two methods.',
      ),
    ],
  );
}
