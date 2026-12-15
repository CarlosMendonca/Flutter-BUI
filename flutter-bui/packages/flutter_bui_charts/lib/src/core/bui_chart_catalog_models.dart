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

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Canonical BUI Charts tier (`7 Base` + `73 Derived` = `80` charts).
enum BuiChartGroup {
  base('base', 'Base'),
  derived('derived', 'Derived');

  const BuiChartGroup(this.id, this.label);

  final String id;
  final String label;
}

/// All 11 canonical chart families from `https://bui.preetham.top/charts`.
enum BuiChartFamily {
  core(
    'core',
    'Core charts',
    'Scatter, trends, candlesticks, heatmaps, timelines, flame graphs, gauges, traces and node graphs.',
  ),
  finance('finance', 'Finance charts', 'Price trends without the noise.'),
  quality(
    'quality',
    'Quality charts',
    'Causes, process stability, method agreement.',
  ),
  category(
    'category',
    'Category charts',
    'One bar, dot or line per named item.',
  ),
  distribution(
    'distribution',
    'Distribution charts',
    'Every value, distribution shapes, dense series.',
  ),
  matrix(
    'matrix',
    'Matrix charts',
    'Frequencies over time, weight matrices, shares of a whole.',
  ),
  diagram(
    'diagram',
    'Diagram charts',
    'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.',
  ),
  flow(
    'flow',
    'Flow, tree and profile charts',
    'Plans, flows, funnels, trees, clusters and multi-measure profiles.',
  ),
  hybrid(
    'hybrid',
    'Hybrid charts',
    'Flows between two sets with exact values, and grouped networks sized by value.',
  ),
  science(
    'science',
    'Science charts',
    'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
  ),
  earth(
    'earth',
    'Earth and lab science charts',
    'Three-part mixtures, water chemistry, atmospheric soundings, maps.',
  );

  const BuiChartFamily(this.id, this.title, this.blurb);

  final String id;
  final String title;
  final String blurb;
}

/// Gallery layout mode (`Layout` in `addons/bui-charts/examples/gallery/registry.rs`).
enum BuiChartGalleryLayout { grid1, grid2, page }

/// Mathematical formula block in a chart's documentation page (`MathBlock`).
@immutable
class BuiChartMathBlock {
  const BuiChartMathBlock({
    required this.name,
    required this.formula,
    required this.note,
  });

  final String name;
  final String formula;
  final String note;
}

/// Historical origin story in a chart's documentation page (`Story`).
@immutable
class BuiChartStory {
  const BuiChartStory({
    required this.who,
    required this.year,
    required this.body,
  });

  final String who;
  final String year;
  final String body;
}

/// Related chart cross-reference (`Related` in `types.ts`).
@immutable
class BuiChartRelatedRef {
  const BuiChartRelatedRef({required this.slug, required this.why});

  final String slug;
  final String why;
}

/// Editorial documentation metadata for a chart page (`ChartDoc` in `types.ts`).
@immutable
class BuiChartDocSpec {
  const BuiChartDocSpec({
    this.tagline = '',
    this.summary = '',
    this.anatomy = '',
    this.useWhen = const <String>[],
    this.avoidWhen = const <String>[],
    this.reading = const <String>[],
    this.tips = const <String>[],
    this.math = const <BuiChartMathBlock>[],
    this.story,
    this.related = const <BuiChartRelatedRef>[],
  });

  final String tagline;
  final String summary;
  final String anatomy;
  final List<String> useWhen;
  final List<String> avoidWhen;
  final List<String> reading;
  final List<String> tips;
  final List<BuiChartMathBlock> math;
  final BuiChartStory? story;
  final List<BuiChartRelatedRef> related;
}

/// Single runnable, interactive chart example (`867` total across the 80 charts).
///
/// Passing a different `seed` to [builder] deterministically regenerates
/// synthetic data for the showcase app's `"Shuffle data"` toolbar control.
@immutable
class BuiChartExample {
  const BuiChartExample({
    required this.index,
    required this.id,
    required this.title,
    this.description = '',
    this.codeSnippet = '',
    this.defaultHeight = 280.0,
    required this.builder,
  });

  final int index;
  final String id;
  final String title;
  final String description;
  final String codeSnippet;
  final double defaultHeight;
  final Widget Function(BuildContext context, {int seed}) builder;
}

/// Complete chart specification registered by a Stage-2 family slice.
@immutable
class BuiChartSpec {
  const BuiChartSpec({
    required this.order,
    required this.slug,
    required this.name,
    required this.tag,
    required this.dartClassName,
    required this.group,
    required this.family,
    required this.blurb,
    this.galleryLayout = BuiChartGalleryLayout.grid2,
    required this.upstreamSource,
    required this.examples,
    this.doc,
  });

  /// Canonical 1-based index (`1..80`) matching `registry.json` & `registry.rs`.
  final int order;

  /// URL slug (e.g. `'xy-chart'`, `'time-series'`, `'choropleth'`).
  final String slug;

  /// Human-readable display name (e.g. `'XY Chart'`, `'Point & Figure'`).
  final String name;

  /// Upstream RSX tag name (e.g. `'XYChart'`, `'Histogram'`).
  final String tag;

  /// Exported Flutter widget class name (e.g. `'BuiXyChart'`, `'BuiHistogramChart'`).
  final String dartClassName;

  final BuiChartGroup group;
  final BuiChartFamily family;
  final String blurb;
  final BuiChartGalleryLayout galleryLayout;
  final String upstreamSource;
  final List<BuiChartExample> examples;
  final BuiChartDocSpec? doc;

  /// Renders example `0` (used as the live hero stage & `/charts/all` card preview).
  Widget buildHero(BuildContext context, {int seed = 0}) {
    if (examples.isEmpty) {
      return const SizedBox.shrink();
    }
    return examples.first.builder(context, seed: seed);
  }
}

/// Multi-panel workspace dashboard specification (`dashboards.rs` in gallery).
@immutable
class BuiDashboardSpec {
  const BuiDashboardSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.builder,
  });

  final String id;
  final String title;
  final String subtitle;
  final Widget Function(BuildContext context, {int seed}) builder;
}

/// Static canonical index entry for all 80 charts (`867` total examples),
/// allowing completeness verification and navigation metadata before/after
/// Stage-2 slice merges.
@immutable
class BuiCanonicalChartMeta {
  const BuiCanonicalChartMeta({
    required this.order,
    required this.slug,
    required this.name,
    required this.tag,
    required this.dartClassName,
    required this.group,
    required this.family,
    required this.blurb,
    required this.expectedExampleCount,
    required this.sliceOwner,
  });

  final int order;
  final String slug;
  final String name;
  final String tag;
  final String dartClassName;
  final BuiChartGroup group;
  final BuiChartFamily family;
  final String blurb;
  final int expectedExampleCount;
  final String sliceOwner;
}

/// Domain grouping from `website/src/data/charts/domains.ts` (`By field` tab).
@immutable
class BuiChartDomainSpec {
  const BuiChartDomainSpec({
    required this.id,
    required this.title,
    required this.blurb,
    required this.chartSlugs,
  });

  final String id;
  final String title;
  final String blurb;
  final List<String> chartSlugs;
}

/// Single recommendation pick inside a [BuiChartIntentSpec].
@immutable
class BuiChartIntentPick {
  const BuiChartIntentPick({required this.slug, required this.when});

  final String slug;
  final String when;
}

/// Question-driven chart picker group from `website/src/data/charts/intents.ts`
/// (`Pick a chart` tab).
@immutable
class BuiChartIntentSpec {
  const BuiChartIntentSpec({
    required this.id,
    required this.question,
    required this.blurb,
    required this.picks,
  });

  final String id;
  final String question;
  final String blurb;
  final List<BuiChartIntentPick> picks;
}

/// Deterministic `SplitMix64`-style PRNG (safe across Dart VM & Web JS) for
/// reproducible example datasets and `"Shuffle data"` reseeding.
class BuiSeededRng {
  BuiSeededRng([int seed = 0])
    : _s0 = ((seed ^ 0x5DEECE66D) & _mask32) | 1,
      _s1 = (((seed * 0x9E3779B9) ^ 0xB5297A4D) & _mask32) | 1;

  static const int _mask32 = 0xFFFFFFFF;

  int _s0;
  int _s1;
  double? _spareNormal;

  /// Returns the next deterministic 32-bit unsigned integer.
  int nextUint32() {
    var x = _s0;
    final y = _s1;
    _s0 = y;
    x = (x ^ ((x << 23) & _mask32)) & _mask32;
    _s1 = (x ^ y ^ (x >> 17) ^ (y >> 26)) & _mask32;
    return (_s1 + y) & _mask32;
  }

  /// Uniform `double` in `[0.0, 1.0)`.
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Uniform `double` in `[min, max)`.
  double nextRange(double min, double max) => min + (max - min) * nextDouble();

  /// Uniform `int` in `[0, max)`.
  int nextInt(int max) {
    if (max <= 1) return 0;
    return (nextDouble() * max).floor().clamp(0, max - 1);
  }

  /// Bernoulli trial returning `true` with [probability].
  bool nextBool([double probability = 0.5]) => nextDouble() < probability;

  /// Box-Muller Gaussian sample with [mean] and [stdDev].
  double nextNormal({double mean = 0.0, double stdDev = 1.0}) {
    if (_spareNormal != null) {
      final z = _spareNormal!;
      _spareNormal = null;
      return mean + z * stdDev;
    }
    double u;
    double v;
    double s;
    do {
      u = nextDouble() * 2.0 - 1.0;
      v = nextDouble() * 2.0 - 1.0;
      s = u * u + v * v;
    } while (s >= 1.0 || s <= 1e-12);
    final mul = math.sqrt(-2.0 * math.log(s) / s);
    _spareNormal = v * mul;
    return mean + (u * mul) * stdDev;
  }

  /// Picks a deterministic element from [items].
  T pick<T>(List<T> items) => items[nextInt(items.length)];

  /// Returns a deterministically shuffled copy of [items].
  List<T> shuffled<T>(List<T> items) {
    final copy = List<T>.of(items);
    for (var i = copy.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = copy[i];
      copy[i] = copy[j];
      copy[j] = tmp;
    }
    return copy;
  }
}
