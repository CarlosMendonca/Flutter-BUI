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

// Deterministically generates Hugo + Hextra chart documentation for
// `flutter_bui_charts` from the live `BuiChartRegistry` catalog and Dart
// widget constructors:
//
//   - 11 family group `_index.md` pages under
//     `packages/flutter_bui_charts/docs/content/components/<family>/_index.md`
//   - 80 individual chart pages (all 867 runnable variations) under
//     `packages/flutter_bui_charts/docs/content/components/<family>/<slug>.md`
//   - 1 searchable all-80-charts catalog table under
//     `packages/flutter_bui_charts/docs/content/getting-started/all-80-charts.md`
//
// Usage (from `flutter-bui/`):
//   mise exec -- dart run tool/generate_chart_docs.dart [--check]

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

Future<void> main(List<String> args) async {
  var checkOnly = false;
  for (final arg in args) {
    if (arg == '--check' || arg == '--dry-run') {
      checkOnly = true;
    } else if (arg == '-h' || arg == '--help') {
      stdout.writeln('Usage: dart run tool/generate_chart_docs.dart [--check]');
      return;
    } else {
      stderr.writeln('Error: unknown argument "$arg".');
      exitCode = 2;
      return;
    }
  }

  final workspaceRoot = _resolveWorkspaceRoot();
  final chartsPkgDir = p.join(workspaceRoot, 'packages', 'flutter_bui_charts');
  final docsDir = p.join(chartsPkgDir, 'docs');
  final playgroundDir = p.join(docsDir, 'playground');
  final componentsDir = p.join(docsDir, 'content', 'components');
  final gettingStartedDir = p.join(docsDir, 'content', 'getting-started');
  final familiesSourceDir = p.join(chartsPkgDir, 'lib', 'src', 'families');

  stdout.writeln('Exporting live BuiChartRegistry catalog...');
  final catalog = await _exportLiveCatalog(workspaceRoot, playgroundDir);

  final families = (catalog['families'] as List<dynamic>)
      .cast<Map<String, dynamic>>();
  final charts = (catalog['charts'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  if (families.length != 11) {
    stderr.writeln('Expected 11 chart families, got ${families.length}.');
    exitCode = 1;
    return;
  }
  if (charts.length != 80) {
    stderr.writeln('Expected 80 charts, got ${charts.length}.');
    exitCode = 1;
    return;
  }

  stdout.writeln('Parsing Dart widget constructors for 80 chart classes...');
  final classParams = await _parseWidgetConstructors(
    familiesSourceDir,
    <String>{for (final c in charts) c['dartClassName'] as String},
  );

  final missingConstructors = <String>[
    for (final c in charts)
      if ((classParams[c['dartClassName'] as String] ?? const <_ParamInfo>[])
          .isEmpty)
        c['dartClassName'] as String,
  ];
  if (missingConstructors.isNotEmpty) {
    stderr.writeln(
      'Warning: ${missingConstructors.length} chart class(es) had no parsed '
      'constructor parameters: ${missingConstructors.join(', ')}',
    );
  }

  final slugToFamily = <String, String>{
    for (final c in charts) c['slug'] as String: c['family'] as String,
  };
  final slugToName = <String, String>{
    for (final c in charts) c['slug'] as String: c['name'] as String,
  };

  final chartsByFamily = <String, List<Map<String, dynamic>>>{
    for (final f in families) f['id'] as String: <Map<String, dynamic>>[],
  };
  for (final chart in charts) {
    chartsByFamily[chart['family'] as String]!.add(chart);
  }

  var writtenFamilyPages = 0;
  var writtenChartPages = 0;
  var totalExamples = 0;
  var prunedStaleFiles = 0;
  final drifted = <String>[];

  Future<void> syncFile(String filePath, String expectedContent) async {
    final file = File(filePath);
    final rel = p.relative(filePath, from: workspaceRoot);
    if (checkOnly) {
      if (!await file.exists()) {
        drifted.add('$rel (missing)');
      } else {
        final actual = await file.readAsString();
        if (actual != expectedContent) {
          drifted.add('$rel (out of date)');
        }
      }
      return;
    }
    await file.parent.create(recursive: true);
    await file.writeAsString(expectedContent);
  }

  for (var fIdx = 0; fIdx < families.length; fIdx++) {
    final family = families[fIdx];
    final familyId = family['id'] as String;
    final familyCharts = chartsByFamily[familyId]!;
    final familyDir = Directory(p.join(componentsDir, familyId));
    if (!checkOnly) {
      await familyDir.create(recursive: true);
    }

    final expectedNames = <String>{'_index.md'};

    final indexContent = _renderFamilyIndex(
      family: family,
      weight: (fIdx + 1) * 10,
      charts: familyCharts,
    );
    await syncFile(p.join(familyDir.path, '_index.md'), indexContent);
    writtenFamilyPages++;

    for (final chart in familyCharts) {
      final slug = chart['slug'] as String;
      final className = chart['dartClassName'] as String;
      final examples = (chart['examples'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      totalExamples += examples.length;
      expectedNames.add('$slug.md');

      final chartContent = _renderChartPage(
        chart: chart,
        params: classParams[className] ?? const <_ParamInfo>[],
        slugToFamily: slugToFamily,
        slugToName: slugToName,
      );
      await syncFile(p.join(familyDir.path, '$slug.md'), chartContent);
      writtenChartPages++;
    }

    // Prune (or flag under --check) stale `.md` files in generated family dirs.
    if (await familyDir.exists()) {
      final existing = await familyDir
          .list(followLinks: false)
          .where((FileSystemEntity e) => e is File && e.path.endsWith('.md'))
          .cast<File>()
          .toList();
      existing.sort((File a, File b) => a.path.compareTo(b.path));
      for (final file in existing) {
        final name = p.basename(file.path);
        if (!expectedNames.contains(name)) {
          final rel = p.relative(file.path, from: workspaceRoot);
          if (checkOnly) {
            drifted.add('$rel (stale generated file)');
          } else {
            await file.delete();
            prunedStaleFiles++;
          }
        }
      }
    }
  }

  final catalogPage = _renderAllChartsCatalog(
    families: families,
    charts: charts,
    chartsByFamily: chartsByFamily,
  );
  await syncFile(p.join(gettingStartedDir, 'all-80-charts.md'), catalogPage);

  if (checkOnly) {
    if (drifted.isNotEmpty) {
      stderr.writeln(
        'Chart docs are out of date (${drifted.length} file(s)):\n'
        '${drifted.map((String e) => '  - $e').join('\n')}\n'
        'Run: mise exec -- dart run tool/generate_chart_docs.dart',
      );
      exitCode = 1;
      return;
    }
    stdout.writeln(
      'OK: $writtenFamilyPages family index pages, $writtenChartPages chart '
      'pages ($totalExamples runnable variations), and all-80-charts.md are '
      'up to date.',
    );
    return;
  }

  stdout.writeln(
    'Generated $writtenFamilyPages family index pages, '
    '$writtenChartPages chart pages ($totalExamples runnable variations), '
    'and 1 searchable all-80-charts catalog'
    '${prunedStaleFiles > 0 ? ' (pruned $prunedStaleFiles stale file(s))' : ''}.',
  );
}

String _resolveWorkspaceRoot() {
  final cwd = Directory.current.path;
  if (File(p.join(cwd, 'pubspec.yaml')).existsSync() &&
      Directory(p.join(cwd, 'packages', 'flutter_bui_charts')).existsSync()) {
    return cwd;
  }
  final scriptDir = p.dirname(Platform.script.toFilePath());
  final candidate = p.normalize(p.join(scriptDir, '..'));
  if (File(p.join(candidate, 'pubspec.yaml')).existsSync() &&
      Directory(
        p.join(candidate, 'packages', 'flutter_bui_charts'),
      ).existsSync()) {
    return candidate;
  }
  throw StateError(
    'Could not locate flutter-bui workspace root. Run from flutter-bui/.',
  );
}

Future<Map<String, dynamic>> _exportLiveCatalog(
  String workspaceRoot,
  String playgroundDir,
) async {
  final pubGet = await Process.run(
    'flutter',
    const <String>['pub', 'get'],
    workingDirectory: workspaceRoot,
    runInShell: Platform.isWindows,
  );
  if (pubGet.exitCode != 0) {
    stderr.write(pubGet.stdout);
    stderr.write(pubGet.stderr);
    throw StateError(
      'flutter pub get in $workspaceRoot failed with exit code '
      '${pubGet.exitCode}.',
    );
  }

  final tempDir = await Directory.systemTemp.createTemp('bui_charts_catalog_');
  final jsonPath = p.join(tempDir.path, 'catalog.json');
  try {
    // Prefer process environment variable so Flutter's test kernel cache stays
    // warm and Windows paths with spaces never require shell quoting.
    final envResult = await Process.run(
      'flutter',
      const <String>['test', 'test/catalog_export_test.dart'],
      workingDirectory: playgroundDir,
      environment: <String, String>{'BUI_EXPORT_CATALOG_PATH': jsonPath},
      runInShell: Platform.isWindows,
    );
    if (envResult.exitCode != 0) {
      stderr.write(envResult.stdout);
      stderr.write(envResult.stderr);
      throw StateError(
        'Catalog export test failed with exit code ${envResult.exitCode}.',
      );
    }

    if (!await File(jsonPath).exists()) {
      // Fallback for older catalog_export_test.dart versions that only read
      // `String.fromEnvironment('BUI_EXPORT_CATALOG_PATH')`.
      final defineResult = await Process.run(
        'flutter',
        <String>[
          'test',
          '--dart-define=BUI_EXPORT_CATALOG_PATH=$jsonPath',
          'test/catalog_export_test.dart',
        ],
        workingDirectory: playgroundDir,
        runInShell: Platform.isWindows,
      );
      if (defineResult.exitCode != 0) {
        stderr.write(defineResult.stdout);
        stderr.write(defineResult.stderr);
        throw StateError(
          'Catalog export test failed with exit code ${defineResult.exitCode}.',
        );
      }
    }

    final raw = await File(jsonPath).readAsString();
    return jsonDecode(raw) as Map<String, dynamic>;
  } finally {
    try {
      await tempDir.delete(recursive: true);
    } catch (_) {
      // Best-effort cleanup of temp directory.
    }
  }
}

// ---------------------------------------------------------------------------
// Dart widget constructor & field parser
// ---------------------------------------------------------------------------

class _ParamInfo {
  const _ParamInfo({
    required this.name,
    required this.type,
    required this.defaultValue,
    required this.isRequired,
    required this.description,
  });

  final String name;
  final String type;
  final String defaultValue;
  final bool isRequired;
  final String description;
}

class _FieldMeta {
  const _FieldMeta({required this.type, required this.doc});

  final String type;
  final String doc;
}

Future<Map<String, List<_ParamInfo>>> _parseWidgetConstructors(
  String familiesDir,
  Set<String> targetClasses,
) async {
  final results = <String, List<_ParamInfo>>{};
  final dir = Directory(familiesDir);
  final dartFiles = <File>[];

  await for (final entity in dir.list(recursive: true, followLinks: false)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final name = p.basename(entity.path);
    if (name.endsWith('_docs.dart') ||
        name.endsWith('_registry.dart') ||
        name.contains('_examples')) {
      continue;
    }
    dartFiles.add(entity);
  }
  dartFiles.sort((File a, File b) => a.path.compareTo(b.path));

  for (final entity in dartFiles) {
    final source = await entity.readAsString();
    for (final className in targetClasses) {
      if (results.containsKey(className)) continue;
      final parsed = _extractClassConstructorParams(source, className);
      if (parsed != null) {
        results[className] = parsed;
      }
    }
  }

  return results;
}

List<_ParamInfo>? _extractClassConstructorParams(
  String source,
  String className,
) {
  final classRegex = RegExp(
    r'\bclass\s+' + RegExp.escape(className) + r'\b[^{]*\{',
  );
  final match = classRegex.firstMatch(source);
  if (match == null) return null;

  final bodyStart = match.end;
  final bodyEnd = _findMatchingDelimiter(source, bodyStart - 1, '{', '}');
  if (bodyEnd == -1) return null;

  final classBody = source.substring(bodyStart, bodyEnd);
  final fields = _extractClassFields(classBody);

  // Locate unnamed constructor: `(const )?ClassName({ ... })` or `( ... )`.
  final ctorRegex = RegExp(
    r'(?:^|\n)[ \t]*(?:const\s+)?' + RegExp.escape(className) + r'\s*\(',
  );
  final ctorMatch = ctorRegex.firstMatch(classBody);
  if (ctorMatch == null) return const <_ParamInfo>[];

  final openParen = ctorMatch.end - 1;
  final closeParen = _findMatchingDelimiter(classBody, openParen, '(', ')');
  if (closeParen == -1) return const <_ParamInfo>[];

  final rawParams = classBody.substring(openParen + 1, closeParen);
  return _parseParameterList(rawParams, fields);
}

Map<String, _FieldMeta> _extractClassFields(String classBody) {
  final fields = <String, _FieldMeta>{};
  final lines = classBody.split('\n');
  final docBuffer = <String>[];
  final declBuffer = StringBuffer();
  var collectingDecl = false;
  var braceDepth = 0;

  for (final rawLine in lines) {
    final trimmed = rawLine.trim();

    if (!collectingDecl && braceDepth == 0) {
      if (trimmed.startsWith('///')) {
        docBuffer.add(trimmed.substring(3).trim());
        continue;
      }
      if (trimmed.isEmpty || trimmed.startsWith('@')) {
        continue;
      }
      if (trimmed.startsWith('final ') && !trimmed.startsWith('final class')) {
        collectingDecl = true;
        declBuffer
          ..clear()
          ..write(trimmed);
        if (trimmed.endsWith(';')) {
          _recordFieldDecl(declBuffer.toString(), docBuffer, fields);
          collectingDecl = false;
          docBuffer.clear();
        }
        continue;
      }
      if (!trimmed.startsWith('//')) {
        docBuffer.clear();
      }
    } else if (collectingDecl) {
      declBuffer
        ..write(' ')
        ..write(trimmed);
      if (trimmed.endsWith(';')) {
        _recordFieldDecl(declBuffer.toString(), docBuffer, fields);
        collectingDecl = false;
        docBuffer.clear();
      }
      continue;
    }

    braceDepth += _deltaBraces(trimmed);
    if (braceDepth < 0) braceDepth = 0;
  }

  return fields;
}

void _recordFieldDecl(
  String decl,
  List<String> docLines,
  Map<String, _FieldMeta> out,
) {
  var body = decl.trim();
  if (!body.startsWith('final ') || !body.endsWith(';')) return;
  body = body.substring(6, body.length - 1).trim();

  // Strip optional initializer (`= ...`) at top-level nesting.
  final eqIdx = _findTopLevelChar(body, '=');
  if (eqIdx != -1) {
    body = body.substring(0, eqIdx).trim();
  }

  final nameMatch = RegExp(r'([A-Za-z_][A-Za-z0-9_]*)$').firstMatch(body);
  if (nameMatch == null) return;
  final fieldName = nameMatch.group(1)!;
  final fieldType = body
      .substring(0, nameMatch.start)
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
  if (fieldType.isEmpty) return;

  out[fieldName] = _FieldMeta(type: fieldType, doc: docLines.join(' ').trim());
}

List<_ParamInfo> _parseParameterList(
  String rawParams,
  Map<String, _FieldMeta> fields,
) {
  final cleaned = _stripCommentsPreserveStrings(rawParams).trim();
  if (cleaned.isEmpty) return const <_ParamInfo>[];

  final tokens = _splitTopLevel(cleaned, ',');
  final flattened = <String>[];
  for (final token in tokens) {
    final t = token.trim();
    if (t.isEmpty) continue;
    if ((t.startsWith('{') && t.endsWith('}')) ||
        (t.startsWith('[') && t.endsWith(']'))) {
      final inner = t.substring(1, t.length - 1).trim();
      flattened.addAll(_splitTopLevel(inner, ','));
    } else {
      flattened.add(t);
    }
  }

  final params = <_ParamInfo>[];
  for (final item in flattened) {
    var entry = item.trim();
    if (entry.isEmpty) continue;
    if (entry == 'super.key' || entry == 'Key? key') continue;

    // Strip leading metadata annotations like @deprecated.
    while (entry.startsWith('@')) {
      final spaceIdx = entry.indexOf(RegExp(r'\s'));
      if (spaceIdx == -1) break;
      entry = entry.substring(spaceIdx).trim();
    }

    var isRequired = false;
    if (entry.startsWith('required ')) {
      isRequired = true;
      entry = entry.substring('required '.length).trim();
    }

    String defaultValue = '';
    final eqIdx = _findTopLevelChar(entry, '=');
    if (eqIdx != -1) {
      defaultValue = entry
          .substring(eqIdx + 1)
          .trim()
          .replaceAll(RegExp(r'\s+'), ' ');
      entry = entry.substring(0, eqIdx).trim();
    }

    String paramName;
    String paramType;

    if (entry.startsWith('this.')) {
      paramName = entry.substring('this.'.length).trim();
      paramType = fields[paramName]?.type ?? 'dynamic';
    } else if (entry.startsWith('super.')) {
      paramName = entry.substring('super.'.length).trim();
      paramType = fields[paramName]?.type ?? 'dynamic';
    } else {
      final nameMatch = RegExp(r'([A-Za-z_][A-Za-z0-9_]*)$').firstMatch(entry);
      if (nameMatch == null) continue;
      paramName = nameMatch.group(1)!;
      paramType = entry
          .substring(0, nameMatch.start)
          .trim()
          .replaceAll(RegExp(r'\s+'), ' ');
      if (paramType.isEmpty) {
        paramType = fields[paramName]?.type ?? 'dynamic';
      }
    }

    final fieldDoc = fields[paramName]?.doc ?? '';
    final description = fieldDoc.isNotEmpty
        ? fieldDoc
        : _defaultParamDescription(paramName, paramType);

    final formattedDefault = isRequired
        ? '*required*'
        : (defaultValue.isNotEmpty
              ? '`${_compactDefault(defaultValue)}`'
              : (paramType.endsWith('?') ? '`null`' : '—'));

    params.add(
      _ParamInfo(
        name: paramName,
        type: paramType,
        defaultValue: formattedDefault,
        isRequired: isRequired,
        description: description,
      ),
    );
  }

  return params;
}

String _compactDefault(String raw) {
  return raw.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _defaultParamDescription(String name, String type) {
  switch (name) {
    case 'data':
      return 'Input dataset (`BuiDataset` or typed series rows) plotted by the chart.';
    case 'x':
      return 'Accessor extracting the horizontal coordinate from each datum.';
    case 'y':
      return 'Accessor extracting the vertical value from each datum.';
    case 'xField':
      return 'Named column in a `BuiDataFrame` mapped to the X axis.';
    case 'yField':
      return 'Named column in a `BuiDataFrame` mapped to the Y axis.';
    case 'series':
      return 'Series definitions configuring accessors, colors, and styling.';
    case 'xAxis':
      return 'Horizontal axis scale, ticks, label, and gridline configuration.';
    case 'yAxis':
      return 'Vertical axis scale, ticks, label, and gridline configuration.';
    case 'legend':
      return 'Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs.';
    case 'tooltip':
      return 'Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing).';
    case 'thresholds':
      return 'Stepped absolute or percentage threshold bands for visual reference and coloring.';
    case 'scheme':
      if (type.contains('BuiHeatmapScheme')) {
        return 'Built-in `d3-scale-chromatic` color scheme (`BuiHeatmapScheme`) mapped across values.';
      }
      return 'Built-in theme gradient scheme (`BuiChartScheme`) or color ramp mapped across values.';
    case 'onSelect':
      return 'Callback invoked when the user finishes a marquee box/range drag selection.';
    case 'controller':
      return 'Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state.';
    case 'semanticLabel':
      return 'Accessible label announced to screen readers via Flutter `Semantics`.';
    case 'keyboard':
      return 'Enables `ArrowLeft`/`ArrowRight` point stepping and `Escape` reset.';
    case 'fillOpacity':
      return 'Opacity applied to filled areas, bubbles, or shaded marks (`0.0` to `1.0`).';
    case 'lineWidth':
      return 'Stroke width in logical pixels for series lines and outlines.';
    case 'lineStyle':
      return 'Stroke dash pattern (`solid`, `dashed`, or `dotted`).';
    case 'pointSize':
      return 'Marker diameter in logical pixels.';
    case 'showPoints':
      return 'Controls when individual point markers are rendered (`auto`, `always`, `never`).';
    case 'showValues':
      return 'Renders formatted numeric value labels directly on marks when enabled.';
    case 'orientation':
      return 'Layout orientation (horizontal, vertical, or automatic).';
    case 'stacking':
      return 'Series stacking mode (`none`, `normal`, or `percent`).';
    case 'annotations':
      return 'Reference lines, regions, or callout markers overlaid on the plot.';
    case 'exemplars':
      return 'Highlighted exemplar points overlaid onto the plot.';
    case 'drawStyle':
      return 'Primary mark geometry (`line`, `bars`, or `points`).';
    case 'interpolation':
      return 'Line curve interpolation (`linear`, `smooth`, `stepBefore`, `stepAfter`).';
    case 'zoom':
      return 'Camera wheel and marquee drag-zoom interaction mode.';
    case 'title':
      return 'Optional chart or panel title displayed above the visualization.';
    case 'unit':
      return 'Display unit suffix applied to formatted values and axis labels.';
    case 'min':
      return 'Lower bound override for the value domain.';
    case 'max':
      return 'Upper bound override for the value domain.';
    case 'groups':
      return 'Named groups shown in the legend and used for isolation filtering.';
    case 'nodes':
      return 'Graph or hierarchy nodes plotted by the visualization.';
    case 'edges':
    case 'links':
      return 'Directed or weighted connections linking nodes or groups.';
    case 'items':
    case 'entries':
    case 'bars':
    case 'rows':
    case 'samples':
    case 'points':
    case 'categories':
    case 'values':
      return 'Primary data items rendered by the chart.';
    case 'bins':
    case 'bucketCount':
      return 'Number of histogram or density bins along the distribution axis.';
    case 'decimals':
      return 'Fixed decimal precision used when formatting numeric labels.';
    case 'clickable':
      return 'Allows clicking individual marks to pin or focus selection state.';
    case 'height':
      return 'Optional explicit height constraint in logical pixels.';
    default:
      final words = _camelToWords(name);
      if (type.startsWith('bool')) {
        return 'Controls whether $words is enabled.';
      }
      if (type.contains('Function(') || type.startsWith('ValueChanged<')) {
        return 'Callback or accessor for $words.';
      }
      return 'Configures $words.';
  }
}

String _camelToWords(String ident) {
  final spaced = ident.replaceAllMapped(
    RegExp(r'([a-z0-9])([A-Z])'),
    (Match m) => '${m[1]} ${m[2]!.toLowerCase()}',
  );
  return spaced.replaceAll('_', ' ').toLowerCase();
}

int _findMatchingDelimiter(
  String src,
  int openIndex,
  String open,
  String close,
) {
  var depth = 0;
  var inSingle = false;
  var inDouble = false;
  var inLineComment = false;
  var inBlockComment = false;

  for (var i = openIndex; i < src.length; i++) {
    final ch = src[i];
    final next = i + 1 < src.length ? src[i + 1] : '';

    if (inLineComment) {
      if (ch == '\n') inLineComment = false;
      continue;
    }
    if (inBlockComment) {
      if (ch == '*' && next == '/') {
        inBlockComment = false;
        i++;
      }
      continue;
    }
    if (inSingle) {
      if (ch == r'\') {
        i++;
      } else if (ch == "'") {
        inSingle = false;
      }
      continue;
    }
    if (inDouble) {
      if (ch == r'\') {
        i++;
      } else if (ch == '"') {
        inDouble = false;
      }
      continue;
    }

    if (ch == '/' && next == '/') {
      inLineComment = true;
      i++;
      continue;
    }
    if (ch == '/' && next == '*') {
      inBlockComment = true;
      i++;
      continue;
    }
    if (ch == "'") {
      inSingle = true;
      continue;
    }
    if (ch == '"') {
      inDouble = true;
      continue;
    }
    if (ch == open) {
      depth++;
    } else if (ch == close) {
      depth--;
      if (depth == 0) return i;
    }
  }
  return -1;
}

String _stripCommentsPreserveStrings(String src) {
  final out = StringBuffer();
  var inSingle = false;
  var inDouble = false;
  var inLineComment = false;
  var inBlockComment = false;

  for (var i = 0; i < src.length; i++) {
    final ch = src[i];
    final next = i + 1 < src.length ? src[i + 1] : '';

    if (inLineComment) {
      if (ch == '\n') {
        inLineComment = false;
        out.write('\n');
      }
      continue;
    }
    if (inBlockComment) {
      if (ch == '*' && next == '/') {
        inBlockComment = false;
        i++;
      }
      continue;
    }
    if (inSingle) {
      out.write(ch);
      if (ch == r'\' && i + 1 < src.length) {
        out.write(next);
        i++;
      } else if (ch == "'") {
        inSingle = false;
      }
      continue;
    }
    if (inDouble) {
      out.write(ch);
      if (ch == r'\' && i + 1 < src.length) {
        out.write(next);
        i++;
      } else if (ch == '"') {
        inDouble = false;
      }
      continue;
    }

    if (ch == '/' && next == '/') {
      inLineComment = true;
      i++;
      continue;
    }
    if (ch == '/' && next == '*') {
      inBlockComment = true;
      i++;
      continue;
    }
    if (ch == "'") inSingle = true;
    if (ch == '"') inDouble = true;
    out.write(ch);
  }
  return out.toString();
}

List<String> _splitTopLevel(String input, String separator) {
  final parts = <String>[];
  final buf = StringBuffer();
  var paren = 0;
  var brace = 0;
  var bracket = 0;
  var angle = 0;
  var inSingle = false;
  var inDouble = false;

  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    if (inSingle) {
      buf.write(ch);
      if (ch == r'\' && i + 1 < input.length) {
        buf.write(input[++i]);
      } else if (ch == "'") {
        inSingle = false;
      }
      continue;
    }
    if (inDouble) {
      buf.write(ch);
      if (ch == r'\' && i + 1 < input.length) {
        buf.write(input[++i]);
      } else if (ch == '"') {
        inDouble = false;
      }
      continue;
    }
    if (ch == "'") {
      inSingle = true;
      buf.write(ch);
      continue;
    }
    if (ch == '"') {
      inDouble = true;
      buf.write(ch);
      continue;
    }

    if (ch == '(') paren++;
    if (ch == ')') paren--;
    if (ch == '{') brace++;
    if (ch == '}') brace--;
    if (ch == '[') bracket++;
    if (ch == ']') bracket--;
    if (ch == '<') angle++;
    if (ch == '>' && angle > 0) angle--;

    if (ch == separator &&
        paren == 0 &&
        brace == 0 &&
        bracket == 0 &&
        angle == 0) {
      parts.add(buf.toString());
      buf.clear();
    } else {
      buf.write(ch);
    }
  }
  if (buf.isNotEmpty) {
    parts.add(buf.toString());
  }
  return parts;
}

int _findTopLevelChar(String input, String target) {
  var paren = 0;
  var brace = 0;
  var bracket = 0;
  var angle = 0;
  var inSingle = false;
  var inDouble = false;

  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    if (inSingle) {
      if (ch == r'\') {
        i++;
      } else if (ch == "'") {
        inSingle = false;
      }
      continue;
    }
    if (inDouble) {
      if (ch == r'\') {
        i++;
      } else if (ch == '"') {
        inDouble = false;
      }
      continue;
    }
    if (ch == "'") {
      inSingle = true;
      continue;
    }
    if (ch == '"') {
      inDouble = true;
      continue;
    }
    if (ch == '(') paren++;
    if (ch == ')') paren--;
    if (ch == '{') brace++;
    if (ch == '}') brace--;
    if (ch == '[') bracket++;
    if (ch == ']') bracket--;
    if (ch == '<') angle++;
    if (ch == '>' && angle > 0) angle--;

    if (ch == target &&
        paren == 0 &&
        brace == 0 &&
        bracket == 0 &&
        angle == 0) {
      return i;
    }
  }
  return -1;
}

int _deltaBraces(String line) {
  var delta = 0;
  var inSingle = false;
  var inDouble = false;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (inSingle) {
      if (ch == r'\') {
        i++;
      } else if (ch == "'") {
        inSingle = false;
      }
      continue;
    }
    if (inDouble) {
      if (ch == r'\') {
        i++;
      } else if (ch == '"') {
        inDouble = false;
      }
      continue;
    }
    if (ch == '/' && i + 1 < line.length && line[i + 1] == '/') {
      break;
    }
    if (ch == "'") {
      inSingle = true;
    } else if (ch == '"') {
      inDouble = true;
    } else if (ch == '{') {
      delta++;
    } else if (ch == '}') {
      delta--;
    }
  }
  return delta;
}

// ---------------------------------------------------------------------------
// Markdown generators
// ---------------------------------------------------------------------------

const Map<String, String> _familyDisplayTitles = <String, String>{
  'core': 'Core Charts',
  'finance': 'Finance Charts',
  'quality': 'Quality Charts',
  'category': 'Category Charts',
  'distribution': 'Distribution Charts',
  'matrix': 'Matrix Charts',
  'diagram': 'Diagram Charts',
  'flow': 'Flow, Tree & Profile Charts',
  'hybrid': 'Hybrid Charts',
  'science': 'Science Charts',
  'earth': 'Earth & Lab Science Charts',
};

const Map<String, String> _familySidebarLabels = <String, String>{
  'core': 'Core',
  'finance': 'Finance',
  'quality': 'Quality',
  'category': 'Category',
  'distribution': 'Distribution',
  'matrix': 'Matrix',
  'diagram': 'Diagram',
  'flow': 'Flow & Profile',
  'hybrid': 'Hybrid',
  'science': 'Science',
  'earth': 'Earth & Lab',
};

String _renderFamilyIndex({
  required Map<String, dynamic> family,
  required int weight,
  required List<Map<String, dynamic>> charts,
}) {
  final id = family['id'] as String;
  final title =
      _familyDisplayTitles[id] ?? _titleCaseFamily(family['title'] as String);
  final linkTitle = _familySidebarLabels[id] ?? title;
  final blurb = family['blurb'] as String;

  var exampleCount = 0;
  var baseCount = 0;
  for (final c in charts) {
    exampleCount += (c['examples'] as List<dynamic>).length;
    if (c['group'] == 'base') baseCount++;
  }
  final derivedCount = charts.length - baseCount;

  final buf = StringBuffer()
    ..writeln('---')
    ..writeln('title: ${_yamlQuote(title)}')
    ..writeln('linkTitle: ${_yamlQuote(linkTitle)}')
    ..writeln('weight: $weight')
    ..writeln('description: ${_yamlQuote(blurb)}')
    ..writeln('sidebar:')
    ..writeln('  open: false')
    ..writeln('---')
    ..writeln()
    ..writeln(blurb)
    ..writeln()
    ..writeln(
      '**${charts.length} charts** '
      '(${baseCount > 0 ? '$baseCount Base, ' : ''}$derivedCount Derived) · '
      '**$exampleCount interactive examples** · '
      'All charts automatically track `BuiScope.themeOf(context)` and `BuiChartThemeScope`.',
    )
    ..writeln()
    ..writeln('{{< cards cols="2" >}}');

  for (final c in charts) {
    final slug = c['slug'] as String;
    final name = c['name'] as String;
    final className = c['dartClassName'] as String;
    final count = (c['examples'] as List<dynamic>).length;
    final doc = c['doc'] as Map<String, dynamic>?;
    final tagline = (doc?['tagline'] as String?)?.trim() ?? '';
    final summaryLine = tagline.isNotEmpty ? tagline : (c['blurb'] as String);
    final subtitle = '$className · $count examples — $summaryLine';

    buf.writeln(
      '  {{< card link="$slug/" '
      'title="${_attrEscape(name)}" '
      'subtitle="${_attrEscape(_truncate(subtitle, 140))}" >}}',
    );
  }

  buf
    ..writeln('{{< /cards >}}')
    ..writeln();

  return buf.toString();
}

String _renderChartPage({
  required Map<String, dynamic> chart,
  required List<_ParamInfo> params,
  required Map<String, String> slugToFamily,
  required Map<String, String> slugToName,
}) {
  final order = chart['order'] as int;
  final slug = chart['slug'] as String;
  final name = chart['name'] as String;
  final className = chart['dartClassName'] as String;
  final groupLabel = chart['groupLabel'] as String;
  final familyId = chart['family'] as String;
  final familyTitle =
      _familyDisplayTitles[familyId] ??
      _titleCaseFamily(chart['familyTitle'] as String);
  final blurb = (chart['blurb'] as String).trim();
  final doc = chart['doc'] as Map<String, dynamic>?;
  final examples = (chart['examples'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  final tagline = (doc?['tagline'] as String?)?.trim() ?? '';
  final summary = (doc?['summary'] as String?)?.trim() ?? '';
  final anatomy = (doc?['anatomy'] as String?)?.trim() ?? '';
  final useWhen = ((doc?['useWhen'] as List<dynamic>?) ?? const <dynamic>[])
      .cast<String>();
  final avoidWhen = ((doc?['avoidWhen'] as List<dynamic>?) ?? const <dynamic>[])
      .cast<String>();
  final reading = ((doc?['reading'] as List<dynamic>?) ?? const <dynamic>[])
      .cast<String>();
  final tips = ((doc?['tips'] as List<dynamic>?) ?? const <dynamic>[])
      .cast<String>();
  final related = ((doc?['related'] as List<dynamic>?) ?? const <dynamic>[])
      .cast<Map<String, dynamic>>();

  final firstTitle = examples.isNotEmpty
      ? (examples.first['title'] as String)
      : name;
  final pageDescription = tagline.isNotEmpty ? tagline : blurb;

  final buf = StringBuffer()
    ..writeln('---')
    ..writeln('title: ${_yamlQuote(name)}')
    ..writeln('weight: $order')
    ..writeln('description: ${_yamlQuote(_truncate(pageDescription, 180))}')
    ..writeln('---')
    ..writeln()
    ..writeln(
      '**$groupLabel Chart · #$order** · '
      'Family: [$familyTitle](../) · '
      'Widget: `$className` · '
      '**${examples.length} runnable examples**',
    )
    ..writeln();

  if (tagline.isNotEmpty) {
    buf
      ..writeln(_rewriteProse(tagline, slugToFamily))
      ..writeln();
  } else if (blurb.isNotEmpty) {
    buf
      ..writeln(_rewriteProse(blurb, slugToFamily))
      ..writeln();
  }

  // Single interactive Flutter Web stage at the top (zero multi-WebGL bloat).
  buf
    ..writeln(
      '{{< flutter-stage '
      'id="chart-stage" '
      'route="/chart/$slug?variant=0" '
      'height="460px" '
      'title="${_attrEscape(name)}" '
      'subtitle="${_attrEscape(firstTitle)}" >}}',
    )
    ..writeln();

  // Overview section.
  buf.writeln('## Overview');
  buf.writeln();
  if (summary.isNotEmpty) {
    buf
      ..writeln(_rewriteProse(summary, slugToFamily))
      ..writeln();
  }
  if (anatomy.isNotEmpty) {
    buf
      ..writeln(_rewriteProse(anatomy, slugToFamily))
      ..writeln();
  }

  buf
    ..writeln('### Blender Parity Features')
    ..writeln()
    ..writeln(
      '- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.',
    )
    ..writeln(
      '- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.',
    )
    ..writeln(
      '- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.',
    )
    ..writeln(
      '- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.',
    )
    ..writeln();

  // Runnable Variations section (all examples switching the single stage above).
  buf
    ..writeln('## Interactive Variations (${examples.length})')
    ..writeln()
    ..writeln(
      'Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.',
    )
    ..writeln();

  for (var i = 0; i < examples.length; i++) {
    final ex = examples[i];
    final exTitle = (ex['title'] as String).trim();
    final exDesc = (ex['description'] as String).trim();
    final rawSnippet = (ex['codeSnippet'] as String).trim();
    final snippet = rawSnippet.isNotEmpty
        ? rawSnippet
        : _fallbackDartSnippet(className: className, slug: slug, variant: i);
    final indexLabel = (i + 1).toString().padLeft(2, '0');
    final openAttr = i == 0 ? ' open="true"' : '';

    buf.writeln(
      '{{< flutter-variant '
      'stage="chart-stage" '
      'index="$indexLabel" '
      'title="${_attrEscape(exTitle)}" '
      'subtitle="${_attrEscape(exDesc)}" '
      'route="/chart/$slug?variant=$i"$openAttr >}}',
    );
    if (exDesc.isNotEmpty) {
      buf
        ..writeln(_rewriteProse(exDesc, slugToFamily))
        ..writeln();
    }
    buf
      ..writeln('```dart')
      ..writeln(snippet)
      ..writeln('```')
      ..writeln('{{< /flutter-variant >}}')
      ..writeln();
  }

  // API Reference table.
  buf
    ..writeln('## API Reference (`$className`)')
    ..writeln()
    ..writeln(
      'Shared styling, scaffolding, legend, and tooltip primitives are documented under '
      '[BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), '
      '[BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), '
      '[BuiChartLegend](../../primitives/bui-chart-legend/), and '
      '[BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).',
    )
    ..writeln();

  if (params.isNotEmpty) {
    buf
      ..writeln('| Parameter | Type | Default | Description |')
      ..writeln('| :--- | :--- | :--- | :--- |');
    for (final param in params) {
      buf.writeln(
        '| `${_tableEscape(param.name)}` '
        '| `${_tableEscape(param.type)}` '
        '| ${_tableEscape(param.defaultValue)} '
        '| ${_tableEscape(_rewriteProse(param.description, slugToFamily))} |',
      );
    }
    buf.writeln();
  } else {
    buf
      ..writeln(
        'Construct `$className` directly or resolve its canonical hero via '
        '`BuiChartRegistry.bySlug(\'$slug\')!.buildHero(context)`.',
      )
      ..writeln();
  }

  // Guidance & Tips.
  if (useWhen.isNotEmpty || avoidWhen.isNotEmpty) {
    buf
      ..writeln('## Design Guidance')
      ..writeln();
    if (useWhen.isNotEmpty) {
      buf
        ..writeln('### When to Use')
        ..writeln();
      for (final item in useWhen) {
        buf.writeln('- ${_rewriteProse(item, slugToFamily)}');
      }
      buf.writeln();
    }
    if (avoidWhen.isNotEmpty) {
      buf
        ..writeln('### When to Avoid')
        ..writeln();
      for (final item in avoidWhen) {
        buf.writeln('- ${_rewriteProse(item, slugToFamily)}');
      }
      buf.writeln();
    }
  }

  if (reading.isNotEmpty || tips.isNotEmpty) {
    buf
      ..writeln('## Reading & Practical Tips')
      ..writeln();
    for (final item in reading) {
      buf.writeln('- ${_rewriteProse(item, slugToFamily)}');
    }
    for (final item in tips) {
      buf.writeln('- ${_rewriteProse(item, slugToFamily)}');
    }
    buf.writeln();
  }

  if (related.isNotEmpty) {
    final validRelated = related
        .where((Map<String, dynamic> r) => slugToFamily.containsKey(r['slug']))
        .toList();
    if (validRelated.isNotEmpty) {
      buf
        ..writeln('## Related Charts')
        ..writeln();
      for (final r in validRelated) {
        final relSlug = r['slug'] as String;
        final relFamily = slugToFamily[relSlug]!;
        final relName = slugToName[relSlug] ?? relSlug;
        final why = (r['why'] as String).trim();
        buf.writeln(
          '- [$relName](../../$relFamily/$relSlug/): '
          '${_rewriteProse(why, slugToFamily)}',
        );
      }
      buf.writeln();
    }
  }

  return buf.toString();
}

String _renderAllChartsCatalog({
  required List<Map<String, dynamic>> families,
  required List<Map<String, dynamic>> charts,
  required Map<String, List<Map<String, dynamic>>> chartsByFamily,
}) {
  var totalExamples = 0;
  var baseCount = 0;
  for (final c in charts) {
    totalExamples += (c['examples'] as List<dynamic>).length;
    if ((c['group'] as String?) == 'base') {
      baseCount++;
    }
  }
  final derivedCount = charts.length - baseCount;

  final buf = StringBuffer()
    ..writeln('---')
    ..writeln('title: "All ${charts.length} Charts Catalog"')
    ..writeln('linkTitle: "All ${charts.length} Charts"')
    ..writeln('weight: 30')
    ..writeln(
      'description: "Complete searchable reference table of all ${charts.length} flutter_bui_charts widgets across ${families.length} families ($totalExamples runnable examples)."',
    )
    ..writeln('---')
    ..writeln()
    ..writeln(
      '`flutter_bui_charts` ships **${charts.length} charts** (`$baseCount Base` + `$derivedCount Derived`) '
      'organized into **${families.length} families** with **$totalExamples runnable examples** '
      'and **4 multi-panel workspace dashboards**.',
    )
    ..writeln()
    ..writeln('## Summary by Family')
    ..writeln()
    ..writeln('| Family | Charts | Examples | Focus |')
    ..writeln('| :--- | :---: | :---: | :--- |');

  for (final f in families) {
    final id = f['id'] as String;
    final title =
        _familyDisplayTitles[id] ?? _titleCaseFamily(f['title'] as String);
    final blurb = f['blurb'] as String;
    final list = chartsByFamily[id]!;
    final exSum = list.fold<int>(
      0,
      (int acc, Map<String, dynamic> c) =>
          acc + (c['examples'] as List<dynamic>).length,
    );
    buf.writeln(
      '| [$title](../../components/$id/) '
      '| ${list.length} '
      '| $exSum '
      '| ${_tableEscape(blurb)} |',
    );
  }

  buf
    ..writeln()
    ..writeln('## Complete 80-Chart Directory')
    ..writeln()
    ..writeln(
      '| # | Chart | Widget Class | Tier | Family | Examples | Description |',
    )
    ..writeln('| :---: | :--- | :--- | :---: | :--- | :---: | :--- |');

  for (final c in charts) {
    final order = c['order'] as int;
    final slug = c['slug'] as String;
    final name = c['name'] as String;
    final className = c['dartClassName'] as String;
    final groupLabel = c['groupLabel'] as String;
    final familyId = c['family'] as String;
    final familyLabel = _familySidebarLabels[familyId] ?? familyId;
    final exCount = (c['examples'] as List<dynamic>).length;
    final doc = c['doc'] as Map<String, dynamic>?;
    final tagline = (doc?['tagline'] as String?)?.trim() ?? '';
    final desc = tagline.isNotEmpty ? tagline : (c['blurb'] as String);

    buf.writeln(
      '| $order '
      '| [$name](../../components/$familyId/$slug/) '
      '| `$className` '
      '| $groupLabel '
      '| [$familyLabel](../../components/$familyId/) '
      '| $exCount '
      '| ${_tableEscape(_truncate(desc, 120))} |',
    );
  }

  buf.writeln();
  return buf.toString();
}

String _fallbackDartSnippet({
  required String className,
  required String slug,
  required int variant,
}) {
  return '''// Render $className variation #${variant + 1} from the canonical catalog:
final spec = BuiChartRegistry.bySlug('$slug')!;
final chartWidget = spec.examples[$variant].builder(context);''';
}

String _titleCaseFamily(String raw) {
  if (raw.isEmpty) return raw;
  return raw.replaceFirstMapped(RegExp(r'charts$'), (_) => 'Charts');
}

String _rewriteProse(String text, Map<String, String> slugToFamily) {
  var out = text;

  // Rewrite upstream `/charts/<slug>` links to relative Hugo paths.
  out = out.replaceAllMapped(RegExp(r'\]\(/charts/([a-z0-9-]+)\)'), (Match m) {
    final targetSlug = m.group(1)!;
    final targetFamily = slugToFamily[targetSlug];
    if (targetFamily == null) {
      return '](../../)';
    }
    return '](../../$targetFamily/$targetSlug/)';
  });

  // Escape bare `<Tag>` JSX/RSX mentions outside inline backticks so Goldmark
  // (`unsafe: true`) does not emit raw HTML tags.
  final segments = out.split('`');
  for (var i = 0; i < segments.length; i += 2) {
    segments[i] = segments[i].replaceAllMapped(
      RegExp(r'<([A-Z][A-Za-z0-9_]*)>'),
      (Match m) => '`${m.group(0)}`',
    );
  }
  out = segments.join('`');

  return out;
}

String _yamlQuote(String value) {
  final clean = value.replaceAll(RegExp(r'\s+'), ' ').trim();
  final escaped = clean.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
  return '"$escaped"';
}

String _attrEscape(String value) {
  return value.replaceAll(RegExp(r'\s+'), ' ').trim().replaceAll('"', '&quot;');
}

String _tableEscape(String value) {
  return value.replaceAll(RegExp(r'\s+'), ' ').trim().replaceAll('|', r'\|');
}

String _truncate(String value, int maxLen) {
  final clean = value.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (clean.length <= maxLen) return clean;
  return '${clean.substring(0, maxLen - 1).trimRight()}…';
}
