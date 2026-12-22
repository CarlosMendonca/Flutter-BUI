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

import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'workspace.dart';

/// Builds Flutter Web playgrounds for one or all packages.
Future<void> runBuildPlayground(String workspaceRoot, List<String> args) async {
  var baseHrefPrefix = '/Flutter-BUI';
  final positional = <String>[];

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--base-href-prefix') {
      if (i + 1 >= args.length) {
        throw const CliException('--base-href-prefix requires a value.');
      }
      baseHrefPrefix = args[++i];
    } else if (arg.startsWith('--base-href-prefix=')) {
      baseHrefPrefix = arg.substring('--base-href-prefix='.length);
    } else if (arg == '--local') {
      baseHrefPrefix = '';
    } else if (arg.startsWith('-')) {
      throw CliException('Unknown option for build-playground: $arg');
    } else {
      positional.add(arg);
    }
  }

  final targetName = positional.isEmpty ? 'all' : positional.first;
  final targets = resolveTargetPackages(targetName);
  final normalizedPrefix = normalizeBasePath(baseHrefPrefix);

  await runCheckedProcess(
    executable: 'flutter',
    arguments: const <String>['pub', 'get'],
    workingDirectory: workspaceRoot,
    label: 'flutter pub get (workspace)',
  );

  for (final pkg in targets) {
    final baseHref = normalizedPrefix.isEmpty
        ? '/playground/'
        : '$normalizedPrefix/${pkg.name}/playground/';
    await buildPlayground(
      workspaceRoot: workspaceRoot,
      pkg: pkg,
      baseHref: baseHref,
      runPubGet: false,
    );
  }

  stdout.writeln('\nAll requested playgrounds built successfully.');
}

/// Builds a single package's Flutter Web playground and copies it into
/// `docs/static/playground/`.
Future<void> buildPlayground({
  required String workspaceRoot,
  required PackageInfo pkg,
  required String baseHref,
  bool runPubGet = true,
}) async {
  final playgroundDir = pkg.playgroundDir(workspaceRoot);
  final pubspec = File(p.join(playgroundDir, 'pubspec.yaml'));
  if (!pubspec.existsSync()) {
    throw CliException(
      'Missing playground Flutter app for ${pkg.name} at '
      '${p.relative(playgroundDir, from: workspaceRoot)}.',
    );
  }

  stdout.writeln('\n=== Playground: ${pkg.name} (base-href: $baseHref) ===');

  if (runPubGet) {
    await runCheckedProcess(
      executable: 'flutter',
      arguments: const <String>['pub', 'get'],
      workingDirectory: workspaceRoot,
      label: 'flutter pub get (workspace)',
    );
  }

  await runCheckedProcess(
    executable: 'flutter',
    arguments: <String>[
      'build',
      'web',
      '--release',
      '--no-web-resources-cdn',
      '--no-wasm-dry-run',
      '--base-href',
      baseHref,
    ],
    workingDirectory: playgroundDir,
    label: 'flutter build web (${pkg.name}/docs/playground)',
  );

  final builtDir = Directory(p.join(playgroundDir, 'build', 'web'));
  if (!builtDir.existsSync()) {
    throw CliException(
      'Expected web output at ${builtDir.path}, but directory does not exist.',
    );
  }

  final targetDir = Directory(pkg.staticPlaygroundDir(workspaceRoot));
  if (targetDir.existsSync()) {
    await targetDir.delete(recursive: true);
  }
  await copyDirectory(builtDir, targetDir);
  stdout.writeln(
    'Copied playground bundle -> '
    '${p.relative(targetDir.path, from: workspaceRoot)}',
  );
}

/// Builds a single package's playground and starts `hugo server`.
Future<void> runServe(String workspaceRoot, List<String> args) async {
  var port = 1313;
  var skipBuild = false;
  final positional = <String>[];

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--port') {
      if (i + 1 >= args.length) {
        throw const CliException('--port requires an integer value.');
      }
      port = parsePort(args[++i]);
    } else if (arg.startsWith('--port=')) {
      port = parsePort(arg.substring('--port='.length));
    } else if (arg == '--skip-build') {
      skipBuild = true;
    } else if (arg.startsWith('-')) {
      throw CliException('Unknown option for serve: $arg');
    } else {
      positional.add(arg);
    }
  }

  if (positional.isEmpty) {
    throw CliException(
      'serve requires a package name: '
      '${kPackages.map((PackageInfo pkg) => pkg.name).join(', ')}',
    );
  }
  if (positional.first == 'all') {
    throw const CliException(
      'serve supports a single package. Use `stage-all` to preview all 4 sites.',
    );
  }

  final pkg = resolveTargetPackages(positional.first).single;
  final docsDir = pkg.docsDir(workspaceRoot);
  if (!File(pkg.hugoConfigPath(workspaceRoot)).existsSync()) {
    throw CliException(
      'Missing Hugo configuration at '
      '${p.relative(pkg.hugoConfigPath(workspaceRoot), from: workspaceRoot)}.',
    );
  }

  final hugoPath = await which('hugo');
  if (hugoPath == null) {
    throw const CliException(
      'hugo not found on PATH. Run via `mise exec -- dart run tool/docs.dart serve ...`.',
    );
  }

  await ensurePortAvailable(port);

  if (!skipBuild) {
    await buildPlayground(
      workspaceRoot: workspaceRoot,
      pkg: pkg,
      baseHref: '/playground/',
    );
  } else {
    stdout.writeln(
      'Skipping playground build (--skip-build); using existing static/playground/.',
    );
  }

  stdout.writeln(
    '\nStarting Hugo dev server for ${pkg.name} on http://localhost:$port/ ...',
  );
  final proc = await Process.start(
    hugoPath,
    <String>['server', '-D', '--noBuildLock', '--port', '$port'],
    workingDirectory: docsDir,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );
  final code = await proc.exitCode;
  if (code != 0) {
    throw CliException('hugo server exited with status $code.');
  }
}

/// Stages all 4 playgrounds, all 4 Hugo sites, the root landing hub, and a
/// root `404.html` into `build/docs_stage/<base-path>/`.
Future<void> runStageAll(String workspaceRoot, List<String> args) async {
  var port = 8080;
  var noServe = false;
  var basePath = '/Flutter-BUI';
  String? baseUrl;
  var skipPlaygroundBuild = false;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--port') {
      if (i + 1 >= args.length) {
        throw const CliException('--port requires an integer value.');
      }
      port = parsePort(args[++i]);
    } else if (arg.startsWith('--port=')) {
      port = parsePort(arg.substring('--port='.length));
    } else if (arg == '--no-serve') {
      noServe = true;
    } else if (arg == '--skip-playground-build') {
      skipPlaygroundBuild = true;
    } else if (arg == '--base-path') {
      if (i + 1 >= args.length) {
        throw const CliException('--base-path requires a value.');
      }
      basePath = args[++i];
    } else if (arg.startsWith('--base-path=')) {
      basePath = arg.substring('--base-path='.length);
    } else if (arg == '--base-url') {
      if (i + 1 >= args.length) {
        throw const CliException('--base-url requires a value.');
      }
      baseUrl = args[++i];
    } else if (arg.startsWith('--base-url=')) {
      baseUrl = arg.substring('--base-url='.length);
    } else {
      throw CliException('Unknown option for stage-all: $arg');
    }
  }

  final hugoPath = await which('hugo');
  if (hugoPath == null) {
    throw const CliException(
      'hugo not found on PATH. Run via `mise exec -- dart run tool/docs.dart stage-all ...`.',
    );
  }

  // Fail fast on port conflict BEFORE spending minutes building 4 sites.
  if (!noServe) {
    await ensurePortAvailable(port);
  }

  final normalizedBasePath = normalizeBasePath(basePath);
  final effectiveBaseUrl = stripTrailingSlashes(
    baseUrl ?? 'http://127.0.0.1:$port$normalizedBasePath',
  );

  final stageRoot = Directory(p.join(workspaceRoot, 'build', 'docs_stage'));
  if (stageRoot.existsSync()) {
    await stageRoot.delete(recursive: true);
  }
  final stageTargetDir = Directory(
    normalizedBasePath.isEmpty
        ? stageRoot.path
        : p.join(stageRoot.path, normalizedBasePath.substring(1)),
  );
  await stageTargetDir.create(recursive: true);

  // Write root landing hub, root 404.html, and .nojekyll.
  final hubTemplate = File(
    p.join(workspaceRoot, 'tool', 'hugo_bui_shared', 'hub_index.html'),
  );
  if (!hubTemplate.existsSync()) {
    throw CliException('Missing hub template at ${hubTemplate.path}.');
  }
  await hubTemplate.copy(p.join(stageTargetDir.path, 'index.html'));

  final hub404Template = File(
    p.join(workspaceRoot, 'tool', 'hugo_bui_shared', 'hub_404.html'),
  );
  if (!hub404Template.existsSync()) {
    throw CliException('Missing root 404 template at ${hub404Template.path}.');
  }
  final rendered404 = (await hub404Template.readAsString()).replaceAll(
    '{{BASE_PATH}}',
    normalizedBasePath,
  );
  await File(
    p.join(stageTargetDir.path, '404.html'),
  ).writeAsString(rendered404);

  await File(p.join(stageTargetDir.path, '.nojekyll')).writeAsString('');

  if (!skipPlaygroundBuild) {
    await runCheckedProcess(
      executable: 'flutter',
      arguments: const <String>['pub', 'get'],
      workingDirectory: workspaceRoot,
      label: 'flutter pub get (workspace)',
    );
  }

  for (final pkg in kPackages) {
    final hugoConfig = File(pkg.hugoConfigPath(workspaceRoot));
    if (!hugoConfig.existsSync()) {
      throw CliException(
        'Missing Hugo site for ${pkg.name} at '
        '${p.relative(hugoConfig.path, from: workspaceRoot)}.',
      );
    }

    if (!skipPlaygroundBuild) {
      final playgroundBaseHref = '$normalizedBasePath/${pkg.name}/playground/';
      await buildPlayground(
        workspaceRoot: workspaceRoot,
        pkg: pkg,
        baseHref: playgroundBaseHref,
        runPubGet: false,
      );
    }

    final pkgDestDir = p.join(stageTargetDir.path, pkg.name);
    final pkgBaseUrl = '$effectiveBaseUrl/${pkg.name}/';
    stdout.writeln('\n=== Hugo build: ${pkg.name} (--baseURL $pkgBaseUrl) ===');
    await runCheckedProcess(
      executable: hugoPath,
      arguments: <String>[
        '--gc',
        '--minify',
        '--panicOnWarning',
        '--printPathWarnings',
        '--noBuildLock',
        '--baseURL',
        pkgBaseUrl,
        '--destination',
        pkgDestDir,
      ],
      workingDirectory: pkg.docsDir(workspaceRoot),
      environment: const <String, String>{'HUGO_ENVIRONMENT': 'production'},
      label: 'hugo build (${pkg.name})',
    );
  }

  stdout.writeln(
    '\nStaged multi-site documentation at:\n'
    '  ${p.canonicalize(stageTargetDir.path)}',
  );

  if (noServe) {
    return;
  }

  final server = await StaticWebServer.start(
    stageRoot.path,
    port: port,
    rootRedirect: normalizedBasePath.isEmpty ? null : '$normalizedBasePath/',
  );
  final hubUrl = 'http://127.0.0.1:${server.port}$normalizedBasePath/';
  stdout.writeln('\nServing staged docs at: $hubUrl');
  stdout.writeln('Press Ctrl+C to stop.');

  final completer = Completer<void>();
  late final StreamSubscription<ProcessSignal> sigIntSub;
  StreamSubscription<ProcessSignal>? sigTermSub;

  void triggerStop(ProcessSignal _) {
    if (!completer.isCompleted) {
      completer.complete();
    }
  }

  sigIntSub = ProcessSignal.sigint.watch().listen(triggerStop);
  if (!Platform.isWindows) {
    sigTermSub = ProcessSignal.sigterm.watch().listen(triggerStop);
  }

  try {
    await completer.future;
  } finally {
    await sigIntSub.cancel();
    await sigTermSub?.cancel();
    await server.close();
  }
}

/// Runs strict Hugo builds across all 4 package docs sites with `--noBuildLock`.
Future<void> runHugoChecks({
  required String workspaceRoot,
  required bool skipHugoIfMissing,
}) async {
  final hugoPath = await which('hugo');
  if (hugoPath == null) {
    if (skipHugoIfMissing) {
      stderr.writeln(
        'WARN: hugo not found on PATH; skipping Hugo checks (--skip-hugo-if-missing).',
      );
      return;
    }
    throw const CliException(
      'hugo not found on PATH. Install via `mise install` or run under `mise exec --`.',
    );
  }

  final tempOut = await Directory.systemTemp.createTemp('flutter_bui_hugo_');
  try {
    for (final pkg in kPackages) {
      final hugoConfig = File(pkg.hugoConfigPath(workspaceRoot));
      if (!hugoConfig.existsSync()) {
        throw CliException(
          'Missing Hugo site for ${pkg.name} at '
          '${p.relative(hugoConfig.path, from: workspaceRoot)}.',
        );
      }
      stdout.writeln('\n=== Hugo strict check: ${pkg.name} ===');
      await runCheckedProcess(
        executable: hugoPath,
        arguments: <String>[
          '--gc',
          '--minify',
          '--panicOnWarning',
          '--printPathWarnings',
          '--noBuildLock',
          '--destination',
          p.join(tempOut.path, pkg.name),
        ],
        workingDirectory: pkg.docsDir(workspaceRoot),
        environment: const <String, String>{'HUGO_ENVIRONMENT': 'production'},
        label: 'hugo strict check (${pkg.name})',
      );
    }
  } finally {
    try {
      await tempOut.delete(recursive: true);
    } catch (_) {
      // Best-effort cleanup of temp output directory.
    }
  }
}

/// Runs workspace-root `flutter pub get` once, then `flutter analyze` and
/// `flutter test` on the shared playground runtime and all 4 package playground
/// apps.
Future<void> runPlaygroundChecks({required String workspaceRoot}) async {
  stdout.writeln('\n=== Workspace pub get ===');
  await runCheckedProcess(
    executable: 'flutter',
    arguments: const <String>['pub', 'get'],
    workingDirectory: workspaceRoot,
    label: 'flutter pub get (workspace)',
  );

  final sharedDir = p.join(workspaceRoot, 'tool', 'bui_playground_shared');
  if (File(p.join(sharedDir, 'pubspec.yaml')).existsSync()) {
    stdout.writeln('\n=== Playground shared analyze & test ===');
    await runCheckedProcess(
      executable: 'flutter',
      arguments: const <String>['analyze'],
      workingDirectory: sharedDir,
      label: 'flutter analyze (tool/bui_playground_shared)',
    );
    await runCheckedProcess(
      executable: 'flutter',
      arguments: const <String>['test'],
      workingDirectory: sharedDir,
      label: 'flutter test (tool/bui_playground_shared)',
    );
  }

  for (final pkg in kPackages) {
    final playgroundDir = pkg.playgroundDir(workspaceRoot);
    final pubspec = File(p.join(playgroundDir, 'pubspec.yaml'));
    if (!pubspec.existsSync()) {
      throw CliException(
        'Missing playground app for ${pkg.name} at '
        '${p.relative(playgroundDir, from: workspaceRoot)}.',
      );
    }
    stdout.writeln('\n=== Playground analyze & test: ${pkg.name} ===');
    await runCheckedProcess(
      executable: 'flutter',
      arguments: const <String>['analyze'],
      workingDirectory: playgroundDir,
      label: 'flutter analyze (${pkg.name}/docs/playground)',
    );
    await runCheckedProcess(
      executable: 'flutter',
      arguments: const <String>['test'],
      workingDirectory: playgroundDir,
      label: 'flutter test (${pkg.name}/docs/playground)',
    );
  }
}
