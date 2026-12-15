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

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';
import 'package:flutter_bui_charts/src/families/science_earth/science_earth_registry.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadInterFontIfAvailable() async {
  final fontFile = File('../flutter_bui/assets/fonts/InterVariable.ttf');
  if (!fontFile.existsSync()) return;
  final bytes = await fontFile.readAsBytes();
  final byteData = ByteData.sublistView(bytes);
  for (final family in const <String>[
    'packages/flutter_bui/InterVariable',
    'InterVariable',
  ]) {
    final loader = FontLoader(family)
      ..addFont(Future<ByteData>.value(byteData));
    await loader.load();
  }
}

const Map<String, List<String>> _kExpectedExampleIds = <String, List<String>>{
  'efficient-frontier': <String>[
    'four_assets',
    'sparse',
    'high_rate',
    'dense',
    'legend_right',
    'legend_hidden',
    'no_tooltip',
    'uncorrelated_pair',
    'correlated_pair',
    'hedged_pair',
    'equal_returns',
  ],
  'phase-portrait': <String>[
    'damped',
    'predator_prey',
    'undamped',
    'van_der_pol',
    'saddle',
    'stable_spiral',
    'fine_steps',
    'few_arrows',
    'legend_right',
    'with_tooltip',
  ],
  'poincare-map': <String>[
    'heart_rate',
    'chaos',
    'lagged',
    'period_two',
    'edge_of_chaos',
    'chaos_lag_two',
    'calm_heart',
    'long_lag',
    'no_tooltip',
    'named',
  ],
  'bifurcation': <String>[
    'logistic',
    'zoomed',
    'sine',
    'period_three',
    'tent',
    'quadratic',
    'ricker',
    'fine_points',
    'long_transient',
    'bold_points',
  ],
  'root-locus': <String>[
    'third_order',
    'with_zero',
    'complex_poles',
    'integrator',
    'fourth_order',
    'unstable_pole',
    'two_zeros',
    'legend_right',
    'legend_hidden',
    'no_tooltip',
    'fine_sampling',
    'low_gain',
  ],
  'quiver': <String>[
    'vortex',
    'dipole',
    'shear',
    'point_source',
    'saddle',
    'uniform',
    'wave',
    'long_arrows',
    'short_arrows',
    'labelled',
    'no_tooltip',
  ],
  'hodograph': <String>[
    'veering',
    'straight',
    'backing',
    'strong_veer',
    'weak_winds',
    'no_height',
    'reds',
    'legend_right',
    'no_tooltip',
    'knots',
  ],
  'smith-chart': <String>[
    'series_rlc',
    'antenna_match',
    'admittance',
    'both_grids',
    'mismatched_line',
    'complex_load',
    'fine_grid',
    'low_impedance',
    'matched',
    'points_only',
  ],
  'ternary': <String>[
    'soil',
    'plain',
    'coarse_grid',
    'big_points',
    'election',
    'alloys',
    'legend_right',
    'diet',
    'raw_counts',
    'compact',
  ],
  'ternary-contour': <String>[
    'peak',
    'mixing_energy',
    'mesh_lines',
    'fine',
    'no_lines',
    'strength',
    'ridge',
    'two_peaks',
    'coarse',
    'melting',
  ],
  'piper': <String>[
    'aquifers',
    'single',
    'seawater_mixing',
    'legend_right',
    'small_points',
    'magnesium_rich',
    'brines',
    'seasons',
    'few',
    'compact',
  ],
  'stuve': <String>[
    'midlatitude',
    'tropical',
    'inversion',
    'desert',
    'temperature_only',
    'lower_air',
    'bare',
    'dry_lines_only',
    'winter',
    'saturated',
  ],
  'tephigram': <String>[
    'midlatitude',
    'tropical',
    'inversion',
    'desert',
    'temperature_only',
    'lower_air',
    'bare',
    'dry_lines_only',
    'winter',
    'saturated',
  ],
  'choropleth': <String>[
    'states',
    'missing',
    'diverging',
    'hex_districts',
    'island_map',
    'world_equirectangular',
    'world_mercator',
    'no_bar',
    'fixed_range',
    'turnout',
  ],
};

Widget _buildPreviewCard({
  required BuiThemeData theme,
  required String title,
  required String subtitle,
  required Widget child,
}) {
  final metrics = BuiMetrics();
  final border = theme.text.withValues(alpha: 0.14);
  final headerBg = theme.text.withValues(alpha: 0.04);
  return DecoratedBox(
    decoration: BoxDecoration(
      color: theme.regionBg,
      border: Border.all(color: border),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: headerBg,
            border: Border(bottom: BorderSide(color: border)),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: theme.text,
                    bold: true,
                    fontSizeOverride: 11.5,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                subtitle,
                style: BuiTypography.style(
                  metrics: metrics,
                  color: theme.text.withValues(alpha: 0.62),
                  fontSizeOverride: 10.0,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(padding: const EdgeInsets.all(6), child: child),
        ),
      ],
    ),
  );
}

void main() {
  setUpAll(() async {
    await _loadInterFontIfAvailable();
  });

  group('Slice 7 Physics, Geometry & Math Kernels', () {
    test(
      'RF Smith reflection, Durand-Kerner roots, ternary, thermo & Mercator match upstream',
      () {
        // Smith chart bilinear reflection.
        final matched = BuiScienceMath.smithReflection(1.0, 0.0);
        expect(matched.$1, closeTo(0.0, 1e-12));
        expect(matched.$2, closeTo(0.0, 1e-12));
        final reactive = BuiScienceMath.smithReflection(0.0, 1.0);
        expect(
          math.sqrt(reactive.$1 * reactive.$1 + reactive.$2 * reactive.$2),
          closeTo(1.0, 1e-12),
        );

        // Durand-Kerner complex polynomial roots.
        final realQuad = List<(double, double)>.of(
          BuiScienceMath.solvePolynomialRoots(const <double>[1.0, -3.0, 2.0]),
        )..sort((a, b) => a.$1.compareTo(b.$1));
        expect(realQuad.length, 2);
        expect(realQuad[0].$1, closeTo(1.0, 1e-9));
        expect(realQuad[1].$1, closeTo(2.0, 1e-9));

        final imagQuad = BuiScienceMath.solvePolynomialRoots(const <double>[
          1.0,
          0.0,
          1.0,
        ]);
        expect(imagQuad.length, 2);
        for (final root in imagQuad) {
          expect(root.$1, closeTo(0.0, 1e-9));
          expect(root.$2.abs(), closeTo(1.0, 1e-9));
        }

        // Barycentric triangle & marching-triangles crossing.
        const tri = BuiBarycentricTriangle(origin: Offset(0, 100), side: 100);
        final apex = tri.at(0.0, 0.0, 1.0);
        expect(apex.dx, closeTo(50.0, 1e-3));
        expect(apex.dy, closeTo(100.0 - 100.0 * 0.8660254, 1e-3));
        final centroid = tri.at(1.0, 1.0, 1.0);
        expect(centroid.dx, closeTo(50.0, 1e-3));
        final cross = BuiScienceMath.ternaryIsoCrossing(
          0.5,
          const (Offset(0, 0), 0.0),
          const (Offset(10, 0), 1.0),
        );
        expect(cross, isNotNull);
        expect(cross!.dx, closeTo(5.0, 1e-6));

        // Atmospheric thermodynamics (Stuve & Tephigram).
        expect(
          BuiScienceMath.soundingTheta(0.0, 1000.0),
          closeTo(273.15, 1e-9),
        );
        expect(
          BuiScienceMath.soundingTheta(-50.0, 500.0),
          closeTo(223.15 * math.pow(2.0, 0.2857), 1e-9),
        );
        expect(
          BuiScienceMath.soundingSaturationMixingRatio(20.0, 1000.0) * 1000.0,
          closeTo(14.7, 0.3),
        );
        expect(
          BuiScienceMath.soundingDewPointForMixingRatio(
            BuiScienceMath.soundingSaturationMixingRatio(10.0, 850.0),
            850.0,
          ),
          closeTo(10.0, 1e-6),
        );
        final moistPath = BuiScienceMath.soundingMoistAdiabat(
          20.0,
          1000.0,
          500.0,
          10.0,
        );
        expect(moistPath.last.$2, closeTo(500.0, 1e-9));
        expect(moistPath.last.$1, inInclusiveRange(-15.0, -5.0));

        // Geographic projections & built-in maps.
        expect(
          BuiChoroplethProjection.mercator.apply(const (0.0, 0.0)).$2,
          closeTo(0.0, 1e-9),
        );
        expect(
          BuiChoroplethProjection.mercator.apply(const (0.0, 60.0)).$2,
          greaterThan(60.0),
        );
        expect(BuiChoroplethMaps.usStateTiles().length, 51);
        expect(BuiChoroplethMaps.usStateTiles(includeDc: false).length, 50);
        expect(BuiChoroplethMaps.hexDistricts(8, 6).length, 48);
        expect(BuiChoroplethMaps.islandProvinces().length, 18);
        expect(BuiChoroplethMaps.worldContinents().length, 7);
      },
    );
  });

  group('Slice 7 Canonical Registry & Documentation Parity', () {
    test(
      'registers all 14 charts and exact 144 runnable examples matching canonical metadata',
      () {
        BuiChartRegistry.invalidateCache();
        final specs = buildScienceEarthCharts();
        final expectedMeta = kBuiCanonicalChartIndex
            .where((BuiCanonicalChartMeta m) => m.sliceOwner == 'science_earth')
            .toList();

        expect(specs.length, 14);
        expect(expectedMeta.length, 14);

        var totalExamples = 0;
        for (var i = 0; i < specs.length; i++) {
          final spec = specs[i];
          final meta = expectedMeta[i];
          expect(spec.order, meta.order);
          expect(spec.slug, meta.slug);
          expect(spec.name, meta.name);
          expect(spec.tag, meta.tag);
          expect(spec.dartClassName, meta.dartClassName);
          expect(spec.group, meta.group);
          expect(spec.family, meta.family);
          expect(spec.blurb, meta.blurb);
          expect(spec.examples.length, meta.expectedExampleCount);

          expect(spec.doc, isNotNull);
          expect(spec.doc!.tagline, isNotEmpty);
          expect(spec.doc!.summary, isNotEmpty);
          expect(spec.doc!.math, isNotEmpty);
          expect(spec.doc!.story, isNotNull);
          expect(spec.doc!.useWhen, isNotEmpty);
          expect(spec.doc!.avoidWhen, isNotEmpty);
          expect(spec.doc!.reading, isNotEmpty);
          expect(spec.doc!.related, isNotEmpty);

          final expectedIds = _kExpectedExampleIds[spec.slug]!;
          expect(
            <String>[for (final ex in spec.examples) ex.id],
            expectedIds,
            reason: 'Example IDs mismatch for ${spec.slug}',
          );
          for (var exIdx = 0; exIdx < spec.examples.length; exIdx++) {
            final ex = spec.examples[exIdx];
            expect(ex.index, exIdx);
            expect(ex.title, isNotEmpty);
            expect(ex.description, isNotEmpty);
            expect(ex.codeSnippet, isNotEmpty);
          }
          totalExamples += spec.examples.length;

          expect(
            BuiChartRegistry.bySlug(spec.slug)?.dartClassName,
            spec.dartClassName,
          );
        }

        expect(totalExamples, 144);
      },
    );
  });

  group('Slice 7 Widget Rendering, Themes, Semantics & Interactions', () {
    testWidgets(
      'pumps all 14 charts in Blender Dark & Light themes with Semantics and hover/empty states',
      (WidgetTester tester) async {
        final specs = buildScienceEarthCharts();
        for (final theme in <BuiThemeData>[
          BuiThemeData.dark(),
          BuiThemeData.light(),
        ]) {
          for (final spec in specs) {
            await tester.pumpWidget(
              BuiApp(
                theme: theme,
                focusMode: BuiFocusMode.fullAccessible,
                animationsEnabled: false,
                home: SizedBox(
                  width: 520,
                  height: 360,
                  child: Builder(
                    builder: (BuildContext ctx) => spec.buildHero(ctx, seed: 2),
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Failed on ${spec.slug}',
            );
            expect(
              find.bySemanticsLabel(spec.name),
              findsOneWidget,
              reason: 'Missing Semantics label for ${spec.slug}',
            );
          }
        }

        // Verify empty-state handling & hover tooltip on SmithChart and Choropleth.
        await tester.pumpWidget(
          BuiApp(
            theme: BuiThemeData.dark(),
            home: Column(
              children: <Widget>[
                SizedBox(
                  height: 120,
                  child: BuiSmithChart<(double, double)>(
                    data: BuiDataset<(double, double)>.list(
                      const <(double, double)>[],
                    ),
                    resistance: ((double, double) r) => r.$1,
                    reactance: ((double, double) r) => r.$2,
                  ),
                ),
                SizedBox(
                  width: 400,
                  height: 240,
                  child: BuiChoropleth<(String, double)>(
                    data: BuiDataset<(String, double)>.list(
                      const <(String, double)>[('CA', 42.0)],
                    ),
                    regions: BuiDataset<BuiChoroplethRegion>.list(
                      BuiChoroplethMaps.usStateTiles(),
                    ),
                    name: ((String, double) r) => r.$1,
                    value: ((String, double) r) => r.$2,
                    projection: BuiChoroplethProjection.plane,
                  ),
                ),
              ],
            ),
          ),
        );
        expect(find.text('No data'), findsOneWidget);

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);
        await tester.pump();
        await mouse.moveTo(
          tester.getCenter(find.byType(BuiChoropleth<(String, double)>)),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'builds and paints all 144 runnable examples cleanly with 0 exceptions',
      (WidgetTester tester) async {
        final specs = buildScienceEarthCharts();
        var pumpedCount = 0;

        for (final spec in specs) {
          for (final ex in spec.examples) {
            for (final seed in const <int>[0, 7]) {
              await tester.pumpWidget(
                BuiApp(
                  theme: BuiThemeData.dark(),
                  animationsEnabled: false,
                  home: Center(
                    child: SizedBox(
                      width: 480,
                      height: 320,
                      child: Builder(
                        builder: (BuildContext ctx) =>
                            ex.builder(ctx, seed: seed),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pump();
              expect(
                tester.takeException(),
                isNull,
                reason:
                    'Exception in ${spec.slug} example ${ex.index}:${ex.id} (seed=$seed)',
              );
            }
            pumpedCount++;
          }
        }
        expect(pumpedCount, 144);
      },
    );

    testWidgets('renders full-frame 1280x800 Dark-theme preview sheet cleanly', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final boundaryKey = GlobalKey();
      final specsBySlug = <String, BuiChartSpec>{
        for (final s in buildScienceEarthCharts()) s.slug: s,
      };
      final dark = BuiThemeData.dark();
      final metrics = BuiMetrics();

      const featured = <(String, String)>[
        ('smith-chart', 'RF Reflection · Z₀ = 50 Ω'),
        ('phase-portrait', 'RK4 ODE · Damped Pendulum'),
        ('efficient-frontier', 'Markowitz · Sharpe Cloud'),
        ('root-locus', 'Durand–Kerner · s-Plane'),
        ('ternary-contour', 'Simplex · Marching Triangles'),
        ('piper', 'Trilinear · Hydrochemistry'),
        ('tephigram', 'T–ln θ · Sounding Profile'),
        ('choropleth', 'US Tile Grid · Spatial Scale'),
      ];

      await tester.pumpWidget(
        BuiApp(
          theme: dark,
          scale: 1.0,
          animationsEnabled: false,
          home: RepaintBoundary(
            key: boundaryKey,
            child: ColoredBox(
              color: const Color(0xFF1D1D1D),
              child: SizedBox(
                width: 1280,
                height: 800,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: dark.regionBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: dark.text.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Text(
                              'BUI Charts · Slice 7 (science_earth)',
                              style: BuiTypography.style(
                                metrics: metrics,
                                color: dark.text,
                                bold: true,
                                fontSizeOverride: 13.5,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '14 Charts · 144 Runnable Examples · Blender Dark',
                              style: BuiTypography.style(
                                metrics: metrics,
                                color: dark.text.withValues(alpha: 0.68),
                                fontSizeOverride: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            for (var i = 0; i < 4; i++) ...<Widget>[
                              if (i > 0) const SizedBox(width: 12),
                              Expanded(
                                child: Builder(
                                  builder: (BuildContext ctx) {
                                    final spec = specsBySlug[featured[i].$1]!;
                                    return _buildPreviewCard(
                                      theme: dark,
                                      title: spec.name,
                                      subtitle: featured[i].$2,
                                      child: spec.slug == 'smith-chart'
                                          ? spec.examples[3].builder(
                                              ctx,
                                              seed: 0,
                                            )
                                          : spec.buildHero(ctx, seed: 0),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            for (var i = 4; i < 8; i++) ...<Widget>[
                              if (i > 4) const SizedBox(width: 12),
                              Expanded(
                                child: Builder(
                                  builder: (BuildContext ctx) {
                                    final spec = specsBySlug[featured[i].$1]!;
                                    return _buildPreviewCard(
                                      theme: dark,
                                      title: spec.name,
                                      subtitle: featured[i].$2,
                                      child: spec.buildHero(ctx, seed: 0),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final previewOut = Platform.environment['SLICE7_PREVIEW_OUT'];
      if (previewOut != null && previewOut.isNotEmpty) {
        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1.0);
          final byteData = await image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          image.dispose();
          final outFile = File(previewOut);
          await outFile.parent.create(recursive: true);
          await outFile.writeAsBytes(byteData!.buffer.asUint8List());
        });
      }
    });
  });
}
