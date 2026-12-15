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

/// Top-level route category handled by `flutter_bui_charts_playground`.
enum PlaygroundRouteKind { chart, dashboard, primitive }

/// Parsed route target from `#/chart/<slug>?variant=<idx>`,
/// `#/dashboard/<slug>`, or `#/primitive/<slug>?variant=<idx>`.
@immutable
class PlaygroundRoute {
  const PlaygroundRoute({
    required this.kind,
    required this.slug,
    this.variant = 0,
    this.seed = 0,
  });

  final PlaygroundRouteKind kind;
  final String slug;
  final int variant;
  final int seed;

  /// Parses a normalized route string into a strongly-typed [PlaygroundRoute].
  factory PlaygroundRoute.parse(String rawRoute) {
    var normalized = rawRoute.trim();
    if (normalized.startsWith('#')) {
      normalized = normalized.substring(1);
    }
    if (!normalized.startsWith('/')) {
      normalized = '/$normalized';
    }

    final uri = Uri.tryParse(normalized) ?? Uri(path: '/chart/xy-chart');
    final segments = <String>[
      for (final s in uri.pathSegments)
        if (s.trim().isNotEmpty) s.trim().toLowerCase(),
    ];
    final variant = int.tryParse(uri.queryParameters['variant'] ?? '') ?? 0;
    final seed = int.tryParse(uri.queryParameters['seed'] ?? '') ?? 0;

    if (segments.length >= 2) {
      final section = segments[0];
      final slug = segments[1];
      switch (section) {
        case 'chart':
        case 'charts':
          return PlaygroundRoute(
            kind: PlaygroundRouteKind.chart,
            slug: slug,
            variant: variant < 0 ? 0 : variant,
            seed: seed,
          );
        case 'dashboard':
        case 'dashboards':
          return PlaygroundRoute(
            kind: PlaygroundRouteKind.dashboard,
            slug: slug,
            variant: variant < 0 ? 0 : variant,
            seed: seed,
          );
        case 'primitive':
        case 'primitives':
          return PlaygroundRoute(
            kind: PlaygroundRouteKind.primitive,
            slug: slug,
            variant: variant < 0 ? 0 : variant,
            seed: seed,
          );
      }
    }

    return PlaygroundRoute(
      kind: PlaygroundRouteKind.chart,
      slug: 'xy-chart',
      variant: variant < 0 ? 0 : variant,
      seed: seed,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaygroundRoute &&
          other.kind == kind &&
          other.slug == slug &&
          other.variant == variant &&
          other.seed == seed);

  @override
  int get hashCode => Object.hash(kind, slug, variant, seed);
}
