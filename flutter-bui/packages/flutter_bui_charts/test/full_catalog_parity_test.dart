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

import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    BuiChartRegistry.invalidateCache();
  });

  test(
    'BuiChartRegistry registers all 80 charts, all 867 runnable examples, and all 4 workspace dashboards matching upstream 1:1',
    () {
      final allCharts = BuiChartRegistry.allCharts;
      expect(allCharts.length, 80);
      expect(BuiChartRegistry.baseCharts.length, 7);
      expect(BuiChartRegistry.derivedCharts.length, 73);
      expect(BuiChartRegistry.missingCanonicalSlugs, isEmpty);
      expect(BuiChartRegistry.totalExamples, 867);
      expect(BuiChartRegistry.dashboards.length, 4);

      expect(
        BuiChartRegistry.dashboards.map((BuiDashboardSpec d) => d.id).toList(),
        const <String>[
          'checkout_service',
          'trading_desk',
          'factory_floor',
          'operations_nested',
        ],
      );

      // Verify 1:1 canonical metadata alignment across orders 1..80.
      for (var i = 0; i < kBuiCanonicalChartIndex.length; i++) {
        final expectedMeta = kBuiCanonicalChartIndex[i];
        final spec = allCharts[i];
        expect(spec.order, expectedMeta.order, reason: 'Order mismatch at $i');
        expect(spec.slug, expectedMeta.slug, reason: 'Slug mismatch at $i');
        expect(
          spec.tag,
          expectedMeta.tag,
          reason: 'Tag mismatch for ${spec.slug}',
        );
        expect(
          spec.dartClassName,
          expectedMeta.dartClassName,
          reason: 'Dart class mismatch for ${spec.slug}',
        );
        expect(
          spec.group,
          expectedMeta.group,
          reason: 'Group mismatch for ${spec.slug}',
        );
        expect(
          spec.family,
          expectedMeta.family,
          reason: 'Family mismatch for ${spec.slug}',
        );
        expect(
          spec.examples.length,
          expectedMeta.expectedExampleCount,
          reason: 'Example count mismatch for ${spec.slug}',
        );
        expect(
          spec.doc,
          isNotNull,
          reason: 'Missing doc spec for ${spec.slug}',
        );

        final seenExampleIds = <String>{};
        for (var exIdx = 0; exIdx < spec.examples.length; exIdx++) {
          final ex = spec.examples[exIdx];
          expect(
            ex.index,
            exIdx,
            reason: 'Example index mismatch in ${spec.slug}#$exIdx',
          );
          expect(
            ex.id,
            isNotEmpty,
            reason: 'Empty example ID in ${spec.slug}#$exIdx',
          );
          expect(
            seenExampleIds.add(ex.id),
            isTrue,
            reason: 'Duplicate example ID ${ex.id} in ${spec.slug}',
          );
          expect(
            ex.title,
            isNotEmpty,
            reason: 'Empty example title in ${spec.slug}:${ex.id}',
          );
          expect(
            ex.codeSnippet.trim(),
            isNotEmpty,
            reason: 'Empty codeSnippet in ${spec.slug}:${ex.id}',
          );
        }
      }

      // Cross-verify exact (order, slug, example.id) 1:1 against upstream BUI JSON registry.
      final upstreamGenDir = Directory(
        '../../../BUI/website/src/data/charts/generated',
      );
      final registryJsonFile = File('${upstreamGenDir.path}/registry.json');
      if (registryJsonFile.existsSync()) {
        final rawRegistry =
            jsonDecode(registryJsonFile.readAsStringSync()) as List<dynamic>;
        expect(rawRegistry.length, 80);

        var upstreamExampleTotal = 0;
        for (var i = 0; i < rawRegistry.length; i++) {
          final entry = rawRegistry[i] as Map<String, dynamic>;
          final slug = entry['slug'] as String;
          final spec = allCharts[i];
          expect(spec.order, i + 1);
          expect(spec.slug, slug);
          expect(spec.tag, entry['tag'] as String);

          final detailFile = File('${upstreamGenDir.path}/$slug.json');
          expect(
            detailFile.existsSync(),
            isTrue,
            reason: 'Expected upstream $slug.json',
          );
          final detail =
              jsonDecode(detailFile.readAsStringSync()) as Map<String, dynamic>;
          final rawExamples = detail['examples'] as List<dynamic>;
          upstreamExampleTotal += rawExamples.length;
          expect(
            spec.examples.length,
            rawExamples.length,
            reason: 'Example count mismatch vs upstream JSON for $slug',
          );

          for (var exIdx = 0; exIdx < rawExamples.length; exIdx++) {
            final rawEx = rawExamples[exIdx] as Map<String, dynamic>;
            expect(
              spec.examples[exIdx].id,
              rawEx['id'] as String,
              reason: 'Example ID mismatch at $slug[$exIdx]',
            );
          }
        }
        expect(upstreamExampleTotal, 867);
      }
    },
  );

  testWidgets(
    'All 80 registered hero charts and all 4 workspace dashboards build and paint cleanly in Blender Dark & Light',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final allCharts = BuiChartRegistry.allCharts;
      final dashboards = BuiChartRegistry.dashboards;
      expect(allCharts.length, 80);
      expect(dashboards.length, 4);

      for (final isDark in const <bool>[true, false]) {
        final theme = isDark ? BuiThemeData.dark() : BuiThemeData.light();

        // Pump all 80 hero charts in 2x2 viewport grids (640x400 per chart).
        for (var offset = 0; offset < allCharts.length; offset += 4) {
          final batch = allCharts.sublist(
            offset,
            (offset + 4).clamp(0, allCharts.length),
          );
          await tester.pumpWidget(
            BuiApp(
              theme: theme,
              home: Column(
                children: <Widget>[
                  Expanded(
                    child: Row(
                      children: <Widget>[
                        for (final spec in batch.take(2))
                          Expanded(
                            child: Builder(
                              builder: (BuildContext context) =>
                                  spec.buildHero(context, seed: 1),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (batch.length > 2)
                    Expanded(
                      child: Row(
                        children: <Widget>[
                          for (final spec in batch.skip(2))
                            Expanded(
                              child: Builder(
                                builder: (BuildContext context) =>
                                    spec.buildHero(context, seed: 1),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Hero batch starting at $offset failed in isDark=$isDark',
          );
        }

        // Pump all 4 multi-panel workspace dashboards with all 80 live charts registered.
        for (final dash in dashboards) {
          await tester.pumpWidget(
            BuiApp(
              theme: theme,
              home: Builder(
                builder: (BuildContext context) =>
                    dash.builder(context, seed: 2),
              ),
            ),
          );
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Dashboard ${dash.id} failed in isDark=$isDark',
          );
        }
      }
    },
  );
}
