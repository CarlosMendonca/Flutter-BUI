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

/// Reactive Counter & Hello BUI greeting workbench
/// (`bindings/rust/blenderui/examples/counter.rs` & `hello.rs`).
class CounterAndHelloApp extends StatefulWidget {
  const CounterAndHelloApp({super.key});

  @override
  State<CounterAndHelloApp> createState() => _CounterAndHelloAppState();
}

class _CounterAndHelloAppState extends State<CounterAndHelloApp> {
  static const List<String> _greetingPresets = <String>[
    'Hello, BUI',
    'Welcome to Blender 5.x UI',
    'Ready to Render, Studio',
  ];

  int _count = 0;
  double _stepSize = 1;
  double _milestoneGoal = 25;
  double _rangeSliderValue = 5.0;

  // Hello BUI card state (`hello.rs`)
  int _helloClicks = 0;
  String _artistName = 'Suzanne';
  int _greetingIndex = 0;
  bool _celebrateMilestones = true;

  void _applyCountDelta(BuildContext context, int nextCount, String label) {
    final prev = _count;
    if (prev == nextCount) return;
    setState(() => _count = nextCount);
    BuiScope.read(context).undoStack.recordChange<int>(
      label: label,
      before: prev,
      after: nextCount,
      apply: (int restored) {
        if (mounted) {
          setState(() => _count = restored);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    final stepInt = _stepSize.round().clamp(1, 1000);
    final goalInt = _milestoneGoal.round().clamp(1, 10000);
    final progress = (_count.clamp(0, goalInt) / goalInt).clamp(0.0, 1.0);
    final reachedGoal = _count >= goalInt;

    final greetingPrefix = _greetingPresets[_greetingIndex];
    final trimmedName = _artistName.trim();
    final fullGreeting = trimmedName.isEmpty
        ? '$greetingPrefix!'
        : '$greetingPrefix, $trimmedName!';

    return BuiScrollView(
      padding: EdgeInsets.all(14.0 * metrics.scale),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 760.0 * metrics.scale),
          child: BuiColumn(
            spacing: 12.0 * metrics.scale,
            children: <Widget>[
              // 1. Reactive Counter Panel (`counter.rs`)
              BuiPanel(
                title: 'Reactive Counter (counter.rs)',
                icon: BuiIcons.action,
                children: <Widget>[
                  BuiBox(
                    padding: EdgeInsets.all(12.0 * metrics.scale),
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          BuiIcon(
                            reachedGoal && _celebrateMilestones
                                ? BuiIcons.checkmark
                                : BuiIcons.blender,
                            size: metrics.iconSize * 1.4,
                          ),
                          SizedBox(width: 8.0 * metrics.scale),
                          Expanded(
                            child: Text(
                              'Count: $_count',
                              style: BuiTypography.style(
                                metrics: metrics,
                                color: theme.textHi,
                                bold: true,
                                fontSizeOverride: 20.0 * metrics.scale,
                              ),
                            ),
                          ),
                          Text(
                            'Step ±$stepInt · Goal $goalInt',
                            style: BuiTypography.style(
                              metrics: metrics,
                              color: theme.text.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6.0 * metrics.scale),
                      BuiProgressBar(
                        value: progress,
                        text: reachedGoal
                            ? 'Milestone Reached! ($_count / $goalInt)'
                            : 'Milestone ${(progress * 100).round()}% ($_count / $goalInt)',
                      ),
                    ],
                  ),
                  BuiRow(
                    align: true,
                    children: <Widget>[
                      BuiButton(
                        text: '− $stepInt',
                        icon: BuiIcons.remove,
                        tooltip: 'Decrement counter by step size',
                        onPressed: () => _applyCountDelta(
                          context,
                          _count - stepInt,
                          'Decrement Counter',
                        ),
                      ),
                      BuiButton(
                        text: _stepSize.round() == 1 ? 'Add one' : '+ $stepInt',
                        icon: BuiIcons.add,
                        activeDefault: true,
                        tooltip: 'Increment counter by step size',
                        onPressed: () => _applyCountDelta(
                          context,
                          _count + stepInt,
                          'Increment Counter',
                        ),
                      ),
                      BuiButton(
                        text: 'Reset',
                        icon: BuiIcons.loopBack,
                        enabled: _count != 0,
                        tooltip: 'Reset counter to 0 (Undoable with Ctrl+Z)',
                        onPressed: () =>
                            _applyCountDelta(context, 0, 'Reset Counter'),
                      ),
                    ],
                  ),
                  BuiSplit(
                    factor: 0.36,
                    left: const BuiLabel(
                      text: 'Step Size',
                      align: TextAlign.right,
                    ),
                    right: BuiNumberField(
                      value: _stepSize,
                      min: 1,
                      max: 500,
                      step: 1,
                      isInt: true,
                      defaultValue: 1,
                      tooltip:
                          'Step increment. Click and type Python math expressions like 2**3 or 5*4!',
                      onChanged: (double v) => setState(() => _stepSize = v),
                    ),
                  ),
                  BuiSplit(
                    factor: 0.36,
                    left: const BuiLabel(
                      text: 'Milestone Goal',
                      align: TextAlign.right,
                    ),
                    right: BuiNumberSlider(
                      value: _milestoneGoal,
                      min: 5,
                      max: 250,
                      softMin: 5,
                      softMax: 250,
                      step: 5,
                      isInt: true,
                      defaultValue: 25,
                      onChanged: (double v) =>
                          setState(() => _milestoneGoal = v),
                    ),
                  ),
                  BuiSplit(
                    factor: 0.36,
                    left: const BuiLabel(
                      text: 'Celebrate Goal',
                      align: TextAlign.right,
                    ),
                    right: BuiCheckbox(
                      label: 'Highlight badge on milestone completion',
                      value: _celebrateMilestones,
                      onChanged: (bool v) =>
                          setState(() => _celebrateMilestones = v),
                    ),
                  ),
                ],
              ),
              // 2. Hello BUI Greeting Workbench (`hello.rs`)
              BuiPanel(
                title: 'Hello, BUI Workbench (hello.rs)',
                icon: BuiIcons.meshMonkey,
                children: <Widget>[
                  BuiBox(
                    padding: EdgeInsets.all(12.0 * metrics.scale),
                    children: <Widget>[
                      Text(
                        fullGreeting,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: theme.textHi,
                          bold: true,
                          fontSizeOverride: 18.0 * metrics.scale,
                        ),
                      ),
                      SizedBox(height: 4.0 * metrics.scale),
                      BuiLabel(
                        text:
                            'Slider value: ${_rangeSliderValue.toStringAsFixed(2)} / 10.00 · Sub-component Clicks: $_helloClicks',
                        dim: true,
                      ),
                    ],
                  ),
                  BuiSplit(
                    factor: 0.36,
                    left: const BuiLabel(
                      text: 'Artist Name',
                      align: TextAlign.right,
                    ),
                    right: BuiTextField(
                      value: _artistName,
                      placeholder: 'Enter artist or scene name…',
                      icon: BuiIcons.user,
                      live: true,
                      clearable: true,
                      onChanged: (String v) => setState(() => _artistName = v),
                    ),
                  ),
                  BuiSplit(
                    factor: 0.36,
                    left: const BuiLabel(
                      text: 'Greeting Style',
                      align: TextAlign.right,
                    ),
                    right: BuiDropdown(
                      items: _greetingPresets,
                      value: _greetingIndex,
                      onChanged: (int v) => setState(() => _greetingIndex = v),
                    ),
                  ),
                  BuiSplit(
                    factor: 0.36,
                    left: const BuiLabel(
                      text: 'Range (0–10)',
                      align: TextAlign.right,
                    ),
                    right: BuiNumberSlider(
                      label: 'Value',
                      value: _rangeSliderValue,
                      min: 0.0,
                      max: 10.0,
                      softMin: 0.0,
                      softMax: 10.0,
                      step: 10.0,
                      precision: 2,
                      defaultValue: 5.0,
                      onChanged: (double v) =>
                          setState(() => _rangeSliderValue = v),
                    ),
                  ),
                  BuiBox(
                    children: <Widget>[
                      BuiRow(
                        children: <Widget>[
                          BuiLabel(
                            text: 'Clicks: $_helloClicks',
                            icon: BuiIcons.play,
                            bold: true,
                          ),
                          BuiWeighted(
                            weight: 0,
                            child: BuiButton(
                              text: 'Add one',
                              icon: BuiIcons.add,
                              activeDefault: true,
                              onPressed: () {
                                setState(() => _helloClicks++);
                              },
                            ),
                          ),
                          BuiWeighted(
                            weight: 0,
                            child: BuiButton(
                              text: 'Reset Clicks',
                              enabled: _helloClicks > 0,
                              onPressed: () {
                                setState(() => _helloClicks = 0);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
