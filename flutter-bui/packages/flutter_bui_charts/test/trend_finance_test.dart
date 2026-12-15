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
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';
import 'package:flutter_bui_charts/src/families/trend_finance/trend_finance_registry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    final fontFile = File('../flutter_bui/assets/fonts/InterVariable.ttf');
    if (fontFile.existsSync()) {
      final fontBytes = fontFile.readAsBytesSync();
      final pkgFontLoader = FontLoader('packages/flutter_bui/InterVariable')
        ..addFont(Future<ByteData>.value(ByteData.sublistView(fontBytes)));
      await pkgFontLoader.load();

      final localFontLoader = FontLoader('InterVariable')
        ..addFont(Future<ByteData>.value(ByteData.sublistView(fontBytes)));
      await localFontLoader.load();
    }

    final iconFile = File('../flutter_bui/assets/icons/bui_icons.bin');
    if (iconFile.existsSync()) {
      BuiIconCache.instance.injectPackBytes(iconFile.readAsBytesSync());
      await BuiIconCache.instance.ensureLoaded();
    }
  });

  group('Slice 1 (trend_finance) — Canonical Registry & Documentation', () {
    test(
      'registers all 10 charts and all 118 runnable examples matching canonical metadata',
      () {
        final specs = buildTrendFinanceCharts();
        expect(specs.length, 10);

        final expectedMeta = kBuiCanonicalChartIndex
            .where((m) => m.sliceOwner == 'trend_finance')
            .toList(growable: false);
        expect(expectedMeta.length, 10);

        var totalExamples = 0;
        for (var i = 0; i < expectedMeta.length; i++) {
          final meta = expectedMeta[i];
          final spec = specs[i];
          expect(spec.order, meta.order);
          expect(spec.slug, meta.slug);
          expect(spec.name, meta.name);
          expect(spec.tag, meta.tag);
          expect(spec.dartClassName, meta.dartClassName);
          expect(spec.group, meta.group);
          expect(spec.family, meta.family);
          expect(spec.examples.length, meta.expectedExampleCount);
          expect(spec.doc, isNotNull);
          expect(spec.doc!.tagline, isNotEmpty);
          expect(spec.doc!.summary, isNotEmpty);
          expect(spec.doc!.useWhen, isNotEmpty);
          expect(spec.doc!.avoidWhen, isNotEmpty);
          expect(spec.doc!.reading, isNotEmpty);
          expect(spec.doc!.math, isNotEmpty);
          expect(spec.doc!.story, isNotNull);

          // Verify sequential 0..N-1 indices and unique example IDs.
          final ids = <String>{};
          for (var exIdx = 0; exIdx < spec.examples.length; exIdx++) {
            final ex = spec.examples[exIdx];
            expect(ex.index, exIdx);
            expect(ex.id, isNotEmpty);
            expect(ex.title, isNotEmpty);
            expect(ex.codeSnippet, isNotEmpty);
            expect(ids.add(ex.id), isTrue, reason: 'Duplicate id ${ex.id}');
          }
          totalExamples += spec.examples.length;
        }
        expect(totalExamples, 118);

        // Verify BuiHistogramChart collision-safe class name.
        final hist = BuiChartRegistry.bySlug('histogram');
        expect(hist, isNotNull);
        expect(hist!.dartClassName, 'BuiHistogramChart');
      },
    );
  });

  group('Slice 1 (trend_finance) — Upstream Mathematical Parity', () {
    test(
      'Histogram auto-binning, offset, combine, and pre-counted edges match buckets.rs',
      () {
        final seq = List<double>.generate(101, (i) => i.toDouble());
        expect(BuiHistogramChart.autoBucketSize(seq, 30), closeTo(4.0, 1e-12));
        expect(BuiHistogramChart.autoBucketSize(seq, 10), closeTo(20.0, 1e-12));
        expect(
          BuiHistogramChart.autoBucketSize(const <double>[0.0, 0.5, 1.0], 30),
          closeTo(0.5, 1e-12),
        );

        expect(
          BuiHistogramChart.bucketStart(7.3, 5.0, 0.0),
          closeTo(5.0, 1e-12),
        );
        expect(
          BuiHistogramChart.bucketStart(7.3, 5.0, 1.0),
          closeTo(6.0, 1e-12),
        );
        expect(
          BuiHistogramChart.bucketStart(-0.1, 1.0, 0.0),
          closeTo(-1.0, 1e-12),
        );

        final counted = BuiHistogramChart.countBuckets(
          const <List<double>>[
            <double>[1, 2, 11],
            <double>[3, 12, 13],
          ],
          10.0,
          0.0,
          false,
        );
        expect(counted[0], const <double>[0, 10, 2, 1]);
        expect(counted[1], const <double>[10, 20, 1, 2]);

        final combined = BuiHistogramChart.countBuckets(
          const <List<double>>[
            <double>[1, 2, 11],
            <double>[3, 12, 13],
          ],
          10.0,
          0.0,
          true,
        );
        expect(combined[1], const <double>[10, 20, 3]);
      },
    );

    test('Heikin-Ashi, Renko, Kagi, and Point & Figure match finance.rs tests', () {
      final ha =
          BuiHeikinAshi.computeRows<(double, double, double, double, double)>(
            rows: const <(double, double, double, double, double)>[
              (0, 100, 110, 96, 104),
              (1, 104, 112, 102, 110),
            ],
            x: (r) => r.$1,
            open: (r) => r.$2,
            high: (r) => r.$3,
            low: (r) => r.$4,
            close: (r) => r.$5,
          );
      // Bar 0: haClose = (100+110+96+104)/4 = 102.5, haOpen = (100+104)/2 = 102.0
      expect(ha[0][1], closeTo(102.0, 1e-9));
      expect(ha[0][4], closeTo(102.5, 1e-9));
      // Bar 1: haOpen = (102.0+102.5)/2 = 102.25, haClose = (104+112+102+110)/4 = 107.0
      expect(ha[1][1], closeTo(102.25, 1e-9));
      expect(ha[1][4], closeTo(107.0, 1e-9));

      final bricks = BuiRenko.renkoBricks(const <double>[
        10.0,
        12.5,
        14.2,
        11.9,
        9.5,
      ], 1.0);
      expect(bricks.first, const (11.0, 12.0));
      expect(bricks.any((b) => b.$2 < b.$1), isTrue);

      final (levels, yang) = BuiKagi.kagiLines(const <double>[
        10.0,
        11.0,
        12.0,
        11.5,
        10.0,
        13.0,
      ], 1.0);
      expect(levels, const <double>[10.0, 12.0, 10.0, 13.0]);
      expect(yang[1], isTrue);
      expect(yang[2], isFalse);
      expect(yang[3], isTrue);

      final cols = BuiPointFigure.figureColumns(
        const <double>[10.0, 13.2, 12.4, 9.1, 9.8, 12.6],
        1.0,
        3,
      );
      expect(cols, const <(bool, int, int)>[
        (true, 10, 13),
        (false, 9, 12),
        (true, 10, 12),
      ]);
    });

    test(
      'Oscilloscope trigger crossing and EyeDiagram folding/crossings match science.rs',
      () {
        final trig = BuiOscilloscope.triggerTime(
          const <double>[0.0, 1.0, 2.0],
          const <double>[-1.0, 1.0, 0.5],
          0.5,
        );
        expect(trig, closeTo(0.75, 1e-9));

        final samples = <(double, double)>[
          for (var s = 0; s < 8; s++) (s * 0.5, (s % 2).toDouble()),
        ];
        final runs = BuiEyeDiagram.foldTraces(samples, 2.0, 0.0);
        expect(runs.length, 2);
        final cross = BuiEyeDiagram.crossings(samples, 0.5, 2.0, 0.0, 4);
        expect(cross.fold<double>(0.0, (a, b) => a + b), closeTo(7.0, 1e-9));
      },
    );
  });

  group(
    'Slice 1 (trend_finance) — Widget Rendering, Themes, Semantics & Interactions',
    () {
      testWidgets(
        'pumps all 10 hero charts in Dark & Light themes with Semantics, legend toggle, hover, and reseed',
        (WidgetTester tester) async {
          final specs = buildTrendFinanceCharts();
          final semanticsHandle = tester.ensureSemantics();
          try {
            for (final theme in <BuiThemeData>[
              BuiThemeData.dark(),
              BuiThemeData.light(),
            ]) {
              for (final seed in const <int>[0, 3]) {
                for (final spec in specs) {
                  await tester.pumpWidget(
                    BuiApp(
                      theme: theme,
                      focusMode: BuiFocusMode.fullAccessible,
                      home: Builder(
                        builder: (BuildContext context) => SizedBox(
                          width: 640,
                          height: 360,
                          child: spec.buildHero(context, seed: seed),
                        ),
                      ),
                    ),
                  );
                  await tester.pump();
                  expect(
                    tester.takeException(),
                    isNull,
                    reason:
                        'Hero failed for ${spec.slug} (dark=${theme.isDark}, seed=$seed)',
                  );
                  expect(find.byType(Semantics), findsWidgets);
                }
              }
            }

            // Interactive hover, legend isolation, keyboard stepping & marquee zoom on BuiTimeSeries
            BuiSelectedRange? selectedRange;
            final ctrl = BuiChartInteractionController();
            addTearDown(ctrl.dispose);

            await tester.pumpWidget(
              BuiApp(
                theme: BuiThemeData.dark(),
                focusMode: BuiFocusMode.fullAccessible,
                home: SizedBox(
                  width: 640,
                  height: 320,
                  child: BuiTimeSeries<(double, double, double)>(
                    semanticLabel: 'Checkout Latency Series',
                    controller: ctrl,
                    onSelect: (r) => selectedRange = r,
                    tooltip: const BuiTooltipConfig.multi(),
                    data: BuiDataset<(double, double, double)>.list(
                      <(double, double, double)>[
                        for (var i = 0; i < 30; i++)
                          (
                            1729000000000.0 + i * 60000.0,
                            20.0 + i,
                            50.0 + i * 1.5,
                          ),
                      ],
                    ),
                    x: (r) => r.$1,
                    series: <BuiTrendSeriesSpec<(double, double, double)>>[
                      BuiTrendSeriesSpec<(double, double, double)>(
                        name: 'p50',
                        y: (r) => r.$2,
                      ),
                      BuiTrendSeriesSpec<(double, double, double)>(
                        name: 'p99',
                        y: (r) => r.$3,
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(
              find.bySemanticsLabel('Checkout Latency Series'),
              findsOneWidget,
            );
            expect(find.text('p50'), findsOneWidget);
            expect(find.text('p99'), findsOneWidget);

            // Click 'p50' in legend to isolate series 0
            await tester.tap(find.text('p50'));
            await tester.pump();
            expect(ctrl.hiddenSeries, <int>{1});

            // Click 'p50' again to restore all series
            await tester.tap(find.text('p50'));
            await tester.pump();
            expect(ctrl.hiddenSeries, isEmpty);

            // Hover over center of plot to trigger multi-series tooltip
            final mouse = await tester.createGesture(
              kind: PointerDeviceKind.mouse,
            );
            addTearDown(mouse.removePointer);
            await mouse.addPointer(location: Offset.zero);
            await tester.pump();
            await mouse.moveTo(const Offset(320, 140));
            await tester.pump();
            expect(ctrl.tooltipPayload, isNotNull);
            expect(ctrl.tooltipPayload!.rows.length, 2);

            // Drag marquee across X to zoom
            await tester.dragFrom(const Offset(200, 140), const Offset(180, 0));
            await tester.pump();
            expect(ctrl.isZoomed, isTrue);
            expect(selectedRange, isNotNull);

            ctrl.resetZoom();
            await tester.pump();
            expect(ctrl.isZoomed, isFalse);

            // Verify unsorted-X guard renders BuiChartErrorState gracefully
            await tester.pumpWidget(
              BuiApp(
                theme: BuiThemeData.dark(),
                home: SizedBox(
                  width: 480,
                  height: 240,
                  child: BuiTrend<(double, double)>(
                    data: BuiDataset<(double, double)>.list(
                      const <(double, double)>[(3.0, 1.0), (1.0, 2.0)],
                    ),
                    x: (r) => r.$1,
                    series: <BuiTrendSeriesSpec<(double, double)>>[
                      BuiTrendSeriesSpec<(double, double)>(
                        name: 'unsorted',
                        y: (r) => r.$2,
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(tester.takeException(), isNull);
            expect(find.byType(BuiChartErrorState), findsOneWidget);
          } finally {
            semanticsHandle.dispose();
          }
        },
      );

      testWidgets(
        'all 118 runnable examples build and paint cleanly in Dark & Light themes with zero exceptions',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(800, 600);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final specs = buildTrendFinanceCharts();
          for (final (theme, seed) in <(BuiThemeData, int)>[
            (BuiThemeData.dark(), 0),
            (BuiThemeData.light(), 5),
          ]) {
            var pumpedCount = 0;
            for (final spec in specs) {
              for (final example in spec.examples) {
                await tester.pumpWidget(
                  BuiApp(
                    theme: theme,
                    home: Builder(
                      builder: (BuildContext context) => Center(
                        child: SizedBox(
                          width: 640,
                          height: example.defaultHeight,
                          child: example.builder(context, seed: seed),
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
                      'Exception in ${spec.slug} example ${example.index}:${example.id} (dark=${theme.isDark}, seed=$seed)',
                );
                pumpedCount++;
              }
            }
            expect(pumpedCount, 118);
          }
        },
      );

      testWidgets(
        'renders full-frame 1280x800 Dark-theme 10-chart preview sheet cleanly',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(1280, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final specs = buildTrendFinanceCharts();
          final boundaryKey = GlobalKey();
          final darkTheme = BuiThemeData.dark();

          await tester.pumpWidget(
            BuiApp(
              theme: darkTheme,
              home: RepaintBoundary(
                key: boundaryKey,
                child: ColoredBox(
                  color: darkTheme.regionBg,
                  child: SizedBox(
                    width: 1280,
                    height: 800,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Text(
                                  'BUI Charts · Slice 1 (trend_finance) — 10 Charts · 118 Examples',
                                  style: TextStyle(
                                    fontFamily: 'InterVariable',
                                    package: 'flutter_bui',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: darkTheme.text,
                                  ),
                                ),
                                Text(
                                  'Blender Dark · 100% Native Flutter',
                                  style: TextStyle(
                                    fontFamily: 'InterVariable',
                                    package: 'flutter_bui',
                                    fontSize: 11,
                                    color: darkTheme.text.withValues(
                                      alpha: 0.65,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: <Widget>[
                                for (var row = 0; row < 2; row++) ...<Widget>[
                                  if (row > 0) const SizedBox(height: 8),
                                  Expanded(
                                    child: Row(
                                      children: <Widget>[
                                        for (
                                          var col = 0;
                                          col < 5;
                                          col++
                                        ) ...<Widget>[
                                          if (col > 0) const SizedBox(width: 8),
                                          Expanded(
                                            child: _PreviewCard(
                                              spec: specs[row * 5 + col],
                                              theme: darkTheme,
                                            ),
                                          ),
                                        ],
                                      ],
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

          final outPath = Platform.environment['SLICE1_SCREENSHOT_PATH'];
          if (outPath != null && outPath.isNotEmpty) {
            await tester.runAsync(() async {
              final boundary =
                  boundaryKey.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              final image = await boundary.toImage(pixelRatio: 1.0);
              final byteData = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              image.dispose();
              final file = File(outPath);
              file.parent.createSync(recursive: true);
              file.writeAsBytesSync(byteData!.buffer.asUint8List());
            });
          }
        },
      );
    },
  );
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.spec, required this.theme});

  final BuiChartSpec spec;
  final BuiThemeData theme;

  @override
  Widget build(BuildContext context) {
    // Pick rich showcase examples for Trend (#2 -> two_axes) and TimeSeries (#8 -> deploys)
    final previewExample = switch (spec.slug) {
      'trend' => spec.examples[8],
      'time-series' => spec.examples[1],
      'histogram' => spec.examples[1],
      _ => spec.examples.first,
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.regular.inner.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: theme.text.withValues(alpha: 0.14)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Text(
                    '#${spec.order} ${spec.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'InterVariable',
                      package: 'flutter_bui',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.text,
                    ),
                  ),
                ),
                Text(
                  '${spec.examples.length} ex',
                  style: TextStyle(
                    fontFamily: 'InterVariable',
                    package: 'flutter_bui',
                    fontSize: 10,
                    color: theme.text.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Builder(
                builder: (BuildContext ctx) =>
                    previewExample.builder(ctx, seed: 0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
