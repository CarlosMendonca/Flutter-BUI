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

import 'package:flutter_bui_charts/flutter_bui_charts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'catalog registry matches canonical counts and exports JSON when requested',
    () {
      final charts = BuiChartRegistry.allCharts;
      final dashboards = BuiChartRegistry.dashboards;

      expect(charts.length, BuiChartRegistry.canonicalChartCount);
      expect(
        BuiChartRegistry.totalExamples,
        BuiChartRegistry.canonicalExampleCount,
      );
      expect(BuiChartFamily.values.length, 11);
      expect(dashboards.length, 4);
      expect(BuiChartRegistry.missingCanonicalSlugs, isEmpty);

      final exportPath =
          Platform.environment['BUI_EXPORT_CATALOG_PATH'] ??
          const String.fromEnvironment('BUI_EXPORT_CATALOG_PATH');
      if (exportPath.isEmpty) {
        return;
      }

      final payload = <String, Object?>{
        'canonicalChartCount': charts.length,
        'canonicalExampleCount': BuiChartRegistry.totalExamples,
        'families': <Map<String, Object?>>[
          for (final family in BuiChartFamily.values)
            <String, Object?>{
              'id': family.id,
              'title': family.title,
              'blurb': family.blurb,
            },
        ],
        'dashboards': <Map<String, Object?>>[
          for (final d in dashboards)
            <String, Object?>{
              'id': d.id,
              'slug': d.id.replaceAll('_', '-'),
              'title': d.title,
              'subtitle': d.subtitle,
            },
        ],
        'charts': <Map<String, Object?>>[
          for (final c in charts)
            <String, Object?>{
              'order': c.order,
              'slug': c.slug,
              'name': c.name,
              'tag': c.tag,
              'dartClassName': c.dartClassName,
              'group': c.group.id,
              'groupLabel': c.group.label,
              'family': c.family.id,
              'familyTitle': c.family.title,
              'blurb': c.blurb,
              'upstreamSource': c.upstreamSource,
              'doc': c.doc == null
                  ? null
                  : <String, Object?>{
                      'tagline': c.doc!.tagline,
                      'summary': c.doc!.summary,
                      'anatomy': c.doc!.anatomy,
                      'useWhen': c.doc!.useWhen,
                      'avoidWhen': c.doc!.avoidWhen,
                      'reading': c.doc!.reading,
                      'tips': c.doc!.tips,
                      'math': <Map<String, Object?>>[
                        for (final m in c.doc!.math)
                          <String, Object?>{
                            'name': m.name,
                            'formula': m.formula,
                            'note': m.note,
                          },
                      ],
                      'story': c.doc!.story == null
                          ? null
                          : <String, Object?>{
                              'who': c.doc!.story!.who,
                              'year': c.doc!.story!.year,
                              'body': c.doc!.story!.body,
                            },
                      'related': <Map<String, Object?>>[
                        for (final r in c.doc!.related)
                          <String, Object?>{'slug': r.slug, 'why': r.why},
                      ],
                    },
              'examples': <Map<String, Object?>>[
                for (var i = 0; i < c.examples.length; i++)
                  <String, Object?>{
                    'variantIndex': i,
                    'index': c.examples[i].index,
                    'id': c.examples[i].id,
                    'title': c.examples[i].title,
                    'description': c.examples[i].description,
                    'codeSnippet': c.examples[i].codeSnippet,
                    'defaultHeight': c.examples[i].defaultHeight,
                  },
              ],
            },
        ],
      };

      final outFile = File(exportPath);
      outFile.parent.createSync(recursive: true);
      outFile.writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert(payload),
      );
    },
  );
}
