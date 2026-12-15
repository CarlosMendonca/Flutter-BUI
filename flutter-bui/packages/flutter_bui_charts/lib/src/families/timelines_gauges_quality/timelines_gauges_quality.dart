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

/// Sub-barrel for Slice 3 (`timelines_gauges_quality`): StateTimeline,
/// BarGauge, StatusHistory, Stat, Gauge, Pareto, ControlChart, BlandAltman, Gantt.
library;

export 'bui_bar_gauge.dart';
export 'bui_gauge.dart';
export 'bui_gauge_options.dart'
    show
        BuiBarDisplay,
        BuiBarNamePlacement,
        BuiBarOrientation,
        BuiBarValueMode,
        BuiGaugeColor,
        BuiGaugeReduce,
        BuiGaugeSizing,
        BuiGaugeTextMode;
export 'bui_quality_charts.dart';
export 'bui_stat.dart';
export 'bui_timeline_engine.dart';
