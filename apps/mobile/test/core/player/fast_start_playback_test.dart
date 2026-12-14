import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:santmat_satsang_prachar/core/di/service_locator_registrations.dart';
import 'package:santmat_satsang_prachar/core/player/audio_stream_cache_service.dart';
import 'package:santmat_satsang_prachar/core/storage/providers/storage_provider.dart';
import 'package:santmat_satsang_prachar/core/storage/resolvers/media_url_resolver.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/audio_category_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/audio_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/domain/entities/playback_state_entity.dart';
import 'package:santmat_satsang_prachar/features/audio/presentation/providers/audio_providers.dart';

class _NeverCompletingStorageProvider extends Fake implements StorageProvider {
  @override
  Future<String> getDownloadUrl(String path) => Completer<String>().future;
}

class _SpyMediaUrlResolver extends MediaUrlResolver {
  int resolveDownloadCalls = 0;
  int resolveThumbnailCalls = 0;

  _SpyMediaUrlResolver() : super(_NeverCompletingStorageProvider());

  @override
  Future<String> resolveDownloadUrl(String path, {bool forceRefresh = false}) {
    resolveDownloadCalls++;
    return super.resolveDownloadUrl(path, forceRefresh: forceRefresh);
  }

  @override
  Future<String> resolveThumbnailUrl(String path, {bool forceRefresh = false}) {
    resolveThumbnailCalls++;
    return super.resolveThumbnailUrl(path, forceRefresh: forceRefresh);
  }
}

void main() {
  group('Fast-start audio configuration', () {
    test('configures ExoPlayer and AVPlayer fast-start buffer thresholds', () {
      final config = createFastStartAudioLoadConfiguration();
      final android = config.androidLoadControl;
      final darwin = config.darwinLoadControl;

      expect(android, isNotNull);
      expect(
        android!.bufferForPlaybackDuration,
        const Duration(milliseconds: 600),
      );
      expect(
        android.bufferForPlaybackAfterRebufferDuration,
        const Duration(milliseconds: 1200),
      );
      expect(android.minBufferDuration, const Duration(seconds: 15));
      expect(android.maxBufferDuration, const Duration(seconds: 50));

      expect(darwin, isNotNull);
      expect(
        darwin!.preferredForwardBufferDuration,
        const Duration(seconds: 15),
      );
    });

    test('AudioStreamCacheService defaults to 200 MB cap', () {
      expect(AudioStreamCacheService.defaultMaxBytes, 200 * 1024 * 1024);
      expect(AudioStreamCacheService.defaultMaxFiles, 40);
    });
  });

  group('Non-blocking tap-to-play URL resolution', () {
    test(
      'direct HTTPS audioUrl skips resolveDownloadUrl and non-HTTP thumbnail does not block',
      () async {
        final spyResolver = _SpyMediaUrlResolver();
        final container = ProviderContainer(
          overrides: [
            audioPlayerProvider.overrideWithValue(null),
            mediaUrlResolverProvider.overrideWithValue(spyResolver),
          ],
        );
        addTearDown(container.dispose);

        final audio = AudioEntity(
          id: 'fast-1',
          title: 'Fast Start Bhajan',
          subtitle: '',
          description: '',
          speaker: 'Santmat',
          category: const AudioCategoryEntity(id: 'bhajan', name: 'Bhajan'),
          duration: const Duration(minutes: 4),
          language: 'hi',
          thumbnailUrl: 'thumbnails/non_http_path.jpg',
          artworkUrl: '',
          releaseDate: DateTime(2025),
          playCount: 0,
          favoriteCount: 0,
          isFeatured: false,
          isRecentlyAdded: false,
          isPopular: false,
          audioUrl: 'https://firebasestorage.googleapis.com/v0/b/test/o/a.mp3',
        );

        await container
            .read(playbackStateProvider.notifier)
            .play(audio)
            .timeout(const Duration(milliseconds: 200));

        expect(
          container.read(playbackStateProvider).currentAudio?.id,
          'fast-1',
        );
        expect(
          container.read(playbackStateProvider).status,
          PlaybackStatus.loading,
        );
        expect(spyResolver.resolveDownloadCalls, 0);
      },
    );
  });
}
