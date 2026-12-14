import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'audio_providers.dart';

/// Immutable state for the player Sleep Timer.
class SleepTimerState {
  final Duration? remaining;
  final bool endOfTrack;

  const SleepTimerState({this.remaining, this.endOfTrack = false});

  bool get isActive => endOfTrack || remaining != null;

  /// Human-readable badge label when active, or empty string when off.
  String get badgeLabel {
    if (endOfTrack) return 'अंत';
    final rem = remaining;
    if (rem == null) return '';
    final totalSeconds = rem.inSeconds;
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

/// Manages the player Sleep Timer (`Off`, fixed durations, or `End of track`).
///
/// Isolated in its own provider so 1-second countdown ticks only rebuild the
/// Sleep Timer pill/sheet and never the full [NowPlayingPage].
class SleepTimerNotifier extends Notifier<SleepTimerState> {
  Timer? _ticker;

  @override
  SleepTimerState build() {
    ref.onDispose(_cancelTimer);
    return const SleepTimerState();
  }

  void _cancelTimer() {
    _ticker?.cancel();
    _ticker = null;
  }

  /// Starts a countdown timer for [duration] and pauses playback when it hits 0.
  void startTimer(Duration duration) {
    _cancelTimer();
    if (duration <= Duration.zero) {
      state = const SleepTimerState();
      return;
    }

    state = SleepTimerState(remaining: duration, endOfTrack: false);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final current = state.remaining;
      if (current == null) {
        _cancelTimer();
        return;
      }
      final next = current - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        _cancelTimer();
        state = const SleepTimerState();
        ref.read(playbackStateProvider.notifier).pause();
      } else {
        state = SleepTimerState(remaining: next, endOfTrack: false);
      }
    });
  }

  /// Configures the timer to stop after the current track finishes.
  void setEndOfTrack() {
    _cancelTimer();
    state = const SleepTimerState(remaining: null, endOfTrack: true);
  }

  /// Cancels any active sleep timer.
  void cancel() {
    _cancelTimer();
    state = const SleepTimerState();
  }
}

final sleepTimerProvider =
    NotifierProvider<SleepTimerNotifier, SleepTimerState>(
      SleepTimerNotifier.new,
    );
