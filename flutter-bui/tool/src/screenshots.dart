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

import 'chrome_cdp.dart';
import 'workspace.dart';

const int _pubDevWidth = 1280;
const int _pubDevHeight = 800;
const int _maxPubDevBytes = 150 * 1024;

enum _WebpEncoderKind { cwebp, ffmpeg, pythonPil }

class _WebpEncoder {
  const _WebpEncoder(this.kind, this.executable);
  final _WebpEncoderKind kind;
  final String executable;
}

/// Captures dark/light demo WebP screenshots and pub.dev cards across packages,
/// reusing a single headless Chrome session across `all`.
Future<void> runCaptureScreenshots(
  String workspaceRoot,
  List<String> args,
) async {
  var skipBuild = false;
  final positional = <String>[];
  for (final arg in args) {
    if (arg == '--skip-build') {
      skipBuild = true;
    } else if (arg.startsWith('-')) {
      throw CliException('Unknown option for capture-screenshots: $arg');
    } else {
      positional.add(arg);
    }
  }

  final targetName = positional.isEmpty ? 'all' : positional.first;
  final targets = resolveTargetPackages(targetName);

  final chromePath = await findChromeExecutable();
  final encoder = await _detectWebpEncoder();
  stdout.writeln('Using Chrome: $chromePath');
  stdout.writeln(
    'Using WebP encoder: ${encoder.kind.name} (${encoder.executable})',
  );

  final tempDir = await Directory.systemTemp.createTemp('flutter_bui_shots_');
  final cdp = await HeadlessChromeSession.launch(chromePath);
  try {
    for (final pkg in targets) {
      await _capturePackageScreenshots(
        workspaceRoot: workspaceRoot,
        pkg: pkg,
        cdp: cdp,
        encoder: encoder,
        tempDir: tempDir,
        skipBuild: skipBuild,
      );
    }
  } finally {
    await cdp.close();
    try {
      await tempDir.delete(recursive: true);
    } catch (_) {
      // Best-effort cleanup of temp directory.
    }
  }

  stdout.writeln('\nAll requested screenshots captured successfully.');
}

Future<void> _capturePackageScreenshots({
  required String workspaceRoot,
  required PackageInfo pkg,
  required HeadlessChromeSession cdp,
  required _WebpEncoder encoder,
  required Directory tempDir,
  required bool skipBuild,
}) async {
  stdout.writeln('\n=== ${pkg.name} ===');
  final exampleDir = pkg.exampleDir(workspaceRoot);
  final webBuildDir = Directory(p.join(exampleDir, 'build', 'web'));

  if (!skipBuild || !webBuildDir.existsSync()) {
    stdout.writeln('Building web release bundle for ${pkg.name}/example...');
    await runCheckedProcess(
      executable: 'flutter',
      arguments: const <String>['pub', 'get'],
      workingDirectory: exampleDir,
      label: 'flutter pub get (${pkg.name}/example)',
    );
    await runCheckedProcess(
      executable: 'flutter',
      arguments: const <String>[
        'build',
        'web',
        '--release',
        '--no-web-resources-cdn',
        '--no-wasm-dry-run',
      ],
      workingDirectory: exampleDir,
      label: 'flutter build web --release (${pkg.name}/example)',
    );
  } else {
    stdout.writeln('Reusing existing web build at ${webBuildDir.path}');
  }

  final server = await StaticWebServer.start(webBuildDir.path);
  try {
    final darkPng = File(p.join(tempDir.path, '${pkg.name}-dark.png'));
    final lightPng = File(p.join(tempDir.path, '${pkg.name}-light.png'));

    stdout.writeln('Capturing dark theme (?theme=dark)...');
    final darkBytes = await cdp.captureFlutterUrl(
      'http://127.0.0.1:${server.port}/?theme=dark',
      label: '${pkg.name}:dark',
    );
    await darkPng.writeAsBytes(darkBytes, flush: true);

    stdout.writeln('Capturing light theme (?theme=light)...');
    final lightBytes = await cdp.captureFlutterUrl(
      'http://127.0.0.1:${server.port}/?theme=light',
      label: '${pkg.name}:light',
    );
    await lightPng.writeAsBytes(lightBytes, flush: true);

    final darkOut = pkg.darkScreenshotPath(workspaceRoot);
    final lightOut = pkg.lightScreenshotPath(workspaceRoot);
    final pubDevOut = pkg.pubDevScreenshotPath(workspaceRoot);

    await _encodeWebp(
      encoder: encoder,
      inputPng: darkPng.path,
      outputWebp: darkOut,
      quality: 88,
    );
    await _encodeWebp(
      encoder: encoder,
      inputPng: lightPng.path,
      outputWebp: lightOut,
      quality: 88,
    );
    await _encodePubDevCard(
      encoder: encoder,
      inputPng: darkPng.path,
      outputWebp: pubDevOut,
    );

    final darkSize = File(darkOut).lengthSync();
    final lightSize = File(lightOut).lengthSync();
    final cardSize = File(pubDevOut).lengthSync();
    stdout.writeln(
      'Wrote:\n'
      '  - ${p.relative(darkOut, from: workspaceRoot)} (${formatBytes(darkSize)})\n'
      '  - ${p.relative(lightOut, from: workspaceRoot)} (${formatBytes(lightSize)})\n'
      '  - ${p.relative(pubDevOut, from: workspaceRoot)} (${formatBytes(cardSize)})',
    );
  } finally {
    await server.close();
  }
}

Future<_WebpEncoder> _detectWebpEncoder() async {
  final cwebp = await which('cwebp');
  if (cwebp != null) {
    return _WebpEncoder(_WebpEncoderKind.cwebp, cwebp);
  }
  final ffmpeg = await which('ffmpeg');
  if (ffmpeg != null) {
    return _WebpEncoder(_WebpEncoderKind.ffmpeg, ffmpeg);
  }
  final pythonCandidates = Platform.isWindows
      ? const <String>['python3', 'python']
      : const <String>['python3'];
  for (final name in pythonCandidates) {
    final python = await which(name);
    if (python != null) {
      final probe = await Process.run(python, const <String>[
        '-c',
        'import PIL',
      ], runInShell: Platform.isWindows);
      if (probe.exitCode == 0) {
        return _WebpEncoder(_WebpEncoderKind.pythonPil, python);
      }
    }
  }
  throw const CliException(
    'No WebP encoder found. Install cwebp, ffmpeg (with libwebp), or python3-pillow.',
  );
}

Future<void> _encodeWebp({
  required _WebpEncoder encoder,
  required String inputPng,
  required String outputWebp,
  required int quality,
  int? resizeWidth,
  int? resizeHeight,
}) async {
  await Directory(p.dirname(outputWebp)).create(recursive: true);

  ProcessResult result;
  switch (encoder.kind) {
    case _WebpEncoderKind.cwebp:
      final args = <String>[
        '-q',
        '$quality',
        '-m',
        '6',
        if (resizeWidth != null && resizeHeight != null) ...<String>[
          '-resize',
          '$resizeWidth',
          '$resizeHeight',
        ],
        inputPng,
        '-o',
        outputWebp,
      ];
      result = await Process.run(
        encoder.executable,
        args,
        runInShell: Platform.isWindows,
      );
    case _WebpEncoderKind.ffmpeg:
      final args = <String>[
        '-y',
        '-loglevel',
        'error',
        '-i',
        inputPng,
        if (resizeWidth != null && resizeHeight != null) ...<String>[
          '-vf',
          'scale=$resizeWidth:$resizeHeight:flags=lanczos',
        ],
        '-c:v',
        'libwebp',
        '-quality',
        '$quality',
        '-compression_level',
        '6',
        '-frames:v',
        '1',
        outputWebp,
      ];
      result = await Process.run(
        encoder.executable,
        args,
        runInShell: Platform.isWindows,
      );
    case _WebpEncoderKind.pythonPil:
      final resizeSnippet = (resizeWidth != null && resizeHeight != null)
          ? 'img = img.resize(($resizeWidth, $resizeHeight), Image.Resampling.LANCZOS)\n'
          : '';
      final script =
          'import sys\n'
          'from PIL import Image\n'
          'img = Image.open(sys.argv[1])\n'
          '$resizeSnippet'
          'img.save(sys.argv[2], format="WEBP", quality=$quality, method=6)\n';
      result = await Process.run(encoder.executable, <String>[
        '-c',
        script,
        inputPng,
        outputWebp,
      ], runInShell: Platform.isWindows);
  }

  if (result.exitCode != 0) {
    stderr.write(result.stderr);
    throw CliException(
      'WebP encoding failed for $outputWebp (exit ${result.exitCode}).',
    );
  }
}

Future<void> _encodePubDevCard({
  required _WebpEncoder encoder,
  required String inputPng,
  required String outputWebp,
}) async {
  const qualityLadder = <int>[86, 80, 74, 68, 60, 52, 44, 36];
  for (final quality in qualityLadder) {
    await _encodeWebp(
      encoder: encoder,
      inputPng: inputPng,
      outputWebp: outputWebp,
      quality: quality,
      resizeWidth: _pubDevWidth,
      resizeHeight: _pubDevHeight,
    );
    final size = File(outputWebp).lengthSync();
    if (size <= _maxPubDevBytes) {
      return;
    }
  }
  final finalSize = File(outputWebp).lengthSync();
  throw CliException(
    '$outputWebp is ${formatBytes(finalSize)}, exceeding 150 KB pub.dev limit.',
  );
}
