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

import 'package:flutter/widgets.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

/// Top-level route/view modes in the BUI Charts Showcase App.
enum BuiShowcaseViewMode {
  /// `/charts` — Hero + 3-tab Picker (`Pick a chart`, `By field`, `All 80`).
  picker,

  /// `/charts/all` — Filterable live thumbnail grid of all 80 charts.
  allGrid,

  /// `/charts/<slug>` — Live stage, code drawer, runnable examples & docs.
  chartDetail,

  /// `/dashboards` — 4 multi-panel Blender workspace dashboards.
  dashboards,
}

/// Interactive tabs on the `/charts` Landing Picker view.
enum BuiPickerTab {
  pickAChart('Pick a chart'),
  byField('By field'),
  all80('All 80');

  const BuiPickerTab(this.label);

  final String label;
}

/// Group filter pills on `/charts/all`.
enum BuiGroupFilter {
  everything('Everything'),
  base('Base'),
  derived('Derived');

  const BuiGroupFilter(this.label);

  final String label;
}

/// Unified catalog item combining canonical 80-chart metadata
/// ([BuiCanonicalChartMeta]) with the live registered [BuiChartSpec] from
/// [BuiChartRegistry] (or deterministic `core` fallback previews when running
/// in isolation prior to slice integration).
@immutable
class ShowcaseChartItem {
  ShowcaseChartItem({required this.meta, required this.liveSpec})
    : resolvedExamples = _resolveExamples(meta, liveSpec),
      resolvedDoc = _resolveDoc(meta, liveSpec);

  final BuiCanonicalChartMeta meta;
  final BuiChartSpec? liveSpec;
  final List<BuiChartExample> resolvedExamples;
  final BuiChartDocSpec resolvedDoc;

  int get order => liveSpec?.order ?? meta.order;
  String get slug => liveSpec?.slug ?? meta.slug;
  String get name => liveSpec?.name ?? meta.name;
  String get tag => liveSpec?.tag ?? meta.tag;
  String get dartClassName => liveSpec?.dartClassName ?? meta.dartClassName;
  BuiChartGroup get group => liveSpec?.group ?? meta.group;
  BuiChartFamily get family => liveSpec?.family ?? meta.family;
  String get blurb => liveSpec?.blurb ?? meta.blurb;
  BuiChartGalleryLayout get galleryLayout =>
      liveSpec?.galleryLayout ?? BuiChartGalleryLayout.grid2;
  String get upstreamSource =>
      liveSpec?.upstreamSource ?? 'addons/bui-charts/src/${meta.slug}.rs';
  int get exampleCount => resolvedExamples.length;
  bool get isLiveRegistered =>
      liveSpec != null && liveSpec!.examples.isNotEmpty;

  /// Builds the primary hero chart (`examples[0]`) seeded by [seed].
  Widget buildHero(BuildContext context, {int seed = 0}) {
    if (liveSpec != null && liveSpec!.examples.isNotEmpty) {
      return liveSpec!.buildHero(context, seed: seed);
    }
    return resolvedExamples.first.builder(context, seed: seed);
  }

  /// Checks whether this chart or any of its runnable examples matches [needle].
  bool matchesQuery(String needle) {
    if (needle.isEmpty) return true;
    final q = needle.toLowerCase();
    if (name.toLowerCase().contains(q) ||
        slug.toLowerCase().contains(q) ||
        tag.toLowerCase().contains(q) ||
        dartClassName.toLowerCase().contains(q) ||
        family.title.toLowerCase().contains(q) ||
        group.label.toLowerCase().contains(q) ||
        blurb.toLowerCase().contains(q) ||
        resolvedDoc.tagline.toLowerCase().contains(q)) {
      return true;
    }
    for (final ex in resolvedExamples) {
      if (ex.title.toLowerCase().contains(q) ||
          ex.id.toLowerCase().contains(q) ||
          ex.description.toLowerCase().contains(q)) {
        return true;
      }
    }
    return false;
  }

  /// Returns all runnable examples matching [needle].
  List<BuiChartExample> matchingExamples(String needle) {
    final q = needle.trim().toLowerCase();
    if (q.isEmpty) return resolvedExamples;
    return <BuiChartExample>[
      for (final ex in resolvedExamples)
        if (ex.title.toLowerCase().contains(q) ||
            ex.id.toLowerCase().contains(q) ||
            ex.description.toLowerCase().contains(q))
          ex,
    ];
  }

  static List<BuiChartExample> _resolveExamples(
    BuiCanonicalChartMeta meta,
    BuiChartSpec? liveSpec,
  ) {
    if (liveSpec != null && liveSpec.examples.isNotEmpty) {
      return liveSpec.examples;
    }
    const variantLabels = <String>[
      'Default configuration',
      'Styled palette & thresholds',
      'Custom axes & formatting',
      'Compact layout',
      'Legend on the right',
      'Dense synthetic sample',
      'Sparse domain sample',
      'Highlighted extremes',
      'Without tooltip chrome',
      'Live telemetry stream',
      'Extended window',
      'Comparison overlay',
      'Logarithmic / scaled range',
      'Annotated milestones',
      'Multi-group breakdown',
      'High-contrast ramp',
      'Custom gradient stops',
      'Edge-case resilience',
    ];

    return List<BuiChartExample>.unmodifiable(
      List<BuiChartExample>.generate(meta.expectedExampleCount, (int idx) {
        final label = variantLabels[idx % variantLabels.length];
        final exId = 'example_${(idx + 1).toString().padLeft(2, '0')}';
        return BuiChartExample(
          index: idx,
          id: exId,
          title: idx == 0 ? '${meta.name} overview' : label,
          description:
              'Runnable ${meta.name} (<${meta.tag}>) demonstration #${idx + 1} with deterministic BuiSeededRng data.',
          codeSnippet:
              '''
final rng = BuiSeededRng(seed);
final series = List.generate(24, (i) => (
  x: i.toDouble(),
  y: rng.nextRange(12.0, 94.0),
));

return ${meta.dartClassName}(
  data: series,
  // Variant ${(idx + 1).toString().padLeft(2, '0')}: $label
);''',
          builder: (BuildContext context, {int seed = 0}) =>
              BuiCanonicalFallbackChart(
                slug: meta.slug,
                meta: meta,
                variantIndex: idx,
                seed: seed,
              ),
        );
      }),
    );
  }

  static BuiChartDocSpec _resolveDoc(
    BuiCanonicalChartMeta meta,
    BuiChartSpec? liveSpec,
  ) {
    final doc = liveSpec?.doc;
    if (doc != null &&
        (doc.summary.isNotEmpty ||
            doc.tagline.isNotEmpty ||
            doc.useWhen.isNotEmpty ||
            doc.math.isNotEmpty)) {
      return doc;
    }

    final useWhen = <String>[];
    for (final intent in kBuiChartIntents) {
      for (final pick in intent.picks) {
        if (pick.slug == meta.slug) {
          useWhen.add('${intent.question}: ${pick.when}');
        }
      }
    }
    if (useWhen.isEmpty) {
      useWhen.add(
        'Use <${meta.tag}> (${meta.dartClassName}) when communicating ${meta.blurb.toLowerCase()}',
      );
    }

    final domainNames = <String>[
      for (final d in kBuiChartDomains)
        if (d.chartSlugs.contains(meta.slug)) d.title,
    ];

    final related = <BuiChartRelatedRef>[];
    for (final other in kBuiCanonicalChartIndex) {
      if (other.slug != meta.slug && other.family == meta.family) {
        related.add(
          BuiChartRelatedRef(
            slug: other.slug,
            why:
                'Sibling ${other.family.title.toLowerCase()} component (<${other.tag}>).',
          ),
        );
        if (related.length >= 4) break;
      }
    }

    return BuiChartDocSpec(
      tagline: meta.blurb,
      summary:
          '${meta.name} (<${meta.tag}> / ${meta.dartClassName}) belongs to the '
          '${meta.family.title} family (${meta.group.label} tier) and automatically '
          'adapts to Blender Dark and Light themes, tabular typography, interactive '
          'tooltips, and screen-reader semantics.',
      anatomy: domainNames.isEmpty
          ? 'Maps domain observations onto crisp GPU-friendly vector geometry with cached layout passes and hover focus dimming.'
          : 'Commonly used across ${domainNames.join(', ')}. Cached layout geometry separates data scale projection from hover overlay painting.',
      useWhen: useWhen,
      avoidWhen: const <String>[
        'Avoid when a simpler bar or trend line communicates the exact comparison with less cognitive load.',
        'Avoid mixing unrelated units on shared scales without explicit axis labels and unit formatters.',
      ],
      reading: <String>[
        'Scan overall shape, clustering, or dominant segments first before inspecting individual data marks.',
        'Hover any mark or series to inspect exact tabular values and dim competing series.',
        'Click legend entries to isolate a series (Ctrl/Cmd-click to toggle individual series) and double-click zoomed plots to reset.',
      ],
      tips: <String>[
        'Pass deterministic BuiSeededRng seeds in tests and demos so synthetic streams reproduce identically.',
        'Switch between Blender Dark and Blender Light to verify perceptual contrast across palettes.',
      ],
      math: const <BuiChartMathBlock>[
        BuiChartMathBlock(
          name: 'Normalized domain-to-viewport projection',
          formula: 'p_x = L + ((x - x_min) / (x_max - x_min)) * W',
          note:
              'Maps domain extents onto nice human-readable tick intervals while excluding hidden legend series.',
        ),
      ],
      story: BuiChartStory(
        who: 'BUI Charts (${meta.family.title})',
        year: 'Blender 5.x UI',
        body:
            '${meta.name} brings ${meta.family.title.toLowerCase()} directly into native Blender-styled desktop and web workspaces without external webviews or C FFI dependencies.',
      ),
      related: related,
    );
  }
}

/// Complete resolved catalog of all 80 charts, 867 examples, and 4 dashboards.
class ShowcaseCatalog {
  ShowcaseCatalog({
    List<BuiChartSpec>? customCharts,
    List<BuiDashboardSpec>? customDashboards,
  }) : dashboards = List<BuiDashboardSpec>.unmodifiable(
         customDashboards ?? BuiChartRegistry.dashboards,
       ) {
    final liveMap = <String, BuiChartSpec>{
      for (final spec in (customCharts ?? BuiChartRegistry.allCharts))
        spec.slug: spec,
    };
    final built =
        <ShowcaseChartItem>[
          for (final meta in kBuiCanonicalChartIndex)
            ShowcaseChartItem(meta: meta, liveSpec: liveMap[meta.slug]),
        ]..sort(
          (ShowcaseChartItem a, ShowcaseChartItem b) =>
              a.order.compareTo(b.order),
        );

    items = List<ShowcaseChartItem>.unmodifiable(built);
    _bySlug = <String, ShowcaseChartItem>{
      for (final item in items) item.slug: item,
    };
  }

  late final List<ShowcaseChartItem> items;
  late final Map<String, ShowcaseChartItem> _bySlug;
  final List<BuiDashboardSpec> dashboards;

  ShowcaseChartItem? bySlug(String slug) => _bySlug[slug];

  List<ShowcaseChartItem> get baseCharts => <ShowcaseChartItem>[
    for (final item in items)
      if (item.group == BuiChartGroup.base) item,
  ];

  List<ShowcaseChartItem> get derivedCharts => <ShowcaseChartItem>[
    for (final item in items)
      if (item.group == BuiChartGroup.derived) item,
  ];

  int get totalExamples {
    var total = 0;
    for (final item in items) {
      total += item.exampleCount;
    }
    return total;
  }

  int get liveRegisteredCount {
    var count = 0;
    for (final item in items) {
      if (item.isLiveRegistered) count++;
    }
    return count;
  }

  /// Returns `(previous, next)` wrap-around neighbors for [slug].
  (ShowcaseChartItem, ShowcaseChartItem) neighbours(String slug) {
    final idx = items.indexWhere((ShowcaseChartItem c) => c.slug == slug);
    final safeIdx = idx < 0 ? 0 : idx;
    final prev = items[(safeIdx - 1 + items.length) % items.length];
    final next = items[(safeIdx + 1) % items.length];
    return (prev, next);
  }
}
