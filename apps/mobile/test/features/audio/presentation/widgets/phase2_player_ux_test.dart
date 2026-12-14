import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:santmat_satsang_prachar/core/di/data_providers.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/audio_category_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/audio_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/playback_state_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/presentation/pages/now_playing_page.dart';
import 'package:santmat_satsang_prachar/features/audio/presentation/providers/audio_providers.dart';
import 'package:santmat_satsang_prachar/features/audio/presentation/providers/sleep_timer_provider.dart';
import '../../../../helpers/mock_audio_data_source.dart';

AudioEntity _track(String id, String title) => AudioEntity(
  id: id,
  title: title,
  subtitle: '',
  description: '',
  speaker: 'संतमत',
  category: const AudioCategoryEntity(id: 'bhajan', name: 'Bhajan'),
  duration: const Duration(minutes: 5),
  language: 'hi',
  thumbnailUrl: '',
  artworkUrl: '',
  releaseDate: DateTime(2025),
  playCount: 0,
  favoriteCount: 0,
  isFeatured: false,
  isRecentlyAdded: false,
  isPopular: false,
  audioUrl: 'https://example.com/$id.mp3',
);

class _FakePlaybackNotifier extends PlaybackNotifier {
  final List<AudioEntity> _seedQueue;
  final int _seedIndex;
  int pauseCalls = 0;

  _FakePlaybackNotifier(this._seedQueue, [this._seedIndex = 0]);

  @override
  PlaybackStateEntity build() {
    Future.microtask(() {
      if (_seedQueue.isNotEmpty) {
        selectTrack(
          _seedQueue[_seedIndex],
          queue: _seedQueue,
          index: _seedIndex,
        );
        state = state.copyWith(status: PlaybackStatus.playing);
      }
    });
    return PlaybackStateEntity(
      currentAudio: _seedQueue[_seedIndex],
      status: PlaybackStatus.playing,
    );
  }

  @override
  void pause() {
    pauseCalls++;
    state = state.copyWith(status: PlaybackStatus.paused);
  }
}

void main() {
  group('SleepTimerNotifier', () {
    test('countdown pauses playback when duration expires', () async {
      final fakePlayback = _FakePlaybackNotifier([_track('t1', 'भजन 1')]);
      final container = ProviderContainer(
        overrides: [playbackStateProvider.overrideWith(() => fakePlayback)],
      );
      addTearDown(container.dispose);

      // Initialize playbackStateProvider.
      container.read(playbackStateProvider);
      await Future<void>.delayed(Duration.zero);

      final timerNotifier = container.read(sleepTimerProvider.notifier);
      timerNotifier.startTimer(const Duration(seconds: 2));
      expect(container.read(sleepTimerProvider).isActive, isTrue);
      expect(container.read(sleepTimerProvider).badgeLabel, '0:02');

      await Future<void>.delayed(const Duration(milliseconds: 2200));

      expect(container.read(sleepTimerProvider).isActive, isFalse);
      expect(fakePlayback.pauseCalls, 1);
      expect(
        container.read(playbackStateProvider).status,
        PlaybackStatus.paused,
      );
    });

    test('setEndOfTrack and cancel update state cleanly', () {
      final container = ProviderContainer(
        overrides: [audioPlayerProvider.overrideWithValue(null)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(sleepTimerProvider.notifier);
      notifier.setEndOfTrack();
      expect(container.read(sleepTimerProvider).endOfTrack, isTrue);
      expect(container.read(sleepTimerProvider).badgeLabel, 'अंत');

      notifier.cancel();
      expect(container.read(sleepTimerProvider).isActive, isFalse);
      expect(container.read(sleepTimerProvider).badgeLabel, '');
    });
  });

  group('Playback speed & queue management', () {
    test('setSpeed clamps and updates playbackSpeedProvider', () async {
      final container = ProviderContainer(
        overrides: [audioPlayerProvider.overrideWithValue(null)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(playbackStateProvider.notifier);
      container.read(playbackStateProvider);
      await notifier.setSpeed(1.5);
      expect(container.read(playbackSpeedProvider), 1.5);

      await notifier.setSpeed(5.0);
      expect(container.read(playbackSpeedProvider), 2.0);
    });

    test('removeFromQueue protects active track and adjusts currentIndex', () {
      final container = ProviderContainer(
        overrides: [audioPlayerProvider.overrideWithValue(null)],
      );
      addTearDown(container.dispose);

      container.read(playbackStateProvider);
      final notifier = container.read(playbackStateProvider.notifier);
      final q = [_track('a', 'A'), _track('b', 'B'), _track('c', 'C')];
      notifier.selectTrack(q[1], queue: q, index: 1);

      // Cannot remove currently playing track at index 1.
      expect(notifier.removeFromQueue(1), isFalse);
      expect(notifier.queue.length, 3);

      // Removing earlier track at index 0 shifts currentIndex from 1 to 0.
      expect(notifier.removeFromQueue(0), isTrue);
      expect(notifier.queue.map((e) => e.id).toList(), ['b', 'c']);
      expect(notifier.currentIndex, 0);
    });
  });

  group('NowPlayingPage Phase 2 UX & 320x568 overflow safety', () {
    testWidgets(
      'renders utility pills with zero overflow at 320x568 @ 1.5x textScale and interacts with speed & queue sheets',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final q = [_track('t1', 'प्रथम भजन'), _track('t2', 'द्वितीय भजन')];
        final fakePlayback = _FakePlaybackNotifier(q, 0);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              audioDataSourceProvider.overrideWithValue(MockAudioDataSource()),
              audioPlayerProvider.overrideWithValue(null),
              playbackStateProvider.overrideWith(() => fakePlayback),
            ],
            child: const MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: Size(320, 568),
                  textScaler: TextScaler.linear(1.5),
                ),
                child: NowPlayingPage(),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump();

        expect(
          find.byKey(const ValueKey('now_playing_sleep_timer_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('now_playing_speed_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('now_playing_queue_btn')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Open speed modal and select 1.5x.
        await tester.ensureVisible(
          find.byKey(const ValueKey('now_playing_speed_btn')),
        );
        await tester.tap(find.byKey(const ValueKey('now_playing_speed_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('1.5x'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('गति: 1.5x'), findsOneWidget);

        // Open Up Next Queue modal and verify both tracks appear.
        await tester.ensureVisible(
          find.byKey(const ValueKey('now_playing_queue_btn')),
        );
        await tester.tap(find.byKey(const ValueKey('now_playing_queue_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.text('प्लेइंग कतार (2)'), findsOneWidget);
        expect(find.text('द्वितीय भजन'), findsOneWidget);
      },
    );
  });
}
