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
import 'package:flutter_bui_charts/src/families/timelines_gauges_quality/timelines_gauges_quality_registry.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadInterVariableFont() async {
  final fontFile = File('../flutter_bui/assets/fonts/InterVariable.ttf');
  if (!fontFile.existsSync()) return;
  final bytes = fontFile.readAsBytesSync();
  final data = Future<ByteData>.value(ByteData.sublistView(bytes));
  for (final family in const <String>[
    'packages/flutter_bui/InterVariable',
    'InterVariable',
  ]) {
    final loader = FontLoader(family)..addFont(data);
    await loader.load();
  }
}

Widget _wrapBuiApp({
  required BuiThemeData theme,
  required Widget child,
  BuiFocusMode focusMode = BuiFocusMode.blenderClassic,
  Size size = const Size(640, 320),
}) {
  return BuiApp(
    theme: theme,
    focusMode: focusMode,
    home: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: size.width, height: size.height, child: child),
    ),
  );
}

void main() {
  setUpAll(() async {
    await _loadInterVariableFont();
  });

  group('Slice 3 Registry & Canonical Metadata Parity', () {
    test(
      'registers all 9 charts and 107 runnable examples matching canonical index',
      () {
        BuiChartRegistry.invalidateCache();
        final sliceCharts = buildTimelinesGaugesQualityCharts();
        expect(sliceCharts.length, 9);

        final expectedCanonical = kBuiCanonicalChartIndex
            .where(
              (BuiCanonicalChartMeta m) =>
                  m.sliceOwner == 'timelines_gauges_quality',
            )
            .toList(growable: false);
        expect(expectedCanonical.length, 9);

        var totalExamples = 0;
        for (var i = 0; i < expectedCanonical.length; i++) {
          final canonical = expectedCanonical[i];
          final spec = sliceCharts.firstWhere(
            (BuiChartSpec s) => s.slug == canonical.slug,
          );
          expect(spec.order, canonical.order, reason: canonical.slug);
          expect(spec.name, canonical.name, reason: canonical.slug);
          expect(spec.tag, canonical.tag, reason: canonical.slug);
          expect(
            spec.dartClassName,
            canonical.dartClassName,
            reason: canonical.slug,
          );
          expect(spec.group, canonical.group, reason: canonical.slug);
          expect(spec.family, canonical.family, reason: canonical.slug);
          expect(spec.blurb, canonical.blurb, reason: canonical.slug);
          expect(
            spec.examples.length,
            canonical.expectedExampleCount,
            reason: '${canonical.slug} example count',
          );

          // Verify doc metadata is richly populated.
          expect(spec.doc, isNotNull, reason: '${canonical.slug} doc');
          expect(spec.doc!.tagline, isNotEmpty, reason: canonical.slug);
          expect(spec.doc!.summary, isNotEmpty, reason: canonical.slug);
          expect(spec.doc!.useWhen, isNotEmpty, reason: canonical.slug);
          expect(spec.doc!.avoidWhen, isNotEmpty, reason: canonical.slug);
          expect(spec.doc!.reading, isNotEmpty, reason: canonical.slug);
          expect(spec.doc!.tips, isNotEmpty, reason: canonical.slug);
          expect(spec.doc!.math, isNotEmpty, reason: canonical.slug);
          expect(spec.doc!.story, isNotNull, reason: canonical.slug);
          expect(spec.doc!.related, isNotEmpty, reason: canonical.slug);

          // Verify contiguous 0..N-1 indices, unique non-empty IDs, titles, descriptions, snippets.
          final seenIds = <String>{};
          for (var exIdx = 0; exIdx < spec.examples.length; exIdx++) {
            final ex = spec.examples[exIdx];
            expect(
              ex.index,
              exIdx,
              reason: '${spec.slug} example index $exIdx',
            );
            expect(ex.id, isNotEmpty, reason: '${spec.slug}[$exIdx]');
            expect(seenIds.add(ex.id), isTrue, reason: 'Duplicate id ${ex.id}');
            expect(ex.title, isNotEmpty, reason: '${spec.slug}:${ex.id}');
            expect(ex.description, isNotEmpty, reason: '${spec.slug}:${ex.id}');
            expect(ex.codeSnippet, isNotEmpty, reason: '${spec.slug}:${ex.id}');
          }

          // Verify lookup via global BuiChartRegistry.bySlug.
          expect(BuiChartRegistry.bySlug(canonical.slug), same(spec));
          totalExamples += spec.examples.length;
        }

        expect(totalExamples, 107);
      },
    );

    test(
      'Shewhart movingSigma and GaugeColor / NullSpan math match upstream Rust',
      () {
        final sigma = BuiControlChart.movingSigma(const <double>[
          10.0,
          12.0,
          11.0,
          13.0,
        ]);
        expect(sigma, closeTo((5.0 / 3.0) / 1.128, 1e-9));
        expect(BuiControlChart.movingSigma(const <double>[42.0]), 0.0);

        expect(const BuiTimelineNullSpan.never().bridges(1.0), isFalse);
        expect(const BuiTimelineNullSpan.always().bridges(1e9), isTrue);
        expect(const BuiTimelineNullSpan.threshold(10.0).bridges(8.0), isTrue);
        expect(
          const BuiTimelineNullSpan.threshold(10.0).bridges(12.0),
          isFalse,
        );

        final darkColors = BuiChartColors.dark();
        final steps = BuiThresholds.fallback(darkColors);
        expect(
          const BuiGaugeColor.thresholds().resolveAt(
            value: 40.0,
            index: 0,
            steps: steps,
            range: (0.0, 100.0),
            colors: darkColors,
          ),
          darkColors.good,
        );
        expect(
          const BuiGaugeColor.thresholds().resolveAt(
            value: 90.0,
            index: 0,
            steps: steps,
            range: (0.0, 100.0),
            colors: darkColors,
          ),
          darkColors.bad,
        );
      },
    );
  });

  group(
    'All 9 Widgets: Dark & Light Themes, Empty States, Interactions & Semantics',
    () {
      testWidgets(
        'all 9 chart widgets render empty states cleanly without errors',
        (WidgetTester tester) async {
          final emptyWidgets = <Widget>[
            BuiStateTimeline<int>(
              data: BuiDataset.list(const <int>[]),
              x: (int v) => v.toDouble(),
              rows: <BuiStateRowSpec<int>>[
                BuiStateRowSpec<int>.fromRaw(name: 'a', value: (int v) => v),
              ],
            ),
            BuiBarGauge<int>(
              data: BuiDataset.list(const <int>[]),
              value: (int v) => v.toDouble(),
            ),
            BuiStatusHistory<int>(
              data: BuiDataset.list(const <int>[]),
              x: (int v) => v.toDouble(),
              rows: <BuiStateRowSpec<int>>[
                BuiStateRowSpec<int>.fromRaw(name: 'a', value: (int v) => v),
              ],
            ),
            BuiStat<int>(
              data: BuiDataset.list(const <int>[]),
              value: (int v) => v.toDouble(),
            ),
            BuiGauge<int>(
              data: BuiDataset.list(const <int>[]),
              value: (int v) => v.toDouble(),
            ),
            BuiPareto<int>(
              data: BuiDataset.list(const <int>[]),
              name: (int v) => '$v',
              value: (int v) => v.toDouble(),
            ),
            BuiControlChart<int>(
              data: BuiDataset.list(const <int>[]),
              x: (int v) => v.toDouble(),
              value: (int v) => v.toDouble(),
            ),
            BuiBlandAltman<int>(
              data: BuiDataset.list(const <int>[]),
              a: (int v) => v.toDouble(),
              b: (int v) => v.toDouble(),
            ),
            BuiGantt<int>(
              data: BuiDataset.list(const <int>[]),
              name: (int v) => '$v',
              start: (int v) => v.toDouble(),
              end: (int v) => v + 1.0,
            ),
          ];

          for (final w in emptyWidgets) {
            await tester.pumpWidget(
              _wrapBuiApp(theme: BuiThemeData.dark(), child: w),
            );
            expect(find.text('No data'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        },
      );

      testWidgets(
        'all 9 charts pump in Blender Dark & Blender Light with fullAccessible Semantics',
        (WidgetTester tester) async {
          final specs = buildTimelinesGaugesQualityCharts();
          const expectedSemanticLabels = <String, String>{
            'state-timeline': 'State timeline',
            'bar-gauge': 'Bar gauge',
            'status-history': 'Status history',
            'stat': 'Stat',
            'gauge': 'Gauge',
            'pareto': 'Pareto chart',
            'control-chart': 'Control chart',
            'bland-altman': 'Bland-Altman plot',
            'gantt': 'Gantt chart',
          };

          for (final spec in specs) {
            for (final theme in <BuiThemeData>[
              BuiThemeData.dark(),
              BuiThemeData.light(),
            ]) {
              final semanticsHandle = tester.ensureSemantics();
              await tester.pumpWidget(
                _wrapBuiApp(
                  theme: theme,
                  focusMode: BuiFocusMode.fullAccessible,
                  child: KeyedSubtree(
                    key: ValueKey<String>('${spec.slug}-${theme.isDark}'),
                    child: Builder(
                      builder: (BuildContext ctx) => spec.buildHero(ctx),
                    ),
                  ),
                ),
              );
              await tester.pump();
              expect(tester.takeException(), isNull, reason: spec.slug);

              final expectedLabel = expectedSemanticLabels[spec.slug]!;
              expect(
                find.bySemanticsLabel(expectedLabel),
                findsOneWidget,
                reason: '${spec.slug} semantics in isDark=${theme.isDark}',
              );

              // Verify keyboard Tab focus ring and ArrowRight stepping do not throw.
              await tester.sendKeyEvent(LogicalKeyboardKey.tab);
              await tester.pump();
              await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
              await tester.pump();
              expect(tester.takeException(), isNull, reason: spec.slug);
              semanticsHandle.dispose();
            }
          }
        },
      );

      testWidgets(
        'hover tooltips, pagination, legend toggle, and live ValueNotifier updates work',
        (WidgetTester tester) async {
          // 1. StateTimeline pagination (`8:pages`).
          final timelineSpec = BuiChartRegistry.bySlug('state-timeline')!;
          final pagesEx = timelineSpec.examples.firstWhere(
            (BuiChartExample e) => e.id == 'pages',
          );
          await tester.pumpWidget(
            _wrapBuiApp(
              theme: BuiThemeData.dark(),
              child: Builder(
                builder: (BuildContext ctx) => pagesEx.builder(ctx),
              ),
            ),
          );
          expect(find.text('1 / 2'), findsOneWidget);
          await tester.tap(find.bySemanticsLabel('Next page'));
          await tester.pump();
          expect(find.text('2 / 2'), findsOneWidget);

          // 2. BarGauge interactive legend (`13:with_legend`).
          final barSpec = BuiChartRegistry.bySlug('bar-gauge')!;
          final legendEx = barSpec.examples.firstWhere(
            (BuiChartExample e) => e.id == 'with_legend',
          );
          await tester.pumpWidget(
            _wrapBuiApp(
              theme: BuiThemeData.dark(),
              child: Builder(
                builder: (BuildContext ctx) => legendEx.builder(ctx),
              ),
            ),
          );
          expect(find.text('api'), findsOneWidget);
          await tester.tap(find.text('api'));
          await tester.pump();
          expect(tester.takeException(), isNull);

          // 3. Pareto hover tooltip & reactive ValueNotifier update.
          final notifier = ValueNotifier<List<(String, double)>>(
            <(String, double)>[
              ('Scratches', 120.0),
              ('Dents', 50.0),
              ('Labels', 30.0),
            ],
          );
          addTearDown(notifier.dispose);

          await tester.pumpWidget(
            _wrapBuiApp(
              theme: BuiThemeData.dark(),
              child: BuiPareto<(String, double)>(
                data: BuiDataset.listenable(notifier),
                name: ((String, double) r) => r.$1,
                value: ((String, double) r) => r.$2,
                showValues: true,
              ),
            ),
          );

          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          addTearDown(mouse.removePointer);
          await mouse.addPointer(location: Offset.zero);
          await tester.pump();
          await mouse.moveTo(
            tester.getCenter(find.byType(BuiPareto<(String, double)>)),
          );
          await tester.pump();
          expect(find.text('Cumulative %'), findsWidgets);

          notifier.value = <(String, double)>[
            ('Thermal', 200.0),
            ('Solder', 80.0),
          ];
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    },
  );

  group('All 107 Runnable Examples Smoke & Reseed Suite', () {
    testWidgets('pumps all 107 examples at seed 0 and seed 7 with zero errors', (
      WidgetTester tester,
    ) async {
      final specs = buildTimelinesGaugesQualityCharts();
      var executedCount = 0;

      for (final spec in specs) {
        for (final ex in spec.examples) {
          for (final seed in const <int>[0, 7]) {
            await tester.pumpWidget(
              _wrapBuiApp(
                theme: BuiThemeData.dark(),
                size: Size(620, ex.defaultHeight),
                child: Builder(
                  builder: (BuildContext ctx) => ex.builder(ctx, seed: seed),
                ),
              ),
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason:
                  'Failed pumping ${spec.slug} example ${ex.index}:${ex.id} (seed=$seed)',
            );
          }
          executedCount++;
        }
      }

      expect(executedCount, 107);
    });
  });

  group('Slice 3 Preview Sheet (1280x800 Dark Theme)', () {
    testWidgets('renders 9-panel 1280x800 Dark-theme preview sheet cleanly', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final boundaryKey = GlobalKey();
      final theme = BuiThemeData.dark();

      Widget card(String title, String badge, Widget chart) {
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF282828),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFF3D3D3D)),
          ),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: BuiTypography.fontFamily,
                        package: BuiTypography.fontPackage,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFE6E6E6),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF383838),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        fontFamily: BuiTypography.fontFamily,
                        package: BuiTypography.fontPackage,
                        fontSize: 10,
                        color: Color(0xFFA6ADC8),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(child: chart),
            ],
          ),
        );
      }

      BuiChartExample pickEx(String slug, String id) => BuiChartRegistry.bySlug(
        slug,
      )!.examples.firstWhere((BuiChartExample e) => e.id == id);

      await tester.pumpWidget(
        BuiApp(
          theme: theme,
          home: RepaintBoundary(
            key: boundaryKey,
            child: Container(
              width: 1280,
              height: 800,
              color: const Color(0xFF1D1D1D),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: <Widget>[
                        Text(
                          'BUI Charts · Slice 3 — Timelines, Gauges, KPIs & Quality',
                          style: TextStyle(
                            fontFamily: BuiTypography.fontFamily,
                            package: BuiTypography.fontPackage,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF0F0F0),
                          ),
                        ),
                        Spacer(),
                        Text(
                          '9 Charts · 107 Runnable Examples · Blender Dark',
                          style: TextStyle(
                            fontFamily: BuiTypography.fontFamily,
                            package: BuiTypography.fontPackage,
                            fontSize: 12,
                            color: Color(0xFF9CA0B0),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Builder(
                      builder: (BuildContext ctx) => Column(
                        children: <Widget>[
                          Expanded(
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: card(
                                    'State Timeline',
                                    '#5 · 14 ex',
                                    pickEx(
                                      'state-timeline',
                                      'service_status',
                                    ).builder(ctx),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: card(
                                    'Bar Gauge (Retro LCD)',
                                    '#7 · 14 ex',
                                    pickEx(
                                      'bar-gauge',
                                      'retro_lcd',
                                    ).builder(ctx),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: card(
                                    'Status History',
                                    '#10 · 12 ex',
                                    pickEx(
                                      'status-history',
                                      'service_checks',
                                    ).builder(ctx),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: card(
                                    'Stat KPIs',
                                    '#11 · 14 ex',
                                    pickEx('stat', 'grid').builder(ctx),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: card(
                                    'Gauge (Effects & Glow)',
                                    '#12 · 13 ex',
                                    pickEx('gauge', 'effects').builder(ctx),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: card(
                                    'Pareto (80/20 Vital Few)',
                                    '#20 · 10 ex',
                                    pickEx('pareto', 'values').builder(ctx),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: card(
                                    'Shewhart Control Chart',
                                    '#22 · 10 ex',
                                    pickEx(
                                      'control-chart',
                                      'shifted',
                                    ).builder(ctx),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: card(
                                    'Bland-Altman Agreement',
                                    '#23 · 10 ex',
                                    pickEx(
                                      'bland-altman',
                                      'pressure',
                                    ).builder(ctx),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: card(
                                    'Gantt Project Schedule',
                                    '#45 · 10 ex',
                                    pickEx('gantt', 'project').builder(ctx),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final screenshotPath = Platform.environment['SLICE3_SCREENSHOT_PATH'];
      if (screenshotPath != null && screenshotPath.isNotEmpty) {
        final renderObject =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        late ui.Image image;
        await tester.runAsync(() async {
          image = await renderObject.toImage(pixelRatio: 1.0);
          final byteData = await image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          expect(byteData, isNotNull);
          final outFile = File(screenshotPath);
          outFile.parent.createSync(recursive: true);
          outFile.writeAsBytesSync(byteData!.buffer.asUint8List());
          image.dispose();
        });
      }
    });
  });
}
