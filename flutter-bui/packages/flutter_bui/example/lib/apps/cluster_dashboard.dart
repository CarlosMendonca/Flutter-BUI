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
import 'package:flutter_bui/flutter_bui.dart';

enum _NodeHealthStatus { busy, idle, warn, down }

class _ClusterNode {
  _ClusterNode({
    required this.id,
    required this.region,
    required this.gpuSpec,
    required this.status,
    required this.baseCpuPct,
    required this.baseVramPct,
    required this.baseTempC,
    required this.queuedFrames,
  });

  final String id;
  final String region;
  final String gpuSpec;
  _NodeHealthStatus status;
  final double baseCpuPct;
  final double baseVramPct;
  final double baseTempC;
  int queuedFrames;
}

class _RenderFarmJob {
  _RenderFarmJob({
    required this.scene,
    required this.engine,
    required this.doneFrames,
    required this.totalFrames,
  });

  final String scene;
  final String engine;
  int doneFrames;
  final int totalFrames;

  double get progress =>
      totalFrames <= 0 ? 0.0 : (doneFrames / totalFrames).clamp(0.0, 1.0);
}

/// Render Farm Cluster Dashboard (`site_dashboard.rs` & `showcase.rs`) featuring
/// KPI [BuiBox] cards, multi-region green/amber/red [BuiMeter] gauges, region
/// [BuiDropdown] + status [BuiEnumRow] filters, and a live node health [BuiDataTable].
class ClusterDashboardApp extends StatefulWidget {
  const ClusterDashboardApp({super.key});

  @override
  State<ClusterDashboardApp> createState() => _ClusterDashboardAppState();
}

class _ClusterDashboardAppState extends State<ClusterDashboardApp> {
  static const List<String> _regions = <String>[
    'All Regions',
    'US-West Studio',
    'EU-Central Render',
    'APAC Burst',
  ];

  static const List<String> _timeRanges = <String>[
    'Last 24 hours',
    'Last 7 days',
    'Last 30 days',
  ];

  static const List<String> _statusFilters = <String>[
    'All',
    'Busy',
    'Idle',
    'Warn',
    'Down',
  ];

  int _regionIndex = 0;
  int _timeRangeIndex = 0;
  int _statusFilterIndex = 0;
  String _searchQuery = '';
  bool _autoWakeIdle = true;
  double _loadSurgeOffset = 0.0;
  Set<int> _selectedTableRows = <int>{0};
  int _jobCounter = 6;

  late final List<_ClusterNode> _nodes;
  late final List<_RenderFarmJob> _jobs;

  @override
  void initState() {
    super.initState();
    _nodes = <_ClusterNode>[
      _ClusterNode(
        id: 'node-usw-01',
        region: 'US-West Studio',
        gpuSpec: '2x RTX 4090 (48 GB)',
        status: _NodeHealthStatus.busy,
        baseCpuPct: 58.0,
        baseVramPct: 74.0,
        baseTempC: 71.0,
        queuedFrames: 18,
      ),
      _ClusterNode(
        id: 'node-usw-02',
        region: 'US-West Studio',
        gpuSpec: '2x RTX 4090 (48 GB)',
        status: _NodeHealthStatus.busy,
        baseCpuPct: 62.0,
        baseVramPct: 79.0,
        baseTempC: 76.0,
        queuedFrames: 24,
      ),
      _ClusterNode(
        id: 'node-usw-03',
        region: 'US-West Studio',
        gpuSpec: '4x RTX 6000 Ada',
        status: _NodeHealthStatus.warn,
        baseCpuPct: 84.0,
        baseVramPct: 91.0,
        baseTempC: 89.0,
        queuedFrames: 42,
      ),
      _ClusterNode(
        id: 'node-usw-04',
        region: 'US-West Studio',
        gpuSpec: '1x RTX 4080 (16 GB)',
        status: _NodeHealthStatus.idle,
        baseCpuPct: 12.0,
        baseVramPct: 18.0,
        baseTempC: 41.0,
        queuedFrames: 0,
      ),
      _ClusterNode(
        id: 'node-euc-01',
        region: 'EU-Central Render',
        gpuSpec: '4x L40S (192 GB)',
        status: _NodeHealthStatus.busy,
        baseCpuPct: 54.0,
        baseVramPct: 69.0,
        baseTempC: 68.0,
        queuedFrames: 31,
      ),
      _ClusterNode(
        id: 'node-euc-02',
        region: 'EU-Central Render',
        gpuSpec: '4x L40S (192 GB)',
        status: _NodeHealthStatus.warn,
        baseCpuPct: 78.0,
        baseVramPct: 87.0,
        baseTempC: 88.0,
        queuedFrames: 37,
      ),
      _ClusterNode(
        id: 'node-euc-03',
        region: 'EU-Central Render',
        gpuSpec: '2x RTX A6000',
        status: _NodeHealthStatus.idle,
        baseCpuPct: 9.0,
        baseVramPct: 14.0,
        baseTempC: 39.0,
        queuedFrames: 0,
      ),
      _ClusterNode(
        id: 'node-euc-04',
        region: 'EU-Central Render',
        gpuSpec: '2x RTX A6000',
        status: _NodeHealthStatus.down,
        baseCpuPct: 0.0,
        baseVramPct: 0.0,
        baseTempC: 28.0,
        queuedFrames: 0,
      ),
      _ClusterNode(
        id: 'node-apac-01',
        region: 'APAC Burst',
        gpuSpec: '8x A100 (320 GB)',
        status: _NodeHealthStatus.busy,
        baseCpuPct: 49.0,
        baseVramPct: 76.0,
        baseTempC: 74.0,
        queuedFrames: 29,
      ),
      _ClusterNode(
        id: 'node-apac-02',
        region: 'APAC Burst',
        gpuSpec: '4x RTX 4090 (96 GB)',
        status: _NodeHealthStatus.warn,
        baseCpuPct: 81.0,
        baseVramPct: 88.0,
        baseTempC: 91.0,
        queuedFrames: 33,
      ),
    ];

    _jobs = <_RenderFarmJob>[
      _RenderFarmJob(
        scene: 'robot_arm.blend',
        engine: 'Cycles',
        doneFrames: 148,
        totalFrames: 240,
      ),
      _RenderFarmJob(
        scene: 'forest_flyby.blend',
        engine: 'EEVEE',
        doneFrames: 88,
        totalFrames: 120,
      ),
      _RenderFarmJob(
        scene: 'ocean_sim.blend',
        engine: 'Cycles',
        doneFrames: 64,
        totalFrames: 180,
      ),
      _RenderFarmJob(
        scene: 'product_shot.blend',
        engine: 'Cycles',
        doneFrames: 60,
        totalFrames: 60,
      ),
      _RenderFarmJob(
        scene: 'title_card.blend',
        engine: 'EEVEE',
        doneFrames: 12,
        totalFrames: 90,
      ),
    ];
  }

  double _effectiveCpu(_ClusterNode n) => n.status == _NodeHealthStatus.down
      ? 0.0
      : (n.baseCpuPct + _loadSurgeOffset).clamp(2.0, 100.0);

  double _effectiveVram(_ClusterNode n) => n.status == _NodeHealthStatus.down
      ? 0.0
      : (n.baseVramPct + _loadSurgeOffset * 0.85).clamp(4.0, 100.0);

  double _effectiveTemp(_ClusterNode n) => n.status == _NodeHealthStatus.down
      ? 26.0
      : (n.baseTempC + _loadSurgeOffset * 0.55).clamp(30.0, 99.0);

  List<_ClusterNode> _filteredNodes() {
    final regionFilter = _regionIndex == 0 ? null : _regions[_regionIndex];
    return <_ClusterNode>[
      for (final node in _nodes)
        if ((regionFilter == null || node.region == regionFilter) &&
            _matchesStatus(node.status))
          node,
    ];
  }

  bool _matchesStatus(_NodeHealthStatus status) {
    switch (_statusFilterIndex) {
      case 1:
        return status == _NodeHealthStatus.busy;
      case 2:
        return status == _NodeHealthStatus.idle;
      case 3:
        return status == _NodeHealthStatus.warn;
      case 4:
        return status == _NodeHealthStatus.down;
      default:
        return true;
    }
  }

  static String _statusLabel(_NodeHealthStatus status) {
    switch (status) {
      case _NodeHealthStatus.busy:
        return 'Busy';
      case _NodeHealthStatus.idle:
        return 'Idle';
      case _NodeHealthStatus.warn:
        return 'Thermal Warn';
      case _NodeHealthStatus.down:
        return 'Offline';
    }
  }

  static Color _statusColor(_NodeHealthStatus status) {
    switch (status) {
      case _NodeHealthStatus.busy:
        return const Color(0xFF4772B3);
      case _NodeHealthStatus.idle:
        return const Color(0xFF2E8B57);
      case _NodeHealthStatus.warn:
        return const Color(0xFFD69E2E);
      case _NodeHealthStatus.down:
        return const Color(0xFFD83B01);
    }
  }

  void _submitNewJob() {
    setState(() {
      final shotNum = _jobCounter++;
      _jobs.insert(
        0,
        _RenderFarmJob(
          scene: 'shot_0${shotNum}_lighting.blend',
          engine: shotNum.isEven ? 'Cycles' : 'EEVEE',
          doneFrames: 8,
          totalFrames: 120,
        ),
      );
      for (final n in _nodes) {
        if (_autoWakeIdle && n.status == _NodeHealthStatus.idle) {
          n.status = _NodeHealthStatus.busy;
          n.queuedFrames += 15;
        } else if (n.status == _NodeHealthStatus.busy) {
          n.queuedFrames += 8;
        }
      }
    });
  }

  void _wakeOrCycleSelectedNode(List<_ClusterNode> visible) {
    if (_selectedTableRows.isEmpty) return;
    final idx = _selectedTableRows.first;
    if (idx < 0 || idx >= visible.length) return;
    setState(() {
      final target = visible[idx];
      if (target.status == _NodeHealthStatus.down ||
          target.status == _NodeHealthStatus.idle) {
        target.status = _NodeHealthStatus.busy;
        target.queuedFrames = math.max(target.queuedFrames, 12);
      } else {
        target.status = _NodeHealthStatus.idle;
        target.queuedFrames = 0;
      }
    });
  }

  Widget _buildToolbar(BuiThemeData theme, BuiMetrics metrics) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.panelBodyInset,
        vertical: metrics.spaceY * 1.5,
      ),
      decoration: BoxDecoration(
        color: theme.headerBg,
        border: Border(
          bottom: BorderSide(color: theme.panelOutline, width: 1.0),
        ),
      ),
      child: BuiRow(
        spacing: metrics.columnSpace,
        children: <Widget>[
          const BuiWeighted(
            weight: 0,
            child: BuiLabel(
              text: 'Render Farm Cluster',
              icon: BuiIcons.shadingRendered,
              bold: true,
            ),
          ),
          BuiWeighted(
            weight: 0,
            child: SizedBox(
              width: 158.0 * metrics.scale,
              child: BuiDropdown(
                items: _regions,
                value: _regionIndex,
                onChanged: (int v) => setState(() {
                  _regionIndex = v;
                  _selectedTableRows = <int>{};
                }),
                tooltip: 'Filter cluster telemetry by datacenter region',
              ),
            ),
          ),
          BuiWeighted(
            weight: 0,
            child: SizedBox(
              width: 132.0 * metrics.scale,
              child: BuiDropdown(
                items: _timeRanges,
                value: _timeRangeIndex,
                onChanged: (int v) => setState(() => _timeRangeIndex = v),
                tooltip: 'Select KPI aggregation window',
              ),
            ),
          ),
          BuiWeighted(
            weight: 1,
            child: BuiEnumRow(
              items: _statusFilters,
              value: _statusFilterIndex,
              onChanged: (int v) => setState(() {
                _statusFilterIndex = v;
                _selectedTableRows = <int>{};
              }),
              tooltip: 'Filter nodes by worker state',
            ),
          ),
          BuiWeighted(
            weight: 0,
            child: BuiCheckbox(
              label: 'Auto-Wake Idle',
              value: _autoWakeIdle,
              onChanged: (bool v) => setState(() => _autoWakeIdle = v),
            ),
          ),
          BuiWeighted(
            weight: 0,
            child: BuiButton(
              text: '+ Submit Job',
              icon: BuiIcons.add,
              activeDefault: true,
              onPressed: _submitNewJob,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String primaryValue,
    required String subtitle,
    required Object icon,
    required BuiThemeData theme,
    required BuiMetrics metrics,
  }) {
    return BuiBox(
      padding: EdgeInsets.symmetric(
        horizontal: metrics.panelBodyInset,
        vertical: metrics.spaceY * 1.6,
      ),
      children: <Widget>[
        BuiRow(
          children: <Widget>[
            BuiWeighted(weight: 1, child: BuiLabel(text: title, dim: true)),
            BuiWeighted(
              weight: 0,
              child: BuiIcon(
                resolveBuiIcon(icon)!,
                size: metrics.iconSize,
                color: theme.text.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
        Text(
          primaryValue,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BuiTypography.style(
            metrics: metrics,
            color: theme.textHi,
            bold: true,
            fontSizeOverride: 16.0 * metrics.scale,
          ),
        ),
        BuiLabel(text: subtitle, dim: true),
      ],
    );
  }

  Widget _buildMetersPanel(List<_ClusterNode> scopeNodes, BuiMetrics metrics) {
    final activeNodes = <_ClusterNode>[
      for (final n in scopeNodes)
        if (n.status != _NodeHealthStatus.down) n,
    ];

    double avgCpu = 52.0;
    double avgVram = 74.0;
    double peakTemp = 89.0;
    int totalQueue = 0;

    if (activeNodes.isNotEmpty) {
      var sumCpu = 0.0;
      var sumVram = 0.0;
      var maxTemp = 0.0;
      for (final n in activeNodes) {
        sumCpu += _effectiveCpu(n);
        sumVram += _effectiveVram(n);
        maxTemp = math.max(maxTemp, _effectiveTemp(n));
        totalQueue += n.queuedFrames;
      }
      avgCpu = sumCpu / activeNodes.length;
      avgVram = sumVram / activeNodes.length;
      peakTemp = maxTemp;
    }

    final queuePct = ((totalQueue / 240.0) * 100.0 + _loadSurgeOffset * 0.7)
        .clamp(4.0, 100.0);

    String regionBadge(double v) =>
        v <= 65.0 ? 'Optimal' : (v <= 85.0 ? 'Warning' : 'Critical');

    return BuiPanel(
      title:
          'Cluster Telemetry Meters (Green Optimal · Amber Warning · Red Critical)',
      icon: BuiIcons.graph,
      headerWidgets: <Widget>[
        SizedBox(
          width: 185.0 * metrics.scale,
          child: BuiNumberSlider(
            label: 'Surge',
            value: _loadSurgeOffset,
            min: -35.0,
            max: 35.0,
            step: 100.0,
            precision: 0,
            suffix: '%',
            defaultValue: 0.0,
            onChanged: (double v) => setState(() => _loadSurgeOffset = v),
            tooltip: 'Scrub simulated cluster surge across meter thresholds',
          ),
        ),
      ],
      children: <Widget>[
        BuiRow(
          spacing: metrics.columnSpace * 1.2,
          children: <Widget>[
            BuiColumn(
              children: <Widget>[
                BuiLabel(text: 'CPU Load (${regionBadge(avgCpu)})', bold: true),
                BuiMeter(
                  value: avgCpu,
                  min: 0.0,
                  max: 100.0,
                  low: 65.0,
                  high: 85.0,
                  optimum: 25.0,
                  text: '${avgCpu.toStringAsFixed(1)}% CPU',
                ),
              ],
            ),
            BuiColumn(
              children: <Widget>[
                BuiLabel(
                  text: 'VRAM Pool (${regionBadge(avgVram)})',
                  bold: true,
                ),
                BuiMeter(
                  value: avgVram,
                  min: 0.0,
                  max: 100.0,
                  low: 65.0,
                  high: 85.0,
                  optimum: 25.0,
                  text: '${avgVram.toStringAsFixed(1)}% VRAM',
                ),
              ],
            ),
            BuiColumn(
              children: <Widget>[
                BuiLabel(
                  text: 'Peak GPU Thermal (${regionBadge(peakTemp)})',
                  bold: true,
                ),
                BuiMeter(
                  value: peakTemp,
                  min: 0.0,
                  max: 100.0,
                  low: 65.0,
                  high: 85.0,
                  optimum: 25.0,
                  text: '${peakTemp.toStringAsFixed(0)} °C Peak',
                ),
              ],
            ),
            BuiColumn(
              children: <Widget>[
                BuiLabel(
                  text: 'Queue Saturation (${regionBadge(queuePct)})',
                  bold: true,
                ),
                BuiMeter(
                  value: queuePct,
                  min: 0.0,
                  max: 100.0,
                  low: 65.0,
                  high: 85.0,
                  optimum: 25.0,
                  text: '$totalQueue frames (${queuePct.toStringAsFixed(0)}%)',
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNodeTable(
    List<_ClusterNode> visible,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final columns = <BuiTableColumn>[
      BuiTableColumn(
        id: 'node',
        title: 'Node ID',
        width: 118.0,
        pinned: true,
        cellText: (int r) => visible[r].id,
      ),
      BuiTableColumn(
        id: 'region',
        title: 'Region',
        width: 136.0,
        cellText: (int r) => visible[r].region,
      ),
      BuiTableColumn(
        id: 'status',
        title: 'Status',
        width: 112.0,
        cellText: (int r) => _statusLabel(visible[r].status),
        cellBuilder: (BuildContext ctx, int r) {
          final st = visible[r].status;
          final badgeColor = _statusColor(st);
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.0 * metrics.scale),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 7.0 * metrics.scale,
                  height: 7.0 * metrics.scale,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 5.0 * metrics.scale),
                Flexible(
                  child: Text(
                    _statusLabel(st),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: theme.textHi,
                      bold:
                          st == _NodeHealthStatus.warn ||
                          st == _NodeHealthStatus.down,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      BuiTableColumn(
        id: 'gpu',
        title: 'GPU Spec',
        width: 154.0,
        cellText: (int r) => visible[r].gpuSpec,
      ),
      BuiTableColumn(
        id: 'cpu',
        title: 'CPU %',
        width: 78.0,
        numeric: true,
        cellText: (int r) => '${_effectiveCpu(visible[r]).toStringAsFixed(1)}%',
        numericSortExtractor: (int r) => _effectiveCpu(visible[r]),
      ),
      BuiTableColumn(
        id: 'vram',
        title: 'VRAM %',
        width: 82.0,
        numeric: true,
        cellText: (int r) =>
            '${_effectiveVram(visible[r]).toStringAsFixed(1)}%',
        numericSortExtractor: (int r) => _effectiveVram(visible[r]),
      ),
      BuiTableColumn(
        id: 'temp',
        title: 'Temp °C',
        width: 82.0,
        numeric: true,
        cellText: (int r) =>
            '${_effectiveTemp(visible[r]).toStringAsFixed(0)} °C',
        numericSortExtractor: (int r) => _effectiveTemp(visible[r]),
      ),
      BuiTableColumn(
        id: 'queue',
        title: 'Queue',
        width: 74.0,
        numeric: true,
        cellText: (int r) => '${visible[r].queuedFrames}',
        numericSortExtractor: (int r) => visible[r].queuedFrames.toDouble(),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(bottom: metrics.spaceY * 1.5),
          child: BuiRow(
            children: <Widget>[
              const BuiWeighted(
                weight: 0,
                child: BuiLabel(
                  text: 'Node Health Table',
                  icon: BuiIcons.spreadsheet,
                  bold: true,
                ),
              ),
              BuiWeighted(
                weight: 1,
                child: BuiSearchField(
                  value: _searchQuery,
                  placeholder: 'Filter nodes by hostname, GPU, or status…',
                  onChanged: (String q) => setState(() => _searchQuery = q),
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiButton(
                  text: 'Toggle Node State',
                  icon: BuiIcons.fileRefresh,
                  enabled: _selectedTableRows.isNotEmpty && visible.isNotEmpty,
                  onPressed: () => _wakeOrCycleSelectedNode(visible),
                  tooltip: 'Wake idle/offline node or drain busy worker',
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: BuiBox(
            padding: EdgeInsets.zero,
            children: <Widget>[
              Expanded(
                child: BuiDataTable(
                  rowCount: visible.length,
                  columns: columns,
                  filterQuery: _searchQuery,
                  selectedRows: _selectedTableRows,
                  onSelectionChanged: (Set<int> next) =>
                      setState(() => _selectedTableRows = next),
                  semanticLabel: 'Render Farm Node Health Data Table',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveJobsPanel(BuiMetrics metrics) {
    return BuiPanel(
      title: 'Active Render Queue (${_jobs.length})',
      icon: BuiIcons.renderStill,
      children: <Widget>[
        for (final job in _jobs.take(6)) ...<Widget>[
          BuiRow(
            children: <Widget>[
              BuiWeighted(
                weight: 1,
                child: BuiLabel(text: job.scene, bold: true),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiLabel(
                  text: '${job.engine} · ${job.doneFrames}/${job.totalFrames}',
                  dim: true,
                ),
              ),
            ],
          ),
          BuiProgressBar(
            value: job.progress,
            text: '${(job.progress * 100.0).round()}%',
          ),
          SizedBox(height: metrics.spaceY * 0.5),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final visibleNodes = _filteredNodes();

    final onlineCount = _nodes
        .where((_ClusterNode n) => n.status != _NodeHealthStatus.down)
        .length;
    final doneFramesTotal = _jobs.fold<int>(
      0,
      (int sum, _RenderFarmJob j) => sum + j.doneFrames,
    );
    final totalFramesTarget = _jobs.fold<int>(
      0,
      (int sum, _RenderFarmJob j) => sum + j.totalFrames,
    );
    final timeScaleMultiplier = _timeRangeIndex == 0
        ? 1
        : (_timeRangeIndex == 1 ? 6 : 24);

    return ColoredBox(
      color: theme.regionBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildToolbar(theme, metrics),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(metrics.panelBodyInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  BuiRow(
                    spacing: metrics.columnSpace,
                    children: <Widget>[
                      _buildKpiCard(
                        title: 'Active Jobs',
                        primaryValue: '${_jobs.length} scenes',
                        subtitle:
                            '$doneFramesTotal / $totalFramesTarget frames',
                        icon: BuiIcons.renderAnimation,
                        theme: theme,
                        metrics: metrics,
                      ),
                      _buildKpiCard(
                        title: 'Frames Rendered',
                        primaryValue: '${1284 * timeScaleMultiplier}',
                        subtitle: '${_timeRanges[_timeRangeIndex]} (+14.2%)',
                        icon: BuiIcons.fileMovie,
                        theme: theme,
                        metrics: metrics,
                      ),
                      _buildKpiCard(
                        title: 'Avg Frame Time',
                        primaryValue: '18.4 s',
                        subtitle: '-2.3 s vs baseline Cycles',
                        icon: BuiIcons.time,
                        theme: theme,
                        metrics: metrics,
                      ),
                      _buildKpiCard(
                        title: 'Healthy Workers',
                        primaryValue: '$onlineCount / ${_nodes.length}',
                        subtitle: '${visibleNodes.length} matching filter',
                        icon: BuiIcons.checkmark,
                        theme: theme,
                        metrics: metrics,
                      ),
                    ],
                  ),
                  SizedBox(height: metrics.spaceY * 2.0),
                  _buildMetersPanel(
                    visibleNodes.isEmpty ? _nodes : visibleNodes,
                    metrics,
                  ),
                  SizedBox(height: metrics.spaceY * 2.0),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(
                          flex: 7,
                          child: _buildNodeTable(visibleNodes, theme, metrics),
                        ),
                        SizedBox(width: metrics.columnSpace * 1.2),
                        SizedBox(
                          width: 276.0 * metrics.scale,
                          child: BuiScrollView(
                            child: _buildActiveJobsPanel(metrics),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
