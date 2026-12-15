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

// Deterministic asset & preset extractor from upstream BUI C headers/sources.
//
// Usage (from flutter-bui root or anywhere):
//   dart run tool/generate_from_bui.dart [--check] [path-to-BUI]
//
// Generates (inside packages/flutter_bui/):
//   1. packages/flutter_bui/assets/fonts/InterVariable.ttf
//      (from gpu/extern/font_inter.h)
//   2. packages/flutter_bui/lib/src/theme/bui_theme_presets.g.dart
//      (from kit/intern/kit_theme_presets.c)
//   3. packages/flutter_bui/assets/icons/bui_icons.bin +
//      packages/flutter_bui/lib/src/icons/bui_icons_data.g.dart
//      (from kit/intern/kit_icons_svg.c + kit/intern/kit_icons_data.c)

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:vector_graphics_compiler/vector_graphics_compiler.dart' as vgc;

const String _generatedLicenseHeader = '''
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
''';

const Set<String> _dartReservedWords = <String>{
  'abstract',
  'as',
  'assert',
  'async',
  'await',
  'base',
  'break',
  'case',
  'catch',
  'class',
  'const',
  'continue',
  'covariant',
  'default',
  'deferred',
  'do',
  'dynamic',
  'else',
  'enum',
  'export',
  'extends',
  'extension',
  'external',
  'factory',
  'false',
  'final',
  'finally',
  'for',
  'Function',
  'get',
  'hide',
  'if',
  'implements',
  'import',
  'in',
  'interface',
  'is',
  'late',
  'library',
  'mixin',
  'new',
  'null',
  'of',
  'on',
  'operator',
  'part',
  'required',
  'rethrow',
  'return',
  'sealed',
  'set',
  'show',
  'static',
  'super',
  'switch',
  'sync',
  'this',
  'throw',
  'true',
  'try',
  'typedef',
  'var',
  'void',
  'when',
  'while',
  'with',
  'yield',
  'all',
  'byName',
  'byId',
  'names',
};

/// Folds Rec.709 RGB luminance (`0.2126*R + 0.7152*G + 0.0722*B`) into alpha
/// on pure white `(255, 255, 255)`, matching `svg_bitmap` in `kit_draw.c` so
/// runtime tinting is a single GPU `BlendMode.srcIn` pass.
class _Rec709LuminanceAlphaMapper extends vgc.ColorMapper {
  _Rec709LuminanceAlphaMapper();

  @override
  vgc.Color substitute(
    String? id,
    String elementName,
    String attributeName,
    vgc.Color color,
  ) {
    final a = (color.value >>> 24) & 0xFF;
    if (a == 0) {
      return const vgc.Color.fromARGB(0, 255, 255, 255);
    }
    final r = color.r;
    final g = color.g;
    final b = color.b;
    final gray = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    final outA = ((gray * a) / 255.0 + 0.5).floor().clamp(0, 255);
    return vgc.Color.fromARGB(outA, 255, 255, 255);
  }
}

void main(List<String> args) {
  var checkOnly = false;
  String? buiArg;

  for (final arg in args) {
    if (arg == '--check' || arg == '--dry-run') {
      checkOnly = true;
    } else if (arg == '-h' || arg == '--help') {
      stdout.writeln(
        'Usage: dart run tool/generate_from_bui.dart [--check] [path-to-BUI]',
      );
      return;
    } else if (arg.startsWith('-')) {
      stderr.writeln('Error: unknown flag "$arg".');
      exit(2);
    } else if (buiArg == null) {
      buiArg = arg;
    } else {
      stderr.writeln('Error: unexpected positional argument "$arg".');
      exit(2);
    }
  }

  final workspaceRoot = _resolveWorkspaceRoot();
  final targetDir = p.join(workspaceRoot, 'packages', 'flutter_bui');
  if (!File(p.join(targetDir, 'pubspec.yaml')).existsSync()) {
    stderr.writeln(
      'Error: expected packages/flutter_bui/pubspec.yaml under $workspaceRoot.',
    );
    exit(1);
  }

  final buiDir = buiArg != null
      ? p.normalize(p.absolute(buiArg))
      : p.normalize(p.join(workspaceRoot, '..', 'BUI'));

  if (!Directory(buiDir).existsSync()) {
    stderr.writeln('Error: BUI directory not found at $buiDir');
    exit(1);
  }

  stdout.writeln(
    '${checkOnly ? 'Checking' : 'Generating'} Flutter-BUI assets from $buiDir '
    'against $targetDir ...',
  );

  final fontBytes = _extractInterFontBytes(buiDir);
  final themeSource = _formatDartSource(
    _buildThemePresetsSource(buiDir),
    'bui_theme_presets.g.dart',
  );
  final iconsResult = _buildIconsArtifacts(buiDir);
  final iconsSource = _formatDartSource(
    iconsResult.dartSource,
    'bui_icons_data.g.dart',
  );

  final expectedFiles = <String, Uint8List>{
    p.join(targetDir, 'assets', 'fonts', 'InterVariable.ttf'): fontBytes,
    p.join(targetDir, 'lib', 'src', 'theme', 'bui_theme_presets.g.dart'):
        Uint8List.fromList(utf8.encode(themeSource)),
    p.join(targetDir, 'assets', 'icons', 'bui_icons.bin'): iconsResult.binBytes,
    p.join(targetDir, 'lib', 'src', 'icons', 'bui_icons_data.g.dart'):
        Uint8List.fromList(utf8.encode(iconsSource)),
  };

  if (checkOnly) {
    final drifted = <String>[];
    for (final entry in expectedFiles.entries) {
      final file = File(entry.key);
      final rel = p.relative(entry.key, from: workspaceRoot);
      if (!file.existsSync()) {
        drifted.add('$rel (missing)');
        continue;
      }
      final existing = file.readAsBytesSync();
      if (!_bytesEqual(existing, entry.value)) {
        drifted.add('$rel (out of date)');
      }
    }
    if (drifted.isNotEmpty) {
      stderr.writeln(
        'Error: generated BUI assets are out of date:\n'
        '${drifted.map((String e) => '  - $e').join('\n')}\n'
        'Run: mise exec -- dart run tool/generate_from_bui.dart',
      );
      exit(1);
    }
    stdout.writeln('  [OK] All 4 generated BUI artifacts are up to date.');
    return;
  }

  for (final entry in expectedFiles.entries) {
    File(entry.key)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(entry.value);
  }
  stdout.writeln(
    '  [OK] Extracted InterVariable.ttf (${fontBytes.length} bytes)',
  );
  stdout.writeln('  [OK] Generated bui_theme_presets.g.dart (Dark & Light)');
  stdout.writeln(
    '  [OK] Compiled ${iconsResult.svgCount} SVGs -> bui_icons.bin '
    '(${iconsResult.binBytes.length} bytes) + '
    '${iconsResult.proceduralCount} procedural icons = '
    '${iconsResult.totalCount} total icons!',
  );
  stdout.writeln('Done! All assets and generated Dart sources are up to date.');
}

String _resolveWorkspaceRoot() {
  final scriptDir = p.dirname(Platform.script.toFilePath());
  final fromScript = p.normalize(p.join(scriptDir, '..'));
  if (File(
    p.join(fromScript, 'packages', 'flutter_bui', 'pubspec.yaml'),
  ).existsSync()) {
    return fromScript;
  }
  final cwd = Directory.current.path;
  if (File(
    p.join(cwd, 'packages', 'flutter_bui', 'pubspec.yaml'),
  ).existsSync()) {
    return cwd;
  }
  throw StateError(
    'Could not locate flutter-bui workspace root containing '
    'packages/flutter_bui/pubspec.yaml.',
  );
}

bool _bytesEqual(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

String _formatDartSource(String source, String fileName) {
  final tempDir = Directory.systemTemp.createTempSync('bui_gen_fmt_');
  try {
    final file = File(p.join(tempDir.path, fileName))
      ..writeAsStringSync(source);
    final result = Process.runSync(Platform.resolvedExecutable, <String>[
      'format',
      file.path,
    ]);
    if (result.exitCode != 0) {
      throw StateError(
        'dart format failed on $fileName (exit ${result.exitCode}):\n'
        '${result.stderr}',
      );
    }
    return file.readAsStringSync();
  } finally {
    try {
      tempDir.deleteSync(recursive: true);
    } catch (_) {
      // Best-effort cleanup.
    }
  }
}

int _requireIndexOf(
  String haystack,
  String needle,
  String context, {
  int start = 0,
}) {
  final idx = haystack.indexOf(needle, start);
  if (idx < 0) {
    throw StateError('Failed to locate "$needle" in $context.');
  }
  return idx;
}

RegExpMatch _requireMatch(RegExp pattern, String input, String context) {
  final match = pattern.firstMatch(input);
  if (match == null) {
    throw StateError(
      'Failed to match expected pattern ${pattern.pattern} in $context.',
    );
  }
  return match;
}

Uint8List _extractInterFontBytes(String buiDir) {
  final headerPath = p.join(buiDir, 'gpu', 'extern', 'font_inter.h');
  final file = File(headerPath);
  if (!file.existsSync()) {
    throw StateError('Missing upstream font header at $headerPath.');
  }
  final content = file.readAsStringSync();

  final startBrace = content.indexOf('{');
  final endBrace = content.lastIndexOf('}');
  if (startBrace < 0 || endBrace <= startBrace) {
    throw StateError('Failed to locate byte array in $headerPath');
  }

  final body = content.substring(startBrace + 1, endBrace);
  final bytes = <int>[];
  final numRegex = RegExp(r'\d+');
  for (final m in numRegex.allMatches(body)) {
    bytes.add(int.parse(m.group(0)!));
  }

  if (bytes.length < 16) {
    throw StateError(
      'InterVariable.ttf byte array in $headerPath is unexpectedly small '
      '(${bytes.length} bytes).',
    );
  }
  if (bytes[0] != 0 || bytes[1] != 1 || bytes[2] != 0 || bytes[3] != 0) {
    throw StateError('Invalid TrueType SFNT magic header in $headerPath');
  }

  return Uint8List.fromList(bytes);
}

int _rgbaToArgb(int rgba) {
  final a = rgba & 0xFF;
  final rgb = (rgba >>> 8) & 0xFFFFFF;
  return ((a << 24) | rgb) & 0xFFFFFFFF;
}

String _hexColor(int argb) =>
    'Color(0x${argb.toRadixString(16).toUpperCase().padLeft(8, '0')})';

String _buildThemePresetsSource(String buiDir) {
  final themePath = p.join(buiDir, 'kit', 'intern', 'kit_theme_presets.c');
  final file = File(themePath);
  if (!file.existsSync()) {
    throw StateError('Missing upstream theme presets at $themePath.');
  }
  final content = file.readAsStringSync();

  String parseThemeBlock(String cVarName, String themeName, String brightness) {
    final marker = 'const BKTheme $cVarName = {';
    final start = _requireIndexOf(content, marker, themePath);
    final end = _requireIndexOf(
      content,
      '};',
      '$themePath ($cVarName)',
      start: start,
    );
    final block = content.substring(start + marker.length, end);

    const wcolNames = <String>[
      'regular',
      'tool',
      'toggle',
      'radio',
      'option',
      'textfield',
      'num',
      'numslider',
      'menu',
      'pulldown',
      'menuBack',
      'menuItem',
      'listItem',
      'box',
      'scroll',
      'progress',
      'tooltip',
      'tab',
      'pieMenu',
      'curve',
    ];

    final wcolRegex = RegExp(
      r'\{\s*'
      r'RGBA\(0x([0-9a-fA-F]+)u\),\s*'
      r'RGBA\(0x([0-9a-fA-F]+)u\),\s*'
      r'RGBA\(0x([0-9a-fA-F]+)u\),\s*'
      r'RGBA\(0x([0-9a-fA-F]+)u\),\s*'
      r'RGBA\(0x([0-9a-fA-F]+)u\),\s*'
      r'RGBA\(0x([0-9a-fA-F]+)u\),\s*'
      r'RGBA\(0x([0-9a-fA-F]+)u\),\s*'
      r'(-?\d+),\s*(-?\d+),\s*(-?\d+),\s*([0-9.]+)f\s*\}',
    );

    final wcolMatches = wcolRegex.allMatches(block).toList();
    if (wcolMatches.length != 20) {
      throw StateError(
        'Expected 20 BKWCol entries in $cVarName, got ${wcolMatches.length}',
      );
    }

    final sb = StringBuffer();
    sb.writeln("  name: '$themeName',");
    sb.writeln('  brightness: $brightness,');

    for (var i = 0; i < 20; i++) {
      final m = wcolMatches[i];
      int c(int idx) => _rgbaToArgb(int.parse(m.group(idx)!, radix: 16));
      final shaded = int.parse(m.group(8)!) != 0;
      final shadeTop = int.parse(m.group(9)!);
      final shadeDown = int.parse(m.group(10)!);
      final roundness = double.parse(m.group(11)!);

      sb.writeln('  ${wcolNames[i]}: BuiWidgetColors(');
      sb.writeln('    outline: ${_hexColor(c(1))},');
      sb.writeln('    outlineSelected: ${_hexColor(c(2))},');
      sb.writeln('    inner: ${_hexColor(c(3))},');
      sb.writeln('    innerSelected: ${_hexColor(c(4))},');
      sb.writeln('    item: ${_hexColor(c(5))},');
      sb.writeln('    text: ${_hexColor(c(6))},');
      sb.writeln('    textSelected: ${_hexColor(c(7))},');
      sb.writeln('    shaded: $shaded,');
      sb.writeln('    shadeTop: $shadeTop,');
      sb.writeln('    shadeDown: $shadeDown,');
      sb.writeln('    roundness: $roundness,');
      sb.writeln('  ),');
    }

    final tail = block.substring(wcolMatches.last.end);
    final rgbaTail = RegExp(r'RGBA\(0x([0-9a-fA-F]+)u\)')
        .allMatches(tail)
        .map((m) => _rgbaToArgb(int.parse(m.group(1)!, radix: 16)))
        .toList();
    if (rgbaTail.length != 27) {
      throw StateError(
        'Expected 27 standalone RGBA colors in $cVarName, got ${rgbaTail.length}',
      );
    }

    final shadowFacMatch = _requireMatch(
      RegExp(r'([0-9.]+)f,\s*/\*\s*menu_shadow_fac\s*\*/'),
      tail,
      '$cVarName menu_shadow_fac',
    );
    final shadowWidthMatch = _requireMatch(
      RegExp(r'(\d+),\s*/\*\s*menu_shadow_width\s*\*/'),
      tail,
      '$cVarName menu_shadow_width',
    );
    final panelRoundMatch = _requireMatch(
      RegExp(r'([0-9.]+)f,\s*/\*\s*panel_roundness\s*\*/'),
      tail,
      '$cVarName panel_roundness',
    );

    const standaloneFieldsFirst12 = <String>[
      'regionBg',
      'headerBg',
      'tabsBg',
      'panelHeader',
      'panelBack',
      'panelSubBack',
      'panelOutline',
      'text',
      'textHi',
      'emboss',
      'cursor',
      'selection',
    ];
    for (var i = 0; i < 12; i++) {
      sb.writeln('  ${standaloneFieldsFirst12[i]}: ${_hexColor(rgbaTail[i])},');
    }
    sb.writeln(
      '  menuShadowFactor: ${double.parse(shadowFacMatch.group(1)!)},',
    );
    sb.writeln('  menuShadowWidth: ${int.parse(shadowWidthMatch.group(1)!)},');
    sb.writeln('  panelRoundness: ${double.parse(panelRoundMatch.group(1)!)},');

    const standaloneFieldsLast15 = <String>[
      'fileBack',
      'fileText',
      'fileHeader',
      'fileRowAlternate',
      'nodeBack',
      'nodeGrid',
      'nodeWire',
      'nodeBody',
      'nodeOutline',
      'nodeSelected',
      'nodeActive',
      'areaHeader',
      'editorBorder',
      'editorOutline',
      'editorOutlineActive',
    ];
    for (var i = 0; i < 15; i++) {
      sb.writeln(
        '  ${standaloneFieldsLast15[i]}: ${_hexColor(rgbaTail[12 + i])},',
      );
    }
    return sb.toString();
  }

  final out = StringBuffer()
    ..write(_generatedLicenseHeader)
    ..writeln()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln(
      '// Generated by tool/generate_from_bui.dart from kit_theme_presets.c.',
    )
    ..writeln()
    ..writeln("import 'dart:ui' show Brightness, Color;")
    ..writeln()
    ..writeln("import 'bui_theme_data.dart';")
    ..writeln("import 'bui_widget_colors.dart';")
    ..writeln()
    ..writeln('const BuiThemeData buiDarkThemePreset = BuiThemeData(')
    ..write(parseThemeBlock('bk_theme_dark', 'dark', 'Brightness.dark'))
    ..writeln(');')
    ..writeln()
    ..writeln('const BuiThemeData buiLightThemePreset = BuiThemeData(')
    ..write(parseThemeBlock('bk_theme_light', 'light', 'Brightness.light'))
    ..writeln(');');

  return out.toString();
}

class _ParsedSvgIcon {
  const _ParsedSvgIcon(this.name, this.kind, this.svg);
  final String name;
  final int kind;
  final String svg;
}

class _ParsedProcOp {
  const _ParsedProcOp({
    required this.op,
    required this.colorMode,
    required this.k,
    required this.rgba,
    required this.args,
    required this.ptsOffset,
    required this.npts,
  });

  final int op;
  final int colorMode;
  final double k;
  final List<double> rgba;
  final List<double> args;
  final int ptsOffset;
  final int npts;
}

class _ParsedProcDef {
  const _ParsedProcDef({
    required this.id,
    required this.name,
    required this.first,
    required this.count,
    required this.hasTint,
    required this.tint,
  });

  final int id;
  final String name;
  final int first;
  final int count;
  final bool hasTint;
  final List<double> tint;
}

class _IconsArtifacts {
  const _IconsArtifacts({
    required this.binBytes,
    required this.dartSource,
    required this.svgCount,
    required this.proceduralCount,
    required this.totalCount,
  });

  final Uint8List binBytes;
  final String dartSource;
  final int svgCount;
  final int proceduralCount;
  final int totalCount;
}

String _sanitizeSvg(String rawSvg) {
  var s = rawSvg;
  // Security & well-formedness sanitization:
  // 1. Strip XML DTD / ENTITY / script tags.
  s = s.replaceAll(RegExp(r'<!DOCTYPE[^>]*>', caseSensitive: false), '');
  s = s.replaceAll(RegExp(r'<!ENTITY[^>]*>', caseSensitive: false), '');
  s = s.replaceAll(
    RegExp(r'<script[\s\S]*?</script>', caseSensitive: false),
    '',
  );
  // 2. Fix Blender's minified SVGs containing stray </sodipodi:namedview>
  //    or unprefixed sodipodi/inkscape elements.
  s = s.replaceAll('</sodipodi:namedview>', '');
  s = s.replaceAll(RegExp(r'<sodipodi:namedview[^>]*/>'), '');
  s = s.replaceAll(
    RegExp(r'<sodipodi:namedview[\s\S]*?</sodipodi:namedview>'),
    '',
  );
  s = s.replaceAll(
    RegExp(r'\s+(?:sodipodi|inkscape):[a-zA-Z0-9_-]+="[^"]*"'),
    '',
  );
  return s;
}

List<_ParsedSvgIcon> _parseSvgIconsFile(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    throw StateError('Missing upstream SVG icons file at $path.');
  }
  final content = file.readAsStringSync();
  final start = _requireIndexOf(
    content,
    'const BKSvgIcon bk_svg_icons[] = {',
    path,
  );
  final end = content.lastIndexOf('};');
  if (end <= start) {
    throw StateError('Failed to locate closing "};" for bk_svg_icons in $path');
  }
  final body = content.substring(start, end);

  final results = <_ParsedSvgIcon>[];
  var i = _requireIndexOf(body, '{', path) + 1;
  final n = body.length;

  String readCString() {
    final sb = StringBuffer();
    while (i < n) {
      while (i < n &&
          (body[i] == ' ' ||
              body[i] == '\n' ||
              body[i] == '\r' ||
              body[i] == '\t')) {
        i++;
      }
      if (i >= n || body[i] != '"') break;
      i++; // skip opening quote
      while (i < n && body[i] != '"') {
        if (body[i] == '\\' && i + 1 < n) {
          i++;
          switch (body[i]) {
            case '"':
              sb.write('"');
            case '\\':
              sb.write('\\');
            case 'n':
              sb.write('\n');
            case 'r':
              sb.write('\r');
            case 't':
              sb.write('\t');
            default:
              sb.write(body[i]);
          }
        } else {
          sb.write(body[i]);
        }
        i++;
      }
      i++; // skip closing quote
    }
    return sb.toString();
  }

  while (i < n) {
    final entryStart = body.indexOf('{', i);
    if (entryStart < 0) break;
    i = entryStart + 1;
    final name = readCString();
    if (name.isEmpty) break;
    final comma1 = _requireIndexOf(
      body,
      ',',
      '$path (icon $name comma 1)',
      start: i,
    );
    final comma2 = _requireIndexOf(
      body,
      ',',
      '$path (icon $name comma 2)',
      start: comma1 + 1,
    );
    final kind = int.parse(body.substring(comma1 + 1, comma2).trim());
    i = comma2 + 1;
    final svg = readCString();
    final entryEnd = _requireIndexOf(
      body,
      '}',
      '$path (icon $name closing brace)',
      start: i,
    );
    i = entryEnd + 1;
    results.add(_ParsedSvgIcon(name, kind, svg));
  }
  return results;
}

String _toDartFieldName(String upperName) {
  final parts = upperName
      .toLowerCase()
      .split('_')
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'none';
  final sb = StringBuffer(parts.first);
  for (var i = 1; i < parts.length; i++) {
    final w = parts[i];
    sb.write(w[0].toUpperCase());
    if (w.length > 1) sb.write(w.substring(1));
  }
  var ident = sb.toString();
  if (RegExp(r'^[0-9]').hasMatch(ident)) {
    ident = 'icon$ident';
  }
  if (_dartReservedWords.contains(ident)) {
    ident = '${ident}Icon';
  }
  return ident;
}

int _floatRgbaToArgb(List<double> c) {
  int ch(double v) => (v * 255.0 + 0.5).floor().clamp(0, 255);
  return ((ch(c[3]) << 24) | (ch(c[0]) << 16) | (ch(c[1]) << 8) | ch(c[2])) &
      0xFFFFFFFF;
}

_IconsArtifacts _buildIconsArtifacts(String buiDir) {
  final svgPath = p.join(buiDir, 'kit', 'intern', 'kit_icons_svg.c');
  final svgIcons = _parseSvgIconsFile(svgPath);
  if (svgIcons.isEmpty) {
    throw StateError('No SVG icons parsed from $svgPath.');
  }

  // Parse procedural icons from kit_icons_data.c
  final procPath = p.join(buiDir, 'kit', 'intern', 'kit_icons_data.c');
  final procFile = File(procPath);
  if (!procFile.existsSync()) {
    throw StateError('Missing upstream procedural icons file at $procPath.');
  }
  final procContent = procFile.readAsStringSync();

  final opsStart = _requireIndexOf(
    procContent,
    'const BKIconOp bk_icon_ops[] = {',
    procPath,
  );
  final ptsStart = _requireIndexOf(
    procContent,
    'const float bk_icon_pts[][2] = {',
    procPath,
    start: opsStart,
  );
  final defsStart = _requireIndexOf(
    procContent,
    'const BKIconDef bk_icon_defs[] = {',
    procPath,
    start: ptsStart,
  );
  final defsEnd = _requireIndexOf(
    procContent,
    '};',
    '$procPath (bk_icon_defs)',
    start: defsStart,
  );

  final opsBlock = procContent.substring(opsStart, ptsStart);
  final ptsBlock = procContent.substring(ptsStart, defsStart);
  final defsBlock = procContent.substring(defsStart, defsEnd);

  final procOps = <_ParsedProcOp>[];
  final opLineRegex = RegExp(
    r'\{\s*(\d+),\s*(\d+),\s*([0-9.-]+)f,\s*'
    r'\{([0-9.,\s\-f]+)\},\s*\{([0-9.,\s\-f]+)\},\s*(\d+),\s*(\d+)\s*\}',
  );
  List<double> parseFloats(String s) => s
      .split(',')
      .map((e) => double.parse(e.trim().replaceAll('f', '')))
      .toList();

  for (final m in opLineRegex.allMatches(opsBlock)) {
    procOps.add(
      _ParsedProcOp(
        op: int.parse(m.group(1)!),
        colorMode: int.parse(m.group(2)!),
        k: double.parse(m.group(3)!),
        rgba: parseFloats(m.group(4)!),
        args: parseFloats(m.group(5)!),
        ptsOffset: int.parse(m.group(6)!),
        npts: int.parse(m.group(7)!),
      ),
    );
  }

  final procPts = <List<double>>[];
  final ptRegex = RegExp(r'\{\s*([0-9.-]+)f,\s*([0-9.-]+)f\s*\}');
  for (final m in ptRegex.allMatches(ptsBlock)) {
    procPts.add(<double>[double.parse(m.group(1)!), double.parse(m.group(2)!)]);
  }

  final procDefs = <_ParsedProcDef>[];
  final defRegex = RegExp(
    r'\{\s*"([^"]*)",\s*(\d+),\s*(\d+),\s*(\d+),\s*\{([0-9.,\s\-f]+)\}\s*\}',
  );
  var defIdx = 0;
  for (final m in defRegex.allMatches(defsBlock)) {
    procDefs.add(
      _ParsedProcDef(
        id: defIdx++,
        name: m.group(1)!,
        first: int.parse(m.group(2)!),
        count: int.parse(m.group(3)!),
        hasTint: int.parse(m.group(4)!) != 0,
        tint: parseFloats(m.group(5)!),
      ),
    );
  }

  // Compile all SVGs to .vec and pack with 8-byte alignment!
  final packBytes = BytesBuilder(copy: false);
  final offsets = <int>[];
  final lengths = <int>[];
  final monoMapper = _Rec709LuminanceAlphaMapper();
  final svgNameSet = <String>{};

  for (var idx = 0; idx < svgIcons.length; idx++) {
    final entry = svgIcons[idx];
    svgNameSet.add(entry.name);
    if (entry.name == 'NONE') {
      offsets.add(0);
      lengths.add(0);
      continue;
    }
    final sanitized = _sanitizeSvg(entry.svg);
    final vec = vgc.encodeSvg(
      xml: sanitized,
      debugName: entry.name,
      enableMaskingOptimizer: false,
      enableClippingOptimizer: false,
      enableOverdrawOptimizer: false,
      colorMapper: entry.kind >= 0 ? monoMapper : null,
    );

    // Pad to 8-byte alignment for VectorGraphicsCodec Float64List reads!
    final rem = packBytes.length % 8;
    if (rem != 0) {
      packBytes.add(Uint8List(8 - rem));
    }
    offsets.add(packBytes.length);
    lengths.add(vec.length);
    packBytes.add(vec);
  }

  final finalPack = packBytes.takeBytes();

  final extraProcDefs = procDefs
      .where(
        (d) => d.id > 0 && d.name.isNotEmpty && !svgNameSet.contains(d.name),
      )
      .toList();

  const opcodeNames = <String>[
    'BuiIconOpcode.line',
    'BuiIconOpcode.poly',
    'BuiIconOpcode.disc',
    'BuiIconOpcode.ring',
    'BuiIconOpcode.rect',
    'BuiIconOpcode.frame',
    'BuiIconOpcode.box',
  ];

  final anyHasTint = extraProcDefs.any((d) => d.hasTint);
  final out = StringBuffer()
    ..write(_generatedLicenseHeader)
    ..writeln()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln(
      '// Generated by tool/generate_from_bui.dart from kit_icons_svg.c & kit_icons_data.c.',
    )
    ..writeln();
  if (anyHasTint) {
    out.writeln("import 'dart:ui' show Color;");
    out.writeln();
  }
  out
    ..writeln("import 'bui_icon_data.dart';")
    ..writeln()
    ..writeln(
      '/// All ${svgIcons.length + extraProcDefs.length} Blender & BUI icons.',
    )
    ..writeln('abstract final class BuiIcons {');

  final fieldNames = <String>[];
  final usedFields = <String>{};

  String uniqueField(String rawName) {
    var f = _toDartFieldName(rawName);
    while (usedFields.contains(f)) {
      f = '${f}_';
    }
    usedFields.add(f);
    fieldNames.add(f);
    return f;
  }

  for (var idx = 0; idx < svgIcons.length; idx++) {
    final entry = svgIcons[idx];
    final field = uniqueField(entry.name);
    final id = 4096 + idx;
    out.writeln(
      "  static const BuiIconData $field = BuiIconData(id: $id, name: '${entry.name}', kind: ${entry.kind}, packOffset: ${offsets[idx]}, packLength: ${lengths[idx]});",
    );
  }

  for (final def in extraProcDefs) {
    final field = uniqueField(def.name);
    out.writeln('  static const BuiIconData $field = BuiIconData(');
    out.writeln('    id: ${def.id},');
    out.writeln("    name: '${def.name}',");
    out.writeln('    kind: 0,');
    if (def.hasTint) {
      out.writeln(
        '    explicitTint: ${_hexColor(_floatRgbaToArgb(def.tint))},',
      );
    }
    out.writeln('    proceduralOps: <BuiProceduralIconOp>[');
    for (var k = 0; k < def.count; k++) {
      final op = procOps[def.first + k];
      final argStr = op.args.map((v) => v.toStringAsFixed(4)).join(', ');
      final ptsFlat = <String>[];
      for (var pIdx = 0; pIdx < op.npts; pIdx++) {
        final pt = procPts[op.ptsOffset + pIdx];
        ptsFlat.add(pt[0].toStringAsFixed(4));
        ptsFlat.add(pt[1].toStringAsFixed(4));
      }
      out.writeln('      BuiProceduralIconOp(');
      out.writeln('        op: ${opcodeNames[op.op]},');
      out.writeln('        colorMode: ${op.colorMode},');
      out.writeln('        k: ${op.k.toStringAsFixed(4)},');
      out.writeln(
        '        rgba: 0x${_floatRgbaToArgb(op.rgba).toRadixString(16).toUpperCase().padLeft(8, '0')},',
      );
      out.writeln('        args: <double>[$argStr],');
      if (ptsFlat.isNotEmpty) {
        out.writeln('        points: <double>[${ptsFlat.join(', ')}],');
      }
      out.writeln('      ),');
    }
    out.writeln('    ],');
    out.writeln('  );');
  }

  out
    ..writeln()
    ..writeln(
      '  /// Complete list of all ${fieldNames.length} icons in BUI order.',
    )
    ..writeln('  static const List<BuiIconData> all = <BuiIconData>[');
  for (final f in fieldNames) {
    out.writeln('    $f,');
  }
  out
    ..writeln('  ];')
    ..writeln()
    ..writeln(
      '  static final Map<String, BuiIconData> _byName = <String, BuiIconData>{',
    )
    ..writeln('    for (final icon in all) icon.name: icon,')
    ..writeln('  };')
    ..writeln()
    ..writeln(
      '  static final Map<int, BuiIconData> _byId = <int, BuiIconData>{',
    )
    ..writeln('    for (final icon in all) icon.id: icon,')
    ..writeln('  };')
    ..writeln()
    ..writeln(
      "  /// Resolves an icon by uppercase Blender name (e.g. `'MESH_CUBE'`).",
    )
    ..writeln('  static BuiIconData? byName(String? name) {')
    ..writeln('    if (name == null || name.isEmpty) return null;')
    ..writeln('    return _byName[name.toUpperCase()];')
    ..writeln('  }')
    ..writeln()
    ..writeln('  /// Resolves an icon by numeric BUI ID.')
    ..writeln('  static BuiIconData? byId(int id) => _byId[id];')
    ..writeln('}');

  return _IconsArtifacts(
    binBytes: finalPack,
    dartSource: out.toString(),
    svgCount: svgIcons.length,
    proceduralCount: extraProcDefs.length,
    totalCount: fieldNames.length,
  );
}
