import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';

/// Bounded on-device stream cache for `just_audio` playback.
///
/// Wraps remote audio URIs in [LockCachingAudioSource] (when supported on the
/// current platform) backed by a dedicated cache folder whose total size and
/// file count are bounded via LRU eviction. Falls back cleanly to
/// [AudioSource.uri] on web or when the cache directory is unavailable (e.g.
/// in unit tests without `path_provider`).
class AudioStreamCacheService {
  static const int defaultMaxBytes = 200 * 1024 * 1024; // 200 MB
  static const int defaultMaxFiles = 40;

  final int maxBytes;
  final int maxFiles;
  final Future<Directory> Function()? _cacheDirProvider;
  Directory? _memoizedCacheDir;

  AudioStreamCacheService({
    this.maxBytes = defaultMaxBytes,
    this.maxFiles = defaultMaxFiles,
    Future<Directory> Function()? cacheDirProvider,
  }) : _cacheDirProvider = cacheDirProvider;

  /// Builds an [AudioSource] for [audioId] and [uri].
  ///
  /// Local `file://` URIs and web platforms always use [AudioSource.uri].
  /// Remote `http`/`https` URIs on mobile/desktop use [LockCachingAudioSource]
  /// with a deterministic cache file and bounded LRU eviction.
  Future<AudioSource> buildAudioSource({
    required String audioId,
    required Uri uri,
    required MediaItem tag,
  }) async {
    if (kIsWeb ||
        uri.scheme == 'file' ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return AudioSource.uri(uri, tag: tag);
    }

    try {
      final cacheDir = await _resolveCacheDirectory();
      final cacheFile = File('${cacheDir.path}/${cacheKeyFor(audioId)}.audio');
      unawaited(
        evictIfNeeded(cacheDir, keepFileName: cacheFile.uri.pathSegments.last),
      );
      return LockCachingAudioSource(uri, cacheFile: cacheFile, tag: tag);
    } catch (_) {
      // Fallback when path_provider or file I/O is unavailable (e.g. tests).
      return AudioSource.uri(uri, tag: tag);
    }
  }

  /// Deterministic, filesystem-safe cache key for [audioId].
  static String cacheKeyFor(String audioId) {
    final digest = sha256.convert(utf8.encode(audioId));
    return digest.toString().substring(0, 24);
  }

  Future<Directory> _resolveCacheDirectory() async {
    if (_memoizedCacheDir != null && _memoizedCacheDir!.existsSync()) {
      return _memoizedCacheDir!;
    }
    if (_cacheDirProvider != null) {
      final dir = await _cacheDirProvider();
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      _memoizedCacheDir = dir;
      return dir;
    }
    final tempDir = await getTemporaryDirectory();
    final cacheDir = Directory('${tempDir.path}/audio_stream_cache');
    if (!cacheDir.existsSync()) {
      await cacheDir.create(recursive: true);
    }
    _memoizedCacheDir = cacheDir;
    return cacheDir;
  }

  /// Evicts oldest-modified files when [cacheDir] exceeds [maxFiles] or
  /// [maxBytes]. Never deletes [keepFileName] if provided.
  Future<void> evictIfNeeded(Directory cacheDir, {String? keepFileName}) async {
    if (!cacheDir.existsSync()) return;

    final entries = <_CachedFileEntry>[];
    int totalBytes = 0;

    try {
      await for (final entity in cacheDir.list(followLinks: false)) {
        if (entity is! File) continue;
        try {
          final stat = await entity.stat();
          totalBytes += stat.size;
          entries.add(
            _CachedFileEntry(
              file: entity,
              name: entity.uri.pathSegments.last,
              size: stat.size,
              modified: stat.modified,
            ),
          );
        } catch (_) {
          // Ignore transient stat failures.
        }
      }
    } catch (_) {
      // Directory may have been removed concurrently (e.g. OS cache cleanup).
      return;
    }

    if (entries.length <= maxFiles && totalBytes <= maxBytes) return;

    // Oldest first for LRU-like eviction.
    entries.sort((a, b) => a.modified.compareTo(b.modified));

    int remainingCount = entries.length;
    int remainingBytes = totalBytes;

    for (final entry in entries) {
      if (remainingCount <= maxFiles && remainingBytes <= maxBytes) break;
      if (keepFileName != null && entry.name == keepFileName) continue;
      try {
        await entry.file.delete();
        remainingCount--;
        remainingBytes -= entry.size;
      } catch (_) {
        // Ignore deletion errors (e.g. locked file).
      }
    }
  }
}

class _CachedFileEntry {
  final File file;
  final String name;
  final int size;
  final DateTime modified;

  const _CachedFileEntry({
    required this.file,
    required this.name,
    required this.size,
    required this.modified,
  });
}
