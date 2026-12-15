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

/// Native 100% Dart/Flutter port of BUI Charts (`https://bui.preetham.top/charts`).
///
/// Provides all shared scale, palette, axis, grid, tooltip/crosshair, zoom/pan,
/// legend, scene, accessibility, and catalog primitives alongside per-family
/// chart widgets and registries.
library;

export 'src/core/core.dart';
export 'src/dashboards/dashboards.dart';
export 'src/families/category_comparison/category_comparison.dart';
export 'src/families/diagrams_polar_sets/diagrams_polar_sets.dart';
export 'src/families/profiling_traces_flows/profiling_traces_flows.dart';
export 'src/families/science_earth/science_earth.dart';
export 'src/families/timelines_gauges_quality/timelines_gauges_quality.dart';
export 'src/families/trend_finance/trend_finance.dart';
export 'src/families/xy_heatmap_distribution/xy_heatmap_distribution.dart';
export 'src/registry/bui_chart_registry.dart';
