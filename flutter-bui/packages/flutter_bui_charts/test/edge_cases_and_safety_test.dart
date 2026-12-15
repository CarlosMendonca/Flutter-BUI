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

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/catalog.dart' as catalog;
import 'package:flutter_bui_charts/flutter_bui_charts.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrapChart(Widget child, {Size size = const Size(640, 360)}) {
  return BuiApp(
    theme: BuiThemeData.dark(),
    home: Center(
      child: SizedBox(width: size.width, height: size.height, child: child),
    ),
  );
}

void main() {
  group('P1/P2 edge-case and runtime safety tests', () {
    testWidgets(
      'BuiTraces renders without ArgumentError at narrow widths (1.0px)',
      (WidgetTester tester) async {
        final trace = BuiTrace.fromSpans(const <BuiSpanRow>[
          BuiSpanRow(
            'root',
            'gateway',
            'POST /checkout',
            startUs: 0,
            durationUs: 12000,
          ),
          BuiSpanRow(
            'child',
            'payments',
            'charge',
            parentId: 'root',
            startUs: 2000,
            durationUs: 8000,
          ),
        ]);

        // Widths covering 0px, 0.5px, 1.0px, and 2.0px inner span-bar widths.
        for (final width in const <double>[1.0, 2.5, 3.0, 4.0]) {
          await tester.pumpWidget(
            _wrapChart(
              BuiTraces(data: trace, hideHeaderDetails: true, nameColumn: 0.65),
              size: Size(width, 200.0),
            ),
          );
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: 'BuiTraces should not crash at width=$width',
          );
        }
      },
    );

    testWidgets(
      'BuiTrend with reversed Y axis and scheme/threshold gradients paints safely',
      (WidgetTester tester) async {
        const rows = <(double, double)>[
          (1.0, 10.0),
          (2.0, 45.0),
          (3.0, 82.0),
          (4.0, 96.0),
        ];

        // 1. Reversed Y axis + BuiTrendGradientMode.scheme gradient.
        await tester.pumpWidget(
          _wrapChart(
            BuiTrend<(double, double)>(
              data: BuiDataset.list(rows),
              x: (r) => r.$1,
              yAxis: const BuiAxisConfig(reverse: true),
              fillOpacity: 0.4,
              lineWidth: 2.0,
              gradient: BuiTrendGradientMode.scheme,
              scheme: const BuiChartColorRamp.builtin(
                BuiChartScheme.greenYellowRed,
              ),
              series: <BuiTrendSeriesSpec<(double, double)>>[
                BuiTrendSeriesSpec(name: 'Load', y: (r) => r.$2),
              ],
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        // 2. Reversed Y axis + stepped BuiTrendThresholdsStyle.series gradient.
        await tester.pumpWidget(
          _wrapChart(
            BuiTrend<(double, double)>(
              data: BuiDataset.list(rows),
              x: (r) => r.$1,
              yAxis: const BuiAxisConfig(reverse: true),
              fillOpacity: 0.35,
              lineWidth: 2.0,
              thresholdsStyle: BuiTrendThresholdsStyle.series,
              thresholds: const BuiThresholds.absolute(<(double, Color)>[
                (double.negativeInfinity, Color(0xFF40A02B)),
                (50.0, Color(0xFFDF8E1D)),
                (80.0, Color(0xFFD20F39)),
              ]),
              series: <BuiTrendSeriesSpec<(double, double)>>[
                BuiTrendSeriesSpec(name: 'Load', y: (r) => r.$2),
              ],
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Base charts handle empty, single-point, and NaN/Infinity inputs safely',
      (WidgetTester tester) async {
        const emptyPairs = <(double, double)>[];
        const singlePair = <(double, double)>[(1.0, 42.0)];
        const nonFinitePairs = <(double, double)>[
          (1.0, double.nan),
          (2.0, double.infinity),
          (3.0, double.negativeInfinity),
          (4.0, 25.0),
          (double.nan, 10.0),
        ];

        for (final dataset in const <List<(double, double)>>[
          emptyPairs,
          singlePair,
          nonFinitePairs,
        ]) {
          // BuiTrend
          await tester.pumpWidget(
            _wrapChart(
              BuiTrend<(double, double)>(
                data: BuiDataset.list(dataset),
                x: (r) => r.$1,
                series: <BuiTrendSeriesSpec<(double, double)>>[
                  BuiTrendSeriesSpec(name: 'S', y: (r) => r.$2),
                ],
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          // BuiXyChart
          await tester.pumpWidget(
            _wrapChart(
              BuiXyChart<(double, double)>(
                data: BuiDataset.list(dataset),
                series: <BuiXySeriesSpec<(double, double)>>[
                  BuiXySeriesSpec(name: 'XY', x: (r) => r.$1, y: (r) => r.$2),
                ],
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          // BuiHeatmap
          await tester.pumpWidget(
            _wrapChart(
              BuiHeatmap<(double, double)>(
                data: BuiDataset.list(dataset),
                x: (r) => r.$1,
                y: (r) => r.$2,
                value: (r) => r.$2,
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          // BuiBarGauge / BuiGauge / BuiStat
          await tester.pumpWidget(
            _wrapChart(
              BuiBarGauge<(double, double)>(
                data: BuiDataset.list(dataset),
                name: (r) => 'Item ${r.$1}',
                value: (r) => r.$2,
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _wrapChart(
              BuiGauge<(double, double)>(
                data: BuiDataset.list(dataset),
                name: (r) => 'Item ${r.$1}',
                value: (r) => r.$2,
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _wrapChart(
              BuiStat<(double, double)>(
                data: BuiDataset.list(dataset),
                name: (r) => 'Item ${r.$1}',
                value: (r) => r.$2,
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }

        // BuiCandlestick empty, single-point, and non-finite OHLC
        const emptyOhlc = <(double, double, double, double, double)>[];
        const singleOhlc = <(double, double, double, double, double)>[
          (1700000000000.0, 100.0, 110.0, 95.0, 105.0),
        ];
        const nonFiniteOhlc = <(double, double, double, double, double)>[
          (1700000000000.0, double.nan, 110.0, 95.0, 105.0),
          (1700086400000.0, 105.0, double.infinity, 100.0, 108.0),
          (1700172800000.0, 108.0, 112.0, double.negativeInfinity, 109.0),
        ];
        for (final rows
            in const <List<(double, double, double, double, double)>>[
              emptyOhlc,
              singleOhlc,
              nonFiniteOhlc,
            ]) {
          await tester.pumpWidget(
            _wrapChart(
              BuiCandlestick<(double, double, double, double, double)>(
                data: BuiDataset.list(rows),
                x: (r) => r.$1,
                open: (r) => r.$2,
                high: (r) => r.$3,
                low: (r) => r.$4,
                close: (r) => r.$5,
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      },
    );

    test(
      'optional catalog.dart barrel and prefixed science math exports work',
      () {
        expect(catalog.BuiChartRegistry.allCharts.length, 80);
        expect(catalog.BuiChartRegistry.dashboards.length, 4);
        const tri = BuiBarycentricTriangle(origin: Offset(0, 100), side: 100);
        expect(tri.corners.length, 3);
        expect(BuiScienceMath.smithReflection(1.0, 0.0), (0.0, 0.0));
      },
    );
  });
}
