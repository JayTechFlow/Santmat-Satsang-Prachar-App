import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:santmat_satsang_prachar/core/player/last_played_store.dart';
import 'package:santmat_satsang_prachar/core/storage/storage_service.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/audio_category_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/audio_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/playback_state_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/presentation/providers/audio_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

AudioEntity _sampleAudio({
  String id = 'bhajan-1',
  String title = 'प्रातःकालीन भजन',
  String audioUrl = 'https://example.com/bhajan.mp3',
}) {
  return AudioEntity(
    id: id,
    title: title,
    subtitle: 'संतमत',
    description: 'भक्ति भजन',
    speaker: 'संतमत गायक',
    category: const AudioCategoryEntity(id: 'bhajan', name: 'Bhajan'),
    duration: const Duration(minutes: 5, seconds: 20),
    language: 'hi',
    thumbnailUrl: 'https://example.com/thumb.jpg',
    artworkUrl: 'https://example.com/art.jpg',
    releaseDate: DateTime(2025, 1, 15),
    playCount: 42,
    favoriteCount: 7,
    isFeatured: true,
    isRecentlyAdded: false,
    isPopular: true,
    audioUrl: audioUrl,
    lyrics: 'भजन लिरिक्स',
  );
}

void main() {
  group('LastPlayedStore', () {
    test('save and load round-trips eligible track and position', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = LastPlayedStore(prefs);
      final audio = _sampleAudio();

      await store.save(audio, const Duration(seconds: 95));
      final restored = store.load();

      expect(restored, isNotNull);
      expect(restored!.audio.id, audio.id);
      expect(restored.audio.title, audio.title);
      expect(restored.audio.speaker, audio.speaker);
      expect(restored.audio.audioUrl, audio.audioUrl);
      expect(restored.audio.duration, audio.duration);
      expect(restored.audio.category.name, audio.category.name);
      expect(restored.audio.lyrics, audio.lyrics);
      expect(restored.position, const Duration(seconds: 95));
    });

    test('rejects and skips ineligible tracks', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = LastPlayedStore(prefs);

      await store.save(
        _sampleAudio(id: '', title: 'No ID'),
        const Duration(seconds: 10),
      );
      expect(store.load(), isNull);

      await store.save(
        _sampleAudio(audioUrl: '  '),
        const Duration(seconds: 10),
      );
      expect(store.load(), isNull);
    });

    test('clear removes persisted snapshot', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = LastPlayedStore(prefs);

      await store.save(_sampleAudio(), const Duration(seconds: 30));
      expect(store.load(), isNotNull);

      await store.clear();
      expect(store.load(), isNull);
    });
  });

  group('PlaybackNotifier resume-last-played integration', () {
    test(
      'restores saved track and position in paused state on startup and clears on stop',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final store = LastPlayedStore(prefs);
        final savedAudio = _sampleAudio();
        await store.save(savedAudio, const Duration(seconds: 120));

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            audioPlayerProvider.overrideWithValue(null),
          ],
        );
        addTearDown(container.dispose);

        final initial = container.read(playbackStateProvider);
        expect(initial.currentAudio?.id, savedAudio.id);
        expect(initial.status, PlaybackStatus.paused);
        expect(initial.position, const Duration(seconds: 120));

        await container.read(playbackStateProvider.notifier).stop();
        // Allow unawaited clear to flush.
        await Future<void>.delayed(Duration.zero);

        expect(container.read(playbackStateProvider).currentAudio, isNull);
        expect(store.load(), isNull);
      },
    );
  });
}
