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

import '../../core/core.dart';

/// Ensures right-docked legends always carry a finite default column width
/// (`140px`, matching upstream `legend.rs`) when [BuiLegendConfig.width] is
/// omitted, preventing unbounded-width `Row` layout assertions in `BuiChartLegend`.
BuiLegendConfig? normalizeRightLegend(BuiLegendConfig? config) {
  if (config == null) return null;
  if (!config.isOnRight || config.width != null) return config;
  return BuiLegendConfig(
    mode: config.mode,
    placement: config.placement,
    calcs: config.calcs,
    sortBy: config.sortBy,
    sortDesc: config.sortDesc,
    width: 140.0,
    limit: config.limit,
    wrap: config.wrap,
  );
}
