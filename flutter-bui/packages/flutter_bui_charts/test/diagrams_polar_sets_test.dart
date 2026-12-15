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
import 'package:flutter_bui_charts/src/families/diagrams_polar_sets/diagrams_polar_sets_registry.dart';
import 'package:flutter_test/flutter_test.dart';

const String _kPreviewOut = String.fromEnvironment('BUI_PREVIEW_OUT');

const List<String> _kExpectedSlugs = <String>[
  'venn',
  'upset',
  'warped-waffle',
  'word-cloud',
  'chord-diagram',
  'circos',
  'arc-diagram',
  'sunburst',
  'spider',
  'nightingale-rose',
  'parallel-coordinates',
  'radiation-pattern',
  'sequence-logo',
];

Widget _buildPreviewCard({
  required BuiThemeData theme,
  required BuiMetrics metrics,
  required BuiChartSpec spec,
}) {
  final frame = BuiChartFrameColors.fromBuiTheme(theme);
  final titleStyle = BuiTypography.style(
    metrics: metrics,
    color: frame.foreground,
    fontSizeOverride: 11.0,
  ).copyWith(fontWeight: FontWeight.w600);
  final tagStyle = BuiTypography.style(
    metrics: metrics,
    color: frame.mutedForeground,
    fontSizeOverride: 9.5,
  );

  return DecoratedBox(
    decoration: BoxDecoration(
      color: theme.regular.inner.withValues(alpha: 0.42),
      border: Border.all(color: frame.border),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '#${spec.order}  ${spec.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
              ),
              Text('<${spec.tag}>', style: tagStyle),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Builder(builder: (BuildContext ctx) => spec.buildHero(ctx)),
          ),
        ],
      ),
    ),
  );
}

Widget _buildSlice6PreviewSheet({
  required GlobalKey boundaryKey,
  required BuiThemeData theme,
  required List<BuiChartSpec> specs,
}) {
  final metrics = BuiMetrics();
  final frame = BuiChartFrameColors.fromBuiTheme(theme);
  final headerTitle = BuiTypography.style(
    metrics: metrics,
    color: frame.foreground,
    fontSizeOverride: 13.0,
  ).copyWith(fontWeight: FontWeight.w700);
  final headerSub = BuiTypography.style(
    metrics: metrics,
    color: frame.mutedForeground,
    fontSizeOverride: 11.0,
  );

  List<Widget> buildRow(List<BuiChartSpec> rowSpecs) {
    return <Widget>[
      for (var i = 0; i < rowSpecs.length; i++) ...<Widget>[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: _buildPreviewCard(
            theme: theme,
            metrics: metrics,
            spec: rowSpecs[i],
          ),
        ),
      ],
    ];
  }

  return BuiApp(
    theme: theme,
    scale: 1.0,
    animationsEnabled: false,
    home: Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: boundaryKey,
        child: ColoredBox(
          color: frame.background,
          child: SizedBox(
            width: 1280,
            height: 800,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(
                    height: 26,
                    child: Row(
                      children: <Widget>[
                        Text(
                          'BUI Charts · Slice 6 (diagrams_polar_sets)',
                          style: headerTitle,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '13 Charts · 130 Live Seeded Examples · Blender Dark',
                          style: headerSub,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(child: Row(children: buildRow(specs.sublist(0, 4)))),
                  const SizedBox(height: 8),
                  Expanded(child: Row(children: buildRow(specs.sublist(4, 8)))),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Row(children: buildRow(specs.sublist(8, 13))),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    BuiChartRegistry.invalidateCache();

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
  });

  group('Slice 6 (diagrams_polar_sets) Canonical Catalog & Docs', () {
    test(
      'registers all 13 charts and 130 examples matching canonical metadata 1:1',
      () {
        final sliceSpecs = buildDiagramsPolarSetsCharts();
        expect(sliceSpecs.length, 13);

        final canonicalSlice = kBuiCanonicalChartIndex
            .where(
              (BuiCanonicalChartMeta m) =>
                  m.sliceOwner == 'diagrams_polar_sets',
            )
            .toList();
        expect(canonicalSlice.length, 13);
        expect(
          sliceSpecs.map((BuiChartSpec s) => s.slug).toList(),
          _kExpectedSlugs,
        );

        var totalExamples = 0;
        for (var i = 0; i < canonicalSlice.length; i++) {
          final expected = canonicalSlice[i];
          final spec = sliceSpecs[i];

          expect(
            spec.order,
            expected.order,
            reason: 'order for ${expected.slug}',
          );
          expect(spec.slug, expected.slug);
          expect(spec.name, expected.name);
          expect(spec.tag, expected.tag);
          expect(spec.dartClassName, expected.dartClassName);
          expect(spec.group, expected.group);
          expect(spec.family, expected.family);
          expect(spec.blurb, expected.blurb);
          expect(spec.examples.length, expected.expectedExampleCount);
          expect(spec.examples.length, 10);

          // Registered in central BuiChartRegistry.
          expect(
            BuiChartRegistry.bySlug(spec.slug)?.dartClassName,
            spec.dartClassName,
          );

          // Full editorial documentation metadata populated from upstream specs.
          expect(spec.doc, isNotNull, reason: 'doc missing for ${spec.slug}');
          expect(spec.doc!.tagline, isNotEmpty);
          expect(spec.doc!.summary, isNotEmpty);
          expect(spec.doc!.anatomy, isNotEmpty);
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
            expect(seenIds.add(ex.id), isTrue, reason: 'duplicate id ${ex.id}');
            expect(ex.title, isNotEmpty);
            expect(ex.description, isNotEmpty);
            expect(ex.codeSnippet, isNotEmpty);
          }
          totalExamples += spec.examples.length;
        }

        expect(totalExamples, 130);
      },
    );
  });

  group('Dark & Light Themes, Semantics, and Empty States', () {
    testWidgets(
      'pumps all 13 charts in Blender Dark and Light themes with Semantics labels',
      (WidgetTester tester) async {
        final sliceSpecs = buildDiagramsPolarSetsCharts();
        for (final theme in <BuiThemeData>[
          BuiThemeData.dark(),
          BuiThemeData.light(),
        ]) {
          for (final spec in sliceSpecs) {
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
              reason: '${spec.slug} failed in isDark=${theme.isDark}',
            );
          }
        }

        // Verify explicit Semantics labels on direct widget instantiations.
        await tester.pumpWidget(
          BuiApp(
            theme: BuiThemeData.dark(),
            focusMode: BuiFocusMode.fullAccessible,
            home: Column(
              children: <Widget>[
                SizedBox(
                  height: 120,
                  child: BuiVenn<(String, double)>(
                    semanticLabel: 'Venn Accessibility Check',
                    data: BuiDataset<(String, double)>.list(
                      const <(String, double)>[
                        ('A', 20),
                        ('B', 30),
                        ('A&B', 10),
                      ],
                    ),
                    sets: ((String, double) r) => r.$1,
                    value: ((String, double) r) => r.$2,
                  ),
                ),
                SizedBox(
                  height: 120,
                  child: BuiSpider<(String, List<double>)>(
                    semanticLabel: 'Spider Accessibility Check',
                    data: BuiDataset<(String, List<double>)>.list(
                      const <(String, List<double>)>[
                        ('Alpha', <double>[80, 60, 90]),
                      ],
                    ),
                    axes: const <String>['CPU', 'RAM', 'Disk'],
                    name: ((String, List<double>) r) => r.$1,
                    value: ((String, List<double>) r, int i) => r.$2[i],
                  ),
                ),
                SizedBox(
                  height: 120,
                  child: BuiSequenceLogo<String>(
                    semanticLabel: 'Logo Accessibility Check',
                    data: BuiDataset<String>.list(const <String>[
                      'ACGT',
                      'ACGA',
                      'ACGT',
                    ]),
                    sequence: (String s) => s,
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          find.bySemanticsLabel('Venn Accessibility Check'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('Spider Accessibility Check'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('Logo Accessibility Check'),
          findsOneWidget,
        );
      },
    );

    testWidgets('renders clean No data empty states across chart types', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        BuiApp(
          theme: BuiThemeData.dark(),
          home: Column(
            children: <Widget>[
              Expanded(
                child: BuiVenn<String>(
                  data: BuiDataset<String>.list(const <String>[]),
                  sets: (String s) => s,
                ),
              ),
              const Expanded(
                child: BuiChordDiagram(names: <String>[], matrix: <double>[]),
              ),
              Expanded(
                child: BuiSpider<String>(
                  data: BuiDataset<String>.list(const <String>[]),
                  axes: const <String>['A', 'B', 'C'],
                  name: (String s) => s,
                  value: (String _, int _) => 0,
                ),
              ),
              Expanded(
                child: BuiSequenceLogo<String>(
                  data: BuiDataset<String>.list(const <String>[]),
                  sequence: (String s) => s,
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('No data'), findsNWidgets(4));
    });
  });

  group('All 130 Runnable Examples & Reseeding', () {
    testWidgets(
      'builds and paints all 130 examples cleanly at seed 0 and shuffled seed 7',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final sliceSpecs = buildDiagramsPolarSetsCharts();
        var pumpedCount = 0;

        for (final spec in sliceSpecs) {
          for (final ex in spec.examples) {
            for (final seed in const <int>[0, 7]) {
              await tester.pumpWidget(
                BuiApp(
                  theme: BuiThemeData.dark(),
                  animationsEnabled: false,
                  home: Center(
                    child: SizedBox(
                      width: 620,
                      height: ex.defaultHeight,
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
                reason: '${spec.slug}/${ex.id} failed at seed=$seed',
              );
            }
            pumpedCount++;
          }
        }

        expect(pumpedCount, 130);
      },
    );
  });

  group('Interactive Drill-Down, Tooltips, Legend & Keyboard', () {
    testWidgets(
      'BuiSunburst supports click-to-focus subtree drill-down and center click to ascend',
      (WidgetTester tester) async {
        final ctrl = BuiChartInteractionController();
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          BuiApp(
            theme: BuiThemeData.dark(),
            home: Center(
              child: SizedBox(
                width: 400,
                height: 400,
                child: BuiSunburst<(String, double)>(
                  controller: ctrl,
                  root: 'repo',
                  data: BuiDataset<(String, double)>.list(
                    const <(String, double)>[
                      ('src/core', 600),
                      ('src/ui', 400),
                      ('docs/guide', 200),
                    ],
                  ),
                  path: ((String, double) r) => r.$1,
                  value: ((String, double) r) => r.$2,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // Initially focused on root (node 0 = 'repo', total = 1200).
        expect(ctrl.focusedIndex, isNull);

        // Tap inside the first-ring 'src' wedge (top-right quadrant at radius ~85px).
        final sunburstBox = find.byType(BuiSunburst<(String, double)>);
        final center = tester.getCenter(sunburstBox);
        await tester.tapAt(center + const Offset(60, -55));
        await tester.pump();

        // Verify Sunburst drilled down into 'src' (node 1).
        expect(ctrl.focusedIndex, 1);

        // Hover over center hole and tap to ascend back to 'repo' (node 0).
        await tester.tapAt(center);
        await tester.pump();
        expect(ctrl.focusedIndex, 0);
      },
    );

    testWidgets(
      'hover tooltips, legend isolation, and keyboard stepping work across polar & parallel charts',
      (WidgetTester tester) async {
        final spiderCtrl = BuiChartInteractionController();
        final parallelCtrl = BuiChartInteractionController();
        addTearDown(spiderCtrl.dispose);
        addTearDown(parallelCtrl.dispose);

        await tester.pumpWidget(
          BuiApp(
            theme: BuiThemeData.dark(),
            focusMode: BuiFocusMode.fullAccessible,
            home: Column(
              children: <Widget>[
                SizedBox(
                  width: 500,
                  height: 280,
                  child: BuiSpider<(String, List<double>)>(
                    controller: spiderCtrl,
                    data: BuiDataset<(String, List<double>)>.list(
                      const <(String, List<double>)>[
                        ('Ava', <double>[88, 72, 64, 91]),
                        ('Ben', <double>[65, 90, 85, 60]),
                      ],
                    ),
                    axes: const <String>[
                      'Pace',
                      'Shooting',
                      'Passing',
                      'Dribbling',
                    ],
                    name: ((String, List<double>) r) => r.$1,
                    value: ((String, List<double>) r, int i) => r.$2[i],
                    max: 100.0,
                  ),
                ),
                SizedBox(
                  width: 500,
                  height: 260,
                  child: BuiParallelCoordinates<(String, List<double>, String)>(
                    controller: parallelCtrl,
                    data: BuiDataset<(String, List<double>, String)>.list(
                      const <(String, List<double>, String)>[
                        ('Setosa #1', <double>[5.0, 3.4, 1.5], 'Setosa'),
                        ('Virginica #1', <double>[6.6, 3.0, 5.6], 'Virginica'),
                      ],
                    ),
                    axes: const <String>['Sepal L', 'Sepal W', 'Petal L'],
                    name: ((String, List<double>, String) r) => r.$1,
                    value: ((String, List<double>, String) r, int i) => r.$2[i],
                    group: ((String, List<double>, String) r) => r.$3,
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        // Clicking 'Ava' in Spider legend isolates 'Ava' (hides series 1).
        await tester.tap(find.text('Ava'));
        await tester.pump();
        expect(spiderCtrl.hiddenSeries, <int>{1});

        // Clicking 'Ava' again restores all series.
        await tester.tap(find.text('Ava'));
        await tester.pump();
        expect(spiderCtrl.hiddenSeries, isEmpty);

        // Mouse hover near top spoke of Spider shows 'Pace' tooltip card.
        final gesture = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        addTearDown(gesture.removePointer);
        await gesture.addPointer(location: Offset.zero);
        await tester.pump();

        final spiderCenter = tester.getCenter(
          find.byType(BuiSpider<(String, List<double>)>),
        );
        await gesture.moveTo(spiderCenter + const Offset(0, -40));
        await tester.pump();
        expect(spiderCtrl.tooltipPayload?.title, 'Pace');

        // Focus first chart and step with ArrowRight.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('1280x800 Blender Dark Preview Sheet', () {
    testWidgets(
      'renders full-frame 1280x800 Dark-theme 13-chart sheet cleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final boundaryKey = GlobalKey();
        final specs = buildDiagramsPolarSetsCharts();

        await tester.pumpWidget(
          _buildSlice6PreviewSheet(
            boundaryKey: boundaryKey,
            theme: BuiThemeData.dark(),
            specs: specs,
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        if (_kPreviewOut.isNotEmpty) {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final pngBytes = await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 1.0);
            final byteData = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            image.dispose();
            return byteData!.buffer.asUint8List();
          });
          expect(pngBytes, isNotNull);
          expect(pngBytes!.isNotEmpty, isTrue);
          final outFile = File(_kPreviewOut);
          outFile.parent.createSync(recursive: true);
          outFile.writeAsBytesSync(pngBytes, flush: true);
        }
      },
    );
  });
}
