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
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

/// Multi-Panel Workspace Dashboards View (`/dashboards`), switching across all
/// 4 workspaces registered in [BuiChartRegistry.dashboards]:
/// 1. `Checkout service`
/// 2. `Trading desk`
/// 3. `Factory floor`
/// 4. `Operations (nested)`
class DashboardsWorkspaceView extends StatelessWidget {
  const DashboardsWorkspaceView({
    super.key,
    required this.dashboards,
    required this.selectedDashboardId,
    required this.onSelectDashboard,
    required this.seed,
  });

  final List<BuiDashboardSpec> dashboards;
  final String selectedDashboardId;
  final ValueChanged<String> onSelectDashboard;
  final int seed;

  @override
  Widget build(BuildContext context) {
    if (dashboards.isEmpty) {
      return const BuiChartEmptyState(
        message: 'No workspace dashboards registered',
      );
    }

    final chartTheme = BuiChartTheme.of(context);
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;

    BuiDashboardSpec active = dashboards.first;
    for (final d in dashboards) {
      if (d.id == selectedDashboardId) {
        active = d;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 10.0 * scale,
            vertical: 5.0 * scale,
          ),
          decoration: BoxDecoration(
            color: chartTheme.buiTheme.tabsBg,
            border: Border(
              bottom: BorderSide(
                color: chartTheme.frame.border,
                width: metrics.px,
              ),
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (var i = 0; i < dashboards.length; i++) ...<Widget>[
                  if (i > 0) SizedBox(width: 6.0 * scale),
                  _DashboardSelectorPill(
                    spec: dashboards[i],
                    selected: dashboards[i].id == active.id,
                    chartTheme: chartTheme,
                    onTap: () => onSelectDashboard(dashboards[i].id),
                  ),
                ],
              ],
            ),
          ),
        ),
        Expanded(
          child: KeyedSubtree(
            key: ValueKey<String>('dashboard:${active.id}'),
            child: active.builder(context, seed: seed),
          ),
        ),
      ],
    );
  }
}

class _DashboardSelectorPill extends StatelessWidget {
  const _DashboardSelectorPill({
    required this.spec,
    required this.selected,
    required this.chartTheme,
    required this.onTap,
  });

  final BuiDashboardSpec spec;
  final bool selected;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    final accent = chartTheme.colors.series(0);
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: 'Workspace ${spec.title}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 10.0 * scale,
              vertical: 4.5 * scale,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.20)
                  : chartTheme.buiTheme.box.inner,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: selected ? accent : chartTheme.frame.border,
                width: chartTheme.metrics.px,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                BuiIcon(
                  BuiIcons.workspace,
                  size: chartTheme.metrics.iconSize * 0.9,
                  color: selected ? accent : chartTheme.frame.mutedForeground,
                ),
                SizedBox(width: 5.0 * scale),
                Text(
                  spec.title,
                  style: BuiTypography.style(
                    metrics: chartTheme.metrics,
                    color: selected
                        ? chartTheme.buiTheme.textHi
                        : chartTheme.frame.foreground,
                    bold: selected,
                    fontSizeOverride: 11.5 * scale,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
