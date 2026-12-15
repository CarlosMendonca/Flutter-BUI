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
import 'package:flutter_bui_charts/src/families/xy_heatmap_distribution/xy_heatmap_distribution_registry.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadInterFontIfAvailable() async {
  final candidates = <String>[
    '../flutter_bui/assets/fonts/InterVariable.ttf',
    'flutter-bui/packages/flutter_bui/assets/fonts/InterVariable.ttf',
  ];
  File? fontFile;
  for (final path in candidates) {
    final f = File(path);
    if (f.existsSync()) {
      fontFile = f;
      break;
    }
  }
  if (fontFile == null) return;
  final bytes = fontFile.readAsBytesSync();
  final byteData = ByteData.view(
    bytes.buffer,
    bytes.offsetInBytes,
    bytes.lengthInBytes,
  );
  for (final family in const <String>[
    'packages/flutter_bui/InterVariable',
    'InterVariable',
  ]) {
    final loader = FontLoader(family)
      ..addFont(Future<ByteData>.value(byteData));
    await loader.load();
  }
}

void main() {
  group(
    'Slice 2 Registry & Canonical Spec Parity (12 charts · 132 examples)',
    () {
      test(
        'registers all 12 Slice-2 charts with exact metadata, docs, and 132 examples',
        () {
          BuiChartRegistry.invalidateCache();
          final sliceSpecs = buildXyHeatmapDistributionCharts();
          final expectedMeta = kBuiCanonicalChartIndex
              .where(
                (BuiCanonicalChartMeta m) =>
                    m.sliceOwner == 'xy_heatmap_distribution',
              )
              .toList();

          expect(sliceSpecs.length, 12);
          expect(expectedMeta.length, 12);

          var totalExamples = 0;
          for (var i = 0; i < expectedMeta.length; i++) {
            final spec = sliceSpecs[i];
            final meta = expectedMeta[i];
            expect(spec.order, meta.order);
            expect(spec.slug, meta.slug);
            expect(spec.name, meta.name);
            expect(spec.tag, meta.tag);
            expect(spec.dartClassName, meta.dartClassName);
            expect(spec.group, meta.group);
            expect(spec.family, meta.family);
            expect(spec.blurb, meta.blurb);
            expect(
              spec.examples.length,
              meta.expectedExampleCount,
              reason: 'Example count mismatch for ${spec.slug}',
            );
            expect(BuiChartRegistry.bySlug(spec.slug), isNotNull);

            // Editorial documentation checks.
            expect(spec.doc, isNotNull, reason: 'Missing doc for ${spec.slug}');
            expect(spec.doc!.tagline, isNotEmpty);
            expect(spec.doc!.summary, isNotEmpty);
            expect(spec.doc!.useWhen, isNotEmpty);
            expect(spec.doc!.avoidWhen, isNotEmpty);
            expect(spec.doc!.reading, isNotEmpty);
            expect(spec.doc!.tips, isNotEmpty);
            expect(spec.doc!.math, isNotEmpty);
            expect(spec.doc!.story, isNotNull);
            expect(spec.doc!.related, isNotEmpty);

            final seenIds = <String>{};
            for (var exIdx = 0; exIdx < spec.examples.length; exIdx++) {
              final ex = spec.examples[exIdx];
              expect(ex.index, exIdx);
              expect(ex.id, isNotEmpty);
              expect(
                seenIds.add(ex.id),
                isTrue,
                reason: 'Duplicate id ${ex.id} in ${spec.slug}',
              );
              expect(ex.title, isNotEmpty);
              expect(ex.description, isNotEmpty);
              expect(ex.codeSnippet, isNotEmpty);
            }
            totalExamples += spec.examples.length;
          }
          expect(totalExamples, 132);
        },
      );
    },
  );

  group('Slice 2 Mathematical Engines', () {
    test('beeswarm circle-packing separates identical points cleanly', () {
      final offsets = BuiBeeswarm.computeSwarmOffsets(
        const <double>[10.0, 10.0, 10.0, 10.0],
        spread: 0.5,
        step: 0.1,
        limit: 1.0,
      );
      expect(offsets.toSet().length, 4);
    });

    test(
      'ridgeline Gaussian KDE integrates to unity and computes Silverman h',
      () {
        final grid = List<double>.generate(400, (int i) => -5.0 + i * 0.025);
        final density = BuiRidgeline.computeGaussianKde(
          const <double>[0.0],
          grid,
          1.0,
        );
        final area =
            density.fold<double>(0.0, (double a, double b) => a + b) * 0.025;
        expect(area, closeTo(1.0, 0.01));

        final bw = BuiRidgeline.silvermanBandwidth(const <double>[
          -2,
          -1,
          0,
          1,
          2,
        ]);
        expect(bw, greaterThan(0.5));
      },
    );

    test('spectrogram radix-2 FFT locates exact harmonic bin', () {
      const n = 64;
      final re = List<double>.generate(
        n,
        (int i) => math.sin(2.0 * math.pi * 8.0 * i / n),
      );
      final im = List<double>.filled(n, 0.0);
      BuiSpectrogram.radix2Fft(re, im);

      var peakBin = 0;
      var peakMag = -1.0;
      for (var k = 0; k < n ~/ 2; k++) {
        final mag = math.sqrt(re[k] * re[k] + im[k] * im[k]);
        if (mag > peakMag) {
          peakMag = mag;
          peakBin = k;
        }
      }
      expect(peakBin, 8);
    });

    test('waffle Hamilton apportionment preserves exact cell totals', () {
      final counts = BuiWaffle.apportion(const <double>[1.0, 1.0, 1.0], 100);
      expect(counts.fold<int>(0, (int a, int b) => a + b), 100);
      for (final c in counts) {
        expect(c, inInclusiveRange(33, 34));
      }
      expect(BuiWaffle.apportion(const <double>[0.0, -5.0], 50), <int>[0, 0]);
    });

    test('Harker OLS trendline recovers exact slope and intercept', () {
      final ols = BuiHarker.computeOlsTrend(
        const <double>[45.0, 55.0, 65.0, 75.0],
        const <double>[12.0, 9.0, 6.0, 3.0],
      );
      expect(ols, isNotNull);
      expect(ols!.$1, closeTo(-0.3, 1e-9));
      expect(ols.$2, closeTo(25.5, 1e-9));
      expect(ols.$3, 45.0);
      expect(ols.$4, 75.0);
    });
  });

  group('All 12 Widgets in Blender Dark & Light + Semantics + Interactions', () {
    testWidgets(
      'pumps all 12 widgets in Dark & Light themes and verifies Semantics labels & empty states',
      (WidgetTester tester) async {
        for (final theme in <BuiThemeData>[
          BuiThemeData.dark(),
          BuiThemeData.light(),
        ]) {
          final specs = buildXyHeatmapDistributionCharts();
          for (final spec in specs) {
            await tester.pumpWidget(
              BuiApp(
                theme: theme,
                focusMode: BuiFocusMode.fullAccessible,
                home: Builder(
                  builder: (BuildContext context) => SizedBox(
                    width: 680,
                    height: 380,
                    child: spec.buildHero(context, seed: theme.isDark ? 0 : 2),
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Failed pumping ${spec.slug}',
            );
            expect(
              find.bySemanticsLabel(spec.name),
              findsOneWidget,
              reason: 'Missing Semantics label "${spec.name}" on ${spec.slug}',
            );
          }

          // Verify empty states render "No data" cleanly.
          await tester.pumpWidget(
            BuiApp(
              theme: theme,
              home: Column(
                children: <Widget>[
                  Expanded(
                    child: BuiXyChart<(double, double)>(
                      data: BuiDataset.list(const <(double, double)>[]),
                      series: <BuiXySeriesSpec<(double, double)>>[
                        BuiXySeriesSpec<(double, double)>(
                          x: ((double, double) p) => p.$1,
                          y: ((double, double) p) => p.$2,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: BuiHeatmap<(double, double)>(
                      data: BuiDataset.list(const <(double, double)>[]),
                      x: ((double, double) p) => p.$1,
                      y: ((double, double) p) => p.$2,
                      calculate: const BuiHeatmapCalculation(),
                    ),
                  ),
                  const Expanded(
                    child: BuiAttentionMap(
                      tokens: <String>[],
                      weights: <double>[],
                    ),
                  ),
                ],
              ),
            ),
          );
          expect(find.text('No data'), findsNWidgets(3));
        }
      },
    );

    testWidgets(
      'hover tooltips, legend isolation, and box-zoom selection work interactively',
      (WidgetTester tester) async {
        BuiSelectedRange? selectedRange;
        await tester.pumpWidget(
          BuiApp(
            theme: BuiThemeData.dark(),
            focusMode: BuiFocusMode.fullAccessible,
            home: Column(
              children: <Widget>[
                SizedBox(
                  width: 600,
                  height: 240,
                  child: BuiXyChart<(double, double)>(
                    data: BuiDataset.list(const <(double, double)>[
                      (10, 20),
                      (50, 50),
                      (90, 80),
                    ]),
                    pointSize: 12.0,
                    series: <BuiXySeriesSpec<(double, double)>>[
                      BuiXySeriesSpec<(double, double)>(
                        name: 'Alpha',
                        x: ((double, double) p) => p.$1,
                        y: ((double, double) p) => p.$2,
                      ),
                      BuiXySeriesSpec<(double, double)>(
                        name: 'Beta',
                        x: ((double, double) p) => p.$1,
                        y: ((double, double) p) => 100.0 - p.$2,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 600,
                  height: 240,
                  child: BuiHeatmap<(double, double, double)>(
                    data: BuiDataset.list(const <(double, double, double)>[
                      (0, 0, 12),
                      (1, 0, 28),
                      (0, 1, 35),
                      (1, 1, 44),
                    ]),
                    x: ((double, double, double) c) => c.$1,
                    y: ((double, double, double) c) => c.$2,
                    value: ((double, double, double) c) => c.$3,
                    selection: BuiSelectionMode.xy,
                    tooltip: const BuiHeatmapTooltip.single(
                      yHistogram: true,
                      colorScale: true,
                    ),
                    onSelect: (BuiSelectedRange r) => selectedRange = r,
                  ),
                ),
              ],
            ),
          ),
        );

        // Legend click isolates series Alpha.
        expect(find.text('Alpha'), findsOneWidget);
        expect(find.text('Beta'), findsOneWidget);
        await tester.tap(find.text('Alpha'));
        await tester.pump();
        expect(tester.takeException(), isNull);

        // Hover over Heatmap cell triggers tooltip card.
        final gesture = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        addTearDown(gesture.removePointer);
        await gesture.addPointer(location: Offset.zero);
        await tester.pump();
        final heatmapCenter = tester.getCenter(
          find.byType(BuiHeatmap<(double, double, double)>),
        );
        await gesture.moveTo(heatmapCenter);
        await tester.pump();
        expect(find.text('Bucket'), findsOneWidget);

        // Drag marquee selection over Heatmap triggers onSelect.
        await tester.dragFrom(
          heatmapCenter - const Offset(40, 30),
          const Offset(80, 60),
        );
        await tester.pump();
        expect(selectedRange, isNotNull);
        expect(selectedRange!.y, isNotNull);
      },
    );
  });

  group('All 132 Runnable Examples Smoke & Shuffle Seed Verification', () {
    testWidgets(
      'all 132 runnable examples build, layout, and paint with 0 errors (seed 0 and seed 7)',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(960, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final specs = buildXyHeatmapDistributionCharts();
        var count = 0;

        for (final spec in specs) {
          for (final ex in spec.examples) {
            await tester.pumpWidget(
              BuiApp(
                theme: BuiThemeData.dark(),
                home: Builder(
                  builder: (BuildContext context) => Center(
                    child: SizedBox(
                      width: 800,
                      height: ex.defaultHeight,
                      child: ex.builder(context, seed: 0),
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
                  'Exception in ${spec.slug} example ${ex.index}:${ex.id} (seed 0)',
            );
            count++;
          }

          // Also verify deterministic reseed (seed: 7) on example 0 of every chart.
          await tester.pumpWidget(
            BuiApp(
              theme: BuiThemeData.light(),
              home: Builder(
                builder: (BuildContext context) => SizedBox(
                  width: 800,
                  height: 300,
                  child: spec.buildHero(context, seed: 7),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Exception in ${spec.slug} reseeded hero (seed 7)',
          );
        }

        expect(count, 132);
      },
    );
  });

  group('1280x800 Full-Frame Blender Dark Preview Sheet', () {
    testWidgets('renders crisp 1280x800 Dark-theme 12-chart preview sheet', (
      WidgetTester tester,
    ) async {
      await _loadInterFontIfAvailable();
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final boundaryKey = GlobalKey();
      final specs = buildXyHeatmapDistributionCharts();
      final bySlug = <String, BuiChartSpec>{for (final s in specs) s.slug: s};

      // Pick visually rich representative examples across all 12 charts.
      final panels = <(String, String, int)>[
        ('XY Bubbles', 'xy-chart', 2),
        ('Latency Heatmap', 'heatmap', 0),
        ('Barcode Distribution', 'barcode', 1),
        ('Beeswarm Packing', 'beeswarm', 0),
        ('Ridgeline KDE', 'ridgeline', 0),
        ('Horizon Bands', 'horizon', 0),
        ('STFT Spectrogram', 'spectrogram', 0),
        ('Self-Attention Map', 'attention-map', 0),
        ('Hamilton Waffle', 'waffle', 0),
        ('H-R Stellar Diagram', 'h-r-diagram', 1),
        ('Ramachandran (φ, ψ)', 'ramachandran', 0),
        ('Harker Oxides', 'harker', 1),
      ];

      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: BuiApp(
            theme: BuiThemeData.dark(),
            home: Builder(
              builder: (BuildContext context) {
                final chartTheme = BuiChartTheme.of(context);
                final titleStyle = BuiTypography.style(
                  metrics: chartTheme.metrics,
                  color: chartTheme.frame.foreground,
                  fontSizeOverride: 13.0,
                ).copyWith(fontWeight: FontWeight.w600);
                final subStyle = BuiTypography.style(
                  metrics: chartTheme.metrics,
                  color: chartTheme.frame.mutedForeground,
                  fontSizeOverride: 11.0,
                );
                final cardHeaderStyle = BuiTypography.style(
                  metrics: chartTheme.metrics,
                  color: chartTheme.frame.foreground,
                  fontSizeOverride: 11.0,
                ).copyWith(fontWeight: FontWeight.w600);

                Widget buildPanel((String, String, int) item) {
                  final spec = bySlug[item.$2]!;
                  final ex = spec.examples[item.$3];
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      color: chartTheme.frame.background,
                      borderRadius: BorderRadius.circular(6.0),
                      border: Border.all(
                        color: chartTheme.frame.border,
                        width: 1.0,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8.0, 6.0, 8.0, 6.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(item.$1, style: cardHeaderStyle),
                              Text(
                                '<${spec.tag}> · ${spec.examples.length} ex',
                                style: subStyle.copyWith(fontSize: 10.0),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4.0),
                          Expanded(child: ex.builder(context, seed: 0)),
                        ],
                      ),
                    ),
                  );
                }

                return ColoredBox(
                  color: const Color(0xFF1D1D1D),
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                            vertical: 8.0,
                          ),
                          decoration: BoxDecoration(
                            color: chartTheme.frame.background,
                            borderRadius: BorderRadius.circular(6.0),
                            border: Border.all(color: chartTheme.frame.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(
                                'BUI Charts · Slice 2 (xy_heatmap_distribution)',
                                style: titleStyle,
                              ),
                              Text(
                                '12 Native Widgets · 132 Runnable Examples · Blender Dark',
                                style: subStyle,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8.0),
                        for (var row = 0; row < 3; row++) ...<Widget>[
                          if (row > 0) const SizedBox(height: 8.0),
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                for (var col = 0; col < 4; col++) ...<Widget>[
                                  if (col > 0) const SizedBox(width: 8.0),
                                  Expanded(
                                    child: buildPanel(panels[row * 4 + col]),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final pngBytes = await tester.runAsync<Uint8List?>(() async {
        final image = await boundary.toImage(pixelRatio: 1.0);
        expect(image.width, 1280);
        expect(image.height, 800);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        return byteData?.buffer.asUint8List();
      });

      expect(pngBytes, isNotNull);
      expect(pngBytes!.length, greaterThan(20000));

      final outPath = Platform.environment['SLICE2_PREVIEW_OUT'];
      if (outPath != null && outPath.isNotEmpty) {
        final outFile = File(outPath);
        outFile.parent.createSync(recursive: true);
        outFile.writeAsBytesSync(pngBytes);
      }
    });
  });
}
