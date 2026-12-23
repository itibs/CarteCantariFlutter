import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/services/song_media_session.dart';
import 'package:ccc_flutter/services/song_playback_handler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';

class MockAudioPlayer extends Mock implements AudioPlayer {}

Song _song({String? author, String? audioUrl}) {
  return Song(
    bookId: 'CC',
    title: 'Mare ești',
    number: 12,
    author: author,
    text: 'text',
    searchableTitle: 'mare esti',
    searchableText: 'text',
    audioUrl: audioUrl ?? 'https://example.com/song.mp3',
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(Duration.zero);
  });

  group('mediaItemForSong', () {
    test('uses the song title, author, and audio url', () {
      final item = mediaItemForSong(
        _song(author: 'Autor'),
        duration: const Duration(minutes: 3),
      );

      expect(item.id, 'https://example.com/song.mp3');
      expect(item.title, 'CC 12. Mare ești');
      expect(item.artist, 'Autor');
      expect(item.album, songMediaAlbum);
      expect(item.duration, const Duration(minutes: 3));
      expect(item.artUri, isNull);
    });

    test('falls back to the album name when the author is missing', () {
      expect(mediaItemForSong(_song()).artist, songMediaAlbum);
      expect(mediaItemForSong(_song(author: '  ')).artist, songMediaAlbum);
    });
  });

  group('songPlaybackState', () {
    test('shows pause while the song is playing', () {
      final state = songPlaybackState(
        playing: true,
        processingState: ProcessingState.ready,
        position: const Duration(seconds: 12),
        bufferedPosition: const Duration(seconds: 20),
        speed: 1,
      );

      expect(state.playing, isTrue);
      expect(state.controls, [MediaControl.pause]);
      expect(state.processingState, AudioProcessingState.ready);
      expect(state.systemActions, contains(MediaAction.seek));
    });

    test('shows play while the song is paused', () {
      final state = songPlaybackState(
        playing: false,
        processingState: ProcessingState.ready,
        position: Duration.zero,
        bufferedPosition: Duration.zero,
        speed: 1,
      );

      expect(state.playing, isFalse);
      expect(state.controls, [MediaControl.play]);
    });

    test('treats a completed track as not playing so it can be resumed', () {
      final state = songPlaybackState(
        playing: true,
        processingState: ProcessingState.completed,
        position: const Duration(minutes: 3),
        bufferedPosition: const Duration(minutes: 3),
        speed: 1,
      );

      expect(state.playing, isFalse);
      expect(state.controls, [MediaControl.play]);
      expect(state.processingState, AudioProcessingState.completed);
    });
  });

  group('SongPlaybackHandler', () {
    late MockAudioPlayer player;
    late SongPlaybackHandler handler;

    setUp(() {
      player = MockAudioPlayer();
      handler = SongPlaybackHandler();
      when(() => player.playing).thenReturn(false);
      when(() => player.processingState).thenReturn(ProcessingState.ready);
      when(() => player.position).thenReturn(Duration.zero);
      when(() => player.bufferedPosition).thenReturn(Duration.zero);
      when(() => player.speed).thenReturn(1);
      when(() => player.playbackEventStream)
          .thenAnswer((_) => const Stream<PlaybackEvent>.empty());
      when(() => player.durationStream).thenAnswer(
          (_) => Stream<Duration?>.value(const Duration(minutes: 2)));
      when(() => player.play()).thenAnswer((_) async {});
      when(() => player.pause()).thenAnswer((_) async {});
      when(() => player.stop()).thenAnswer((_) async {});
      when(() => player.seek(any())).thenAnswer((_) async {});
    });

    test('pause and play from the media session reach the bound player',
        () async {
      await handler.bind(player, mediaItemForSong(_song(author: 'Autor')));

      await handler.pause();
      await handler.play();

      verify(() => player.pause()).called(1);
      verify(() => player.play()).called(1);
      expect(handler.mediaItem.value?.title, 'CC 12. Mare ești');
    });

    test('play after completion seeks to the start first', () async {
      when(() => player.processingState).thenReturn(ProcessingState.completed);
      await handler.bind(player, mediaItemForSong(_song()));

      await handler.play();

      verify(() => player.seek(Duration.zero)).called(1);
      verify(() => player.play()).called(1);
    });

    test('seek from the lock screen moves the bound player', () async {
      await handler.bind(player, mediaItemForSong(_song()));

      await handler.seek(const Duration(seconds: 42));

      verify(() => player.seek(const Duration(seconds: 42))).called(1);
    });

    test('unbind stops routing media buttons to the player', () async {
      await handler.bind(player, mediaItemForSong(_song()));
      await handler.unbind();

      await handler.pause();
      await handler.play();

      verifyNever(() => player.pause());
      verifyNever(() => player.play());
      expect(handler.mediaItem.value, isNull);
      expect(handler.playbackState.value.processingState,
          AudioProcessingState.idle);
      expect(handler.playbackState.value.playing, isFalse);
      expect(handler.playbackState.value.controls, isEmpty);
    });

    test('a late player event after unbind does not restore media controls',
        () async {
      final events = StreamController<PlaybackEvent>.broadcast();
      addTearDown(events.close);
      when(() => player.playbackEventStream).thenAnswer((_) => events.stream);
      when(() => player.playing).thenReturn(true);

      await handler.bind(player, mediaItemForSong(_song()));
      expect(handler.playbackState.value.controls, [MediaControl.pause]);

      await handler.unbind();
      events.add(PlaybackEvent());
      await Future<void>.delayed(Duration.zero);

      expect(handler.mediaItem.value, isNull);
      expect(handler.playbackState.value.processingState,
          AudioProcessingState.idle);
      expect(handler.playbackState.value.controls, isEmpty);
    });
  });

  test('media session stays inactive until Android init runs', () async {
    expect(SongMediaSession.instance.isActive, isFalse);
    await SongMediaSession.instance.attach(
      player: MockAudioPlayer(),
      song: _song(),
    );
    await SongMediaSession.instance.detach();
  });
}
