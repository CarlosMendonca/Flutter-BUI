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
import 'category_comparison_docs.dart';
import 'category_comparison_examples_a.dart';
import 'category_comparison_examples_b.dart';

const String _kDiagramBlurb =
    'Market maps, status grids, hierarchies, flows, links, root causes, set overlaps, genomes, alignments, text.';
const String _kCategoryBlurb = 'One bar, dot or line per named item.';

/// Returns all 12 [BuiChartSpec] entries (120 runnable examples) owned by
/// Slice 5 (`category_comparison`).
List<BuiChartSpec> buildCategoryComparisonCharts() => <BuiChartSpec>[
  BuiChartSpec(
    order: 13,
    slug: 'honeycomb',
    name: 'HoneyComb',
    tag: 'HoneyComb',
    dartClassName: 'BuiHoneyComb',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/tiles.rs',
    doc: CategoryComparisonDocs.honeycomb,
    examples: CategoryExamplesPartA.honeycombExamples(),
  ),
  BuiChartSpec(
    order: 21,
    slug: 'ishikawa',
    name: 'Ishikawa',
    tag: 'Ishikawa',
    dartClassName: 'BuiIshikawa',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/diagram.rs',
    doc: CategoryComparisonDocs.ishikawa,
    examples: CategoryExamplesPartA.ishikawaExamples(),
  ),
  BuiChartSpec(
    order: 24,
    slug: 'lollipop',
    name: 'Lollipop',
    tag: 'Lollipop',
    dartClassName: 'BuiLollipop',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: _kCategoryBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/category.rs',
    doc: CategoryComparisonDocs.lollipop,
    examples: CategoryExamplesPartA.lollipopExamples(),
  ),
  BuiChartSpec(
    order: 25,
    slug: 'dumbbell',
    name: 'Dumbbell',
    tag: 'Dumbbell',
    dartClassName: 'BuiDumbbell',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: _kCategoryBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/category.rs',
    doc: CategoryComparisonDocs.dumbbell,
    examples: CategoryExamplesPartA.dumbbellExamples(),
  ),
  BuiChartSpec(
    order: 26,
    slug: 'slope',
    name: 'Slope',
    tag: 'Slope',
    dartClassName: 'BuiSlope',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: _kCategoryBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/category.rs',
    doc: CategoryComparisonDocs.slope,
    examples: CategoryExamplesPartA.slopeExamples(),
  ),
  BuiChartSpec(
    order: 27,
    slug: 'bump',
    name: 'Bump',
    tag: 'Bump',
    dartClassName: 'BuiBump',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: _kCategoryBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/category.rs',
    doc: CategoryComparisonDocs.bump,
    examples: CategoryExamplesPartA.bumpExamples(),
  ),
  BuiChartSpec(
    order: 28,
    slug: 'back-to-back',
    name: 'Back-to-Back',
    tag: 'BackToBack',
    dartClassName: 'BuiBackToBack',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: _kCategoryBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/category.rs',
    doc: CategoryComparisonDocs.backToBack,
    examples: CategoryExamplesPartB.backToBackExamples(),
  ),
  BuiChartSpec(
    order: 29,
    slug: 'waterfall',
    name: 'Waterfall',
    tag: 'Waterfall',
    dartClassName: 'BuiWaterfall',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: _kCategoryBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/category.rs',
    doc: CategoryComparisonDocs.waterfall,
    examples: CategoryExamplesPartB.waterfallExamples(),
  ),
  BuiChartSpec(
    order: 30,
    slug: 'bullet',
    name: 'Bullet',
    tag: 'Bullet',
    dartClassName: 'BuiBullet',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: _kCategoryBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/category.rs',
    doc: CategoryComparisonDocs.bullet,
    examples: CategoryExamplesPartB.bulletExamples(),
  ),
  BuiChartSpec(
    order: 31,
    slug: 'funnel',
    name: 'Funnel',
    tag: 'Funnel',
    dartClassName: 'BuiFunnel',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: _kCategoryBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/category.rs',
    doc: CategoryComparisonDocs.funnel,
    examples: CategoryExamplesPartB.funnelExamples(),
  ),
  BuiChartSpec(
    order: 32,
    slug: 'mekko',
    name: 'Mekko',
    tag: 'Mekko',
    dartClassName: 'BuiMekko',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.diagram,
    blurb: _kDiagramBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/tiles.rs',
    doc: CategoryComparisonDocs.mekko,
    examples: CategoryExamplesPartB.mekkoExamples(),
  ),
  BuiChartSpec(
    order: 33,
    slug: 'forest',
    name: 'Forest',
    tag: 'Forest',
    dartClassName: 'BuiForest',
    group: BuiChartGroup.derived,
    family: BuiChartFamily.category,
    blurb: _kCategoryBlurb,
    galleryLayout: BuiChartGalleryLayout.grid2,
    upstreamSource: 'addons/bui-charts/src/derived/category.rs',
    doc: CategoryComparisonDocs.forest,
    examples: CategoryExamplesPartB.forestExamples(),
  ),
];
