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
import 'package:test/test.dart';

import '../src/version_sync.dart';
import '../src/workspace.dart';

void main() {
  group('runVersionSyncCheck', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('bui_version_sync_test_');
      _createWorkspaceFixture(tempRoot.path);
    });

    tearDown(() {
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    test('passes when all packages share a single version', () async {
      final out = StringBuffer();
      final err = StringBuffer();
      await runVersionSyncCheck(
        workspaceRoot: tempRoot.path,
        out: out,
        err: err,
      );
      expect(err.toString(), isEmpty);
      expect(
        out.toString(),
        contains('Version-sync check passed (4 packages at 0.4.1;'),
      );
    });

    test(
      'passes on compatible core patch bump while dependents stay ^0.4.1',
      () async {
        _writePackageVersion(tempRoot.path, 'flutter_bui', '0.4.2');
        _writeExamplePubspec(
          tempRoot.path,
          'flutter_bui',
          version: '0.4.2+1',
          coreConstraint: '^0.4.2',
        );
        _writePlaygroundPubspec(
          tempRoot.path,
          'flutter_bui',
          coreConstraint: '^0.4.2',
        );
        _writeChangelog(tempRoot.path, 'flutter_bui', '0.4.2');

        final out = StringBuffer();
        final err = StringBuffer();
        await runVersionSyncCheck(
          workspaceRoot: tempRoot.path,
          out: out,
          err: err,
        );
        expect(err.toString(), isEmpty);
        expect(
          out.toString(),
          contains(
            'flutter_bui 0.4.2, flutter_bui_media 0.4.1, '
            'flutter_bui_charts 0.4.1, flutter_bui_panels 0.4.1',
          ),
        );
      },
    );

    test('passes on independent companion version', () async {
      _writePackageVersion(
        tempRoot.path,
        'flutter_bui_media',
        '0.5.0',
        coreConstraint: '^0.4.1',
      );
      _writeExamplePubspec(
        tempRoot.path,
        'flutter_bui_media',
        version: '0.5.0+1',
        coreConstraint: '^0.4.1',
        ownConstraint: '^0.5.0',
      );
      _writePlaygroundPubspec(
        tempRoot.path,
        'flutter_bui_media',
        coreConstraint: '^0.4.1',
        ownConstraint: '^0.5.0',
      );
      _writeChangelog(tempRoot.path, 'flutter_bui_media', '0.5.0');

      final out = StringBuffer();
      final err = StringBuffer();
      await runVersionSyncCheck(
        workspaceRoot: tempRoot.path,
        out: out,
        err: err,
      );
      expect(err.toString(), isEmpty);
      expect(out.toString(), contains('flutter_bui_media 0.5.0'));
    });

    test('passes with quoted semver range constraints', () async {
      _writePackageVersion(
        tempRoot.path,
        'flutter_bui_charts',
        '0.4.1',
        coreConstraint: "'>=0.4.0 <0.5.0'",
      );

      final out = StringBuffer();
      final err = StringBuffer();
      await runVersionSyncCheck(
        workspaceRoot: tempRoot.path,
        out: out,
        err: err,
      );
      expect(err.toString(), isEmpty);
      expect(out.toString(), contains('Version-sync check passed'));
    });

    test('fails on incompatible breaking 0.5.0 core version', () async {
      _writePackageVersion(tempRoot.path, 'flutter_bui', '0.5.0');
      _writeExamplePubspec(
        tempRoot.path,
        'flutter_bui',
        version: '0.5.0+1',
        coreConstraint: '^0.5.0',
      );
      _writePlaygroundPubspec(
        tempRoot.path,
        'flutter_bui',
        coreConstraint: '^0.5.0',
      );
      _writeChangelog(tempRoot.path, 'flutter_bui', '0.5.0');

      final out = StringBuffer();
      final err = StringBuffer();
      await expectLater(
        runVersionSyncCheck(workspaceRoot: tempRoot.path, out: out, err: err),
        throwsA(isA<CliException>()),
      );
      expect(
        err.toString(),
        contains('does not allow current flutter_bui version 0.5.0'),
      );
    });

    test('fails on unbounded "any" constraint', () async {
      _writePackageVersion(
        tempRoot.path,
        'flutter_bui_panels',
        '0.4.1',
        coreConstraint: 'any',
      );

      final out = StringBuffer();
      final err = StringBuffer();
      await expectLater(
        runVersionSyncCheck(workspaceRoot: tempRoot.path, out: out, err: err),
        throwsA(isA<CliException>()),
      );
      expect(err.toString(), contains('is unbounded'));
    });

    test('fails on CHANGELOG version mismatch', () async {
      _writeChangelog(tempRoot.path, 'flutter_bui_charts', '0.4.0');

      final out = StringBuffer();
      final err = StringBuffer();
      await expectLater(
        runVersionSyncCheck(workspaceRoot: tempRoot.path, out: out, err: err),
        throwsA(isA<CliException>()),
      );
      expect(
        err.toString(),
        contains(
          'packages/flutter_bui_charts/CHANGELOG.md: top heading is "## 0.4.0"',
        ),
      );
    });

    test('fails on example base version mismatch', () async {
      _writeExamplePubspec(
        tempRoot.path,
        'flutter_bui_media',
        version: '0.4.0+1',
        coreConstraint: '^0.4.1',
        ownConstraint: '^0.4.1',
      );

      final out = StringBuffer();
      final err = StringBuffer();
      await expectLater(
        runVersionSyncCheck(workspaceRoot: tempRoot.path, out: out, err: err),
        throwsA(isA<CliException>()),
      );
      expect(
        err.toString(),
        contains(
          'packages/flutter_bui_media/example/pubspec.yaml: example version '
          '"0.4.0+1" (base 0.4.0) does not match',
        ),
      );
    });
  });

  group('runBumpVersion', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('bui_version_bump_test_');
      _createWorkspaceFixture(tempRoot.path);
    });

    tearDown(() {
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    test(
      'bump <companion> minor touches only that companion and passes sync check',
      () async {
        final beforeSnapshot = _snapshotAllPubspecs(tempRoot.path);
        final out = StringBuffer();

        await runBumpVersion(tempRoot.path, <String>[
          'flutter_bui_media',
          'minor',
        ], out: out);

        final afterSnapshot = _snapshotAllPubspecs(tempRoot.path);
        final changed = _diffSnapshots(beforeSnapshot, afterSnapshot);
        expect(
          changed,
          unorderedEquals(<String>[
            'packages/flutter_bui_media/pubspec.yaml',
            'packages/flutter_bui_media/example/pubspec.yaml',
            'packages/flutter_bui_media/docs/playground/pubspec.yaml',
          ]),
        );

        expect(
          afterSnapshot['packages/flutter_bui_media/pubspec.yaml'],
          allOf(contains('version: 0.5.0'), contains('flutter_bui: ^0.4.1')),
        );
        expect(
          afterSnapshot['packages/flutter_bui_media/example/pubspec.yaml'],
          allOf(
            contains('version: 0.5.0+1'),
            contains('flutter_bui: ^0.4.1'),
            contains('flutter_bui_media: ^0.5.0'),
          ),
        );
        expect(
          afterSnapshot['packages/flutter_bui_media/docs/playground/pubspec.yaml'],
          allOf(
            contains('flutter_bui: ^0.4.1'),
            contains('flutter_bui_media: ^0.5.0'),
          ),
        );

        expect(
          out.toString(),
          allOf(
            contains('packages/flutter_bui_media/CHANGELOG.md (## 0.5.0)'),
            contains('git tag flutter_bui_media-v0.5.0'),
            isNot(contains('packages/flutter_bui/CHANGELOG.md')),
          ),
        );

        _writeChangelog(tempRoot.path, 'flutter_bui_media', '0.5.0');
        await runVersionSyncCheck(
          workspaceRoot: tempRoot.path,
          out: StringBuffer(),
          err: StringBuffer(),
        );
      },
    );

    test(
      'bump flutter_bui patch leaves compatible dependents untouched',
      () async {
        final beforeSnapshot = _snapshotAllPubspecs(tempRoot.path);
        final out = StringBuffer();

        await runBumpVersion(tempRoot.path, <String>[
          'flutter_bui',
          'patch',
        ], out: out);

        final afterSnapshot = _snapshotAllPubspecs(tempRoot.path);
        final changed = _diffSnapshots(beforeSnapshot, afterSnapshot);
        expect(
          changed,
          unorderedEquals(<String>[
            'packages/flutter_bui/pubspec.yaml',
            'packages/flutter_bui/example/pubspec.yaml',
            'packages/flutter_bui/docs/playground/pubspec.yaml',
          ]),
        );

        expect(
          afterSnapshot['packages/flutter_bui/pubspec.yaml'],
          contains('version: 0.4.2'),
        );
        expect(
          afterSnapshot['packages/flutter_bui/example/pubspec.yaml'],
          allOf(contains('version: 0.4.2+1'), contains('flutter_bui: ^0.4.2')),
        );
        expect(
          afterSnapshot['packages/flutter_bui_charts/pubspec.yaml'],
          contains('flutter_bui: ^0.4.1'),
        );
        expect(
          afterSnapshot['tool/bui_playground_shared/pubspec.yaml'],
          contains('flutter_bui: ^0.4.1'),
        );
        expect(
          out.toString(),
          allOf(
            contains('Left 10 dependent pubspec(s) untouched'),
            contains('git tag flutter_bui-v0.4.2'),
          ),
        );

        _writeChangelog(tempRoot.path, 'flutter_bui', '0.4.2');
        await runVersionSyncCheck(
          workspaceRoot: tempRoot.path,
          out: StringBuffer(),
          err: StringBuffer(),
        );
      },
    );

    test(
      'bump flutter_bui patch --update-dependents updates all dependents',
      () async {
        final beforeSnapshot = _snapshotAllPubspecs(tempRoot.path);
        final out = StringBuffer();

        await runBumpVersion(tempRoot.path, <String>[
          'flutter_bui',
          'patch',
          '--update-dependents',
        ], out: out);

        final afterSnapshot = _snapshotAllPubspecs(tempRoot.path);
        final changed = _diffSnapshots(beforeSnapshot, afterSnapshot);
        expect(changed, hasLength(13));

        for (final relPath in _allDependentPubspecPaths) {
          expect(
            afterSnapshot[relPath],
            contains('flutter_bui: ^0.4.2'),
            reason: '$relPath should have updated flutter_bui constraint',
          );
        }
        // Companion versions themselves remain 0.4.1.
        expect(
          afterSnapshot['packages/flutter_bui_media/pubspec.yaml'],
          contains('version: 0.4.1'),
        );
        expect(out.toString(), contains('updated (--update-dependents)'));

        _writeChangelog(tempRoot.path, 'flutter_bui', '0.4.2');
        await runVersionSyncCheck(
          workspaceRoot: tempRoot.path,
          out: StringBuffer(),
          err: StringBuffer(),
        );
      },
    );

    test(
      'bump flutter_bui minor (0.4.1 -> 0.5.0) auto-updates incompatible dependents',
      () async {
        final beforeSnapshot = _snapshotAllPubspecs(tempRoot.path);
        final out = StringBuffer();

        await runBumpVersion(tempRoot.path, <String>[
          'flutter_bui',
          'minor',
        ], out: out);

        final afterSnapshot = _snapshotAllPubspecs(tempRoot.path);
        final changed = _diffSnapshots(beforeSnapshot, afterSnapshot);
        expect(changed, hasLength(13));

        expect(
          afterSnapshot['packages/flutter_bui/pubspec.yaml'],
          contains('version: 0.5.0'),
        );
        for (final relPath in _allDependentPubspecPaths) {
          expect(
            afterSnapshot[relPath],
            contains('flutter_bui: ^0.5.0'),
            reason: '$relPath should auto-update incompatible constraint',
          );
        }
        expect(
          out.toString(),
          allOf(
            contains('auto-updated (current "^0.4.1" does not allow 0.5.0)'),
            contains('packages/flutter_bui/CHANGELOG.md (## 0.5.0)'),
            contains('git tag flutter_bui-v0.5.0'),
          ),
        );

        _writeChangelog(tempRoot.path, 'flutter_bui', '0.5.0');
        await runVersionSyncCheck(
          workspaceRoot: tempRoot.path,
          out: StringBuffer(),
          err: StringBuffer(),
        );
      },
    );

    test(
      'bump all <x.y.z> sets all 4 packages and all constraints to ^<x.y.z>',
      () async {
        final out = StringBuffer();

        await runBumpVersion(tempRoot.path, <String>['all', '0.6.0'], out: out);

        final afterSnapshot = _snapshotAllPubspecs(tempRoot.path);
        for (final pkg in kPackages) {
          expect(
            afterSnapshot['packages/${pkg.name}/pubspec.yaml'],
            contains('version: 0.6.0'),
          );
          expect(
            afterSnapshot['packages/${pkg.name}/example/pubspec.yaml'],
            allOf(
              contains('version: 0.6.0+1'),
              contains('flutter_bui: ^0.6.0'),
            ),
          );
          expect(
            afterSnapshot['packages/${pkg.name}/docs/playground/pubspec.yaml'],
            contains('flutter_bui: ^0.6.0'),
          );
          if (pkg.name != 'flutter_bui') {
            expect(
              afterSnapshot['packages/${pkg.name}/pubspec.yaml'],
              contains('flutter_bui: ^0.6.0'),
            );
            expect(
              afterSnapshot['packages/${pkg.name}/example/pubspec.yaml'],
              contains('${pkg.name}: ^0.6.0'),
            );
            expect(
              afterSnapshot['packages/${pkg.name}/docs/playground/pubspec.yaml'],
              contains('${pkg.name}: ^0.6.0'),
            );
          }
          _writeChangelog(tempRoot.path, pkg.name, '0.6.0');
        }
        expect(
          afterSnapshot['tool/bui_playground_shared/pubspec.yaml'],
          contains('flutter_bui: ^0.6.0'),
        );
        expect(
          out.toString(),
          allOf(
            contains('git tag flutter_bui-v0.6.0'),
            contains('git tag flutter_bui_media-v0.6.0'),
            contains('git tag flutter_bui_charts-v0.6.0'),
            contains('git tag flutter_bui_panels-v0.6.0'),
          ),
        );

        await runVersionSyncCheck(
          workspaceRoot: tempRoot.path,
          out: StringBuffer(),
          err: StringBuffer(),
        );
      },
    );

    test(
      'bump all patch bumps each package from its own version and preserves compatible core constraints',
      () async {
        _writePackageVersion(
          tempRoot.path,
          'flutter_bui_media',
          '0.5.0',
          coreConstraint: '^0.4.1',
        );
        _writeExamplePubspec(
          tempRoot.path,
          'flutter_bui_media',
          version: '0.5.0+1',
          coreConstraint: '^0.4.1',
          ownConstraint: '^0.5.0',
        );
        _writePlaygroundPubspec(
          tempRoot.path,
          'flutter_bui_media',
          coreConstraint: '^0.4.1',
          ownConstraint: '^0.5.0',
        );

        final out = StringBuffer();
        await runBumpVersion(tempRoot.path, <String>['all', 'patch'], out: out);

        final afterSnapshot = _snapshotAllPubspecs(tempRoot.path);
        expect(
          afterSnapshot['packages/flutter_bui/pubspec.yaml'],
          contains('version: 0.4.2'),
        );
        expect(
          afterSnapshot['packages/flutter_bui_media/pubspec.yaml'],
          allOf(contains('version: 0.5.1'), contains('flutter_bui: ^0.4.1')),
        );
        expect(
          afterSnapshot['packages/flutter_bui_charts/pubspec.yaml'],
          allOf(contains('version: 0.4.2'), contains('flutter_bui: ^0.4.1')),
        );
        expect(
          afterSnapshot['tool/bui_playground_shared/pubspec.yaml'],
          contains('flutter_bui: ^0.4.1'),
        );

        _writeChangelog(tempRoot.path, 'flutter_bui', '0.4.2');
        _writeChangelog(tempRoot.path, 'flutter_bui_media', '0.5.1');
        _writeChangelog(tempRoot.path, 'flutter_bui_charts', '0.4.2');
        _writeChangelog(tempRoot.path, 'flutter_bui_panels', '0.4.2');
        await runVersionSyncCheck(
          workspaceRoot: tempRoot.path,
          out: StringBuffer(),
          err: StringBuffer(),
        );
      },
    );

    test(
      'rejects invalid usage, unknown package, and build metadata',
      () async {
        await expectLater(
          runBumpVersion(tempRoot.path, <String>['0.5.0'], out: StringBuffer()),
          throwsA(isA<CliException>()),
        );
        await expectLater(
          runBumpVersion(tempRoot.path, <String>[
            'unknown_pkg',
            'patch',
          ], out: StringBuffer()),
          throwsA(isA<CliException>()),
        );
        await expectLater(
          runBumpVersion(tempRoot.path, <String>[
            'flutter_bui',
            '0.5.0+1',
          ], out: StringBuffer()),
          throwsA(isA<CliException>()),
        );
      },
    );
  });
}

const List<String> _allDependentPubspecPaths = <String>[
  'packages/flutter_bui_media/pubspec.yaml',
  'packages/flutter_bui_charts/pubspec.yaml',
  'packages/flutter_bui_panels/pubspec.yaml',
  'packages/flutter_bui_media/example/pubspec.yaml',
  'packages/flutter_bui_charts/example/pubspec.yaml',
  'packages/flutter_bui_panels/example/pubspec.yaml',
  'packages/flutter_bui_media/docs/playground/pubspec.yaml',
  'packages/flutter_bui_charts/docs/playground/pubspec.yaml',
  'packages/flutter_bui_panels/docs/playground/pubspec.yaml',
  'tool/bui_playground_shared/pubspec.yaml',
];

void _createWorkspaceFixture(String root, {String version = '0.4.1'}) {
  for (final pkg in kPackages) {
    _writePackageVersion(
      root,
      pkg.name,
      version,
      coreConstraint: pkg.name == 'flutter_bui' ? null : '^$version',
    );
    _writeExamplePubspec(
      root,
      pkg.name,
      version: '$version+1',
      coreConstraint: '^$version',
      ownConstraint: pkg.name == 'flutter_bui' ? null : '^$version',
    );
    _writePlaygroundPubspec(
      root,
      pkg.name,
      coreConstraint: '^$version',
      ownConstraint: pkg.name == 'flutter_bui' ? null : '^$version',
    );
    _writeChangelog(root, pkg.name, version);
  }
  _writeFile(p.join(root, 'tool', 'bui_playground_shared', 'pubspec.yaml'), '''
name: bui_playground_shared
publish_to: none
version: 0.1.0

dependencies:
  flutter:
    sdk: flutter
  flutter_bui: ^$version
''');
}

void _writePackageVersion(
  String root,
  String pkgName,
  String version, {
  String? coreConstraint,
}) {
  final deps = StringBuffer()
    ..writeln('dependencies:')
    ..writeln('  flutter:')
    ..writeln('    sdk: flutter');
  if (coreConstraint != null) {
    deps.writeln('  flutter_bui: $coreConstraint');
  }
  _writeFile(p.join(root, 'packages', pkgName, 'pubspec.yaml'), '''
name: $pkgName
version: $version

${deps.toString().trimRight()}
''');
}

void _writeExamplePubspec(
  String root,
  String pkgName, {
  required String version,
  required String coreConstraint,
  String? ownConstraint,
}) {
  final deps = StringBuffer()
    ..writeln('dependencies:')
    ..writeln('  flutter:')
    ..writeln('    sdk: flutter')
    ..writeln('  flutter_bui: $coreConstraint');
  if (ownConstraint != null) {
    deps.writeln('  $pkgName: $ownConstraint');
  }
  _writeFile(p.join(root, 'packages', pkgName, 'example', 'pubspec.yaml'), '''
name: ${pkgName}_example
publish_to: none
version: $version

${deps.toString().trimRight()}
''');
}

void _writePlaygroundPubspec(
  String root,
  String pkgName, {
  required String coreConstraint,
  String? ownConstraint,
}) {
  final deps = StringBuffer()
    ..writeln('dependencies:')
    ..writeln('  bui_playground_shared: ^0.1.0')
    ..writeln('  flutter:')
    ..writeln('    sdk: flutter')
    ..writeln('  flutter_bui: $coreConstraint');
  if (ownConstraint != null) {
    deps.writeln('  $pkgName: $ownConstraint');
  }
  _writeFile(
    p.join(root, 'packages', pkgName, 'docs', 'playground', 'pubspec.yaml'),
    '''
name: ${pkgName}_docs_playground
publish_to: none
version: 0.1.0

${deps.toString().trimRight()}
''',
  );
}

void _writeChangelog(String root, String pkgName, String version) {
  _writeFile(p.join(root, 'packages', pkgName, 'CHANGELOG.md'), '''
# Changelog

## $version

- Release $version.
''');
}

void _writeFile(String path, String content) {
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}

Map<String, String> _snapshotAllPubspecs(String root) {
  final paths = <String>[
    for (final pkg in kPackages) ...<String>[
      'packages/${pkg.name}/pubspec.yaml',
      'packages/${pkg.name}/example/pubspec.yaml',
      'packages/${pkg.name}/docs/playground/pubspec.yaml',
    ],
    'tool/bui_playground_shared/pubspec.yaml',
  ];
  return <String, String>{
    for (final rel in paths) rel: File(p.join(root, rel)).readAsStringSync(),
  };
}

List<String> _diffSnapshots(
  Map<String, String> before,
  Map<String, String> after,
) {
  return <String>[
    for (final key in before.keys)
      if (before[key] != after[key]) key,
  ];
}
