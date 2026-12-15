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

/// Exception representing a user-actionable CLI error.
class CliException implements Exception {
  const CliException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Metadata and path helpers for each package in the `flutter-bui` workspace.
class PackageInfo {
  const PackageInfo({
    required this.name,
    required this.title,
    required this.subtitle,
  });

  final String name;
  final String title;
  final String subtitle;

  String packageDir(String workspaceRoot) =>
      p.join(workspaceRoot, 'packages', name);
  String exampleDir(String workspaceRoot) =>
      p.join(workspaceRoot, 'packages', name, 'example');
  String docsDir(String workspaceRoot) =>
      p.join(workspaceRoot, 'packages', name, 'docs');
  String hugoConfigPath(String workspaceRoot) =>
      p.join(workspaceRoot, 'packages', name, 'docs', 'hugo.yaml');
  String playgroundDir(String workspaceRoot) =>
      p.join(workspaceRoot, 'packages', name, 'docs', 'playground');
  String staticPlaygroundDir(String workspaceRoot) =>
      p.join(workspaceRoot, 'packages', name, 'docs', 'static', 'playground');
  String darkScreenshotPath(String workspaceRoot) => p.join(
    workspaceRoot,
    'packages',
    name,
    'docs',
    'static',
    'images',
    'demo-dark.webp',
  );
  String lightScreenshotPath(String workspaceRoot) => p.join(
    workspaceRoot,
    'packages',
    name,
    'docs',
    'static',
    'images',
    'demo-light.webp',
  );
  String pubDevScreenshotPath(String workspaceRoot) =>
      p.join(workspaceRoot, 'packages', name, 'doc', 'screenshot.webp');
  String readmePath(String workspaceRoot) =>
      p.join(workspaceRoot, 'packages', name, 'README.md');
}

/// All packages managed by the `flutter-bui` workspace.
const List<PackageInfo> kPackages = <PackageInfo>[
  PackageInfo(
    name: 'flutter_bui',
    title: 'flutter_bui',
    subtitle: 'Core Blender 5.x UI Toolkit (18 Showcase Demos)',
  ),
  PackageInfo(
    name: 'flutter_bui_media',
    title: 'flutter_bui_media',
    subtitle: 'Video Playback & Native OS File Dialogs',
  ),
  PackageInfo(
    name: 'flutter_bui_charts',
    title: 'flutter_bui_charts',
    subtitle: '80 Studio Charts & Workspace Dashboards',
  ),
  PackageInfo(
    name: 'flutter_bui_panels',
    title: 'flutter_bui_panels',
    subtitle: 'Dockable Split Trees, Floating Panels & Spatial Camera',
  ),
];

/// Resolves the `flutter-bui/` workspace root from CWD or [Platform.script].
String resolveWorkspaceRoot() {
  final cwd = Directory.current.path;
  if (File(p.join(cwd, 'pubspec.yaml')).existsSync() &&
      Directory(p.join(cwd, 'packages', 'flutter_bui')).existsSync()) {
    return cwd;
  }
  final scriptDir = p.dirname(Platform.script.toFilePath());
  // Handle scripts in `tool/` or `tool/src/`.
  for (final rel in const <String>['..', '../..']) {
    final candidate = p.normalize(p.join(scriptDir, rel));
    if (File(p.join(candidate, 'pubspec.yaml')).existsSync() &&
        Directory(p.join(candidate, 'packages', 'flutter_bui')).existsSync()) {
      return candidate;
    }
  }
  throw const CliException(
    'Could not locate flutter-bui workspace root. Run from flutter-bui/.',
  );
}

/// Resolves `'all'` or a single package name to the matching [PackageInfo] list.
List<PackageInfo> resolveTargetPackages(String targetName) {
  if (targetName == 'all') {
    return kPackages;
  }
  final match = kPackages.where((PackageInfo pkg) => pkg.name == targetName);
  if (match.isEmpty) {
    throw CliException(
      'Unknown package "$targetName". Expected one of: all, '
      '${kPackages.map((PackageInfo pkg) => pkg.name).join(', ')}',
    );
  }
  return match.toList();
}

/// Normalizes a URL base path (`""`, `"/Flutter-BUI"`, never trailing `/`).
String normalizeBasePath(String raw) {
  var value = raw.trim();
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  if (value.isEmpty) return '';
  if (!value.startsWith('/')) {
    value = '/$value';
  }
  return value;
}

/// Strips trailing slashes from a URL or path.
String stripTrailingSlashes(String raw) {
  var value = raw.trim();
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  return value;
}

/// Parses and validates a TCP port number (`1..65535`).
int parsePort(String raw) {
  final parsed = int.tryParse(raw);
  if (parsed == null || parsed <= 0 || parsed > 65535) {
    throw CliException('Invalid port "$raw". Expected 1-65535.');
  }
  return parsed;
}

/// Formats a byte count cleanly for CLI output.
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024.0;
  return '${kb.toStringAsFixed(1)} KB';
}

/// Verifies that [port] on `127.0.0.1` is free before running long builds.
Future<void> ensurePortAvailable(int port) async {
  try {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    await socket.close();
  } on SocketException catch (e) {
    throw CliException(
      'Port $port is unavailable on 127.0.0.1 (${e.message}). '
      'Free port $port or pass --port <other>.',
    );
  }
}

/// Resolves an executable on `PATH` using `where` (Windows) or `which` (POSIX).
Future<String?> which(String binary) async {
  final result = await Process.run(
    Platform.isWindows ? 'where' : 'which',
    <String>[binary],
    runInShell: Platform.isWindows,
  );
  if (result.exitCode != 0) return null;
  final lines = (result.stdout as String)
      .split(RegExp(r'\r?\n'))
      .map((String l) => l.trim())
      .where((String l) => l.isNotEmpty);
  return lines.isEmpty ? null : lines.first;
}

/// Runs a subprocess and throws [CliException] on non-zero exit code.
Future<void> runCheckedProcess({
  required String executable,
  required List<String> arguments,
  required String workingDirectory,
  required String label,
  Map<String, String>? environment,
}) async {
  final result = await Process.run(
    executable,
    arguments,
    workingDirectory: workingDirectory,
    environment: environment,
    runInShell: Platform.isWindows,
  );
  if (result.exitCode != 0) {
    final out = (result.stdout as String?) ?? '';
    final err = (result.stderr as String?) ?? '';
    if (out.isNotEmpty) stderr.write(out);
    if (err.isNotEmpty) stderr.write(err);
    throw CliException('$label failed (exit ${result.exitCode}).');
  }
}

/// Recursively copies [source] into [destination].
Future<void> copyDirectory(Directory source, Directory destination) async {
  await destination.create(recursive: true);
  await for (final entity in source.list(
    recursive: false,
    followLinks: false,
  )) {
    final targetPath = p.join(destination.path, p.basename(entity.path));
    if (entity is Directory) {
      await copyDirectory(entity, Directory(targetPath));
    } else if (entity is File) {
      await entity.copy(targetPath);
    }
  }
}

/// Minimal local static HTTP server for Flutter web bundles and staged docs.
class StaticWebServer {
  StaticWebServer._(this._server, this._rootDir, this._rootRedirect);

  final HttpServer _server;
  final String _rootDir;
  final String? _rootRedirect;

  int get port => _server.port;

  static Future<StaticWebServer> start(
    String rootDir, {
    int port = 0,
    String? rootRedirect,
  }) async {
    final HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    } on SocketException catch (e) {
      throw CliException(
        'Failed to bind local HTTP server on 127.0.0.1:$port (${e.message}).',
      );
    }
    final wrapper = StaticWebServer._(
      server,
      p.canonicalize(rootDir),
      rootRedirect,
    );
    unawaited(wrapper._serve());
    return wrapper;
  }

  Future<void> _serve() async {
    await for (final request in _server) {
      try {
        var reqPath = Uri.decodeComponent(request.uri.path);
        if ((reqPath.isEmpty || reqPath == '/') && _rootRedirect != null) {
          request.response.statusCode = HttpStatus.found;
          request.response.headers.set(
            HttpHeaders.locationHeader,
            _rootRedirect,
          );
          await request.response.close();
          continue;
        }
        if (reqPath.isEmpty || reqPath == '/') {
          reqPath = '/index.html';
        } else if (reqPath.endsWith('/')) {
          reqPath = '${reqPath}index.html';
        }
        final rel = reqPath.startsWith('/') ? reqPath.substring(1) : reqPath;
        final resolved = p.canonicalize(p.join(_rootDir, rel));
        if (!p.isWithin(_rootDir, resolved) && resolved != _rootDir) {
          request.response.statusCode = HttpStatus.forbidden;
          await request.response.close();
          continue;
        }
        final file = File(resolved);
        if (!file.existsSync()) {
          final dirIndex = File(p.join(resolved, 'index.html'));
          if (Directory(resolved).existsSync() && dirIndex.existsSync()) {
            request.response.statusCode = HttpStatus.movedPermanently;
            request.response.headers.set(
              HttpHeaders.locationHeader,
              '${request.uri.path}/',
            );
            await request.response.close();
            continue;
          }
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
          continue;
        }
        request.response.headers.set('Cache-Control', 'no-cache');
        request.response.headers.contentType = _contentTypeFor(file.path);
        await request.response.addStream(file.openRead());
        await request.response.close();
      } catch (_) {
        try {
          request.response.statusCode = HttpStatus.internalServerError;
          await request.response.close();
        } catch (_) {
          // Ignore closed-socket errors during shutdown.
        }
      }
    }
  }

  static ContentType _contentTypeFor(String path) {
    switch (p.extension(path).toLowerCase()) {
      case '.html':
        return ContentType.html;
      case '.js':
      case '.mjs':
        return ContentType('application', 'javascript', charset: 'utf-8');
      case '.wasm':
        return ContentType('application', 'wasm');
      case '.css':
        return ContentType('text', 'css', charset: 'utf-8');
      case '.json':
      case '.map':
        return ContentType.json;
      case '.xml':
        return ContentType('application', 'xml', charset: 'utf-8');
      case '.txt':
        return ContentType.text;
      case '.png':
        return ContentType('image', 'png');
      case '.webp':
        return ContentType('image', 'webp');
      case '.svg':
        return ContentType('image', 'svg+xml');
      case '.ico':
        return ContentType('image', 'x-icon');
      case '.ttf':
        return ContentType('font', 'ttf');
      case '.otf':
        return ContentType('font', 'otf');
      case '.woff':
        return ContentType('font', 'woff');
      case '.woff2':
        return ContentType('font', 'woff2');
      default:
        return ContentType.binary;
    }
  }

  Future<void> close() => _server.close(force: true);
}
