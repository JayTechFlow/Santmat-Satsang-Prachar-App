import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/audio/domain/entities/audio_category_entity.dart';
import '../../features/audio/domain/entities/audio_entity.dart';

/// Snapshot of the last played track and position persisted locally so the
/// Mini-Player can be restored on app restart without touching Firestore.
class LastPlayedSnapshot {
  final AudioEntity audio;
  final Duration position;
  final DateTime savedAt;

  const LastPlayedSnapshot({
    required this.audio,
    required this.position,
    required this.savedAt,
  });
}

/// Local-only persistence for the last played eligible audio track and its
/// playback position, backed by [SharedPreferences].
class LastPlayedStore {
  static const String storageKey = 'ssp_last_played_track_v1';

  final SharedPreferences _prefs;

  LastPlayedStore(this._prefs);

  /// Whether [audio] is eligible to be persisted for resume-last-played.
  static bool isEligible(AudioEntity audio) {
    return audio.id.trim().isNotEmpty &&
        audio.title.trim().isNotEmpty &&
        audio.audioUrl.trim().isNotEmpty;
  }

  /// Persists [audio] and [position] locally. Ignores ineligible tracks.
  Future<void> save(AudioEntity audio, Duration position) async {
    if (!isEligible(audio)) return;
    final clampedPos = position.isNegative ? Duration.zero : position;
    final payload = <String, dynamic>{
      'id': audio.id,
      'title': audio.title,
      'subtitle': audio.subtitle,
      'description': audio.description,
      'speaker': audio.speaker,
      'audioUrl': audio.audioUrl,
      'thumbnailUrl': audio.thumbnailUrl,
      'artworkUrl': audio.artworkUrl,
      'durationMs': audio.duration.inMilliseconds,
      'categoryId': audio.category.id,
      'categoryName': audio.category.name,
      'releaseDate': audio.releaseDate.toIso8601String(),
      'lyrics': audio.lyrics,
      'language': audio.language,
      'playCount': audio.playCount,
      'favoriteCount': audio.favoriteCount,
      'isFeatured': audio.isFeatured,
      'isRecentlyAdded': audio.isRecentlyAdded,
      'isPopular': audio.isPopular,
      'positionMs': clampedPos.inMilliseconds,
      'savedAtMs': DateTime.now().millisecondsSinceEpoch,
    };
    await _prefs.setString(storageKey, jsonEncode(payload));
  }

  /// Loads the last persisted track and position, or `null` if none exists or
  /// the stored payload is invalid/ineligible.
  LastPlayedSnapshot? load() {
    final raw = _prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final categoryId = map['categoryId'] as String? ?? 'bhajan';
      final categoryName = map['categoryName'] as String? ?? 'bhajan';
      final releaseRaw = map['releaseDate'] as String?;
      final releaseDate = releaseRaw != null
          ? (DateTime.tryParse(releaseRaw) ?? DateTime(2024))
          : DateTime(2024);

      final audio = AudioEntity(
        id: map['id'] as String? ?? '',
        title: map['title'] as String? ?? '',
        subtitle: map['subtitle'] as String? ?? '',
        description: map['description'] as String? ?? '',
        speaker: map['speaker'] as String? ?? '',
        audioUrl: map['audioUrl'] as String? ?? '',
        thumbnailUrl: map['thumbnailUrl'] as String? ?? '',
        artworkUrl: map['artworkUrl'] as String? ?? '',
        duration: Duration(
          milliseconds: (map['durationMs'] as num?)?.toInt() ?? 0,
        ),
        category: AudioCategoryEntity(id: categoryId, name: categoryName),
        releaseDate: releaseDate,
        lyrics: map['lyrics'] as String?,
        language: map['language'] as String? ?? 'hi',
        playCount: (map['playCount'] as num?)?.toInt() ?? 0,
        favoriteCount: (map['favoriteCount'] as num?)?.toInt() ?? 0,
        isFeatured: map['isFeatured'] as bool? ?? false,
        isRecentlyAdded: map['isRecentlyAdded'] as bool? ?? false,
        isPopular: map['isPopular'] as bool? ?? false,
      );

      if (!isEligible(audio)) return null;

      final posMs = (map['positionMs'] as num?)?.toInt() ?? 0;
      final savedAtMs = (map['savedAtMs'] as num?)?.toInt() ?? 0;

      return LastPlayedSnapshot(
        audio: audio,
        position: Duration(milliseconds: posMs < 0 ? 0 : posMs),
        savedAt: DateTime.fromMillisecondsSinceEpoch(savedAtMs),
      );
    } catch (_) {
      return null;
    }
  }

  /// Clears the persisted last-played track (e.g. when the user explicitly
  /// closes/clears the Mini-Player).
  Future<void> clear() async {
    await _prefs.remove(storageKey);
  }
}
