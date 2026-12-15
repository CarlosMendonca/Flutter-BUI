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

/// Upstream documentation metadata extracted 1:1 from BUI Charts website specs
/// for Slice 6 (`diagrams_polar_sets`).
const Map<String, BuiChartDocSpec>
kDiagramsPolarSetsDocs = <String, BuiChartDocSpec>{
  'venn': BuiChartDocSpec(
    tagline:
        'Overlapping circles whose areas and overlaps are sized to the number of items in each set.',
    summary:
        'Every team has a meeting where somebody draws two circles on a whiteboard and says "so, who are we building this for?" The circles are never to scale. The overlap is wherever the marker happened to land. And yet everybody nods, because a Venn diagram is the only chart that has been understood by every adult since roughly the invention of the whiteboard.\n\nJohn Venn published his version in 1880, in a paper about representing logical propositions diagrammatically, and was gracious enough to call the circles "Eulerian" in honour of the man who got there first. The classic textbook picture is a logic device: every possible combination gets a region whether or not anything lives there. This chart does something different. It is an **[area-proportional Euler diagram](https://en.wikipedia.org/wiki/Euler_diagram)**: each circle is sized to the number of items in its set, and each pair is pushed together or apart until the overlap is the right size.\n\nThat is a harder trick than it sounds, and it is why you should be a little suspicious of any Venn diagram that looks too tidy. With two sets the picture can be exact. With three it is a good approximation. With four, nature declines to cooperate, and you want a different chart.',
    anatomy:
        'Rows with the same combination add up. Circle areas follow the set sizes, and each pair is placed so its overlap area matches the shared count. Up to three sets are exact where circles allow; more sets are placed as close as possible. Each region shows the count of items in exactly that combination.',
    useWhen: <String>[
      'You have **two or three sets** and the question is how much they overlap: customers on two plans, papers tagged with three topics, users on web, iOS and Android.',
      'The overlap is the story. When a reader should feel that two groups are mostly the same people, a big shared lens says it faster than a table.',
      'You want a picture for a non-specialist audience. Nobody needs a legend for a Venn diagram, and nobody has ever been confused about what intersection means after seeing one.',
    ],
    avoidWhen: <String>[
      'You have four or more sets. Circles cannot represent every combination of four sets with correct areas, so the picture starts to lie. Use [UpSet](/charts/upset) instead.',
      'You need exact numbers for every combination, including the smallest. A tiny region gets a tiny label or none, and a table or UpSet bar will not hide it.',
      'The sets are nested (every X is a Y). Circles inside circles work but you are then drawing a hierarchy, and a [sunburst](/charts/sunburst) or a plain bar chart will serve better.',
    ],
    reading: <String>[
      'Compare circle areas first, not diameters. A circle with twice the radius holds four times as many items.',
      'Each number inside a region is the count of items that belong to exactly those sets, nothing more, so the numbers across the whole diagram add up to the total.',
      'A large overlap relative to the smaller circle means the smaller set is nearly a subset of the larger one.',
      'Hover a circle to see its full size (including the shared parts), how many items belong to that set alone, and its share of everything. Click a legend entry to hide a set.',
    ],
    tips: <String>[
      '**Three circles, three overlaps, one triple region.** With three sets, the pairwise distances are matched but the centre region is whatever the geometry gives, and it can be larger or smaller than your data suggests. Trust the number printed in it, not the area.',
      '**Counts include the shared items.** The size of a set is its whole circle. If you wanted only the exclusive part, that is the "only this set" row in the tooltip.',
      '**Tiny regions lose their labels.** A region with a handful of items out of thousands is a few pixels wide. If it matters, say so in the caption or show it in an UpSet.',
      '**Set names containing the separator.** The default separator is `&`, so a set called `R&D` will be split in two. Pass a different `separator`.',
      '**Nothing counts as zero.** Rows with a value of zero or less, or an empty set list, are ignored. They are not drawn as empty circles.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Reading rows as set memberships',
        formula:
            '|S_i| = \\sum_{m \\,\\ni\\, i} c_m, \\qquad |S_i \\cap S_j| = \\sum_{m \\,\\ni\\, i,\\, j} c_m',
        note:
            'Each row of your data names the sets one item belongs to, joined by a separator (`&` by default), for example `A&B`. An optional value says how many items the row stands for. Without one, every row counts as 1. The rows are folded into exact combinations: a bitmask \$m\$ of the sets it touches, with a total \$c_m\$. Rows with a non-positive or non-finite value, or with no set names, are dropped.\n\nThe size of a set \$i\$ is everything that lies inside it, which includes the items it shares with other sets. The size of a pair is everything that lies inside both.',
      ),
      BuiChartMathBlock(
        name: 'Circles with the right area',
        formula:
            'r_i = \\sqrt{|S_i|/\\pi}\nA(d) = a^2 \\arccos\\frac{d^2 + a^2 - b^2}{2da} + b^2 \\arccos\\frac{d^2 + b^2 - a^2}{2db} - \\tfrac12\\sqrt{(-d+a+b)(d+a-b)(d-a+b)(d+a+b)}',
        note:
            'Area is made proportional to size, so the radius of set \$i\$ is the square root of its size over pi. This is the reason the chart looks lopsided when one set dwarfs another: that is the data, not the layout.\n\nFor a pair of circles with radii \$a\$ and \$b\$ whose centres are a distance \$d\$ apart, the overlapping lens has the area below, which the code evaluates directly. The layout then needs the inverse: given the wanted shared area, find \$d\$. There is no closed form, so it bisects 60 times between \$|a-b|\$ (one circle inside the other) and \$a+b\$ (touching). A wanted overlap larger than the smaller circle can hold is clipped to 99.9% of it, and two sets that share nothing are placed with a small gap, \$1.08\\,(a+b)\$.',
      ),
      BuiChartMathBlock(
        name: 'Placing three or more circles',
        formula: '',
        note:
            'The first circle goes at the origin and the second on the x axis at its target distance. Each later circle is placed by a brute-force search: a 61 by 61 grid of candidate centres is tried, and the one that minimises the squared error between its actual distances to the circles already placed and the distances their overlaps call for wins.\n\nThree circles can often satisfy all three pairwise distances. They cannot also guarantee the triple overlap. So the region labels are not taken from the formula: the chart samples a 90 by 90 grid over the drawing, works out which circles contain each sample, and writes the true count for each region at the centroid of its samples. Hiding a set in the legend removes its circle and merges its items into the regions that remain.',
      ),
    ],
    story: BuiChartStory(
      who: 'The users who were counted twice',
      year: '',
      body:
          'Ingrid ran growth at a small meal-kit company called Forkful, and she had a number that kept getting her in trouble. Forkful had 24,000 customers who had opened the app in the last month, 18,000 who had opened the email newsletter, and 9,000 who had used the referral program. Added together that came to 51,000, which the sales deck cheerfully labelled "reach".\n\nForkful had 30,000 customers in total.\n\nThe deck had been through two reviews, one board meeting and a spectacularly confident investor update, and nobody had asked how 51,000 people could come out of a base of 30,000. This is how double counting usually works. The error is not hidden. It simply sits in plain sight, in a table, until somebody draws it.\n\nIngrid needed a picture that made the overlap impossible to miss, for people who had about ninety seconds each. She loaded the membership rows into `<Venn>` from bui-charts, one row per exact combination with its count: app only, app and email, all three, and so on. The separator was the default, so the whole call was the data, the set column and the count.\n\nThe circles came out in the right sizes without her touching anything. The app and email circles were nearly stacked on top of each other, with a big lens in the middle labelled 11,200. The referral circle was small, mostly inside the app circle, and its overlap with email was a thin sliver that her marketing lead stared at for a while and then said, quietly, "oh."\n\nThe reach number went from 51,000 to 28,400 unique people in the next deck, and the email programme lost two-thirds of its budget the following quarter: eleven thousand of its readers were already in the app and were already getting its notifications. The referral circle, small as it was, turned out to be the only one pulling in people the other two could not reach, so it got the money.\n\nIngrid says the most useful feature of the chart is that it is hard to argue with. A table lets you read the number you like. Three overlapping circles show you, uninvited, how much of the room you were counting twice.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'upset',
        why:
            'For four or more sets, or whenever you need exact sizes for every combination.',
      ),
      BuiChartRelatedRef(
        slug: 'mekko',
        why:
            'When the question is how big each group is and what it is made of, rather than how groups overlap.',
      ),
      BuiChartRelatedRef(
        slug: 'sunburst',
        why: 'When one set contains another and the nesting is the point.',
      ),
    ],
  ),
  'upset': BuiChartDocSpec(
    tagline:
        'A bar chart of set intersections, with a dot matrix underneath saying which sets each bar belongs to.',
    summary:
        'Put five circles in a Venn diagram and you get something a florist would be proud of and a statistician would send back. There are 31 ways to belong to some of five sets, the circles can only draw a handful of them well, and the labels end up wedged into slivers the width of a hair. The Venn diagram is a lovely idea that scales to about three.\n\n[UpSet](https://upset.app/), introduced by Alexander Lex, Nils Gehlenborg and colleagues in a 2014 paper, throws out the circles and keeps the idea. Every combination of sets that actually occurs becomes a **column**. The bar on top says how many items are in exactly that combination. Under it, a column of dots says which sets those are: filled for yes, grey for no, a line joining the filled ones. It looks like a bar chart that is wearing a small spreadsheet, and it works far better than it sounds.\n\nThe result is that you can read off the biggest intersections in order, instead of squinting at overlapping lenses. The price is that it is a plot you have to be taught to read once. After that it is hard to go back.',
    anatomy:
        'Bars at the top are exact combinations, the dot matrix below shows which sets each one contains, and the bars on the left are set sizes. Use it when there are too many sets for a Venn diagram.',
    useWhen: <String>[
      'You have **four or more sets** and you want to know which combinations are common and which are rare.',
      'You care about exact sizes. Every bar has a number and a common baseline, so comparing 412 to 389 is something the eye can actually do.',
      'The data is genomic, survey, tag or feature-flag data, where items belong to many categories at once and the interesting question is which categories travel together.',
      'You want to see that most items belong to just one set (a very tall first few bars, then a long tail) or the opposite (a lot of items in many sets at once).',
    ],
    avoidWhen: <String>[
      'You have two or three sets and the audience has never seen an UpSet plot. [Venn](/charts/venn) answers the same question with no tutorial.',
      'Hundreds of combinations all matter. You will only see the top 20 by default and it is easy to make the picture worse by raising the limit.',
      'You need to see containment (every item in A is also in B). A [sunburst](/charts/sunburst) or tree shows nesting better than dots do.',
    ],
    reading: <String>[
      'Start at the top bars and read left to right: columns are sorted from the biggest combination to the smallest.',
      'For any bar, look straight down to the dots. The filled dots, joined by a line, are the sets whose intersection this bar counts, and nothing else.',
      'Use the bars on the left to see which sets are big. A big set whose members mostly sit in single-set columns is a set that stands on its own.',
      'Hover a column for the exact size and its share of all items. Hover a left bar for the full size of that set.',
    ],
    tips: <String>[
      '**Exclusive versus total.** A column counts items in exactly that combination. If you add the "A and B" bar to the "A, B and C" bar you get the pairwise overlap, but no bar shows that on its own.',
      '**The 20-column default.** Combinations beyond `max_intersections` are not drawn, so the visible bars may not sum to the total. Raise the limit or filter with `min_size` deliberately.',
      '**Sets with the separator in the name.** `&` is the default separator, so a set called `R&D` is read as two sets. Pass `separator`.',
      '**Counting items versus counting rows.** With no `value`, each row counts as 1. If your rows are already aggregated (one row per combination with a count), pass the count as `value` or every bar will be 1.',
      '**Row order is not meaningful.** Sets appear in the order they were first seen in the data, not by size. If you want the biggest set on top, sort your input.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Combinations, not circles',
        formula:
            'N = \\sum_m c_m, \\qquad \\text{bar}_m = \\frac{c_m}{\\max_{m\'} c_{m\'}}\\,H',
        note:
            'Each row of the data lists the sets one item belongs to, joined by a separator (`&` by default), and optionally a value for how many items the row represents. Without one, a row counts as 1. Non-positive or non-finite values and rows with no set names are discarded. The rows are collapsed to exact combinations: a bitmask \$m\$ of memberships and a total \$c_m\$.\n\nIntersection sizes in UpSet are **exclusive**. The bar for \$\\{A, B\\}\$ counts only the items that are in \$A\$ and \$B\$ and in nothing else. That is why the bars add up to the whole data set, and why they differ from the pairwise overlap a Venn diagram would show.',
      ),
      BuiChartMathBlock(
        name: 'The set bars',
        formula: '|S_i| = \\sum_{m \\,\\ni\\, i} c_m',
        note:
            'The horizontal bars on the left show the size of each set. Unlike the columns, a set size counts everything in the set, including the items it shares with others.\n\nThe longest set bar takes the full width of that panel and the rest are drawn relative to it.',
      ),
      BuiChartMathBlock(
        name: 'Which columns are drawn',
        formula: '',
        note:
            'The columns are sorted by size, largest first. Combinations smaller than `min_size` (default 0) are removed first, then only the top `max_intersections` (default 20) survive. A plot with 5 sets can have 31 columns, and past about 20 the dots become too small to read. The cut-off is a readability setting, not a statistical one.\n\nThe matrix has one row per set in order of first appearance, with alternating stripes. Each column draws a line from its first to its last filled dot, so combinations that skip a row are still easy to follow. At most 64 sets are supported.',
      ),
    ],
    story: BuiChartStory(
      who: 'Seven flags and a bad Tuesday',
      year: '',
      body:
          'Marcus was a platform engineer at a payments company called Ledgerly, and he was in charge of feature flags. There were seven of them guarding the new checkout: express-pay, saved-cards, a currency thing, three experiments nobody remembered starting, and one called `temp_do_not_remove` that had been there for three years.\n\nOn a Tuesday, checkout errors rose to four times the normal rate for forty minutes. By the time anybody looked, it had fixed itself, which is the least helpful way for an incident to end.\n\nThe question for the post-mortem was simple to ask and annoying to answer: which combinations of flags had the failing users actually had on? Seven flags have 127 possible combinations, and nobody wanted to open 127 dashboards. A Venn diagram of seven circles was never going to survive the meeting.\n\nMarcus exported the failed sessions with the flags they had, one row per session and the flags joined by an ampersand, and passed it to `<UpSet>` in bui-charts. He left every option at its default but the title.\n\nThe tall bars on the left were the ones he expected: express-pay alone, saved-cards alone, the two together. But the third from the right was a short column of 61 sessions with the dots lit in rows two, five and seven, and the line between them was the first thing anyone had pointed at all afternoon. Two of the experiments and the flag nobody dared remove, all on together.\n\nThat combination existed on exactly one day of the year: the day the three experiments\' schedules overlapped. They had never been tested together because they had never overlapped before. One of them was turned off that afternoon. The error rate was back to normal by five, and the other two experiments were rescheduled to avoid each other.\n\nMarcus has since added a column to the rollout checklist: the UpSet plot of who is in what. He says it is the only chart in the company where the most useful part is the part with the least ink.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'venn',
        why:
            'For two or three sets, where overlapping circles are easier to read than dots.',
      ),
      BuiChartRelatedRef(
        slug: 'sankey-matrix',
        why:
            'When you also want to show how each group splits across a second grouping, not just how groups overlap.',
      ),
      BuiChartRelatedRef(
        slug: 'mekko',
        why:
            'When groups are exclusive and you want their sizes and make-up in one picture.',
      ),
    ],
  ),
  'warped-waffle': BuiChartDocSpec(
    tagline:
        'A waffle chart bent into a ring: a fixed number of cells, shared out by value, filled around the circle.',
    summary:
        'A waffle chart is a grid of 100 squares in which 37 are one colour. It is the pie chart for people who have been told that pie charts are bad, and it has one real virtue: you can count. Nobody has ever had to estimate an angle to find out that 37 squares are 37 per cent.\n\nA warped waffle takes the same idea and wraps the grid around a circle. The rows become rings, the columns become sectors, and the whole thing ends up looking like a radar screen or a dartboard that has been taught about percentages. It is a good deal more decorative than a square grid, and you should say so out loud before anyone else does.\n\nThat makes it a chart for dashboards, report covers and the middle of a slide where the number in the hole is the headline. It is a poor choice for a technical appendix. But as a "here is the split, and here is the total" graphic it is hard to beat, because the cells are still countable and the middle is empty enough to carry the figure that matters.',
    anatomy:
        'A waffle bent into a ring. Cells fill sector by sector, so each category takes a slice. Shares use the same largest-remainder rounding as <Waffle>. Hidden categories give their cells to the rest. The centre shows the total.',
    useWhen: <String>[
      'You want to show **parts of a whole** with a handful of categories, and a number or a label in the middle is part of the message.',
      'The reader may want to count: 62 of 100 patients, 17 of 100 servers. The cell grid makes small shares tangible in a way that an angle does not.',
      'The chart sits on a dashboard or a cover slide, where the ring shape fits the layout better than a rectangle and a little decoration is welcome.',
    ],
    avoidWhen: <String>[
      'You need to compare shares accurately between two charts. The cells grow outward, so equal counts do not always look equal. Use a [waffle](/charts/waffle) or a bar chart.',
      'There are more than about six categories. The slices get thin and the colours run out, at which point a sorted bar chart does a better job.',
      'A share is under one cell (1% with 100 cells). It rounds to zero cells and silently vanishes. Increase `rings` or `sectors`, or show it in a table.',
      'The values are not parts of one whole (for example, each is a separate percentage of something else).',
    ],
    reading: <String>[
      'Read the centre first: it holds the total, or **shown** if some categories are hidden.',
      'Pick a colour and count its cells. With the default 5 by 20 layout, each cell is 1% of the whole.',
      'Follow the colour around the ring. Each category is a continuous run, so you can see where one ends and the next begins.',
      'Hover a cell for the category name, its value, its share and how many cells it was given. Click a legend entry to hide a category and the rest refill the ring.',
    ],
    tips: <String>[
      '**Rounding hides small values.** With 100 cells a value under 0.5% may get no cell. The total in the middle will still include it.',
      '**Cells are not equal in area.** Outer cells are bigger. Count cells, do not compare areas, and never compare two warped waffles by eye.',
      '**The ring is sorted by your input order.** Categories fill the ring in the order they appear, so sort the data if you want the biggest first.',
      '**Hiding a category re-shares the cells.** After a legend click, the remaining categories get more cells each. The middle label changes to **shown** to tell you the total no longer includes everything.',
      '**Very large holes.** A hole above about 0.7 leaves rings too thin to read. The hole is clamped at 0.9 and that is still too much.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Sharing out a fixed number of cells',
        formula:
            'e_i = \\frac{v_i}{\\sum_j v_j}\\,N, \\qquad n_i = \\lfloor e_i \\rfloor + [\\,i \\text{ among the largest fractional parts}\\,]',
        note:
            'The chart has \$N = R \\times S\$ cells, with \$R\$ rings (default 5) and \$S\$ sectors (default 20), so 100 by default. Each category with value \$v_i\$ is entitled to an exact share of the cells. Negative and non-finite values count as zero. Hidden categories (clicked off in the legend) are also set to zero before sharing, so the remaining ones refill the whole ring.\n\nShares are rarely whole numbers, so the cells are handed out with the **[largest remainder method](https://en.wikipedia.org/wiki/Largest_remainders_method)**: every category first gets the floor of its entitlement, then the leftover cells go, one each, to the categories with the biggest fractional parts. Categories with no value never receive one. This guarantees the counts add to exactly \$N\$.',
      ),
      BuiChartMathBlock(
        name: 'From counts to the ring',
        formula:
            '\\delta = \\frac{\\rho(1-h)}{R}, \\qquad r_k = h\\rho + k\\,\\delta, \\qquad \\theta = \\frac{2\\pi}{S}',
        note:
            'Cells are laid out sector by sector, and within a sector from the inner ring outward: cell number \$k\$ belongs to sector \$\\lfloor k / R \\rfloor\$ and ring \$k \\bmod R\$. The first category therefore fills whole radial slices and the next starts where it stopped, so each category is a contiguous run around the circle with at most two ragged ends.\n\nWith outer radius \$\\rho\$ (the shorter side of the chart over two, less 8 px), hole fraction \$h\$ (default 0.35, clamped to 0 to 0.9) the inner radius is \$h\\rho\$, and each ring has equal depth \$\\delta\$. Every sector spans \$2\\pi / S\$. A gap fraction (default 0.12) shrinks each cell on every side so the cells read as separate tiles.',
      ),
      BuiChartMathBlock(
        name: 'What the warp does to area',
        formula:
            'A_k = \\tfrac{\\theta}{2}\\,\\bigl(r_{k+1}^2 - r_k^2\\bigr) = \\tfrac{\\theta}{2}\\,\\delta\\,(2 r_k + \\delta)',
        note:
            'Ring \$k\$ has the same depth as every other, so its cells get larger the farther out you go. Each cell\'s area is below. The counts are exact, but the areas are not equal: an outer cell can be several times the size of an inner one when the hole is small.\n\nThis is the price of the circle. For counting it is harmless, because you count cells and ignore their size. For comparing by area it is a distortion, so do not put two warped waffles side by side and eyeball them. The text in the middle shows the total (or the word "shown" if some categories are hidden).',
      ),
    ],
    story: BuiChartStory(
      who: 'Ninety-seven percent of a very small ring',
      year: '',
      body:
          'Priya worked in the data office of a regional hospital network, and her least favourite recurring task was the quarterly dashboard for the board. It had one slide on patient outcomes, and the slide had always been a pie chart. The board had always asked what the pie chart meant, and Priya had always explained it, and nobody had ever felt better.\n\nThis quarter the slide had to answer a specific question. The network had put 400 post-surgery patients on a new follow-up protocol, and the clinical director wanted to know how many had been discharged on time, how many had been delayed, and how many had been readmitted. The honest answer was 312, 61 and 27.\n\nThe pie chart had a problem there. The 27 readmissions came to 6.75 per cent of the pie, a slice the width of a pencil, and the director\'s eyes went straight to the 61. The readmissions were the number that mattered, and they were the slice nobody could count.\n\nPriya tried a waffle chart, which was better. But the square grid on a slide looked like an accounting spreadsheet, and the hospital\'s brand team had opinions. She switched to `<WarpedWaffle>` from bui-charts, passed the three outcome names and counts, and left the default five rings of twenty sectors. The 400 became 100 cells.\n\nThe cells were handed out by largest remainder: 78 for on time, 15 for delayed, 7 for readmitted. The readmissions were now a clearly visible block of seven tiles at the end of the ring, and the number 400 sat in the hole where the old pie had a legend. A clinician in the second row said, without being asked, that she could count them.\n\nThe board spent the meeting asking about the seven rather than the fifteen, which is where the clinical director had wanted the conversation all along. The follow-up protocol got a second ward, and the readmission rate the next quarter dropped from 6.75 to 4.5 per cent.\n\nThe only complaint came from a trustee who said the chart looked like a dartboard. Priya said it was, in a sense, and that the aim was to hit the seven.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'waffle',
        why:
            'The square version: cells are equal in area and easier to compare across charts.',
      ),
      BuiChartRelatedRef(
        slug: 'sunburst',
        why:
            'When the parts have sub-parts and you want a ring with more than one level.',
      ),
      BuiChartRelatedRef(
        slug: 'mekko',
        why:
            'When the whole itself differs in size between groups and you need both size and mix.',
      ),
    ],
  ),
  'word-cloud': BuiChartDocSpec(
    tagline:
        'Words sized by weight and packed outward from the centre along a spiral, so the biggest ones win the middle.',
    summary:
        'A word cloud is the chart you make when you have 4,000 free-text survey answers and a meeting in twenty minutes. It does not answer a question. It gives you a first impression of the pile, and for that purpose it is brilliant: in under a second you can see that people mostly wrote about "price" and "support", and you can stop pretending you read all of them.\n\n[Tag clouds](https://en.wikipedia.org/wiki/Tag_cloud) became familiar in the mid-2000s when photo and bookmarking sites started showing the most popular tags in bigger type, and the form went mainstream a few years later with tools like Wordle, which made it easy to produce a poster out of any text. Designers promptly overused it, data people promptly complained, and both groups were a little bit right.\n\nThe honest position is somewhere in the middle. A word cloud is a bad way to compare numbers and a good way to show texture. Treat it as the cover page of an analysis, not the analysis itself, and it earns its place.',
    anatomy:
        'Font size grows with the square root of weight. Words are placed heaviest first along a spiral from the centre, stretched to the chart\'s shape, and skipped if they don\'t fit. Words are horizontal.\n\nZoom: hold Ctrl (Cmd on macOS) and scroll, or pinch on a trackpad, to zoom about the pointer. Drag to pan once zoomed in, and double-click to reset.',
    useWhen: <String>[
      'You want a **first look at text**: survey answers, support tickets, review titles, search queries. It tells you what the pile is about.',
      'The audience is general and the goal is to make a theme visible, not to make a case. A cloud makes a good cover for a report.',
      'You have pre-counted terms, perhaps with a group such as sentiment or product line, and want to see how different groups use different words.',
    ],
    avoidWhen: <String>[
      'The numbers matter. Longer words look bigger at the same size, and the reader cannot tell 412 from 380. Use a sorted bar chart.',
      'You need to compare two clouds. Sizes are relative to each cloud\'s own maximum, so a big word in one is not a big word in the other.',
      'Your text has not been cleaned. Raw counts are topped by "the", "and" and "of", which makes for a very accurate and very dull picture.',
      'The order matters. A cloud has no axis and no sequence, so it cannot show change over time.',
    ],
    reading: <String>[
      'Look at the biggest words first: the layout puts them in the middle, and they are the most frequent terms.',
      'Notice the second tier. Often the interesting words are two or three sizes down, once the obvious ones are out of the way.',
      'If words are coloured by group, use the legend to see which group a colour is and click to hide a group. The rest re-pack and re-scale.',
      'Hover a word for its exact weight. Do not trust the size to tell you that.',
    ],
    tips: <String>[
      '**Size is a square-root scale.** Doubling a weight does not double the font. Sizes are rank-like, so two words can look similar while differing by a lot.',
      '**Long words look more important.** A word with eleven letters covers more ink than one with three even at the same weight. This is built into the chart type.',
      '**Words can be dropped.** After the 120-word limit (change with `max_words`), and for any word that does not find a free spot. A missing word is not a word with weight zero.',
      '**Stop words and duplicates.** Pass counted, cleaned terms. "Run", "runs" and "running" are three words unless you merge them before counting.',
      '**Colour means nothing without a group.** In ungrouped clouds the colours cycle by rank. Do not read a pattern into them.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Weight to font size',
        formula:
            't = \\sqrt{\\frac{w - w_{\\min}}{w_{\\max} - w_{\\min}}}, \\qquad s = s_{\\min} + (s_{\\max} - s_{\\min})\\,t',
        note:
            'Every word comes with a positive weight \$w\$ (usually a count). Words with a weight that is zero, negative or not finite are dropped. The rest are sorted by weight and only the heaviest `max_words` (default 120) are kept. Hidden groups are removed before sizing, so the sizes re-scale to whatever is left.\n\nFont size is not linear in weight. It uses the square root of the position of \$w\$ between the lightest and heaviest visible words, interpolated between the smallest and largest font size (default 11 and 52 px). The square root keeps the lightest words legible when one term is a hundred times the rest, and it spends more of the size range on the lighter words, where most of the vocabulary lives.',
      ),
      BuiChartMathBlock(
        name: 'Packing along a spiral',
        formula:
            'x = c_x + \\alpha\\,2.2\\,\\varphi\\cos\\varphi, \\qquad y = c_y + 2.2\\,\\varphi\\sin\\varphi, \\qquad \\varphi = 0, 0.12, 0.24, \\ldots',
        note:
            'The heaviest word is placed first, with its box centred in the chart. Each following word walks an [Archimedean spiral](https://en.wikipedia.org/wiki/Archimedean_spiral) outward from the centre until its bounding box fits without overlapping any placed word and without leaving the canvas. The first position that works is used.\n\nThe spiral is stretched horizontally by the aspect ratio \$\\alpha\$ of the chart (width over height, clamped to 0.5 to 3), so a wide chart fills out sideways rather than leaving the corners empty. The box of a word is its measured text width times 1.08 plus 4 px, by 1.15 times its font size, which is where the little air between words comes from.',
      ),
      BuiChartMathBlock(
        name: 'What does not fit, and the fit factor',
        formula: '',
        note:
            'Before placing anything, all sizes are scaled down, if needed, so that the heaviest word is no wider than 85% of the chart. No font goes below 8 px. If a word cannot find a free spot within the search (the spiral stops after 400 radians or once it leaves the chart), it is simply left out, and the smaller words that come after it can still land.\n\nColour is by group when a group is supplied, so each group gets its own series colour and a legend. Without groups, words cycle through the first eight series colours by rank, which adds variety and carries no meaning. That second case matters: **colour without groups is decoration.**',
      ),
    ],
    story: BuiChartStory(
      who: 'The word that was bigger than it looked',
      year: '',
      body:
          'Tomasz was a researcher at a mid-sized software company called Brightwire, and he had inherited a spreadsheet. It held 3,812 answers to a single survey question: "What is the one thing we should fix?" Nobody had read them. The spreadsheet had been passed from team to team like a mildly radioactive heirloom.\n\nThe product director, a patient man, wanted something she could put on the first slide of a planning review without having to explain anything. Tomasz wanted something that would not cost him a week. They agreed that they were both looking for a word cloud and that neither of them was proud of it.\n\nTomasz tokenised the answers, removed stop words (the earlier draft\'s biggest word was "the"), counted what remained and handed the counts to `<WordCloud>` from bui-charts, with a group for each of the three plans customers were on. The cloud placed "export" at the centre in the largest type, followed by "slow", "login" and "dashboard" and then a long ring of one-off terms.\n\nHe was about to send it when he noticed that "export" was suspiciously fat. It was the heaviest word, yes, with 640 mentions, but the second word, "slow", had 610. The sizes used a square-root scale so that the lightest words stayed readable. On the cloud, the two were nearly the same. Without the weights they looked like they were in a different league.\n\nHe hovered over each of the top five words and wrote the weights into the slide\'s caption. It took four minutes, and it changed the conversation. The director\'s first reaction to the bare cloud had been that export was the obvious priority. After seeing 640 against 610, she asked whether slow and export were the same problem, and it turned out they were: every export took forty seconds.\n\nFixing the exporter took one sprint and removed both words from the top of the next survey. "Login" moved to the centre, where it still lives.\n\nTomasz says a word cloud is a good way to start a conversation and a poor way to end one, and that the right place for the numbers is a caption somebody will read.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'treemap-force',
        why:
            'When your terms belong to groups and you want sizes that can actually be compared, with links between them.',
      ),
      BuiChartRelatedRef(
        slug: 'sunburst',
        why:
            'When terms form a hierarchy such as category, subcategory and keyword.',
      ),
      BuiChartRelatedRef(
        slug: 'waffle',
        why:
            'When a few categories matter and you want the reader to count, not guess.',
      ),
    ],
  ),
  'chord-diagram': BuiChartDocSpec(
    tagline:
        'Groups arranged on a circle, with ribbons showing how much flows between each pair, in both directions.',
    summary:
        'Some questions are not about where things end up but about who is trading with whom. Migration between countries, calls between departments, money between banks, users switching between apps: every group sends to every other, and also receives. A table of this is a square matrix, and a square matrix of twelve by twelve is an exercise in eye strain.\n\nA [chord diagram](https://en.wikipedia.org/wiki/Chord_diagram_%28information_visualization%29) bends that matrix into a circle. Each group gets an arc whose length is how much it sends out. Inside the circle, a ribbon joins each pair of groups, and its width at each end is how much goes in that direction. The ribbons cross in the middle, which looks messy and is the entire point: the picture tells you immediately which pairs are tightly connected and which barely speak.\n\nThe form became popular in the genomics world through Circos, and spread from there to anything with a matrix and a designer. It is the one chart here that is both a serious tool for the right data and the most photographed thing in a pitch deck. Use it for the first reason.',
    anatomy:
        'Each group\'s arc is its outflow. One ribbon joins each pair; its two ends are the flows each way, and it takes the colour of the larger side. The diagonal draws ribbons back into the same group.\n\nZoom: hold Ctrl (Cmd on macOS) and scroll, or pinch on a trackpad, to zoom about the pointer. Drag to pan once zoomed in, and double-click to reset.',
    useWhen: <String>[
      'You have a **matrix of flows or relations between the same set of groups**: trade, migration, calls, transfers, co-occurrence.',
      'Flows go in both directions and both matter. The two ends of each ribbon have separate widths.',
      'The number of groups is small, say 4 to 12. Each group is an arc and each pair a ribbon.',
      'You want to see at a glance which group is the hub, which pairs are strong and which groups are isolated.',
    ],
    avoidWhen: <String>[
      'Flows run one way through stages. A [Sankey](/charts/sankey) is clearer, with source on the left and destination on the right.',
      'You need to read exact values. Ribbon widths are hard to compare across the circle. Use a [sankey matrix](/charts/sankey-matrix), which draws the same data as a grid of squares.',
      'You have more than a dozen groups or most cells are filled. The circle becomes a hairball, and a heatmap is better.',
      'Links connect positions inside long segments, as in a genome. [Circos](/charts/circos) is the same idea with positions.',
    ],
    reading: <String>[
      'Start with the arcs: a longer arc is a group that sends more.',
      'Pick a group and follow its ribbons out. Where a ribbon is wide at one end and thin at the other, the flow is lopsided.',
      'The ribbon takes the colour of the bigger sender. A ribbon in the colour of group A that ends in group B\'s arc means A sends more to B than B does to A.',
      'Hover an arc for total out and total in, and a ribbon for both directions. Click a legend entry to hide a group.',
    ],
    tips: <String>[
      '**Row to column.** The matrix is read as from row to column. If your matrix is the other way round, transpose it, or the ribbon colours will point the wrong way.',
      '**Arc length is what a group sends.** A group that mostly receives has a small arc and many ribbons ending in other arcs. It is not that small groups are unimportant.',
      '**Ribbons are per pair.** Both directions share one ribbon, so you cannot hide one direction. If it is the net flow you care about, compute it first.',
      '**Wrong size, wrong order.** The `matrix` must be exactly \$n \\times n\$ in row-major order. A matrix of the wrong length silently reads as zeros.',
      '**Order matters for readability.** Groups are laid out in input order. Put related groups next to each other to keep the crossings in the middle down.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'The matrix',
        formula: 'T_i = \\sum_{j} M_{ij}, \\qquad T = \\sum_i T_i',
        note:
            'You give the chart a list of \$n\$ names and a flat, row-major matrix \$M\$ of \$n \\times n\$ values, where \$M_{ij}\$ is the amount that flows **from** group \$i\$ **to** group \$j\$. Entries that are zero, negative or not finite are treated as zero. The matrix need not be symmetric, and the diagonal \$M_{ii}\$ is allowed: it is a flow from a group to itself.\n\nHiding a group in the legend removes both its row and its column before anything else is computed, and the remaining groups re-scale to fill the full circle.',
      ),
      BuiChartMathBlock(
        name: 'Arcs and slots',
        formula:
            'k = \\frac{2\\pi - n\\,p}{T}, \\qquad \\text{slot}(i,j) = \\Bigl[\\theta_i + k\\sum_{l<j} M_{il},\\; \\theta_i + k\\sum_{l \\le j} M_{il}\\Bigr]',
        note:
            'The circle is divided among the groups in proportion to what they send out. With \$n\$ visible groups and a pad angle \$p\$ between neighbours (default 2 degrees, capped at half an equal share), the angle per unit of flow is below. Group \$i\$ owns the arc of \$T_i k\$ radians.\n\nEach arc is then divided into one **slot** per destination, in the order of the groups. The slot \$(i, j)\$ is \$M_{ij}\\,k\$ radians wide and sits inside the arc of group \$i\$. The sizes are in terms of what a group sends, so the receiving end of a flow lies in the sender\'s arc, not the receiver\'s. What a group receives appears as the ends of ribbons that come in from the other arcs.',
      ),
      BuiChartMathBlock(
        name: 'Ribbons',
        formula: '',
        note:
            'For each unordered pair of groups \$\\{a, b\\}\$ there is one ribbon, joining slot \$(a, b)\$ to slot \$(b, a)\$. The two ends can have different widths when the flows are unequal: a wide end and a narrow end is a trade imbalance, drawn as it is. A ribbon with a zero flow in both directions is skipped.\n\nThe sides of the ribbon are smooth curves with the circle\'s centre as the control point, which is what bends them smoothly through the middle. The ribbon takes the colour of whichever direction is larger, at 0.65 opacity by default. A self-flow draws a loop onto the same arc. Hovering a ribbon shows both directions, and the arc tooltips show total out and total in.',
      ),
    ],
    story: BuiChartStory(
      who: 'Who calls whom',
      year: '',
      body:
          'Oskar ran operations at a call centre for a utility company called Wattwise, and he had a switchboard problem. Calls came into one of seven departments: billing, outages, new connections, meters, complaints, a team for business accounts and one with the name Miscellaneous, and then were transferred to another department, over and over, until somebody solved the caller\'s problem or the caller gave up.\n\nThe company measured the average call handling time per department and nothing about the transfers. Every department\'s number looked fine. Callers, who do not experience department averages, were furious.\n\nOskar suspected the transfers. He had a transfer log of 52,000 rows over a quarter and no sane way to look at it. A table of seven by seven had 49 cells, and he had looked at it for an hour without seeing anything but numbers.\n\nHe folded the log into a seven by seven matrix, the row being the department the call came from and the column the department it went to, and passed it to `<ChordDiagram>` from bui-charts, together with the department names. The circle drew itself in a moment.\n\nMost ribbons were thin. But two departments, billing and complaints, were joined by a ribbon that was thick at both ends, which meant calls went back and forth between them. It was the widest ribbon in the diagram. Also Miscellaneous sent 18% of everything it received onwards to Billing, which sent it right back.\n\nThe ping-pong turned out to be a refund policy where each department believed the other held the authority to approve it. Oskar wrote the rule down, gave complaints approval up to 200, and the billing-complaints ribbon shrank to a third within a month. Average time to resolve dropped by four minutes, a number he found out the callers were able to feel.\n\nOskar still keeps the diagram on his office wall. Visitors ask whether it is art. He tells them it is a record of where all the transfers went.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'sankey',
        why: 'When flows are one-directional and move through stages.',
      ),
      BuiChartRelatedRef(
        slug: 'sankey-matrix',
        why: 'When you need exact values for every pair of groups.',
      ),
      BuiChartRelatedRef(
        slug: 'arc-diagram',
        why:
            'When the order of the nodes has a meaning, such as time, and links are sparse.',
      ),
      BuiChartRelatedRef(
        slug: 'circos',
        why:
            'When links join positions along long segments instead of whole groups.',
      ),
    ],
  ),
  'circos': BuiChartDocSpec(
    tagline:
        'Segments laid out end to end on a circle, with histogram tracks inside and ribbons linking positions on them.',
    summary:
        'A genome is a very long string cut into 23 pieces, and the interesting questions are all about relationships between places on those pieces. Which region on chromosome 3 has been swapped with one on chromosome 12? Where are the mutations dense? A linear plot of one chromosome cannot show that, and 23 linear plots cannot show relationships between them.\n\nCircos, described by Martin Krzywinski and colleagues in a 2009 paper in Genome Research, solved it by putting all the chromosomes on one circle. Place each segment as an arc, with its length proportional to its size. Draw tracks of numbers inside it. Then connect positions with ribbons that cut through the middle. The picture is dense, and it is also the one genomics figure that people outside genomics recognise on sight.\n\nThe layout has since left biology. Anything with long segments and positions along them fits: modules of a codebase, a year cut into months with events linked across it, or the 23 offices of a company that sometimes email each other. If your data is segments, tracks and links, this is the chart.',
    anatomy:
        'Segments form the outer ring. Each track is a ring of bars scaled to its own maximum, outermost first. Links with zero-width ranges draw as curves, sized by weight; links over ranges draw as ribbons. Everything has a tooltip.\n\nZoom: hold Ctrl (Cmd on macOS) and scroll, or pinch on a trackpad, to zoom about the pointer. Drag to pan once zoomed in, and double-click to reset.',
    useWhen: <String>[
      'You have **long segments with positions on them**, and the relationships between positions on different segments are the point: [translocations](https://en.wikipedia.org/wiki/Chromosomal_translocation), gene fusions, module dependencies, cross-references.',
      'You want a quantity along each segment (density, coverage, error rate) next to the links that connect them. The tracks give you that in the same picture.',
      'There are a handful to a few dozen segments and up to a few hundred links.',
      'You want one figure that says the data is rich. It does that more convincingly than any other chart here, which is a mixed blessing.',
    ],
    avoidWhen: <String>[
      'You just have flows between groups and no positions on them. [Chord diagram](/charts/chord-diagram) is simpler.',
      'You have thousands of links. They will turn the middle into a solid disc. Filter to the significant ones or lower `link_opacity`.',
      'You need to compare values between tracks. Each track scales to its own maximum, so the heights are not comparable across tracks. A table or a [heatmap](/charts/heatmap) can say it better.',
      'Your segments are of very different lengths and the short ones matter. A segment 1% of the total is 3.6 degrees wide, and its links and bins will be very narrow.',
    ],
    reading: <String>[
      'The outer ring is the segments. Arc length is segment length, and ticks give the scale.',
      'The rings inside are the tracks. Within a ring, compare heights along the circle. Do not compare one ring\'s height with another\'s.',
      'The ribbons in the middle are the links. A wide ribbon is a long range. Its colour is the segment it starts from.',
      'Hover a segment for its length, a bin for its range and value, and a ribbon for both ends and its weight.',
    ],
    tips: <String>[
      '**Each track has its own scale.** The tallest bin in each track fills its ring. Never compare heights between tracks, and add the units to the caption.',
      '**Link ends must stay on their segments.** Positions are in the segment\'s unit. A position beyond the segment length draws past the end of its arc.',
      '**Segment indices.** Links and bins refer to segments by their index in the `segments` list, so reordering the list changes what they point to.',
      '**Overlapping ribbons hide each other.** With many links the centre saturates. Lower `link_opacity`, filter by weight or sort so important links draw last.',
      '**Small segments are hard to see.** A short segment gets a short arc, and a label that does not fit may overlap its neighbour.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Segments become arcs',
        formula:
            'u = \\frac{2\\pi - n\\,g}{\\sum_s L_s}, \\qquad \\theta(s, x) = \\theta_s + u\\,x, \\qquad \\theta_{s+1} = \\theta_s + u\\,L_s + g',
        note:
            'Each segment \$s\$ has a name and a length \$L_s\$ in whatever unit its positions are in (base pairs, days, lines of code). The lengths are laid end to end around the circle with a gap between segments (default 2 degrees, but never more than half an equal share). The angular scale is the same for every segment, so a segment twice as long takes twice the angle, and a position \$x\$ on segment \$s\$ becomes an angle linearly.\n\nTicks, if `ticks` is set, are small marks outside the arc every so many units, counted from the start of each segment.',
      ),
      BuiChartMathBlock(
        name: 'Tracks: one histogram per ring',
        formula:
            'h = \\frac{v}{\\max_{\\text{track}} v}\\,(\\text{ring thickness} - 2)',
        note:
            'A track is a list of bins, each with a segment, a start, an end and a value. Tracks are stacked inward from the outer arc, one ring each, with a thickness of \$0.38\\,R\$ shared between them (capped at 34 px per track). In its ring, every bin becomes a wedge whose angular extent is its range and whose radial height is its value.\n\nEach track has its own scale. The tallest bin in a track fills the ring and the rest are in proportion. This is deliberate, because it lets you compare the shape of a track across segments, but it is also the main trap: two tracks of different units can both reach the top of their rings. Zero, negative and non-finite values are not drawn.',
      ),
      BuiChartMathBlock(
        name: 'Links: ribbons through the centre',
        formula: '',
        note:
            'A link joins a range on one segment to a range on another, \$(s, [a_0, a_1])\$ to \$(t, [b_0, b_1])\$, with a weight. It is drawn inside the innermost track. The two ends are arcs on that inner circle and the sides are curves bending toward the centre of the circle, which is what makes ribbons cut through the middle instead of hugging the edge.\n\nIf both ends are narrower than about 0.004 radians, the link is drawn instead as a single thin curve whose stroke width grows from 0.8 px for the lightest link to about 3.8 px for the heaviest. Otherwise it is a filled ribbon. Either way it takes the colour of its source segment, at `link_opacity` (default 0.55). Links that name a segment that does not exist are skipped.',
      ),
    ],
    story: BuiChartStory(
      who: 'Twelve modules and a very old import',
      year: '',
      body:
          'Birgit was the tech lead of a codebase at a logistics software company called Haulfast, and the codebase was fifteen years old. It had twelve top-level modules, a hundred thousand lines of Java in the largest, and a dependency structure that she described, on her better days, as organic.\n\nThe company had decided to split the codebase into services, and she had been asked which modules could be moved first. The usual answer is the ones with the fewest dependencies on the others, and the usual way to find them is a graph with 3,000 edges, which in Birgit\'s experience looks like a bowl of noodles after a heated discussion.\n\nThe facts she had were these: the size of each module in lines, the number of lines changed in each region in the last two years, and the list of imports between regions of different modules. In other words, segments, bins and links. That is a Circos plot with the names changed.\n\nShe gave the lengths to `<Circos>` from bui-charts, one bin track of recent changes, and the 340 imports that crossed module boundaries as links, with the import count as weight. The twelve modules arranged themselves into a ring, with the biggest taking up a third of it.\n\nThe outer track showed where the churn was: two hot regions in the order module, and almost nothing in the pricing module. The ribbons showed the rest. Pricing, quiet and stable, had only three links out of it. But a small, thick ribbon led from a region of the billing module to a spot near the start of the order module, and Birgit recognised it as an import of a utility class written in 2009 that nobody had dared touch.\n\nPricing was the first module extracted. It took six weeks and the only surprise was the 2009 class, which was moved into a shared library and, for the first time in its life, given a test. The second to move was shipping, which the diagram had shown was equally quiet.\n\nBirgit has since taken to printing the circle on A3 and sticking it on the team wall. The team call the big ribbon Old Faithful, and nobody has asked her to explain the chart, which she takes as the highest compliment available.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'chord-diagram',
        why: 'When links join whole groups and there are no positions on them.',
      ),
      BuiChartRelatedRef(
        slug: 'arc-diagram',
        why:
            'When you have positions on a single line and want links drawn as arcs above it.',
      ),
      BuiChartRelatedRef(
        slug: 'sequence-logo',
        why:
            'When the data is aligned sequences and you want to see which letters are conserved at each position.',
      ),
    ],
  ),
  'arc-diagram': BuiChartDocSpec(
    tagline:
        'Nodes on a single line, with a half-circle arc for every link between them.',
    summary:
        'Network diagrams have a reputation. You feed them forty nodes and a few hundred edges and get back a hairball: a glossy, force-directed tangle that looks impressive in a slide and answers no question at all. Everyone has seen one. Everyone has nodded at one. Nobody has ever read one.\n\nAn [arc diagram](https://en.wikipedia.org/wiki/Arc_diagram) makes a deal with you. It takes away the freedom to put nodes anywhere and lays them out in a row, like beads on a string. Each link becomes a semicircle hung over the line between its two ends. Short arcs join neighbours, tall arcs join distant things, and because the order of the nodes is something *you* chose, the picture is only as tangled as your ordering is. Martin Wattenberg used the form in 2002 to show repeated structure inside strings, such as the repeats in a piece of music, and it has been quietly useful ever since for anything that has a natural order: chapters of a book, positions in a genome, steps in a process, names sorted by date.\n\nThat is the whole trick. A force layout hides the order and shows you a shape. An arc diagram keeps the order and shows you the links. If your nodes have a sequence, the links *across* that sequence are usually the interesting part, and now they are the only part.',
    anatomy:
        'Nodes sit on a line in the order they first appear, sized by their total weight. Arcs are half-circles above the line, flattened when they would not fit. Labels alternate between two rows when they would overlap.\n\nZoom: hold Ctrl (Cmd on macOS) and scroll, or pinch, to zoom about the pointer. Drag a rectangle to zoom into it, Shift and drag to pan, and double-click to reset.',
    useWhen: <String>[
      'Your nodes have a **natural order** and you want to see which ones are linked across it: chapters that reference each other, genome positions that interact, versions that depend on older versions.',
      'A force-directed layout of the same data would be a hairball, and you have already tried it. Moving the same graph onto a line costs you the freedom of position and pays you back in legibility.',
      'You want to compare *distances* between linked nodes. Short arcs versus tall arcs is a question the chart answers without being asked.',
      'The graph is moderately dense (tens of nodes, tens to a couple of hundred links) and you can sort it into an order that means something.',
    ],
    avoidWhen: <String>[
      'The order is arbitrary. If the nodes are first-seen-in-the-CSV order, tall arcs will look like findings and they are accidents of the file.',
      'You need to see direction. Every arc bows upward whichever way the link points, and the only cue is the colour of the source. Use [Sankey](/charts/sankey) or a [chord diagram](/charts/chord-diagram) when who-to-whom matters.',
      'You have hundreds of nodes. There is a limit to how many labels fit on a line, and the chart will start staggering them on two levels well before that.',
      'You want to find communities or hubs by structure alone. Without a good ordering, an arc diagram cannot cluster. A [node graph](/charts/node-graph) can.',
    ],
    reading: <String>[
      'Read along the baseline first: that is the order, and it carries the meaning. Left to right might be time, position, or whatever you sorted by.',
      'Look at arc height. A tall arc is a link between nodes far apart in the order. A run of tiny arcs is a neighbourhood talking to itself.',
      'Follow colour for direction. Each arc takes its source\'s colour, so a rainbow of arcs landing on one node means many different sources point at it.',
      'Judge importance by dot size and arc thickness: dots scale with total value touching the node, strokes with the value of that single link.',
      'Hover an arc for its source, target and value, or a dot for the node\'s total.',
    ],
    tips: <String>[
      '**Order is the chart.** Nodes appear in first-seen order, source column first within each row. Sort your rows deliberately or you are drawing your data entry habits.',
      '**Self-links and non-positive values vanish.** A node that only links to itself will not appear, and a zero or negative value drops the whole link, not just its width.',
      '**Duplicate rows stack.** Two rows with the same pair draw two arcs in the same place. Sum them yourself if you want one thicker arc.',
      '**Direction is weak.** The arc always goes up, never has an arrowhead, and is coloured by source. If direction is the point, pick a chart that shows it.',
      '**Tall arcs get squashed.** When the widest arc would not fit, every arc is flattened equally. Heights stay comparable, but they are no longer semicircles.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'From link rows to a graph',
        formula: '',
        note:
            'Each row of your data is one link: a source name, a target name and, optionally, a value. Without a value function every link counts as \$1\$. Rows with a non-finite or non-positive value are dropped, and so are rows whose source and target are the same node, since a loop has no arc to draw.\n\nNodes are created the first time their name appears, source before target, row by row. That first-appearance order *is* the horizontal order. The chart never sorts, clusters or optimises anything, so if you want a particular order, sort your rows first. Repeated pairs are not merged: two rows between the same nodes draw two arcs on top of each other.',
      ),
      BuiChartMathBlock(
        name: 'Placing nodes and arcs',
        formula:
            'x_k = 24 + \\frac{k}{n-1}\\,(W - 48), \\qquad r_{ab} = \\frac{|x_a - x_b|}{2}\ns = \\min\\!\\left(1,\\; \\frac{H_{\\text{free}}}{\\max_{ab} r_{ab}}\\right)',
        note:
            'With \$n\$ nodes and a drawing width \$W\$, node \$k\$ (counting from \$0\$) sits on the baseline at the horizontal position below, which leaves a margin of \$24\$ pixels on both sides. A link between nodes \$a\$ and \$b\$ becomes the upper half of a circle whose diameter is the distance between them.\n\nIf the widest arc would be taller than the room above the baseline, every arc is flattened by the same factor \$s\$, so arcs become half-ellipses but keep their relative heights. When everything fits, \$s = 1\$ and the arcs are true semicircles.',
      ),
      BuiChartMathBlock(
        name: 'Weights and sizes',
        formula:
            'd_k = \\sum_{\\text{links at }k} v, \\qquad \\rho_k = 3 + 6\\sqrt{d_k / \\max_j d_j}',
        note:
            'Stroke width is linear in the link value: with the largest value \$v_{\\max}\$, a link of value \$v\$ is drawn \$1 + 7\\,v/v_{\\max}\$ pixels wide, so the heaviest link is eight pixels and a feather-weight one is a hair above one. Each arc takes the colour of its **source** node.\n\nA node\'s dot is sized by its degree \$d_k\$, the sum of the values of every link that touches it, in either direction. The radius uses a square root so that the dot\'s *area* follows the total, which keeps one very busy node from swallowing the row.',
      ),
    ],
    story: BuiChartStory(
      who: 'The footnotes that went the long way round',
      year: '',
      body:
          'Ines edited a book on the history of tidal power, forty chapters, three authors, and a cheerful disregard on all sides for who had already said what. Her job in the final month was to make sure that the cross-references ("as shown in Chapter 7", "see the discussion above") pointed somewhere sensible and in the right direction. Forward references, in particular, make readers feel they have missed a meeting.\n\nShe had every reference in a spreadsheet: 212 rows, each with a chapter that cites and a chapter that is cited. She drew them as a network, because that is what a network is for, and got a ball of string that looked like something a cat had finished.\n\nWhat she needed was not the shape of the web. It was a very specific question: which references jump far, and are the far ones forward or backward? That question only exists because chapters come in an order, and the force layout had thrown that order in the bin.\n\nShe pasted the 212 rows into `<ArcDiagram>` from bui-charts, with `source` and `target` as the two chapter columns, and sorted the rows by chapter number first so the chapters appeared in reading order. No value function: every reference counted once.\n\nThe chart looked like a bridge made by a committee. Most arcs were short little hops between neighbouring chapters, exactly as you would hope. But three enormous arcs soared from the last third of the book back to Chapter 3, all the same colour, all from Chapter 31. Chapter 3 was the one with the definitions, which Chapter 31 apparently needed but could not be bothered to restate.\n\nThat was a finding, and an editorial one. Ines moved two definitions into a boxed glossary at the front, deleted nine of the long references and replaced them with a sentence each. The book lost six pages, and the index of cross-references went from 212 to 188, which the copy editor described as the first time in her career a diagram had reduced work.\n\nThe tidal-power industry, to its credit, still does not read the book. The footnotes, however, now go where they say they go.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'chord-diagram',
        why:
            'Same links, but nodes sit on a circle, so no order is implied and direction can be shown.',
      ),
      BuiChartRelatedRef(
        slug: 'sankey',
        why:
            'When the links carry amounts that flow one way and you want the widths to add up.',
      ),
      BuiChartRelatedRef(
        slug: 'node-graph',
        why:
            'When the layout should come from the structure of the links, not from an order you imposed.',
      ),
    ],
  ),
  'sunburst': BuiChartDocSpec(
    tagline:
        'A hierarchy as concentric rings, where each slice\'s angle is its share of its parent.',
    summary:
        'A [pie chart](https://en.wikipedia.org/wiki/Pie_chart) has one level. That is both its charm and its problem: ask it about a company\'s revenue by region, and it is fine. Ask it about revenue by region, then product, then plan, and you are suddenly looking at three pies and a headache. A sunburst is what you get when you decide that a pie chart should have children.\n\nThe centre is the whole. The first ring splits it into its top-level parts, the way a normal pie would. The second ring splits each of those parts in turn, directly outside its parent and within the same angular span, and so on, ring after ring. A slice\'s angle is its share of the parent, and its position tells you what it belongs to. The form goes back to John Stasko\'s work on space-filling hierarchy displays around 2000, and became popular for exactly one reason: it fits a lot of structure into a circle and still looks good on a poster.\n\nIn bui-charts it is also clickable. Click a slice and it becomes the new centre, with its descendants filling the rings. Click the centre to climb back out. That is the difference between a nice picture and a thing you can actually explore.',
    anatomy:
        'Rows with the same path add up; parents are the sum of their children. Colours follow the top-level branch and get lighter with depth. Click a slice to make it the centre; click the centre to go back up. The tooltip shows the value, the share of the parent and the share of the total.',
    useWhen: <String>[
      'You have a **hierarchy with sizes** and want to see the shape of the whole *and* drill into parts: sales by region, product and plan. Budget by division and project.',
      'There are two to four levels and each has a handful of children. That is where the rings stay readable.',
      'Parts of a whole is the story, and the nesting matters: what belongs to what is as important as how big it is.',
      'The audience will click. The drill-down centre makes this a tool for exploration, not only a picture.',
    ],
    avoidWhen: <String>[
      'You need to compare sizes precisely. Angles are harder to judge than lengths, and the same angle looks bigger on an outer ring. Use [Icicle](/charts/icicle) or a bar chart.',
      'The tree is deep (more than five levels) or very lopsided. The outer rings become tangles of slivers.',
      'The data is not nested. A sunburst of one level is a pie chart with extra steps.',
      'Values can be negative or zero in meaningful ways. Non-positive rows are dropped, so they cannot be shown.',
    ],
    reading: <String>[
      'Start in the centre: that is the whole, with its name and total printed in the hole.',
      'Read the first ring as an ordinary pie. Each slice is a top-level group. Its colour is the family colour for everything beneath it.',
      'Move outward. A slice\'s children sit directly outside it within its angle. Pale wedges are deeper levels.',
      'Click any wedge to make it the centre and give its children the full circle. Click the centre to go back up one level.',
      'Hover for value, share of parent and share of total.',
    ],
    tips: <String>[
      '**The path is the structure.** `Plants/Herbs` and `plants/herbs` are different nodes. The chart splits on the separator and trims spaces, but it does not change case.',
      '**Angle is the encoding, not area.** An outer-ring wedge with the same angle covers more area than an inner one, and looks bigger than it is.',
      '**Non-positive values vanish.** A row with a zero or negative value is dropped, and so is its path if nothing else shares it.',
      '**Wedges under about 0.002 radians are not drawn.** A tiny slice is not a bug. Zoom in by clicking its parent.',
      '**Order is first appearance.** Siblings are placed in the order the data introduces them, so sort your rows if you want them ranked by size.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Paths become a tree',
        formula: 'T(v) = a(v) + \\sum_{c \\,\\in\\, \\text{children}(v)} T(c)',
        note:
            'Each row gives a **path** (a string such as `Europe/Spain/Madrid`) and a value. The path is split on the separator, which defaults to `/`, each piece is trimmed, and empty pieces are dropped. Pieces with the same name under the same parent are the same node, so rows pile up on shared prefixes. Rows with a non-finite or non-positive value are skipped.\n\nThe value is added to the node at the *end* of the path. Then totals are pushed up from the leaves, so every node holds its own value plus everything below it. The root, called `Total` unless you rename it, is the grand total. A parent can carry a value of its own (a path that is a prefix of another path), and the part not covered by its children shows up as a gap in the ring.',
      ),
      BuiChartMathBlock(
        name: 'Angles and radii',
        formula:
            '\\Delta\\theta(c) = \\frac{T(c)}{T(\\text{parent})}\\,\\Delta\\theta(\\text{parent}), \\qquad r_k = 0.2R + \\frac{0.8R}{D}\\,k',
        note:
            'Take a focused node (the root until you click) whose slice spans the angles \$[\\theta_0, \\theta_1]\$. Its children divide that span in proportion to their totals, in the order they first appeared in the data. The angle of child \$c\$ is its share of the parent, so full circles are \$2\\pi\$ at the root and smaller wedges deeper down.\n\nRings are all the same thickness. The outer radius \$R\$ is half the smaller side of the chart less a few pixels, the hole in the middle is \$0.2\\,R\$, and the remaining space is divided evenly among the \$D\$ visible levels, where \$D\$ is the height of the focused subtree, capped by the `levels` prop if you set it. A wedge too thin to see (under about \$0.002\$ radians) is not drawn at all.',
      ),
      BuiChartMathBlock(
        name: 'Colour and labels',
        formula: '',
        note:
            'Colour comes from the *top-level branch* a node lives in, taken from the chart palette, and each deeper ring is lightened by \$0.07\$ in lightness (capped so it never goes white). That means a whole family is one hue, graded from dark at the middle to pale at the rim.\n\nA name is printed inside a wedge only if the arc length at the middle of its ring is wider than the text plus a margin, so small slices stay quiet. Hover shows the node\'s value, its share of its parent and its share of the total.',
      ),
    ],
    story: BuiChartStory(
      who: 'The pie chart that wanted a sequel',
      year: '',
      body:
          'Anneke worked at a chain of eleven garden centres in the Netherlands, in the finance department, which she described as being the department that gets invited to the Christmas party but not to the planning. Once a year she presented revenue to the board, and once a year the board asked her a follow-up that the slide could not answer.\n\nThe slide was a pie of revenue by category: plants, tools, furniture, seasonal. The follow-up was always "and what\'s in seasonal?", and the answer was a second slide, and then a third for "and the plants?", and then the CEO asked to go back to the first one.\n\nHer task was to put the whole tree on a single page: category, then subcategory, then product line, with the sizes right and the structure obvious. Preferably in a form that would survive being projected onto a wall in a meeting room whose curtains did not close.\n\nShe exported one row per product line with a path like `Plants/Perennials/Lavender` and the revenue, and gave them to `<Sunburst>` in bui-charts with the default separator. The centre read "Total" with the year\'s revenue, and the first ring looked like the pie the board was used to.\n\nThe outer rings were the surprise. Under Seasonal sat a thick slice called Christmas trees, and under Plants a surprisingly wide wedge called Herbs, which, thanks to a supplier contract, were three times as profitable as anyone had assumed. She clicked into Seasonal during the meeting and the CEO\'s question was answered before he finished it.\n\nThe board spent the hour looking at the chart rather than asking for the next one, which Anneke counts as a victory of format over human nature. Herbs got a bigger shelf. The Christmas trees got a polite round of applause, and a note that they were only profitable for eleven days.\n\nShe still presents it every year. The curtains have since been replaced.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'icicle',
        why:
            'The same tree as rows of blocks. Widths are easier to compare than angles.',
      ),
      BuiChartRelatedRef(
        slug: 'mekko',
        why: 'When you only have two levels and want area to carry the answer.',
      ),
      BuiChartRelatedRef(
        slug: 'waffle',
        why:
            'When you want a single level and need people to count units, not judge angles.',
      ),
    ],
  ),
  'spider': BuiChartDocSpec(
    tagline:
        'Several measures on spokes around a centre, joined into one polygon per thing you are comparing.',
    summary:
        'Video game character sheets, football scouting reports and wine tasting cards all do the same thing: take a few measures that have nothing to do with each other, put them on a common 0-to-100 scale and ask you to believe that the resulting shape is a personality. It is a fair trick. A tall, pointy polygon on the right-hand side says *fast and bad at defending* faster than a table of six numbers does.\n\nThe spider chart (also called a [radar chart](https://en.wikipedia.org/wiki/Radar_chart), a web chart, or in some circles a star plot) arranges one spoke per measure at equal angles around a centre. Each item gets a point on every spoke, at a distance from the centre that says how high it scores, and the points are joined into a closed polygon. Two polygons laid over each other let you compare two profiles at a glance. People have been drawing versions of this since the nineteenth century, usually under a more dignified name.\n\nIt also has the worst reputation in the field, deserved about half the time. The chart is excellent at one job, comparing the *shape* of a handful of profiles, and miserable at nearly everything else. This page is about knowing which half you are in.',
    anatomy:
        'All spokes share one scale from 0 to max. Values above it reach past the rim.',
    useWhen: <String>[
      'You are comparing **a few items across 3 to 10 measures** that share a scale, such as scores out of 100, skill ratings or percentile ranks.',
      'The *shape* of a profile is the answer: a balanced all-rounder versus a specialist with one high spike.',
      'You want a compact picture of one or two things, a player against the league average, a product against its competitor, that a non-technical reader will take in without a lecture.',
      'The measures are conceptually on the same level and have no natural order, so the arbitrary order of the spokes does not mislead.',
    ],
    avoidWhen: <String>[
      'You have more than about five items. Overlapping polygons blur into a coloured cobweb. Use [parallel coordinates](/charts/parallel-coordinates) or a grouped bar chart.',
      'The measures are on different units and you have not put them on one scale first. The chart has only one scale.',
      'The axes have a natural order, like months or hours. Then you want a line chart, or a [Nightingale rose](/charts/nightingale-rose) if the order is cyclic.',
      'You need to read exact values. Distances from a centre are easy to see and hard to measure. A bar chart is the honest choice.',
    ],
    reading: <String>[
      'Find the centre and the rim: the centre is the minimum (zero), the rim is the chart\'s `max`. Ignore the grid at first and just look at the shapes.',
      'Compare polygons by where they stick out. A spike on one spoke is a strength, a dent is a weakness, and a near-circle is an all-rounder.',
      'Do not read the area. It changes if you change the axis order. Look at individual spokes instead.',
      'Hover a spoke to see each item\'s value on that axis. Click a legend entry to hide a shape or isolate one.',
    ],
    tips: <String>[
      '**One scale for all spokes.** There is only a single `max`. Convert measures to a common scale (percentiles, 0-100 scores) before charting, or the biggest unit takes over.',
      '**Order changes the picture.** The same data with the axes shuffled gives a different polygon and a different area. Put related measures next to each other and keep the order the same between charts.',
      '**Default max follows the data.** If you leave `max` unset, two charts with different data will have different outer rings. Set it explicitly when you compare.',
      '**More than five shapes is a cobweb.** Hide some from the legend, or switch to a different chart.',
      '**Values past the max are clipped at the rim.** A score of 130 on a 100 scale looks the same as 100.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Spokes and radius',
        formula:
            '\\theta_a = \\frac{2\\pi\\, a}{p}, \\qquad \\rho_{ia} = R \\cdot \\operatorname{clamp}\\!\\left(\\frac{v_{ia}}{M},\\; 0,\\; 1\\right)',
        note:
            'Take \$p\$ axes (the spokes) and \$m\$ items. The axes are spread evenly around the circle: axis \$a\$ is at the angle below, with the first axis at angle zero and the rest following in the order you listed them. An item\'s value \$v_{ia}\$ is mapped to a distance from the centre along that spoke.\n\nEvery spoke shares one scale. With \$M\$ the chart\'s maximum, a value \$v\$ sits at the fraction below of the outer radius, clamped to \$[0, 1]\$, so values past the maximum are drawn at the rim rather than off the page and negative values at the centre. Non-finite values are drawn at the centre too. If you do not set `max`, it is the largest finite non-negative value in the whole table, which means the chart rescales when your data changes. Set it when you compare charts.',
      ),
      BuiChartMathBlock(
        name: 'The polygon',
        formula:
            'P_i = \\bigl( \\rho_{i0}\\cos\\theta_0,\\; \\rho_{i0}\\sin\\theta_0 \\bigr),\\; \\dots,\\; \\bigl( \\rho_{i,p-1}\\cos\\theta_{p-1},\\; \\rho_{i,p-1}\\sin\\theta_{p-1} \\bigr)',
        note:
            'Item \$i\$\'s polygon joins its \$p\$ points in axis order, then closes back to the first. By default it is filled at \$0.2\$ opacity with a \$2\$ pixel outline, so overlapping shapes stay readable. Grid rings are drawn at \$L\$ equally spaced radii (five by default), either as polygons that match the axes or, if you choose, as circles.',
      ),
      BuiChartMathBlock(
        name: 'Why the area lies',
        formula:
            '\\text{Area}(P_i) = \\frac{\\sin(2\\pi/p)}{2} \\sum_{a=0}^{p-1} \\rho_{ia}\\,\\rho_{i,(a+1) \\bmod p}',
        note:
            'The area of the polygon looks like a summary of how good the item is, and it is not one. For a closed polygon the area is a sum over *neighbouring pairs* of axes, so it depends on the order in which you listed them.\n\nSwap two axes and the same data produces a different area, which a quick check will confirm. Treat the shape as a way to compare profiles, not the area as a score. If you need a single number, compute it yourself and put it in a bar chart.',
      ),
    ],
    story: BuiChartStory(
      who: 'Three left backs and one very honest chart',
      year: '',
      body:
          'Dami was the only analyst at a third-division football club, which in practice meant he was also the person who knew where the spare pens were. In January the manager came to his desk with a problem and a coffee: the club could afford one new left back, there were three on the shortlist, and the scouts disagreed about all three.\n\nDami had a spreadsheet of six numbers for each player, drawn from the league\'s open data: tackles won, interceptions, progressive passes, crosses completed, dribbles completed and aerial duels won, all converted to percentiles within the position. Eighteen numbers in a grid and a manager who liked pictures.\n\nThe question was not who was best, since nobody could agree on what that meant. It was which of the three would fill the *gap* in this particular team, which was short on crossing and long on tackling. That is a question about profiles, and profiles are what the spider chart is for.\n\nHe loaded the percentiles into `<Spider>` from bui-charts with the six measures as axes and fixed `max` at 100, so every player used the same scale. Three polygons, one for each candidate, and a fourth in grey for the current left back.\n\nCandidate A was a big green blob that bulged over tackles and aerials and collapsed on crossing, a copy of the man already at the club. Candidate B was a lopsided kite, pointing hard at progressive passes and crosses. Candidate C was fine at everything, which is a kind of compliment and a kind of insult.\n\nThe manager pointed at the kite and said "him". Dami pointed out the aerial duels were poor, which it was, and they agreed the club could live with that. B played 17 games, delivered eight assists from crosses, and lost the aerial duels in exactly the way the chart had predicted.\n\nDami got a pen budget for the next season. It was the only recognition the analysis department needed.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'parallel-coordinates',
        why:
            'When you have many items, or measures with different ranges, and want each on its own axis.',
      ),
      BuiChartRelatedRef(
        slug: 'nightingale-rose',
        why:
            'When the spokes are a cycle like months and you want wedges that stack by cause.',
      ),
      BuiChartRelatedRef(
        slug: 'bullet',
        why: 'When you only need one measure against its target and range.',
      ),
    ],
  ),
  'nightingale-rose': BuiChartDocSpec(
    tagline:
        'A polar bar chart: one wedge per period or direction, stacked by cause, with area that follows the value.',
    summary:
        'In 1858 [Florence Nightingale](https://en.wikipedia.org/wiki/Florence_Nightingale) had a problem that was not medical. The British Army had lost far more men to disease in the Crimean War than to the enemy, and the people who could change that, ministers and committee members, did not read tables. She drew them a picture instead: a ring of wedges, one for each month, with the area of each wedge standing for the number of deaths. The big blue wedges were deaths from preventable disease, and they dwarfed everything else.\n\nShe called them wedges. History has called them coxcombs, polar area diagrams and, most often, Nightingale roses. Whatever the name, the form is a bar chart bent around a circle. Each period gets a sector, the sectors stack from the centre outward by cause, and because the circle is the natural shape of a year or a day or a compass, the picture shows the cycle as well as the size.\n\nA rose is for data that repeats. Twelve months, twenty-four hours, eight wind directions: things that come back to where they started. Put those on a line and you cut the cycle at an arbitrary point. Wrap them around a circle and January sits next to December, which is the only honest place for it.',
    anatomy:
        'Rows are stacked outwards in each sector. Each wedge\'s area follows its value: the radius grows with the square root, as in Nightingale\'s original. It shares the polar painter, legend and tooltip with <Spider>.',
    useWhen: <String>[
      'The categories are **cyclic**: months, hours of the day, days of the week, compass directions. The wrap-around is the point.',
      'You want a composition inside each period too, such as deaths by cause, sales by channel, rainfall by storm type.',
      'You have between six and twenty-four sectors. Fewer is a pie. More is a hedgehog.',
      'Your audience is more likely to remember a picture than a table, and the story is about a cause that grows and shrinks through the cycle.',
    ],
    avoidWhen: <String>[
      'The categories are not cyclic. Use a bar chart: it is easier to read and does not pretend the first and last are neighbours.',
      'You need accurate comparison between sectors. Lengths on a radial layout are harder to judge than lengths on a straight baseline.',
      'There is one wedge much bigger than the rest. Because the radius is a square root, it compresses the large values, which is honest and sometimes disappointing.',
      'You have many series. Beyond four or five, stacked wedges become a shuffle of thin slices.',
    ],
    reading: <String>[
      'Find the starting sector and its direction. The sectors are in the order you gave them, going once round the circle.',
      'Judge each wedge by its *area*. Do not compare radii directly: a wedge that reaches twice as far holds about four times the value.',
      'Read the stack from the centre outward. The innermost colour is the first series. Its share of a sector is easiest to judge because everything else stacks on it.',
      'Look for the sectors that jut out. Those are the peaks of the cycle, and the colours show what causes them.',
      'Hover a sector for its values. Click a legend entry to hide a series or isolate one.',
    ],
    tips: <String>[
      '**Read area, not radius.** Because radius is the square root of the stacked value, a wedge that is twice the value is about 1.4 times as long. Judge by area.',
      '**Series order changes the look.** The first series is innermost and easiest to measure. Put the one you care most about first.',
      '**Equal radius steps, not equal value steps.** The faint rings are evenly spaced in radius. They are a guide, not a scale, so use hover for numbers.',
      '**Negative and zero values are not drawn.** Only finite positive values make a wedge.',
      '**Default max follows the tallest sector.** If you compare two roses, set `max` yourself so they share a scale.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Sectors and stacks',
        formula:
            '\\theta_j = \\frac{2\\pi\\,(j + \\tfrac12)}{n}, \\qquad C_{ij} = \\sum_{k \\le i} v_{kj}',
        note:
            'Take \$n\$ sectors (months, say) and \$m\$ series (the causes). Sector \$j\$ is centred at the angle below and spans \$2\\pi/n\$ with a small gap on either side, and the first sector starts half a step round, so no sector is centred on the zero direction. Series stack from the centre outward in the order you give them: the first series is innermost.\n\nLet \$v_{ij}\$ be series \$i\$ in sector \$j\$. Only finite positive values are drawn, and the cumulative value at the outer edge of series \$i\$ is the sum up to and including it.',
      ),
      BuiChartMathBlock(
        name: 'Radius follows the square root',
        formula:
            'r_{ij} = R \\sqrt{\\operatorname{clamp}\\!\\left(\\frac{C_{ij}}{M},\\; 0,\\; 1\\right)}\n\\text{area}(i,j) = \\frac{\\pi}{n}\\,\\bigl(r_{ij}^2 - r_{i-1,j}^2\\bigr) \\;\\propto\\; v_{ij}',
        note:
            'This is the point of the chart, and it is the point Nightingale got right. If radius were proportional to value, a wedge that is twice the value would have *four times* the area, since area grows with the square of the radius, and the eye would overreact. So the radius uses the square root of the cumulative value, and the area of the ring segment is proportional to the value it stands for.\n\nWith \$R\$ the outer radius and \$M\$ the chart\'s maximum, the boundary after series \$i\$ in sector \$j\$ is at the radius below, clamped between \$0\$ and \$R\$. If you do not set `max`, it is the tallest *stacked* column, that is the largest sum of values within any one sector.',
      ),
      BuiChartMathBlock(
        name: 'What the rings mean',
        formula: '',
        note:
            'The faint reference rings are drawn at equal steps of *radius*, four by default, not at equal steps of value. Because radius is a square root of value, the rings are closer together in value terms near the rim. Use them to judge how far out a wedge goes, and use hover for the numbers. A wedge twice as big in value is about \$1.41\$ times as long, and the chart is honest about it.',
      ),
    ],
    story: BuiChartStory(
      who: 'The month that broke the pie',
      year: '',
      body:
          'Hamid ran operations for a regional pharmacy chain, forty shops and one head office whose coffee machine had been broken since the previous June. His quarterly job was to explain staffing, and his quarterly obstacle was that his bosses read two kinds of charts: line charts that went up, and anything he did not show them.\n\nThe thing he needed to explain was call volume to the pharmacy helpline, which came in three flavours: refill questions, side-effect questions and stock questions. The monthly totals had a pattern, but it was a pattern buried in a twelve-by-three table and the head of customer service had no appetite for twelve-by-three tables.\n\nWhat he needed was a picture where December and January were visibly neighbours, because the winter peak ran across the new year, and where each month\'s calls were split by type so the cause of the peak was part of the picture, not a footnote. A line chart cut the winter in half. A stacked bar did the same.\n\nHe put the 36 numbers into `<NightingaleRose>` from bui-charts with twelve months as `sectors` and three series. Refills went in first, so they sat on the inside. The chart rounded the year into a clock face with a bulge.\n\nThe bulge was side-effect questions. They did not peak in winter, as everyone assumed, but in late September and October, in a fat orange crescent about a month wide that had nothing to do with the cold. A new brand of blood-pressure tablets had come into stock in September, and the helpline had been absorbing the questions without anyone noticing.\n\nHamid took the picture to the pharmacists, who agreed to put a printed leaflet in every bag. The following autumn the crescent shrank by about 40% and the helpline staff took their first full lunch break in October.\n\nFlorence Nightingale would have recognised the diagram and been unimpressed by the coffee machine.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'spider',
        why:
            'When the spokes are not a cycle and you want to compare profiles, not stack causes.',
      ),
      BuiChartRelatedRef(
        slug: 'sunburst',
        why: 'When the stack inside each wedge is itself a hierarchy.',
      ),
      BuiChartRelatedRef(
        slug: 'mekko',
        why:
            'When the periods are not cyclic and you want area to carry the answer in a rectangle.',
      ),
    ],
  ),
  'parallel-coordinates': BuiChartDocSpec(
    tagline:
        'One vertical axis per measure and one polyline per row, so patterns across many measures show up as bundles of lines.',
    summary:
        'A scatter plot is a marvellous invention that stops working at the third dimension. Add a colour for a fourth, a size for a fifth, and by the sixth you are explaining the legend to someone who has stopped listening. Real data usually has ten columns, not two, and you would like to look at all of them at once without building a small museum.\n\n[Parallel coordinates](https://en.wikipedia.org/wiki/Parallel_coordinates) do it with a change of viewpoint. Instead of putting the axes at right angles, lay them out side by side, all vertical, all parallel. A row of data is then a path: it crosses the first axis at its value for the first measure, the second axis at its value for the second, and so on, and you connect the dots with a line. A thousand rows are a thousand lines, and any two measures can be compared by looking at what the lines do between neighbouring axes.\n\nThe idea was developed into a working tool by [Alfred Inselberg](https://en.wikipedia.org/wiki/Alfred_Inselberg), who spent decades showing that a point in many dimensions becomes a line in this picture and a line becomes a point. For you, the practical version is simpler. If the lines between two axes run parallel, the measures rise and fall together. If they criss-cross in an X, one goes up as the other goes down. If they bundle into a thick ribbon, you have found a cluster.',
    anatomy:
        'Each axis is scaled from its own minimum to its maximum, both written at its ends. Hover near a line to highlight it and read all its values. A missing value breaks the line. It takes the same axes / value data as <Spider>.\n\nZoom: hold Ctrl (Cmd on macOS) and scroll, or pinch, to zoom about the pointer. Drag a rectangle to zoom into it, Shift and drag to pan, and double-click to reset.',
    useWhen: <String>[
      'You have **many rows across several measures**, say five to fifteen, and want to look for clusters, trends and outliers at once.',
      'The measures are in different units and you have no wish to rescale them: each axis has its own range.',
      'You have a class label and want to see which measures separate the classes: colour by `group` and look for axes where the colours do not overlap.',
      'You want a quick overview before choosing which pairs to look at in a scatter plot.',
    ],
    avoidWhen: <String>[
      'You only have two or three measures. A scatter plot is simpler and more accurate.',
      'You have tens of thousands of rows. The lines overprint into a solid block. Bin them first, or sample.',
      'The axes cannot be put in a meaningful order. The chart is sensitive to adjacency, and a bad order hides what is there.',
      'You need to compare absolute heights across axes. Each axis has its own scale, so only the shapes and the relative positions are comparable.',
    ],
    reading: <String>[
      'Read the axis labels first: the top number is the maximum for that measure and the bottom is the minimum. Each axis has a different scale.',
      'Look at the gaps between neighbouring axes. Parallel lines mean the measures move together. Crossing lines mean they move in opposition.',
      'Look for thick bundles of one colour. A bundle is a cluster, and when it separates from other colours on some axis, that measure tells the classes apart.',
      'Find the lone line that does something different from the rest: that is an outlier, and it is easy to spot here.',
      'Hover a line to read the row and bring it to the front. Click a legend entry to isolate a group.',
    ],
    tips: <String>[
      '**Axis order is part of the answer.** Patterns show up between neighbours. If two related measures are at opposite ends, their relationship will not be visible. Reorder before concluding there is nothing there.',
      '**Every axis has its own range.** The heights on different axes are not comparable. A line that is high on two axes is high *relative to each axis\'s range*, not equal in size.',
      '**Outliers stretch an axis.** One extreme value expands that axis and flattens everything else. Remove or clip it if it is an error.',
      '**Too many lines is a solid block.** Lower `line_opacity`, narrow `line_width`, or group rows by class before drawing.',
      '**Missing values split the line.** A gap in a row\'s data breaks its line, rather than joining across it.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'One scale per axis',
        formula:
            's_{ia} = \\frac{v_{ia} - \\ell_a}{u_a - \\ell_a}, \\qquad \\bigl(x_a,\\; y_{ia}\\bigr) = \\Bigl(X_0 + \\tfrac{a}{p-1}\\,W,\\;\\; Y_{\\text{bottom}} - s_{ia}\\,H\\Bigr)',
        note:
            'Take \$m\$ rows and \$p\$ axes. Each axis has its **own** range, set from the data: the smallest and largest finite values in that column, written \$\\ell_a\$ and \$u_a\$. That is the main difference from a [spider chart](/charts/spider), where all spokes share one scale, and it is why a column in grams and a column in euros can sit next to each other.\n\nA value \$v_{ia}\$ becomes a share of the axis height, and the polyline for row \$i\$ goes through the points below. If an axis has no spread (all values equal, \$u_a = \\ell_a\$), every row is drawn at the middle of that axis. The top and bottom of each axis are labelled with \$u_a\$ and \$\\ell_a\$.',
      ),
      BuiChartMathBlock(
        name: 'Lines, gaps and groups',
        formula: '',
        note:
            'Axes are spaced evenly from left to right, in the order you list them. That order is not decorative: the chart only shows relationships between *neighbouring* axes clearly, so the same data with the axes reshuffled reveals different patterns. Related measures should sit next to each other.\n\nA value that is missing or not finite breaks the line: the row is drawn as separate runs on either side of the gap instead of being joined through it. Lines are drawn at \$0.6\$ opacity and \$1.5\$ pixels by default so that dense areas become darker where many rows overlap, which is how you see a bundle.\n\nColour comes from the `group` function if you give one, so all rows of the same class share a colour and the legend lists the groups. Without it, every row gets its own colour and the legend is hidden. Hovering a line draws it on top at full strength and dims the rest, which is how you read one row among many.',
      ),
      BuiChartMathBlock(
        name: 'Why the lines cross',
        formula: '',
        note:
            'Between two neighbouring axes, two rows cross exactly when their order on one axis is the reverse of their order on the next. Lots of crossings mean the two measures are negatively related, and almost no crossings mean they are positively related. That is a rank statement, not a linear one, and it is the intuition behind the picture.',
      ),
    ],
    story: BuiChartStory(
      who: 'Eleven wines and a stubborn hunch',
      year: '',
      body:
          'Rosalind was a junior chemist at a small winery whose owner, Mr. Okafor, believed with great sincerity that the wines from the north slope were better. He could not say why. He said "structure" a lot and gestured with a glass, and the lab had an assignment to find out whether chemistry agreed.\n\nThe lab measured eight things in every batch: alcohol, acidity, residual sugar, tannin, pH, sulphur dioxide, colour intensity and density. There were 190 batches over six harvests, each tagged by slope. Eight columns of numbers in different units, and an owner who disliked scatter-plot matrices on the grounds that there were too many of them.\n\nThe task was to see, across all eight measures at once, whether the batches from the two slopes were different in any way that a person could see. That is a question about many dimensions and two groups, and the type of picture that makes a hunch testable.\n\nShe put the 190 rows into `<ParallelCoordinates>` from bui-charts, with the eight measures as `axes`, the slope as `group`, and the opacity turned down to 0.35 so that overlaps would show. The axes were already in a sensible order, and she moved sugar next to acidity because they tend to trade off.\n\nNorth slope lines came out as a tidy teal ribbon that ducked low through acidity, sat high on tannin and bunched hard on colour intensity. The south slope was a loose orange cloud with no commitments. At tannin and colour the two groups barely overlapped. Mr. Okafor had not been wrong, and he looked disturbed by how much he enjoyed it.\n\nThere was also one lone line, a north slope batch with a sulphur dioxide reading three times higher than any other. It had been mislabelled. The sample was from a barrel that had been treated for a mould problem. Rosalind removed it, and the lab added a check for the tag.\n\nThe north slope got a label that said "high tannin, deep colour" and the owner stopped saying "structure" for nearly a week.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'spider',
        why:
            'When there are only a few items to compare and every measure shares the same scale.',
      ),
      BuiChartRelatedRef(
        slug: 'dendrogram',
        why:
            'When you want to find the groups first and then look at what separates them.',
      ),
      BuiChartRelatedRef(
        slug: 'heatmap',
        why: 'When you want a compact grid of values and not lines.',
      ),
    ],
  ),
  'radiation-pattern': BuiChartDocSpec(
    tagline:
        'How strongly an antenna sends or hears in each direction, drawn as a polar plot in decibels.',
    summary:
        'An antenna is not a lamp. A lamp sends light roughly everywhere and you are happy with that. A good antenna sends its energy where you want it and as little as possible elsewhere, and the picture that says how well it manages is the [radiation pattern](https://en.wikipedia.org/wiki/Radiation_pattern): stand at the antenna, face every direction in turn, and mark how much signal there is.\n\nThe shape is the product. A broad round blob is an omnidirectional antenna, good for a phone, useless for a link to a hilltop. A narrow main lobe with a ring of small side lobes is a dish. A lobe that points forward with almost nothing behind it is a directional antenna you can aim. Each of these shows up instantly in polar form, and almost none of it shows up in a table of numbers.\n\nThe plot is almost always in [decibels](https://en.wikipedia.org/wiki/Decibel), because the range is vast: the main lobe may be ten billion times stronger than the sidelobes, and on a linear scale they would not exist. The chart puts your gain figures on a decibel scale with the strongest direction at the rim and the floor at the centre, so every lobe, down to the ones you wish were not there, gets a place on the page.',
    anatomy:
        'Spokes every 30°, rings labelled in dB. A pattern that covers the full circle is closed and filled. Hover to read every pattern\'s gain at the nearest angle.',
    useWhen: <String>[
      'You are comparing an antenna design against its specification: main lobe direction, beamwidth, sidelobe level, front-to-back ratio.',
      'You have two cuts of the same antenna, such as the E-plane and the H-plane, and want them drawn on the same axes.',
      'You are reviewing measurements from an anechoic chamber, or a simulation, and want to see where the unwanted lobes are.',
      'You want a picture that an RF engineer will read without a caption.',
    ],
    avoidWhen: <String>[
      'You want the full three-dimensional pattern. A polar chart is one slice. You can draw several, but not a sphere.',
      'Your data are linear power or voltage. Convert to dB first, because the radial scale is linear in dB and will crush the small lobes.',
      'You want to compare values exactly. Rings are labelled in steps. A table or a plain [XY Chart](/charts/xy-chart) of gain against angle is better for reading numbers.',
      'You are plotting something that is not directional. Categories arranged round a circle belong in a [Spider](/charts/spider) or a [Nightingale Rose](/charts/nightingale-rose), not a pattern.',
    ],
    reading: <String>[
      'Find the main lobe: the longest petal, pointing in the direction of peak gain. Check that it points where you intended.',
      'Measure its width at the ring 3 dB below the peak. That is the half-power beamwidth.',
      'Look at the smaller petals. The tallest side lobe sets your sidelobe level, and the lobe opposite the main one is the back lobe, the front-to-back ratio being the gap between them.',
      'Hover to read the gain of every pattern at the nearest sample angle. Hover snaps to samples, so a coarse measurement will snap coarsely.',
    ],
    tips: <String>[
      '**Angle convention.** Angles are in degrees, clockwise from the top. A pattern stored counter-clockwise from the right will look rotated and mirrored. Convert it before plotting.',
      '**Linear data in dB clothing.** If the values are linear power, the whole lobe looks like a thin spike and the sidelobes vanish. Convert with \$10\\log_{10}\$ first.',
      '**Min and max chosen badly.** The defaults assume a peak near 0 dB and a 40 dB floor. A broad pattern of 8 dBi gain with a floor of minus 32 dBi has no detail near the rim. Set `min` and `max` explicitly.',
      '**Comparing plots with different scales.** Two patterns drawn with different floors look equally sharp but are not. Fix `min` and `max` for every plot in a comparison.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'From gain to radius',
        formula:
            'r = R\\,\\operatorname{clamp}\\!\\left(\\frac{g - g_{\\min}}{g_{\\max} - g_{\\min}},\\; 0,\\; 1\\right)',
        note:
            'Each sample is an angle \$\\theta\$ in degrees, clockwise from the top, and a gain \$g\$ in dB for each pattern you add as a child. A sample lands at radius \$r\$ and angle \$\\theta\$ with the rule below, where \$g_{\\max}\$ is the dB at the rim (`max`) and \$g_{\\min}\$ the dB at the centre (`min`), and \$R\$ is the plot\'s radius in pixels. Gains below the floor are clamped to the centre, and gains above the rim to the rim.',
      ),
      BuiChartMathBlock(
        name: 'Defaults, rings and spokes',
        formula: '',
        note:
            'If you give no `max`, it is the highest finite gain in any of the patterns, rounded up to a multiple of 10 dB; if there is none, it is 0. The floor defaults to \$g_{\\max} - 40\$ dB. So a pattern normalised to 0 dB at its peak spans 0 to minus 40 dB, and the radial scale is linear in decibels: each ring is an equal step in dB.\n\n`levels` rings (4 by default) are drawn at equal dB steps and labelled in dB, and twelve spokes mark every 30 degrees. A pattern that covers the full circle is closed and lightly filled (fill opacity 0.1). An open pattern covering a partial sweep is drawn as a line only, so a one-sided measurement does not claim data it does not have.',
      ),
      BuiChartMathBlock(
        name: 'Relationship to the physics',
        formula:
            'AF(\\theta) = \\frac{\\sin(N\\psi/2)}{N\\sin(\\psi/2)}, \\qquad \\psi = \\frac{2\\pi d}{\\lambda}\\cos\\theta\ng(\\theta)\\,[\\text{dB}] = 10\\log_{10}\\frac{P(\\theta)}{P_{\\max}}',
        note:
            'The chart does not compute a pattern; it plots what you measured or simulated. For orientation, a uniform linear array of \$N\$ isotropic elements with spacing \$d\$ and wavelength \$\\lambda\$ has the array factor below, and the gain in dB is \$20\\log_{10}|AF|\$ of the field, which is \$10\\log_{10}\$ of the power. The half-power beamwidth is where the pattern has fallen 3 dB from its peak, which is the figure most data sheets quote.',
      ),
    ],
    story: BuiChartStory(
      who: 'The dish that heard the neighbours',
      year: '',
      body:
          'Ruth worked for a rural internet provider that ran radio links between hilltops, and she had a complaint: a customer in a valley complained that the link dropped every evening around seven. The link margin was fine. The weather was fine. The only thing that happened at seven was that, as far as anyone could tell, somebody three kilometres away turned on a microwave link of their own.\n\nThe antenna was a small panel with a stated beamwidth of 20 degrees and a stated sidelobe level of minus 25 dB. Those are the numbers on the box. They tell you the antenna passes its test, not what it does at 140 degrees, where it turns out the interference was coming from.\n\nShe wanted the whole picture, from every direction, for the actual antenna as installed, with the measured pattern of the panel on top of the manufacturer\'s. She had a rotator and a signal generator and an afternoon in a field, which is the complete equipment list for most antenna measurements and a good reason to enjoy them.\n\nShe recorded the gain every five degrees and passed both sets to `<RadiationPattern>` as two `<TrendSeries>` children, with the floor at minus 40 dB. The manufacturer\'s pattern was a tidy lobe with small, even petals. Her measurement had the same main lobe, and then, around 140 degrees, a bump that rose to minus 14 dB: a side lobe 11 dB higher than the specification.\n\nA plot like that is a small argument by itself. The neighbour\'s link sat at 142 degrees from her boresight. The bump was listening to the neighbour\'s transmitter, which raised its power in the evening peak. The data sheet pattern was a drawing of a good antenna. Hers was a picture of a specific one, with a bracket bent by two degrees and a mounting pole that reflected into the back half.\n\nShe straightened the bracket, moved the dish 40 centimetres to take the pole out of the way, and re-measured. The lobe at 140 degrees dropped to minus 26 dB, inside the specification. The link has not dropped at seven since, and the neighbour has never been told that they were, briefly, the most powerful thing within three kilometres.\n\nRuth has since asked for the measured pattern on every installation. The manufacturer\'s drawing, she says, is a promise, and the plot is a receipt.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'spider',
        why:
            'When the axes are categories and not angles in space, and you want a radar-style comparison.',
      ),
      BuiChartRelatedRef(
        slug: 'nightingale-rose',
        why:
            'When you want polar bars for quantities that repeat around a circle, like months or compass directions.',
      ),
      BuiChartRelatedRef(
        slug: 'smith-chart',
        why:
            'When the question is how well the antenna is matched to its feed across frequency, not which way it points.',
      ),
    ],
  ),
  'sequence-logo': BuiChartDocSpec(
    tagline:
        'Stacks of letters whose height says how conserved each position of a set of aligned sequences is.',
    summary:
        'Imagine two hundred strings of DNA, each twenty letters long, all of which a protein happily binds to. You line them up and stare. Position 7 is almost always a G. Position 12 is a coin toss between A and T. Position 3 is whatever. A consensus sequence would say GATTACA-something and throw away everything you just noticed about the confidence at each spot.\n\nA [sequence logo](https://en.wikipedia.org/wiki/Sequence_logo) keeps that confidence. At each position it draws a stack of the letters that occur there, each letter as tall as its frequency times the information the column carries, with the most common letter on top. The whole stack\'s height is a number in bits: how much the position tells you beyond random chance. Tall stacks are the places where evolution refused to compromise. Short, messy ones are the places it did not care. Thomas Schneider and Mike Stephens introduced the format in 1990 and it has appeared on the front of a remarkable number of papers since.\n\nThe logo is a bar chart that has swallowed its own labels. The letters *are* the bars, and the only thing you need to know to read it is that tall means "this position matters".',
    anatomy:
        'Each column stacks its letters, largest on top. In bits, a column\'s height is its information content, log₂(alphabet size) − entropy − correction, and letters split it by frequency. DNA and RNA letters are vector glyphs stretched to their height. Amino acids are coloured by chemistry. Gaps and unknown letters are skipped.',
    useWhen: <String>[
      'You have a set of **aligned sequences** (binding sites, motifs, a protein family) and want to show which positions are conserved and what the variants are.',
      'A consensus string would hide the confidence. The logo shows it, and a position that is 60/40 does not get flattened to one letter.',
      'You want to see at a glance which positions matter: tall stacks are constrained, short ones are free.',
      'You are comparing motifs from different experiments. Put logos in the same units and the same scale and read the shapes.',
    ],
    avoidWhen: <String>[
      'The sequences are not aligned. A logo assumes that column \$j\$ means the same thing in every row. Unaligned sequences produce confident nonsense.',
      'You have only a handful of sequences. The small-sample correction will flatten the logo, and any single mutation looks like a trend. Show the raw alignment instead.',
      'You need to show statistical significance. A logo is a summary, not a test.',
      'The sequences are very long (hundreds of positions). Letters shrink to nothing. Break the sequence into windows.',
    ],
    reading: <String>[
      'Read the vertical axis: it is in bits and its top is the most any position can carry (2 bits for DNA, about 4.3 for protein).',
      'Look at stack height. A tall stack is a conserved position. A flat one means anything goes.',
      'Look inside a stack. The letter on top is the most common one, and a stack of two letters of roughly equal height is a position that can be either.',
      'Use the position numbers along the bottom, which start at `start` (default 1) and can be set to match a gene or a motif numbering.',
      'Hover a letter to see its frequency and its height in bits.',
    ],
    tips: <String>[
      '**Alignment is your job.** The chart takes the position in the string as the column. A single insertion shifts everything after it and washes out the logo.',
      '**Gaps and other characters are ignored.** A dash or an N does not count as a letter in the column, which means a position full of gaps can look as conserved as a position full of data. Check the counts.',
      '**Few sequences, short logo.** The small-sample correction deliberately lowers the height when you have little data. Turn it off only if you know why.',
      '**Bits are against a uniform background.** There is no correction for an AT-rich or GC-rich genome, so a column of A in an AT-rich genome looks more informative than it is.',
      '**Units change the story.** With `Probability` the stack height is frequency, not information, and every column reaches the top.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Counting',
        formula:
            'p_{b j} = \\frac{n_{b j}}{n_j}, \\qquad n_j = \\sum_{b} n_{b j}',
        note:
            'Take \$N\$ aligned sequences, uppercased, over an alphabet of size \$s\$: \$4\$ for DNA and RNA, \$20\$ for protein. By default the alphabet is detected: DNA if every letter is in ACGT, RNA if every letter is in ACGU, protein otherwise. At each position \$j\$ the chart counts how often each letter occurs. Characters outside the alphabet, such as gap dashes, are ignored at that position, so \$n_j\$ is the number of valid letters there, not necessarily \$N\$. A position with no valid letters is left empty.\n\nThe width of the chart is the length of the longest sequence. Shorter sequences simply contribute nothing at the positions they lack.',
      ),
      BuiChartMathBlock(
        name: 'Information content',
        formula:
            'H_j = -\\sum_{b} p_{b j}\\,\\log_2 p_{b j}, \\qquad e_j = \\frac{s - 1}{2 \\ln 2 \\cdot n_j}\nR_j = \\max\\bigl(0,\\; \\log_2 s - H_j - e_j\\bigr)',
        note:
            'The uncertainty of a column is its [Shannon entropy](https://en.wikipedia.org/wiki/Entropy_(information_theory)) \$H_j\$ in bits. A column where all letters are equally likely has the maximum entropy \$\\log_2 s\$ (\$2\$ bits for DNA, about \$4.32\$ for protein). A column with one letter has zero. The information at a position is how far it sits below the maximum.\n\nA small sample lies in a particular way: with few sequences, a column can look conserved by chance. The chart applies the small-sample correction \$e_j\$ from Schneider\'s original paper, on by default (`correction`), and clamps the result at zero. This is why a logo built from five sequences looks short and one from five hundred looks tall at the same conserved positions. The comparison is against a uniform background. There is no adjustment for the base composition of the genome.',
      ),
      BuiChartMathBlock(
        name: 'From bits to letters',
        formula: 'h_{b j} = p_{b j}\\,R_j, \\qquad \\sum_{b} h_{b j} = R_j',
        note:
            'Each letter\'s height in a stack is its share of the column times the column\'s information. The stack always sums to \$R_j\$, and the tallest letters sit on top, with the smallest at the baseline (they are sorted by height, ascending, from the bottom up). The vertical axis runs from \$0\$ to \$\\log_2 s\$, with a tick at each whole bit.\n\nLetters are drawn as real glyph shapes for A, C, G, T and U, scaled to fill their box: a letter as wide as its column and as tall as its height. Letters under half a pixel tall are skipped. With `units` set to probability instead of bits, heights are just \$p_{bj}\$ and the axis runs from \$0\$ to \$1\$, which shows frequency instead of information.',
      ),
    ],
    story: BuiChartStory(
      who: 'The consensus that was only 60 percent sure',
      year: '',
      body:
          'Ayesha was a second-year PhD student in a lab that studied how a soil bacterium turned on its antibiotic genes. She had 84 short DNA sequences that a certain regulatory protein bound, pulled from the genome after a long and expensive experiment. Her advisor wanted a figure, and the figure had to explain, in half a column, what the protein looked for.\n\nThe honest version of that figure is a consensus, and she wrote it down: TGTGA, a gap, then TCACA. The advisor looked at it and asked how sure she was about each letter. She said "fairly", which is the kind of answer that gets a student a longer meeting.\n\nShe needed to show the confidence at each of the 20 positions, along with the alternatives that really occurred, in one panel and without a table of counts. Anything less and a reviewer would ask for the table anyway.\n\nShe put the sequences into `<SequenceLogo>` from bui-charts, set `start` to -10 so the numbers would match the transcription start, and left the alphabet on auto. The stacks came up like a skyline: a tall run of five letters at the left, a flat marshland in the middle, and five tall letters on the right, nearly a mirror of the first five.\n\nShe had expected the left side to be strong. What she had not expected was that position 4, which she had written as a confident G in the consensus, was a stack of G on top and a thick slab of A beneath, almost 40% of the sequences. Her consensus had been a plausible lie. The logo was the first thing that made the protein look like a real, slightly sloppy protein.\n\nThe figure went into the paper as the first panel. A reviewer said it was "unusually informative", which Ayesha has framed. Her advisor stopped asking how sure she was and started asking what the A did.\n\nTwo years later, someone mutated it, and the answer was in the logo all along.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'heatmap',
        why:
            'When you want to show the counts or frequencies behind each position as a grid.',
      ),
      BuiChartRelatedRef(
        slug: 'histogram',
        why:
            'When you only need the distribution of one value, not one stack per position.',
      ),
      BuiChartRelatedRef(
        slug: 'circos',
        why:
            'When the sequences are whole genomes and the story is about links between positions.',
      ),
    ],
  ),
};
