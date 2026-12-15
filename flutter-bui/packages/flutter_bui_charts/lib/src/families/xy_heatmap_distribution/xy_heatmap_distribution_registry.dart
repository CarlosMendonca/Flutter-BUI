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
import 'xy_heatmap_distribution_docs.dart';
import 'xy_heatmap_distribution_examples_a.dart';
import 'xy_heatmap_distribution_examples_b.dart';

/// Returns all 12 [BuiChartSpec] entries (`132` runnable examples) owned by
/// Slice 2 (`xy_heatmap_distribution`).
List<BuiChartSpec> buildXyHeatmapDistributionCharts() {
  return <BuiChartSpec>[
    BuiChartSpec(
      order: 1,
      slug: 'xy-chart',
      name: 'XY Chart',
      tag: 'XYChart',
      dartClassName: 'BuiXyChart',
      group: BuiChartGroup.base,
      family: BuiChartFamily.core,
      blurb: 'numeric x against numeric y: scatter plots, bubbles, paths',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/xy_chart/mod.rs',
      doc: kDocXyChart,
      examples: buildXyChartExamples(),
    ),
    BuiChartSpec(
      order: 4,
      slug: 'heatmap',
      name: 'Heatmap',
      tag: 'Heatmap',
      dartClassName: 'BuiHeatmap',
      group: BuiChartGroup.base,
      family: BuiChartFamily.core,
      blurb:
          'how values are spread over time and value: latency, sizes, day × hour grids',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/heatmap/mod.rs',
      doc: kDocHeatmap,
      examples: buildHeatmapExamples(),
    ),
    BuiChartSpec(
      order: 34,
      slug: 'barcode',
      name: 'Barcode',
      tag: 'Barcode',
      dartClassName: 'BuiBarcode',
      group: BuiChartGroup.derived,
      family: BuiChartFamily.distribution,
      blurb: 'Every value, distribution shapes, dense series.',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/derived/distribution.rs',
      doc: kDocBarcode,
      examples: buildBarcodeExamples(),
    ),
    BuiChartSpec(
      order: 35,
      slug: 'beeswarm',
      name: 'Beeswarm',
      tag: 'Beeswarm',
      dartClassName: 'BuiBeeswarm',
      group: BuiChartGroup.derived,
      family: BuiChartFamily.distribution,
      blurb: 'Every value, distribution shapes, dense series.',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/derived/distribution.rs',
      doc: kDocBeeswarm,
      examples: buildBeeswarmExamples(),
    ),
    BuiChartSpec(
      order: 36,
      slug: 'ridgeline',
      name: 'Ridgeline',
      tag: 'Ridgeline',
      dartClassName: 'BuiRidgeline',
      group: BuiChartGroup.derived,
      family: BuiChartFamily.distribution,
      blurb: 'Every value, distribution shapes, dense series.',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/derived/distribution.rs',
      doc: kDocRidgeline,
      examples: buildRidgelineExamples(),
    ),
    BuiChartSpec(
      order: 37,
      slug: 'horizon',
      name: 'Horizon',
      tag: 'Horizon',
      dartClassName: 'BuiHorizon',
      group: BuiChartGroup.derived,
      family: BuiChartFamily.distribution,
      blurb: 'Every value, distribution shapes, dense series.',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/derived/distribution.rs',
      doc: kDocHorizon,
      examples: buildHorizonExamples(),
    ),
    BuiChartSpec(
      order: 38,
      slug: 'spectrogram',
      name: 'Spectrogram',
      tag: 'Spectrogram',
      dartClassName: 'BuiSpectrogram',
      group: BuiChartGroup.derived,
      family: BuiChartFamily.matrix,
      blurb: 'Frequencies over time, weight matrices, shares of a whole.',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/derived/matrix.rs',
      doc: kDocSpectrogram,
      examples: buildSpectrogramExamples(),
    ),
    BuiChartSpec(
      order: 39,
      slug: 'attention-map',
      name: 'Attention Map',
      tag: 'AttentionMap',
      dartClassName: 'BuiAttentionMap',
      group: BuiChartGroup.derived,
      family: BuiChartFamily.matrix,
      blurb: 'Frequencies over time, weight matrices, shares of a whole.',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/derived/matrix.rs',
      doc: kDocAttentionMap,
      examples: buildAttentionMapExamples(),
    ),
    BuiChartSpec(
      order: 40,
      slug: 'waffle',
      name: 'Waffle',
      tag: 'Waffle',
      dartClassName: 'BuiWaffle',
      group: BuiChartGroup.derived,
      family: BuiChartFamily.matrix,
      blurb: 'Frequencies over time, weight matrices, shares of a whole.',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/derived/matrix.rs',
      doc: kDocWaffle,
      examples: buildWaffleExamples(),
    ),
    BuiChartSpec(
      order: 65,
      slug: 'h-r-diagram',
      name: 'H-R Diagram',
      tag: 'HrDiagram',
      dartClassName: 'BuiHrDiagram',
      group: BuiChartGroup.derived,
      family: BuiChartFamily.science,
      blurb:
          'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/derived/science.rs',
      doc: kDocHRDiagram,
      examples: buildHrDiagramExamples(),
    ),
    BuiChartSpec(
      order: 66,
      slug: 'ramachandran',
      name: 'Ramachandran',
      tag: 'Ramachandran',
      dartClassName: 'BuiRamachandran',
      group: BuiChartGroup.derived,
      family: BuiChartFamily.science,
      blurb:
          'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
      galleryLayout: BuiChartGalleryLayout.grid2,
      upstreamSource: 'addons/bui-charts/src/derived/science.rs',
      doc: kDocRamachandran,
      examples: buildRamachandranExamples(),
    ),
    BuiChartSpec(
      order: 67,
      slug: 'harker',
      name: 'Harker',
      tag: 'Harker',
      dartClassName: 'BuiHarker',
      group: BuiChartGroup.derived,
      family: BuiChartFamily.science,
      blurb:
          'Electronics, finance, dynamics, astronomy, biochemistry, geology, control, antennas, fields, weather, RF, high-speed links.',
      galleryLayout: BuiChartGalleryLayout.grid1,
      upstreamSource: 'addons/bui-charts/src/derived/science.rs',
      doc: kDocHarker,
      examples: buildHarkerExamples(),
    ),
  ];
}
