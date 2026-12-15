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

class _SprintTask {
  _SprintTask({
    required this.id,
    required this.text,
    required this.tag,
    required this.priority,
    required this.done,
  });

  final int id;
  final String text;
  final String tag;
  final String priority;
  bool done;
}

/// Studio Sprint Todo manager (`examples/site/js/todo_dom.js`,
/// `todo_react.js`, & `TodoSvelte.svelte`).
class SprintTodoApp extends StatefulWidget {
  const SprintTodoApp({super.key});

  @override
  State<SprintTodoApp> createState() => _SprintTodoAppState();
}

class _SprintTodoAppState extends State<SprintTodoApp> {
  static const List<String> _tags = <String>[
    'Modeling',
    'Texturing',
    'Rigging',
    'Animation',
    'Lighting',
    'Rendering',
  ];

  static const List<String> _priorities = <String>['P0', 'P1', 'P2'];

  static const Map<String, Color> _tagColors = <String, Color>{
    'Modeling': Color(0xFF4772B3),
    'Texturing': Color(0xFFB36B47),
    'Rigging': Color(0xFF8A5CC2),
    'Animation': Color(0xFF3A9B7A),
    'Lighting': Color(0xFFC29A3C),
    'Rendering': Color(0xFFC2475F),
  };

  late List<_SprintTask> _tasks;
  int _nextId = 7;

  String _draftTask = '';
  int _draftTagIndex = 0;
  int _draftPriorityIndex = 1;
  int _filterIndex = 0; // 0: All, 1: Active, 2: Completed

  @override
  void initState() {
    super.initState();
    _tasks = <_SprintTask>[
      _SprintTask(
        id: 1,
        text: 'Retopologize the robot arm',
        tag: 'Modeling',
        priority: 'P1',
        done: true,
      ),
      _SprintTask(
        id: 2,
        text: 'Bake normal maps (4K)',
        tag: 'Texturing',
        priority: 'P1',
        done: true,
      ),
      _SprintTask(
        id: 3,
        text: 'Rig the gripper fingers',
        tag: 'Rigging',
        priority: 'P0',
        done: false,
      ),
      _SprintTask(
        id: 4,
        text: 'Key the pick-and-place loop',
        tag: 'Animation',
        priority: 'P1',
        done: false,
      ),
      _SprintTask(
        id: 5,
        text: 'Light the studio turntable',
        tag: 'Lighting',
        priority: 'P2',
        done: false,
      ),
      _SprintTask(
        id: 6,
        text: 'Render 240 frames on the farm',
        tag: 'Rendering',
        priority: 'P0',
        done: false,
      ),
    ];
  }

  List<_SprintTask> _visibleTasks() {
    switch (_filterIndex) {
      case 1:
        return <_SprintTask>[
          for (final t in _tasks)
            if (!t.done) t,
        ];
      case 2:
        return <_SprintTask>[
          for (final t in _tasks)
            if (t.done) t,
        ];
      default:
        return _tasks;
    }
  }

  void _addTask([String? submittedText]) {
    final text = (submittedText ?? _draftTask).trim();
    if (text.isEmpty) return;
    setState(() {
      _tasks.add(
        _SprintTask(
          id: _nextId++,
          text: text,
          tag: _tags[_draftTagIndex.clamp(0, _tags.length - 1)],
          priority:
              _priorities[_draftPriorityIndex.clamp(0, _priorities.length - 1)],
          done: false,
        ),
      );
      _draftTask = '';
    });
  }

  void _clearCompleted() {
    setState(() {
      _tasks.removeWhere((_SprintTask t) => t.done);
    });
  }

  Color _priorityColor(String p) {
    switch (p) {
      case 'P0':
        return const Color(0xFFD0504A);
      case 'P1':
        return const Color(0xFFE0A030);
      default:
        return const Color(0xFF5A7A9A);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    final totalCount = _tasks.length;
    final doneCount = _tasks.where((_SprintTask t) => t.done).length;
    final openCount = totalCount - doneCount;
    final progress = totalCount == 0 ? 0.0 : doneCount / totalCount;
    final pct = (progress * 100.0).round();
    final visible = _visibleTasks();

    final bool? triAll = totalCount == 0
        ? false
        : (doneCount == totalCount ? true : (doneCount == 0 ? false : null));

    return BuiScrollView(
      padding: EdgeInsets.all(14.0 * metrics.scale),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 700.0 * metrics.scale),
          child: BuiColumn(
            spacing: 10.0 * metrics.scale,
            children: <Widget>[
              // Header banner (`Robot Arm · Sprint 4`)
              BuiBox(
                padding: EdgeInsets.all(12.0 * metrics.scale),
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      BuiIcon(
                        BuiIcons.checkmark,
                        size: metrics.iconSize * 1.25,
                      ),
                      SizedBox(width: 8.0 * metrics.scale),
                      Expanded(
                        child: Text(
                          'Robot Arm · Sprint 4',
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: theme.textHi,
                            bold: true,
                            fontSizeOverride: 18.0 * metrics.scale,
                          ),
                        ),
                      ),
                      Text(
                        '$openCount open · $doneCount done',
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: theme.text.withValues(alpha: 0.68),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.0 * metrics.scale),
                  BuiProgressBar(
                    value: progress,
                    text: '$pct% complete ($doneCount / $totalCount tasks)',
                  ),
                ],
              ),

              // Quick-add bar (`Enter` submits immediately)
              BuiPanel(
                title: 'Quick Add Task',
                icon: BuiIcons.add,
                children: <Widget>[
                  BuiRow(
                    children: <Widget>[
                      BuiWeighted(
                        weight: 3.0,
                        child: BuiTextField(
                          value: _draftTask,
                          placeholder: 'Add a task and press Enter…',
                          live: true,
                          clearable: true,
                          onChanged: (String v) =>
                              setState(() => _draftTask = v),
                          onSubmitted: _addTask,
                        ),
                      ),
                      BuiWeighted(
                        weight: 1.2,
                        child: BuiDropdown(
                          items: _tags,
                          value: _draftTagIndex,
                          tooltip: 'Department Tag',
                          onChanged: (int v) =>
                              setState(() => _draftTagIndex = v),
                        ),
                      ),
                      BuiWeighted(
                        weight: 0.8,
                        child: BuiDropdown(
                          items: _priorities,
                          value: _draftPriorityIndex,
                          tooltip: 'Task Priority',
                          onChanged: (int v) =>
                              setState(() => _draftPriorityIndex = v),
                        ),
                      ),
                      BuiWeighted(
                        weight: 0,
                        child: BuiButton(
                          text: 'Add',
                          icon: BuiIcons.add,
                          activeDefault: true,
                          enabled: _draftTask.trim().isNotEmpty,
                          onPressed: _addTask,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Filter & Batch Actions Toolbar
              BuiBox(
                children: <Widget>[
                  BuiRow(
                    children: <Widget>[
                      BuiWeighted(
                        weight: 0,
                        child: BuiCheckbox.tristate(
                          label: 'All',
                          triValue: triAll,
                          tooltip: 'Mark all tasks completed or active',
                          onChanged: (bool? next) {
                            final markDone = next ?? true;
                            setState(() {
                              for (final task in _tasks) {
                                task.done = markDone;
                              }
                            });
                          },
                        ),
                      ),
                      BuiEnumRow(
                        items: <String>[
                          'All ($totalCount)',
                          'Active ($openCount)',
                          'Completed ($doneCount)',
                        ],
                        value: _filterIndex,
                        onChanged: (int idx) =>
                            setState(() => _filterIndex = idx),
                      ),
                      BuiWeighted(
                        weight: 0,
                        child: BuiButton(
                          text: 'Clear Completed',
                          icon: BuiIcons.trash,
                          enabled: doneCount > 0,
                          onPressed: _clearCompleted,
                        ),
                      ),
                    ],
                  ),
                  const BuiLabel(
                    text:
                        'Tip: Press and drag vertically across checkboxes (2px sweep threshold) to batch-toggle multiple tasks in one stroke.',
                    dim: true,
                  ),
                ],
              ),

              // Task List (`2px` drag-sweep BuiCheckbox column)
              BuiPanel(
                title: 'Sprint Backlog (${visible.length} shown)',
                icon: BuiIcons.outlinerCollection,
                children: <Widget>[
                  if (visible.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12.0),
                      child: BuiLabel(
                        text: 'No tasks match the current filter.',
                        align: TextAlign.center,
                        dim: true,
                      ),
                    )
                  else
                    for (var i = 0; i < visible.length; i++) ...<Widget>[
                      if (i > 0) const BuiSeparator(line: true, factor: 0.35),
                      _buildTaskRow(context, theme, metrics, visible[i]),
                    ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaskRow(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
    _SprintTask task,
  ) {
    final tagColor = _tagColors[task.tag] ?? const Color(0xFF4772B3);
    final prioColor = _priorityColor(task.priority);

    return KeyedSubtree(
      key: ValueKey<int>(task.id),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 2.0 * metrics.scale),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Opacity(
                opacity: task.done ? 0.58 : 1.0,
                child: BuiCheckbox(
                  value: task.done,
                  label: task.text,
                  onChanged: (bool checked) {
                    setState(() => task.done = checked);
                  },
                ),
              ),
            ),
            SizedBox(width: 6.0 * metrics.scale),
            _buildPillBadge(
              metrics: metrics,
              text: task.priority,
              color: prioColor,
            ),
            SizedBox(width: 5.0 * metrics.scale),
            _buildPillBadge(metrics: metrics, text: task.tag, color: tagColor),
            SizedBox(width: 4.0 * metrics.scale),
            BuiIconButton(
              icon: BuiIcons.x,
              tooltip: 'Delete "${task.text}"',
              onPressed: () {
                setState(() {
                  _tasks.removeWhere((_SprintTask t) => t.id == task.id);
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPillBadge({
    required BuiMetrics metrics,
    required String text,
    required Color color,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(8.0 * metrics.scale),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 7.0 * metrics.scale,
          vertical: 1.5 * metrics.scale,
        ),
        child: Text(
          text,
          style: BuiTypography.style(
            metrics: metrics,
            color: const Color(0xFFFFFFFF),
            bold: true,
            fontSizeOverride: 10.0 * metrics.scale,
          ),
        ),
      ),
    );
  }
}
