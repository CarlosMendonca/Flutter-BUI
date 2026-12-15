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

import 'package:flutter/widgets.dart';

/// Normalizes a playground route string to always start with `/`.
String normalizePlaygroundRoute(String? raw) {
  if (raw == null) return '/';
  var trimmed = raw.trim();
  if (trimmed.startsWith('#')) {
    trimmed = trimmed.substring(1).trim();
  }
  if (trimmed.isEmpty) return '/';
  return trimmed.startsWith('/') ? trimmed : '/$trimmed';
}

/// Initial launch parameters parsed from `?embed=1&theme=dark|light#/<route>`.
@immutable
class PlaygroundLaunchConfig {
  /// Creates a playground launch configuration.
  const PlaygroundLaunchConfig({
    this.route = '/',
    this.isDark = true,
    this.embedded = false,
  });

  /// Parses `?embed=1&theme=dark|light#/<route>` from [uri].
  factory PlaygroundLaunchConfig.fromUri(Uri uri) {
    final themeParam = uri.queryParameters['theme']?.trim().toLowerCase();
    final embedParam = uri.queryParameters['embed']?.trim().toLowerCase();
    return PlaygroundLaunchConfig(
      route: normalizePlaygroundRoute(uri.fragment),
      isDark: themeParam != 'light',
      embedded: embedParam == '1' || embedParam == 'true',
    );
  }

  /// Normalized route path (always starting with `/`).
  final String route;

  /// Whether the initial theme should be dark (`true`) or light (`false`).
  final bool isDark;

  /// Whether the playground is embedded inside a docs iframe (`?embed=1`).
  final bool embedded;

  /// Returns a copy with selectively overridden fields.
  PlaygroundLaunchConfig copyWith({
    String? route,
    bool? isDark,
    bool? embedded,
  }) {
    return PlaygroundLaunchConfig(
      route: route != null ? normalizePlaygroundRoute(route) : this.route,
      isDark: isDark ?? this.isDark,
      embedded: embedded ?? this.embedded,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PlaygroundLaunchConfig &&
        other.route == route &&
        other.isDark == isDark &&
        other.embedded == embedded;
  }

  @override
  int get hashCode => Object.hash(route, isDark, embedded);

  @override
  String toString() =>
      'PlaygroundLaunchConfig(route: $route, isDark: $isDark, embedded: $embedded)';
}

/// Metadata and builder for a single playground route entry.
@immutable
class PlaygroundRouteSpec {
  /// Creates a route specification for [BuiPlaygroundApp].
  const PlaygroundRouteSpec({
    required this.route,
    required this.title,
    required this.builder,
    this.group = '',
    this.subtitle = '',
    this.keywords = const <String>[],
  });

  /// Canonical route path (for example `'/buttons/basic'`).
  final String route;

  /// Human-readable route title shown in the standalone catalog sidebar.
  final String title;

  /// Optional category/group label used for display and catalog search.
  final String group;

  /// Optional secondary description used for catalog search.
  final String subtitle;

  /// Optional extra search terms.
  final List<String> keywords;

  /// Builds the interactive preview widget for this route.
  final WidgetBuilder builder;

  /// Returns whether [lowerQuery] matches any searchable metadata field.
  bool matchesQuery(String lowerQuery) {
    if (lowerQuery.isEmpty) return true;
    if (route.toLowerCase().contains(lowerQuery) ||
        title.toLowerCase().contains(lowerQuery) ||
        group.toLowerCase().contains(lowerQuery) ||
        subtitle.toLowerCase().contains(lowerQuery)) {
      return true;
    }
    for (final keyword in keywords) {
      if (keyword.toLowerCase().contains(lowerQuery)) {
        return true;
      }
    }
    return false;
  }
}
