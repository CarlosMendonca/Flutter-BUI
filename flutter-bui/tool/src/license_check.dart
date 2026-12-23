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

import 'package:path/path.dart' as p;

import 'workspace.dart';

/// Scans repository tooling, packages, tests, docs, CI workflows, and root
/// docs for:
/// 1. Accidental internal URLs/domains/shortlinks, corporate notices, and
///    forbidden model references.
/// 2. Missing `Copyright 20XX Carlos Mendonça` +
///    `SPDX-License-Identifier: GPL-3.0-or-later` headers on source/config/web
///    files (excluding Flutter-generated runner registrants/cmake/rc and
///    upstream `BUI/`).
Future<void> runLicenseHygieneCheck({
  required String workspaceRoot,
  bool toolAndRootOnly = false,
}) async {
  stdout.writeln('\n=== License & hygiene check ===');

  const textExtensions = <String>{
    '.dart',
    '.yaml',
    '.yml',
    '.nix',
    '.html',
    '.js',
    '.css',
    '.md',
    '.txt',
    '.toml',
    '.mod',
  };
  const spdxExtensions = <String>{
    '.dart',
    '.yaml',
    '.yml',
    '.nix',
    '.html',
    '.js',
    '.css',
  };
  const skippedDirNames = <String>{
    'public',
    'resources',
    'build',
    '.dart_tool',
    '.devenv',
    '.direnv',
    '.git',
    'node_modules',
    'ephemeral',
  };
  const generatedRunnerFileNames = <String>{
    'generated_plugin_registrant.cc',
    'generated_plugin_registrant.h',
    'generated_plugin_registrant.m',
    'generated_plugin_registrant.swift',
    'generated_plugins.cmake',
    'GeneratedPluginRegistrant.java',
    'GeneratedPluginRegistrant.m',
    'GeneratedPluginRegistrant.h',
    'GeneratedPluginRegistrant.swift',
    'Runner.rc',
    'CMakeLists.txt',
  };

  final forbiddenPatterns = <({String label, RegExp regex})>[
    (
      label: 'SSO scheme',
      regex: RegExp(
        's'
        'so://',
        caseSensitive: false,
      ),
    ),
    (
      label: 'internal corp domain',
      regex: RegExp(
        r'corp\.'
        r'google\.com',
        caseSensitive: false,
      ),
    ),
    (
      label: 'internal googleplex domain',
      regex: RegExp(
        r'google'
        r'plex\.com',
        caseSensitive: false,
      ),
    ),
    (
      label: 'internal shortlink',
      regex: RegExp(
        r'(?<![A-Za-z0-9_./:-])g'
        r'o/[A-Za-z0-9_-]+',
      ),
    ),
    (
      label: 'internal bug link',
      regex: RegExp(r'(?<![A-Za-z0-9_./:-])b/[0-9]{5,}'),
    ),
    (
      label: 'internal changelist link',
      regex: RegExp(
        r'(?<![A-Za-z0-9_./:-])c'
        r'l/[0-9]{5,}',
      ),
    ),
    (
      label: 'internal depot path',
      regex: RegExp(
        '//de'
        'pot/google'
        '3',
        caseSensitive: false,
      ),
    ),
    (
      label: 'internal docs reference',
      regex: RegExp(
        r'\bg'
        r'3doc\b',
      ),
    ),
    (
      label: 'unapproved model version string',
      regex: RegExp(
        r'\bG'
        r'emini\s+4\b',
        caseSensitive: false,
      ),
    ),
    (
      label: 'corporate copyright holder',
      regex: RegExp(
        'Google '
        'LLC',
        caseSensitive: false,
      ),
    ),
    (
      label: 'corporate CLA URL',
      regex: RegExp(
        r'cla\.'
        r'developers\.google\.com',
        caseSensitive: false,
      ),
    ),
    (
      label: 'corporate product disclaimer',
      regex: RegExp(
        'officially supported '
        'Google product',
        caseSensitive: false,
      ),
    ),
    (
      label: 'corporate VRP disclaimer',
      regex: RegExp(
        'Vulnerability Rewards '
        'Program',
        caseSensitive: false,
      ),
    ),
  ];

  final copyrightRegex = RegExp(r'Copyright 20\d\d Carlos Mendonça');
  const spdxToken = 'SPDX-License-Identifier: GPL-3.0-or-later';

  final repoRoot = p.normalize(p.join(workspaceRoot, '..'));

  final dirsToScan = <Directory>[
    Directory(p.join(workspaceRoot, 'tool')),
    Directory(p.join(repoRoot, '.github')),
    if (!toolAndRootOnly) ...<Directory>[
      for (final pkg in kPackages) ...<Directory>[
        Directory(p.join(pkg.packageDir(workspaceRoot), 'lib')),
        Directory(p.join(pkg.packageDir(workspaceRoot), 'test')),
        Directory(pkg.exampleDir(workspaceRoot)),
        Directory(pkg.docsDir(workspaceRoot)),
      ],
    ],
  ];

  final individualFilesToScan = <File>[
    File(p.join(repoRoot, 'mise.toml')),
    File(p.join(repoRoot, 'devenv.nix')),
    File(p.join(repoRoot, 'devenv.yaml')),
    File(p.join(repoRoot, 'flake.nix')),
    File(p.join(repoRoot, 'README.md')),
    File(p.join(repoRoot, 'CONTRIBUTING.md')),
    File(p.join(repoRoot, 'AGENTS.md')),
    File(p.join(repoRoot, 'THIRD_PARTY_NOTICES.md')),
    File(p.join(workspaceRoot, 'README.md')),
    File(p.join(workspaceRoot, 'pubspec.yaml')),
    File(p.join(workspaceRoot, 'analysis_options.yaml')),
    if (!toolAndRootOnly)
      for (final pkg in kPackages) ...<File>[
        File(pkg.readmePath(workspaceRoot)),
        File(p.join(pkg.packageDir(workspaceRoot), 'pubspec.yaml')),
        File(p.join(pkg.packageDir(workspaceRoot), 'analysis_options.yaml')),
      ],
  ];

  final violations = <String>[];
  var scannedFiles = 0;

  Future<void> inspectFile(File file) async {
    if (!file.existsSync()) return;
    final relPath = p.relative(file.path, from: repoRoot);
    final segments = p.split(relPath);
    if (segments.any(skippedDirNames.contains)) return;
    if (relPath.contains(p.join('static', 'playground'))) return;

    final baseName = p.basename(file.path);
    if (generatedRunnerFileNames.contains(baseName)) return;

    final ext = p.extension(file.path).toLowerCase();
    if (!textExtensions.contains(ext)) return;

    scannedFiles++;
    final content = await file.readAsString();

    for (final rule in forbiddenPatterns) {
      if (rule.regex.hasMatch(content)) {
        violations.add(
          '$relPath: forbidden ${rule.label} matched (${rule.regex.pattern})',
        );
      }
    }

    if (spdxExtensions.contains(ext)) {
      final headerSlice = content.length > 1200
          ? content.substring(0, 1200)
          : content;
      if (!copyrightRegex.hasMatch(headerSlice)) {
        violations.add(
          '$relPath: missing "Copyright 2026 Carlos Mendonça" header',
        );
      }
      if (!headerSlice.contains(spdxToken)) {
        violations.add('$relPath: missing "$spdxToken" header');
      }
    }
  }

  for (final file in individualFilesToScan) {
    await inspectFile(file);
  }

  for (final root in dirsToScan) {
    if (!root.existsSync()) continue;
    final files = <File>[];
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        files.add(entity);
      }
    }
    files.sort((File a, File b) => a.path.compareTo(b.path));
    for (final file in files) {
      await inspectFile(file);
    }
  }

  if (violations.isNotEmpty) {
    for (final v in violations) {
      stderr.writeln('  FAIL: $v');
    }
    throw CliException(
      'License/hygiene check failed with ${violations.length} violation(s).',
    );
  }

  stdout.writeln('License/hygiene check passed ($scannedFiles files scanned).');
}
