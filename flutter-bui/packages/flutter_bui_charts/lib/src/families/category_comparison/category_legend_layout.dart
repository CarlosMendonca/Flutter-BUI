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

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/core.dart';

/// Resolves [config] so right-docked legends (`placement == BuiLegendPlacement.right`)
/// without an explicit [BuiLegendConfig.width] receive a responsive finite width
/// inside horizontal `Row` scaffolds ([BuiCartesianChartScaffold] / [BuiSceneView]).
BuiLegendConfig resolveRightLegendWidth(
  BuildContext context,
  BuiLegendConfig config,
  BoxConstraints constraints,
) {
  if (!config.isVisible || !config.isOnRight || config.width != null) {
    return config;
  }
  final scale = BuiChartTheme.of(context).metrics.scale;
  final safeScale = scale > 0.0 ? scale : 1.0;
  final unscaledMaxW = constraints.maxWidth.isFinite
      ? constraints.maxWidth / safeScale
      : 480.0;
  if (unscaledMaxW < 110.0) {
    return const BuiLegendConfig.hidden();
  }
  final calcCols = config.mode == BuiLegendMode.table
      ? config.calcs.toList().length
      : 0;
  final target = 116.0 + calcCols * 62.0;
  final resolvedWidth = math.max(52.0, math.min(target, unscaledMaxW * 0.30));
  return BuiLegendConfig(
    mode: config.mode,
    placement: config.placement,
    calcs: config.calcs,
    sortBy: config.sortBy,
    sortDesc: config.sortDesc,
    width: resolvedWidth,
    limit: config.limit,
    wrap: config.wrap,
  );
}
