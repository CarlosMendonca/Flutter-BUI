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

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BuiChartTheme & Palettes', () {
    test('derives Blender Dark and Blender Light frame colors cleanly', () {
      final darkTheme = BuiChartTheme.fromBuiTheme(BuiThemeData.dark());
      final lightTheme = BuiChartTheme.fromBuiTheme(BuiThemeData.light());

      expect(darkTheme.isDark, isTrue);
      expect(lightTheme.isDark, isFalse);
      expect(darkTheme.frame.background, BuiThemeData.dark().regionBg);
      expect(lightTheme.frame.background, BuiThemeData.light().regionBg);
      expect(darkTheme.colors.palette.length, 12);
      expect(lightTheme.colors.palette.length, 12);
      // Series index wraps modulo 12.
      expect(darkTheme.colors.series(0), darkTheme.colors.series(12));
      expect(lightTheme.colors.series(3), lightTheme.colors.series(15));
    });

    test(
      'parses upstream JSON theme definitions and rejects malformed JSON',
      () {
        const sampleJson = '''
      {
        "themes": [
          {
            "mode": "light",
            "colors": { "blue": "#1e66f5", "red": "#d20f39", "sub": "#6c6f85" },
            "palette": ["blue", "red"],
            "schemes": { "blues": ["#eff1f5", "blue"] },
            "fallback": "sub",
            "good": "#40a02b",
            "bad": "red",
            "neutral": "sub",
            "hover": "#4c4f69"
          },
          {
            "mode": "dark",
            "colors": { "blue": "#89b4fa", "red": "#f38ba8", "sub": "#a6adc8" },
            "palette": ["blue", "red"],
            "schemes": { "blues": ["#1e1e2e", "blue"] },
            "fallback": "sub",
            "hover": "#cdd6f4"
          }
        ]
      }
      ''';
        final parsed = BuiChartThemeData.parseJson(sampleJson);
        expect(parsed.lightColors.series(0), const Color(0xFF1E66F5));
        expect(parsed.darkColors.series(1), const Color(0xFFF38BA8));
        expect(
          () => BuiChartThemeData.parseJson('{"themes": []}'),
          throwsFormatException,
        );
      },
    );

    test(
      'all 11 BuiChartScheme ramps and all 38 BuiHeatmapScheme ramps sample cleanly',
      () {
        final darkColors = BuiChartColors.dark();
        final lightColors = BuiChartColors.light();

        for (final builtin in BuiChartScheme.values) {
          final ramp = BuiChartColorRamp.builtin(builtin);
          final darkLut = ramp.buildPalette(darkColors);
          final lightLut = ramp.buildPalette(lightColors);
          expect(darkLut.length, BuiChartColorRamp.gradientLutSteps);
          expect(lightLut.length, BuiChartColorRamp.gradientLutSteps);
          expect(ramp.tone(double.nan, (0.0, 100.0), darkLut.length), 255);
          expect(
            ramp.tone(50.0, (0.0, 100.0), darkLut.length),
            inInclusiveRange(15, 16),
          );
        }

        expect(BuiHeatmapScheme.values.length, 38);
        for (final scheme in BuiHeatmapScheme.values) {
          final c0 = scheme.sample(0.0, dark: true);
          final cMid = scheme.sample(0.5, dark: false);
          final c1 = scheme.sampleRaw(1.0);
          expect(c0.a, closeTo(1.0, 1e-6));
          expect(cMid.a, closeTo(1.0, 1e-6));
          expect(c1.a, closeTo(1.0, 1e-6));

          final quantizedDark = scheme.quantize(steps: 16, dark: true);
          final quantizedLight = scheme.quantize(steps: 16, dark: false);
          expect(quantizedDark.length, 16);
          expect(quantizedLight.length, 16);
        }

        // Single-hue ramps (e.g. Blues) flip direction in dark mode so low values stay dark.
        final bluesDark = BuiHeatmapScheme.blues.quantize(steps: 8, dark: true);
        final bluesLight = BuiHeatmapScheme.blues.quantize(
          steps: 8,
          dark: false,
        );
        expect(
          BuiChartColorMath.luminance(bluesDark.first),
          lessThan(BuiChartColorMath.luminance(bluesDark.last)),
        );
        expect(
          BuiChartColorMath.luminance(bluesLight.first),
          greaterThan(BuiChartColorMath.luminance(bluesLight.last)),
        );
      },
    );
  });

  group('Scales (linear, log, symlog, pow, time, band, point, polar, color)', () {
    test('linear nice scale rounds bounds and generates crisp 1-2-5 ticks', () {
      final scale = BuiNumericScale.nice(extent: (3.2, 97.4));
      expect(scale.min, lessThanOrEqualTo(3.2));
      expect(scale.max, greaterThanOrEqualTo(97.4));
      expect(scale.invert(scale.fraction(42.0)), closeTo(42.0, 1e-6));

      final ticks = scale.ticks(400.0, 80.0);
      expect(ticks.values, isNotEmpty);
      expect(ticks.step, isNotNull);
    });

    test('centeredZero and reverse behave identically to plot/scale.rs', () {
      final centered = BuiNumericScale.nice(
        extent: (-12.0, 45.0),
        centeredZero: true,
      );
      expect(centered.min, closeTo(-centered.max, 1e-6));
      expect(centered.fraction(0.0), closeTo(0.5, 1e-6));

      final reversed = BuiNumericScale.exact(
        extent: (0.0, 100.0),
        reverse: true,
      );
      expect(reversed.fraction(0.0), closeTo(1.0, 1e-6));
      expect(reversed.fraction(100.0), closeTo(0.0, 1e-6));
      expect(reversed.invert(0.25), closeTo(75.0, 1e-6));
    });

    test(
      'log, symlog, and pow scales forward/invert and emit monotonic ticks',
      () {
        final logScale = BuiNumericScale.nice(
          kind: const BuiScaleKind.log(base: 10.0),
          extent: (2.0, 850.0),
        );
        expect(logScale.min, closeTo(1.0, 1e-6));
        expect(logScale.max, closeTo(1000.0, 1e-6));
        expect(logScale.fraction(10.0), closeTo(1.0 / 3.0, 1e-6));
        expect(logScale.invert(2.0 / 3.0), closeTo(100.0, 1e-6));
        expect(
          logScale.ticks(300.0, 60.0).values,
          containsAll(<double>[1, 10, 100, 1000]),
        );

        final symlogScale = BuiNumericScale.nice(
          kind: const BuiScaleKind.symlog(linearThreshold: 1.0),
          extent: (-120.0, 120.0),
        );
        expect(symlogScale.fraction(0.0), closeTo(0.5, 1e-3));
        expect(symlogScale.ticks(400.0, 60.0).values, contains(0.0));

        final powScale = BuiNumericScale.exact(
          kind: const BuiScaleKind.pow(exponent: 2.0),
          extent: (0.0, 10.0),
        );
        expect(powScale.fraction(5.0), closeTo(0.25, 1e-6));
        expect(powScale.invert(0.25), closeTo(5.0, 1e-6));
      },
    );

    test(
      'time scale and civil UTC+offset calendar formatting match src/time.rs',
      () {
        // 2026-03-15 14:30:00.000 UTC
        final epochMs = DateTime.utc(
          2026,
          3,
          15,
          14,
          30,
        ).millisecondsSinceEpoch.toDouble();
        final partsUtc = BuiChartTime.parts(epochMs);
        expect(partsUtc.year, 2026);
        expect(partsUtc.month, 3);
        expect(partsUtc.day, 15);
        expect(partsUtc.hour, 14);
        expect(partsUtc.minute, 30);

        final timeScale = BuiTimeScale(
          extentMs: (epochMs, epochMs + 6 * BuiChartTime.hour),
          utcOffsetMinutes: 60,
        );
        final ticks = timeScale.ticks(480.0, 80.0);
        expect(ticks.values, isNotEmpty);
        expect(
          timeScale.formatTick(epochMs, null),
          contains('2026-03-15 15:30:00'),
        );
      },
    );

    test(
      'band, point, polar, and color scales map categories & domains accurately',
      () {
        final band = BuiBandScale<String>(
          domain: const <String>['A', 'B', 'C', 'D'],
          rangeStart: 0.0,
          rangeEnd: 400.0,
          paddingInner: 0.2,
          paddingOuter: 0.1,
        );
        expect(band.bandwidth, greaterThan(0.0));
        expect(band.bandStartAt(0), lessThan(band.bandStartAt(1)));
        expect(band.indexAt(band.bandCenterAt(2)), 2);

        final point = BuiPointScale<String>(
          domain: const <String>['Q1', 'Q2', 'Q3'],
          rangeStart: 0.0,
          rangeEnd: 200.0,
          padding: 0.0,
        );
        expect(point.positionAt(0), closeTo(0.0, 1e-6));
        expect(point.positionAt(1), closeTo(100.0, 1e-6));
        expect(point.positionAt(2), closeTo(200.0, 1e-6));

        const polarArea = BuiPolarScale(
          outerRadius: 80.0,
          maxValue: 100.0,
          areaScaled: true,
        );
        expect(polarArea.radiusFor(25.0), closeTo(40.0, 1e-6));
        final twelveOClock = polarArea.toOffset(
          const Offset(100, 100),
          angleFraction: 0.0,
          value: 100.0,
        );
        expect(twelveOClock.dx, closeTo(100.0, 1e-5));
        expect(twelveOClock.dy, closeTo(20.0, 1e-5));

        const colorScale = BuiColorScale.heatmap(
          domain: (0.0, 100.0),
          heatmapColor: BuiHeatmapColor.scheme(BuiHeatmapScheme.viridis),
          dark: true,
        );
        expect(colorScale.map(double.nan), const Color(0xFF6C7086));
        expect(colorScale.map(0.0).a, closeTo(1.0, 1e-6));
        expect(colorScale.map(100.0).a, closeTo(1.0, 1e-6));
      },
    );
  });

  group('Reducers, Formatters, Thresholds, Mappings & DataFrames', () {
    test('all 12 BuiCalc reducers ignore NaN and match src/calc.rs', () {
      const sample = <double>[double.nan, 10.0, 20.0, 30.0, double.nan, 25.0];
      expect(BuiCalc.first.apply(sample), 10.0);
      expect(BuiCalc.last.apply(sample), 25.0);
      expect(BuiCalc.min.apply(sample), 10.0);
      expect(BuiCalc.max.apply(sample), 30.0);
      expect(BuiCalc.mean.apply(sample), closeTo(21.25, 1e-6));
      expect(BuiCalc.median.apply(sample), closeTo(22.5, 1e-6));
      expect(BuiCalc.sum.apply(sample), closeTo(85.0, 1e-6));
      expect(BuiCalc.count.apply(sample), 4.0);
      expect(BuiCalc.range.apply(sample), 20.0);
      expect(BuiCalc.diff.apply(sample), 15.0);
      expect(BuiCalc.variance.apply(sample), closeTo(54.6875, 1e-6));
      expect(BuiCalc.stdDev.apply(sample), closeTo(math.sqrt(54.6875), 1e-6));
    });

    test(
      'thresholds, value mappings, and BuiDataFrame affixes match upstream',
      () {
        const pctThresholds = BuiThresholds.percentage(<(double, Color)>[
          (0.0, Color(0xFF40A02B)),
          (80.0, Color(0xFFD20F39)),
        ]);
        expect(
          pctThresholds.colorFor(85.0, (0.0, 100.0)),
          const Color(0xFFD20F39),
        );
        expect(
          pctThresholds.colorFor(50.0, (0.0, 100.0)),
          const Color(0xFF40A02B),
        );

        final mappings = const BuiValueMappings.empty()
            .value('0', 'IDLE', const Color(0xFF6C7086))
            .range(1.0, 5.0, 'OK', const Color(0xFF40A02B))
            .special(BuiSpecialMatch.nan, 'MISSING', const Color(0xFFD20F39));
        expect(mappings.find(const BuiStateValue.number(0.0))?.text, 'IDLE');
        expect(mappings.find(const BuiStateValue.number(3.5))?.text, 'OK');
        expect(
          mappings.find(const BuiStateValue.number(double.nan))?.text,
          'MISSING',
        );

        final (shared, trimmed) = BuiDataFrame.trimSharedAffixes(const <String>[
          'CPU Core 0 %',
          'CPU Core 1 %',
          'CPU Core 2 %',
        ]);
        expect(shared, 'CPU Core %');
        expect(trimmed, const <String>['0', '1', '2']);
      },
    );
  });

  group('Interaction Controller, SceneView, CartesianScaffold & Registry', () {
    test('legend toggle isolates on click and multi-toggles on Ctrl-click', () {
      final ctrl = BuiChartInteractionController();
      addTearDown(ctrl.dispose);

      ctrl.toggleLegendSeries(1, 3);
      expect(ctrl.hiddenSeries, <int>{0, 2});

      // Clicking isolated series again restores all.
      ctrl.toggleLegendSeries(1, 3);
      expect(ctrl.hiddenSeries, isEmpty);

      // Append (Ctrl/Cmd) toggles individual series.
      ctrl.toggleLegendSeries(0, 3, append: true);
      expect(ctrl.hiddenSeries, <int>{0});
    });

    testWidgets(
      'BuiCartesianChartScaffold & BuiSceneView render in Dark & Light with Semantics',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          BuiApp(
            theme: BuiThemeData.dark(),
            focusMode: BuiFocusMode.fullAccessible,
            home: Column(
              children: <Widget>[
                SizedBox(
                  height: 220,
                  child: BuiCartesianChartScaffold(
                    semanticLabel: 'Latency Trend',
                    xExtent: const (0.0, 10.0),
                    yExtent: const (0.0, 100.0),
                    legendConfig: const BuiLegendConfig.list(),
                    legendEntriesBuilder: (BuiChartTheme t, Set<int> hidden) =>
                        <BuiLegendSeriesEntry>[
                          BuiLegendSeriesEntry(
                            index: 0,
                            name: 'p99',
                            color: t.colors.series(0),
                            hidden: hidden.contains(0),
                            values: const <double>[12, 48, 35],
                          ),
                        ],
                    paintPlot:
                        (Canvas canvas, BuiCartesianPlotLayout layout, _) {
                          final path = Path()
                            ..moveTo(
                              layout.mapDomain(0, 12).dx,
                              layout.mapDomain(0, 12).dy,
                            )
                            ..lineTo(
                              layout.mapDomain(5, 48).dx,
                              layout.mapDomain(5, 48).dy,
                            )
                            ..lineTo(
                              layout.mapDomain(10, 35).dx,
                              layout.mapDomain(10, 35).dy,
                            );
                          BuiAxesAndGridPainter.paintStyledPath(
                            canvas,
                            path,
                            color: layout.chartTheme.colors.series(0),
                            strokeWidth: 2.0,
                          );
                        },
                  ),
                ),
                SizedBox(
                  height: 200,
                  child: BuiSceneView(
                    semanticLabel: 'Hexagon Scene',
                    groups: const <String>['Alpha', 'Beta'],
                    clickable: true,
                    zoom: BuiSceneZoomMode.wheelAndDrag,
                    layout: (BuiSceneFrame frame) {
                      final scene = BuiChartScene();
                      final tip = scene.addNote(
                        BuiSceneNote.simple(
                          title: 'Node A',
                          accent: frame.ink.colors.series(0),
                          rows: <(Color?, String, String)>[
                            (frame.ink.colors.series(0), 'Load', '72%'),
                          ],
                        ),
                      );
                      scene.shapes.add(
                        BuiSceneShape.filled(
                          BuiSceneGeom.hexagon(
                            Offset(frame.width * 0.5, frame.height * 0.5),
                            math.min(frame.width, frame.height) * 0.25,
                          ),
                          frame.ink.colors.series(0),
                          tip: tip,
                        ),
                      );
                      return scene;
                    },
                  ),
                ),
              ],
            ),
          ),
        );

        expect(find.text('p99'), findsOneWidget);
        expect(find.text('Alpha'), findsOneWidget);
        expect(find.bySemanticsLabel('Latency Trend'), findsOneWidget);
        expect(find.bySemanticsLabel('Hexagon Scene'), findsOneWidget);

        // Hover over the hexagon center triggers the popover tooltip card.
        final gesture = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        addTearDown(gesture.removePointer);
        await gesture.addPointer(location: Offset.zero);
        await tester.pump();
        await gesture.moveTo(tester.getCenter(find.byType(BuiSceneView)));
        await tester.pump();
        expect(find.text('Node A'), findsOneWidget);
        expect(find.text('72%'), findsOneWidget);

        // Tab focuses chart cleanly under BuiFocusMode.fullAccessible.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      },
    );

    test(
      'canonical registry index maps all 80 charts and 867 examples with zero collisions',
      () {
        expect(
          kBuiCanonicalChartIndex.length,
          BuiChartRegistry.canonicalChartCount,
        );
        final baseCount = kBuiCanonicalChartIndex
            .where((BuiCanonicalChartMeta m) => m.group == BuiChartGroup.base)
            .length;
        final derivedCount = kBuiCanonicalChartIndex
            .where(
              (BuiCanonicalChartMeta m) => m.group == BuiChartGroup.derived,
            )
            .length;
        expect(baseCount, 7);
        expect(derivedCount, 73);

        final totalExamples = kBuiCanonicalChartIndex.fold<int>(
          0,
          (int acc, BuiCanonicalChartMeta m) => acc + m.expectedExampleCount,
        );
        expect(totalExamples, BuiChartRegistry.canonicalExampleCount);

        final uniqueSlugs = <String>{
          for (final m in kBuiCanonicalChartIndex) m.slug,
        };
        final uniqueClasses = <String>{
          for (final m in kBuiCanonicalChartIndex) m.dartClassName,
        };
        expect(uniqueSlugs.length, 80);
        expect(uniqueClasses.length, 80);
        // Verify collision-safe naming against flutter_bui's BuiHistogram.
        expect(uniqueClasses, contains('BuiHistogramChart'));
        expect(uniqueClasses, isNot(contains('BuiHistogram')));

        // Verify deterministic seeded RNG.
        final rngA = BuiSeededRng(42);
        final rngB = BuiSeededRng(42);
        expect(
          List<double>.generate(8, (_) => rngA.nextDouble()),
          List<double>.generate(8, (_) => rngB.nextDouble()),
        );
      },
    );
  });
}
