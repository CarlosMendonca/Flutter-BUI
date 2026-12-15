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
import 'package:flutter_bui_charts/src/families/profiling_traces_flows/profiling_traces_flows_registry.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadInterFontIfAvailable() async {
  final candidates = <String>[
    '../flutter_bui/assets/fonts/InterVariable.ttf',
    'flutter-bui/packages/flutter_bui/assets/fonts/InterVariable.ttf',
  ];
  Uint8List? fontBytes;
  for (final path in candidates) {
    final file = File(path);
    if (file.existsSync()) {
      fontBytes = file.readAsBytesSync();
      break;
    }
  }
  if (fontBytes == null) return;
  final byteData = ByteData.sublistView(fontBytes);
  for (final family in const <String>[
    'InterVariable',
    'packages/flutter_bui/InterVariable',
  ]) {
    final loader = FontLoader(family)
      ..addFont(Future<ByteData>.value(byteData));
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    await _loadInterFontIfAvailable();
  });

  group('Slice 4 Registry & Canonical Metadata (10 charts, 116 examples)', () {
    test(
      'matches kBuiCanonicalChartIndex and exposes complete docs & examples',
      () {
        final specs = buildProfilingTracesFlowsCharts();
        final expectedMeta = kBuiCanonicalChartIndex
            .where(
              (BuiCanonicalChartMeta m) =>
                  m.sliceOwner == 'profiling_traces_flows',
            )
            .toList(growable: false);

        expect(specs.length, 10);
        expect(expectedMeta.length, 10);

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
          expect(
            spec.examples.length,
            meta.expectedExampleCount,
            reason: 'Example count mismatch on ${spec.slug}',
          );
          expect(spec.doc, isNotNull, reason: 'Missing doc on ${spec.slug}');
          expect(spec.doc!.tagline, isNotEmpty);
          expect(spec.doc!.summary, isNotEmpty);
          expect(spec.doc!.useWhen, isNotEmpty);
          expect(spec.doc!.avoidWhen, isNotEmpty);
          expect(spec.doc!.reading, isNotEmpty);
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
          totalExamples += spec.examples.length;
        }

        expect(totalExamples, 116);

        // Verify BuiChartRegistry picks up all 10 Slice 4 charts.
        for (final spec in specs) {
          expect(BuiChartRegistry.bySlug(spec.slug)?.order, spec.order);
        }
      },
    );
  });

  group('Profile, Trace & NodeGraph Data Models', () {
    test('BuiProfile parses folded stacks, nested sets, and diffs', () {
      final before = BuiProfile.fromFolded(
        'main;parse;lex 60\nmain;render 40\n',
      );
      final after = BuiProfile.fromFolded(
        'main;parse;lex 120\nmain;render 30\n',
      );
      expect(before.isEmpty, isFalse);
      expect(before.isDiff, isFalse);

      final diff = BuiProfile.diff(before, after);
      expect(diff.isEmpty, isFalse);
      expect(diff.isDiff, isTrue);

      final nested = BuiProfile.fromNestedSet(
        const <(int, String, double, double)>[
          (0, 'total', 100, 0),
          (1, 'main', 100, 10),
          (2, 'work', 90, 90),
        ],
      );
      expect(nested.isEmpty, isFalse);
      expect(const BuiProfile.empty().isEmpty, isTrue);
    });

    test(
      'BuiTrace builds span trees, critical path, filters, Jaeger & OTLP JSON',
      () {
        const t0 = 1729000000000000;
        final trace = BuiTrace.fromSpans(<BuiSpanRow>[
          const BuiSpanRow(
            'dropped',
            'svc',
            'zero-start',
          ).withStart(0).withDuration(50),
          const BuiSpanRow('root', 'frontend', 'GET /checkout')
              .withStart(t0)
              .withDuration(500000)
              .withTag('http.request.method', 'GET')
              .withTag('http.response.status_code', 500)
              .withTag('dup', 'x')
              .withTag('dup', 'x'),
          const BuiSpanRow('db', 'postgres', 'SELECT')
              .withParent('root')
              .withStart(t0 + 50000)
              .withDuration(300000)
              .withStatus(BuiSpanStatus.error)
              .withStatusMessage('timeout'),
          const BuiSpanRow(
            'db',
            'postgres',
            'RETRY',
          ).withParent('root').withStart(t0 + 360000).withDuration(80000),
          const BuiSpanRow('async', 'kafka', 'publish')
              .withReference(const BuiSpanReference('t1', 'root'))
              .withStart(t0 + 450000)
              .withDuration(40000),
        ]);

        // Zero-start span dropped; duplicate 'db' renamed to 'db_1'.
        expect(trace.spans.length, 4);
        expect(
          trace.spans.map((BuiProcessedSpan s) => s.spanId),
          contains('db_1'),
        );
        expect(trace.spans.first.warnings.single, contains('Duplicate tag'));
        expect(trace.header.method, 'GET');
        expect(trace.header.statusCode, 500);

        // Critical path includes root, db, db_1, but NOT FOLLOWS_FROM reference 'async'.
        final asyncIdx = trace.spans
            .firstWhere((BuiProcessedSpan s) => s.spanId == 'async')
            .index;
        expect(trace.criticalSpanIndices, contains(0));
        expect(trace.criticalSpanIndices, isNot(contains(asyncIdx)));

        final errFilter = const BuiSpanFilters()
            .withTag('status', BuiSpanFilterOp.eq, 'error')
            .withDuration(BuiSpanFilterOp.ge, '100ms');
        expect(errFilter.matchesSpan(trace.spans[1], trace), isTrue);
        expect(errFilter.matchesSpan(trace.spans[0], trace), isFalse);

        const jaeger =
            '{"data":[{"traceID":"t1","spans":[{"traceID":"t1","spanID":"s1","operationName":"op","references":[],"startTime":1729000000000000,"duration":5000,"tags":[{"key":"span.kind","value":"server"}],"logs":[],"processID":"p1"}],"processes":{"p1":{"serviceName":"api","tags":[]}}}]}';
        final parsedJaeger = BuiTrace.fromJaegerJson(jaeger);
        expect(parsedJaeger.spans.length, 1);
        expect(parsedJaeger.services.single, 'api');

        const otlp =
            '{"resourceSpans":[{"resource":{"attributes":[{"key":"service.name","value":{"stringValue":"auth"}}]},"scopeSpans":[{"scope":{"name":"otel"},"spans":[{"traceId":"t2","spanId":"a1","name":"Verify","kind":2,"startTimeUnixNano":"1729000000000000000","endTimeUnixNano":"1729000000050000000","attributes":[],"status":{"code":1}}]}]}]}';
        final parsedOtlp = BuiTrace.fromOtlpJson(otlp);
        expect(parsedOtlp.spans.length, 1);
        expect(parsedOtlp.services.single, 'auth');
      },
    );

    test(
      'BuiNodeGraphNode and BuiNodeGraphEdge coexist with flutter_bui BuiGraphNode',
      () {
        // Ensures zero symbol collision when both flutter_bui and flutter_bui_charts are imported.
        const buiEditorNode = BuiGraphNode(
          id: '1',
          title: 'Shader',
          position: Offset.zero,
        );
        final chartNode = const BuiNodeGraphNode('payments')
            .withSubTitle('service')
            .withMainStat(125.0)
            .withArcs(const <double>[0.95, 0.05]);
        final chartEdge = const BuiNodeGraphEdge(
          'gateway',
          'payments',
        ).withMainStat(14.2).withDashed(true);

        expect(buiEditorNode.title, 'Shader');
        expect(chartNode.title, 'payments');
        expect(chartEdge.id, 'gateway->payments');

        final formats = const BuiNodeGraphStatFormats()
            .withNodeMain((double v) => '${v.round()} rps')
            .withEdgeMain((double v) => '${v.toStringAsFixed(1)} ms');
        expect(
          formats.formatStat(chartNode.mainStat, formats.nodeMain),
          '125 rps',
        );
        expect(
          formats.formatStat(chartEdge.mainStat, formats.edgeMain),
          '14.2 ms',
        );
      },
    );
  });

  group('Widget Rendering (Dark & Light Themes, Semantics, Interactions)', () {
    testWidgets(
      'all 10 Slice 4 hero charts build & paint in Dark & Light with Semantics',
      (WidgetTester tester) async {
        final specs = buildProfilingTracesFlowsCharts();
        for (final theme in <BuiThemeData>[
          BuiThemeData.dark(),
          BuiThemeData.light(),
        ]) {
          for (final spec in specs) {
            await tester.pumpWidget(
              BuiApp(
                theme: theme,
                focusMode: BuiFocusMode.fullAccessible,
                home: SizedBox(
                  width: 960,
                  height: 540,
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
              reason: 'Hero failed for ${spec.slug} (isDark=${theme.isDark})',
            );
            expect(
              find.bySemanticsLabel(RegExp('^${RegExp.escape(spec.name)}')),
              findsWidgets,
              reason: 'Missing Semantics label "${spec.name}" on ${spec.slug}',
            );
          }
        }
      },
    );

    testWidgets(
      'all 116 runnable examples build & paint cleanly across seeds 0 & 7',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(960, 600));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final specs = buildProfilingTracesFlowsCharts();
        var verifiedCount = 0;

        for (final spec in specs) {
          for (final example in spec.examples) {
            for (final seed in const <int>[0, 7]) {
              await tester.pumpWidget(
                BuiApp(
                  theme: BuiThemeData.dark(),
                  home: SizedBox(
                    width: 900,
                    height: 520,
                    child: Builder(
                      builder: (BuildContext context) =>
                          example.builder(context, seed: seed),
                    ),
                  ),
                ),
              );
              await tester.pump();
              expect(
                tester.takeException(),
                isNull,
                reason:
                    'Exception in ${spec.slug} example ${example.index}:${example.id} (seed=$seed)',
              );
            }
            verifiedCount++;
          }
        }
        expect(verifiedCount, 116);
      },
    );

    testWidgets(
      'BuiFlameGraph, BuiTraces, BuiNodeGraph & Flow interactive controls work',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1000, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // 1. FlameGraph pane switching & click menu.
        final profile = BuiProfile.fromFolded(
          'main;server;handler;query 240\nmain;server;handler;encode 120\n',
        );
        await tester.pumpWidget(
          BuiApp(
            theme: BuiThemeData.dark(),
            home: SizedBox(
              width: 960,
              height: 480,
              child: BuiFlameGraph(data: profile),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Call Tree'), findsWidgets);
        await tester.tap(find.text('Call Tree').first);
        await tester.pump();
        expect(tester.takeException(), isNull);

        // 2. Traces filter toggles, Go-to-span error jump & minimap drag zoom.
        final tracesSpec = buildProfilingTracesFlowsCharts().firstWhere(
          (BuiChartSpec s) => s.slug == 'traces',
        );
        await tester.pumpWidget(
          BuiApp(
            theme: BuiThemeData.dark(),
            home: SizedBox(
              width: 960,
              height: 560,
              child: Builder(
                builder: (BuildContext ctx) => tracesSpec.buildHero(ctx),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Critical path'), findsOneWidget);
        await tester.tap(find.text('Critical path'));
        await tester.pump();
        expect(find.text('Go to span'), findsOneWidget);
        await tester.tap(find.text('Go to span'));
        await tester.pump();
        expect(find.textContaining('Span ID: payment-db'), findsOneWidget);

        // 3. NodeGraph layout switching & nodeLimit exploration marker click.
        final nodes = <BuiNodeGraphNode>[
          for (var i = 0; i < 12; i++)
            BuiNodeGraphNode(
              'svc-$i',
            ).withMainStat('${10 + i} rps').withArcs(const <double>[0.9, 0.1]),
        ];
        final edges = <BuiNodeGraphEdge>[
          for (var i = 0; i < 11; i++)
            BuiNodeGraphEdge('svc-$i', 'svc-${i + 1}'),
        ];
        await tester.pumpWidget(
          BuiApp(
            theme: BuiThemeData.dark(),
            home: SizedBox(
              width: 900,
              height: 480,
              child: BuiNodeGraph(
                nodes: nodes,
                edges: edges,
                nodeLimit: 5,
                arcs: const <BuiNodeGraphArcSection>[
                  BuiNodeGraphArcSection('ok', Color(0xFF40A02B)),
                  BuiNodeGraphArcSection('err', Color(0xFFD20F39)),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Force'));
        await tester.pump();
        await tester.tap(find.text('Grid'));
        await tester.pump();
        await tester.tap(find.text('+'));
        await tester.pump();
        expect(find.text('Reset'), findsOneWidget);
        await tester.tap(find.text('Reset'));
        await tester.pump();

        // 4. Sankey hover tooltip.
        final sankeySpec = buildProfilingTracesFlowsCharts().firstWhere(
          (BuiChartSpec s) => s.slug == 'sankey',
        );
        await tester.pumpWidget(
          BuiApp(
            theme: BuiThemeData.dark(),
            home: SizedBox(
              width: 800,
              height: 420,
              child: Builder(
                builder: (BuildContext ctx) => sankeySpec.buildHero(ctx),
              ),
            ),
          ),
        );
        await tester.pump();
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);
        await tester.pump();
        await mouse.moveTo(const Offset(400, 210));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('renders 1280x800 Dark-theme Slice 4 showcase preview sheet', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.binding.setSurfaceSize(null);
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final boundaryKey = GlobalKey();
      final specs = buildProfilingTracesFlowsCharts();
      final flameSpec = specs.firstWhere(
        (BuiChartSpec s) => s.slug == 'flame-graph',
      );
      final tracesSpec = specs.firstWhere(
        (BuiChartSpec s) => s.slug == 'traces',
      );
      final nodeSpec = specs.firstWhere(
        (BuiChartSpec s) => s.slug == 'node-graph',
      );
      final sankeySpec = specs.firstWhere(
        (BuiChartSpec s) => s.slug == 'sankey',
      );

      Widget panel(
        String title,
        String subtitle,
        Widget chart,
        BuiThemeData dark,
      ) {
        return Container(
          decoration: BoxDecoration(
            color: dark.regionBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: dark.text.withValues(alpha: 0.16)),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'InterVariable',
                      package: 'flutter_bui',
                      color: dark.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'InterVariable',
                        package: 'flutter_bui',
                        color: dark.text.withValues(alpha: 0.62),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(child: chart),
            ],
          ),
        );
      }

      final dark = BuiThemeData.dark();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: BuiApp(
            theme: dark,
            home: Container(
              width: 1280,
              height: 800,
              color: const Color(0xFF181818),
              padding: const EdgeInsets.all(12),
              child: Builder(
                builder: (BuildContext ctx) => Column(
                  children: <Widget>[
                    Expanded(
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: panel(
                              'Flame Graph (CPU Profile)',
                              '#6 BuiFlameGraph · Folded Stack Skyline + Search',
                              flameSpec.examples[2].builder(ctx),
                              dark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: panel(
                              'Distributed Traces',
                              '#14 BuiTraces · Waterfall + Minimap + Error Alert',
                              tracesSpec.examples[0].builder(ctx),
                              dark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: panel(
                              'Service Node Graph',
                              '#15 BuiNodeGraph · Layered Topology + Health Arcs',
                              nodeSpec.examples[0].builder(ctx),
                              dark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: panel(
                              'Sankey Energy Flows',
                              '#46 BuiSankey · Conserved Multi-Stage Ribbons',
                              sankeySpec.examples[0].builder(ctx),
                              dark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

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
      expect(pngBytes!.length, greaterThan(10000));

      final outPath = Platform.environment['BUI_SCREENSHOT_PATH'];
      if (outPath != null && outPath.isNotEmpty) {
        final outFile = File(outPath);
        outFile.parent.createSync(recursive: true);
        outFile.writeAsBytesSync(pngBytes);
      }
    });
  });
}
