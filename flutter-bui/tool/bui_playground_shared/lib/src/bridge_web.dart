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

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'playground_config.dart';

/// Browser implementation of the Hugo <-> Flutter Web playground bridge.
///
/// Implements the `BRIDGE_CONTRACT.md` protocol:
/// - Parses `?embed=1&theme=dark|light#/<route>` from [Uri.base].
/// - Listens to same-origin `message` events (`event.origin == window.location.origin`
///   and `event.origin != 'null'`) for `bui-theme` and `bui-navigate`.
/// - Listens to `hashchange` for back/forward browser navigation.
/// - Guards `parent != window` and catches `postMessage` errors in [notifyReady].
/// - Mutates `window.location.hash` in [updateHash] ONLY when `!embedded`.
/// - Registers a `window` `blur` listener calling
///   `FocusManager.instance.primaryFocus?.unfocus()` to work around
///   `flutter/flutter#155265`.
class PlaygroundBridge {
  /// Creates a web bridge instance, optionally overriding the parsed launch config.
  PlaygroundBridge({PlaygroundLaunchConfig? initialConfig})
    : initialConfig = initialConfig ?? readLaunchConfig();

  /// Reads launch configuration from [Uri.base].
  static PlaygroundLaunchConfig readLaunchConfig() {
    return PlaygroundLaunchConfig.fromUri(Uri.base);
  }

  /// Initial configuration parsed from the browser URL or constructor override.
  final PlaygroundLaunchConfig initialConfig;

  ValueChanged<bool>? _onThemeChanged;
  ValueChanged<String>? _onRouteChanged;
  JSFunction? _messageListener;
  JSFunction? _hashChangeListener;
  JSFunction? _blurListener;
  bool _attached = false;
  bool _disposed = false;
  int _readyCount = 0;
  String? _lastUpdatedHash;

  /// Whether [attach] has been called and not yet disposed.
  bool get isAttached => _attached;

  /// Whether [dispose] has been called.
  bool get isDisposed => _disposed;

  /// Number of times [notifyReady] has been invoked.
  int get readyNotificationCount => _readyCount;

  /// Most recent hash written via [updateHash] when not embedded.
  String? get lastUpdatedHash => _lastUpdatedHash;

  /// Attaches same-origin message, hashchange, and blur listeners.
  ///
  /// Repeated calls while already attached are ignored to prevent listener leaks.
  void attach({
    required ValueChanged<bool> onThemeChanged,
    required ValueChanged<String> onRouteChanged,
  }) {
    if (_disposed || _attached) return;
    _attached = true;
    _onThemeChanged = onThemeChanged;
    _onRouteChanged = onRouteChanged;

    final origin = web.window.location.origin;

    _messageListener = ((web.Event event) {
      final msgEvent = event as web.MessageEvent;
      if (msgEvent.origin == 'null' || msgEvent.origin != origin) return;
      final data = msgEvent.data;
      if (data == null || !data.isA<JSObject>()) return;
      final obj = data as JSObject;
      final typeVal = obj.getProperty<JSAny?>('type'.toJS);
      if (typeVal == null || !typeVal.isA<JSString>()) return;
      final type = (typeVal as JSString).toDart;

      if (type == 'bui-theme') {
        final themeVal = obj.getProperty<JSAny?>('theme'.toJS);
        if (themeVal != null && themeVal.isA<JSString>()) {
          final themeName = (themeVal as JSString).toDart;
          _onThemeChanged?.call(themeName != 'light');
        }
      } else if (type == 'bui-navigate') {
        final routeVal = obj.getProperty<JSAny?>('route'.toJS);
        if (routeVal != null && routeVal.isA<JSString>()) {
          _onRouteChanged?.call(
            normalizePlaygroundRoute((routeVal as JSString).toDart),
          );
        }
      }
    }).toJS;
    web.window.addEventListener('message', _messageListener!);

    _hashChangeListener = ((web.Event _) {
      final route = normalizePlaygroundRoute(web.window.location.hash);
      _onRouteChanged?.call(route);
    }).toJS;
    web.window.addEventListener('hashchange', _hashChangeListener!);

    // Workaround for flutter/flutter#155265: clear Flutter focus when the
    // browser iframe loses focus so modifier keys / text inputs do not stick.
    _blurListener = ((web.Event _) {
      FocusManager.instance.primaryFocus?.unfocus();
    }).toJS;
    web.window.addEventListener('blur', _blurListener!);
  }

  /// Dispatches a local ready event and posts `{ type: 'bui-ready' }` to
  /// `window.parent` when running inside a same-origin iframe.
  void notifyReady() {
    if (_disposed) return;
    _readyCount += 1;
    try {
      web.window.dispatchEvent(web.Event('bui-playground-ready'));
    } catch (_) {
      // Ignore synthetic event errors in restricted contexts.
    }
    final parent = web.window.parent;
    final origin = web.window.location.origin;
    if (parent != null && parent != web.window && origin != 'null') {
      try {
        final payload = <String, Object?>{'type': 'bui-ready'}.jsify();
        parent.postMessage(payload, origin.toJS);
      } catch (_) {
        // Ignore cross-origin or detached parent errors.
      }
    }
  }

  /// Updates `window.location.hash` ONLY when running standalone (`!embedded`).
  void updateHash(String route) {
    if (_disposed || initialConfig.embedded) return;
    final normalized = normalizePlaygroundRoute(route);
    _lastUpdatedHash = normalized;
    if (web.window.location.hash != '#$normalized') {
      web.window.location.hash = normalized;
    }
  }

  /// Invokes the theme callback directly (primarily for testing).
  void simulateThemeChange(bool isDark) {
    if (!_attached || _disposed) return;
    _onThemeChanged?.call(isDark);
  }

  /// Invokes the navigation callback directly (primarily for testing).
  void simulateNavigate(String route) {
    if (!_attached || _disposed) return;
    _onRouteChanged?.call(normalizePlaygroundRoute(route));
  }

  /// Removes all browser event listeners and marks this bridge disposed.
  void dispose() {
    if (_messageListener != null) {
      web.window.removeEventListener('message', _messageListener!);
      _messageListener = null;
    }
    if (_hashChangeListener != null) {
      web.window.removeEventListener('hashchange', _hashChangeListener!);
      _hashChangeListener = null;
    }
    if (_blurListener != null) {
      web.window.removeEventListener('blur', _blurListener!);
      _blurListener = null;
    }
    _attached = false;
    _disposed = true;
    _onThemeChanged = null;
    _onRouteChanged = null;
  }
}
