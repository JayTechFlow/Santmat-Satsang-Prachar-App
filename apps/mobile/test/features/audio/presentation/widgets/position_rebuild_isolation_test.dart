import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/audio_category_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/audio_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/playback_state_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/presentation/providers/audio_providers.dart';
import 'package:santmat_satsang_prachar/features/audio/presentation/widgets/mini_player.dart';
import 'package:santmat_satsang_prachar/shared/design_system/components/ssp_player_progress_bar.dart';

AudioEntity _testTrack() => AudioEntity(
  id: 'track-1',
  title: 'सत्संग भजन',
  subtitle: '',
  description: '',
  speaker: 'संतमत',
  audioUrl: 'https://example.com/track-1.mp3',
  thumbnailUrl: '',
  artworkUrl: '',
  duration: const Duration(minutes: 4),
  releaseDate: DateTime(2025),
  category: const AudioCategoryEntity(id: 'bhajan', name: 'Bhajan'),
  language: 'hi',
  playCount: 0,
  favoriteCount: 0,
  isFeatured: false,
  isRecentlyAdded: false,
  isPopular: false,
);

class _TickPlaybackNotifier extends PlaybackNotifier {
  final PlaybackStateEntity _initial;
  final List<Duration> seekCommits = [];

  _TickPlaybackNotifier(this._initial);

  @override
  PlaybackStateEntity build() => _initial;

  void emitPosition(Duration position) {
    state = state.copyWith(position: position);
  }

  @override
  void seekTo(Duration position) {
    seekCommits.add(position);
    state = state.copyWith(position: position);
  }
}

void main() {
  testWidgets(
    'MiniPlayer shell does not rebuild on position ticks while progress bar updates',
    (tester) async {
      final notifier = _TickPlaybackNotifier(
        PlaybackStateEntity(
          currentAudio: _testTrack(),
          status: PlaybackStatus.playing,
          position: const Duration(seconds: 10),
        ),
      );

      int shellBuilds = 0;

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Column(
                children: [
                  Consumer(
                    builder: (context, ref, child) {
                      ref.watch(
                        playbackStateProvider.select(
                          (s) => (s.currentAudio?.id, s.status),
                        ),
                      );
                      shellBuilds++;
                      return const SizedBox.shrink();
                    },
                  ),
                  const MiniPlayer(),
                ],
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [playbackStateProvider.overrideWith(() => notifier)],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();

      expect(shellBuilds, 1);

      // Emit 5 high-frequency position ticks.
      for (int sec = 20; sec <= 60; sec += 10) {
        notifier.emitPosition(Duration(seconds: sec));
        await tester.pump();
      }

      // Shell / track-status consumer must not rebuild on position ticks.
      expect(shellBuilds, 1);

      // Leaf progress indicator must reflect the latest position (60s / 240s = 0.25).
      final indicator = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(indicator.value, closeTo(0.25, 0.001));
    },
  );

  testWidgets(
    'SSPPlayerProgressBar updates local scrub preview and commits single seek on release',
    (tester) async {
      final committed = <Duration>[];
      final updates = <Duration>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                child: SSPPlayerProgressBar(
                  position: const Duration(seconds: 30),
                  duration: const Duration(seconds: 200),
                  onScrubUpdate: updates.add,
                  onSeek: committed.add,
                ),
              ),
            ),
          ),
        ),
      );

      final barFinder = find.byType(SSPPlayerProgressBar);
      final topLeft = tester.getTopLeft(barFinder);
      final gesture = await tester.startGesture(topLeft + const Offset(40, 12));
      await tester.pump();
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();

      // During drag: preview updates, no engine seek committed yet.
      expect(updates, isNotEmpty);
      expect(committed, isEmpty);

      await gesture.up();
      await tester.pump();

      // On release: exactly one seek committed.
      expect(committed.length, 1);
      expect(committed.first.inSeconds, closeTo(140, 5));
    },
  );
}
