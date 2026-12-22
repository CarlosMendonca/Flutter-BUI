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
import 'package:pub_semver/pub_semver.dart';

import 'workspace.dart';

final RegExp _bumpVersionRegex = RegExp(r'^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$');

final RegExp _topLevelVersionRegex = RegExp(
  r'^version:\s*([^\s#]+)',
  multiLine: true,
);

final RegExp _changelogHeadingRegex = RegExp(
  r'^##\s+([^\s]+)',
  multiLine: true,
);

const String _bumpUsage =
    'Usage: dart run tool/docs.dart bump <pkg|all> <patch|minor|major|x.y.z> [--update-dependents]\n'
    'Examples:\n'
    '  dart run tool/docs.dart bump flutter_bui patch\n'
    '  dart run tool/docs.dart bump flutter_bui minor\n'
    '  dart run tool/docs.dart bump flutter_bui_media 0.5.0\n'
    '  dart run tool/docs.dart bump all 0.6.0';

/// Verifies workspace version consistency across all publishable packages,
/// example apps, shared playground runtime, docs playgrounds, and changelogs:
///
/// 1. Every publishable package has a valid semver `version:` in `pubspec.yaml`.
/// 2. All companion packages, examples, `bui_playground_shared`, and docs
///    playgrounds declare a bounded, valid semver constraint for `flutter_bui`
///    that allows the current `flutter_bui` version (and companion examples &
///    playgrounds declare a bounded, valid semver constraint for their own
///    package that allows its current version).
/// 3. Each example app has a valid semver `version:` whose base version
///    (without `+build`) matches its own package's `version:`.
/// 4. Each publishable package's `CHANGELOG.md` top `## <version>` heading
///    strictly matches its `pubspec.yaml` `version:`.
Future<void> runVersionSyncCheck({
  required String workspaceRoot,
  StringSink? out,
  StringSink? err,
}) async {
  final output = out ?? stdout;
  final errorOut = err ?? stderr;
  output.writeln('\n=== Version-sync check ===');

  final violations = <String>[];
  final rawVersions = <String, String>{};
  final packageVersions = <String, Version>{};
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
    final rawVersion = _extractTopLevelVersion(content);
    if (rawVersion == null) {
      violations.add('$relPath: missing top-level "version:" field');
      continue;
    }
    final Version parsedVersion;
    try {
      parsedVersion = Version.parse(rawVersion);
    } on FormatException {
      violations.add('$relPath: invalid semver version "$rawVersion"');
      continue;
    }
    rawVersions[pkg.name] = rawVersion;
    packageVersions[pkg.name] = parsedVersion;
  }

  void checkConstraintContent({
    required String content,
    required String relPath,
    required String depName,
    required Version targetVersion,
  }) {
    final deps = _extractDependencies(content);
    final actual = deps[depName];
    if (actual == null || actual.isEmpty) {
      violations.add(
        '$relPath: missing "$depName" constraint under dependencies '
        '(must allow $targetVersion)',
      );
      return;
    }
    final VersionConstraint parsedConstraint;
    try {
      parsedConstraint = VersionConstraint.parse(actual);
    } on FormatException {
      violations.add(
        '$relPath: invalid semver constraint "$actual" for "$depName"',
      );
      return;
    }
    if (parsedConstraint == VersionConstraint.any) {
      violations.add(
        '$relPath: "$depName" constraint "$actual" is unbounded '
        '(VersionConstraint.any is not allowed)',
      );
      return;
    }
    if (!parsedConstraint.allows(targetVersion)) {
      violations.add(
        '$relPath: "$depName" constraint "$actual" does not allow '
        'current $depName version $targetVersion',
      );
    }
  }

  final coreVersion = packageVersions['flutter_bui'];
  if (coreVersion == null) {
    violations.add(
      'packages/flutter_bui/pubspec.yaml: cannot validate flutter_bui '
      'constraints without a valid flutter_bui version',
    );
  } else {
    // Companion publishable packages must allow the current `flutter_bui`.
    for (final pkg in kPackages) {
      if (pkg.name == 'flutter_bui') continue;
      final pubspecPath = p.join(pkg.packageDir(workspaceRoot), 'pubspec.yaml');
      final file = File(pubspecPath);
      if (!file.existsSync()) continue;
      final relPath = p.relative(pubspecPath, from: workspaceRoot);
      final content = await file.readAsString();
      checkConstraintContent(
        content: content,
        relPath: relPath,
        depName: 'flutter_bui',
        targetVersion: coreVersion,
      );
    }
  }

  // All 4 example apps.
  for (final pkg in kPackages) {
    final examplePubspec = p.join(
      pkg.exampleDir(workspaceRoot),
      'pubspec.yaml',
    );
    final relPath = p.relative(examplePubspec, from: workspaceRoot);
    final file = File(examplePubspec);
    checkedPubspecs++;
    if (!file.existsSync()) {
      violations.add('$relPath: file not found');
      continue;
    }
    final content = await file.readAsString();

    final pkgVer = packageVersions[pkg.name];
    if (pkgVer != null) {
      final rawExampleVer = _extractTopLevelVersion(content);
      if (rawExampleVer == null) {
        violations.add('$relPath: missing top-level "version:" field');
      } else {
        final Version parsedExampleVer;
        try {
          parsedExampleVer = Version.parse(rawExampleVer);
          final exampleBase = _stripBuild(parsedExampleVer);
          final pkgBase = _stripBuild(pkgVer);
          if (exampleBase != pkgBase) {
            violations.add(
              '$relPath: example version "$rawExampleVer" (base $exampleBase) '
              'does not match packages/${pkg.name}/pubspec.yaml version $pkgVer',
            );
          }
        } on FormatException {
          violations.add('$relPath: invalid semver version "$rawExampleVer"');
        }
      }
    }

    if (coreVersion != null) {
      checkConstraintContent(
        content: content,
        relPath: relPath,
        depName: 'flutter_bui',
        targetVersion: coreVersion,
      );
    }
    if (pkg.name != 'flutter_bui' && pkgVer != null) {
      checkConstraintContent(
        content: content,
        relPath: relPath,
        depName: pkg.name,
        targetVersion: pkgVer,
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
  final sharedRelPath = p.relative(sharedPubspec, from: workspaceRoot);
  final sharedFile = File(sharedPubspec);
  checkedPubspecs++;
  if (!sharedFile.existsSync()) {
    violations.add('$sharedRelPath: file not found');
  } else if (coreVersion != null) {
    final content = await sharedFile.readAsString();
    checkConstraintContent(
      content: content,
      relPath: sharedRelPath,
      depName: 'flutter_bui',
      targetVersion: coreVersion,
    );
  }

  // All 4 docs playgrounds.
  for (final pkg in kPackages) {
    final playgroundPubspec = p.join(
      pkg.playgroundDir(workspaceRoot),
      'pubspec.yaml',
    );
    final relPath = p.relative(playgroundPubspec, from: workspaceRoot);
    final file = File(playgroundPubspec);
    checkedPubspecs++;
    if (!file.existsSync()) {
      violations.add('$relPath: file not found');
      continue;
    }
    final content = await file.readAsString();
    if (coreVersion != null) {
      checkConstraintContent(
        content: content,
        relPath: relPath,
        depName: 'flutter_bui',
        targetVersion: coreVersion,
      );
    }
    final pkgVer = packageVersions[pkg.name];
    if (pkg.name != 'flutter_bui' && pkgVer != null) {
      checkConstraintContent(
        content: content,
        relPath: relPath,
        depName: pkg.name,
        targetVersion: pkgVer,
      );
    }
  }

  // Verify CHANGELOG.md top `## <version>` heading strictly matches pubspec.yaml.
  for (final pkg in kPackages) {
    final pkgVer = rawVersions[pkg.name];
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
          '$relPath: top heading is "## $topVersion" '
          '(expected "## $pkgVer" to match pubspec.yaml)',
        );
      }
    }
  }

  if (violations.isNotEmpty) {
    for (final v in violations) {
      errorOut.writeln('  FAIL: $v');
    }
    throw CliException(
      'Version-sync check failed with ${violations.length} violation(s).',
    );
  }

  final uniqueVersions = rawVersions.values.toSet();
  final versionSummary = uniqueVersions.length == 1
      ? '${kPackages.length} packages at ${uniqueVersions.single}'
      : kPackages
            .map((PackageInfo pkg) => '${pkg.name} ${rawVersions[pkg.name]}')
            .join(', ');
  output.writeln(
    'Version-sync check passed ($versionSummary; '
    '$checkedPubspecs pubspecs & ${kPackages.length} changelogs verified).',
  );
}

/// Bumps one publishable package or all 4 publishable packages using either a
/// relative semver increment (`patch`, `minor`, `major`) or an explicit
/// `<x.y.z>` version (optional `-pre`, no `+build`).
///
/// Usage:
///   `dart run tool/docs.dart bump <pkg|all> <patch|minor|major|x.y.z> [--update-dependents]`
Future<void> runBumpVersion(
  String workspaceRoot,
  List<String> args, {
  StringSink? out,
}) async {
  final output = out ?? stdout;

  var updateDependents = false;
  final positional = <String>[];
  for (final arg in args) {
    if (arg == '--update-dependents') {
      updateDependents = true;
    } else if (arg.startsWith('-')) {
      throw CliException('Unknown option "$arg".\n$_bumpUsage');
    } else {
      positional.add(arg);
    }
  }

  if (positional.length != 2) {
    throw const CliException(_bumpUsage);
  }

  final targetArg = positional[0].trim();
  final specArg = positional[1].trim();
  final targetPackages = resolveTargetPackages(targetArg);

  final isRelativeBump =
      specArg == 'patch' || specArg == 'minor' || specArg == 'major';
  if (!isRelativeBump) {
    if (!_bumpVersionRegex.hasMatch(specArg)) {
      throw CliException(
        'Invalid version spec "$specArg". Expected patch, minor, major, or '
        'a semver version like "0.5.0" (without "+build" metadata).',
      );
    }
    try {
      final parsed = Version.parse(specArg);
      if (parsed.build.isNotEmpty) {
        throw const FormatException('Build metadata is not allowed.');
      }
    } on FormatException {
      throw CliException(
        'Invalid semver version "$specArg". Expected format like "0.5.0" '
        '(without "+build" metadata).',
      );
    }
  }

  final oldVersions = <String, Version>{};
  final newVersions = <String, Version>{};
  for (final pkg in targetPackages) {
    final pubspecPath = p.join(pkg.packageDir(workspaceRoot), 'pubspec.yaml');
    final relPath = p.relative(pubspecPath, from: workspaceRoot);
    final file = File(pubspecPath);
    if (!file.existsSync()) {
      throw CliException('Missing pubspec.yaml at $relPath.');
    }
    final content = await file.readAsString();
    final rawCurrent = _extractTopLevelVersion(content);
    if (rawCurrent == null) {
      throw CliException('$relPath: missing top-level "version:" field.');
    }
    final Version current;
    try {
      current = Version.parse(rawCurrent);
    } on FormatException {
      throw CliException('$relPath: invalid semver version "$rawCurrent".');
    }
    oldVersions[pkg.name] = current;
    newVersions[pkg.name] = _resolveNextVersion(current, specArg);
  }

  final newCoreVersion = newVersions['flutter_bui'];
  final isExplicitAll = targetArg == 'all' && !isRelativeBump;
  final forceUpdateCoreDependents = updateDependents || isExplicitAll;

  final updatedFiles = <String>[];
  final dependentUpdateLog = <({String relPath, String reason})>[];
  final compatibleSkippedDependents = <String>[];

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

  Future<String?> checkDependentCoreConstraintUpdate(String pubspecPath) async {
    if (newCoreVersion == null) return null;
    final file = File(pubspecPath);
    final relPath = p.relative(pubspecPath, from: workspaceRoot);
    if (!file.existsSync()) {
      throw CliException('Missing pubspec.yaml at $relPath.');
    }
    final content = await file.readAsString();
    final deps = _extractDependencies(content);
    final rawConstraint = deps['flutter_bui'];
    if (rawConstraint == null || rawConstraint.isEmpty) {
      throw CliException(
        '$relPath: missing "flutter_bui" constraint under dependencies.',
      );
    }

    VersionConstraint? parsed;
    try {
      parsed = VersionConstraint.parse(rawConstraint);
    } on FormatException {
      parsed = null;
    }

    final isCompatible =
        parsed != null &&
        parsed != VersionConstraint.any &&
        parsed.allows(newCoreVersion);
    if (!isCompatible) {
      final reason =
          'auto-updated (current "$rawConstraint" does not allow $newCoreVersion)';
      dependentUpdateLog.add((relPath: relPath, reason: reason));
      return '^$newCoreVersion';
    }
    if (forceUpdateCoreDependents) {
      final reason = isExplicitAll
          ? 'updated (bump all $newCoreVersion)'
          : 'updated (--update-dependents)';
      dependentUpdateLog.add((relPath: relPath, reason: reason));
      return '^$newCoreVersion';
    }

    compatibleSkippedDependents.add(relPath);
    return null;
  }

  // 1. Update bumped target packages and their own examples & playgrounds.
  for (final pkg in targetPackages) {
    final newVer = newVersions[pkg.name]!;
    final newVerStr = newVer.toString();
    final newConstraint = '^$newVerStr';

    final pkgPubspecPath = p.join(
      pkg.packageDir(workspaceRoot),
      'pubspec.yaml',
    );
    final examplePubspecPath = p.join(
      pkg.exampleDir(workspaceRoot),
      'pubspec.yaml',
    );
    final playgroundPubspecPath = p.join(
      pkg.playgroundDir(workspaceRoot),
      'pubspec.yaml',
    );

    if (pkg.name == 'flutter_bui') {
      await updatePubspec(
        pkgPubspecPath,
        setVersion: newVerStr,
        depConstraints: const <String, String>{},
      );
      await updatePubspec(
        examplePubspecPath,
        setVersion: '$newVerStr+1',
        depConstraints: <String, String>{'flutter_bui': newConstraint},
      );
      await updatePubspec(
        playgroundPubspecPath,
        depConstraints: <String, String>{'flutter_bui': newConstraint},
      );
    } else {
      final pkgCoreUpdate = await checkDependentCoreConstraintUpdate(
        pkgPubspecPath,
      );
      await updatePubspec(
        pkgPubspecPath,
        setVersion: newVerStr,
        depConstraints: <String, String>{'flutter_bui': ?pkgCoreUpdate},
      );

      final exampleCoreUpdate = await checkDependentCoreConstraintUpdate(
        examplePubspecPath,
      );
      await updatePubspec(
        examplePubspecPath,
        setVersion: '$newVerStr+1',
        depConstraints: <String, String>{
          pkg.name: newConstraint,
          'flutter_bui': ?exampleCoreUpdate,
        },
      );

      final playgroundCoreUpdate = await checkDependentCoreConstraintUpdate(
        playgroundPubspecPath,
      );
      await updatePubspec(
        playgroundPubspecPath,
        depConstraints: <String, String>{
          pkg.name: newConstraint,
          'flutter_bui': ?playgroundCoreUpdate,
        },
      );
    }
  }

  // 2. If `flutter_bui` was bumped, check all remaining dependents not already
  //    processed in step 1 (unbumped companion packages, their examples &
  //    playgrounds, and `tool/bui_playground_shared`).
  if (newCoreVersion != null) {
    final bumpedNames = newVersions.keys.toSet();
    for (final pkg in kPackages) {
      if (pkg.name == 'flutter_bui' || bumpedNames.contains(pkg.name)) {
        continue;
      }
      for (final pubspecPath in <String>[
        p.join(pkg.packageDir(workspaceRoot), 'pubspec.yaml'),
        p.join(pkg.exampleDir(workspaceRoot), 'pubspec.yaml'),
        p.join(pkg.playgroundDir(workspaceRoot), 'pubspec.yaml'),
      ]) {
        final coreUpdate = await checkDependentCoreConstraintUpdate(
          pubspecPath,
        );
        if (coreUpdate != null) {
          await updatePubspec(
            pubspecPath,
            depConstraints: <String, String>{'flutter_bui': coreUpdate},
          );
        }
      }
    }

    final sharedPubspecPath = p.join(
      workspaceRoot,
      'tool',
      'bui_playground_shared',
      'pubspec.yaml',
    );
    final sharedCoreUpdate = await checkDependentCoreConstraintUpdate(
      sharedPubspecPath,
    );
    if (sharedCoreUpdate != null) {
      await updatePubspec(
        sharedPubspecPath,
        depConstraints: <String, String>{'flutter_bui': sharedCoreUpdate},
      );
    }
  }

  output.writeln('Version bump summary:');
  for (final pkg in targetPackages) {
    output.writeln(
      '  - ${pkg.name}: ${oldVersions[pkg.name]} -> ${newVersions[pkg.name]}',
    );
  }

  if (updatedFiles.isEmpty) {
    output.writeln('No pubspec.yaml files needed changes.');
  } else {
    output.writeln('Updated ${updatedFiles.length} pubspec.yaml file(s):');
    for (final rel in updatedFiles) {
      output.writeln('  - $rel');
    }
  }

  if (dependentUpdateLog.isNotEmpty) {
    output.writeln('Dependent flutter_bui constraints updated:');
    for (final entry in dependentUpdateLog) {
      output.writeln('  - ${entry.relPath}: ${entry.reason}');
    }
  }

  if (compatibleSkippedDependents.isNotEmpty && newCoreVersion != null) {
    output.writeln(
      'Left ${compatibleSkippedDependents.length} dependent pubspec(s) '
      'untouched (existing flutter_bui constraints already allow '
      '$newCoreVersion; pass --update-dependents to tighten).',
    );
  }

  final changelogLines = targetPackages
      .map(
        (PackageInfo pkg) =>
            '       - packages/${pkg.name}/CHANGELOG.md (## ${newVersions[pkg.name]})',
      )
      .join('\n');
  final tagLines = targetPackages
      .map(
        (PackageInfo pkg) =>
            '       git tag ${pkg.name}-v${newVersions[pkg.name]}',
      )
      .join('\n');

  output.writeln(
    '\nNext steps:\n'
    '  1. Add a release heading to the affected package CHANGELOG.md file(s):\n'
    '$changelogLines\n'
    '  2. Run `mise exec -- flutter pub get` from flutter-bui/ to refresh pubspec.lock.\n'
    '  3. Run `mise exec -- dart run tool/docs.dart check` to verify version sync.\n'
    '  4. After merging to main, tag the release(s) to trigger pub.dev OIDC publishing:\n'
    '$tagLines',
  );
}

Version _resolveNextVersion(Version current, String spec) {
  switch (spec) {
    case 'patch':
      return current.nextPatch;
    case 'minor':
      return current.nextMinor;
    case 'major':
      return current.nextMajor;
    default:
      return Version.parse(spec);
  }
}

Version _stripBuild(Version version) {
  return Version(
    version.major,
    version.minor,
    version.patch,
    pre: version.isPreRelease ? version.preRelease.join('.') : null,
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

    final depMatch = RegExp(r'^  ([A-Za-z0-9_]+):(.*)$').firstMatch(line);
    if (depMatch != null) {
      final depName = depMatch.group(1)!;
      final depValue = _parseYamlInlineScalar(depMatch.group(2)!);
      deps[depName] = depValue;
    }
  }
  return deps;
}

String _parseYamlInlineScalar(String raw) {
  final trimmed = raw.trimLeft();
  if (trimmed.isEmpty || trimmed.startsWith('#')) {
    return '';
  }
  final firstChar = trimmed[0];
  if (firstChar == '\'' || firstChar == '"') {
    final endIndex = trimmed.indexOf(firstChar, 1);
    if (endIndex != -1) {
      return trimmed.substring(1, endIndex).trim();
    }
    return trimmed.substring(1).trim();
  }
  final commentMatch = RegExp(r'\s#').firstMatch(trimmed);
  final withoutComment = commentMatch == null
      ? trimmed
      : trimmed.substring(0, commentMatch.start);
  return withoutComment.trim();
}

String _extractTrailingYamlComment(String rawValue) {
  final trimmed = rawValue.trimLeft();
  if (trimmed.isEmpty) return '';
  final firstChar = trimmed[0];
  if (firstChar == '\'' || firstChar == '"') {
    final endIndex = trimmed.indexOf(firstChar, 1);
    if (endIndex != -1) {
      final afterQuote = trimmed.substring(endIndex + 1);
      if (afterQuote.trimLeft().startsWith('#')) {
        return afterQuote;
      }
    }
    return '';
  }
  final commentMatch = RegExp(r'(\s+#.*)$').firstMatch(trimmed);
  return commentMatch?.group(1) ?? '';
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
      r'^(  ([A-Za-z0-9_]+):)(\s*)(.*)$',
    ).firstMatch(line);
    if (depMatch != null) {
      final depName = depMatch.group(2)!;
      final newValue = depConstraints[depName];
      final rawRest = depMatch.group(4)!;
      if (newValue != null && rawRest.isNotEmpty && !rawRest.startsWith('#')) {
        final spacer = depMatch.group(3)!.isEmpty ? ' ' : depMatch.group(3)!;
        final trailingComment = _extractTrailingYamlComment(rawRest);
        lines[i] = '${depMatch.group(1)}$spacer$newValue$trailingComment';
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
