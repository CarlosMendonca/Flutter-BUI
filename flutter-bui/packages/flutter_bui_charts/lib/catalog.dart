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

/// Optional catalog and showcase barrel for `flutter_bui_charts`.
///
/// Exports [BuiChartRegistry], chart catalog metadata models, and the 4
/// multi-panel workspace dashboards without pulling in individual chart
/// widget definitions directly.
library;

export 'src/core/bui_chart_catalog_models.dart';
export 'src/dashboards/dashboards.dart';
export 'src/registry/bui_chart_registry.dart';
