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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'bui_video_source_stub.dart'
    if (dart.library.io) 'bui_video_source_io.dart'
    as video_source;

/// Hardware-accelerated `video_player` controller for [BuiVideo] driving
/// [VideoPlayerPlatform.instance] directly so all registered federated backends
/// (`video_player_avfoundation` on macOS/iOS via SwiftPM,
/// `video_player_android`, `video_player_web`, and `video_player_win` via
/// Windows Media Foundation) work cleanly across all 6 platforms and WebAssembly
/// (Wasm) without unconditional `dart:io` imports.
///
/// Automatically falls back to [BuiProceduralVideoController] whenever native
/// playback is unavailable (e.g., Linux desktop without a custom
/// `VideoPlayerPlatform`, headless CI tests, or unsupported codecs).
class BuiVideoPlayerController extends BuiVideoController {
  /// Creates a [BuiVideoPlayerController].
  ///
  /// When [source] is provided, immediately attempts to open and initialize it
  /// through [VideoPlayerPlatform.instance]; otherwise activates the built-in
  /// [BuiProceduralVideoController] preview until [open] or [openAsset] is
  /// called.
  BuiVideoPlayerController({
    String? source,
    bool autoPlay = false,
    bool looping = false,
    double initialVolume = 0.8,
    this._fallbackDuration = const Duration(seconds: 12),
    Size fallbackVideoSize = const Size(1920, 1080),
    this._fallbackTitle = 'Cycles Turntable Preview',
    this._fallbackFps = 60.0,
    @visibleForTesting VideoPlayerPlatform? platform,
  }) : _fallbackVideoSize = fallbackVideoSize,
       _platformOverride = platform,
       _isLooping = looping,
       _volume = initialVolume.isFinite ? initialVolume.clamp(0.0, 1.0) : 0.8,
       _preMuteVolume = (initialVolume.isFinite && initialVolume > 0.0001)
           ? initialVolume.clamp(0.0, 1.0)
           : 0.8,
       _isMuted = !initialVolume.isFinite || initialVolume <= 0.0001,
       _videoSize = fallbackVideoSize {
    final trimmed = source?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      unawaited(open(trimmed, play: autoPlay));
    } else {
      _activateProceduralFallback(
        autoPlay: autoPlay,
        looping: _isLooping,
        initialVolume: _volume,
      );
    }
  }

  static final Expando<Future<void>> _platformInitFutures =
      Expando<Future<void>>('buiVideoPlayerPlatformInitFuture');

  final Duration _fallbackDuration;
  final Size _fallbackVideoSize;
  final String _fallbackTitle;
  final double _fallbackFps;
  final VideoPlayerPlatform? _platformOverride;

  VideoPlayerPlatform get _platform =>
      _platformOverride ?? VideoPlayerPlatform.instance;

  int? _playerId;
  StreamSubscription<VideoEvent>? _eventSub;
  int? _pendingPlayerId;
  StreamSubscription<VideoEvent>? _pendingEventSub;
  Completer<VideoEvent>? _pendingInitCompleter;
  VideoPlayerPlatform? _pendingPlatform;
  Timer? _positionTimer;
  BuiProceduralVideoController? _fallback;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  bool _isLooping;
  double _volume;
  double _preMuteVolume;
  bool _isMuted;
  Size _videoSize;
  int _rotationCorrection = 0;
  bool _isInitialized = false;
  String? _currentSource;
  String? _lastError;
  bool _disposed = false;
  int _openGeneration = 0;

  /// Whether playback is currently handled by the pure-Flutter
  /// [BuiProceduralVideoController] fallback.
  bool get isUsingFallback => _fallback != null;

  /// Sanitized last playback error message, if any.
  String? get lastError => _lastError;

  /// The most recently requested media source URI, asset path, or local file
  /// path, if any.
  String? get currentSource => _currentSource;

  /// Whether an underlying native [VideoPlayerPlatform] player is initialized
  /// and actively driving playback (not using the procedural fallback).
  bool get isInitialized =>
      _fallback == null && _playerId != null && _isInitialized;

  /// Active platform player/texture identifier when native playback is active,
  /// or `null` when using the procedural fallback.
  int? get playerId => _fallback == null ? _playerId : null;

  /// Clockwise rotation correction in degrees reported by the platform backend.
  int get rotationCorrection => _fallback == null ? _rotationCorrection : 0;

  /// Whether audio output is currently muted.
  bool get isMuted => _isMuted || volume <= 0.0001;

  @override
  Duration get position => _fallback != null ? _fallback!.position : _position;

  @override
  Duration get duration => _fallback != null ? _fallback!.duration : _duration;

  @override
  bool get isPlaying => _fallback != null ? _fallback!.isPlaying : _isPlaying;

  @override
  bool get isLooping => _fallback != null ? _fallback!.isLooping : _isLooping;

  @override
  double get volume => _fallback != null ? _fallback!.volume : _volume;

  @override
  Size get videoSize => _fallback != null ? _fallback!.videoSize : _videoSize;

  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F]');

  static bool _isValidSource(String trimmed) =>
      trimmed.isNotEmpty && !_controlChars.hasMatch(trimmed);

  Future<void> _ensurePlatformInitialized(VideoPlayerPlatform platform) {
    final existing = _platformInitFutures[platform];
    if (existing != null) return existing;
    late final Future<void> initFuture;
    initFuture = () async {
      try {
        await platform.init();
      } catch (_) {
        if (identical(_platformInitFutures[platform], initFuture)) {
          _platformInitFutures[platform] = null;
        }
        rethrow;
      }
    }();
    _platformInitFutures[platform] = initFuture;
    return initFuture;
  }

  void _clearPendingOpenState() {
    _pendingPlayerId = null;
    _pendingEventSub = null;
    _pendingPlatform = null;
    _pendingInitCompleter = null;
  }

  void _cancelPendingOpen() {
    final pendingId = _pendingPlayerId;
    final pendingSub = _pendingEventSub;
    final pendingPlatform = _pendingPlatform;
    final pendingCompleter = _pendingInitCompleter;
    _clearPendingOpenState();
    if (pendingCompleter != null && !pendingCompleter.isCompleted) {
      pendingCompleter.completeError(const _OpenCancelledException());
    }
    if (pendingId != null || pendingSub != null) {
      unawaited(
        _safeDisposePlayer(pendingPlatform ?? _platform, pendingId, pendingSub),
      );
    }
  }

  Future<void> _disposePendingIfOwned(
    VideoPlayerPlatform platform,
    int? playerId,
    StreamSubscription<VideoEvent>? eventSub,
  ) async {
    if (playerId != null && _pendingPlayerId == playerId) {
      _clearPendingOpenState();
      await _safeDisposePlayer(platform, playerId, eventSub);
    }
  }

  void _activateProceduralFallback({
    required bool autoPlay,
    required bool looping,
    required double initialVolume,
  }) {
    if (_disposed) return;
    _stopPositionTimer();
    if (_fallback != null) {
      unawaited(_fallback!.setLooping(looping));
      unawaited(_fallback!.setVolume(initialVolume));
      if (autoPlay) {
        unawaited(_fallback!.play());
      }
      return;
    }
    final fb = BuiProceduralVideoController(
      duration: _fallbackDuration,
      videoSize: _fallbackVideoSize,
      title: _fallbackTitle,
      fps: _fallbackFps,
      autoPlay: autoPlay,
      looping: looping,
      initialVolume: initialVolume,
    );
    fb.addListener(_onFallbackChanged);
    _fallback = fb;
  }

  void _disposeFallback() {
    final fb = _fallback;
    _fallback = null;
    if (fb != null) {
      fb.removeListener(_onFallbackChanged);
      fb.dispose();
    }
  }

  void _onFallbackChanged() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _startPositionTimer() {
    _positionTimer?.cancel();
    if (_disposed || _fallback != null || _playerId == null || !_isPlaying) {
      return;
    }
    _positionTimer = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => unawaited(_pollPosition()),
    );
  }

  void _stopPositionTimer() {
    _positionTimer?.cancel();
    _positionTimer = null;
  }

  Future<void> _pollPosition() async {
    final id = _playerId;
    if (_disposed || _fallback != null || id == null || !_isPlaying) {
      _stopPositionTimer();
      return;
    }
    try {
      final pos = await _platform.getPosition(id);
      if (_disposed || _playerId != id || _fallback != null) return;
      final clamped = pos < Duration.zero ? Duration.zero : pos;
      if (clamped != _position) {
        _position = clamped;
        notifyListeners();
      }
    } catch (_) {
      // Ignore transient polling failures during teardown.
    }
  }

  Future<void> _safeDisposePlayer(
    VideoPlayerPlatform platform,
    int? playerId,
    StreamSubscription<VideoEvent>? eventSub,
  ) async {
    if (eventSub != null) {
      try {
        unawaited(eventSub.cancel());
      } catch (_) {
        // Ignore stream cancellation errors.
      }
    }
    if (playerId != null) {
      try {
        await platform.dispose(playerId);
      } catch (_) {
        // Ignore disposal errors when native platform channels are absent.
      }
    }
  }

  /// Opens a network URI (`http://`, `https://`, `blob:`, `data:`), bundled
  /// asset (`asset:path/to/clip.mp4`), or local OS file path (native IO
  /// targets only).
  ///
  /// Rejects empty strings, null bytes (`\x00`), and ASCII control characters.
  /// If the host platform lacks a `video_player` backend or initialization
  /// fails, falls back seamlessly to [BuiProceduralVideoController].
  Future<void> open(String source, {bool play = true}) async {
    if (_disposed) return;
    final trimmed = source.trim();
    if (!_isValidSource(trimmed)) {
      _lastError = 'Invalid media resource';
      notifyListeners();
      return;
    }
    await _openDataSource(
      sourceLabel: trimmed,
      play: play,
      buildDataSource: () => video_source.createVideoDataSource(trimmed),
    );
  }

  /// Opens a bundled Flutter asset video (e.g. `'assets/clips/turntable.mp4'`).
  ///
  /// Falls back seamlessly to [BuiProceduralVideoController] if the host
  /// platform lacks a `video_player` implementation or initialization fails.
  Future<void> openAsset(
    String assetPath, {
    String? package,
    bool play = true,
  }) async {
    if (_disposed) return;
    final trimmed = assetPath.trim();
    if (!_isValidSource(trimmed)) {
      _lastError = 'Invalid media resource';
      notifyListeners();
      return;
    }
    final sanitizedPackage = package?.trim();
    if (sanitizedPackage != null && !_isValidSource(sanitizedPackage)) {
      _lastError = 'Invalid media resource';
      notifyListeners();
      return;
    }
    await _openDataSource(
      sourceLabel: 'asset:$trimmed',
      play: play,
      buildDataSource: () => DataSource(
        sourceType: DataSourceType.asset,
        asset: trimmed,
        package: sanitizedPackage,
      ),
    );
  }

  Future<void> _openDataSource({
    required String sourceLabel,
    required bool play,
    required DataSource Function() buildDataSource,
  }) async {
    final generation = ++_openGeneration;
    _cancelPendingOpen();
    final platform = _platform;
    _currentSource = sourceLabel;
    _lastError = null;

    int? createdPlayerId;
    StreamSubscription<VideoEvent>? createdSub;
    try {
      final dataSource = buildDataSource();
      await _ensurePlatformInitialized(platform);
      if (_disposed || generation != _openGeneration) return;

      createdPlayerId = await platform.createWithOptions(
        VideoCreationOptions(
          dataSource: dataSource,
          viewType: VideoViewType.textureView,
        ),
      );
      if (createdPlayerId == null) {
        throw PlatformException(
          code: 'CREATE_FAILED',
          message: 'VideoPlayerPlatform returned a null playerId',
        );
      }
      if (_disposed || generation != _openGeneration) {
        await _safeDisposePlayer(platform, createdPlayerId, null);
        return;
      }

      final initCompleter = Completer<VideoEvent>();
      final activeId = createdPlayerId;
      _pendingPlatform = platform;
      _pendingPlayerId = activeId;
      _pendingInitCompleter = initCompleter;

      createdSub = platform
          .videoEventsFor(activeId)
          .listen(
            (VideoEvent event) {
              if (!initCompleter.isCompleted &&
                  event.eventType == VideoEventType.initialized) {
                if (event.duration == null) {
                  initCompleter.completeError(
                    PlatformException(
                      code: 'INIT_FAILED',
                      message: 'Video initialized without duration metadata',
                    ),
                  );
                } else {
                  initCompleter.complete(event);
                }
                return;
              }
              _handleLiveVideoEvent(activeId, event);
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!initCompleter.isCompleted) {
                initCompleter.completeError(error, stackTrace);
              } else {
                _handleLivePlaybackError(activeId);
              }
            },
            onDone: () {
              if (!initCompleter.isCompleted) {
                initCompleter.completeError(
                  PlatformException(
                    code: 'INIT_CLOSED',
                    message: 'Video event stream closed before initialization',
                  ),
                );
              }
            },
          );
      _pendingEventSub = createdSub;

      final initEvent = await initCompleter.future;
      if (_disposed || generation != _openGeneration) {
        await _disposePendingIfOwned(platform, activeId, createdSub);
        return;
      }

      final effectiveVolume = _isMuted ? 0.0 : _volume;
      await platform.setLooping(activeId, _isLooping);
      if (_disposed || generation != _openGeneration) {
        await _disposePendingIfOwned(platform, activeId, createdSub);
        return;
      }
      await platform.setVolume(activeId, effectiveVolume);
      if (_disposed || generation != _openGeneration) {
        await _disposePendingIfOwned(platform, activeId, createdSub);
        return;
      }
      if (play) {
        await platform.play(activeId);
      }

      if (_disposed || generation != _openGeneration) {
        await _disposePendingIfOwned(platform, activeId, createdSub);
        return;
      }

      final previousId = _playerId;
      final previousSub = _eventSub;
      _clearPendingOpenState();
      _stopPositionTimer();
      _disposeFallback();

      _playerId = activeId;
      _eventSub = createdSub;
      _isInitialized = true;
      _isPlaying = play;
      _position = Duration.zero;
      _duration = initEvent.duration ?? Duration.zero;
      _rotationCorrection = initEvent.rotationCorrection ?? 0;
      final eventSize = initEvent.size;
      if (eventSize != null && eventSize.width > 0 && eventSize.height > 0) {
        _videoSize = eventSize;
      }

      if (play) {
        _startPositionTimer();
      }

      await _safeDisposePlayer(platform, previousId, previousSub);
      if (!_disposed) {
        notifyListeners();
      }
    } on _OpenCancelledException {
      return;
    } on MissingPluginException {
      final ownsPending =
          createdPlayerId != null && _pendingPlayerId == createdPlayerId;
      if (ownsPending) _clearPendingOpenState();
      await _handleOpenFailure(
        platform,
        ownsPending ? createdPlayerId : null,
        ownsPending ? createdSub : null,
        generation: generation,
        play: play,
        message: 'Native video playback is unavailable on this platform',
      );
    } on UnimplementedError {
      final ownsPending =
          createdPlayerId != null && _pendingPlayerId == createdPlayerId;
      if (ownsPending) _clearPendingOpenState();
      await _handleOpenFailure(
        platform,
        ownsPending ? createdPlayerId : null,
        ownsPending ? createdSub : null,
        generation: generation,
        play: play,
        message: 'Native video playback is unimplemented on this platform',
      );
    } on UnsupportedError {
      final ownsPending =
          createdPlayerId != null && _pendingPlayerId == createdPlayerId;
      if (ownsPending) _clearPendingOpenState();
      await _handleOpenFailure(
        platform,
        ownsPending ? createdPlayerId : null,
        ownsPending ? createdSub : null,
        generation: generation,
        play: play,
        message: 'Media source is unsupported on this platform',
      );
    } on PlatformException {
      final ownsPending =
          createdPlayerId != null && _pendingPlayerId == createdPlayerId;
      if (ownsPending) _clearPendingOpenState();
      await _handleOpenFailure(
        platform,
        ownsPending ? createdPlayerId : null,
        ownsPending ? createdSub : null,
        generation: generation,
        play: play,
        message: 'Unable to open media source',
      );
    } catch (_) {
      final ownsPending =
          createdPlayerId != null && _pendingPlayerId == createdPlayerId;
      if (ownsPending) _clearPendingOpenState();
      await _handleOpenFailure(
        platform,
        ownsPending ? createdPlayerId : null,
        ownsPending ? createdSub : null,
        generation: generation,
        play: play,
        message: 'Unable to open media source',
      );
    }
  }

  void _handleLiveVideoEvent(int activeId, VideoEvent event) {
    if (_disposed || _playerId != activeId || _fallback != null) return;
    switch (event.eventType) {
      case VideoEventType.completed:
        _isPlaying = false;
        _position = _duration;
        _stopPositionTimer();
        notifyListeners();
      case VideoEventType.isPlayingStateUpdate:
        final nextPlaying = event.isPlaying;
        if (nextPlaying != null && nextPlaying != _isPlaying) {
          _isPlaying = nextPlaying;
          if (_isPlaying) {
            _startPositionTimer();
          } else {
            _stopPositionTimer();
          }
          notifyListeners();
        }
      case VideoEventType.initialized:
      case VideoEventType.bufferingUpdate:
      case VideoEventType.bufferingStart:
      case VideoEventType.bufferingEnd:
      case VideoEventType.unknown:
        break;
    }
  }

  void _handleLivePlaybackError(int activeId) {
    if (_disposed || _playerId != activeId || _fallback != null) return;
    _lastError = 'Media playback error';
    _isInitialized = false;
    _isPlaying = false;
    _stopPositionTimer();

    final staleId = _playerId;
    final staleSub = _eventSub;
    _playerId = null;
    _eventSub = null;
    unawaited(_safeDisposePlayer(_platform, staleId, staleSub));

    _activateProceduralFallback(
      autoPlay: false,
      looping: _isLooping,
      initialVolume: _isMuted ? 0.0 : _volume,
    );
    notifyListeners();
  }

  Future<void> _handleOpenFailure(
    VideoPlayerPlatform platform,
    int? failedPlayerId,
    StreamSubscription<VideoEvent>? failedSub, {
    required int generation,
    required bool play,
    required String message,
  }) async {
    await _safeDisposePlayer(platform, failedPlayerId, failedSub);
    if (_disposed || generation != _openGeneration) return;

    final previousId = _playerId;
    final previousSub = _eventSub;
    _playerId = null;
    _eventSub = null;
    _stopPositionTimer();
    unawaited(_safeDisposePlayer(platform, previousId, previousSub));

    _isInitialized = false;
    _isPlaying = false;
    _rotationCorrection = 0;
    _lastError = message;

    _activateProceduralFallback(
      autoPlay: false,
      looping: _isLooping,
      initialVolume: _isMuted ? 0.0 : _volume,
    );
    final fb = _fallback;
    if (fb == null) return;
    await fb.seekTo(Duration.zero);
    if (_disposed ||
        generation != _openGeneration ||
        !identical(_fallback, fb)) {
      return;
    }
    if (play) {
      await fb.play();
    } else {
      await fb.pause();
    }
    if (!_disposed &&
        generation == _openGeneration &&
        identical(_fallback, fb)) {
      notifyListeners();
    }
  }

  @override
  Future<void> play() async {
    if (_disposed) return;
    final fb = _fallback;
    if (fb != null) {
      await fb.play();
      return;
    }
    final id = _playerId;
    if (id == null) {
      _activateProceduralFallback(
        autoPlay: true,
        looping: _isLooping,
        initialVolume: _isMuted ? 0.0 : _volume,
      );
      if (!_disposed) notifyListeners();
      return;
    }
    try {
      await _platform.play(id);
      if (_disposed || _playerId != id) return;
      _isPlaying = true;
      _startPositionTimer();
      notifyListeners();
    } catch (_) {
      if (_disposed || _playerId != id) return;
      final staleId = _playerId;
      final staleSub = _eventSub;
      _playerId = null;
      _eventSub = null;
      _isInitialized = false;
      _isPlaying = false;
      _rotationCorrection = 0;
      _stopPositionTimer();
      unawaited(_safeDisposePlayer(_platform, staleId, staleSub));
      _lastError = 'Unable to start video playback';
      _activateProceduralFallback(
        autoPlay: true,
        looping: _isLooping,
        initialVolume: _isMuted ? 0.0 : _volume,
      );
      if (!_disposed) notifyListeners();
    }
  }

  @override
  Future<void> pause() async {
    if (_disposed) return;
    final fb = _fallback;
    if (fb != null) {
      await fb.pause();
      return;
    }
    final id = _playerId;
    if (id == null) return;
    try {
      await _platform.pause(id);
      if (_disposed || _playerId != id) return;
      _isPlaying = false;
      _stopPositionTimer();
      notifyListeners();
    } catch (_) {
      // Ignore pause errors on torn-down native handles.
    }
  }

  /// Convenience alias for [seekTo].
  Future<void> seek(Duration position) => seekTo(position);

  @override
  Future<void> seekTo(Duration position) async {
    if (_disposed) return;
    final clamped = position < Duration.zero ? Duration.zero : position;
    final fb = _fallback;
    if (fb != null) {
      await fb.seekTo(clamped);
      return;
    }
    final id = _playerId;
    if (id == null) return;
    try {
      await _platform.seekTo(id, clamped);
      if (_disposed || _playerId != id) return;
      _position = clamped;
      notifyListeners();
    } catch (_) {
      // Ignore transient seek failures prior to initialization.
    }
  }

  @override
  Future<void> setLooping(bool loop) async {
    if (_disposed) return;
    _isLooping = loop;
    final fb = _fallback;
    if (fb != null) {
      await fb.setLooping(loop);
      return;
    }
    final id = _playerId;
    if (id == null) {
      notifyListeners();
      return;
    }
    try {
      await _platform.setLooping(id, loop);
      if (_disposed || _playerId != id) return;
      notifyListeners();
    } catch (_) {
      if (_disposed || _playerId != id) return;
      notifyListeners();
    }
  }

  @override
  Future<void> setVolume(double vol) async {
    if (_disposed) return;
    final clamped = vol.isFinite ? vol.clamp(0.0, 1.0) : 0.0;
    _volume = clamped;
    if (clamped > 0.0001) {
      _preMuteVolume = clamped;
      _isMuted = false;
    } else {
      _isMuted = true;
    }
    final fb = _fallback;
    if (fb != null) {
      await fb.setVolume(clamped);
      return;
    }
    final id = _playerId;
    if (id == null) {
      notifyListeners();
      return;
    }
    try {
      await _platform.setVolume(id, clamped);
      if (_disposed || _playerId != id) return;
      notifyListeners();
    } catch (_) {
      if (_disposed || _playerId != id) return;
      notifyListeners();
    }
  }

  /// Mutes or unmutes audio output, restoring the previous non-zero volume when
  /// unmuting.
  Future<void> setMuted(bool muted) async {
    if (_disposed) return;
    final double targetVolume;
    if (muted) {
      if (_volume > 0.0001) {
        _preMuteVolume = _volume;
      }
      _isMuted = true;
      targetVolume = 0.0;
    } else {
      _isMuted = false;
      targetVolume = _preMuteVolume > 0.0001 ? _preMuteVolume : 0.8;
    }
    _volume = targetVolume;
    final fb = _fallback;
    if (fb != null) {
      await fb.setVolume(targetVolume);
      return;
    }
    final id = _playerId;
    if (id == null) {
      notifyListeners();
      return;
    }
    try {
      await _platform.setVolume(id, targetVolume);
      if (_disposed || _playerId != id) return;
      notifyListeners();
    } catch (_) {
      if (_disposed || _playerId != id) return;
      notifyListeners();
    }
  }

  /// Builds the live video surface (convenience alias for [buildViewport]).
  Widget buildSurface(BuildContext context, {BoxFit fit = BoxFit.contain}) =>
      buildViewport(context, fit);

  @override
  Widget buildViewport(BuildContext context, BoxFit fit) {
    if (_disposed) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: this,
      builder: (BuildContext context, _) {
        if (_disposed) return const SizedBox.shrink();
        final fb = _fallback;
        if (fb != null) {
          return fb.buildViewport(context, fit);
        }
        final activeId = _playerId;
        if (activeId == null || !isInitialized) {
          return const ColoredBox(color: Color(0xFF111111));
        }

        final size = _videoSize;
        final rawAspect = (size.width > 0 && size.height > 0)
            ? size.width / size.height
            : (16.0 / 9.0);
        final aspectRatio = (rawAspect.isFinite && rawAspect > 0)
            ? rawAspect
            : (16.0 / 9.0);
        final renderWidth = size.width > 0 ? size.width : 640.0;
        final renderHeight = renderWidth / aspectRatio;

        Widget view = _platform.buildViewWithOptions(
          VideoViewOptions(playerId: activeId),
        );
        if (_rotationCorrection != 0 && _rotationCorrection % 90 == 0) {
          view = RotatedBox(
            quarterTurns: _rotationCorrection ~/ 90,
            child: view,
          );
        }

        return FittedBox(
          fit: fit,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: renderWidth,
            height: renderHeight,
            child: AspectRatio(aspectRatio: aspectRatio, child: view),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _openGeneration++;
    _stopPositionTimer();
    _disposeFallback();
    _cancelPendingOpen();

    final staleId = _playerId;
    final staleSub = _eventSub;
    _playerId = null;
    _eventSub = null;
    if (staleId != null || staleSub != null) {
      unawaited(_safeDisposePlayer(_platform, staleId, staleSub));
    }
    super.dispose();
  }
}

class _OpenCancelledException implements Exception {
  const _OpenCancelledException();
}
