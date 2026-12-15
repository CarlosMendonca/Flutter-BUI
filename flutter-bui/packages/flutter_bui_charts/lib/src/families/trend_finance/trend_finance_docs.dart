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

/// Complete editorial documentation specs for all 10 charts in Slice 1
/// (`trend_finance`), ported from `website/src/data/charts/<slug>.ts`.
abstract final class BuiTrendFinanceDocs {
  static const BuiChartDocSpec trend = BuiChartDocSpec(
    tagline:
        'Lines, areas, bars and steps over an ordered numeric x, with stacking, thresholds and two axes.',
    summary:
        'A trend chart plots one or more series against any numeric x that only goes up: speed, distance, depth, or load. Each series can be drawn as a line, monotone-cubic smooth curve, step function, bars, or points, stack additively or by percentage share, sit on its own left/right axis, and shade across limits.',
    anatomy:
        'Ordered numeric X scale, one or more Y axes (left/right, optional series-colored labels), clipped series marks (lines, filled bands, bars, or points), optional threshold lines/regions, X-aligned crosshair, and interactive list/table legend.',
    useWhen: <String>[
      'x is ordered and numeric (distance, speed, depth, load) and you want to see how one or more values change along it.',
      'Several series share one x and you want them aligned in a shared tooltip.',
      'Parts of a total over x: stacked areas, or percent stacking when shares are the point.',
      'A value has a limit: draw it as a threshold line or shaded band, or shade the line by threshold.',
      'Two measures with different units, such as torque and power over RPM, each on its own axis.',
    ],
    avoidWhen: <String>[
      'x is a clock — use Time Series for calendar ticks, timezones, and time compare.',
      'x is a category — joining discrete categories with a line implies intermediate values exist.',
      'x is not ordered, or multiple y values share one x — use XY Chart.',
      'Many overlapping series wander across the same range — isolate or use Horizon strips.',
    ],
    reading: <String>[
      'Read the left/right Y axis bounds first; auto ranges fit the data rather than anchoring to zero.',
      'Notice gaps: by default a missing (NaN) sample breaks the line to show missing data.',
      'For stacked series, read the top edge as the total and each band thickness as that series contribution.',
      'Hover for aligned values; click a legend entry to isolate a series, or Ctrl/Cmd-click to multi-toggle.',
    ],
    tips: <String>[
      'Use Points for raw discrete samples, StepAfter for held states, and Line for continuous measurements.',
      'Never stack series measured in incompatible units.',
      'Fix softMin: 0 for bar and area series so heights remain proportional.',
      'Trend requires ascending X values; unsorted X triggers a validation warning.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Additive Stacking',
        formula: 'top_{i,j} = base_{i,j} + v_{i,j}  (grouped by sign(v_{i,j}))',
        note:
            'Positive and negative values accumulate in separate piles so losses never cancel gains.',
      ),
      BuiChartMathBlock(
        name: 'Percent Stacking',
        formula: 'v_tilde_{i,j} = v_{i,j} / sum_k |v_{i,k}|',
        note:
            'Normalizes each column to 100% of finite absolute values and formats the Y axis in percent.',
      ),
      BuiChartMathBlock(
        name: 'Monotone Cubic Smooth',
        formula:
            'm_k = 3(h_{k-1}+h_k) / ((2h_k+h_{k-1})/d_{k-1} + (h_k+2h_{k-1})/d_k)  when d_{k-1}*d_k > 0, else 0',
        note:
            'Fritsch–Carlson harmonic mean tangents guarantee zero overshoot past neighboring samples.',
      ),
    ],
    story: BuiChartStory(
      who: 'William Playfair & Tomasz (Gdansk cargo-bike controller)',
      year: '1786',
      body:
          'William Playfair pioneered shaded balance-of-trade trend charts in 1786. Centuries later, pairing torque (Nm) and power (hp) on dual Y axes over RPM immediately reveals why peak power at high RPM can still feel weak on a low-RPM hill climb.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'time-series',
        why:
            'The same chart with a time axis, timezones, annotations, and time compare.',
      ),
      BuiChartRelatedRef(
        slug: 'xy-chart',
        why: 'When x is not ordered or you have several y values at one x.',
      ),
      BuiChartRelatedRef(
        slug: 'candlestick',
        why:
            'When each x carries open, high, low, and close rather than one value.',
      ),
      BuiChartRelatedRef(
        slug: 'horizon',
        why: 'When you have dozens of series and need each in a compact strip.',
      ),
    ],
  );

  static const BuiChartDocSpec candlestick = BuiChartDocSpec(
    tagline:
        'Open, high, low and close for each period, drawn as one candle, with volume underneath.',
    summary:
        'Candlestick charts preserve four numbers per period—open, high, low, and close—plus optional volume bars underneath and moving-average TrendSeries overlays on top. Supports traditional filled bodies, OHLC tick bars, and Close-to-Close hollow rising candles.',
    anatomy:
        'Time or sequence X scale, price Y scale, candle bodies (open to close) and thin wicks (low to high), optional translucent volume bars on a secondary lower scale, TrendSeries overlays, and event annotations.',
    useWhen: <String>[
      'Each period holds an intra-period range (trading day, per-minute latency min/max/first/last, daily temperature).',
      'You care about intra-period spread and tail wicks as well as where each period ended.',
      'You want to overlay moving averages, Bollinger bands, or event annotations on the same axes.',
      'Volume or request activity should be read directly beneath price or range bars.',
    ],
    avoidWhen: <String>[
      'You only have one value per timestamp — use Time Series instead.',
      'Periods have wildly uneven durations making adjacent candles incomparable.',
      'Time itself is noise and you only want fixed-size price moves — use Renko, Kagi, or Point & Figure.',
    ],
    reading: <String>[
      'Read the body first: it spans open to close, colored by OpenClose or CloseClose direction.',
      'Inspect upper and lower wicks for intra-period extremes rejected before the close.',
      'Compare candle range against the volume bar underneath to distinguish thin spikes from high-volume moves.',
      'Hover any candle for exact Open, High, Low, Close, and Volume values; drag horizontally to zoom.',
    ],
    tips: <String>[
      'Choose accessible up/down colors (such as blue and orange) when sharing dashboards broadly.',
      'Under CloseClose coloring, rising intraday candles are drawn hollow while falling ones are solid.',
      'When open is omitted, each candle opens at the prior close automatically.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Missing-Open Continuity',
        formula: 'o_t <- c_{t-1}  (when open accessor is omitted)',
        note:
            'Continuous 24-hour feeds without explicit session opens anchor each bar at the previous close.',
      ),
      BuiChartMathBlock(
        name: 'Directional Coloring',
        formula:
            'up^{open-close}_t = [c_t >= o_t],   up^{close-close}_t = [c_t >= c_{t-1}]',
        note:
            'CloseClose compares against prior period close and renders rising intraday bodies hollow.',
      ),
    ],
    story: BuiChartStory(
      who: 'Munehisa Homma (Sakata rice exchange)',
      year: '1750s',
      body:
          'Traced to eighteenth-century Dojima rice merchants in Osaka and popularized globally in the 1990s, candlesticks expose tail spikes—like a 41-second latency retry storm hidden inside a calm 180 ms minute average.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'heikin-ashi',
        why:
            'Candles smoothed with an exponential recurrence so trends stay one color.',
      ),
      BuiChartRelatedRef(
        slug: 'renko',
        why:
            'When time is noise and you only want price moves above a fixed brick size.',
      ),
      BuiChartRelatedRef(
        slug: 'time-series',
        why: 'When you have one scalar value per timestamp rather than OHLC.',
      ),
      BuiChartRelatedRef(
        slug: 'trend',
        why: 'For moving-average and band overlays sharing the same engine.',
      ),
    ],
  );

  static const BuiChartDocSpec timeSeries = BuiChartDocSpec(
    tagline:
        'Trend with a clock: lines, areas and bars over time, with annotations, timezones and yesterday drawn underneath.',
    summary:
        'Time Series pairs the full Trend rendering engine with an epoch-millisecond calendar axis: round 37-step clock ticks aligned to local timezones, stacked multi-timezone axis rows, deploy/incident point and region annotations, slow-request exemplar diamonds, vertical time orientation, and shifted timeCompare ghost lines.',
    anatomy:
        'Epoch-ms X scale with 1..N UTC-offset label rows, single or dual Y axes, lines/areas/bars, bottom triangle/bar annotations, diamond exemplars, dashed timeCompare twin series, marquee X-zoom, and list/table legend.',
    useWhen: <String>[
      'Metrics, latency percentiles, throughput, or sensor readings evolve over wall-clock time.',
      'You need to correlate spikes against deploy markers and incident windows via annotations.',
      'You want yesterday or last week overlaid underneath via timeCompare.',
      'Distributed teams across multiple timezones inspect the same operational chart.',
      'You want exemplar diamonds linking aggregate percentile curves to individual slow traces.',
    ],
    avoidWhen: <String>[
      'x is not wall-clock time — use Trend for generic ordered numbers.',
      'Each time bucket carries open/high/low/close — use Candlestick.',
      'You need the full latency distribution at every time bucket — use Heatmap.',
      'Data represents discrete categorical states over time — use State Timeline.',
    ],
    reading: <String>[
      'Check the timezone row(s) and span first so clock labels match your mental timezone.',
      'Correlate inflections with bottom deploy triangles and shaded incident regions.',
      'When timeCompare is active, agreement between solid and dashed lines means normal seasonality; divergence signals a real change.',
      'Drag across the plot to zoom into an incident window; double-click to reset.',
    ],
    tips: <String>[
      'Pass at least 2x the comparison window of history so timeCompare has prior samples to shift forward.',
      'Keep annotations selective—dozens of markers turn the plot into a barcode.',
      'Pair averages with p99 or exemplars so short bursts are never smoothed away.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Local-Aligned Clock Ticks',
        formula:
            's = min{ s\' in S : s\' >= (t_1 - t_0)/n },   t_first = ceil((t_0 + delta)/s)*s - delta',
        note:
            'Selects from 37 canonical intervals (1 ms to 1 yr) and aligns ticks to midnight/hour in UTC+delta.',
      ),
      BuiChartMathBlock(
        name: 'Time Compare Shift',
        formula: 'y^{compare}(t) = y(t - Delta)',
        note:
            'Draws a dashed historical twin shifted forward by Delta ms (e.g. 24h or 7d).',
      ),
    ],
    story: BuiChartStory(
      who: 'William Playfair & Modern SRE Observability',
      year: '1786 / 2010s',
      body:
          'Combining multi-timezone axes, deploy annotations, and 7-day timeCompare turns cross-continent incident reviews from timezone arithmetic into immediate visual pattern recognition.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'trend',
        why:
            'The same chart for any ordered numeric x such as distance or RPM.',
      ),
      BuiChartRelatedRef(
        slug: 'heatmap',
        why: 'When you want a full histogram per time bucket.',
      ),
      BuiChartRelatedRef(
        slug: 'state-timeline',
        why:
            'When values are categorical states rather than continuous numbers.',
      ),
      BuiChartRelatedRef(
        slug: 'traces',
        why: 'To inspect the individual distributed trace behind an exemplar.',
      ),
    ],
  );

  static const BuiChartDocSpec histogram = BuiChartDocSpec(
    tagline:
        'Counts of values per bucket, so you can see the shape of a whole distribution at once.',
    summary:
        'Histogram bins raw numeric observations (or renders pre-counted [xMin, xMax] buckets) into contiguous bars so unimodal, bimodal, skewed, and long-tail distributions are immediately visible. Supports multi-series overlays, additive stacking, combined totals, bucket offsets, and opacity/hue gradients.',
    anatomy:
        'Half-open [low, high) X bucket edges rounded to nice 94-step widths, count Y axis anchored at softMin 0, bar marks per series (overlaid, stacked, or combined), range hover highlight, and legend.',
    useWhen: <String>[
      'You want to see the shape of a numeric variable: spread, skew, bimodality, or outliers.',
      'You are comparing two populations (e.g. GET vs POST latency, math vs reading scores).',
      'You have raw samples or pre-bucketed Prometheus/OpenTelemetry [xMin, xMax] counts.',
    ],
    avoidWhen: <String>[
      'You need to see how a distribution evolves over time — use Heatmap.',
      'Sample count is tiny (< 15 values) — use Barcode or Beeswarm.',
      'You are comparing two continuous variables per item — use XY Chart.',
    ],
    reading: <String>[
      'Locate the tallest bar(s) (modes): two distinct humps indicate two underlying subpopulations.',
      'Inspect tail asymmetry: a long right tail pulls the mean far above the median.',
      'Check bucket width before comparing heights; hover any bar to read exact [low - high] bounds and counts.',
    ],
    tips: <String>[
      'Test both coarser and finer bucketSize / bucketCount values to confirm gaps or secondary peaks are real.',
      'For more than two series, prefer stacking or Ridgeline over translucent overlays.',
      'Half-open intervals [low, high) place boundary integers into the upper bucket.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Half-Open Binning',
        formula:
            'l(x) = w * floor((x - o) / w) + o,   c_k = #{ i : l(x_i) = l_k }',
        note:
            'Values fall into [l, l + w) with lower edges rounded to 9 decimals to prevent float drift.',
      ),
      BuiChartMathBlock(
        name: 'Auto Nice Bucket Width',
        formula:
            'w = min{ s in S : s > (max(x) - min(x))/n  and  s >= delta_min }',
        note:
            'Picks from {1, 2, 2.5, 4, 5} * 10^k while respecting minimum distinct gap delta_min.',
      ),
    ],
    story: BuiChartStory(
      who: 'Karl Pearson',
      year: '1891',
      body:
          'Karl Pearson coined the term "histogram" in his 1891 lectures on statistics. Unlike a single mean of 61 that hides two student cohorts peaking at 40 and 80, a histogram reveals bimodal splits immediately.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'heatmap',
        why: 'One histogram per time slice shaded by color.',
      ),
      BuiChartRelatedRef(
        slug: 'ridgeline',
        why: 'Overlapping smooth density curves across many groups.',
      ),
      BuiChartRelatedRef(
        slug: 'barcode',
        why: 'Individual tick per observation for small or medium samples.',
      ),
      BuiChartRelatedRef(
        slug: 'beeswarm',
        why: 'Non-overlapping individual dots per category.',
      ),
    ],
  );

  static const BuiChartDocSpec heikinAshi = BuiChartDocSpec(
    tagline:
        'Candlesticks that each remember the one before, so a trend looks like a run of one colour.',
    summary:
        'Heikin-Ashi ("average bar") replaces raw OHLC prices with exponentially smoothed candles whose open is the midpoint of the previous smoothed candle body and whose close is the average of the four period prices, filtering choppy pullbacks into clean color runs.',
    anatomy:
        'Time X axis, smoothed price Y axis, Heikin-Ashi candles or OHLC bars, optional unsmoothed volume bars underneath, and smoothed OHLC hover tooltips.',
    useWhen: <String>[
      'You want to read trend direction and persistence without noisy bar-to-bar color alternation.',
      'You want clear visual cues for momentum (long bodies, no counter-wick) vs indecision (small bodies, dual wicks).',
      'You already have fixed-period OHLCV bars and want to preserve the calendar time axis.',
    ],
    avoidWhen: <String>[
      'You need exact traded fill, entry, or stop prices — use raw Candlestick.',
      'Overnight session gaps are critical signals — Heikin-Ashi bridges gaps by construction.',
      'You want time-independent fixed-box filtering — use Renko.',
    ],
    reading: <String>[
      'Consecutive same-colored candles indicate a sustained trend.',
      'Strong uptrends show green candles with virtually no lower wick; strong downtrends show red candles with no upper wick.',
      'Small bodies with both upper and lower wicks warn that momentum is stalling.',
    ],
    tips: <String>[
      'Pair Heikin-Ashi for trend persistence alongside raw Candlestick for exact execution prices.',
      'Remember smoothing introduces a 1–2 bar lag on sharp V-reversals.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Heikin-Ashi Recurrence',
        formula:
            'C_bar_t = (O_t+H_t+L_t+C_t)/4,   O_bar_t = (O_bar_{t-1}+C_bar_{t-1})/2,   H_bar_t = max(H_t,O_bar_t,C_bar_t),   L_bar_t = min(L_t,O_bar_t,C_bar_t)',
        note:
            'Initialized at O_bar_0 = (O_0 + C_0)/2; exponentially weights prior bars by powers of 1/2.',
      ),
    ],
    story: BuiChartStory(
      who: 'Munehisa Homma / Japanese Rice Chartists',
      year: '1700s',
      body:
          'Translated as "average bar" in Japanese technical charting, Heikin-Ashi prevents traders and analysts from flinching at minor counter-trend noise bars inside an intact move.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'candlestick',
        why:
            'When you need exact unsmoothed open, high, low, and close prices.',
      ),
      BuiChartRelatedRef(
        slug: 'renko',
        why:
            'When you want to filter by fixed price movement rather than time smoothing.',
      ),
      BuiChartRelatedRef(
        slug: 'kagi',
        why:
            'When you want fixed-reversal swing lines with Yang/Yin thickness.',
      ),
    ],
  );

  static const BuiChartDocSpec renko = BuiChartDocSpec(
    tagline:
        'A chart that only draws a brick when the price has moved a fixed amount, and ignores the clock.',
    summary:
        'Named after renga (Japanese for brick), Renko discards time completely and appends equal-sized diagonal price bricks only when close prices advance or retreat by full multiples of boxSize. Quiet sideways weeks collapse to a couple of bricks while sharp moves expand proportionally.',
    anatomy:
        'Sequential Brick index X axis, price Y axis, diagonal upward and downward bricks of uniform height boxSize, and brick price range tooltips.',
    useWhen: <String>[
      'You want to filter out time and minor price noise so every plotted mark represents equal price travel.',
      'You want clear support and resistance ceilings where brick staircases repeatedly reverse.',
      'You only have close prices at arbitrary resolution.',
    ],
    avoidWhen: <String>[
      'Wall-clock timing or duration is essential — adjacent bricks can span seconds or weeks.',
      'Intra-period wicks or trading volume are needed.',
    ],
    reading: <String>[
      'Long staircases of one color show sustained directional travel measured in brick multiples.',
      'Because reversing direction requires a two-brick counter-move, every color flip represents a substantive turn.',
      'Horizontal alignments of brick reversals highlight support and resistance zones.',
    ],
    tips: <String>[
      'Experiment with boxSize: smaller bricks show fine swings; larger bricks isolate macro trends.',
      'Default boxSize is 1/25 of the dataset price span rounded to 2 significant digits.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Brick Emission & Two-Box Reversal',
        formula:
            'p >= h + s => up brick [h, h+s];   p <= l - s => down brick [l, l-s]',
        note:
            'Anchored at base b = s * floor(p_1 / s). Reversing from an up brick requires falling 2s from its top.',
      ),
    ],
    story: BuiChartStory(
      who: 'Japanese Renga Chartists (popularized in the West by Steve Nison)',
      year: '1800s / 1994',
      body:
          'Developed in Meiji-era Japan to strip dead market hours out of price records, Renko charts stay silent when nothing happens and speak only when price moves by a full brick.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'point-figure',
        why: 'Also discards time, packing moves into vertical X and O columns.',
      ),
      BuiChartRelatedRef(
        slug: 'kagi',
        why: 'Draws fixed-size reversals as a single connected Yin/Yang line.',
      ),
      BuiChartRelatedRef(
        slug: 'heikin-ashi',
        why: 'Smooths noise while keeping wall-clock time on the X axis.',
      ),
    ],
  );

  static const BuiChartDocSpec kagi = BuiChartDocSpec(
    tagline:
        'One connected line that changes direction only when the price reverses by a set amount, thick when demand is winning.',
    summary:
        'Kagi charts connect vertical price runs with short horizontal steps whenever close prices reverse by at least reversal. Breaking above a prior high (shoulder) switches the stroke to thick Yang (3.5 px); breaking below a prior low (waist) switches it to thin Yin (1.5 px).',
    anatomy:
        'Sequential Line index X axis, price Y axis, connected StepAfter Yin (thin) and Yang (thick) strokes, interactive legend, and level tooltips.',
    useWhen: <String>[
      'You want a single connected swing line that ignores minor fluctuations smaller than reversal.',
      'You want breakouts above prior highs and breakdowns below prior lows encoded directly in stroke weight.',
      'You want to compress years of noisy closes into a concise structural trend summary.',
    ],
    avoidWhen: <String>[
      'Exact timestamps or intraday high/low wicks are required.',
      'Viewers are unfamiliar with Kagi thickness rules and no legend/context is shown.',
    ],
    reading: <String>[
      'Each vertical segment is an uninterrupted directional move; each horizontal step marks a reversal >= r.',
      'Thick Yang strokes mean price has broken above the prior swing shoulder (demand leading).',
      'Thin Yin strokes mean price has broken below the prior swing waist (supply leading).',
    ],
    tips: <String>[
      'Default reversal is 2% of the mean close rounded to 2 significant figures.',
      'Remember thick Yang can briefly head downward until it breaks below the prior waist.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Swing Extension & Reversal',
        formula:
            '(p - e)*d > 0 => e <- p;   |e - p| >= r => d <- -d, push new line to p',
        note:
            'Yang activates when a rising line exceeds the prior shoulder; Yin activates below the prior waist.',
      ),
    ],
    story: BuiChartStory(
      who: 'Japanese Rice & Equity Merchants (Meiji Restoration)',
      year: '1870s',
      body:
          'Named after the L-shaped wooden key (kagi) used in traditional Japanese locks, Kagi charts emerged alongside the Tokyo Stock Exchange in the 1870s to track supply and demand breakouts.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'renko',
        why: 'Fixed-size bricks in a diagonal staircase without time.',
      ),
      BuiChartRelatedRef(
        slug: 'point-figure',
        why: 'Columns of X and O marks with configurable box reversals.',
      ),
      BuiChartRelatedRef(
        slug: 'candlestick',
        why: 'When time and full OHLC period ranges are required.',
      ),
    ],
  );

  static const BuiChartDocSpec pointFigure = BuiChartDocSpec(
    tagline:
        'Columns of X for rising prices and O for falling ones, each mark a fixed-size box of movement.',
    summary:
        'Point & Figure quantizes closes onto a price grid of boxSize, stacking X marks in rising columns and O marks in falling columns, advancing one column right only when price reverses by at least reversal boxes (3 by default) on a 1:1 square-box aspect grid.',
    anatomy:
        'Locked-aspect square grid, Column index X axis, price Y axis, alternating X (rising) and O (falling) glyph columns interlocked by one box at each turn.',
    useWhen: <String>[
      'You want crystal-clear horizontal support and resistance rows where multiple X and O columns turn.',
      'You want time-independent filtering with independent control over boxSize and multi-box reversal.',
      'You want countable discrete box targets and breakouts.',
    ],
    avoidWhen: <String>[
      'You need exact unrounded prices, timestamps, or volume.',
      'Price moves are smaller than a single box across the entire window.',
    ],
    reading: <String>[
      'Tall X columns represent sustained rallies; tall O columns represent sustained declines.',
      'Rows where several columns repeatedly stop and reverse mark strong support or resistance.',
      'An X column rising above prior X column tops signals a triple-top or range breakout.',
    ],
    tips: <String>[
      'Classic Point & Figure uses a 3-box reversal; 1-box shows fine swings while 5-box isolates major trends.',
      'New columns always start one box inside the prior column extreme, creating interlocking columns.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Box Quantization & m-Box Reversal',
        formula:
            'k = floor(p / s);   k > h => h <- k;   k <= h - m => new O column [k .. h - 1]',
        note:
            'Mirror rule on O columns: k < l extends low; k >= l + m starts a new X column [l + 1 .. k].',
      ),
    ],
    story: BuiChartStory(
      who: 'Charles Dow, Victor de Villiers & 19th-Century Floor Traders',
      year: '1880s–1933',
      body:
          'Born on squared ledger paper before calculators existed, Point & Figure compressed thousands of intraday ticks into countable X and O columns revealing support and resistance at a glance.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'renko',
        why:
            'Uniform price bricks in a diagonal staircase instead of X/O columns.',
      ),
      BuiChartRelatedRef(
        slug: 'kagi',
        why: 'Connected swing lines with Yang/Yin breakout thickness.',
      ),
      BuiChartRelatedRef(
        slug: 'candlestick',
        why: 'Time-indexed OHLC candles with volume.',
      ),
    ],
  );

  static const BuiChartDocSpec oscilloscope = BuiChartDocSpec(
    tagline:
        'A waveform held still by lining every sweep up on the same rising edge.',
    summary:
        'Oscilloscope scans channel 1 for the first rising-edge crossing of trigger (`v_k < L <= v_{k+1}`), interpolates the exact crossing instant `t*`, anchors the `[t*, t* + span]` sweep window there, and renders multi-channel traces over a subdivided CRT graticule with trigger markers.',
    anatomy:
        'Time (s) X axis anchored at trigger instant t*, Volts Y axis, center CRT graticule tick subdivisions, dashed horizontal Trigger level line, vertical Trigger annotation, and multi-channel traces.',
    useWhen: <String>[
      'You have periodic or repeating waveforms (PWM, clock, audio, sensor excitation) and want a stationary cycle.',
      'You are inspecting edge rise time, overshoot, ringing, or inter-channel phase delay.',
      'You are replaying DAQ or logic-analyzer captures with bench-scope triggering.',
    ],
    avoidWhen: <String>[
      'The signal is a non-repeating long-term metric — use Time Series.',
      'You want frequency-domain harmonic content — use Spectrogram.',
    ],
    reading: <String>[
      'Locate the dashed horizontal Trigger line: channel 1 crosses upward right at the left edge.',
      'Count cycles across the known span to read period T and frequency 1/T.',
      'Compare secondary channels against channel 1 to measure propagation delay or phase shift.',
    ],
    tips: <String>[
      'Channel 1 (the first series) is always the trigger source—put your reference signal first.',
      'Pick a trigger level on the steepest clean part of the rising edge, away from rail noise.',
      'If trigger is omitted or never crossed, the scope free-runs from the first sample.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Rising-Edge Trigger Interpolation',
        formula: 't* = t_k + (t_{k+1} - t_k) * (L - v_k) / (v_{k+1} - v_k)',
        note:
            'Evaluated at the first pair satisfying v_k < L <= v_{k+1}; window spans [t*, t* + S].',
      ),
    ],
    story: BuiChartStory(
      who: 'Karl Ferdinand Braun & Howard Vollum (Tektronix 511)',
      year: '1897 / 1946',
      body:
          'Braun invented the cathode-ray oscillograph in 1897, and Vollum’s 1946 triggered-sweep oscilloscope turned scrolling waveform blurs into stationary, measurable edges.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'eye-diagram',
        why:
            'Folds hundreds of bit periods onto one window to reveal link noise and jitter.',
      ),
      BuiChartRelatedRef(
        slug: 'spectrogram',
        why: 'Shows how frequency content evolves over time.',
      ),
      BuiChartRelatedRef(
        slug: 'time-series',
        why: 'For long non-periodic operational recordings.',
      ),
    ],
  );

  static const BuiChartDocSpec eyeDiagram = BuiChartDocSpec(
    tagline:
        'A bit stream folded onto itself so thousands of transitions can be judged at once by how open the gap in the middle is.',
    summary:
        'Eye Diagram folds a high-speed serial waveform (NRZ or PAM4) modulo `spans * period` onto a shared unit-interval window with exact edge interpolation across wraps, stacking translucent persistence traces above an optional threshold-crossing timing jitter histogram.',
    anatomy:
        'Upper folded waveform persistence pane over `[0, spans * period]` (height = voltage margin, width = timing margin) paired with a lower threshold-crossing histogram strip quantifying edge jitter.',
    useWhen: <String>[
      'Judging signal integrity on high-speed serial links, clocks, memory buses, NRZ, or PAM4 channels.',
      'Separating vertical amplitude noise (thick rails) from horizontal timing jitter and ISI (wide or bimodal crossings).',
      'Comparing equalizer settings, cables, or channel losses across hundreds of bit transitions at once.',
    ],
    avoidWhen: <String>[
      'Symbol period is unknown or non-periodic — traces will smear horizontally.',
      'You need to locate the exact timestamp of a single isolated glitch — use Oscilloscope or Time Series.',
    ],
    reading: <String>[
      'Inspect the central eye opening: vertical height is noise margin; horizontal width is sampling timing margin.',
      'Fuzzy top/bottom rails indicate voltage noise; sloped slow transitions closing the eye indicate bandwidth limitation (ISI).',
      'Read the bottom Crossings strip: narrow spikes mean low jitter; wide or double-humped peaks reveal data-dependent jitter.',
    ],
    tips: <String>[
      'Use offset = period / 2 to center the eye opening in the window, or offset = 0 to center transitions.',
      'For PAM4 signals, three stacked vertical eyes appear between the four symbol rails.',
      'Pass jitter: false when you want full height dedicated solely to the persistence traces.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Modulo Phase Folding & Wrap Continuity',
        formula:
            'W = n * T,   phi_i = (t_i - t_0) mod W,   v_edge = v_k + ((W - phi_k)/(t_{k+1} - t_k))*(v_{k+1} - v_k)',
        note:
            'Interpolates exact boundary amplitude at W and resumes at 0 so wrapped sweeps never streak across.',
      ),
      BuiChartMathBlock(
        name: 'Threshold Crossing Jitter Histogram',
        formula:
            '(v_k - L)*(v_{k+1} - L) < 0  =>  t* = t_k + ((L - v_k)/(v_{k+1} - v_k))*(t_{k+1} - t_k)',
        note:
            'Bins interpolated mid-rail crossing phases across [0, W) to expose timing jitter spread.',
      ),
    ],
    story: BuiChartStory(
      who: 'Bell Labs High-Speed PCM & Serial Link Engineers',
      year: '1950s–1960s',
      body:
          'Long-persistence CRT phosphors folded thousands of T-carrier bit transitions into an eye-shaped opening, instantly diagnosing inter-symbol interference and connector loss that time-domain plots hid.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'oscilloscope',
        why:
            'Views waveforms unfolded in sequential time from a single trigger.',
      ),
      BuiChartRelatedRef(
        slug: 'smith-chart',
        why:
            'Inspects RF impedance matching and reflections on high-frequency lines.',
      ),
      BuiChartRelatedRef(
        slug: 'spectrogram',
        why: 'Inspects spectral content and interference frequencies.',
      ),
    ],
  );
}
