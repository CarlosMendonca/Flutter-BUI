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

import 'package:flutter/foundation.dart';

import 'playground_config.dart';

/// Dart VM stub implementation of the Hugo <-> Flutter Web playground bridge.
///
/// Enables full unit and widget testing of playground apps under `flutter test`
/// without `dart:js_interop` or `package:web`.
class PlaygroundBridge {
  /// Creates a bridge instance, optionally overriding the parsed launch config.
  PlaygroundBridge({PlaygroundLaunchConfig? initialConfig})
    : initialConfig = initialConfig ?? readLaunchConfig();

  /// Reads launch configuration from [Uri.base] (safe fallback on Dart VM).
  static PlaygroundLaunchConfig readLaunchConfig() {
    return PlaygroundLaunchConfig.fromUri(Uri.base);
  }

  /// Initial configuration parsed from the host URL or constructor override.
  final PlaygroundLaunchConfig initialConfig;

  ValueChanged<bool>? _onThemeChanged;
  ValueChanged<String>? _onRouteChanged;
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

  /// Attaches theme and navigation callbacks. Subsequent calls while attached
  /// are ignored to prevent duplicate listeners.
  void attach({
    required ValueChanged<bool> onThemeChanged,
    required ValueChanged<String> onRouteChanged,
  }) {
    if (_disposed || _attached) return;
    _attached = true;
    _onThemeChanged = onThemeChanged;
    _onRouteChanged = onRouteChanged;
  }

  /// Notifies the host page that the first frame has painted.
  void notifyReady() {
    if (_disposed) return;
    _readyCount += 1;
  }

  /// Updates the browser URL fragment in standalone mode only.
  void updateHash(String route) {
    if (_disposed || initialConfig.embedded) return;
    _lastUpdatedHash = normalizePlaygroundRoute(route);
  }

  /// Simulates a `bui-theme` message from the host page (for widget tests).
  void simulateThemeChange(bool isDark) {
    if (!_attached || _disposed) return;
    _onThemeChanged?.call(isDark);
  }

  /// Simulates a `bui-navigate` message from the host page (for widget tests).
  void simulateNavigate(String route) {
    if (!_attached || _disposed) return;
    _onRouteChanged?.call(normalizePlaygroundRoute(route));
  }

  /// Detaches callbacks and marks this bridge disposed.
  void dispose() {
    _attached = false;
    _disposed = true;
    _onThemeChanged = null;
    _onRouteChanged = null;
  }
}
