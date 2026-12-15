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

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../theme/bui_widget_colors.dart';
import '../typography/bui_typography.dart';

/// Abstract playback & viewport controller for [BuiVideo].
///
/// Implemented out-of-the-box by [BuiProceduralVideoController] (60fps pure
/// Flutter studio turntable/SMPTE renderer) and by `BuiVideoPlayerController` in
/// the companion `flutter_bui_media` package.
abstract class BuiVideoController extends ChangeNotifier {
  Duration get position;
  Duration get duration;
  bool get isPlaying;
  bool get isLooping;
  double get volume;
  Size get videoSize;

  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(Duration position);
  Future<void> setLooping(bool loop);
  Future<void> setVolume(double vol);

  /// Toggles between [play] and [pause].
  Future<void> togglePlayPause() => isPlaying ? pause() : play();

  /// Builds the live video surface fitted according to [fit].
  Widget buildViewport(BuildContext context, BoxFit fit);
}

/// Built-in 60fps pure-Flutter procedural studio render & SMPTE/Cycles
/// turntable preview controller (`examples/video_bench.c` parity).
///
/// Drives frame updates via [SchedulerBinding.scheduleFrameCallback] (rather
/// than `Timer.periodic`) for VSync-locked 60/120 Hz pacing and zero pending
/// timer assertions in widget tests.
class BuiProceduralVideoController extends BuiVideoController {
  BuiProceduralVideoController({
    Duration duration = const Duration(seconds: 12),
    this._videoSize = const Size(1920, 1080),
    this.title = 'Cycles Turntable Preview',
    this.fps = 60.0,
    bool autoPlay = false,
    bool looping = true,
    double initialVolume = 0.8,
  }) : _duration = duration > Duration.zero
           ? duration
           : const Duration(seconds: 10),
       _isLooping = looping,
       _volume = initialVolume.clamp(0.0, 1.0) {
    if (autoPlay) {
      unawaited(play());
    }
  }

  final String title;
  final double fps;

  Duration _position = Duration.zero;
  final Duration _duration;
  bool _isPlaying = false;
  bool _isLooping;
  double _volume;
  final Size _videoSize;

  bool _disposed = false;
  int? _frameCallbackId;
  Duration? _lastFrameTimeStamp;

  @override
  Duration get position => _position;

  @override
  Duration get duration => _duration;

  @override
  bool get isPlaying => _isPlaying;

  @override
  bool get isLooping => _isLooping;

  @override
  double get volume => _volume;

  @override
  Size get videoSize => _videoSize;

  @override
  Future<void> play() async {
    if (_disposed || _isPlaying) return;
    if (_position >= _duration) {
      _position = Duration.zero;
    }
    _isPlaying = true;
    _lastFrameTimeStamp = null;
    _scheduleNextFrame();
    notifyListeners();
  }

  @override
  Future<void> pause() async {
    if (_disposed || !_isPlaying) return;
    _isPlaying = false;
    _cancelScheduledFrame();
    notifyListeners();
  }

  @override
  Future<void> seekTo(Duration position) async {
    if (_disposed) return;
    final clampedUs = position.inMicroseconds.clamp(
      0,
      _duration.inMicroseconds,
    );
    final next = Duration(microseconds: clampedUs);
    if (next == _position) return;
    _position = next;
    notifyListeners();
  }

  @override
  Future<void> setLooping(bool loop) async {
    if (_disposed || _isLooping == loop) return;
    _isLooping = loop;
    notifyListeners();
  }

  @override
  Future<void> setVolume(double vol) async {
    if (_disposed) return;
    final clamped = vol.isFinite ? vol.clamp(0.0, 1.0) : 0.0;
    if ((clamped - _volume).abs() < 1e-4) return;
    _volume = clamped;
    notifyListeners();
  }

  void _scheduleNextFrame() {
    if (_disposed || !_isPlaying || _frameCallbackId != null) return;
    final scheduler = SchedulerBinding.instance;
    _frameCallbackId = scheduler.scheduleFrameCallback(_onFrame);
    scheduler.ensureVisualUpdate();
  }

  void _cancelScheduledFrame() {
    final id = _frameCallbackId;
    _frameCallbackId = null;
    _lastFrameTimeStamp = null;
    if (id != null) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    }
  }

  void _onFrame(Duration timeStamp) {
    _frameCallbackId = null;
    if (_disposed || !_isPlaying) return;

    Duration delta;
    if (_lastFrameTimeStamp == null) {
      delta = const Duration(microseconds: 16667);
    } else {
      final raw = timeStamp - _lastFrameTimeStamp!;
      if (raw <= Duration.zero) {
        delta = const Duration(microseconds: 16667);
      } else if (raw > const Duration(milliseconds: 100)) {
        delta = const Duration(milliseconds: 100);
      } else {
        delta = raw;
      }
    }
    _lastFrameTimeStamp = timeStamp;

    final totalUs = _duration.inMicroseconds;
    final nextUs = _position.inMicroseconds + delta.inMicroseconds;
    if (nextUs >= totalUs) {
      if (_isLooping && totalUs > 0) {
        _position = Duration(microseconds: nextUs % totalUs);
      } else {
        _position = _duration;
        _isPlaying = false;
        notifyListeners();
        return;
      }
    } else {
      _position = Duration(microseconds: nextUs);
    }

    notifyListeners();
    if (_isPlaying && !_disposed) {
      _scheduleNextFrame();
    }
  }

  @override
  Widget buildViewport(BuildContext context, BoxFit fit) {
    final metrics = BuiScope.metricsOf(context);
    final animationsEnabled = BuiScope.animationsEnabledOf(context);

    return ListenableBuilder(
      listenable: this,
      builder: (BuildContext context, _) {
        final aspect = _videoSize.height > 0
            ? (_videoSize.width / _videoSize.height)
            : (16.0 / 9.0);
        return FittedBox(
          fit: fit,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: 640.0,
            height: 640.0 / aspect,
            child: CustomPaint(
              painter: _ProceduralTurntablePainter(
                position: _position,
                duration: _duration,
                volume: _volume,
                isPlaying: _isPlaying,
                animationsEnabled: animationsEnabled,
                fps: fps,
                title: title,
                videoSize: _videoSize,
                metrics: metrics,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _isPlaying = false;
    _cancelScheduledFrame();
    super.dispose();
  }
}

/// Blender Video Sequencer / Timeline viewport & transport widget.
///
/// Features:
/// - Renders any [BuiVideoController] (defaulting to an internal
///   [BuiProceduralVideoController] when omitted).
/// - Optional Blender Timeline transport bar ([showControls]) with `PLAY` /
///   `PAUSE`, interactive timeline scrubber with frame/timecode readout
///   (`mm:ss.ff / mm:ss.ff`), `LOOP_BACK` loop toggle, and mute/volume slider.
/// - Spacebar toggles play/pause when hovered or focused.
class BuiVideo extends StatefulWidget {
  const BuiVideo({
    super.key,
    this.controller,
    this.fit = BoxFit.contain,
    this.showControls = true,
    this.autoPlay = false,
    this.fps = 60.0,
    this.width,
    this.height,
    this.semanticLabel,
  });

  final BuiVideoController? controller;
  final BoxFit fit;
  final bool showControls;
  final bool autoPlay;
  final double fps;
  final double? width;
  final double? height;
  final String? semanticLabel;

  @override
  State<BuiVideo> createState() => _BuiVideoState();
}

class _BuiVideoState extends State<BuiVideo> {
  BuiProceduralVideoController? _ownedController;
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiVideo');
  bool _hovered = false;
  double _preMuteVolume = 0.8;
  bool _wasPlayingBeforeScrub = false;

  BuiVideoController get _ctrl => widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _ownedController = BuiProceduralVideoController(
        fps: widget.fps,
        autoPlay: widget.autoPlay,
      );
    } else if (widget.autoPlay) {
      unawaited(widget.controller!.play());
    }
  }

  @override
  void didUpdateWidget(BuiVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (widget.controller != null) {
        _ownedController?.dispose();
        _ownedController = null;
      } else {
        _ownedController ??= BuiProceduralVideoController(
          fps: widget.fps,
          autoPlay: widget.autoPlay,
        );
      }
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  double get _effectiveFps =>
      (widget.fps.isFinite && widget.fps > 0.0) ? widget.fps : 60.0;

  String _formatTimecode(Duration d) {
    final totalMs = math.max(0, d.inMilliseconds);
    final minutes = (totalMs ~/ 60000).toString().padLeft(2, '0');
    final seconds = ((totalMs % 60000) ~/ 1000).toString().padLeft(2, '0');
    final effectiveFps = _effectiveFps;
    final maxFrame = math.max(0, (effectiveFps - 1).round());
    final frame = (((totalMs % 1000) / 1000.0) * effectiveFps)
        .floor()
        .clamp(0, maxFrame)
        .toString()
        .padLeft(2, '0');
    return '$minutes:$seconds.$frame';
  }

  void _toggleMute() {
    if (_ctrl.volume > 0.001) {
      _preMuteVolume = _ctrl.volume;
      unawaited(_ctrl.setVolume(0.0));
    } else {
      unawaited(_ctrl.setVolume(_preMuteVolume > 0.05 ? _preMuteVolume : 0.8));
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (BuiScope.read(context).activeInlineEditorCount > 0) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.space) {
      unawaited(_ctrl.togglePlayPause());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyM) {
      _toggleMute();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      final frameMs = math.max(1, (1000.0 / _effectiveFps).round());
      final step = HardwareKeyboard.instance.isShiftPressed
          ? Duration(milliseconds: frameMs)
          : const Duration(seconds: 1);
      unawaited(_ctrl.seekTo(_ctrl.position - step));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      final frameMs = math.max(1, (1000.0 / _effectiveFps).round());
      final step = HardwareKeyboard.instance.isShiftPressed
          ? Duration(milliseconds: frameMs)
          : const Duration(seconds: 1);
      unawaited(_ctrl.seekTo(_ctrl.position + step));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final ctrl = _ctrl;

    Widget content = Semantics(
      container: true,
      label: widget.semanticLabel ?? 'Video Player',
      child: Focus(
        focusNode: _focusNode,
        onKeyEvent: _handleKeyEvent,
        child: MouseRegion(
          onEnter: (_) {
            _hovered = true;
          },
          onExit: (_) {
            _hovered = false;
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF141414),
              border: Border.all(color: theme.panelOutline, width: metrics.px),
              borderRadius: BorderRadius.circular(4.0 * metrics.scale),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                math.max(0.0, 4.0 * metrics.scale - metrics.px),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _focusNode.requestFocus();
                        unawaited(ctrl.togglePlayPause());
                      },
                      child: ColoredBox(
                        color: const Color(0xFF111111),
                        child: ctrl.buildViewport(context, widget.fit),
                      ),
                    ),
                  ),
                  if (widget.showControls) ...<Widget>[
                    Container(height: metrics.px, color: theme.panelOutline),
                    _buildTransportBar(ctrl, theme, metrics),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.width != null || widget.height != null) {
      content = SizedBox(
        width: widget.width,
        height: widget.height,
        child: content,
      );
    }
    return content;
  }

  Widget _buildTransportBar(
    BuiVideoController ctrl,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final pad = (4.0 * metrics.scale).roundToDouble();
    final barH = metrics.unitDouble + pad * 2;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (BuildContext context, _) {
        final durUs = math.max(1, ctrl.duration.inMicroseconds);
        final progress = (ctrl.position.inMicroseconds / durUs).clamp(0.0, 1.0);
        final timecodeText =
            '${_formatTimecode(ctrl.position)} / ${_formatTimecode(ctrl.duration)}';
        final muted = ctrl.volume <= 0.001;

        return Container(
          height: barH,
          color: theme.areaHeader,
          padding: EdgeInsets.symmetric(horizontal: pad * 1.5, vertical: pad),
          child: Row(
            children: <Widget>[
              // Stitched Rewind + Play/Pause
              _TransportIconButton(
                icon: BuiIcons.rew,
                label: 'Jump to Start',
                corners: BuiCorners.left,
                onPressed: () => unawaited(ctrl.seekTo(Duration.zero)),
              ),
              _TransportIconButton(
                icon: ctrl.isPlaying ? BuiIcons.pause : BuiIcons.play,
                label: ctrl.isPlaying ? 'Pause (Space)' : 'Play (Space)',
                selected: ctrl.isPlaying,
                wcol: theme.toggle,
                corners: BuiCorners.right,
                onPressed: () => unawaited(ctrl.togglePlayPause()),
              ),
              SizedBox(width: metrics.spaceX * 1.5),
              // Interactive Blender Timeline Scrubber
              Expanded(
                child: _TimelineScrubberBar(
                  progress: progress,
                  timecodeLabel: timecodeText,
                  onScrubStart: (double f) {
                    _wasPlayingBeforeScrub = ctrl.isPlaying;
                    if (_wasPlayingBeforeScrub) {
                      unawaited(ctrl.pause());
                    }
                    unawaited(
                      ctrl.seekTo(
                        Duration(
                          microseconds: (ctrl.duration.inMicroseconds * f)
                              .round(),
                        ),
                      ),
                    );
                  },
                  onScrubUpdate: (double f) {
                    unawaited(
                      ctrl.seekTo(
                        Duration(
                          microseconds: (ctrl.duration.inMicroseconds * f)
                              .round(),
                        ),
                      ),
                    );
                  },
                  onScrubEnd: () {
                    if (_wasPlayingBeforeScrub && _hovered) {
                      unawaited(ctrl.play());
                    }
                  },
                ),
              ),
              SizedBox(width: metrics.spaceX * 1.5),
              // Loop toggle
              _TransportIconButton(
                icon: BuiIcons.loopBack,
                label: 'Loop Playback',
                selected: ctrl.isLooping,
                wcol: theme.toggle,
                onPressed: () => unawaited(ctrl.setLooping(!ctrl.isLooping)),
              ),
              SizedBox(width: metrics.spaceX),
              // Mute toggle + Volume mini slider
              _TransportIconButton(
                icon: muted ? BuiIcons.muteIpoOn : BuiIcons.speaker,
                label: muted ? 'Unmute (M)' : 'Mute (M)',
                selected: muted,
                corners: BuiCorners.left,
                onPressed: _toggleMute,
              ),
              SizedBox(
                width: (56.0 * metrics.scale).roundToDouble(),
                child: _MiniVolumeSlider(
                  volume: ctrl.volume,
                  corners: BuiCorners.right,
                  onChanged: (double v) {
                    if (v > 0.05) _preMuteVolume = v;
                    unawaited(ctrl.setVolume(v));
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TransportIconButton extends StatefulWidget {
  const _TransportIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.corners = BuiCorners.all,
    this.wcol,
  });

  final BuiIconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool selected;
  final int corners;
  final BuiWidgetColors? wcol;

  @override
  State<_TransportIconButton> createState() => _TransportIconButtonState();
}

class _TransportIconButtonState extends State<_TransportIconButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    var state = BuiWidgetState.none;
    if (_hovered) state |= BuiWidgetState.hovered;
    if (widget.selected || _pressed) state |= BuiWidgetState.selected;

    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) {
            setState(() => _pressed = false);
            widget.onPressed();
          },
          child: SizedBox(
            width: metrics.unitDouble,
            height: metrics.unitDouble,
            child: ListenableBuilder(
              listenable: BuiIconCache.instance,
              builder: (BuildContext context, _) {
                return CustomPaint(
                  painter: _TransportBtnPainter(
                    icon: widget.icon,
                    wcol: widget.wcol ?? theme.tool,
                    theme: theme,
                    metrics: metrics,
                    state: state,
                    corners: widget.corners,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _TransportBtnPainter extends CustomPainter {
  const _TransportBtnPainter({
    required this.icon,
    required this.wcol,
    required this.theme,
    required this.metrics,
    required this.state,
    required this.corners,
  });

  final BuiIconData icon;
  final BuiWidgetColors wcol;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;
  final int corners;

  @override
  void paint(Canvas canvas, Size size) {
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      Offset.zero & size,
      wcol: wcol,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );
    BuiIconPainter.paint(
      canvas,
      icon: icon,
      center: size.center(Offset.zero),
      size: metrics.iconSize,
      themeTextColor: resolved.text,
    );
  }

  @override
  bool shouldRepaint(_TransportBtnPainter oldDelegate) =>
      oldDelegate.icon != icon ||
      oldDelegate.state != state ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.corners != corners;
}

class _TimelineScrubberBar extends StatefulWidget {
  const _TimelineScrubberBar({
    required this.progress,
    required this.timecodeLabel,
    required this.onScrubStart,
    required this.onScrubUpdate,
    required this.onScrubEnd,
  });

  final double progress;
  final String timecodeLabel;
  final ValueChanged<double> onScrubStart;
  final ValueChanged<double> onScrubUpdate;
  final VoidCallback onScrubEnd;

  @override
  State<_TimelineScrubberBar> createState() => _TimelineScrubberBarState();
}

class _TimelineScrubberBarState extends State<_TimelineScrubberBar> {
  bool _hovered = false;
  bool _scrubbing = false;

  double _fractionForDx(double dx, double width) {
    if (width <= 0) return 0.0;
    return (dx / width).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    var state = BuiWidgetState.none;
    if (_hovered) state |= BuiWidgetState.hovered;
    if (_scrubbing) state |= BuiWidgetState.selected;

    return Semantics(
      slider: true,
      label: 'Timeline Scrubber',
      value: widget.timecodeLabel,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final w = constraints.maxWidth;
          return MouseRegion(
            cursor: SystemMouseCursors.resizeLeftRight,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (PointerDownEvent ev) {
                setState(() => _scrubbing = true);
                widget.onScrubStart(_fractionForDx(ev.localPosition.dx, w));
              },
              onPointerMove: (PointerMoveEvent ev) {
                if (!_scrubbing) return;
                widget.onScrubUpdate(_fractionForDx(ev.localPosition.dx, w));
              },
              onPointerUp: (_) {
                if (_scrubbing) {
                  setState(() => _scrubbing = false);
                  widget.onScrubEnd();
                }
              },
              onPointerCancel: (_) {
                if (_scrubbing) {
                  setState(() => _scrubbing = false);
                  widget.onScrubEnd();
                }
              },
              child: SizedBox(
                height: metrics.unitDouble,
                child: CustomPaint(
                  painter: _TimelineScrubberPainter(
                    progress: widget.progress,
                    timecodeLabel: widget.timecodeLabel,
                    theme: theme,
                    metrics: metrics,
                    state: state,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TimelineScrubberPainter extends CustomPainter {
  const _TimelineScrubberPainter({
    required this.progress,
    required this.timecodeLabel,
    required this.theme,
    required this.metrics,
    required this.state,
  });

  final double progress;
  final String timecodeLabel;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;

  @override
  void paint(Canvas canvas, Size size) {
    final resolved = BuiWidgetPainter.paintSliderWithFill(
      canvas,
      Offset.zero & size,
      factor: progress,
      wcol: theme.numslider,
      theme: theme,
      metrics: metrics,
      state: state,
    );

    // Draw Blender timeline playhead line
    final playheadX =
        (metrics.px + (size.width - metrics.px * 2) * progress.clamp(0.0, 1.0))
            .roundToDouble();
    canvas.drawLine(
      Offset(playheadX, metrics.px),
      Offset(playheadX, size.height - metrics.px),
      Paint()
        ..color = const Color(0xFF6897D6)
        ..strokeWidth = math.max(1.5, 1.5 * metrics.scale),
    );

    BuiTypography.paintText(
      canvas,
      timecodeLabel,
      Rect.fromLTRB(metrics.padX, 0, size.width - metrics.padX, size.height),
      metrics: metrics,
      color: resolved.text,
      align: TextAlign.center,
      shadow: true,
    );
  }

  @override
  bool shouldRepaint(_TimelineScrubberPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.timecodeLabel != timecodeLabel ||
      oldDelegate.state != state ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _MiniVolumeSlider extends StatefulWidget {
  const _MiniVolumeSlider({
    required this.volume,
    required this.corners,
    required this.onChanged,
  });

  final double volume;
  final int corners;
  final ValueChanged<double> onChanged;

  @override
  State<_MiniVolumeSlider> createState() => _MiniVolumeSliderState();
}

class _MiniVolumeSliderState extends State<_MiniVolumeSlider> {
  bool _hovered = false;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    var state = BuiWidgetState.none;
    if (_hovered) state |= BuiWidgetState.hovered;
    if (_dragging) state |= BuiWidgetState.selected;

    return Semantics(
      slider: true,
      label: 'Volume',
      value: '${(widget.volume * 100).round()}%',
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final w = constraints.maxWidth;
          return MouseRegion(
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (PointerDownEvent ev) {
                setState(() => _dragging = true);
                if (w > 0) {
                  widget.onChanged((ev.localPosition.dx / w).clamp(0.0, 1.0));
                }
              },
              onPointerMove: (PointerMoveEvent ev) {
                if (_dragging && w > 0) {
                  widget.onChanged((ev.localPosition.dx / w).clamp(0.0, 1.0));
                }
              },
              onPointerUp: (_) => setState(() => _dragging = false),
              onPointerCancel: (_) => setState(() => _dragging = false),
              child: SizedBox(
                height: metrics.unitDouble,
                child: CustomPaint(
                  painter: _MiniVolPainter(
                    volume: widget.volume,
                    corners: widget.corners,
                    theme: theme,
                    metrics: metrics,
                    state: state,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MiniVolPainter extends CustomPainter {
  const _MiniVolPainter({
    required this.volume,
    required this.corners,
    required this.theme,
    required this.metrics,
    required this.state,
  });

  final double volume;
  final int corners;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final int state;

  @override
  void paint(Canvas canvas, Size size) {
    final resolved = BuiWidgetPainter.paintSliderWithFill(
      canvas,
      Offset.zero & size,
      factor: volume,
      wcol: theme.numslider,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: corners,
    );
    BuiTypography.paintText(
      canvas,
      '${(volume * 100).round()}%',
      Offset.zero & size,
      metrics: metrics,
      color: resolved.text,
      align: TextAlign.center,
      fontSizeOverride: 9.5 * metrics.scale,
    );
  }

  @override
  bool shouldRepaint(_MiniVolPainter oldDelegate) =>
      oldDelegate.volume != volume ||
      oldDelegate.state != state ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

// =============================================================================
// Procedural 60fps Cycles Turntable + SMPTE + Waveform Viewport Painter
// =============================================================================

class _ProceduralTurntablePainter extends CustomPainter {
  const _ProceduralTurntablePainter({
    required this.position,
    required this.duration,
    required this.volume,
    required this.isPlaying,
    required this.animationsEnabled,
    required this.fps,
    required this.title,
    required this.videoSize,
    required this.metrics,
  });

  final Duration position;
  final Duration duration;
  final double volume;
  final bool isPlaying;
  final bool animationsEnabled;
  final double fps;
  final String title;
  final Size videoSize;
  final BuiMetrics metrics;

  static const List<Color> _smpteColors = <Color>[
    Color(0xFFC0C0C0),
    Color(0xFFC0C000),
    Color(0xFF00C0C0),
    Color(0xFF00C000),
    Color(0xFFC000C0),
    Color(0xFFC00000),
    Color(0xFF0000C0),
  ];

  // Octahedron/diamond-subdivided studio crystal vertices
  static const List<(double, double, double)> _verts =
      <(double, double, double)>[
        (0.0, 1.15, 0.0), // 0 top apex
        (0.95, 0.25, 0.0), // 1 upper ring
        (0.0, 0.25, 0.95), // 2
        (-0.95, 0.25, 0.0), // 3
        (0.0, 0.25, -0.95), // 4
        (0.68, -0.55, 0.68), // 5 lower ring
        (-0.68, -0.55, 0.68), // 6
        (-0.68, -0.55, -0.68), // 7
        (0.68, -0.55, -0.68), // 8
        (0.0, -1.05, 0.0), // 9 bottom apex
      ];

  static const List<(int, int, int)> _faces = <(int, int, int)>[
    (0, 1, 2),
    (0, 2, 3),
    (0, 3, 4),
    (0, 4, 1),
    (1, 5, 2),
    (2, 5, 6),
    (2, 6, 3),
    (3, 6, 7),
    (3, 7, 4),
    (4, 7, 8),
    (4, 8, 1),
    (1, 8, 5),
    (9, 5, 8),
    (9, 6, 5),
    (9, 7, 6),
    (9, 8, 7),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Studio gradient backdrop
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Color(0xFF262A30), Color(0xFF141619)],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final durSec = math.max(0.001, duration.inMicroseconds / 1e6);
    final posSec = position.inMicroseconds / 1e6;
    final phase = animationsEnabled ? (posSec / durSec) : 0.12;
    final angle = phase * math.pi * 2.0;
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);

    final cx = size.width * 0.5;
    final cy = size.height * 0.49;
    final scale3d = size.height * 0.25;

    Offset project(double x, double y, double z) {
      final rx = x * cosA - z * sinA;
      final rz = x * sinA + z * cosA;
      const tilt = 0.34;
      final ry = y * math.cos(tilt) - rz * math.sin(tilt);
      final tz = y * math.sin(tilt) + rz * math.cos(tilt) + 4.2;
      final persp = 3.6 / math.max(0.8, tz);
      return Offset(cx + rx * scale3d * persp, cy - ry * scale3d * persp);
    }

    // 1. Perspective turntable floor grid
    final gridPaint = Paint()
      ..color = const Color(0xFF343941)
      ..strokeWidth = 1.0;
    for (var g = -4; g <= 4; g++) {
      final t = g * 0.45;
      canvas.drawLine(
        project(t, -1.05, -1.8),
        project(t, -1.05, 1.8),
        g == 0
            ? (Paint()
                ..color = const Color(0xFF4E8C3A)
                ..strokeWidth = 1.3)
            : gridPaint,
      );
      canvas.drawLine(
        project(-1.8, -1.05, t),
        project(1.8, -1.05, t),
        g == 0
            ? (Paint()
                ..color = const Color(0xFFA84242)
                ..strokeWidth = 1.3)
            : gridPaint,
      );
    }

    // 2. Painter's-algorithm shaded 3D mesh faces
    final transformed = <(double, double, double, Offset)>[];
    for (final v in _verts) {
      final rx = v.$1 * cosA - v.$3 * sinA;
      final rz = v.$1 * sinA + v.$3 * cosA;
      const tilt = 0.34;
      final ry = v.$2 * math.cos(tilt) - rz * math.sin(tilt);
      final tz = v.$2 * math.sin(tilt) + rz * math.cos(tilt) + 4.2;
      final persp = 3.6 / math.max(0.8, tz);
      transformed.add((
        rx,
        ry,
        tz,
        Offset(cx + rx * scale3d * persp, cy - ry * scale3d * persp),
      ));
    }

    final sortedFaces = List<(int, int, int)>.of(_faces)
      ..sort((a, b) {
        final za =
            transformed[a.$1].$3 + transformed[a.$2].$3 + transformed[a.$3].$3;
        final zb =
            transformed[b.$1].$3 + transformed[b.$2].$3 + transformed[b.$3].$3;
        return zb.compareTo(za);
      });

    final wirePaint = Paint()
      ..color = const Color(0x66E59849)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final f in sortedFaces) {
      final va = transformed[f.$1];
      final vb = transformed[f.$2];
      final vc = transformed[f.$3];

      // Screen-space / view-space normal lighting
      final ux = vb.$1 - va.$1;
      final uy = vb.$2 - va.$2;
      final uz = vb.$3 - va.$3;
      final vx = vc.$1 - va.$1;
      final vy = vc.$2 - va.$2;
      final vz = vc.$3 - va.$3;
      var nx = uy * vz - uz * vy;
      var ny = uz * vx - ux * vz;
      var nz = ux * vy - uy * vx;
      final len = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (len > 1e-6) {
        nx /= len;
        ny /= len;
        nz /= len;
      }

      // Studio key + cool rim lighting
      final keyDot = math.max(0.0, nx * 0.52 + ny * 0.68 - nz * 0.51);
      final rimDot = math.max(0.0, -nx * 0.65 + ny * 0.25 + nz * 0.70);
      final r = (0.18 + keyDot * 0.52 + rimDot * 0.12).clamp(0.0, 1.0);
      final g = (0.22 + keyDot * 0.50 + rimDot * 0.22).clamp(0.0, 1.0);
      final b = (0.28 + keyDot * 0.48 + rimDot * 0.36).clamp(0.0, 1.0);

      final path = Path()
        ..moveTo(va.$4.dx, va.$4.dy)
        ..lineTo(vb.$4.dx, vb.$4.dy)
        ..lineTo(vc.$4.dx, vc.$4.dy)
        ..close();

      canvas.drawPath(
        path,
        Paint()..color = Color.from(alpha: 0.94, red: r, green: g, blue: b),
      );
      canvas.drawPath(path, wirePaint);
    }

    // 3. Bottom-left SMPTE reference swatch strip
    const barW = 14.0;
    const barH = 18.0;
    const smpteLeft = 14.0;
    final smpteTop = size.height - barH - 12.0;
    for (var i = 0; i < _smpteColors.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(smpteLeft + i * barW, smpteTop, barW, barH),
        Paint()..color = _smpteColors[i],
      );
    }

    // 4. Bottom-right audio waveform / VU bars
    const waveBars = 20;
    const waveBarW = 4.0;
    const waveGap = 2.5;
    final waveRight = size.width - 14.0;
    final waveBottom = size.height - 12.0;
    for (var i = 0; i < waveBars; i++) {
      final freq = (i + 1) * 0.85;
      final amp = animationsEnabled
          ? (0.35 +
                0.65 *
                    (0.5 + 0.5 * math.sin(posSec * 9.0 + freq)) *
                    (0.5 + 0.5 * math.cos(posSec * 4.3 - i * 0.4)))
          : (0.25 + 0.5 * ((i * 7) % 5) / 5.0);
      final h = math.max(2.0, 24.0 * amp * volume);
      final x = waveRight - (waveBars - i) * (waveBarW + waveGap);
      final col = h > 18.0 ? const Color(0xFFE68A2E) : const Color(0xFF4CA66B);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, waveBottom - h, waveBarW, h),
          const Radius.circular(1.5),
        ),
        Paint()..color = col,
      );
    }

    // 5. Top Blender Render Stamp Metadata Overlay
    final effectiveFps = (fps.isFinite && fps > 0.0) ? fps : 60.0;
    final frameNum = (posSec * effectiveFps).floor() + 1;
    final totalFrames = math.max(1, (durSec * effectiveFps).round());
    final stampBg = Rect.fromLTWH(0, 0, size.width, 24.0);
    canvas.drawRect(stampBg, Paint()..color = const Color(0x990D0E10));

    final stampMetrics = BuiMetrics(scale: 1.0);
    BuiTypography.paintText(
      canvas,
      '$title  |  ${videoSize.width.round()}×${videoSize.height.round()}  ${effectiveFps.toStringAsFixed(0)} fps',
      const Rect.fromLTWH(12, 0, 380, 24),
      metrics: stampMetrics,
      color: const Color(0xFFD8D8D8),
    );
    BuiTypography.paintText(
      canvas,
      'Fra:$frameNum / $totalFrames ${isPlaying ? "▶" : "❚❚"}',
      Rect.fromLTWH(size.width - 210, 0, 198, 24),
      metrics: stampMetrics,
      color: const Color(0xFF8AB4F8),
      align: TextAlign.right,
    );
  }

  @override
  bool shouldRepaint(_ProceduralTurntablePainter oldDelegate) =>
      oldDelegate.position != position ||
      oldDelegate.duration != duration ||
      oldDelegate.volume != volume ||
      oldDelegate.isPlaying != isPlaying ||
      oldDelegate.animationsEnabled != animationsEnabled;
}
