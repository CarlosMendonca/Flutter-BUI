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

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

enum _JobStatus { done, rendering, queued, paused }

class _RenderJob {
  _RenderJob({
    required this.name,
    required this.status,
    required this.progress,
    required this.frameStart,
    required this.frameEnd,
    required this.samples,
    this.engineIndex = 0,
  });

  final String name;
  final _JobStatus status;
  final double progress;
  final int frameStart;
  final int frameEnd;
  final int samples;
  final int engineIndex;

  int get totalFrames => math.max(1, frameEnd - frameStart + 1);

  int get completedFrames => status == _JobStatus.done
      ? totalFrames
      : (totalFrames * progress).floor();

  String get trailingBadge {
    switch (status) {
      case _JobStatus.done:
        return 'Done';
      case _JobStatus.rendering:
        return '${(progress * 100).round()}%';
      case _JobStatus.queued:
        return 'Queued';
      case _JobStatus.paused:
        return 'Paused ${(progress * 100).round()}%';
    }
  }

  String get iconName {
    switch (status) {
      case _JobStatus.done:
        return 'CHECKMARK';
      case _JobStatus.rendering:
        return 'RENDER_ANIMATION';
      case _JobStatus.queued:
        return 'TIME';
      case _JobStatus.paused:
        return 'PAUSE';
    }
  }

  _RenderJob copyWith({
    String? name,
    _JobStatus? status,
    double? progress,
    int? frameStart,
    int? frameEnd,
    int? samples,
    int? engineIndex,
  }) {
    return _RenderJob(
      name: name ?? this.name,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      frameStart: frameStart ?? this.frameStart,
      frameEnd: frameEnd ?? this.frameEnd,
      samples: samples ?? this.samples,
      engineIndex: engineIndex ?? this.engineIndex,
    );
  }
}

/// Studio Render Farm Queue manager (`examples/site/ttk_queue.py`).
class RenderFarmQueueApp extends StatefulWidget {
  const RenderFarmQueueApp({super.key});

  @override
  State<RenderFarmQueueApp> createState() => _RenderFarmQueueAppState();
}

class _RenderFarmQueueAppState extends State<RenderFarmQueueApp> {
  static const List<String> _farms = <String>[
    'Studio (8 nodes)',
    'Local GPU',
    'Cloud Burst (32 nodes)',
  ];

  static const List<String> _engines = <String>[
    'Cycles (OptiX)',
    'EEVEE Next',
    'Workbench',
  ];

  late List<_RenderJob> _jobs;
  int _selectedIndex = 1;
  int _farmIndex = 0;
  int _priority = 50;
  bool _notifyWhenDone = true;
  bool _denoiseOutput = true;
  bool _shutdownWhenIdle = false;
  bool _queueRunning = false;
  int _addedCounter = 1;

  Timer? _tickTimer;
  late List<String> _logLines;

  @override
  void initState() {
    super.initState();
    _jobs = _buildInitialJobs();
    _logLines = <String>[
      '[14:20:02] Connected to Studio (8 nodes) · OptiX 8.1',
      '[14:24:18] Completed robot_arm.blend (120/120 frames, 00:04:16)',
      '[14:24:19] Dispatched forest_flyby.blend -> nodes 01..08',
      '[14:27:41] Frame 151/240 converged (512 samples · 1.84s/frame)',
    ];
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  static List<_RenderJob> _buildInitialJobs() {
    return <_RenderJob>[
      _RenderJob(
        name: 'robot_arm.blend',
        status: _JobStatus.done,
        progress: 1.0,
        frameStart: 1,
        frameEnd: 120,
        samples: 256,
      ),
      _RenderJob(
        name: 'forest_flyby.blend',
        status: _JobStatus.rendering,
        progress: 0.63,
        frameStart: 1,
        frameEnd: 240,
        samples: 512,
      ),
      _RenderJob(
        name: 'product_shot.blend',
        status: _JobStatus.queued,
        progress: 0.0,
        frameStart: 1,
        frameEnd: 48,
        samples: 1024,
      ),
      _RenderJob(
        name: 'studio_lighting.blend',
        status: _JobStatus.queued,
        progress: 0.0,
        frameStart: 1,
        frameEnd: 90,
        samples: 512,
      ),
      _RenderJob(
        name: 'ocean_sim.blend',
        status: _JobStatus.queued,
        progress: 0.0,
        frameStart: 100,
        frameEnd: 340,
        samples: 768,
      ),
      _RenderJob(
        name: 'title_card.blend',
        status: _JobStatus.queued,
        progress: 0.0,
        frameStart: 1,
        frameEnd: 60,
        samples: 128,
        engineIndex: 1,
      ),
    ];
  }

  void _appendLog(String message) {
    _logLines = <String>[
      ..._logLines.skip(math.max(0, _logLines.length - 11)),
      '[14:28:${(10 + _logLines.length % 49).toString().padLeft(2, '0')}] $message',
    ];
  }

  void _startQueue() {
    if (_queueRunning) return;
    _tickTimer?.cancel();
    setState(() {
      _queueRunning = true;
      final activeIdx = _findNextRunnableIndex();
      if (activeIdx >= 0) {
        _jobs[activeIdx] = _jobs[activeIdx].copyWith(
          status: _JobStatus.rendering,
        );
        _selectedIndex = activeIdx;
        _appendLog(
          'Resumed ${_jobs[activeIdx].name} on ${_farms[_farmIndex]} (Priority $_priority)',
        );
      }
    });

    _tickTimer = Timer.periodic(const Duration(milliseconds: 280), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      _stepQueueProgress(0.09);
    });
  }

  void _pauseQueue() {
    _tickTimer?.cancel();
    _tickTimer = null;
    setState(() {
      _queueRunning = false;
      for (var i = 0; i < _jobs.length; i++) {
        if (_jobs[i].status == _JobStatus.rendering) {
          _jobs[i] = _jobs[i].copyWith(status: _JobStatus.paused);
          _appendLog('Paused ${_jobs[i].name} at ${_jobs[i].trailingBadge}');
        }
      }
    });
  }

  int _findNextRunnableIndex() {
    for (var i = 0; i < _jobs.length; i++) {
      if (_jobs[i].status == _JobStatus.rendering) return i;
    }
    for (var i = 0; i < _jobs.length; i++) {
      if (_jobs[i].status == _JobStatus.paused ||
          _jobs[i].status == _JobStatus.queued) {
        return i;
      }
    }
    return -1;
  }

  void _stepQueueProgress(double delta) {
    final idx = _findNextRunnableIndex();
    if (idx < 0) {
      _tickTimer?.cancel();
      _tickTimer = null;
      setState(() {
        _queueRunning = false;
        _appendLog('All render jobs completed.');
      });
      return;
    }

    setState(() {
      final cur = _jobs[idx];
      final nextProgress = (cur.progress + delta).clamp(0.0, 1.0);
      if (nextProgress >= 1.0) {
        _jobs[idx] = cur.copyWith(status: _JobStatus.done, progress: 1.0);
        _appendLog(
          'Finished ${cur.name} (${cur.totalFrames}/${cur.totalFrames} frames)',
        );
        final nextIdx = _findNextRunnableIndex();
        if (nextIdx >= 0 && _queueRunning) {
          _jobs[nextIdx] = _jobs[nextIdx].copyWith(
            status: _JobStatus.rendering,
          );
          _selectedIndex = nextIdx;
          _appendLog('Started ${_jobs[nextIdx].name}');
        } else if (nextIdx < 0) {
          _queueRunning = false;
          _tickTimer?.cancel();
          _tickTimer = null;
          _appendLog('Queue drained — farm idle.');
        }
      } else {
        _jobs[idx] = cur.copyWith(
          status: _queueRunning ? _JobStatus.rendering : cur.status,
          progress: nextProgress,
        );
      }
    });
  }

  void _addJob() {
    final existing = _jobs.map((j) => j.name).toList(growable: false);
    final candidate =
        'shot_${(_addedCounter++).toString().padLeft(2, '0')}.blend';
    final name = existing.contains(candidate)
        ? BuiIdSelector.nextDuplicateName(candidate, existing)
        : candidate;
    setState(() {
      _jobs = <_RenderJob>[
        ..._jobs,
        _RenderJob(
          name: name,
          status: _JobStatus.queued,
          progress: 0.0,
          frameStart: 1,
          frameEnd: 150,
          samples: 512,
        ),
      ];
      _selectedIndex = _jobs.length - 1;
      _appendLog('Enqueued $name (frames 1..150, 512 samples)');
    });
  }

  void _removeSelectedJob() {
    if (_selectedIndex < 0 || _selectedIndex >= _jobs.length) return;
    final removed = _jobs[_selectedIndex];
    setState(() {
      final next = List<_RenderJob>.from(_jobs)..removeAt(_selectedIndex);
      _jobs = next;
      _selectedIndex = next.isEmpty
          ? -1
          : math.min(_selectedIndex, next.length - 1);
      _appendLog('Removed ${removed.name} from queue');
    });
  }

  void _updateSelectedJob(_RenderJob Function(_RenderJob current) updater) {
    if (_selectedIndex < 0 || _selectedIndex >= _jobs.length) return;
    setState(() {
      _jobs[_selectedIndex] = updater(_jobs[_selectedIndex]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedJob = (_selectedIndex >= 0 && _selectedIndex < _jobs.length)
        ? _jobs[_selectedIndex]
        : null;
    final doneCount = _jobs.where((j) => j.status == _JobStatus.done).length;
    final overallProgress = _jobs.isEmpty
        ? 0.0
        : _jobs.fold<double>(0.0, (sum, j) => sum + j.progress) / _jobs.length;

    return BuiArea(
      editor: BuiEditorType.properties,
      headerWidgets: <Widget>[
        const BuiLabel(
          text: 'Render Farm Queue Manager',
          icon: 'RENDER_ANIMATION',
          bold: true,
        ),
        const BuiSpacer(),
        BuiLabel(
          text:
              '$doneCount/${_jobs.length} complete · ${(overallProgress * 100).round()}% total',
          dim: true,
        ),
      ],
      body: BuiColumn(
        spacing: 8,
        padding: const EdgeInsets.all(8),
        children: <Widget>[
          BuiBox(
            child: BuiRow(
              spacing: 6,
              children: <Widget>[
                BuiDropdown(
                  label: 'Farm',
                  items: _farms,
                  value: _farmIndex,
                  onChanged: (int v) {
                    setState(() {
                      _farmIndex = v;
                      _appendLog('Switched target pool to ${_farms[v]}');
                    });
                  },
                ),
                BuiNumberField(
                  label: 'Priority',
                  value: _priority.toDouble(),
                  min: 1,
                  max: 100,
                  isInt: true,
                  defaultValue: 50,
                  onChanged: (double v) =>
                      setState(() => _priority = v.round()),
                ),
                BuiWeighted(
                  weight: 0,
                  child: BuiRow(
                    align: true,
                    children: <Widget>[
                      BuiButton(
                        text: 'Start',
                        icon: 'PLAY',
                        activeDefault: !_queueRunning,
                        enabled: !_queueRunning && _jobs.isNotEmpty,
                        onPressed: _startQueue,
                      ),
                      BuiButton(
                        text: 'Pause',
                        icon: 'PAUSE',
                        depress: _queueRunning,
                        enabled: _queueRunning,
                        onPressed: _pauseQueue,
                      ),
                      BuiButton(
                        text: '+10%',
                        icon: 'FRAME_NEXT',
                        tooltip: 'Advance active render job by 10%',
                        enabled: _jobs.isNotEmpty,
                        onPressed: () => _stepQueueProgress(0.10),
                      ),
                    ],
                  ),
                ),
                BuiWeighted(
                  weight: 0,
                  child: BuiRow(
                    align: true,
                    children: <Widget>[
                      BuiButton(
                        text: 'Add Job',
                        icon: 'ADD',
                        onPressed: _addJob,
                      ),
                      BuiButton(
                        text: 'Remove',
                        icon: 'REMOVE',
                        enabled: selectedJob != null,
                        onPressed: _removeSelectedJob,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: BuiSplitter(
              initialRatio: 0.46,
              minExtent: 220,
              first: BuiScrollView(
                padding: const EdgeInsets.only(right: 4),
                child: BuiColumn(
                  spacing: 8,
                  children: <Widget>[
                    const BuiLabel(
                      text: 'Queued Blend Jobs (F2 or Double-Click to Rename)',
                      icon: 'FILE_BLEND',
                      bold: true,
                    ),
                    BuiListView(
                      items: _jobs.map((j) => j.name).toList(growable: false),
                      selectedIndex: _selectedIndex,
                      rows: 7.5,
                      filterable: true,
                      sortable: true,
                      icons: _jobs
                          .map((j) => j.iconName)
                          .toList(growable: false),
                      trailingLabels: _jobs
                          .map((j) => j.trailingBadge)
                          .toList(growable: false),
                      onSelected: (int idx) {
                        setState(() => _selectedIndex = idx);
                      },
                      onRename: (int idx, String nextName) {
                        final trimmed = nextName.trim();
                        if (idx < 0 || idx >= _jobs.length || trimmed.isEmpty) {
                          return;
                        }
                        final prevName = _jobs[idx].name;
                        setState(() {
                          _jobs[idx] = _jobs[idx].copyWith(name: trimmed);
                          _appendLog('Renamed job $prevName -> $trimmed');
                        });
                      },
                    ),
                    BuiPanel(
                      title: 'Cluster Telemetry',
                      icon: 'PREFERENCES',
                      children: <Widget>[
                        BuiSplit(
                          factor: 0.36,
                          left: const BuiLabel(
                            text: 'GPU VRAM',
                            align: TextAlign.right,
                          ),
                          right: BuiMeter(
                            value: _queueRunning ? 0.82 : 0.48,
                            low: 0.5,
                            high: 0.85,
                            optimum: 0.25,
                            text: _queueRunning
                                ? '19.7 / 24.0 GB'
                                : '11.5 / 24.0 GB',
                          ),
                        ),
                        BuiSplit(
                          factor: 0.36,
                          left: const BuiLabel(
                            text: 'Active Nodes',
                            align: TextAlign.right,
                          ),
                          right: BuiMeter(
                            value: _queueRunning ? 1.0 : 0.25,
                            low: 0.3,
                            high: 0.9,
                            optimum: 0.8,
                            text: _queueRunning
                                ? '8 / 8 Busy'
                                : '2 / 8 Standby',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              second: BuiScrollView(
                padding: const EdgeInsets.only(left: 4),
                child: BuiColumn(
                  spacing: 8,
                  children: <Widget>[
                    if (selectedJob == null)
                      const BuiBox(
                        padding: EdgeInsets.all(14),
                        child: BuiLabel(
                          text:
                              'No job selected. Select a .blend file in the queue or click "Add Job".',
                          icon: 'INFO',
                          dim: true,
                        ),
                      )
                    else
                      BuiPanel(
                        title: 'Active Job · ${selectedJob.name}',
                        icon: 'SCENE_DATA',
                        children: <Widget>[
                          BuiProgressBar(
                            value: selectedJob.progress,
                            text:
                                '${selectedJob.name} — Frame ${selectedJob.completedFrames}/${selectedJob.totalFrames} (${(selectedJob.progress * 100).round()}%)',
                          ),
                          BuiSplit(
                            factor: 0.36,
                            left: const BuiLabel(
                              text: 'Render Engine',
                              align: TextAlign.right,
                            ),
                            right: BuiDropdown(
                              items: _engines,
                              value: selectedJob.engineIndex,
                              onChanged: (int v) => _updateSelectedJob(
                                (j) => j.copyWith(engineIndex: v),
                              ),
                            ),
                          ),
                          BuiRow(
                            align: true,
                            children: <Widget>[
                              BuiNumberField(
                                label: 'Frame Start',
                                value: selectedJob.frameStart.toDouble(),
                                min: 1,
                                max: 10000,
                                isInt: true,
                                defaultValue: 1,
                                onChanged: (double v) {
                                  final start = v.round();
                                  _updateSelectedJob(
                                    (j) => j.copyWith(
                                      frameStart: start,
                                      frameEnd: math.max(start, j.frameEnd),
                                    ),
                                  );
                                },
                              ),
                              BuiNumberField(
                                label: 'End',
                                value: selectedJob.frameEnd.toDouble(),
                                min: 1,
                                max: 10000,
                                isInt: true,
                                defaultValue: 240,
                                onChanged: (double v) {
                                  final end = v.round();
                                  _updateSelectedJob(
                                    (j) => j.copyWith(
                                      frameEnd: math.max(j.frameStart, end),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          BuiSplit(
                            factor: 0.36,
                            left: const BuiLabel(
                              text: 'Samples',
                              align: TextAlign.right,
                            ),
                            right: BuiNumberField(
                              value: selectedJob.samples.toDouble(),
                              min: 16,
                              max: 8192,
                              step: 32,
                              isInt: true,
                              defaultValue: 512,
                              onChanged: (double v) => _updateSelectedJob(
                                (j) => j.copyWith(samples: v.round()),
                              ),
                            ),
                          ),
                          BuiRow(
                            children: <Widget>[
                              BuiCheckbox(
                                label: 'Notify when done',
                                value: _notifyWhenDone,
                                defaultValue: true,
                                onChanged: (bool v) =>
                                    setState(() => _notifyWhenDone = v),
                              ),
                              BuiCheckbox(
                                label: 'OptiX Denoise EXR',
                                value: _denoiseOutput,
                                defaultValue: true,
                                onChanged: (bool v) =>
                                    setState(() => _denoiseOutput = v),
                              ),
                            ],
                          ),
                          BuiCheckbox(
                            label: 'Shut down worker nodes when queue empties',
                            value: _shutdownWhenIdle,
                            onChanged: (bool v) =>
                                setState(() => _shutdownWhenIdle = v),
                          ),
                          BuiRow(
                            align: true,
                            children: <Widget>[
                              BuiButton(
                                text: 'Requeue Job',
                                icon: 'LOOP_BACK',
                                onPressed: () {
                                  _updateSelectedJob(
                                    (j) => j.copyWith(
                                      status: _JobStatus.queued,
                                      progress: 0.0,
                                    ),
                                  );
                                  setState(() {
                                    _appendLog(
                                      'Reset ${selectedJob.name} to 0% (Queued)',
                                    );
                                  });
                                },
                              ),
                              BuiButton(
                                text: 'Mark Complete',
                                icon: 'CHECKMARK',
                                enabled: selectedJob.status != _JobStatus.done,
                                onPressed: () {
                                  _updateSelectedJob(
                                    (j) => j.copyWith(
                                      status: _JobStatus.done,
                                      progress: 1.0,
                                    ),
                                  );
                                  setState(() {
                                    _appendLog(
                                      'Marked ${selectedJob.name} complete',
                                    );
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    BuiRow(
                      children: <Widget>[
                        const BuiLabel(
                          text: 'Render Dispatcher Log',
                          icon: 'CONSOLE',
                          bold: true,
                        ),
                        BuiWeighted(
                          weight: 0,
                          child: BuiButton(
                            text: 'Clear Log',
                            icon: 'TRASH',
                            onPressed: () {
                              setState(() {
                                _logLines = <String>[
                                  '[14:30:00] Log cleared — monitoring ${_farms[_farmIndex]}',
                                ];
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    BuiBox(
                      padding: const EdgeInsets.all(8),
                      child: BuiColumn(
                        spacing: 3,
                        children: <Widget>[
                          for (final line in _logLines)
                            BuiLabel(
                              text: line,
                              dim:
                                  !line.contains('Finished') &&
                                  !line.contains('Completed'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
