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
import 'science_earth_docs.dart';
import 'science_earth_examples_earth.dart';
import 'science_earth_examples_science.dart';

const String _kScienceBlurb =
    'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.';
const String _kEarthBlurb =
    'Three-part mixtures, water chemistry, atmospheric soundings, maps.';

List<BuiChartSpec>? _cachedScienceEarthSpecs;

/// Returns all 14 [BuiChartSpec] entries (`144` runnable examples) owned by
/// Slice 7 (`science_earth`).
List<BuiChartSpec> buildScienceEarthCharts() {
  return _cachedScienceEarthSpecs ??=
      List<BuiChartSpec>.unmodifiable(<BuiChartSpec>[
        BuiChartSpec(
          order: 61,
          slug: 'efficient-frontier',
          name: 'Efficient Frontier',
          tag: 'EfficientFrontier',
          dartClassName: 'BuiEfficientFrontier',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.science,
          blurb: _kScienceBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/science.rs',
          examples: ScienceExamples.efficientFrontier(),
          doc: ScienceEarthDocs.efficientFrontier,
        ),
        BuiChartSpec(
          order: 62,
          slug: 'phase-portrait',
          name: 'Phase Portrait',
          tag: 'PhasePortrait',
          dartClassName: 'BuiPhasePortrait',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.science,
          blurb: _kScienceBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/science.rs',
          examples: ScienceExamples.phasePortrait(),
          doc: ScienceEarthDocs.phasePortrait,
        ),
        BuiChartSpec(
          order: 63,
          slug: 'poincare-map',
          name: 'Poincaré Map',
          tag: 'PoincareMap',
          dartClassName: 'BuiPoincareMap',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.science,
          blurb: _kScienceBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/science.rs',
          examples: ScienceExamples.poincareMap(),
          doc: ScienceEarthDocs.poincareMap,
        ),
        BuiChartSpec(
          order: 64,
          slug: 'bifurcation',
          name: 'Bifurcation',
          tag: 'Bifurcation',
          dartClassName: 'BuiBifurcation',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.science,
          blurb: _kScienceBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/science.rs',
          examples: ScienceExamples.bifurcation(),
          doc: ScienceEarthDocs.bifurcation,
        ),
        BuiChartSpec(
          order: 68,
          slug: 'root-locus',
          name: 'Root Locus',
          tag: 'RootLocus',
          dartClassName: 'BuiRootLocus',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.science,
          blurb: _kScienceBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/science.rs',
          examples: ScienceExamples.rootLocus(),
          doc: ScienceEarthDocs.rootLocus,
        ),
        BuiChartSpec(
          order: 70,
          slug: 'quiver',
          name: 'Quiver',
          tag: 'Quiver',
          dartClassName: 'BuiQuiver',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.science,
          blurb: _kScienceBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/vector.rs',
          examples: ScienceExamples.quiver(),
          doc: ScienceEarthDocs.quiver,
        ),
        BuiChartSpec(
          order: 71,
          slug: 'hodograph',
          name: 'Hodograph',
          tag: 'Hodograph',
          dartClassName: 'BuiHodograph',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.science,
          blurb: _kScienceBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/vector.rs',
          examples: ScienceExamples.hodograph(),
          doc: ScienceEarthDocs.hodograph,
        ),
        BuiChartSpec(
          order: 72,
          slug: 'smith-chart',
          name: 'Smith Chart',
          tag: 'SmithChart',
          dartClassName: 'BuiSmithChart',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.science,
          blurb: _kScienceBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/vector.rs',
          examples: ScienceExamples.smithChart(),
          doc: ScienceEarthDocs.smithChart,
        ),
        BuiChartSpec(
          order: 75,
          slug: 'ternary',
          name: 'Ternary',
          tag: 'Ternary',
          dartClassName: 'BuiTernary',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.earth,
          blurb: _kEarthBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/ternary.rs',
          examples: EarthExamples.ternary(),
          doc: ScienceEarthDocs.ternary,
        ),
        BuiChartSpec(
          order: 76,
          slug: 'ternary-contour',
          name: 'Ternary Contour',
          tag: 'TernaryContour',
          dartClassName: 'BuiTernaryContour',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.earth,
          blurb: _kEarthBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/ternary.rs',
          examples: EarthExamples.ternaryContour(),
          doc: ScienceEarthDocs.ternaryContour,
        ),
        BuiChartSpec(
          order: 77,
          slug: 'piper',
          name: 'Piper',
          tag: 'Piper',
          dartClassName: 'BuiPiper',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.earth,
          blurb: _kEarthBlurb,
          galleryLayout: BuiChartGalleryLayout.grid1,
          upstreamSource: 'addons/bui-charts/src/derived/ternary.rs',
          examples: EarthExamples.piper(),
          doc: ScienceEarthDocs.piper,
        ),
        BuiChartSpec(
          order: 78,
          slug: 'stuve',
          name: 'Stüve',
          tag: 'Stuve',
          dartClassName: 'BuiStuve',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.earth,
          blurb: _kEarthBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/thermo.rs',
          examples: EarthExamples.stuve(),
          doc: ScienceEarthDocs.stuve,
        ),
        BuiChartSpec(
          order: 79,
          slug: 'tephigram',
          name: 'Tephigram',
          tag: 'Tephigram',
          dartClassName: 'BuiTephigram',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.earth,
          blurb: _kEarthBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/thermo.rs',
          examples: EarthExamples.tephigram(),
          doc: ScienceEarthDocs.tephigram,
        ),
        BuiChartSpec(
          order: 80,
          slug: 'choropleth',
          name: 'Choropleth',
          tag: 'Choropleth',
          dartClassName: 'BuiChoropleth',
          group: BuiChartGroup.derived,
          family: BuiChartFamily.earth,
          blurb: _kEarthBlurb,
          upstreamSource: 'addons/bui-charts/src/derived/geo.rs',
          examples: EarthExamples.choropleth(),
          doc: ScienceEarthDocs.choropleth,
        ),
      ]);
}
