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
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import 'workspace.dart';

const int kScreenshotViewportWidth = 1440;
const int kScreenshotViewportHeight = 900;
const int kScreenshotDeviceScaleFactor = 2;

/// Finds a Chrome or Chromium executable across Linux, macOS, and Windows.
Future<String> findChromeExecutable() async {
  final env = Platform.environment;
  final envChrome = env['CHROME_EXECUTABLE'];
  final programFiles = env['PROGRAMFILES'];
  final programFilesX86 = env['PROGRAMFILES(X86)'];
  final localAppData = env['LOCALAPPDATA'];

  final candidates = <String>[
    if (envChrome != null && envChrome.trim().isNotEmpty) envChrome.trim(),
    if (Platform.isLinux) ...const <String>[
      '/usr/bin/google-chrome',
      '/usr/bin/google-chrome-stable',
      '/usr/bin/chromium',
      '/usr/bin/chromium-browser',
    ],
    if (Platform.isMacOS) ...const <String>[
      '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
      '/Applications/Google Chrome Canary.app/Contents/MacOS/Google Chrome Canary',
      '/Applications/Chromium.app/Contents/MacOS/Chromium',
    ],
    if (Platform.isWindows) ...<String>[
      if (programFiles != null)
        p.join(programFiles, 'Google', 'Chrome', 'Application', 'chrome.exe'),
      if (programFilesX86 != null)
        p.join(
          programFilesX86,
          'Google',
          'Chrome',
          'Application',
          'chrome.exe',
        ),
      if (localAppData != null)
        p.join(localAppData, 'Google', 'Chrome', 'Application', 'chrome.exe'),
      if (localAppData != null)
        p.join(localAppData, 'Chromium', 'Application', 'chrome.exe'),
    ],
  ];

  for (final candidate in candidates) {
    if (File(candidate).existsSync()) {
      return candidate;
    }
  }

  final binaryNames = Platform.isWindows
      ? const <String>['chrome.exe', 'chrome', 'chromium.exe']
      : const <String>['google-chrome', 'chromium', 'chromium-browser'];
  for (final name in binaryNames) {
    final resolved = await which(name);
    if (resolved != null) return resolved;
  }

  throw const CliException(
    'Could not find Google Chrome or Chromium. Set CHROME_EXECUTABLE.',
  );
}

/// Determines whether `--no-sandbox` is required (e.g. Linux CI/root/container).
bool _needsNoSandbox() {
  if (!Platform.isLinux) return false;
  if (Platform.environment['CI'] == 'true' ||
      Platform.environment['GITHUB_ACTIONS'] == 'true') {
    return true;
  }
  if (File('/.dockerenv').existsSync()) return true;
  try {
    final uid = Process.runSync('id', const <String>['-u']);
    if (uid.exitCode == 0 && (uid.stdout as String).trim() == '0') {
      return true;
    }
  } catch (_) {
    // Ignore if `id` is unavailable.
  }
  return false;
}

/// Keeps the last 4 KB of stderr output for diagnostics on launch failure.
class _TailBuffer {
  _TailBuffer();

  static const int _maxBytes = 4096;
  final List<int> _bytes = <int>[];

  void add(List<int> chunk) {
    _bytes.addAll(chunk);
    if (_bytes.length > _maxBytes) {
      _bytes.removeRange(0, _bytes.length - _maxBytes);
    }
  }

  String asText() => utf8.decode(_bytes, allowMalformed: true).trim();
}

/// Reusable headless Chrome DevTools Protocol (CDP) session.
class HeadlessChromeSession {
  HeadlessChromeSession._({
    required this._process,
    required this._userDataDir,
    required this._socket,
    required this._stderrSub,
  }) {
    _socketSub = _socket.listen(
      _onMessage,
      onError: _onSocketError,
      onDone: _onSocketDone,
    );
  }

  final Process _process;
  final Directory _userDataDir;
  final WebSocket _socket;
  final StreamSubscription<List<int>> _stderrSub;
  late final StreamSubscription<dynamic> _socketSub;
  final Map<int, Completer<Map<String, Object?>>> _pending =
      <int, Completer<Map<String, Object?>>>{};
  final List<String> _consoleErrors = <String>[];
  int _nextId = 1;

  /// Launches Chrome with leak-safe cleanup on any startup failure.
  static Future<HeadlessChromeSession> launch(String chromePath) async {
    final userDataDir = await Directory.systemTemp.createTemp(
      'flutter_bui_chrome_',
    );
    Process? process;
    StreamSubscription<List<int>>? stderrSub;
    WebSocket? socket;
    final stderrTail = _TailBuffer();

    Future<void> cleanupPartial() async {
      await stderrSub?.cancel();
      try {
        await socket?.close();
      } catch (_) {}
      if (process != null) {
        process.kill();
        try {
          await process.exitCode.timeout(const Duration(seconds: 3));
        } catch (_) {
          process.kill(ProcessSignal.sigkill);
        }
      }
      try {
        await userDataDir.delete(recursive: true);
      } catch (_) {}
    }

    try {
      final chromeArgs = <String>[
        '--headless=new',
        '--remote-debugging-port=0',
        '--user-data-dir=${userDataDir.path}',
        '--no-first-run',
        '--no-default-browser-check',
        '--disable-background-networking',
        '--disable-default-apps',
        '--disable-extensions',
        '--disable-sync',
        '--mute-audio',
        '--password-store=basic',
        '--use-mock-keychain',
        if (_needsNoSandbox()) '--no-sandbox',
        '--disable-dev-shm-usage',
        '--disable-gpu',
        '--window-size=$kScreenshotViewportWidth,$kScreenshotViewportHeight',
        '--force-device-scale-factor=$kScreenshotDeviceScaleFactor',
        'about:blank',
      ];

      process = await Process.start(chromePath, chromeArgs);
      unawaited(process.stdout.drain<void>());
      stderrSub = process.stderr.listen(stderrTail.add);

      final debugPort = await _waitForDevToolsPort(
        userDataDir: userDataDir,
        process: process,
        stderrTail: stderrTail,
      );
      final wsUrl = await _waitForPageWebSocketUrl(
        debugPort: debugPort,
        stderrTail: stderrTail,
      );

      // Ownership transfers to HeadlessChromeSession and is closed in close().
      // ignore: close_sinks
      socket = await WebSocket.connect(wsUrl);
      final session = HeadlessChromeSession._(
        process: process,
        userDataDir: userDataDir,
        socket: socket,
        stderrSub: stderrSub,
      );

      try {
        await session.send('Page.enable');
        await session.send('Runtime.enable');
        await session
            .send('Emulation.setDeviceMetricsOverride', <String, Object?>{
              'width': kScreenshotViewportWidth,
              'height': kScreenshotViewportHeight,
              'deviceScaleFactor': kScreenshotDeviceScaleFactor,
              'mobile': false,
            });
      } catch (_) {
        await session.close();
        rethrow;
      }
      return session;
    } catch (_) {
      await cleanupPartial();
      rethrow;
    }
  }

  /// Waits for Chrome to write `DevToolsActivePort` (eliminating port TOCTOU).
  static Future<int> _waitForDevToolsPort({
    required Directory userDataDir,
    required Process process,
    required _TailBuffer stderrTail,
  }) async {
    final portFile = File(p.join(userDataDir.path, 'DevToolsActivePort'));
    int? exitedCode;
    unawaited(process.exitCode.then((int code) => exitedCode = code));

    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (DateTime.now().isBefore(deadline)) {
      if (exitedCode != null) {
        final diag = stderrTail.asText();
        throw CliException(
          'Headless Chrome exited prematurely with code $exitedCode.'
          '${diag.isNotEmpty ? '\nChrome stderr:\n$diag' : ''}',
        );
      }
      if (portFile.existsSync()) {
        final content = portFile.readAsStringSync().trim();
        if (content.isNotEmpty) {
          final firstLine = content.split(RegExp(r'\r?\n')).first.trim();
          final port = int.tryParse(firstLine);
          if (port != null && port > 0) {
            return port;
          }
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    final diag = stderrTail.asText();
    throw CliException(
      'Timed out waiting for headless Chrome DevToolsActivePort.'
      '${diag.isNotEmpty ? '\nChrome stderr:\n$diag' : ''}',
    );
  }

  static Future<String> _waitForPageWebSocketUrl({
    required int debugPort,
    required _TailBuffer stderrTail,
  }) async {
    final client = HttpClient();
    try {
      final deadline = DateTime.now().add(const Duration(seconds: 15));
      while (DateTime.now().isBefore(deadline)) {
        try {
          final req = await client.getUrl(
            Uri.parse('http://127.0.0.1:$debugPort/json/list'),
          );
          final resp = await req.close();
          if (resp.statusCode == 200) {
            final body = await resp.transform(utf8.decoder).join();
            final decoded = jsonDecode(body);
            if (decoded is List<dynamic>) {
              for (final item in decoded) {
                if (item is Map<String, dynamic> &&
                    item['type'] == 'page' &&
                    item['webSocketDebuggerUrl'] is String) {
                  return item['webSocketDebuggerUrl'] as String;
                }
              }
            }
          }
        } catch (_) {
          // Retry until Chrome debugging endpoint binds.
        }
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
      final diag = stderrTail.asText();
      throw CliException(
        'Timed out waiting for headless Chrome DevTools endpoint.'
        '${diag.isNotEmpty ? '\nChrome stderr:\n$diag' : ''}',
      );
    } finally {
      client.close(force: true);
    }
  }

  void _onMessage(dynamic raw) {
    if (raw is! String) return;
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return;

    final id = decoded['id'];
    if (id is int) {
      final completer = _pending.remove(id);
      if (completer == null) return;
      final error = decoded['error'];
      if (error != null) {
        completer.completeError(CliException('CDP error: $error'));
      } else {
        final result = decoded['result'];
        completer.complete(
          result is Map<String, dynamic>
              ? Map<String, Object?>.from(result)
              : const <String, Object?>{},
        );
      }
      return;
    }

    final method = decoded['method'];
    if (method == 'Runtime.exceptionThrown') {
      _consoleErrors.add('Exception: ${decoded['params']}');
    } else if (method == 'Runtime.consoleAPICalled') {
      final params = decoded['params'];
      if (params is Map<String, dynamic> && params['type'] == 'error') {
        _consoleErrors.add('Console error: ${params['args']}');
      }
    }
  }

  void _onSocketError(Object error) {
    for (final c in _pending.values) {
      if (!c.isCompleted) c.completeError(error);
    }
    _pending.clear();
  }

  void _onSocketDone() {
    for (final c in _pending.values) {
      if (!c.isCompleted) {
        c.completeError(
          const CliException('Chrome DevTools WebSocket closed unexpectedly.'),
        );
      }
    }
    _pending.clear();
  }

  Future<Map<String, Object?>> send(
    String method, [
    Map<String, Object?> params = const <String, Object?>{},
  ]) {
    final id = _nextId++;
    final completer = Completer<Map<String, Object?>>();
    _pending[id] = completer;
    _socket.add(
      jsonEncode(<String, Object?>{
        'id': id,
        'method': method,
        'params': params,
      }),
    );
    return completer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        _pending.remove(id);
        throw CliException('CDP call timed out: $method');
      },
    );
  }

  Future<Uint8List> captureFlutterUrl(
    String url, {
    required String label,
  }) async {
    _consoleErrors.clear();
    await send('Page.navigate', <String, Object?>{'url': url});

    final deadline = DateTime.now().add(const Duration(seconds: 30));
    var ready = false;
    while (DateTime.now().isBefore(deadline)) {
      final eval = await send('Runtime.evaluate', <String, Object?>{
        'expression': '''
(() => {
  function findRenderedCanvas(root) {
    if (!root) return false;
    const nodes = root.querySelectorAll('*');
    for (const el of nodes) {
      const tag = el.tagName ? el.tagName.toLowerCase() : '';
      if (tag === 'canvas' || tag === 'flt-scene-host') {
        const r = el.getBoundingClientRect();
        if (r.width >= 800 && r.height >= 500) return true;
      }
      if (el.shadowRoot && findRenderedCanvas(el.shadowRoot)) {
        return true;
      }
    }
    return false;
  }
  const view = document.querySelector('flutter-view, flt-glass-pane');
  if (!view) return false;
  return findRenderedCanvas(document);
})()
''',
        'returnByValue': true,
      });
      final resultObj = eval['result'];
      if (resultObj is Map<String, dynamic> && resultObj['value'] == true) {
        ready = true;
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }

    if (!ready) {
      throw CliException(
        'Flutter canvas did not appear for $label within 30s. '
        'Console errors: ${_consoleErrors.join(' | ')}',
      );
    }

    await send('Runtime.evaluate', <String, Object?>{
      'expression': '''
new Promise((resolve) => {
  requestAnimationFrame(() => {
    requestAnimationFrame(() => {
      setTimeout(resolve, 1800);
    });
  });
})
''',
      'awaitPromise': true,
      'returnByValue': true,
    });

    final shot = await send('Page.captureScreenshot', <String, Object?>{
      'format': 'png',
      'fromSurface': true,
    });
    final b64 = shot['data'];
    if (b64 is! String || b64.isEmpty) {
      throw CliException('Empty screenshot returned for $label.');
    }
    final bytes = base64Decode(b64);
    final dims = _readPngDimensions(bytes);
    if (dims == null) {
      throw CliException('Invalid PNG returned for $label.');
    }
    const expectedW = kScreenshotViewportWidth * kScreenshotDeviceScaleFactor;
    const expectedH = kScreenshotViewportHeight * kScreenshotDeviceScaleFactor;
    if (dims.$1 != expectedW || dims.$2 != expectedH) {
      stderr.writeln(
        'WARN: $label PNG dimensions ${dims.$1}x${dims.$2} '
        '(expected ${expectedW}x$expectedH)',
      );
    }
    if (_consoleErrors.isNotEmpty) {
      stderr.writeln('WARN ($label): ${_consoleErrors.join('; ')}');
    }
    return bytes;
  }

  static (int, int)? _readPngDimensions(Uint8List bytes) {
    if (bytes.length < 24) return null;
    if (bytes[0] != 0x89 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x4E ||
        bytes[3] != 0x47) {
      return null;
    }
    final data = ByteData.sublistView(bytes);
    return (data.getUint32(16), data.getUint32(20));
  }

  Future<void> close() async {
    await _socketSub.cancel();
    await _stderrSub.cancel();
    await _socket.close();
    _process.kill();
    try {
      await _process.exitCode.timeout(const Duration(seconds: 3));
    } catch (_) {
      _process.kill(ProcessSignal.sigkill);
    }
    try {
      await _userDataDir.delete(recursive: true);
    } catch (_) {
      // Best-effort cleanup.
    }
  }
}
