import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../audio/domain/entities/audio_category_entity.dart';
import '../../../audio/domain/entities/audio_entity.dart';
import '../../../audio/domain/entities/playback_state_entity.dart';
import '../../../audio/presentation/providers/audio_providers.dart';
import '../../../../core/player/canonical_player_controller.dart';
import '../../domain/entities/latest_audio_entity.dart';
import '../../../../shared/widgets/audio_wave_animation.dart';

class LatestBhajansSection extends ConsumerWidget {
  final List<LatestAudioEntity> latestAudios;

  const LatestBhajansSection({super.key, this.latestAudios = const []});

  List<AudioEntity> _resolveBhajans(List<LatestAudioEntity> items) {
    if (items.isNotEmpty) {
      return items.where((item) => item.audioUrl.isNotEmpty).map((item) {
        return AudioEntity(
          id: item.id,
          title: item.title,
          subtitle: item.speaker,
          description: item.speaker,
          speaker: item.speaker,
          category: const AudioCategoryEntity(
            id: 'bhajan',
            name: 'भजन',
            description: '',
          ),
          duration: item.duration,
          language: 'हिंदी',
          // LatestAudioEntity does not currently include artwork. An empty URL
          // deliberately renders the existing neutral music-note fallback.
          thumbnailUrl: '',
          artworkUrl: '',
          releaseDate: DateTime.now(),
          playCount: 100,
          favoriteCount: 10,
          isFeatured: true,
          isRecentlyAdded: true,
          isPopular: true,
          audioUrl: item.audioUrl,
        );
      }).toList();
    }

    // Production media is sourced from Firestore. Do not present demonstration
    // audio or stock imagery when the catalogue is empty.
    return const [];
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final playbackTrackAndStatus = ref.watch(
      playbackStateProvider.select((s) => (s.currentAudio?.id, s.status)),
    );
    final currentAudioId = playbackTrackAndStatus.$1;
    final playbackStatus = playbackTrackAndStatus.$2;
    final playbackNotifier = ref.read(playbackStateProvider.notifier);

    // Also check if audio home provider has latest audios
    final audioHomeState = ref.watch(audioHomeStateProvider);
    List<AudioEntity> bhajansToDisplay = [];
    if (audioHomeState.latestAudio.isNotEmpty) {
      bhajansToDisplay = audioHomeState.latestAudio.take(4).toList();
    } else {
      bhajansToDisplay = _resolveBhajans(latestAudios).take(4).toList();
    }

    final Color titleColor = isDark ? Colors.white : const Color(0xFF1C1917);
    final Color textColor = isDark
        ? const Color(0xFFA8A29E)
        : const Color(0xFF78716C);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                children: [
                  const Icon(
                    Icons.music_note_rounded,
                    size: 20.0,
                    color: Color(0xFFEA580C),
                  ),
                  const SizedBox(width: 6.0),
                  Flexible(
                    child: Text(
                      'नए भजन एवं पद',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.0,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => context.go('/audio'),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
                child: Text(
                  'सभी देखें →',
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFD97706),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10.0),

        // Bhajan Items List
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: bhajansToDisplay.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8.0),
          itemBuilder: (context, index) {
            final bhajan = bhajansToDisplay[index];
            final bool isCurrentTrack = currentAudioId == bhajan.id;
            final bool isPlaying =
                isCurrentTrack && playbackStatus == PlaybackStatus.playing;

            final Color itemBg = isCurrentTrack
                ? (isDark ? const Color(0x33F59E0B) : const Color(0xFFFFF7ED))
                : (isDark ? const Color(0xFF221F1C) : Colors.white);

            final Color borderColor = isCurrentTrack
                ? (isDark ? const Color(0x66F59E0B) : const Color(0xFFFCD34D))
                : (isDark ? const Color(0xFF292524) : const Color(0xFFF2E8DC));

            return Semantics(
              button: true,
              label: '${bhajan.title}, ${bhajan.speaker}',
              child: GestureDetector(
                // PHASE 3: the home latest row opens the Full Player, with
                // the visible latest list as the queue.
                onTap: () => ref.openAudio(
                  context,
                  bhajan,
                  queue: bhajansToDisplay,
                  index: bhajansToDisplay.indexOf(bhajan),
                  source: 'home-latest',
                ),
                child: Container(
                  padding: const EdgeInsets.all(10.0),
                  decoration: BoxDecoration(
                    color: itemBg,
                    borderRadius: BorderRadius.circular(16.0),
                    border: Border.all(color: borderColor, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.15 : 0.03,
                        ),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Thumbnail Image with Equalizer Overlay
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12.0),
                        child: SizedBox(
                          width: 48.0,
                          height: 48.0,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                bhajan.thumbnailUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      color: isDark
                                          ? const Color(0xFF292524)
                                          : const Color(0xFFF5F5F4),
                                      child: const Icon(
                                        Icons.music_note_rounded,
                                        color: Colors.grey,
                                      ),
                                    ),
                              ),
                              if (isCurrentTrack && isPlaying)
                                Container(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  alignment: Alignment.center,
                                  child: const AudioWaveAnimation(
                                    isPlaying: true,
                                    color: Color(0xFFFBBF24),
                                    height: 18.0,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(width: 12.0),

                      // Title & Speaker
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              bhajan.title,
                              style: TextStyle(
                                fontSize: 14.0,
                                fontWeight: FontWeight.bold,
                                color: isCurrentTrack
                                    ? (isDark
                                          ? const Color(0xFFFBBF24)
                                          : const Color(0xFFB45309))
                                    : titleColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              bhajan.speaker,
                              style: TextStyle(
                                fontSize: 12.0,
                                color: textColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 8.0),

                      // Duration & Play/Pause Action Button
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatDuration(bhajan.duration),
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w500,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(width: 10.0),
                          GestureDetector(
                            onTap: () {
                              if (isCurrentTrack) {
                                playbackNotifier.togglePlayPause();
                                return;
                              }
                              ref.openAudio(
                                context,
                                bhajan,
                                queue: bhajansToDisplay,
                                index: bhajansToDisplay.indexOf(bhajan),
                                source: 'home-latest-control',
                              );
                            },
                            child: Container(
                              width: 36.0,
                              height: 36.0,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isCurrentTrack && isPlaying
                                    ? const Color(0xFFD97706)
                                    : (isDark
                                          ? const Color(0xFF292524)
                                          : const Color(0xFFF5F5F4)),
                              ),
                              child: Icon(
                                isCurrentTrack && isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 20.0,
                                color: isCurrentTrack && isPlaying
                                    ? Colors.white
                                    : (isDark
                                          ? const Color(0xFFD6D3D1)
                                          : const Color(0xFF44403C)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
