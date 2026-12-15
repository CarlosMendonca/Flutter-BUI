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
import 'package:flutter_bui_charts/src/families/category_comparison/category_comparison_registry.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadBundledFontIfPresent() async {
  for (final candidate in const <String>[
    '../flutter_bui/assets/fonts/InterVariable.ttf',
    'assets/fonts/InterVariable.ttf',
  ]) {
    final file = File(candidate);
    if (file.existsSync()) {
      final bytes = file.readAsBytesSync();
      final pkgLoader = FontLoader('packages/flutter_bui/InterVariable')
        ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await pkgLoader.load();

      final localLoader = FontLoader('InterVariable')
        ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await localLoader.load();
      break;
    }
  }
}

Widget _buildPreviewCard({
  required BuiChartSpec spec,
  required BuiThemeData theme,
}) {
  final headerBg = BuiChartColorMath.mix(theme.regionBg, theme.text, 0.06);
  final borderColor = theme.text.withValues(alpha: 0.14);
  final metrics = BuiMetrics();
  final titleStyle = BuiTypography.style(
    metrics: metrics,
    color: theme.text,
    bold: true,
    fontSizeOverride: 11.0,
  );
  final badgeStyle = BuiTypography.style(
    metrics: metrics,
    color: theme.text.withValues(alpha: 0.65),
    fontSizeOverride: 10.0,
  );

  return DecoratedBox(
    decoration: BoxDecoration(
      color: theme.regionBg,
      border: Border.all(color: borderColor),
      borderRadius: const BorderRadius.all(Radius.circular(4)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          height: 24,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: headerBg,
            border: Border(bottom: BorderSide(color: borderColor)),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '#${spec.order} ${spec.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
              ),
              Text('<${spec.tag}>', style: badgeStyle),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Builder(
              builder: (BuildContext context) => spec.buildHero(context),
            ),
          ),
        ),
      ],
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadBundledFontIfPresent();
  });

  group('Slice 5 Registry & Canonical Metadata Parity', () {
    test(
      'registers all 12 category_comparison charts and 120 examples 1:1',
      () {
        final specs = buildCategoryComparisonCharts();
        expect(specs.length, 12);

        final canonicalSlice5 = kBuiCanonicalChartIndex
            .where(
              (BuiCanonicalChartMeta m) =>
                  m.sliceOwner == 'category_comparison',
            )
            .toList();
        expect(canonicalSlice5.length, 12);

        var totalExamples = 0;
        for (var i = 0; i < specs.length; i++) {
          final spec = specs[i];
          final meta = canonicalSlice5[i];
          expect(spec.order, meta.order);
          expect(spec.slug, meta.slug);
          expect(spec.name, meta.name);
          expect(spec.tag, meta.tag);
          expect(spec.dartClassName, meta.dartClassName);
          expect(spec.group, meta.group);
          expect(spec.family, meta.family);
          expect(spec.blurb, meta.blurb);
          expect(spec.examples.length, meta.expectedExampleCount);
          expect(spec.examples.length, 10);

          expect(spec.doc, isNotNull);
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
            expect(seenIds.add(ex.id), isTrue, reason: 'Duplicate id ${ex.id}');
            expect(ex.title, isNotEmpty);
            expect(ex.description, isNotEmpty);
            expect(ex.codeSnippet, isNotEmpty);
          }

          expect(
            BuiChartRegistry.bySlug(spec.slug)?.dartClassName,
            spec.dartClassName,
          );
          totalExamples += spec.examples.length;
        }
        expect(totalExamples, 120);
      },
    );
  });

  group('Slice 5 Mathematical & Layout Algorithms', () {
    test('HoneyComb fitGrid maximizes cell radius and honors fixedColumns', () {
      final (cols, radius) = BuiHoneyComb.fitGrid(12, 600.0, 300.0);
      expect(cols, greaterThanOrEqualTo(4));
      expect(radius, greaterThan(40.0));
      expect(BuiHoneyComb.fitGrid(5, 100.0, 100.0, fixedColumns: 2).$1, 2);
    });

    test('Lollipop, Bump, Waterfall, and Forest math match upstream Rust', () {
      final desc = BuiLollipop.orderedIndices(const <double>[
        10.0,
        double.nan,
        30.0,
        20.0,
      ], BuiSortOrder.descending);
      expect(desc.sublist(0, 3), const <int>[2, 3, 0]);

      final ranksHigh = BuiBump.computeRanks<(double, String, double)>(
        rows: const <(double, String, double)>[
          (2020, 'Alpha', 50),
          (2020, 'Beta', 80),
          (2020, 'Gamma', 80),
          (2021, 'Alpha', 90),
          (2021, 'Beta', 60),
          (2021, 'Gamma', 70),
        ],
        x: (r) => r.$1,
        name: (r) => r.$2,
        value: (r) => r.$3,
        highestFirst: true,
      );
      // Beta & Gamma tied at 80 -> Beta=1, Gamma=2 by first appearance, Alpha=3.
      expect(ranksHigh.ranks[0], const <double>[3.0, 1.0, 2.0]);
      expect(ranksHigh.ranks[1], const <double>[1.0, 3.0, 2.0]);

      final ranksLow = BuiBump.computeRanks<(double, String, double)>(
        rows: const <(double, String, double)>[
          (1, 'DriverA', 78.4),
          (1, 'DriverB', 77.9),
        ],
        x: (r) => r.$1,
        name: (r) => r.$2,
        value: (r) => r.$3,
        highestFirst: false,
      );
      expect(ranksLow.ranks[0], const <double>[2.0, 1.0]);

      final wfSteps = BuiWaterfall.computeSteps<(String, double)>(
        rows: const <(String, double)>[
          ('Start', 50.0),
          ('Drop', -80.0),
          ('Recover', 45.0),
        ],
        name: (r) => r.$1,
        value: (r) => r.$2,
        includeTotal: true,
        totalLabel: 'End',
      );
      expect(wfSteps.length, 4);
      expect(wfSteps[1].from, 50.0);
      expect(wfSteps[1].to, -30.0);
      expect(wfSteps[1].kind, BuiWaterfallStepKind.decrease);
      expect(wfSteps[3].kind, BuiWaterfallStepKind.total);
      expect(wfSteps[3].to, 15.0);

      final pooled = BuiForest.poolInverseVariance<(double, double, double)>(
        rows: const <(double, double, double)>[
          (0.80, 0.65, 0.98),
          (0.75, 0.60, 0.94),
        ],
        estimate: (r) => r.$1,
        low: (r) => r.$2,
        high: (r) => r.$3,
        logScale: true,
      );
      expect(pooled, isNotNull);
      expect(pooled!.estimate, inInclusiveRange(0.74, 0.81));
      expect(pooled.low, lessThan(pooled.estimate));
      expect(pooled.high, greaterThan(pooled.estimate));
    });
  });

  group(
    'Slice 5 Themes, Accessibility Semantics, Hover, Legend & Empty States',
    () {
      testWidgets(
        'pumps all 12 charts in Dark and Light themes with Semantics, tooltips, and legend toggles',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(1000, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final specs = buildCategoryComparisonCharts();
          for (final theme in <BuiThemeData>[
            BuiThemeData.dark(),
            BuiThemeData.light(),
          ]) {
            for (final spec in specs) {
              final semanticsHandle = tester.ensureSemantics();
              await tester.pumpWidget(
                BuiApp(
                  theme: theme,
                  focusMode: BuiFocusMode.fullAccessible,
                  home: SizedBox(
                    width: 640,
                    height: 360,
                    child: Builder(
                      builder: (BuildContext ctx) => spec.buildHero(ctx),
                    ),
                  ),
                ),
              );
              await tester.pump();
              expect(
                tester.takeException(),
                isNull,
                reason:
                    '${spec.slug} failed in ${theme.isDark ? "dark" : "light"}',
              );
              expect(find.byType(Semantics), findsWidgets);

              // Hover over center to exercise hit-testing & popover tooltip.
              final gesture = await tester.createGesture(
                kind: PointerDeviceKind.mouse,
              );
              await gesture.addPointer(location: Offset.zero);
              await tester.pump();
              await gesture.moveTo(const Offset(320, 180));
              await tester.pump();
              expect(tester.takeException(), isNull);
              await gesture.removePointer();
              semanticsHandle.dispose();
            }
          }

          // Verify interactive legend isolation on BuiMekko and BuiDumbbell.
          final mekkoCtrl = BuiChartInteractionController();
          addTearDown(mekkoCtrl.dispose);
          await tester.pumpWidget(
            BuiApp(
              theme: BuiThemeData.dark(),
              home: SizedBox(
                width: 600,
                height: 340,
                child: BuiMekko<(String, List<double>)>(
                  controller: mekkoCtrl,
                  semanticLabel: 'Market Mekko',
                  data: BuiDataset.list(const <(String, List<double>)>[
                    ('EMEA', <double>[40, 60]),
                    ('APAC', <double>[70, 30]),
                  ]),
                  segments: const <String>['Cloud', 'OnPrem'],
                  name: (r) => r.$1,
                  value: (r, i) => r.$2[i],
                ),
              ),
            ),
          );
          expect(find.bySemanticsLabel('Market Mekko'), findsOneWidget);
          await tester.tap(find.text('Cloud'));
          await tester.pump();
          expect(mekkoCtrl.hiddenSeries, const <int>{1});
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'handles empty datasets, tiny 60x60 viewports, and ValueNotifier live updates cleanly',
        (WidgetTester tester) async {
          const empty = <(String, double)>[];
          final emptyWidgets = <Widget>[
            BuiHoneyComb<(String, double)>(
              data: BuiDataset.list(empty),
              name: (r) => r.$1,
              value: (r) => r.$2,
            ),
            BuiIshikawa<(String, double)>(
              data: BuiDataset.list(empty),
              effect: 'Outage',
              category: (r) => r.$1,
              cause: (r) => r.$1,
            ),
            BuiLollipop<(String, double)>(
              data: BuiDataset.list(empty),
              name: (r) => r.$1,
              value: (r) => r.$2,
            ),
            BuiDumbbell<(String, double)>(
              data: BuiDataset.list(empty),
              name: (r) => r.$1,
              start: (r) => r.$2,
              end: (r) => r.$2,
            ),
            BuiSlope<(String, double)>(
              data: BuiDataset.list(empty),
              name: (r) => r.$1,
              before: (r) => r.$2,
              after: (r) => r.$2,
            ),
            BuiBump<(String, double)>(
              data: BuiDataset.list(empty),
              x: (r) => r.$2,
              name: (r) => r.$1,
              value: (r) => r.$2,
            ),
            BuiBackToBack<(String, double)>(
              data: BuiDataset.list(empty),
              name: (r) => r.$1,
              left: (r) => r.$2,
              right: (r) => r.$2,
            ),
            BuiWaterfall<(String, double)>(
              data: BuiDataset.list(empty),
              name: (r) => r.$1,
              value: (r) => r.$2,
            ),
            BuiBullet<(String, double)>(
              data: BuiDataset.list(empty),
              name: (r) => r.$1,
              value: (r) => r.$2,
            ),
            BuiFunnel<(String, double)>(
              data: BuiDataset.list(empty),
              name: (r) => r.$1,
              value: (r) => r.$2,
            ),
            BuiMekko<(String, double)>(
              data: BuiDataset.list(empty),
              segments: const <String>['A'],
              name: (r) => r.$1,
              value: (r, _) => r.$2,
            ),
            BuiForest<(String, double)>(
              data: BuiDataset.list(empty),
              name: (r) => r.$1,
              estimate: (r) => r.$2,
              low: (r) => r.$2,
              high: (r) => r.$2,
            ),
          ];

          for (final w in emptyWidgets) {
            await tester.pumpWidget(
              BuiApp(
                theme: BuiThemeData.dark(),
                home: SizedBox(width: 320, height: 180, child: w),
              ),
            );
            expect(find.text('No data'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }

          // Tiny 60x60 frame resilience for Ishikawa & HoneyComb.
          await tester.pumpWidget(
            BuiApp(
              theme: BuiThemeData.dark(),
              home: SizedBox(
                width: 60,
                height: 60,
                child: BuiIshikawa<(String, String)>(
                  data: BuiDataset.list(const <(String, String)>[
                    ('People', 'Training gap'),
                    ('Tools', 'Flaky CI'),
                  ]),
                  effect: 'Late delivery of the release',
                  category: (r) => r.$1,
                  cause: (r) => r.$2,
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);

          // Live ValueNotifier updates.
          final liveSignal = ValueNotifier<List<(String, double)>>(
            <(String, double)>[('API', 42.0), ('DB', 88.0)],
          );
          addTearDown(liveSignal.dispose);
          await tester.pumpWidget(
            BuiApp(
              theme: BuiThemeData.dark(),
              home: SizedBox(
                width: 400,
                height: 240,
                child: BuiLollipop<(String, double)>(
                  data: BuiDataset.listenable(liveSignal),
                  name: (r) => r.$1,
                  value: (r) => r.$2,
                ),
              ),
            ),
          );
          liveSignal.value = const <(String, double)>[
            ('API', 64.0),
            ('DB', 31.0),
            ('Cache', 95.0),
          ];
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    },
  );

  group('All 120 Runnable Examples Build, Paint & Reseed', () {
    testWidgets(
      'pumps all 120 runnable examples in Dark, Light, and shuffled seed=7 with 0 errors',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(900, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final specs = buildCategoryComparisonCharts();
        var renderedCount = 0;

        for (final spec in specs) {
          for (final example in spec.examples) {
            await tester.pumpWidget(
              BuiApp(
                theme: BuiThemeData.dark(),
                home: SizedBox(
                  width: 640,
                  height: example.defaultHeight,
                  child: Builder(
                    builder: (BuildContext ctx) =>
                        example.builder(ctx, seed: 0),
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Dark seed=0 failed on ${spec.slug}/${example.id}',
            );

            await tester.pumpWidget(
              BuiApp(
                theme: BuiThemeData.light(),
                home: SizedBox(
                  width: 640,
                  height: example.defaultHeight,
                  child: Builder(
                    builder: (BuildContext ctx) =>
                        example.builder(ctx, seed: 7),
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Light seed=7 failed on ${spec.slug}/${example.id}',
            );

            renderedCount++;
          }
        }
        expect(renderedCount, 120);
      },
    );
  });

  group('1280x800 Dark-Theme Preview Sheet', () {
    testWidgets(
      'renders full-frame 1280x800 Dark preview grid of all 12 Slice 5 charts',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final specs = buildCategoryComparisonCharts();
        final darkTheme = BuiThemeData.dark();
        final boundaryKey = GlobalKey();

        await tester.pumpWidget(
          BuiApp(
            theme: darkTheme,
            animationsEnabled: false,
            home: Align(
              alignment: Alignment.topLeft,
              child: RepaintBoundary(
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
                          for (var row = 0; row < 3; row++) ...<Widget>[
                            if (row > 0) const SizedBox(height: 8),
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  for (var col = 0; col < 4; col++) ...<Widget>[
                                    if (col > 0) const SizedBox(width: 8),
                                    Expanded(
                                      child: _buildPreviewCard(
                                        spec: specs[row * 4 + col],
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
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final pngBytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1.0);
          expect(image.width, 1280);
          expect(image.height, 800);
          final byteData = await image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          image.dispose();
          final bytes = byteData!.buffer.asUint8List();
          final outPath = Platform.environment['BUI_SLICE5_PREVIEW_PATH'];
          if (outPath != null && outPath.isNotEmpty) {
            final outFile = File(outPath);
            await outFile.parent.create(recursive: true);
            await outFile.writeAsBytes(bytes, flush: true);
          }
          return bytes;
        });

        expect(pngBytes, isNotNull);
        expect(pngBytes!.length, greaterThan(10000));
      },
    );
  });
}
