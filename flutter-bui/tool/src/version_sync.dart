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

final RegExp _semverRegex = RegExp(
  r'^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?$',
);

final RegExp _bumpVersionRegex = RegExp(r'^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$');

final RegExp _topLevelVersionRegex = RegExp(
  r'^version:\s*([^\s#]+)',
  multiLine: true,
);

final RegExp _changelogHeadingRegex = RegExp(
  r'^##\s+([^\s]+)',
  multiLine: true,
);

/// Verifies workspace version consistency across all publishable packages,
/// example apps, shared playground runtime, docs playgrounds, and changelogs:
///
/// 1. Every publishable package has a valid semver `version:` in `pubspec.yaml`.
/// 2. All companion packages, examples, `bui_playground_shared`, and docs
///    playgrounds pin `flutter_bui` to `^<flutter_bui_version>` (and companion
///    examples/playgrounds pin their own package to `^<pkg_version>`).
/// 3. Each publishable package's `CHANGELOG.md` top `## <version>` heading
///    matches its `pubspec.yaml` `version:`.
Future<void> runVersionSyncCheck({required String workspaceRoot}) async {
  stdout.writeln('\n=== Version-sync check ===');

  final violations = <String>[];
  final packageVersions = <String, String>{};
  var checkedPubspecs = 0;

  for (final pkg in kPackages) {
    final pubspecPath = p.join(pkg.packageDir(workspaceRoot), 'pubspec.yaml');
    final relPath = p.relative(pubspecPath, from: workspaceRoot);
    final file = File(pubspecPath);
    if (!file.existsSync()) {
      violations.add('$relPath: file not found');
      continue;
    }
    checkedPubspecs++;
    final content = await file.readAsString();
    final version = _extractTopLevelVersion(content);
    if (version == null) {
      violations.add('$relPath: missing top-level "version:" field');
      continue;
    }
    if (!_semverRegex.hasMatch(version)) {
      violations.add('$relPath: invalid semver version "$version"');
      continue;
    }
    packageVersions[pkg.name] = version;
  }

  final coreVersion = packageVersions['flutter_bui'];
  if (coreVersion == null) {
    violations.add(
      'packages/flutter_bui/pubspec.yaml: cannot validate constraints without a valid flutter_bui version',
    );
  } else {
    final expectedCoreConstraint = '^$coreVersion';

    Future<void> checkConstraint({
      required String pubspecPath,
      required String depName,
      required String expectedConstraint,
    }) async {
      final relPath = p.relative(pubspecPath, from: workspaceRoot);
      final file = File(pubspecPath);
      if (!file.existsSync()) {
        violations.add('$relPath: file not found');
        return;
      }
      final content = await file.readAsString();
      final deps = _extractDependencies(content);
      final actual = deps[depName];
      if (actual == null) {
        violations.add(
          '$relPath: missing "$depName" under dependencies (expected $expectedConstraint)',
        );
      } else if (actual != expectedConstraint) {
        violations.add(
          '$relPath: "$depName" constraint is "$actual" (expected "$expectedConstraint")',
        );
      }
    }

    // Companion publishable packages must depend on `flutter_bui: ^<ver>`.
    for (final pkg in kPackages) {
      if (pkg.name == 'flutter_bui') continue;
      await checkConstraint(
        pubspecPath: p.join(pkg.packageDir(workspaceRoot), 'pubspec.yaml'),
        depName: 'flutter_bui',
        expectedConstraint: expectedCoreConstraint,
      );
    }

    // All 4 example apps.
    for (final pkg in kPackages) {
      final examplePubspec = p.join(
        pkg.exampleDir(workspaceRoot),
        'pubspec.yaml',
      );
      checkedPubspecs++;
      await checkConstraint(
        pubspecPath: examplePubspec,
        depName: 'flutter_bui',
        expectedConstraint: expectedCoreConstraint,
      );
      final pkgVer = packageVersions[pkg.name];
      if (pkg.name != 'flutter_bui' && pkgVer != null) {
        await checkConstraint(
          pubspecPath: examplePubspec,
          depName: pkg.name,
          expectedConstraint: '^$pkgVer',
        );
      }
    }

    // Shared playground runtime.
    final sharedPubspec = p.join(
      workspaceRoot,
      'tool',
      'bui_playground_shared',
      'pubspec.yaml',
    );
    checkedPubspecs++;
    await checkConstraint(
      pubspecPath: sharedPubspec,
      depName: 'flutter_bui',
      expectedConstraint: expectedCoreConstraint,
    );

    // All 4 docs playgrounds.
    for (final pkg in kPackages) {
      final playgroundPubspec = p.join(
        pkg.playgroundDir(workspaceRoot),
        'pubspec.yaml',
      );
      checkedPubspecs++;
      await checkConstraint(
        pubspecPath: playgroundPubspec,
        depName: 'flutter_bui',
        expectedConstraint: expectedCoreConstraint,
      );
      final pkgVer = packageVersions[pkg.name];
      if (pkg.name != 'flutter_bui' && pkgVer != null) {
        await checkConstraint(
          pubspecPath: playgroundPubspec,
          depName: pkg.name,
          expectedConstraint: '^$pkgVer',
        );
      }
    }
  }

  // Verify CHANGELOG.md top `## <version>` heading matches pubspec.yaml.
  for (final pkg in kPackages) {
    final pkgVer = packageVersions[pkg.name];
    if (pkgVer == null) continue;
    final changelogPath = p.join(pkg.packageDir(workspaceRoot), 'CHANGELOG.md');
    final relPath = p.relative(changelogPath, from: workspaceRoot);
    final file = File(changelogPath);
    if (!file.existsSync()) {
      violations.add('$relPath: file not found');
      continue;
    }
    final content = await file.readAsString();
    final match = _changelogHeadingRegex.firstMatch(content);
    if (match == null) {
      violations.add('$relPath: missing "## $pkgVer" release heading');
    } else {
      final topVersion = match.group(1)!;
      if (topVersion != pkgVer) {
        violations.add(
          '$relPath: top heading is "## $topVersion" (expected "## $pkgVer" to match pubspec.yaml)',
        );
      }
    }
  }

  if (violations.isNotEmpty) {
    for (final v in violations) {
      stderr.writeln('  FAIL: $v');
    }
    throw CliException(
      'Version-sync check failed with ${violations.length} violation(s).',
    );
  }

  stdout.writeln(
    'Version-sync check passed (${kPackages.length} packages at '
    '${packageVersions.values.toSet().join(', ')}, '
    '$checkedPubspecs pubspecs & ${kPackages.length} changelogs verified).',
  );
}

/// Bumps all 4 publishable package versions, cross-package `^<x.y.z>`
/// constraints across packages/examples/playgrounds, and example app versions
/// (`<x.y.z>+1`).
Future<void> runBumpVersion(String workspaceRoot, List<String> args) async {
  if (args.length != 1 || args.first.startsWith('-')) {
    throw const CliException(
      'Usage: dart run tool/docs.dart bump <x.y.z>\n'
      'Example: dart run tool/docs.dart bump 0.5.0',
    );
  }

  final newVersion = args.first.trim();
  if (!_bumpVersionRegex.hasMatch(newVersion)) {
    throw CliException(
      'Invalid semver version "$newVersion". Expected format like "0.5.0" '
      '(without "+build" metadata).',
    );
  }

  final newConstraint = '^$newVersion';
  final exampleVersion = '$newVersion+1';
  final updatedFiles = <String>[];

  Future<void> updatePubspec(
    String pubspecPath, {
    String? setVersion,
    required Map<String, String> depConstraints,
  }) async {
    final file = File(pubspecPath);
    final relPath = p.relative(pubspecPath, from: workspaceRoot);
    if (!file.existsSync()) {
      throw CliException('Missing pubspec.yaml at $relPath.');
    }
    final original = await file.readAsString();
    var updated = original;
    if (setVersion != null) {
      updated = _replaceTopLevelVersion(updated, setVersion, relPath);
    }
    if (depConstraints.isNotEmpty) {
      updated = _replaceDependencyConstraints(updated, depConstraints, relPath);
    }
    if (updated != original) {
      await file.writeAsString(updated);
      updatedFiles.add(relPath);
    }
  }

  // 1. All 4 publishable packages.
  for (final pkg in kPackages) {
    await updatePubspec(
      p.join(pkg.packageDir(workspaceRoot), 'pubspec.yaml'),
      setVersion: newVersion,
      depConstraints: pkg.name == 'flutter_bui'
          ? const <String, String>{}
          : <String, String>{'flutter_bui': newConstraint},
    );
  }

  // 2. All 4 example apps.
  for (final pkg in kPackages) {
    await updatePubspec(
      p.join(pkg.exampleDir(workspaceRoot), 'pubspec.yaml'),
      setVersion: exampleVersion,
      depConstraints: <String, String>{
        'flutter_bui': newConstraint,
        if (pkg.name != 'flutter_bui') pkg.name: newConstraint,
      },
    );
  }

  // 3. Shared playground runtime.
  await updatePubspec(
    p.join(workspaceRoot, 'tool', 'bui_playground_shared', 'pubspec.yaml'),
    depConstraints: <String, String>{'flutter_bui': newConstraint},
  );

  // 4. All 4 docs playgrounds.
  for (final pkg in kPackages) {
    await updatePubspec(
      p.join(pkg.playgroundDir(workspaceRoot), 'pubspec.yaml'),
      depConstraints: <String, String>{
        'flutter_bui': newConstraint,
        if (pkg.name != 'flutter_bui') pkg.name: newConstraint,
      },
    );
  }

  if (updatedFiles.isEmpty) {
    stdout.writeln(
      'All workspace pubspec.yaml files are already at $newVersion.',
    );
  } else {
    stdout.writeln(
      'Bumped ${updatedFiles.length} pubspec.yaml file(s) to $newVersion:',
    );
    for (final rel in updatedFiles) {
      stdout.writeln('  - $rel');
    }
  }

  stdout.writeln(
    '\nNext steps:\n'
    '  1. Add a "## $newVersion" section to each publishable package CHANGELOG.md:\n'
    '${kPackages.map((PackageInfo pkg) => '       - packages/${pkg.name}/CHANGELOG.md').join('\n')}\n'
    '  2. Run `mise exec -- flutter pub get` from flutter-bui/ to refresh pubspec.lock.\n'
    '  3. Run `mise exec -- dart run tool/docs.dart check` to verify version sync.',
  );
}

String? _extractTopLevelVersion(String content) {
  final match = _topLevelVersionRegex.firstMatch(content);
  return match?.group(1)?.trim();
}

Map<String, String> _extractDependencies(String content) {
  final deps = <String, String>{};
  final lines = content.split(RegExp(r'\r?\n'));
  var inDependencies = false;

  for (final line in lines) {
    if (line.isEmpty || line.trimLeft().startsWith('#')) continue;

    final topMatch = RegExp(r'^([A-Za-z0-9_]+):').firstMatch(line);
    if (topMatch != null) {
      inDependencies = topMatch.group(1) == 'dependencies';
      continue;
    }

    if (!inDependencies) continue;

    final depMatch = RegExp(
      r'^  ([A-Za-z0-9_]+):(?:\s+([^\s#]+))?',
    ).firstMatch(line);
    if (depMatch != null) {
      final depName = depMatch.group(1)!;
      final depValue = (depMatch.group(2) ?? '').trim();
      deps[depName] = depValue;
    }
  }
  return deps;
}

String _replaceTopLevelVersion(
  String content,
  String newVersion,
  String relPath,
) {
  if (!_topLevelVersionRegex.hasMatch(content)) {
    throw CliException('$relPath: missing top-level "version:" field.');
  }
  return content.replaceFirst(_topLevelVersionRegex, 'version: $newVersion');
}

String _replaceDependencyConstraints(
  String content,
  Map<String, String> depConstraints,
  String relPath,
) {
  final lineEnding = content.contains('\r\n') ? '\r\n' : '\n';
  final lines = content.split(RegExp(r'\r?\n'));
  final replaced = <String>{};
  var inDependencies = false;

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.isEmpty || line.trimLeft().startsWith('#')) continue;

    final topMatch = RegExp(r'^([A-Za-z0-9_]+):').firstMatch(line);
    if (topMatch != null) {
      inDependencies = topMatch.group(1) == 'dependencies';
      continue;
    }

    if (!inDependencies) continue;

    final depMatch = RegExp(
      r'^(  ([A-Za-z0-9_]+):\s*)([^\s#]+)(.*)$',
    ).firstMatch(line);
    if (depMatch != null) {
      final depName = depMatch.group(2)!;
      final newValue = depConstraints[depName];
      if (newValue != null) {
        lines[i] = '${depMatch.group(1)}$newValue${depMatch.group(4)}';
        replaced.add(depName);
      }
    }
  }

  final missing = depConstraints.keys
      .where((String dep) => !replaced.contains(dep))
      .toList();
  if (missing.isNotEmpty) {
    throw CliException(
      '$relPath: failed to update dependency constraint(s): ${missing.join(', ')}',
    );
  }

  return lines.join(lineEnding);
}
