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
import 'package:flutter_bui_media/flutter_bui_media.dart';
import 'package:flutter_bui_media/src/bui_video_source_io.dart'
    as io_source_helper;
import 'package:flutter_bui_media/src/bui_video_source_stub.dart'
    as stub_source_helper;
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _FakePlatformVideoView extends StatelessWidget {
  const _FakePlatformVideoView({required this.playerId});

  final int playerId;

  @override
  Widget build(BuildContext context) =>
      ColoredBox(key: ValueKey<int>(playerId), color: const Color(0xFF000000));
}

class _FakeVideoPlayerPlatform extends VideoPlayerPlatform {
  _FakeVideoPlayerPlatform({
    this.initError,
    this.initCompleter,
    this.createError,
    this.createCompleter,
    this.onCreateStarted,
    this.onEventsListened,
    this.emitInitializedEvent = true,
    this.disposeCompleter,
    this.rotationCorrection = 0,
  });

  Object? initError;
  Completer<void>? initCompleter;
  Object? createError;
  Completer<void>? createCompleter;
  final VoidCallback? onCreateStarted;
  final void Function(int playerId)? onEventsListened;
  bool emitInitializedEvent;
  Object? playError;
  Completer<void>? playCompleter;
  Completer<void>? pauseCompleter;
  Completer<void>? seekCompleter;
  Completer<void>? setLoopingCompleter;
  Completer<void>? setVolumeCompleter;
  Completer<void>? disposeCompleter;
  Size videoSize = const Size(1280, 720);
  int rotationCorrection;

  int _nextId = 1;
  int initCalls = 0;
  int cancelledSubscriptions = 0;
  final List<DataSource> createdDataSources = <DataSource>[];
  final Map<int, StreamController<VideoEvent>> _eventControllers =
      <int, StreamController<VideoEvent>>{};
  final Set<int> disposedPlayerIds = <int>{};
  int playCalls = 0;
  int pauseCalls = 0;
  Duration lastPosition = Duration.zero;
  double? lastVolume;
  bool? lastLooping;

  @override
  Future<void> init() async {
    initCalls++;
    final completer = initCompleter;
    if (completer != null) {
      await completer.future;
    }
    if (initError != null) {
      throw initError!;
    }
  }

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    createdDataSources.add(options.dataSource);
    onCreateStarted?.call();
    if (createCompleter != null) {
      await createCompleter!.future;
    }
    if (createError != null) {
      throw createError!;
    }
    final id = _nextId++;
    final sizeSnapshot = videoSize;
    final rotSnapshot = rotationCorrection;
    final shouldEmitInit = emitInitializedEvent;
    // Closed in dispose() when the player is torn down.
    // ignore: close_sinks
    late final StreamController<VideoEvent> controller;
    controller = StreamController<VideoEvent>.broadcast(
      onListen: () {
        onEventsListened?.call(id);
        if (!shouldEmitInit) return;
        scheduleMicrotask(() {
          if (!controller.isClosed) {
            controller.add(
              VideoEvent(
                eventType: VideoEventType.initialized,
                duration: const Duration(seconds: 15),
                size: sizeSnapshot,
                rotationCorrection: rotSnapshot,
              ),
            );
          }
        });
      },
      onCancel: () {
        cancelledSubscriptions++;
      },
    );
    _eventControllers[id] = controller;
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) =>
      _eventControllers[playerId]!.stream;

  @override
  Future<void> play(int playerId) async {
    playCalls++;
    final completer = playCompleter;
    if (completer != null) {
      await completer.future;
    }
    if (playError != null) {
      throw playError!;
    }
  }

  @override
  Future<void> pause(int playerId) async {
    pauseCalls++;
    final completer = pauseCompleter;
    if (completer != null) {
      await completer.future;
    }
  }

  @override
  Future<void> seekTo(int playerId, Duration position) async {
    final completer = seekCompleter;
    if (completer != null) {
      await completer.future;
    }
    lastPosition = position;
  }

  @override
  Future<Duration> getPosition(int playerId) async => lastPosition;

  @override
  Future<void> setVolume(int playerId, double volume) async {
    final completer = setVolumeCompleter;
    if (completer != null) {
      await completer.future;
    }
    lastVolume = volume;
  }

  @override
  Future<void> setLooping(int playerId, bool looping) async {
    final completer = setLoopingCompleter;
    if (completer != null) {
      await completer.future;
    }
    lastLooping = looping;
  }

  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      _FakePlatformVideoView(playerId: options.playerId);

  @override
  Future<void> dispose(int playerId) async {
    final completer = disposeCompleter;
    if (completer != null) {
      await completer.future;
    }
    disposedPlayerIds.add(playerId);
    final ctrl = _eventControllers.remove(playerId);
    if (ctrl != null && !ctrl.isClosed) {
      unawaited(ctrl.close());
    }
  }

  void emitEvent(int playerId, VideoEvent event) {
    _eventControllers[playerId]?.add(event);
  }

  void emitError(int playerId, Object error) {
    _eventControllers[playerId]?.addError(error);
  }
}

void main() {
  group('Source URI classification & parsing', () {
    test('classifies network, asset, and local file sources', () {
      expect(
        stub_source_helper.classifyVideoSource('https://example.com/clip.mp4'),
        stub_source_helper.BuiVideoSourceKind.network,
      );
      expect(
        stub_source_helper.classifyVideoSource('HTTP://example.com/clip.mp4'),
        stub_source_helper.BuiVideoSourceKind.network,
      );
      expect(
        stub_source_helper.classifyVideoSource('blob:https://example.com/1234'),
        stub_source_helper.BuiVideoSourceKind.network,
      );
      expect(
        stub_source_helper.classifyVideoSource('data:video/mp4;base64,AAAA'),
        stub_source_helper.BuiVideoSourceKind.network,
      );
      expect(
        stub_source_helper.classifyVideoSource(
          'asset:assets/clips/turntable.mp4',
        ),
        stub_source_helper.BuiVideoSourceKind.asset,
      );
      expect(
        stub_source_helper.classifyVideoSource('file:///tmp/demo.mp4'),
        stub_source_helper.BuiVideoSourceKind.file,
      );
      expect(
        stub_source_helper.classifyVideoSource('/tmp/demo.mp4'),
        stub_source_helper.BuiVideoSourceKind.file,
      );
      expect(
        stub_source_helper.stripAssetPrefix('asset:///assets/demo.mp4'),
        'assets/demo.mp4',
      );
      expect(
        stub_source_helper.stripAssetPrefix('asset:assets/demo.mp4'),
        'assets/demo.mp4',
      );
    });

    test('stub factory supports network/asset and rejects local files', () {
      final net = stub_source_helper.createVideoDataSource(
        'https://example.com/demo.mp4',
      );
      expect(net.sourceType, DataSourceType.network);
      expect(net.uri, 'https://example.com/demo.mp4');

      final asset = stub_source_helper.createVideoDataSource(
        'asset:assets/demo.mp4',
      );
      expect(asset.sourceType, DataSourceType.asset);
      expect(asset.asset, 'assets/demo.mp4');

      expect(
        () => stub_source_helper.createVideoDataSource('/tmp/local.mp4'),
        throwsUnsupportedError,
      );
      expect(
        () => stub_source_helper.createVideoDataSource('asset:'),
        throwsFormatException,
      );
    });

    test('native IO factory encodes local paths and file:// URIs', () {
      final local = io_source_helper.createVideoDataSource('/tmp/demo.mp4');
      expect(local.sourceType, DataSourceType.file);
      expect(local.uri, 'file:///tmp/demo.mp4');

      final fileUri = io_source_helper.createVideoDataSource(
        'file:///tmp/clip.mov',
      );
      expect(fileUri.sourceType, DataSourceType.file);
      expect(fileUri.uri, 'file:///tmp/clip.mov');
    });
  });

  group('BuiVideoPlayerController fallback mode', () {
    testWidgets(
      'starts in procedural fallback, rejects invalid sources, and supports transport controls',
      (WidgetTester tester) async {
        final controller = BuiVideoPlayerController(
          fallbackDuration: const Duration(seconds: 10),
          initialVolume: 0.75,
        );
        addTearDown(controller.dispose);

        expect(controller.isUsingFallback, isTrue);
        expect(controller.isInitialized, isFalse);
        expect(controller.playerId, isNull);
        expect(controller.currentSource, isNull);
        expect(controller.volume, closeTo(0.75, 1e-6));
        expect(controller.isMuted, isFalse);

        // Reject null bytes, control chars, and empty strings.
        await controller.open('bad\x00path.mp4');
        expect(controller.lastError, 'Invalid media resource');

        await controller.open('   ');
        expect(controller.lastError, 'Invalid media resource');

        await controller.open('bad\npath.mp4');
        expect(controller.lastError, 'Invalid media resource');

        await controller.openAsset('bad\x00asset.mp4');
        expect(controller.lastError, 'Invalid media resource');

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: SizedBox(
              width: 360,
              height: 220,
              child: BuiVideo(controller: controller),
            ),
          ),
        );

        await controller.play();
        expect(controller.isPlaying, isTrue);
        await tester.pump(const Duration(milliseconds: 100));

        await controller.togglePlayPause();
        expect(controller.isPlaying, isFalse);

        await controller.seek(const Duration(seconds: 4));
        expect(controller.position, const Duration(seconds: 4));

        await controller.seekTo(const Duration(seconds: -5));
        expect(controller.position, Duration.zero);

        await controller.setLooping(true);
        expect(controller.isLooping, isTrue);

        await controller.setMuted(true);
        expect(controller.isMuted, isTrue);
        expect(controller.volume, closeTo(0.0, 1e-6));

        await controller.setMuted(false);
        expect(controller.isMuted, isFalse);
        expect(controller.volume, closeTo(0.75, 1e-6));

        await controller.setVolume(double.nan);
        expect(controller.volume, closeTo(0.0, 1e-6));
        expect(controller.isMuted, isTrue);

        await controller.setVolume(0.4);
        expect(controller.volume, closeTo(0.4, 1e-6));
        expect(controller.isMuted, isFalse);

        expect(tester.takeException(), isNull);
      },
    );

    test(
      'falls back cleanly on UnimplementedError, MissingPluginException, and PlatformException',
      () async {
        // Default placeholder VideoPlayerPlatform.instance throws UnimplementedError.
        final defaultController = BuiVideoPlayerController();
        addTearDown(defaultController.dispose);
        await defaultController.open(
          'https://example.com/default.mp4',
          play: false,
        );
        expect(defaultController.isUsingFallback, isTrue);
        expect(defaultController.lastError, isNotNull);

        final missingController = BuiVideoPlayerController(
          platform: _FakeVideoPlayerPlatform(
            createError: MissingPluginException('No backend'),
          ),
        );
        addTearDown(missingController.dispose);

        await missingController.open(
          'https://example.com/clip.mp4',
          play: false,
        );
        expect(missingController.isUsingFallback, isTrue);
        expect(missingController.isInitialized, isFalse);
        expect(missingController.currentSource, 'https://example.com/clip.mp4');
        expect(missingController.lastError, isNotNull);

        final platformErrController = BuiVideoPlayerController(
          platform: _FakeVideoPlayerPlatform(
            createError: PlatformException(code: 'UNSUPPORTED_CODEC'),
          ),
        );
        addTearDown(platformErrController.dispose);

        await platformErrController.open('/tmp/unsupported.mkv', play: false);
        expect(platformErrController.isUsingFallback, isTrue);
        expect(platformErrController.lastError, 'Unable to open media source');
      },
    );
  });

  group('BuiVideoPlayerController active VideoPlayerPlatform mode', () {
    testWidgets(
      'renders AspectRatio + platform view and forwards transport controls',
      (WidgetTester tester) async {
        final fakePlatform = _FakeVideoPlayerPlatform(rotationCorrection: 90);
        final controller = BuiVideoPlayerController(
          initialVolume: 0.65,
          looping: true,
          platform: fakePlatform,
        );
        addTearDown(controller.dispose);

        await controller.open('https://example.com/turntable.mp4', play: true);

        expect(fakePlatform.initCalls, 1);
        expect(
          fakePlatform.createdDataSources.last.sourceType,
          DataSourceType.network,
        );
        expect(
          fakePlatform.createdDataSources.last.uri,
          'https://example.com/turntable.mp4',
        );
        expect(controller.isUsingFallback, isFalse);
        expect(controller.isInitialized, isTrue);
        expect(controller.playerId, 1);
        expect(controller.rotationCorrection, 90);
        expect(controller.currentSource, 'https://example.com/turntable.mp4');
        expect(controller.lastError, isNull);
        expect(controller.isPlaying, isTrue);
        expect(controller.isLooping, isTrue);
        expect(controller.duration, const Duration(seconds: 15));
        expect(controller.videoSize, const Size(1280, 720));
        expect(fakePlatform.lastVolume, closeTo(0.65, 1e-6));
        expect(fakePlatform.lastLooping, isTrue);

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: SizedBox(
              width: 480,
              height: 270,
              child: Builder(
                builder: (BuildContext context) =>
                    controller.buildSurface(context),
              ),
            ),
          ),
        );

        expect(find.byType(AspectRatio), findsOneWidget);
        expect(find.byType(_FakePlatformVideoView), findsOneWidget);
        expect(find.byType(RotatedBox), findsOneWidget);
        expect(tester.takeException(), isNull);

        await controller.pause();
        expect(controller.isPlaying, isFalse);
        expect(fakePlatform.pauseCalls, 1);

        await controller.togglePlayPause();
        expect(controller.isPlaying, isTrue);
        expect(fakePlatform.playCalls, 2);

        await controller.seek(const Duration(seconds: 6));
        expect(fakePlatform.lastPosition, const Duration(seconds: 6));
        expect(controller.position, const Duration(seconds: 6));

        await controller.setMuted(true);
        expect(controller.isMuted, isTrue);
        expect(fakePlatform.lastVolume, closeTo(0.0, 1e-6));

        await controller.setMuted(false);
        expect(controller.isMuted, isFalse);
        expect(fakePlatform.lastVolume, closeTo(0.65, 1e-6));

        // Open an asset and verify previous player was disposed.
        fakePlatform.videoSize = const Size(1920, 1080);
        fakePlatform.rotationCorrection = 0;
        await controller.openAsset('assets/clips/lookdev.mp4', play: false);
        expect(
          fakePlatform.createdDataSources.last.sourceType,
          DataSourceType.asset,
        );
        expect(
          fakePlatform.createdDataSources.last.asset,
          'assets/clips/lookdev.mp4',
        );
        expect(controller.currentSource, 'asset:assets/clips/lookdev.mp4');
        expect(controller.playerId, 2);
        expect(controller.videoSize, const Size(1920, 1080));
        expect(fakePlatform.disposedPlayerIds, contains(1));

        // Live event updates playback state cleanly.
        fakePlatform.emitEvent(
          2,
          VideoEvent(
            eventType: VideoEventType.isPlayingStateUpdate,
            isPlaying: true,
          ),
        );
        await tester.pump();
        expect(controller.isPlaying, isTrue);

        fakePlatform.emitEvent(
          2,
          VideoEvent(eventType: VideoEventType.completed),
        );
        await tester.pump();
        expect(controller.isPlaying, isFalse);
        expect(controller.position, const Duration(seconds: 15));

        // Runtime stream error triggers automatic fallback and swaps viewport live.
        fakePlatform.emitError(2, PlatformException(code: 'DECODER_RESET'));
        await tester.pump();
        expect(controller.isUsingFallback, isTrue);
        expect(controller.isInitialized, isFalse);
        expect(controller.lastError, 'Media playback error');
        expect(find.byType(_FakePlatformVideoView), findsNothing);
      },
    );

    test(
      'disposing during in-flight open disposes late player safely',
      () async {
        final createStarted = Completer<void>();
        final completer = Completer<void>();
        final fakePlatform = _FakeVideoPlayerPlatform(
          createCompleter: completer,
          onCreateStarted: () {
            if (!createStarted.isCompleted) {
              createStarted.complete();
            }
          },
        );

        final controller = BuiVideoPlayerController(platform: fakePlatform);

        final openFuture = controller.open('https://example.com/slow.mp4');
        await createStarted.future;
        controller.dispose();
        completer.complete();
        await openFuture;

        expect(fakePlatform.disposedPlayerIds, contains(1));
      },
    );

    testWidgets(
      'buildViewport does not prematurely activate fallback during async open and handles dispose safely',
      (WidgetTester tester) async {
        final createStarted = Completer<void>();
        final createGate = Completer<void>();
        final fakePlatform = _FakeVideoPlayerPlatform(
          createCompleter: createGate,
          onCreateStarted: () {
            if (!createStarted.isCompleted) {
              createStarted.complete();
            }
          },
        );

        final controller = BuiVideoPlayerController(
          source: 'https://example.com/initializing.mp4',
          platform: fakePlatform,
        );

        await createStarted.future;

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: SizedBox(
              width: 360,
              height: 220,
              child: BuiVideo(controller: controller),
            ),
          ),
        );

        // Must NOT mutate into fallback during build() while open() is pending.
        expect(controller.isUsingFallback, isFalse);
        expect(controller.isInitialized, isFalse);
        expect(find.byType(_FakePlatformVideoView), findsNothing);
        expect(tester.takeException(), isNull);

        createGate.complete();
        await tester.pump();
        await tester.pump();

        expect(controller.isUsingFallback, isFalse);
        expect(controller.isInitialized, isTrue);
        expect(find.byType(_FakePlatformVideoView), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Disposing and calling buildViewport directly must return SizedBox.shrink() without NPE.
        await tester.pumpWidget(const SizedBox.shrink());
        controller.dispose();

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: Builder(
              builder: (BuildContext context) =>
                  controller.buildViewport(context, BoxFit.contain),
            ),
          ),
        );
        expect(find.byType(_FakePlatformVideoView), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'deduplicates concurrent platform.init() calls and retries after init failure',
      () async {
        final initGate = Completer<void>();
        final fakePlatform = _FakeVideoPlayerPlatform(initCompleter: initGate);

        final c1 = BuiVideoPlayerController(platform: fakePlatform);
        final c2 = BuiVideoPlayerController(platform: fakePlatform);
        addTearDown(c1.dispose);
        addTearDown(c2.dispose);

        final f1 = c1.open('https://example.com/one.mp4', play: false);
        final f2 = c2.open('https://example.com/two.mp4', play: false);

        expect(fakePlatform.initCalls, 1);
        initGate.complete();
        await Future.wait(<Future<void>>[f1, f2]);

        expect(fakePlatform.initCalls, 1);
        expect(c1.isInitialized, isTrue);
        expect(c2.isInitialized, isTrue);

        // Failed init clears the cached Future so subsequent open() can retry.
        final flakyPlatform = _FakeVideoPlayerPlatform(
          initError: PlatformException(code: 'INIT_TRANSIENT'),
        );
        final c3 = BuiVideoPlayerController(platform: flakyPlatform);
        addTearDown(c3.dispose);

        await c3.open('https://example.com/retry.mp4', play: false);
        expect(flakyPlatform.initCalls, 1);
        expect(c3.isUsingFallback, isTrue);

        flakyPlatform.initError = null;
        await c3.open('https://example.com/retry.mp4', play: false);
        expect(flakyPlatform.initCalls, 2);
        expect(c3.isInitialized, isTrue);
        expect(c3.isUsingFallback, isFalse);
      },
    );

    test(
      'cancels and disposes stalled pending player on dispose and superseding open',
      () async {
        final listened1 = Completer<void>();
        final fakePlatform = _FakeVideoPlayerPlatform(
          emitInitializedEvent: false,
          onEventsListened: (int id) {
            if (id == 1 && !listened1.isCompleted) {
              listened1.complete();
            }
          },
        );

        final controller = BuiVideoPlayerController(platform: fakePlatform);
        addTearDown(controller.dispose);

        // Superseding open cancels stalled player 1 cleanly.
        final stalledOpen = controller.open('https://example.com/stalled.mp4');
        await listened1.future;

        fakePlatform.emitInitializedEvent = true;
        await controller.open('https://example.com/healthy.mp4', play: false);
        await stalledOpen;

        expect(fakePlatform.disposedPlayerIds, contains(1));
        expect(fakePlatform.cancelledSubscriptions, greaterThanOrEqualTo(1));
        expect(controller.isInitialized, isTrue);
        expect(controller.playerId, 2);

        // Disposing while stalled on initCompleter disposes pending player immediately.
        final listened3 = Completer<void>();
        final stalledPlatform = _FakeVideoPlayerPlatform(
          emitInitializedEvent: false,
          onEventsListened: (int id) {
            if (!listened3.isCompleted) {
              listened3.complete();
            }
          },
        );
        final controller2 = BuiVideoPlayerController(platform: stalledPlatform);
        final stalledOpen2 = controller2.open(
          'https://example.com/stalled2.mp4',
        );
        await listened3.future;

        controller2.dispose();
        await stalledOpen2;

        expect(stalledPlatform.disposedPlayerIds, contains(1));
        expect(stalledPlatform.cancelledSubscriptions, greaterThanOrEqualTo(1));
      },
    );

    test(
      'play() catch block disposes stale native player before activating fallback',
      () async {
        final fakePlatform = _FakeVideoPlayerPlatform();
        final controller = BuiVideoPlayerController(platform: fakePlatform);
        addTearDown(controller.dispose);

        await controller.open('https://example.com/clip.mp4', play: false);
        expect(controller.isInitialized, isTrue);
        expect(controller.playerId, 1);

        fakePlatform.playError = PlatformException(code: 'PLAY_FAILED');
        await controller.play();

        expect(fakePlatform.disposedPlayerIds, contains(1));
        expect(fakePlatform.cancelledSubscriptions, greaterThanOrEqualTo(1));
        expect(controller.isUsingFallback, isTrue);
        expect(controller.isInitialized, isFalse);
        expect(controller.playerId, isNull);
        expect(controller.lastError, 'Unable to start video playback');
      },
    );

    test(
      'async disposal during play, pause, seekTo, setLooping, setVolume, setMuted, and _handleOpenFailure is safe',
      () async {
        // 1. Dispose during in-flight play()
        {
          final platform = _FakeVideoPlayerPlatform();
          final ctrl = BuiVideoPlayerController(platform: platform);
          await ctrl.open('https://example.com/a.mp4', play: false);
          final playGate = Completer<void>();
          platform.playCompleter = playGate;
          final future = ctrl.play();
          ctrl.dispose();
          playGate.complete();
          await future;
          expect(platform.disposedPlayerIds, contains(1));
        }

        // 2. Dispose during in-flight pause()
        {
          final platform = _FakeVideoPlayerPlatform();
          final ctrl = BuiVideoPlayerController(platform: platform);
          await ctrl.open('https://example.com/b.mp4', play: true);
          final pauseGate = Completer<void>();
          platform.pauseCompleter = pauseGate;
          final future = ctrl.pause();
          ctrl.dispose();
          pauseGate.complete();
          await future;
          expect(platform.disposedPlayerIds, contains(1));
        }

        // 3. Dispose during in-flight seekTo()
        {
          final platform = _FakeVideoPlayerPlatform();
          final ctrl = BuiVideoPlayerController(platform: platform);
          await ctrl.open('https://example.com/c.mp4', play: false);
          final seekGate = Completer<void>();
          platform.seekCompleter = seekGate;
          final future = ctrl.seekTo(const Duration(seconds: 5));
          ctrl.dispose();
          seekGate.complete();
          await future;
          expect(platform.disposedPlayerIds, contains(1));
        }

        // 4. Dispose during in-flight setLooping()
        {
          final platform = _FakeVideoPlayerPlatform();
          final ctrl = BuiVideoPlayerController(platform: platform);
          await ctrl.open('https://example.com/d.mp4', play: false);
          final loopGate = Completer<void>();
          platform.setLoopingCompleter = loopGate;
          final future = ctrl.setLooping(true);
          ctrl.dispose();
          loopGate.complete();
          await future;
          expect(platform.disposedPlayerIds, contains(1));
        }

        // 5. Dispose during in-flight setVolume()
        {
          final platform = _FakeVideoPlayerPlatform();
          final ctrl = BuiVideoPlayerController(platform: platform);
          await ctrl.open('https://example.com/e.mp4', play: false);
          final volGate = Completer<void>();
          platform.setVolumeCompleter = volGate;
          final future = ctrl.setVolume(0.3);
          ctrl.dispose();
          volGate.complete();
          await future;
          expect(platform.disposedPlayerIds, contains(1));
        }

        // 6. Dispose during in-flight setMuted()
        {
          final platform = _FakeVideoPlayerPlatform();
          final ctrl = BuiVideoPlayerController(platform: platform);
          await ctrl.open('https://example.com/f.mp4', play: false);
          final muteGate = Completer<void>();
          platform.setVolumeCompleter = muteGate;
          final future = ctrl.setMuted(true);
          ctrl.dispose();
          muteGate.complete();
          await future;
          expect(platform.disposedPlayerIds, contains(1));
        }

        // 7. Dispose during _handleOpenFailure()
        {
          final listened = Completer<void>();
          final disposeGate = Completer<void>();
          final platform = _FakeVideoPlayerPlatform(
            emitInitializedEvent: false,
            onEventsListened: (_) {
              if (!listened.isCompleted) listened.complete();
            },
            disposeCompleter: disposeGate,
          );
          final ctrl = BuiVideoPlayerController(platform: platform);
          final openFuture = ctrl.open('https://example.com/fail.mp4');
          await listened.future;
          platform.emitError(1, PlatformException(code: 'DECODE_ERROR'));
          await Future<void>.delayed(Duration.zero);
          ctrl.dispose();
          disposeGate.complete();
          await openFuture;
          expect(platform.disposedPlayerIds, contains(1));
        }
      },
    );
  });

  group('BuiFileTypeGroup & BuiNativeFileDialog', () {
    test('supports value equality, hashCode, and toString', () {
      const a = BuiFileTypeGroup(
        label: 'EXR',
        extensions: <String>['exr', 'hdr'],
        mimeTypes: <String>['image/x-exr'],
        uniformTypeIdentifiers: <String>['com.ilm.openexr-image'],
      );
      const b = BuiFileTypeGroup(
        label: 'EXR',
        extensions: <String>['exr', 'hdr'],
        mimeTypes: <String>['image/x-exr'],
        uniformTypeIdentifiers: <String>['com.ilm.openexr-image'],
      );
      const diffLabel = BuiFileTypeGroup(
        label: 'HDR',
        extensions: <String>['exr', 'hdr'],
        mimeTypes: <String>['image/x-exr'],
        uniformTypeIdentifiers: <String>['com.ilm.openexr-image'],
      );
      const diffExt = BuiFileTypeGroup(
        label: 'EXR',
        extensions: <String>['exr'],
        mimeTypes: <String>['image/x-exr'],
        uniformTypeIdentifiers: <String>['com.ilm.openexr-image'],
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(diffLabel)));
      expect(a, isNot(equals(diffExt)));
      expect(a.toString(), contains('BuiFileTypeGroup'));
      expect(a.toString(), contains('EXR'));
      expect(a.toString(), contains('com.ilm.openexr-image'));
    });
    test('normalizes extensions and exposes all studio presets', () {
      const custom = BuiFileTypeGroup(
        label: 'Custom',
        extensions: <String>['.blend', ' gltf ', ''],
      );
      final xGroup = custom.toXTypeGroup();
      expect(xGroup.label, 'Custom');
      expect(xGroup.extensions, <String>['blend', 'gltf']);

      expect(BuiFileTypeGroup.blenderFiles.toXTypeGroup().extensions, <String>[
        'blend',
        'blend1',
      ]);
      expect(
        BuiFileTypeGroup.threeDAssets.toXTypeGroup().extensions,
        containsAll(<String>['gltf', 'glb', 'fbx', 'obj', 'usd']),
      );
      expect(
        BuiFileTypeGroup.images.toXTypeGroup().extensions,
        containsAll(<String>['png', 'jpg', 'exr', 'hdr', 'webp']),
      );
      expect(
        BuiFileTypeGroup.videos.toXTypeGroup().extensions,
        containsAll(<String>['mp4', 'mov', 'mkv', 'webm', 'avi', 'mxf']),
      );
      expect(BuiFileTypeGroup.pythonScripts.toXTypeGroup().extensions, <String>[
        'py',
      ]);
    });

    test(
      'BuiNativeFileDialog handles missing platform plugin gracefully in headless tests',
      () async {
        expect(
          await BuiNativeFileDialog.openFile(
            typeGroups: const <BuiFileTypeGroup>[BuiFileTypeGroup.videos],
            initialDirectory: '/tmp/bad\x00dir',
          ),
          isNull,
        );
        expect(
          await BuiNativeFileDialog.openFiles(
            typeGroups: const <BuiFileTypeGroup>[BuiFileTypeGroup.images],
          ),
          isEmpty,
        );
        expect(
          await BuiNativeFileDialog.saveFile(suggestedName: 'render.mp4'),
          isNull,
        );
        expect(await BuiNativeFileDialog.selectDirectory(), isNull);
      },
    );
  });
}
