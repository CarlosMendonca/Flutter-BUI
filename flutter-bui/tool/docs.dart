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

// Documentation, screenshot capture, Hugo/Hextra staging, playground build,
// verification, and local README preview CLI for the flutter_bui workspace.
//
// Usage (from flutter-bui/ root):
//   dart run tool/docs.dart capture-screenshots [pkg|all] [--skip-build]
//   dart run tool/docs.dart preview-readmes
//   dart run tool/docs.dart build-playground [pkg|all] [--base-href-prefix /Flutter-BUI]
//   dart run tool/docs.dart serve <pkg> [--port 1313] [--skip-build]
//   dart run tool/docs.dart stage-all [--port 8080] [--no-serve] [--base-path /Flutter-BUI] [--base-url <url>]
//   dart run tool/docs.dart check [--skip-hugo-if-missing] [--license-only] [--tool-only]
//   dart run tool/docs.dart bump <pkg|all> <patch|minor|major|x.y.z> [--update-dependents]

import 'dart:io';

import 'src/hugo.dart';
import 'src/license_check.dart';
import 'src/readme_preview.dart';
import 'src/screenshots.dart';
import 'src/version_sync.dart';
import 'src/workspace.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty ||
      args.first == '-h' ||
      args.first == '--help' ||
      args.first == 'help') {
    _printUsage();
    return;
  }

  final workspaceRoot = resolveWorkspaceRoot();
  final command = args.first;
  final rest = args.sublist(1);

  try {
    switch (command) {
      case 'capture-screenshots':
        await runCaptureScreenshots(workspaceRoot, rest);
      case 'preview-readmes':
        await runPreviewReadmes(workspaceRoot);
      case 'build-playground':
        await runBuildPlayground(workspaceRoot, rest);
      case 'serve':
        await runServe(workspaceRoot, rest);
      case 'stage-all':
        await runStageAll(workspaceRoot, rest);
      case 'check':
        await _runCheck(workspaceRoot, rest);
      case 'bump':
        await runBumpVersion(workspaceRoot, rest);
      default:
        stderr.writeln('Unknown subcommand: $command\n');
        _printUsage();
        exitCode = 64;
    }
  } on CliException catch (e) {
    stderr.writeln('ERROR: ${e.message}');
    exitCode = 1;
  }
}

Future<void> _runCheck(String workspaceRoot, List<String> args) async {
  var skipHugoIfMissing = false;
  var licenseOnly = false;
  var toolOnly = false;

  for (final arg in args) {
    if (arg == '--skip-hugo-if-missing' ||
        arg == '--skip-hugo-if-missing=true') {
      skipHugoIfMissing = true;
    } else if (arg == '--skip-hugo-if-missing=false') {
      skipHugoIfMissing = false;
    } else if (arg == '--license-only') {
      licenseOnly = true;
    } else if (arg == '--tool-only') {
      toolOnly = true;
    } else {
      throw CliException('Unknown option for check: $arg');
    }
  }

  if (!licenseOnly) {
    await runVersionSyncCheck(workspaceRoot: workspaceRoot);
    await runHugoChecks(
      workspaceRoot: workspaceRoot,
      skipHugoIfMissing: skipHugoIfMissing,
    );
    await runPlaygroundChecks(workspaceRoot: workspaceRoot);
  }

  await runLicenseHygieneCheck(
    workspaceRoot: workspaceRoot,
    toolAndRootOnly: toolOnly,
  );
  stdout.writeln('\nAll docs checks passed.');
}

void _printUsage() {
  stdout.writeln('''
flutter-bui docs & media tooling CLI

Usage (run from flutter-bui/):
  dart run tool/docs.dart <subcommand> [options]

Subcommands:
  capture-screenshots [pkg|all] [--skip-build]
      Builds Flutter Web release bundles for one package or all 4 packages,
      serves each bundle on 127.0.0.1, captures hi-DPI (2880x1800 @2x)
      dark & light screenshots via a shared headless Chrome session, and writes:
        - packages/<pkg>/docs/static/images/demo-dark.webp
        - packages/<pkg>/docs/static/images/demo-light.webp
        - packages/<pkg>/doc/screenshot.webp (1280x800, <= 150 KB)

  preview-readmes
      Generates a local offline HTML preview of all package README.md files
      in build/readme_preview/index.html with raw.githubusercontent.com URLs
      rewritten to local paths and an interactive Dark/Light theme switcher.

  build-playground [pkg|all] [--base-href-prefix /Flutter-BUI]
      Runs `flutter pub get` once at the workspace root and `flutter build web --release --no-web-resources-cdn`
      inside packages/<pkg>/docs/playground/ with --base-href set to
      `<prefix>/<pkg>/playground/` (or `/playground/` when prefix is empty),
      then copies the web bundle into packages/<pkg>/docs/static/playground/.

  serve <pkg> [--port 1313] [--skip-build]
      Builds packages/<pkg>/docs/static/playground/ for `/playground/` (unless
      --skip-build) and starts `hugo server -D --noBuildLock --port <port>`.

  stage-all [--port 8080] [--no-serve] [--base-path /Flutter-BUI] [--base-url <url>] [--skip-playground-build]
      Builds all 4 playgrounds and all 4 Hugo sites plus the root landing hub
      and root 404.html into build/docs_stage/<base-path>/, and optionally
      serves build/docs_stage/ locally over HTTP.

  check [--skip-hugo-if-missing[=true|false]] [--license-only] [--tool-only]
      Runs workspace version-sync checks, strict Hugo builds
      (`--gc --minify --panicOnWarning --printPathWarnings --noBuildLock`),
      workspace `flutter pub get` + `bui_playground_shared` & all 4 package playground
      `flutter analyze && flutter test`, and workspace-wide license & hygiene checks.

  bump <pkg|all> <patch|minor|major|x.y.z> [--update-dependents]
      Bumps one publishable package or all 4 packages using a relative semver
      increment (`patch`, `minor`, `major`) or an explicit `<x.y.z>` version.
      Updates each bumped package's own example (`<ver>+1`) and playground,
      and auto-updates dependent `flutter_bui:` constraints whenever a core
      bump is incompatible (or when `--update-dependents` / `bump all <x.y.z>`
      is specified), printing affected CHANGELOG and `git tag` next steps.

Packages:
  ${kPackages.map((PackageInfo pkg) => pkg.name).join(', ')}
''');
}
