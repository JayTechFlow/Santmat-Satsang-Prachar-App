import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:santmat_satsang_prachar/core/player/audio_stream_cache_service.dart';

void main() {
  group('AudioStreamCacheService', () {
    late Directory tempRoot;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('ssp_audio_cache_test_');
    });

    tearDown(() async {
      if (tempRoot.existsSync()) {
        await tempRoot.delete(recursive: true);
      }
    });

    const tag = MediaItem(id: 'bhajan-1', title: 'Test Bhajan');

    test('returns AudioSource.uri for local file:// URIs', () async {
      final service = AudioStreamCacheService(
        cacheDirProvider: () async => tempRoot,
      );
      final source = await service.buildAudioSource(
        audioId: 'bhajan-1',
        uri: Uri.file('/tmp/local.mp3'),
        tag: tag,
      );

      expect(source, isA<UriAudioSource>());
      expect(source, isNot(isA<LockCachingAudioSource>()));
    });

    test('returns LockCachingAudioSource for remote https:// URIs', () async {
      final service = AudioStreamCacheService(
        cacheDirProvider: () async => tempRoot,
      );
      final source = await service.buildAudioSource(
        audioId: 'bhajan-1',
        uri: Uri.parse('https://example.com/audio.mp3'),
        tag: tag,
      );

      expect(source, isA<LockCachingAudioSource>());
      final cachingSource = source as LockCachingAudioSource;
      final resolvedCacheFile = await cachingSource.cacheFile;
      expect(
        resolvedCacheFile.path,
        endsWith('${AudioStreamCacheService.cacheKeyFor('bhajan-1')}.audio'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });

    test('evictIfNeeded removes oldest files beyond maxFiles', () async {
      final f1 = File('${tempRoot.path}/oldest.audio')
        ..writeAsBytesSync(List.filled(10, 1));
      await f1.setLastModified(DateTime(2024, 1, 1));

      final f2 = File('${tempRoot.path}/middle.audio')
        ..writeAsBytesSync(List.filled(10, 2));
      await f2.setLastModified(DateTime(2024, 1, 2));

      final f3 = File('${tempRoot.path}/newest.audio')
        ..writeAsBytesSync(List.filled(10, 3));
      await f3.setLastModified(DateTime(2024, 1, 3));

      final service = AudioStreamCacheService(
        maxFiles: 2,
        maxBytes: 1024 * 1024,
        cacheDirProvider: () async => tempRoot,
      );

      await service.evictIfNeeded(tempRoot, keepFileName: 'oldest.audio');

      // keepFileName is protected so 'middle.audio' is evicted instead.
      expect(f1.existsSync(), isTrue);
      expect(f2.existsSync(), isFalse);
      expect(f3.existsSync(), isTrue);
    });

    test('evictIfNeeded removes oldest files beyond maxBytes', () async {
      final f1 = File('${tempRoot.path}/a.audio')
        ..writeAsBytesSync(List.filled(60, 1));
      await f1.setLastModified(DateTime(2024, 1, 1));

      final f2 = File('${tempRoot.path}/b.audio')
        ..writeAsBytesSync(List.filled(60, 2));
      await f2.setLastModified(DateTime(2024, 1, 2));

      final service = AudioStreamCacheService(
        maxFiles: 10,
        maxBytes: 80,
        cacheDirProvider: () async => tempRoot,
      );

      await service.evictIfNeeded(tempRoot);

      expect(f1.existsSync(), isFalse);
      expect(f2.existsSync(), isTrue);
    });
  });
}
