import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:just_audio/just_audio.dart';

const songMediaAlbum = 'Carte Cantari Carol';

MediaItem mediaItemForSong(Song song, {Duration? duration}) {
  final author = song.author?.trim();
  return MediaItem(
    id: song.audioUrl ?? song.id,
    album: songMediaAlbum,
    title: song.fullTitle,
    artist: (author == null || author.isEmpty) ? songMediaAlbum : author,
    duration: duration,
  );
}

PlaybackState songPlaybackState({
  required bool playing,
  required ProcessingState processingState,
  required Duration position,
  required Duration bufferedPosition,
  required double speed,
  int? queueIndex,
}) {
  final isPlaying =
      playing && processingState != ProcessingState.completed;
  return PlaybackState(
    controls: [
      if (isPlaying) MediaControl.pause else MediaControl.play,
    ],
    systemActions: const {
      MediaAction.seek,
    },
    androidCompactActionIndices: const [0],
    processingState: const {
      ProcessingState.idle: AudioProcessingState.idle,
      ProcessingState.loading: AudioProcessingState.loading,
      ProcessingState.buffering: AudioProcessingState.buffering,
      ProcessingState.ready: AudioProcessingState.ready,
      ProcessingState.completed: AudioProcessingState.completed,
    }[processingState]!,
    playing: isPlaying,
    updatePosition: position,
    bufferedPosition: bufferedPosition,
    speed: speed,
    queueIndex: queueIndex,
  );
}

/// Connects the song [AudioPlayer] to Android's media session so the
/// notification, lock screen, and headset buttons can pause and resume.
class SongPlaybackHandler extends BaseAudioHandler with SeekHandler {
  AudioPlayer? _player;
  StreamSubscription<PlaybackEvent>? _eventSub;
  StreamSubscription<Duration?>? _durationSub;
  int _bindGeneration = 0;

  AudioPlayer? get player => _player;

  Future<void> bind(AudioPlayer player, MediaItem item) async {
    await unbind();
    final generation = ++_bindGeneration;
    _player = player;
    mediaItem.add(item);
    _eventSub = player.playbackEventStream.listen(
      (_) => _broadcastState(generation),
      onError: (Object _, StackTrace __) {
        if (generation != _bindGeneration) {
          return;
        }
        playbackState.add(
          playbackState.value.copyWith(
            processingState: AudioProcessingState.error,
            playing: false,
          ),
        );
      },
    );
    _durationSub = player.durationStream.listen((duration) {
      if (generation != _bindGeneration) {
        return;
      }
      final current = mediaItem.value;
      if (current != null && duration != null) {
        mediaItem.add(current.copyWith(duration: duration));
      }
    });
    _broadcastState(generation);
  }

  Future<void> unbind() async {
    _bindGeneration++;
    await _eventSub?.cancel();
    await _durationSub?.cancel();
    _clearSession();
  }

  void unbindSync() {
    _bindGeneration++;
    _eventSub?.cancel();
    _durationSub?.cancel();
    _clearSession();
  }

  void _clearSession() {
    _eventSub = null;
    _durationSub = null;
    _player = null;
    mediaItem.add(null);
    playbackState.add(
      PlaybackState(
        processingState: AudioProcessingState.idle,
        playing: false,
      ),
    );
  }

  @override
  Future<void> play() async {
    final player = _player;
    if (player == null) {
      return;
    }
    if (player.processingState == ProcessingState.completed) {
      await player.seek(Duration.zero);
    }
    await player.play();
  }

  @override
  Future<void> pause() async {
    await _player?.pause();
  }

  @override
  Future<void> seek(Duration position) async {
    await _player?.seek(position);
  }

  @override
  Future<void> stop() async {
    final player = _player;
    if (player != null) {
      await player.pause();
      await player.stop();
    }
    await super.stop();
  }

  void _broadcastState(int generation) {
    final player = _player;
    if (player == null || generation != _bindGeneration) {
      return;
    }
    playbackState.add(
      songPlaybackState(
        playing: player.playing,
        processingState: player.processingState,
        position: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
      ),
    );
  }
}
