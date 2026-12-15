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

// Editorial documentation and canonical example metadata ported 1:1 from
// `BUI/website/src/data/charts/<slug>.ts` and `generated/<slug>.json`.

import '../../core/bui_chart_catalog_models.dart';

const BuiChartDocSpec kDocXyChart = BuiChartDocSpec(
  tagline:
      'Points, lines or bubbles placed by two numbers, with size and colour for a third and fourth.',
  summary:
      'Most questions that start with *does this go with that?* end up here. Taller people weigh more. Hotter servers fail more. Larger pull requests take longer to review, and the exceptions are the interesting part. An XY chart puts one number on the horizontal axis, another on the vertical axis, and lets your eye do what eyes are annoyingly good at: spotting the cloud, the line through it, and the one dot that is definitely not supposed to be there.\n\nThe idea is Descartes\' (the [coordinate plane](https://en.wikipedia.org/wiki/Cartesian_coordinate_system) carries his name, Cartesian, for good reason), and the habit of plotting measurements against each other became routine in the nineteenth century, when scientists discovered that a table of 400 numbers produces glazed eyes and a [scatter plot](https://en.wikipedia.org/wiki/Scatter_plot) produces an argument. That is the real job of the chart. It does not summarise. It shows you every row and trusts you to find the pattern.',
  anatomy:
      'In bui-charts the XY chart is the plain, unsorted cousin of [Trend](/charts/trend). Neither axis has to be ordered, rows are drawn in the order you give them, and you can spend two more dimensions on **size** and **colour**. Four variables on one flat plot sounds like a crime. Used with restraint it is a very small, very legal one.',
  useWhen: <String>[
    'Both axes are **measurements**: load against latency, dose against response, price against area.',
    'You want to see clusters, outliers or correlation before you decide what to say about them.',
    'A third value (a size) or a fourth (a colour) explains the cloud: the big dots are the big customers, the red ones are failing.',
    'The order of rows is the story, as in a path, a trajectory or a hysteresis loop. Lines follow your row order exactly.',
    'You need one chart for many groups: one `<Series>` per group, each with its own colour, sharing the same axes.',
  ],
  avoidWhen: <String>[
    'x is a category such as team or region. A bar chart gives each category a slot and a label. A scatter plot gives you ugly numbers on an axis that means nothing.',
    'x is time and the question is how a value moved. [Time Series](/charts/time-series) has a time axis, sensible ticks and zoom that understands clocks.',
    'You have tens of thousands of points that sit on top of each other. Lower `fill_opacity` helps up to a point. Past it, bin the data and use a [Heatmap](/charts/heatmap).',
    'Size and colour carry different variables on every series. Readers will compare them as if they were the same thing, and then it is your fault.',
  ],
  reading: <String>[
    'Look at the overall shape first: a rising cloud, a flat one, two blobs, a curve. The shape is the finding. Individual points are footnotes.',
    'Find the outliers and ask whether they are errors or the story. A dot far from the cloud is either a bug in the data or a customer worth calling.',
    'If points have different sizes, remember that *area* tracks the value. A dot twice as big is twice the value, not four times.',
    'Hover a point for its x and y, plus its size and colour value when the series has them. Click a legend entry to isolate a series, and Ctrl-click (Cmd-click on macOS) to toggle just one.',
  ],
  tips: <String>[
    '**Lines are drawn in row order.** If your rows are not sorted by x and you ask for lines, you get a scribble. Sort first, or use [Trend](/charts/trend), which does it for you.',
    '**Overplotting.** A thousand dots stacked in the same place look like one dot. Lower `fill_opacity` so dense areas read darker.',
    '**Size range too wide.** With the default 5 to 100 range, one huge value can bury its neighbours. Narrow `size_range` when the biggest bubble covers half the plot.',
    '**Colour without a scheme choice.** A rainbow for a one-sided value suggests categories that are not there. Use a single-hue gradient for how much, thresholds for ok, warning, critical.',
    '**Data as a plain `Vec`.** Passed directly, the per-row work is redone on every render of your component. Keep large data in a signal.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'From rows to pixels',
      formula:
          'p_x = \\frac{x - a_x}{b_x - a_x}\\,W, \\qquad p_y = \\Bigl(1 - \\frac{y - a_y}{b_y - a_y}\\Bigr)H\ns = m\'\\cdot 10^{k}, \\quad a = \\lfloor \\ell/s \\rfloor\\, s, \\quad b = \\lceil h/s \\rceil\\, s',
      note:
          'Each row \$r\$ gives a pair \$(x_r, y_r)\$. The chart finds the smallest and largest values on each axis, rounds them outwards to a *nice* range, and maps that range linearly onto the plot rectangle of width \$W\$ and height \$H\$. Hidden series are left out before the extents are computed, so the axes rescale to what you can still see.\n\nThe nice range uses a step \$s\$ built from the raw span. With \$\\ell\$ and \$h\$ the data limits, the raw step is \$(h-\\ell)/5\$. Write it as \$m \\cdot 10^{k}\$ with \$m \\in [1,10)\$, then pick the smallest \$m\'\$ from the list \$1, 2, 2.5, 5, 10\$ that is at least \$m\$. The axis runs from \$\\lfloor \\ell / s \\rfloor s\$ to \$\\lceil h / s \\rceil s\$ with \$s = m\' \\cdot 10^{k}\$, which is why your axis ends at 250 rather than 237.',
    ),
    BuiChartMathBlock(
      name: 'A third value as area',
      formula:
          't = \\frac{v - v_{\\min}}{v_{\\max} - v_{\\min}}, \\qquad d = \\sqrt{A_0 + t\\,(A_1 - A_0)}',
      note:
          'When a series has a `size` accessor, its values \$v\$ are normalised across **all** series together, so two series use the same scale and can be compared. With \$v_{\\min}\$ and \$v_{\\max}\$ the extremes and \$[A_0, A_1]\$ the `size_range` (default \$5\$ to \$100\$), a point gets\n\nThe drawn diameter is the square root of that interpolated quantity, so a value twice as large covers about twice the area, not twice the width. Missing or non-finite sizes fall back to the smallest end of the range.',
    ),
    BuiChartMathBlock(
      name: 'Which point is under the cursor',
      formula: '',
      note:
          'Hovering is a nearest-point question, and answering it by scanning every row on every mouse move would be rude. The chart drops each point into a coarse grid of pixel cells once, then on each move checks only the cells around the cursor. A point is hit when the cursor lies within the radius \$(d + w)/2\$ of its centre, where \$w\$ is the point\'s stroke width, and the closest such point wins. Points lying outside the plot area are not drawn and cannot be hit.',
    ),
  ],
  story: BuiChartStory(
    who: 'Forty-one goats and one very honest scatter plot',
    year: '',
    body:
        'Mirela ran quality at a small cheese cooperative in the hills above Sibiu. The cooperative bought milk from forty-one farms, and for years the only thing anyone knew about those farms was the price per litre and whether the farmer would pick up the phone.\n\nThen a batch of aged cheese came back from a distributor with a note that said, in the polite way these notes say things, that it tasted like a wet barn. Mirela had a spreadsheet with a row per farm: average somatic cell count in the milk, fat percentage, litres delivered per week. She also had a boss who wanted to know by Friday whether this was one bad farm or a pattern.\n\nShe started with the thing everyone starts with, a pivot table, and stared at it for an afternoon. Forty-one rows of numbers is an excellent way to feel busy.\n\nOn Thursday she put the data into an `<XYChart>` from bui-charts. Cell count on the x axis, fat percentage on y, weekly litres as the point size, and a colour ramp from green to red for the number of failed taste panels. It took about twenty lines of Rust, most of which were opening the CSV.\n\nThe cloud had a clear tilt, which she half expected: higher cell count, lower fat. What she did not expect was one enormous red dot sitting alone at the top right, a farm that delivered more milk than any other and failed nearly every panel. Farm number 17 was also the only one that had been added in the last year, and the only one with a new milking shed that nobody had inspected.\n\nThe inspection found a cleaning schedule that existed mainly as a laminated sheet on the wall. After the fix the farm\'s dot slid left and down over two months, and the failed panels dropped from nine in a quarter to one. The distributor stopped writing notes about barns.\n\nMirela keeps the first version of the chart pinned above her desk. Under it she wrote one sentence: forty-one rows of data, one dot that mattered, and a pivot table that had been hiding it for years.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'trend',
      why:
          'When x always goes up and you want lines joined in x order, with stacking and a shared tooltip.',
    ),
    BuiChartRelatedRef(
      slug: 'heatmap',
      why:
          'When there are so many points that counting them per cell tells you more than drawing them.',
    ),
    BuiChartRelatedRef(
      slug: 'beeswarm',
      why:
          'When one axis is a category and you want every point visible without overlap.',
    ),
    BuiChartRelatedRef(slug: 'time-series', why: 'When x is time.'),
  ],
);

const BuiChartDocSpec kDocHeatmap = BuiChartDocSpec(
  tagline:
      'A grid of cells shaded by count or value: either a distribution over time, or a value for every pair of two categories.',
  summary:
      'A line chart of average latency is a polite lie. It says the service takes 120 ms, and does not mention that half the requests take 40 and a stubborn few take four seconds. A heatmap keeps the whole population. Time runs along x, the measured value runs up y, and each cell is shaded by how many samples landed in it. Instead of one line you get a landscape, and landscapes have mountains.\n\nShaded grids are older than computers. In the 1870s the French statistician [Toussaint Loua](https://en.wikipedia.org/wiki/Toussaint_Loua) shaded a table of social statistics for the districts of Paris, one of the early cases of a matrix drawn as colours rather than numbers. Monitoring tools later gave the idea a second life as the picture of latency over time, and now every on-call engineer has stared at one at three in the morning, trying to decide if that orange smear is new.',
  anatomy:
      'The chart does two jobs, and it helps to keep them apart. In **sample mode** you hand it raw events and it counts them into buckets. In **cell mode** you hand it a number per pair of categories (day and hour, region and service) and it paints each one. The colour scale is the same in both. The question changes from *where did my samples land?* to *what is the value here?*',
  useWhen: <String>[
    'You want how a **distribution** changes over time, not how a single statistic does: latency, request size, job duration.',
    'You have a value for every pair of two categories, such as day by hour, region by service, or feature by cohort.',
    'Hundreds of thousands of samples would overwhelm a scatter plot. Counting them is cheaper and clearer.',
    'You suspect two populations (fast and slow paths, cache hits and misses) and want to see them as two bands.',
  ],
  avoidWhen: <String>[
    'You want one number\'s trajectory. [Trend](/charts/trend) or [Time Series](/charts/time-series) will be faster to read.',
    'You need exact values. Colour is a poor ruler. Use a table or turn on `show_value` for small grids.',
    'The data is mostly one value. The scale will paint everything the same shade and call it a day.',
    'States rather than counts, such as up or down. [State Timeline](/charts/state-timeline) merges equal neighbours into readable blocks.',
  ],
  reading: <String>[
    'Start with the brightest band, which is where most of the samples are. A line through its middle is roughly the median you would have plotted anyway.',
    'Look at the width of that band. A thin band means consistent behaviour. A fat one means the average is hiding variation.',
    'Then look for second bands and sudden shifts. A new band that appears at a certain time is a new code path, a new customer, or a new bug.',
    'Hover a cell for its value and bucket range. Drag to zoom in time (or in a box, with `SelectionMode::XY`) and use `exemplars` to jump to individual slow requests.',
  ],
  tips: <String>[
    '**Colour range drifts.** The scale defaults to the data\'s own min and max, so two charts of different days are not comparable. Fix `color_min` and `color_max` when they should be.',
    '**Too many steps.** 64 smooth steps look nice and are impossible to compare. Eight to sixteen make bands easy to tell apart.',
    '**Rainbow palettes.** They create edges that are not in the data. Use Viridis, Magma or Cividis for fine differences, and a single-hue scheme for more-is-hotter.',
    '**Bucket size mismatch.** Buckets much smaller than your sample count per bucket give noisy cells. Start with `Buckets::Auto` and only then set a `Size`.',
    '**Log axes drop non-positive values.** Zero and negative samples are silently excluded from log buckets.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Counting samples into buckets',
      formula:
          'b(x) = \\Delta_x \\left\\lfloor \\frac{x}{\\Delta_x} \\right\\rfloor, \\qquad N_{ij} = \\#\\{\\, r : b(x_r) = x_i,\\ b(y_r) = y_j \\,\\}',
      note:
          'Given samples \$(x_r, y_r)\$, the chart picks a bucket width for each axis. With `Buckets::Auto` it aims for about 20 buckets across x and 10 up y: the raw step is \$(\\max - \\min)/(n-1)\$, which is then rounded *down* to the nearest nice value (1, 2, 2.5, 5 times a power of ten, and for time axes a ladder of seconds, minutes, hours and days). `Buckets::Count(n)` uses the same rule with your \$n\$, and `Buckets::Size` uses your width as given.\n\nA sample falls into the bucket whose lower edge is its value rounded down to a multiple of the width \$\\Delta\$. The cell count is the number of samples in it.',
    ),
    BuiChartMathBlock(
      name: 'Log buckets',
      formula:
          'j(y) = \\left\\lfloor q \\log_B y \\right\\rfloor, \\qquad \\text{edge}_k = B^{k/q}',
      note:
          'Latencies bunch near zero and trail off for miles. With `y_scale: BucketScale::Log2` or `Log10` the y axis is bucketed in the exponent instead. With base \$B\$ and a split \$q\$ per power, the bucket index is the floor of \$q \\log_B y\$, and the bucket edges are \$B^{k/q}\$. Non-positive samples cannot be placed on a log axis and are dropped.',
    ),
    BuiChartMathBlock(
      name: 'From count to colour',
      formula:
          't = \\mathrm{clamp}\\!\\left(\\frac{N - c_{\\min}}{c_{\\max} - c_{\\min}},\\,0,\\,1\\right), \\qquad \\text{index} = \\mathrm{round}\\bigl(t\\,(S-1)\\bigr), \\qquad \\alpha = t^{\\gamma}',
      note:
          'The colour range runs from `color_min` to `color_max`, which default to the smallest and largest cell in the data. A cell value \$N\$ becomes a position \$t\$ in \$[0, 1]\$, clamped, and the position picks one of \$S\$ palette steps (64 by default). In opacity mode the same \$t\$ becomes an alpha, linear or raised to an exponent, over your chosen fill colour.\n\nCells at or below `hide_le`, or at or above `hide_ge`, are not drawn at all, so near-empty buckets and wash-out outliers can be removed without changing the scale. If the range has zero width, everything gets the top colour.',
    ),
    BuiChartMathBlock(
      name: 'Histogram buckets as input',
      formula: '',
      note:
          '[Prometheus](https://prometheus.io/docs/concepts/metric_types/) and [OpenTelemetry](https://opentelemetry.io/) export histograms as cumulative-looking bucket fields with an upper bound (`le`). Set `bucket_layout={BucketLayout::Le}` and the chart reads each field as an ordinal row. The tooltip\'s `y_histogram` then shows the whole column for the x under your cursor, which is where bimodal distributions give themselves away.',
    ),
  ],
  story: BuiChartStory(
    who: 'The mean was fine. The mean is always fine.',
    year: '',
    body:
        'Ravi ran platform reliability for a food delivery app in Hyderabad, where the busiest hour of the day is dinner and the second busiest is also dinner, for a different part of the city. His dashboard had one line for p50, one for p99, and a green status light that had not changed in eleven weeks.\n\nThe support queue disagreed with the light. Customers in a few neighbourhoods kept writing that the app felt slow on Friday nights, and the p99 line, when anyone looked at it, did a small shrug at about 900 milliseconds. Fridays, according to the dashboard, were fine.\n\nRavi\'s suspicion was that Friday was not slower so much as *different*: a second kind of request that the percentile lines blended into noise. To check that, he needed to see the shape of the whole distribution, minute by minute, for four hours around dinner.\n\nHe replaced the two lines with a `<Heatmap>` from bui-charts: raw request durations as samples, one-minute x buckets, base-2 log buckets on y so the long tail got as much room as the bulk, and a Viridis scale with 16 steps so the bands would be easy to count.\n\nOn Friday evening the heatmap grew a second band at around 1.6 seconds, thin at 7 pm and thick by 8:30, floating above the main band like a small orange cloud. The p99 line sat in the gap between the two and averaged them out.\n\nHovering the cells with exemplars turned on led straight to traces, and the traces led to a payment retry that was waiting for a fixed 1.5-second timeout before trying a second provider. The timeout was introduced in a change titled *minor cleanup*.\n\nShortening it to 300 milliseconds removed the second band entirely, and Friday support tickets about slowness dropped by roughly two thirds. The green status light is still green. Ravi has stopped trusting it and instead trusts the picture of the orange cloud that is no longer there.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'state-timeline',
      why:
          'When each moment has a state, not a count, and equal neighbours should merge.',
    ),
    BuiChartRelatedRef(
      slug: 'histogram',
      why:
          'The distribution at a single moment, with each bucket drawn as a bar.',
    ),
    BuiChartRelatedRef(
      slug: 'ridgeline',
      why:
          'Several distributions stacked with overlap, when you have a handful of groups instead of a time axis.',
    ),
    BuiChartRelatedRef(
      slug: 'spectrogram',
      why: 'A heatmap of signal strength over frequency and time.',
    ),
  ],
);

const BuiChartDocSpec kDocBarcode = BuiChartDocSpec(
  tagline: 'Every value as a thin tick on a number line, one strip per group.',
  summary:
      'The honest way to show a distribution is to show the data. A histogram shows a summary of the data, a box plot shows a summary of the summary, and a density curve shows what a smoothing function thinks about the data. A barcode skips all of that: it takes each value and puts a thin vertical mark where it belongs on the axis. If you have 300 response times, you get 300 marks.\n\nStatisticians call close cousins of this a [rug plot](https://en.wikipedia.org/wiki/Rug_plot) (the little ticks along the bottom of a density plot, like fringe on a carpet) or a strip plot. The idea is old and unglamorous, which is part of its charm. Nothing is binned. Nothing is smoothed. Where the marks bunch up the strip looks dark, where they thin out it looks pale, and the gaps are as informative as the clusters.',
  anatomy:
      'That is the case for it: it is the chart you reach for when you do not yet trust a summary. Draw the barcode first, look at where the values actually sit, and then decide whether you need a histogram to say it more loudly.',
  useWhen: <String>[
    'You have up to a few hundred values and every one should be visible: response times of a small batch, test scores for a class, sensor readings from a short run.',
    'You are comparing groups on the same scale and care about gaps, clusters and outliers more than the mean.',
    'You are doing exploratory analysis and want to see what the data looks like before picking a summary.',
    'You need something compact: a barcode strip is a few pixels tall, so ten groups fit where one histogram would.',
  ],
  avoidWhen: <String>[
    'You have tens of thousands of values. The strip turns into a solid bar and nothing can be told apart. Use a [histogram](/charts/histogram) or a [ridgeline](/charts/ridgeline).',
    'You need to see how many values share one spot exactly. Identical values stack on top of each other. A [beeswarm](/charts/beeswarm) spreads them out.',
    'You want to compare shapes of many distributions at once. A [ridgeline](/charts/ridgeline) shows shapes. A barcode shows positions.',
    'Your values are heavily rounded. Integer data will form a comb of ticks, and the comb looks like structure that is only your rounding.',
  ],
  reading: <String>[
    'Read position along the axis: each tick is one observation, so the horizontal position is its value.',
    'Look for dark and pale stretches in a strip. Dark means many values live there, pale means few.',
    'Look for gaps, and for isolated ticks far from the rest. Those are your outliers, and in a barcode they cannot hide inside a bin.',
    'Compare strips by their position, not their height. All strips are the same height. The tick pattern is the information.',
    'The tooltip is off by default, since a thousand ticks make a bad hover target. Pass your own `tooltip` if you want one.',
  ],
  tips: <String>[
    '**Overplotting looks like a verdict.** When 80 values fall on the same few pixels the strip goes solid. That means "crowded", not "exactly this many". If you need counts, bin.',
    '**Rounded data forms combs.** Whole numbers, or readings from a coarse sensor, land on a lattice of ticks. Do not read structure into the spacing of a lattice.',
    '**Different scales per group are not supported.** All strips share the value axis, which is the point. Groups on different units do not belong in one barcode.',
    '**Tick width changes the feel.** A wide tick makes sparse data look more crowded than it is. Pick a width once and keep it when you compare charts side by side.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Data in, ticks out',
      formula: '',
      note:
          'Take a list of values \$x_1, \\dots, x_N\$, each with an optional group label. Values that are not finite (missing, NaN, infinity) are dropped. The rest are sorted ascending, which does not change where a tick appears but makes the drawing order deterministic.\n\nEach remaining value becomes one tick at horizontal position \$x_i\$ on the value axis. There is no binning and no estimator. The position is the data.',
    ),
    BuiChartMathBlock(
      name: 'Groups and strips',
      formula: '\\text{floor}_g = g - 0.35, \\qquad \\text{top}_g = g + 0.35',
      note:
          'Groups are numbered in the order of their first appearance in your data: sort your rows and you sort the strips. With \$G\$ groups, the strip for group \$g\$ is centered on the integer \$g\$ of the category axis, and the axis runs from \$-0.5\$ to \$G - 0.5\$ so that every strip has the same amount of room.\n\nEach tick is a bar that spans a fixed band around its strip\'s center. A tick belonging to group \$g\$ runs from the floor to the top below, which means a strip is \$0.7\$ of a category slot tall and there is \$0.3\$ of empty space between neighbouring strips.',
    ),
    BuiChartMathBlock(
      name: 'Width, opacity and density',
      formula: '\\alpha_{\\text{pixel}} = 1 - (1 - 0.8)^{k}',
      note:
          'Ticks are 1.5 pixels wide by default (`tick_width`) and drawn at 80% opacity. That second number is the density estimator: where \$k\$ ticks land on the same pixel the strip is darker, roughly in proportion to \$1 - 0.2^{k}\$, so it saturates quickly. A barcode is good at showing *that* a region is crowded, not by how much.\n\nBecause the chart does not bin, there is no bin width to choose, only a tick width. A narrower tick separates values that sit close together and a wider one makes sparse data easier to see. Neither changes which value a tick stands for.',
    ),
  ],
  story: BuiChartStory(
    who: 'The gap in the middle',
    year: '',
    body:
        'Marcus managed a small support team at a company that sold smart thermostats, and his team had one metric: median time to first reply. For six months it had sat comfortably at 14 minutes, and for six months a customer success director had been saying that this was a success.\n\nMarcus did not entirely believe it. The complaint emails he saw seemed to come from two kinds of people: customers who were answered in a few minutes, and customers who wrote the word "still" in the subject line. A median could easily describe a team that was good at one thing and terrible at another.\n\nHe needed to see the 412 tickets from the last fortnight, not a number made from them. A histogram would have been fine, but he suspected that whatever he was looking for was a few tickets wide, and a bin would hide it.\n\nHe pulled the reply times into a `<Barcode>` from bui-charts, one strip per shift (early, day, night), the value being minutes to reply. It was a single component, three props, and it took about as long to write as the Slack message asking whether anyone had seen the logs.\n\nThe early and day strips were dense stretches of dark from 2 to 25 minutes. The night strip was something else: a handful of ticks near 5 minutes, then nothing, then a thin scatter of marks between 90 and 240. No bell, no tail, just a gap where the data should have been. The median of that strip happened to land in the empty middle, and 14 minutes was an average of nothing in particular.\n\nIt turned out that the overnight shift was one person covering two time zones, who handled whatever was marked urgent first and then slept. Marcus added a second person to the night rotation. Two weeks later the night strip had filled in, and the share of tickets answered inside an hour went from 71% to 93%.\n\nThe director still says the median was fine. In a technical sense it was, which is the most dangerous kind of fine.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'beeswarm',
      why:
          'When values collide and you want each one to get its own spot, at a modest cost in space.',
    ),
    BuiChartRelatedRef(
      slug: 'histogram',
      why:
          'When there are too many values for ticks and counts per bucket are enough.',
    ),
    BuiChartRelatedRef(
      slug: 'ridgeline',
      why:
          'When you want to compare the shapes of many groups instead of their individual values.',
    ),
  ],
);

const BuiChartDocSpec kDocBeeswarm = BuiChartDocSpec(
  tagline:
      'Every value as a dot, nudged sideways just enough that no two dots overlap.',
  summary:
      'Put a hundred dots on a number line and some of them will land on top of each other. You can make them see-through, which turns clumps into smudges. You can add random jitter, which makes the picture different every time you open it and, in a bad mood, slightly dishonest. Or you can do what the beeswarm does: place each dot at its true value along one axis, and use the other axis only to keep the dots from touching.\n\nThe result looks like the insects it is named after, hovering where the data is dense. It is a one-dimensional scatter plot with the free dimension put to honest use. The horizontal position is exact. The vertical wobble is just packing, so it carries no information and the spread of a swarm is itself a rough picture of the density.',
  anatomy:
      'That is why people like it more than a [box plot](https://en.wikipedia.org/wiki/Box_plot), which is a drawing of five numbers, and more than a [violin](https://en.wikipedia.org/wiki/Violin_plot), which is a drawing of a smoother. A beeswarm shows each observation, and you can still see the shape.',
  useWhen: <String>[
    'You have a few dozen to a few hundred observations per group, and each one is worth seeing: lab replicates, race times, survey scores.',
    'You want to compare groups and show the sample size at the same time. A group of six dots looks different from a group of six hundred, which a box plot hides.',
    'Your audience does not like abstractions. Dots are the most literal chart there is.',
    'You suspect two clusters (bimodality) that a mean or a box would flatten.',
  ],
  avoidWhen: <String>[
    'You have thousands of points per group. The swarm will fill its width and fall back to the center line. Use a [ridgeline](/charts/ridgeline) or a [histogram](/charts/histogram).',
    'You need the vertical position to mean something. Here it never does, if the second axis is data, you want a scatter plot.',
    'Values are tied a lot (counts, ratings from 1 to 5). Ties become neat piles, which are fine, but a bar chart of the counts may say it better.',
    'You need to compare an exact quantile. Dots do not give you a median. Draw a [barcode](/charts/barcode) with a marker, or compute the number and print it.',
  ],
  reading: <String>[
    'Horizontal position is the value. Vertical position inside a swarm means nothing. Ignore it as a coordinate.',
    'The width of a swarm at a given value tells you how crowded that value is. Where the swarm is wide, many observations share it.',
    'Count the dots if you need a sample size. Unlike a box plot, nothing is hidden.',
    'Compare groups by where their swarms sit and how they are shaped, not by their height on the page.',
    'Hover a dot for its value. The legend (if you turn it on with `legend`) names the groups by colour.',
  ],
  tips: <String>[
    '**Reading the swarm\'s vertical spread as a measurement.** It is a packing artefact. Two swarms of equal density but different sizes will look different in width.',
    '**Too many dots.** When the swarm exceeds its room, dots fall back to the center line and overlap. If you see a dark spine, lower `point_size` or switch chart.',
    '**Different dot sizes across charts.** The spread is derived from the value range, so the same data on a different axis range packs differently. Compare dot patterns within one chart, not between two.',
    '**Group order.** Groups follow the order of their first row. Sort your data before you pass it in, or the strips come out in an accident.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'What is fixed and what is free',
      formula: 's = \\frac{x_{\\max} - x_{\\min}}{90}',
      note:
          'Each finite value \$x_i\$ is placed at exactly that position on the value axis. The perpendicular axis is a category axis: group \$g\$ is centered at the integer \$g\$, and a dot gets a perpendicular offset \$d_i\$ from the center. Offsets are limited to \$|d_i| \\le 0.45\$, so swarms in neighbouring groups never touch.\n\nThe chart needs a notion of "close" in value. It takes it from the data: the spread \$s\$ is one ninetieth of the range of all the values, so roughly ninety dots fit side by side before they have to stack.',
    ),
    BuiChartMathBlock(
      name: 'The packing rule',
      formula:
          'd_i = \\text{first } o \\in \\{0, +h, -h, +2h, -2h, \\dots\\} \\text{ such that } \\sqrt{\\bigl(\\tfrac{x_i - x_j}{s}\\bigr)^2 + \\bigl(\\tfrac{o - d_j}{h}\\bigr)^2} \\ge 1 \\;\\; \\forall j \\text{ placed}',
      note:
          'Within a group the values are processed in ascending order. For each value, the algorithm tries offsets in turn: \$0\$, then \$+h\$, \$-h\$, \$+2h\$, \$-2h\$, and so on, where \$h = 0.045\$ is the step. It takes the first offset at which the new dot is clear of every dot already placed. Two dots are clear when their distance, measured with the horizontal gap scaled by \$s\$ and the vertical gap scaled by \$h\$, is at least 1.\n\nOnly dots whose values are within \$s\$ of the new one can collide, and because the values are sorted the search can stop as soon as it reaches one that is further than that. A dot in an isolated region therefore always lands on the center line.',
    ),
    BuiChartMathBlock(
      name: 'When the swarm runs out of room',
      formula: '',
      note:
          'If a dot needs an offset larger than \$0.45\$, the algorithm gives up on it and leaves it on the center line. In a very dense swarm you will therefore see a spine of overlapping dots in the middle. That is the chart telling you there are too many points for the available room: shrink `point_size`, give the chart more height, or switch to a [histogram](/charts/histogram).\n\nDots are drawn at 5 pixels unless you pass `point_size`. Groups are numbered in the order of their first appearance, and each group gets its own colour from the theme.',
    ),
  ],
  story: BuiChartStory(
    who: 'Two hundred runners and a suspicious bulge',
    year: '',
    body:
        'Noor organised a small city half-marathon, and the year after a tough course change she wanted to know whether the new hill had broken anyone. The race had 214 finishers, a results spreadsheet and a volunteer who insisted that the hill was fine and that people were just out of shape.\n\nThe obvious summary was the mean finishing time by age group. Noor wrote it down and then did not like it. Age groups had different sizes, some had six runners, and a mean of six runners is a rumour.\n\nShe wanted to see every runner, grouped by age band, on a single time axis. No bins, because the bins would have to be wide enough to hide the exact thing she was looking for, and no random jitter, because she was going to show it to a committee and the committee asks "why did you move my dots".\n\nShe loaded the finishers into a `<Beeswarm>` from bui-charts, with finishing time as the value and the age band as the group. One component, a closure for each of the two accessors, and a point size of 4 to fit the 214 dots comfortably.\n\nThe 30 to 39 and 40 to 49 swarms looked like what she expected: a hump around two hours, with a few fast outliers on the left. The 50 to 59 swarm did not. It had a second small cluster about eleven minutes after the main one, six dots, all clearly separate. A mean would have averaged right over it.\n\nSix runners from one running club had stopped at the new hill to wait for a friend who was walking it. It was a lovely thing to do and a terrible thing for a time-based awards list. Noor added a note to the standings, moved the water station to the base of the hill, and emailed the club with an apology and a photo of the dots.\n\nThe committee asked for the chart again next year. They said it was because it was useful. Noor suspects it was because they could find their own dot.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'barcode',
      why:
          'When you have more values than room for dots and want only positions, not packing.',
    ),
    BuiChartRelatedRef(
      slug: 'ridgeline',
      why:
          'When you would rather see smooth shapes for many groups than individual points.',
    ),
    BuiChartRelatedRef(
      slug: 'histogram',
      why: 'When the sample is large and counts per bucket are the question.',
    ),
  ],
);

const BuiChartDocSpec kDocRidgeline = BuiChartDocSpec(
  tagline:
      'Stacked, overlapping density curves, one per group, on a shared axis.',
  summary:
      'Comparing the distribution of one number across twelve groups is an awkward job. Twelve histograms side by side are too small to read. Twelve overlaid on one set of axes are a spaghetti plate. Twelve box plots show you five numbers each and ask you to imagine the rest. The ridgeline plot\'s answer is to draw each group as a smooth curve, give each its own row, and let the rows overlap a little so the page is used well.\n\nThe most famous ridgeline in the world is on a record sleeve: the cover of Joy Division\'s [*Unknown Pleasures*](https://en.wikipedia.org/wiki/Unknown_Pleasures) shows successive radio pulses from the [pulsar CP 1919](https://en.wikipedia.org/wiki/PSR_B1919%2B21), stacked in a pile of white lines on black. The picture came out of a 1970 astronomy thesis and became the shorthand for this layout, which is why the chart is also known as a joyplot. Ridgeline is the more neutral name and the one this library uses.',
  anatomy:
      'The pleasure of the chart is in the comparison. Because every curve shares the same horizontal axis, you can run an eye down one value and see which groups put weight there. Shifts, spreads and second humps appear as a landscape, not as a table.',
  useWhen: <String>[
    'You compare the shape of one measure across many groups: salaries by department, temperatures by month, scores by school.',
    'The groups have a natural order (months, years, doses), so the stack reads as a story of change.',
    'Group sizes are large enough for a smooth estimate: dozens of values or more per group.',
    'You want a picture that is compact and a bit beautiful, and you have ten or twenty groups.',
  ],
  avoidWhen: <String>[
    'Groups have very few values. A kernel estimate of five points is a guess in a nice dress. Show the points with a [beeswarm](/charts/beeswarm) or [barcode](/charts/barcode).',
    'You care about exact values or counts. The curve is a density, not a tally, and the heights are relative.',
    'Your data has hard limits (non-negative amounts, percentages). The kernel spills past the limit and shows density where no value can exist.',
    'You have only two or three groups. Overlaid or side-by-side [histograms](/charts/histogram) are easier to compare.',
  ],
  reading: <String>[
    'Read the horizontal position of a peak as the typical value for that group.',
    'Read the width of a curve as spread: a narrow hump is a consistent group, a wide one is a varied group.',
    'Because all curves share a scale, a taller curve is a more concentrated one. Compare heights as well as positions.',
    'Look for second humps. They usually mean two populations hiding in one group.',
    'Tooltips are off by default, because the picture is about shape. Pass `tooltip` if you need one.',
  ],
  tips: <String>[
    '**Oversmoothing.** The default bandwidth assumes one bell. If a group has two peaks, pass a smaller `bandwidth`, otherwise the second one is melted away.',
    '**Smoothing past a boundary.** A distribution that cannot go below zero will show curve to the left of zero. The kernel does not know about your limits.',
    '**Reading overlap as data.** Curves reach into the row above because `overlap` says so. A curve that covers part of its neighbour is not hiding anything underneath, but a tall one can hide a short one: lower `overlap` when it does.',
    '**Tiny groups look as confident as large ones.** Every curve is a smooth shape whatever the sample size. Show group sizes in the labels if they differ a lot.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'A kernel density estimate per group',
      formula:
          '\\hat f(t) = \\frac{1}{n\\,h\\,\\sqrt{2\\pi}} \\sum_{i=1}^{n} \\exp\\!\\Bigl(-\\tfrac12\\bigl(\\tfrac{t - x_i}{h}\\bigr)^{2}\\Bigr)',
      note:
          'For a group with values \$x_1, \\dots, x_n\$ the curve is a Gaussian [kernel density estimate](https://en.wikipedia.org/wiki/Kernel_density_estimation). At every point \$t\$ of the grid it adds a small bell centered on each observation and averages them, which makes the curve a smoothed version of the histogram with no bins to choose.\n\nThe curve integrates to 1 over the whole line, so each group contributes the same area regardless of its size. Non-finite values are ignored.',
    ),
    BuiChartMathBlock(
      name: 'Bandwidth',
      formula: 'h = 1.06\\, s\\, n^{-1/5}',
      note:
          'The bandwidth \$h\$ is the width of each little bell, and it is the one decision that changes the picture. By default every group gets its own, from Silverman\'s rule of thumb, using the sample standard deviation \$s\$ of that group: \$h = 1.06\\, s\\, n^{-1/5}\$. If a group has fewer than two values, or all values equal, the fallback is \$h = 1\$.\n\nThat rule is tuned for bell-shaped data. For data with several peaks it oversmooths and the humps merge. Pass a smaller `bandwidth` (one value, applied to every group) to separate them. Too small and each point becomes its own spike.',
    ),
    BuiChartMathBlock(
      name: 'From curves to rows',
      formula:
          'y_g(t) = (G - 1 - g) + \\text{overlap}\\cdot\\frac{\\hat f_g(t)}{\\max_{g,t} \\hat f_g(t)}',
      note:
          'All curves are evaluated on one grid of 128 points that runs from the smallest value minus \$3h_{\\max}\$ to the largest value plus \$3h_{\\max}\$, where \$h_{\\max}\$ is the largest bandwidth in use; that margin is where the tails fall to zero. The curves are then divided by the single tallest density across all groups, and multiplied by `overlap` (default 1.6).\n\nThe consequence is that all groups share one vertical scale: a curve twice as tall holds twice the density, not just a bigger sample. The baseline of group \$g\$ of \$G\$ is at height \$G - 1 - g\$, so the first group in your data is the top row, and the tallest curve reaches 1.6 rows above its baseline and into the row above it.',
    ),
  ],
  story: BuiChartStory(
    who: 'Nine months of Wednesday',
    year: '',
    body:
        'Lena worked on the data team of a bike-share system in a hilly city, and she had been asked a question that sounded simple: do trips get longer in summer? Her manager wanted one chart for a quarterly review, and had said, hopefully, that it could be "something nice".\n\nShe had 600,000 trips across nine months. A line of average duration by month was easy to make and told her nothing. It moved by about 40 seconds and the manager would conclude that nothing happened. A histogram for each month was accurate and nine panels tall.\n\nThe thing she suspected was not a shift in the average at all. She thought the *shape* was changing: more short commuter hops in winter, and a second, longer group of leisure rides arriving in spring. Averages cannot show that, and she could not show it with nine histograms in a slide that would be on screen for forty seconds.\n\nShe put a sample of 2,000 trips per month into a `<Ridgeline>` from bui-charts, grouped by month in calendar order, and left the bandwidth alone. One chart, one row per month, one shared axis from 0 to 60 minutes.\n\nJanuary through March were a single sharp peak at around 8 minutes. In April a low shoulder appeared at 25 minutes. By June it was a proper second hump, and in July it was almost as tall as the first. It looked like a mountain range being born, which several people in the review mentioned, and one of them asked whether it was the Joy Division cover. It was not, but she did not argue.\n\nThe finding changed a decision. The ops team had been sizing summer rebalancing by average trip length, and so was leaving the stations near the lakefront empty by mid-afternoon. They re-planned around the second hump, and the number of empty-dock alerts at those stations dropped from 310 in July to 120 in August.\n\nLena\'s manager said the chart was nice. This was the first time in her career that nice and useful had been the same word.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'histogram',
      why:
          'When counts per bucket are what you need, and for one or two groups.',
    ),
    BuiChartRelatedRef(
      slug: 'beeswarm',
      why: 'When groups are small and every observation should be visible.',
    ),
    BuiChartRelatedRef(
      slug: 'horizon',
      why:
          'When the thing that changes across rows is a time series, not a distribution.',
    ),
  ],
);

const BuiChartDocSpec kDocHorizon = BuiChartDocSpec(
  tagline:
      'A line chart sliced into bands and folded down, so a dozen series fit where one used to.',
  summary:
      'Dashboards have a standing problem: forty series, one screen, and a line chart that is about as readable at that density as a plate of noodles. Making each line chart shorter does not help for long, because once a line is 30 pixels tall the wiggles are lost in the pixel grid.\n\nThe [horizon chart](https://en.wikipedia.org/wiki/Horizon_chart) is a way to cheat the height. Cut the vertical range of a series into equal slices, tint each slice a bit darker than the one below it, and then lay all of the slices on top of one another in a single short row. The tallest peaks are now the darkest patches, and the whole row is a quarter, or a third, of its original height. The technique was introduced for time series by Saito and colleagues in the mid-2000s, and tested rather carefully by Jeffrey Heer and his co-authors in a 2009 paper called [*Sizing the Horizon*](https://doi.org/10.1145/1518701.1518897), which is a title no other chart has earned.',
  anatomy:
      'The price is a small amount of learning. Nobody reads a horizon chart correctly on the first glance. But after a minute of explanation (darker means larger) the eye picks it up, and the chart becomes the best tool there is for scanning a lot of series for the one that did something.',
  useWhen: <String>[
    'You have many series over the same time axis and not enough vertical room: servers, sensors, stocks, sales regions.',
    'You are scanning for the one series that behaves differently, and a picture of ten rows in the height of two lines makes it easier to find.',
    'Your data has both signs and a meaningful zero: deltas, returns, deviations from a target.',
    'The viewer will see the chart often enough to learn it. A dashboard on a wall is the ideal setting.',
  ],
  avoidWhen: <String>[
    'You need to read exact values. Layers tell you the order of magnitude, not the number. Use a [time series](/charts/time-series) for that.',
    'You have three series and plenty of room. A plain line chart is clearer, and the horizon\'s compactness buys you nothing.',
    'The audience will see it once and has no time to learn the encoding. A chart that needs a two-line legend to read is a bad one for a single slide.',
    'You need to compare magnitudes across series. Each series has its own band height, so a dark row in one series is not the same size as a dark row in another.',
  ],
  reading: <String>[
    'Darker means larger. The faint layer is the first slice of the range, the darkest is the last.',
    'Green (by default) is above zero and red is below. A row that flips between them is crossing its baseline.',
    'Look across rows for the same place on the time axis: a column of dark patches means that many series spiked together.',
    'To read a row\'s size, look at the band value printed beside its name: one full layer is that much, and the shades stack.',
    'There is no hover in a horizon. The rows are for scanning. Use a line chart for the series that catch your eye.',
  ],
  tips: <String>[
    '**Comparing darkness across rows.** Each series is scaled to its own largest value. A dark row means "large for this series", not "large". Read the band value beside the name.',
    '**One huge outlier flattens the rest.** The band height comes from the largest absolute value, so a single spike makes every other point fall in the faint layer. Clip or winsorise first if the spike is noise.',
    '**Too many bands.** More than four shades are hard to tell apart. Three is usually the right trade between height and legibility.',
    '**Using it for strictly positive data with no baseline.** It works, but only half the colour scheme is used and the zero is arbitrary. A [time series](/charts/time-series) with a filled area is clearer.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Slicing a series',
      formula: '\\Delta = \\frac{\\max_t |y_t|}{B}',
      note:
          'Each series is a sequence \$y_t\$. For a series, find its largest absolute value \$m = \\max_t |y_t|\$ and divide it by the number of bands \$B\$ (default 3) to get the band height \$\\Delta = m / B\$. Every series gets its own \$\\Delta\$, so a series that moves between \$-2\$ and \$2\$ and one that moves between \$-2000\$ and \$2000\$ both use the full depth of their rows. The band height is printed under the series name.\n\nIf the series is all zeros or empty, \$\\Delta\$ falls back to 1.',
    ),
    BuiChartMathBlock(
      name: 'Folding',
      formula:
          'p_k(t) = \\min\\!\\bigl(\\Delta,\\; \\max(0,\\; y_t - k\\Delta)\\bigr), \\qquad n_k(t) = \\min\\!\\bigl(\\Delta,\\; \\max(0,\\; -y_t - k\\Delta)\\bigr)',
      note:
          'Band \$k\$ (counting from \$0\$) holds the part of the value that falls inside the \$k\$-th slice. Positive values fill the positive bands and negative values, mirrored, fill their own, so a single row shows both signs. Each band is a layer of height at most \$\\Delta\$, and every layer is drawn on the same axis from \$0\$ to \$\\Delta\$, one on top of the next.\n\nA value that is missing is left blank in every band, not drawn as zero.',
    ),
    BuiChartMathBlock(
      name: 'Shade',
      formula:
          '\\alpha_k = 0.3 + 0.7\\,\\frac{k + 1}{B}, \\qquad k = 0, \\dots, B - 1',
      note:
          'Layer \$k\$ is filled with an opacity that grows with \$k\$, so the deepest slice is the darkest. Positive layers use the `positive` colour (the theme\'s good colour by default) and negative layers use `negative` (the bad colour). With the default \$B = 3\$ the opacities are about 0.53, 0.77 and 1.0.\n\nMore bands make each row shorter for the same range but harder to read, because the eye has to tell more shades apart. Three is a sensible start. Two is nearly a plain area chart.',
    ),
  ],
  story: BuiChartStory(
    who: 'Fourteen servers and a Tuesday',
    year: '',
    body:
        'Tomasz was on call for a fleet of fourteen database replicas, which meant that on a bad night he was looking at fourteen CPU graphs and a phone that had not stopped vibrating since two in the morning. The graphs lived in a dashboard with a tall grid of line charts, and the grid needed scrolling.\n\nThe thing about scrolling is that you cannot see a pattern across the rows you are not looking at. He kept finding a spike in the fifth graph and then wondering whether the third had spiked at the same moment, scrolling back, and losing the fifth. This is not a skill problem. It is a screen problem.\n\nHe wanted all fourteen on one screen, with shared time, and sensitive enough to show that a replica had started drifting a point or two off its own normal. The metric was the deviation of CPU from each replica\'s 7-day mean, so it had both signs, and zero meant "as usual".\n\nHe rebuilt the panel as a `<Horizon>` from bui-charts, with one field per replica, three bands, and a 15-minute time axis. The fourteen rows fit in the height that used to hold three line charts, and nobody had to scroll.\n\nThe pattern was obvious at once: a thin column of dark red running across rows six to nine at 02:10, two replicas whose CPU had dropped well below normal and two that went up. In a grid of line charts he had read it as four separate incidents. In the horizon it was one: a failover. A leader had gone away and the load had moved.\n\nThat changed the postmortem. The team had been chasing four alert rules, and the fix was a single health-check that took 40 seconds to notice the failover. After the check was tightened, pages per failover dropped from 11 to 2, and Tomasz started getting uninterrupted sleep for the first time that quarter.\n\nHe is told the horizon chart looks like a barcode that went to art school. He has stopped correcting people.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'time-series',
      why:
          'When you have a few series and enough height to read the exact values.',
    ),
    BuiChartRelatedRef(
      slug: 'heatmap',
      why:
          'When you want to see magnitude as colour over time and value buckets, not folded bands.',
    ),
    BuiChartRelatedRef(
      slug: 'ridgeline',
      why:
          'When the rows are distributions of a value instead of series over time.',
    ),
  ],
);

const BuiChartDocSpec kDocSpectrogram = BuiChartDocSpec(
  tagline:
      'A signal\'s frequencies over time: time across, frequency up, power as colour.',
  summary:
      'A waveform tells you how loud something was and when. It tells you almost nothing about what it was. A flute and a trombone playing the same note at the same volume draw similar-looking squiggles, and a human can tell them apart in a tenth of a second. The information is in the frequencies, and a [spectrogram](https://en.wikipedia.org/wiki/Spectrogram) is the picture of those.\n\nSpectrograms have been around since the 1940s, when Bell Labs built a machine that turned speech into a visible pattern, and a book titled *Visible Speech* was published on the premise that people could be trained to read it. (Few were. It turns out that listening is quicker.) Today the same picture is the front end of speech recognition, bird-song identification, vibration analysis in machines, and the sonar of almost anything.',
  anatomy:
      'The reading is straightforward once you have seen a few. A steady note is a horizontal line. A siren is a diagonal. A drum hit is a vertical smear from bottom to top, because a click contains every frequency at once. The difficulty is not the reading but the one setting that changes what you see: the window.',
  useWhen: <String>[
    'You have a signal sampled at a steady rate and the question is *which frequencies, when*: audio, vibration, EEG, radio, a heartbeat, a turbine.',
    'You are looking for events that are hard to see in the waveform: a bearing starting to whine, a bird call under traffic noise.',
    'You want to see a trend in the frequency content: pitch gliding, a harmonic fading, a hum that comes and goes.',
    'You need to compare two recordings by structure rather than by loudness.',
  ],
  avoidWhen: <String>[
    'The signal is not evenly sampled. The chart takes the median step and assumes it holds. Resample first or the frequency axis is fiction.',
    'You only need the overall spectrum. A single spectrum, not a function of time, is clearer as a [line](/charts/trend) of power against frequency.',
    'You care about phase. A spectrogram keeps the magnitude and throws the phase away.',
    'The signal is very short (fewer samples than the window). There are no full windows, so nothing is drawn.',
  ],
  reading: <String>[
    'Time runs left to right in seconds, frequency runs bottom to top in Hz, and the top of the axis is half the sample rate.',
    'The default colour scheme is magma: dark is quiet, bright is loud. Values are in dB, so a step of 10 is ten times the power.',
    'A horizontal line is a steady tone. A stack of evenly spaced lines is a note with its harmonics.',
    'A diagonal is a sweep (rising or falling pitch). A vertical stripe is a click or an onset.',
    'Hover a cell to read its time, frequency and level in dB.',
  ],
  tips: <String>[
    '**Window size is a choice, not a default to ignore.** A 256-sample window at 8 kHz resolves about 31 Hz and lasts 32 ms. If your tones are closer than that, they will fuse into one, if your events are shorter, they will smear. Try both before you conclude anything.',
    '**Wrong time units.** The frequency axis is only in Hz if your `x` is in seconds. Pass milliseconds and every frequency is 1000 times too small.',
    '**[Aliasing](https://en.wikipedia.org/wiki/Aliasing).** Anything above half the sample rate folds back into the picture as a lower frequency. The spectrogram cannot tell you it did. Filter before sampling.',
    '**Reading dB as linear.** A cell that looks twice as bright is not twice the energy. Ten decibels is a factor of ten in power, so small colour changes can be large physical ones.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'The short-time Fourier transform',
      formula:
          'w_n = \\tfrac12 - \\tfrac12\\cos\\!\\Bigl(\\frac{2\\pi n}{N-1}\\Bigr), \\qquad X_k = \\sum_{n=0}^{N-1} w_n\\, x_{s+n}\\, e^{-2\\pi i k n / N}',
      note:
          'The signal is \$x_n\$, sampled at a steady rate. The chart reads the rate from your `x` column: it takes the median of the positive gaps between consecutive times, calls that the sample step \$\\delta\$, and sets \$f_s = 1/\\delta\$. Pass time in seconds and the frequency axis is in Hz. Non-finite samples count as zero.\n\nThe signal is cut into windows of \$N\$ samples (`window_size`, default 256, rounded up to a power of two, at least 8). Each window is multiplied by a [Hann taper](https://en.wikipedia.org/wiki/Hann_function), which fades its edges to zero so that the cut does not leak energy across the spectrum, and then transformed with a fast Fourier transform.',
    ),
    BuiChartMathBlock(
      name: 'Power in decibels',
      formula:
          'P_k = \\frac{|X_k|^2}{N}, \\qquad L_k = 10\\,\\log_{10}\\!\\bigl(P_k + 10^{-12}\\bigr), \\qquad f_k = \\frac{k\\, f_s}{N}',
      note:
          'Each window gives the bins \$k = 0, \\dots, N/2 - 1\$, the lower half of the spectrum (the upper half is a mirror image for a real signal, and the top bin is the Nyquist limit \$f_s/2\$). Bin \$k\$ is centered on \$f_k = k f_s / N\$ and spans one bin width \$f_s / N\$.\n\nThe cell\'s colour is the power in decibels. A tiny constant keeps the logarithm finite where the power is zero.',
    ),
    BuiChartMathBlock(
      name: 'The window trade-off and the hop',
      formula:
          '\\Delta f = \\frac{f_s}{N}, \\qquad \\Delta t = \\frac{N}{f_s}, \\qquad \\Delta f \\cdot \\Delta t = 1',
      note:
          'A window of \$N\$ samples lasts \$N/f_s\$ seconds and separates frequencies that are about \$f_s/N\$ Hz apart, so one number sets both resolutions: a long window sees close pitches clearly and smears events in time, and a short window pins the moment and blurs the pitch. You cannot have both, which is the Heisenberg-style uncertainty of signal analysis.\n\nWindows advance by a hop of \$\\lfloor N(1 - \\text{overlap})\\rfloor\$ samples (`overlap` is clamped to 0 to 0.95, default 0.5, and the hop is at least one sample). Only full windows are used, so a tail shorter than \$N\$ samples is dropped. Each cell is drawn as wide as one hop, starting at the window\'s first sample. Overlap gives smoother columns without changing the trade-off.',
    ),
  ],
  story: BuiChartStory(
    who: 'The hum at 2.4 kilohertz',
    year: '',
    body:
        'Amira was a reliability engineer at a small company that made industrial fans, and she had a customer who was convinced that one of the fans "sounded different on Thursdays". The customer had said this on three calls. Amira had the manner of a person who has decided to believe a statement only when it comes with data.\n\nThe fan had a vibration sensor sampling at 10 kHz, and it had been logging for weeks. She pulled a 30-second capture from a Wednesday and one from a Thursday and plotted both waveforms. They looked identical: a fuzzy band of noise of the same height. The customer was either delusional or hearing something the waveform could not show.\n\nWhat the waveform could not show was frequency. She needed a picture in which a fault that lived at one specific pitch would show as one specific line, and in which a Thursday-only behaviour would show as a line that started partway through.\n\nShe loaded the Thursday capture into a `<Spectrogram>` from bui-charts with a window of 1024 samples, so that each bin was about 10 Hz wide, and left everything else alone. Time and value, two accessors, and a magma map she did not need to choose.\n\nIt was there at once: a thin bright line at 2.4 kHz that began about eight seconds in and stayed. Wednesday\'s capture had no such line. A bright line that starts in the middle of a recording is a mechanical event, and the shaft that drove the fan had a single bearing at that rotation rate.\n\nThey replaced the bearing the following week. The line was gone, and the average vibration energy in the 2 to 3 kHz band dropped by about 14 dB. The customer said it sounded the same, which Amira took as the best possible review.\n\nShe keeps a screenshot of the line on her desktop. She calls it the Thursday, which is not an exact translation of what it is but has stuck.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'heatmap',
      why:
          'When your grid is already time against value buckets and you do not need a Fourier transform.',
    ),
    BuiChartRelatedRef(
      slug: 'oscilloscope',
      why: 'When you want the waveform itself in time, not its frequencies.',
    ),
    BuiChartRelatedRef(
      slug: 'eye-diagram',
      why:
          'When the signal is a high-speed digital link and you want to see its timing margin.',
    ),
  ],
);

const BuiChartDocSpec kDocAttentionMap = BuiChartDocSpec(
  tagline:
      'A grid of weights between queries and keys, one cell per pair, darker where the weight is higher.',
  summary:
      'When a language model reads "the animal didn\'t cross the street because it was too tired", something inside it has to decide what "it" refers to. That decision is made by attention: for every word, the model computes how much to look at every other word. Those numbers form a table, one row per word doing the looking and one column per word being looked at. An attention map is that table, coloured.\n\nThe picture is simple and, since the transformer architecture arrived in 2017, it has become the first thing people draw when they want to look inside a model. Row by row, you can see which tokens a token leaned on. A bright diagonal means "I mostly look at myself". A bright column means "everybody looks at this one word", which is frequently the first token or a full stop, to the endless amusement of people who hoped it would be profound.',
  anatomy:
      'The chart is useful beyond language models: any matrix of non-negative weights between two lists of labels fits. Translation alignments, co-occurrence tables, routing weights in a mixture of experts. If it is rows of things that look at columns of things, this is how you see it.',
  useWhen: <String>[
    'You want to see which input tokens a model attended to while producing each output or hidden state.',
    'You have a matrix of relationships between two lists of labelled items, for instance source and target words in a translation alignment.',
    'You are debugging a single head or a short sequence, up to a few dozen tokens, where each cell is still readable.',
    'You teach, or write, about transformers and want a picture of attention that is honest about being a table.',
  ],
  avoidWhen: <String>[
    'The sequence has hundreds of tokens. Cells shrink to dots and the labels overlap. Average over heads, pool, or pick a window.',
    'You need to say what the model *relies on*. Attention weights are not an explanation of the output, and [the literature has argued about this](https://arxiv.org/abs/1902.10186) for years. Treat the map as a hint, not as evidence.',
    'The rows are not comparable to each other. A matrix of raw scores with different scales per row will light up the largest row and hide the rest. Normalise first.',
    'The matrix has negative entries that matter. The colour scheme is sequential, so sign is not shown. Use a diverging scheme in a [heatmap](/charts/heatmap).',
  ],
  reading: <String>[
    'Rows are queries, columns are keys. Read along a row to see where that token looked.',
    'A dark diagonal means tokens attend to themselves. A dark band just below it means they attend to the previous token.',
    'A dark column means one key is a magnet for everyone else. Check whether it is the first token or a delimiter before you get excited.',
    'In a causal model the cells above the diagonal are empty or zero, because tokens cannot look at the future. A triangle is the correct picture.',
    'Hover a cell for its query, key and weight.',
  ],
  tips: <String>[
    '**Attention is not explanation.** A high weight says the model mixed that token\'s value in strongly, not that it caused the answer. Be careful what you claim from a map.',
    '**Which head, which layer?** Models have dozens of heads, and each map is one of them. Averaging them is common and hides the sharp heads. Say which one you are showing.',
    '**Rows and columns swapped.** Weights go row by row, one row per query. If your matrix is transposed the picture still draws, but the story it tells is the reverse.',
    '**Long sequences with values on.** Beyond 12 columns the numbers are hidden for a reason. Forcing them on with `show_values` gives you an unreadable grid.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Where the numbers come from',
      formula:
          'A_{ij} = \\frac{\\exp\\bigl(q_i \\cdot k_j / \\sqrt{d_k}\\bigr)}{\\sum_{j\'} \\exp\\bigl(q_i \\cdot k_{j\'} / \\sqrt{d_k}\\bigr)}, \\qquad \\sum_j A_{ij} = 1',
      note:
          'The chart does not compute attention. It draws the numbers you give it. In a standard [transformer](https://arxiv.org/abs/1706.03762) layer, a token\'s query \$q_i\$ is compared with every key \$k_j\$ by a scaled dot product, and a softmax turns each row of scores into weights that are positive and sum to 1. For a head with key dimension \$d_k\$ that gives the matrix \$A\$ below. The chart\'s `weights` parameter is that matrix, flattened row by row. Row \$i\$ (a query) is drawn at the top when it is first, as in a matrix. Column \$j\$ (a key) is along the bottom.',
    ),
    BuiChartMathBlock(
      name: 'What gets drawn',
      formula: '',
      note:
          'With \$L_q\$ queries and \$L_k\$ tokens, `weights` must hold \$L_q \\times L_k\$ values: the cell at row \$i\$ and column \$j\$ is entry \$i L_k + j\$. A missing weight (the list is too short) is left empty rather than drawn as zero. If you leave out `queries` the rows use the same labels as `tokens`, which is the self-attention case.\n\nEach cell is a unit square centered at integer coordinates, separated from its neighbours by a 1 pixel gap, and coloured by the weight through a sequential scheme (`Blues` by default. Pass `scheme` for another). The axes are labelled *Query* and *Key*.',
    ),
    BuiChartMathBlock(
      name: 'Printing the values',
      formula:
          '\\sum_{j=1}^{L_k} A_{ij} \\approx 1 \\quad \\text{for every row } i',
      note:
          'Weights are written in their cells with two decimals when there are 12 or fewer columns, because beyond that the cells are too small for text. Pass `show_values={true}` to force them on or `false` to force them off.\n\nA useful sanity check: every row of a softmax attention map sums to 1, so the sum of a row\'s printed numbers should be close to 1 up to rounding. If it is not, you are drawing pre-softmax scores or a column-wise normalisation, and the picture says something different.',
    ),
  ],
  story: BuiChartStory(
    who: 'The pronoun problem',
    year: '',
    body:
        'Joaquín taught the first week of a machine-learning bootcamp, which meant he had forty students, one projector and the unenviable task of explaining attention in a morning. His previous attempt had involved a matrix equation and a lot of silence.\n\nThis time he wanted something with a punchline. He took a small pretrained model, fed it the sentence "The trophy didn\'t fit in the suitcase because it was too big", extracted the attention weights from one head in the middle layers, and prepared to show that the model knew what "it" meant.\n\nThe first picture he drew was a table of numbers with 11 columns and 11 rows. It was true. It was not what anyone in the room could read, and a student in the second row asked whether the red cells meant a bug.\n\nHe needed the same matrix as a picture a nervous beginner could scan: tokens down the side, tokens along the bottom, darker where the weight is higher, and each weight in its cell for the one person who wants to check. That is a very specific shape, and he had it already.\n\nHe passed the token list and the flat weights to an `<AttentionMap>` in bui-charts, with `tokens` and `weights` and nothing else. The "it" row had its darkest cell under "trophy", at 0.41, and a weaker one under "suitcase", at 0.22. The room got it immediately. A hand went up: "so it picked the right one?"\n\nHe said yes, and then spent ten minutes on the more interesting part. The same head, on the sentence with "small" instead of "big", did not flip. Attention was one ingredient, not the whole decision. The students filled the board with questions, and the survey at the end of the week gave the session an average of 4.7 out of 5, the best of the course, ahead of the free lunch.\n\nJoaquín keeps the first table of numbers in his slides, as a warning. The picture is the same data, he tells the next class, just better dressed.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'heatmap',
      why:
          'When the grid is values over time and value buckets, or you need a diverging colour scale.',
    ),
    BuiChartRelatedRef(
      slug: 'sankey-matrix',
      why:
          'When you also want to see the flows between rows and columns, with exact values.',
    ),
    BuiChartRelatedRef(
      slug: 'chord-diagram',
      why:
          'When the matrix is a small set of relationships between the same items and a circle reads better.',
    ),
  ],
);

const BuiChartDocSpec kDocWaffle = BuiChartDocSpec(
  tagline:
      'A grid of squares, filled in order, so a share of a whole is something you can count.',
  summary:
      'Tell a room that 37% of its users are on mobile and the room nods. Show it a hundred squares with thirty-seven of them coloured in and the room *sees* it, because the human visual system is better at counting small things than at judging the angle of a pie slice. That is the whole case for the waffle chart.\n\nIt is the pie chart\'s friendlier cousin, named for the grid it looks like on the plate, and it has become a favourite of infographic designers and newsrooms. The classic form is ten rows by ten columns, so every square is exactly one percent, and the reader never needs a ruler or a calculator. It also survives the thing that quietly destroys pie charts, which is having an audience that cannot judge angles but can count.',
  anatomy:
      'It does have one limit worth knowing before you start: a waffle is a part-to-whole picture of a single whole. It shows you what share each category has, and nothing else. For that job it is hard to beat, for anything harder, it will politely stay quiet.',
  useWhen: <String>[
    'You want to show a handful of shares of one whole and have people take away the number: 12% of orders, 37% on mobile.',
    'The audience is general, or in a hurry, or both. Counting squares needs no training.',
    'You want a percentage to feel like people. A grid of a hundred can stand for a hundred users, and that is a different message from a slice.',
    'You have between two and six categories. That is where colours stay distinguishable and the blocks stay chunky.',
  ],
  avoidWhen: <String>[
    'Differences between shares are small. Two blocks of 31 and 33 squares look alike, and the chart cannot help. A sorted bar chart is sharper.',
    'There are many categories. Past about six, colours blur and tiny categories shrink to one or two squares that nobody can find.',
    'You need to compare shares across several totals. The chart shows one whole at a time. Use a [Mekko](/charts/mekko) when the size of the whole varies too.',
    'You need exactness beyond a square. At 10 by 10 the resolution is 1%. A share of 0.4% rounds to zero or to one full square, depending on the leftovers.',
  ],
  reading: <String>[
    'Count squares of one colour. On the default 10 by 10 grid, each square is 1% of the whole.',
    'Read the grid in reading order: the first category in your data starts at the top left and the later ones follow.',
    'Compare blocks by how many rows they fill, not by area impressions. A block of 20 squares is two rows, easy to see.',
    'Hover a square for its category name, and use the legend to switch categories off.',
  ],
  tips: <String>[
    '**Rounding is visible.** The squares sum to exactly the grid, but a category\'s share is rounded to the nearest square. On a 10 by 10 grid, 12.4% and 11.6% both become 12 squares.',
    '**Tiny categories.** A share below half a square can end up with zero squares or with one, depending on how the leftovers fall. Group tiny categories into "Other" so the chart is not deciding for you.',
    '**Order carries a message.** Blocks fill from the top left in data order, and the eye treats the first as the most important. Sort on purpose.',
    '**A waffle is not a time series.** Two waffles side by side for two periods are fine for a quick before-and-after, for more than two, switch to a chart whose axis is time.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'From values to squares',
      formula: 'e_i = M\\,\\frac{v_i}{\\sum_j v_j}',
      note:
          'You pass one row per category, each with a name and a value \$v_i\$. Only finite, positive values count; anything else gets zero squares. With a grid of \$R\$ rows and \$C\$ columns (default \$10 \\times 10\$) there are \$M = RC\$ squares to hand out, and each category\'s exact share of them is proportional to its value.\n\nSquares are whole objects, so the exact shares have to be rounded, and rounding each one on its own makes the total drift: three equal categories on 100 squares would each get 33, and a square would be left over. The chart uses the [largest-remainder method](https://en.wikipedia.org/wiki/Largest_remainder_method).',
    ),
    BuiChartMathBlock(
      name: 'Largest remainder',
      formula:
          'n_i = \\lfloor e_i \\rfloor + \\mathbb{1}\\bigl[\\, i \\text{ is among the } r \\text{ largest } e_j - \\lfloor e_j \\rfloor \\bigr], \\qquad r = M - \\sum_j \\lfloor e_j \\rfloor',
      note:
          'Every category first gets \$\\lfloor e_i \\rfloor\$ squares, the whole part of its share. The squares that are left, \$M - \\sum_i \\lfloor e_i \\rfloor\$, are handed out one each to the categories with the largest fractional parts \$e_i - \\lfloor e_i \\rfloor\$, in descending order. Only categories with a positive value are eligible.\n\nThe result always adds up to exactly \$M\$ squares, and no category is ever more than one square away from its exact share. For three equal categories on 100 squares the counts are 34, 33 and 33, and which one gets the extra is decided by the order of the data. If every value is zero or missing, nothing is filled.',
    ),
    BuiChartMathBlock(
      name: 'Layout',
      formula: '',
      note:
          'Categories are laid out in the order of your data, filling the grid row by row from the top left: the first category takes the first \$n_1\$ squares, the second takes the next \$n_2\$, and so on. Squares not given to anybody (when there is nothing to show) are left empty. The `gap` (default 0.12) is the space between squares as a share of a square, clamped to 0 through 0.9.\n\nThis means that the order you pass is the order you read. Sort largest first and the biggest block anchors the top left. Leave the order alone if it has a meaning, such as a funnel stage or a time period.',
    ),
  ],
  story: BuiChartStory(
    who: 'A hundred customers, give or take',
    year: '',
    body:
        'Hanna led the customer research team at an online bookshop that was famous within the company for a monthly all-hands in which one slide, one slide only, had to answer "who actually buys from us?". Her predecessor had used a pie chart with seven slices, and nobody had ever been able to say what the fifth one was.\n\nThe data was good. A survey of 2,300 customers sorted them into how they usually bought: 41% for themselves, 23% as gifts, 17% for a book club, 11% for school or work, 6% for a child, and 2% who answered "other" and, in the comments, "it is complicated".\n\nThe problem with these numbers was not accuracy. It was that nobody remembered them. The finance director had once recalled the "gifts" slice as "about half", and that went into a planning document, where it lived for a quarter.\n\nWhat she wanted was a picture where 41% looked like forty-one of something, and where a person could look away, look back, and still count. She also wanted the 2% to be visible without a magnifier and to be honest about being small.\n\nShe built the slide with a `<Waffle>` from bui-charts: name, value, the survey shares, the default 10 by 10 grid. The component rounded 41, 23, 17, 11, 6 and 2 to squares that totalled exactly one hundred. The 2% sat at the bottom right as two squares that people noticed and mentioned at the end of the meeting.\n\nThe slide got the first laughs a market-research presentation in that building had ever had. Someone counted the gift squares aloud and got 23 on the first try, and a person from logistics said he finally knew what to do with the gift-wrap budget. In the next planning round the "about half" had become "23%", and the wrapping line was cut by a third.\n\nThe finance director has asked for every share-of-whole slide to be a waffle since. He has not asked about the two squares, but he looks at them.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'mekko',
      why:
          'When the whole is not one thing: columns of different sizes, each split into shares.',
    ),
    BuiChartRelatedRef(
      slug: 'warped-waffle',
      why:
          'When you want the same count-the-squares feeling in a shape that is not a plain grid.',
    ),
    BuiChartRelatedRef(
      slug: 'lollipop',
      why:
          'When comparing the exact sizes of a few categories matters more than the count.',
    ),
  ],
);

const BuiChartDocSpec kDocHRDiagram = BuiChartDocSpec(
  tagline:
      'Stars placed by temperature and brightness, where their whole life story turns out to be a map.',
  summary:
      'Scatter a few thousand stars by how hot they are and how bright they are, and they do not fall in a cloud. They fall in bands: a long diagonal stripe, a puddle of faint hot things in the lower left, a scattering of enormous cool ones in the upper right. Each band is a stage of a star\'s life, which means a chart with no time axis has somehow drawn the history of the universe\'s furnaces.\n\n[Ejnar Hertzsprung](https://en.wikipedia.org/wiki/Ejnar_Hertzsprung) made the first version around 1911 and [Henry Norris Russell](https://en.wikipedia.org/wiki/Henry_Norris_Russell) arrived at the same picture independently a couple of years later, which is why it carries both their names and a hyphen that nobody has ever had the energy to dispute. The convention they left behind is the strange part: temperature runs from hot on the left to cool on the right, backwards from every other chart you own. It is a historical accident, inherited from spectral classes, and the diagram has been defended against reform ever since.',
  anatomy:
      'The chart keeps the convention. You hand it a temperature and a luminosity per star, and it flips the axis, takes the logarithm of both and colours each dot by temperature using a blackbody gradient from deep orange to blue-white. Optionally it also sizes the dot by radius, which turns out to be the quickest way to see why a red giant is called one.',
  useWhen: <String>[
    'You have a catalogue with temperature and luminosity (or absolute magnitude converted to luminosity) and want to classify stars by evolutionary stage.',
    'You are plotting a star cluster and want to find the turn-off point from the main sequence, which dates the cluster.',
    'You want to show students where the Sun is, what it will become and what happens to the stars that are too big to stay.',
    'You want a size channel for radius, to see that a bright cool star is simply a very large one.',
  ],
  avoidWhen: <String>[
    'You have only colour and apparent magnitude. Without distances, apparent brightness mixes distance with luminosity and the bands blur into a cloud.',
    'Your temperatures come from a rough colour index with large errors. The chart will make precise claims about stars that you cannot make.',
    'You need to compare stellar masses. Mass is not a plotted variable here. It is read from the position on the main sequence, and only there.',
    'The audience will read the left-to-right axis as time or growth. Explain the reversal once, aloud.',
  ],
  reading: <String>[
    'Find the main sequence, the diagonal band from the hot bright upper left to the cool faint lower right. Most stars, the Sun among them, are on it, burning hydrogen.',
    'Look above it and to the right: red giants and supergiants. They are cool, so they would be dim, but they are so large that they are luminous.',
    'Look below it and to the left: white dwarfs. Hot, faint, tiny. They are what is left when a star runs out.',
    'Hover a dot for its values. If you passed a radius, compare dot sizes: along a diagonal of equal slope, size should grow steadily.',
  ],
  tips: <String>[
    '**Reading the x axis as normal.** Temperature decreases to the right. Fix this in your head before you annotate the chart.',
    '**Non-positive values.** Both axes are logarithmic, so a temperature or luminosity of zero or below cannot be placed. Filter those rows out first.',
    '**Luminosity units.** The axis is labelled in solar luminosities. If you pass watts or magnitudes, the labels will be wrong by many orders of magnitude without any warning.',
    '**Colour is not an extra variable.** It repeats the temperature. Do not tell the audience that blue stars are special beyond being hot.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'Two logarithmic axes, one of them reversed',
      formula: '',
      note:
          'Each row gives an effective temperature \$T\$ in kelvin and a luminosity \$L\$ in solar units. Both axes use a base-10 logarithmic scale. The temperature axis is reversed, so the hottest stars are on the left, and the luminosity axis runs upward. Stellar temperatures run from a couple of thousand kelvin to tens of thousands, and luminosities from a millionth of the Sun\'s to a million times it, so linear axes would crush almost everything into one corner.',
    ),
    BuiChartMathBlock(
      name: 'Why radius draws straight lines',
      formula:
          'L = 4\\pi R^{2}\\sigma T^{4} \\quad\\Longrightarrow\\quad \\frac{L}{L_\\odot} = \\left(\\frac{R}{R_\\odot}\\right)^{2}\\left(\\frac{T}{T_\\odot}\\right)^{4}\n\\log_{10} L = 2\\log_{10} R + 4\\log_{10} T + \\text{const}',
      note:
          'A star\'s luminosity is set by its surface area and its temperature. For a blackbody with the [Stefan-Boltzmann](https://en.wikipedia.org/wiki/Stefan%E2%80%93Boltzmann_law) constant \$\\sigma\$, and measured relative to the Sun, the two are tied by the relations below. Taking logarithms turns the power laws into a straight line of fixed slope.',
    ),
    BuiChartMathBlock(
      name: 'Colour and size',
      formula: '',
      note:
          'Colour is a function of \$\\log_{10} T\$ only, mapped on a gradient of eight stops from orange-red through white to pale blue. It is a decoration of the axis, not an independent measurement, and it is there because it is how the stars actually look. If you pass a `radius` accessor, each dot\'s size is mapped from the radius column onto a range of 3 to 30 px; without it all dots use `point_size` (6 px by default). Dots have no outline.\n\nA line of constant radius is a line of constant \$\\log R\$, so on these axes it has a fixed slope of 4 in \$\\log L\$ per unit of \$\\log T\$. Bigger stars sit higher and to the right, which is why the giants and supergiants live in the upper right and the white dwarfs, at roughly the size of the Earth, live at the bottom.',
    ),
  ],
  story: BuiChartStory(
    who: 'The cluster that was older than it looked',
    year: '',
    body:
        'Zainab was an astronomy PhD student with a catalogue of 4,800 stars in a globular cluster and a supervisor who asked, every Monday, whether she had the age yet. The data were fine. The temperatures came from spectra and the luminosities from distance-corrected photometry. She had a spreadsheet, a deadline, and a supervisor who treated the word soon as a unit.\n\nA cluster\'s age is hidden in a single place on a diagram: the point where stars leave the main sequence. Massive stars burn fast and leave first, so the older the cluster, the lower the turn-off. But that only works if you plot it the traditional way, and the first thing she had tried was a plain scatter with linear axes, which looked like a comet stuck to the corner of the page.\n\nWhat she needed was the standard picture, logarithmic on both sides, hot on the left, with colour so she could trust her eye in the crowd. A paper figure would be done in a plotting package. She wanted a first look inside the tool she was already using to clean the data, with the cluster in a table she could filter.\n\nShe passed the catalogue to `<HrDiagram>` in bui-charts with temperature and luminosity columns, and the radius from her fitting as the optional size. The main sequence appeared as a clean orange-to-white stripe, and above it, a thick branch of enlarged dots curved up and to the right. The turn-off was easy to see: a sharp knee at about 6,300 K and 1.5 solar luminosities.\n\nThat knee corresponds to stars of about 0.85 solar masses, and from the lifetimes of such stars her age came out at roughly 11 billion years, close to her first guess but with something new: a small cluster of bright blue stars above the knee that had no business being there. They turned out to be stars that had merged, [blue stragglers](https://en.wikipedia.org/wiki/Blue_straggler), and the cluster was dense enough to cook a few.\n\nZainab gave the age on Monday with an error bar and a footnote. Her supervisor looked at the figure, asked where the radius legend was, and then, for the first time in her experience, said nothing about the schedule.\n\nThe paper\'s second figure was the same chart with the stragglers circled. The cluster had been hiding a small crime scene in plain sight, and it took logarithms and a reversed axis to show it.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'xy-chart',
      why:
          'When you want a general scatter with your own axes and scales rather than the astronomical convention.',
    ),
    BuiChartRelatedRef(
      slug: 'ternary',
      why:
          'When your three variables are proportions of a whole, as in mineral compositions, rather than two physical measurements.',
    ),
    BuiChartRelatedRef(
      slug: 'beeswarm',
      why:
          'When you want to compare the distribution of one variable, for example temperature, across groups of stars.',
    ),
  ],
);

const BuiChartDocSpec kDocRamachandran = BuiChartDocSpec(
  tagline:
      'The two backbone angles of every amino-acid residue, on one square that shows which folds are possible.',
  summary:
      'A protein is a chain, and a chain can only bend where it has joints. Along the backbone each residue has two joints that matter, rotations called phi and psi. Spin them freely and you would expect any pair of angles to be possible. They are not. Atoms get in each other\'s way, so most of the square from minus 180 to plus 180 degrees is off limits, and the allowed patches are the shapes that proteins are actually built from.\n\n[G. N. Ramachandran](https://en.wikipedia.org/wiki/Ramachandran_plot) drew this in 1963 with his colleagues C. Ramakrishnan and V. Sasisekharan at the University of Madras, working out by hand and by hard-sphere geometry which angle pairs avoid steric clashes. The idea was to predict from geometry which regions should be full and which empty, and as measured structures piled up the map held.',
  anatomy:
      'That is why the plot is still the first sanity check on a structure. If a refined model has residues in the forbidden zones, either the protein is doing something interesting or someone has made a mistake, and statistically the second is much more likely.',
  useWhen: <String>[
    'You want a first quality check on a protein model, a crystal structure or a simulation snapshot: are the angles in plausible places?',
    'You want to show the secondary-structure content of a protein at a glance. A helical protein piles up in one patch, a beta-barrel in another.',
    'You are following a simulation and want to see which residues moved from one region to another.',
    'You teach structural biology and want students to see why helices and sheets exist.',
  ],
  avoidWhen: <String>[
    'You need a verdict on every residue. The chart shows a cloud, not a list of violations. Use a validation tool for per-residue outliers.',
    'You are comparing proteins of very different sizes by eye. A small protein makes a sparse plot, and the shape means less.',
    'You want to separate glycine, proline and general residues. Draw one chart per class, since their allowed regions differ.',
    'Your angles are in radians. The axes are labelled in degrees and will show a tiny dot in the middle.',
  ],
  reading: <String>[
    'Look for the three main clusters and name them: alpha helix on the left towards the bottom, beta sheet in the top left, left-handed region on the right.',
    'Notice the empty areas. They are not missing data but forbidden territory. A lone point in one is worth looking up.',
    'Check the edges. A cluster that appears to be cut at \$\\pm 180^{\\circ}\$ continues on the other side.',
    'Hover a point to read its exact angles, then trace it back to the residue in your own data.',
  ],
  tips: <String>[
    '**Radians versus degrees.** The axes are fixed from minus 180 to plus 180 degrees. Convert before plotting.',
    '**Forgetting the wrap.** The left and right edges are the same angle, as are the top and bottom. A cluster that is sliced by the border is one cluster.',
    '**Mixing residue types.** Glycine and proline have different allowed regions from everything else. A single combined plot hides outliers of one type inside the permitted area of another.',
    '**Treating density as quality.** A beautiful Ramachandran plot is necessary, not sufficient. Models can be refined into the allowed regions while the structure is still wrong.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'What phi and psi are',
      formula:
          'n_1 = b_1\\times b_2,\\quad n_2 = b_2\\times b_3,\\qquad \\theta = \\operatorname{atan2}\\!\\left(\\frac{(n_1\\times n_2)\\cdot b_2}{\\lVert b_2\\rVert},\\; n_1\\cdot n_2\\right)',
      note:
          'Both are [dihedral](https://en.wikipedia.org/wiki/Dihedral_angle) (torsion) angles. For four consecutive atoms with bond vectors \$b_1, b_2, b_3\$, the angle between the plane through the first three and the plane through the last three is the quantity below. For residue \$i\$, \$\\varphi\$ is measured about the N to C\$\\alpha\$ bond using atoms C\$_{i-1}\$, N\$_i\$, C\$\\alpha_i\$, C\$_i\$, and \$\\psi\$ about C\$\\alpha\$ to C using N\$_i\$, C\$\\alpha_i\$, C\$_i\$, N\$_{i+1}\$. This chart does not compute these; you supply the angles, in degrees, from your structure software.',
    ),
    BuiChartMathBlock(
      name: 'What the chart does with them',
      formula: '',
      note:
          'Each residue becomes one point at \$(\\varphi, \\psi)\$. Both axes are fixed to \$[-180^{\\circ}, 180^{\\circ}]\$ with tick labels in degrees, whatever your data contain, so the square is always the whole square and a point near one edge is really near the opposite one too: the plane is a torus, and an angle of \$-179^{\\circ}\$ is two degrees from \$+179^{\\circ}\$, not 358.\n\nNothing is binned, smoothed or classified. The chart does not draw the allowed regions for you. The density of your own points is the picture. That is deliberate, because the allowed regions depend on the residue type and the reference set you trust.',
    ),
    BuiChartMathBlock(
      name: 'Landmarks to expect',
      formula: '',
      note:
          'In a typical protein, residues gather in three places: the right-handed [alpha helix](https://en.wikipedia.org/wiki/Alpha_helix) near \$(-60^{\\circ}, -45^{\\circ})\$, the beta-sheet region in the upper left around \$(-120^{\\circ}, +130^{\\circ})\$, and a smaller patch for the left-handed helix near \$(+60^{\\circ}, +45^{\\circ})\$. Glycine has no side chain and wanders almost anywhere; proline\'s ring locks \$\\varphi\$ near \$-63^{\\circ}\$.',
    ),
  ],
  story: BuiChartStory(
    who: 'A structure that was too good to be true',
    year: '',
    body:
        'Lucía was a crystallographer finishing a model of an enzyme that had resisted three previous attempts by her lab, a record that the lab kept on a whiteboard under the heading Previous Attempts. The data were at 2.1 angstroms, the fit statistics were improving, and she was one deposition form away from not thinking about it ever again.\n\nHer refinement software said everything was converging nicely. That is exactly the kind of sentence that precedes a rejection. A refinement that fits the electron density can still be geometrically strange, because density maps are generous with the shape of a side chain and silent about the polite angle of a backbone.\n\nShe needed an independent, picture-sized opinion on whether the backbone was plausible, one that did not depend on how well the structure fitted the data. She had the angles for all 412 residues from the model file, and a plot that has been the standard for that question for sixty years.\n\nShe loaded them into `<Ramachandran>`. The picture was reassuring in the first glance: a tight, dense blob in the alpha-helix region, a long smear in the beta region, a few scattered points on the right. Then she looked at the empty square on the lower right, the one that should be all but deserted, and there were nine points in it.\n\nNine of 412 is two percent, more than a clean structure would tolerate. She hovered over each one and noted the angles. Seven of them belonged to one loop between two helices, and the loop sat in the weakest part of the density. The software had stretched the loop to fit the map and the backbone had paid for it.\n\nShe rebuilt the loop by hand, rotating three residues to sit in allowed regions, and refined again. The fit statistics barely moved, but the number of outliers fell from nine to one, a glycine that was entitled to be there. The structure went to the database and nobody reported a problem with it, which is the highest praise the process allows.\n\nShe took the old whiteboard heading down and wrote Previous Attempts: 3, Current Attempt: Fine.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'xy-chart',
      why: 'When you want a general scatter without the fixed angular axes.',
    ),
    BuiChartRelatedRef(
      slug: 'sequence-logo',
      why:
          'When you want to see which amino acids occupy each position in an alignment.',
    ),
    BuiChartRelatedRef(
      slug: 'hodograph',
      why:
          'When the angle is a direction in a flow and you want the path through successive values, not a cloud.',
    ),
  ],
);

const BuiChartDocSpec kDocHarker = BuiChartDocSpec(
  tagline:
      'A grid of scatter plots, one per oxide, each against silica, for reading how a rock suite evolved.',
  summary:
      'Igneous rocks from one volcano, or one batholith, are usually cousins. They share a parent magma, and the question that makes geologists lean over a table is how that parent turned into the many children in the drawer. The trick for telling is to pick one oxide as a ruler, silica, and plot every other oxide against it. If the rocks are related, the points do not scatter. They line up.\n\n[Alfred Harker](https://en.wikipedia.org/wiki/Alfred_Harker), a Cambridge petrologist, popularised this kind of [variation diagram](https://en.wikipedia.org/wiki/Harker_diagram) in his 1909 book on the natural history of igneous rocks, and geochemists have been drawing them ever since. A grid of small plots, one for magnesium, one for calcium, one for potassium, is still the first figure in half the geochemistry papers published, which is roughly the same fraction that then spend a paragraph explaining why one panel does not quite behave.',
  anatomy:
      'The chart is the grid. You give it the rows and the silica value, add one child per oxide, and it lays out the panels on a shared silica axis. Because the panels are separate plots, each oxide gets a y axis that fits its own range, and a trace element that varies by a few parts per million is not flattened by a major oxide that varies by ten percent.',
  useWhen: <String>[
    'You have major-element analyses of a related rock suite and want to see whether the variation looks like mixing, crystal removal or something else.',
    'You are screening data before a deeper model: a panel with a scatter that should be a line is a quick flag for a bad analysis or a different rock.',
    'You want to compare how several oxides respond to the same driver in one figure, with a fitted y range for each.',
    'You want the first figure of a geochemistry paper that a reviewer will recognise at a glance.',
  ],
  avoidWhen: <String>[
    'The samples are not from one suite. Plotting unrelated rocks against silica produces a cloud, and a cloud can be read as anything.',
    'You want to classify the rock. A total-alkali against silica diagram is the standard tool for names. This chart is for trends.',
    'You want to compare oxides on one set of axes. The panels have different y ranges on purpose.',
    'You have more than about a dozen oxides. The panels shrink until the trends are unreadable. Choose the six or eight that tell the story.',
  ],
  reading: <String>[
    'Check the silica axis first. All panels share it, so a gap in silica appears as a gap in every panel.',
    'Look for the overall slope in each panel: oxides that fall as silica rises (magnesium, iron, calcium) and ones that rise (potassium, sodium) are the textbook pattern.',
    'Look for bends. A change of slope is usually a mineral joining or leaving the crystallising assemblage.',
    'Look for outliers: one point off the trend in one panel only is more often an analytical error or an altered sample than a new magma.',
  ],
  tips: <String>[
    '**Wrong units.** The axes are labelled in weight percent. Trace elements in ppm will have y values in the hundreds under a percent label. Convert or relabel before presenting.',
    '**Normalise first.** Analyses are usually recalculated to 100 percent on a volatile-free basis before plotting. Raw totals that vary from 96 to 101 add scatter that is not geology.',
    '**One colour only.** All points share one colour, so you cannot tell different units or ages apart. If groups matter, plot them separately with the `color` prop and compare the figures.',
    '**Oxides with different scales.** Panels fit their own y ranges, so two panels with a similar slope can represent very different amounts of change. Read the tick labels.',
  ],
  math: <BuiChartMathBlock>[
    BuiChartMathBlock(
      name: 'One ruler, many panels',
      formula:
          '\\bigl(s_k,\\; y_{k,j}\\bigr), \\qquad k = 1,\\dots,N,\\quad j = 1,\\dots,m',
      note:
          'Let row \$k\$ be one rock, with silica \$s_k\$ in weight percent and oxides \$y_{k,1}, \\dots, y_{k,m}\$ declared with `<Oxide name="..." value=...>` children. Panel \$j\$ plots the points below. The x axis is labelled SiO₂ wt%, the y axis is labelled with the oxide name and wt%, and each panel chooses its own y range from its data.',
    ),
    BuiChartMathBlock(
      name: 'Layout',
      formula: '',
      note:
          'The oxides are laid out in rows of `columns` (3 by default, never fewer than 1). So \$m\$ oxides fill \$\\lceil m / c \\rceil\$ rows, with each panel sharing the available width equally; if the last row is short, empty cells are added so the panels keep the same size. All panels use one colour and one marker size (5 px by default). The panels have no legend and no tooltip, since the label is on the axis and the grid is for pattern, not lookup.',
    ),
    BuiChartMathBlock(
      name: 'Why straight lines mean something',
      formula:
          'y_{\\text{mix}} = f\\,y_A + (1-f)\\,y_B, \\qquad s_{\\text{mix}} = f\\,s_A + (1-f)\\,s_B',
      note:
          'If two end-member magmas \$A\$ and \$B\$ mix in a fraction \$f\$, every oxide mixes linearly with the same \$f\$, so the hybrid rock lies on a straight line between the end members in every panel at once. That is the signature of magma mixing. [Fractional crystallisation](https://en.wikipedia.org/wiki/Fractional_crystallization_(geology)), in which minerals are removed from a cooling magma, leaves *curved* trends instead, and they bend where a new mineral begins to crystallise: the kink in a panel is the evidence for what came out of the melt.',
    ),
  ],
  story: BuiChartStory(
    who: 'Two magmas and a stubborn bump',
    year: '',
    body:
        'Kofi was a field geologist mapping a volcanic centre in Ghana\'s Volta region, where the rocks were old, the roads were optimistic and the budget covered exactly one analytical run. He came back with 64 samples ranging from dark basalt to pale rhyolite, and a supervisor who wanted to know whether this was one magma getting fancy or two magmas getting acquainted.\n\nThe lab sent back a spreadsheet: silica, titanium, aluminium, iron, magnesium, calcium, sodium and potassium, in weight percent, to two decimal places and no explanation. Plotted one at a time in a general chart, the oxides were seven separate pictures and no argument.\n\nWhat he needed was the classic: all oxides against silica, side by side, each on a scale that suited it, so that the same rocks could be compared across panels. He also needed to see the whole thing at once in one pane, because his argument depended on a feature in one panel matching a feature in another.\n\nHe gave `<Harker>` the rows, the silica accessor and seven `<Oxide>` children, with `columns={4}` for two tidy rows. The grid opened and the answer arrived in the first panel: the magnesium trend fell in two straight segments, one steep and one shallow, meeting at a kink near 55 percent silica.\n\nStraight segments are not what crystallisation does. Curves are. Two clean lines with a hinge suggested a mixing line from a basalt end member to something intermediate, then a second, from there to the rhyolite. The titanium panel showed the same break at the same silica. So did all the others, each in its own way, which is hard to do by coincidence across seven oxides.\n\nThat became the paper: two mixing events, not one long fractionation, and a basaltic magma that had recharged a chamber half-full of older evolved liquid. The estimate of the recharge fraction, 28 percent, came from reading the position of the hinge against the end members.\n\nKofi\'s supervisor read it twice, said it was the only paper he had ever finished that contained a good argument and a sensible number of figures, and asked for an eighth panel. There was no eighth oxide, and the seven panels stayed.',
  ),
  related: <BuiChartRelatedRef>[
    BuiChartRelatedRef(
      slug: 'ternary',
      why:
          'When three components sum to a whole and you want to see all of them at once, as in a mineral or rock classification.',
    ),
    BuiChartRelatedRef(
      slug: 'piper',
      why:
          'When the data are water chemistry and you want to see the mix of major ions in a sample.',
    ),
    BuiChartRelatedRef(
      slug: 'xy-chart',
      why:
          'When you want a single panel with full control of axes, series and tooltips.',
    ),
  ],
);
