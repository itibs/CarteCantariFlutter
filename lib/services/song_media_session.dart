import 'package:audio_service/audio_service.dart';
import 'package:ccc_flutter/models/song.dart';
import 'package:ccc_flutter/services/song_media_session_support.dart';
import 'package:ccc_flutter/services/song_playback_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

const _notificationsChannel =
    MethodChannel('ro.ber.ccc_flutter/notifications');

/// Android media-session bridge for song playback.
///
/// Call [init] once at startup. It registers the media session only on Android.
class SongMediaSession {
  SongMediaSession._();

  static final SongMediaSession instance = SongMediaSession._();

  SongPlaybackHandler? _handler;
  bool _initialized = false;

  bool get isActive => _initialized && _handler != null;

  Future<void> init() async {
    if (_initialized || kIsWeb || !songMediaSessionSupported) {
      return;
    }
    try {
      _handler = await AudioService.init(
        builder: SongPlaybackHandler.new,
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'ro.ber.cartecantari.audio',
          androidNotificationChannelName: 'Redare cântări',
          androidNotificationIcon: 'drawable/ic_stat_song',
          // Keep the foreground service while paused so the notification
          // can resume playback after the user has left the app.
          androidStopForegroundOnPause: false,
        ),
      );
      _initialized = true;
    } catch (error, stackTrace) {
      debugPrint('Song media session init failed: $error\n$stackTrace');
      _handler = null;
      _initialized = false;
    }
  }

  Future<void> attach({
    required AudioPlayer player,
    required Song song,
  }) async {
    final handler = _handler;
    if (!_initialized || handler == null) {
      return;
    }
    await _ensureNotificationPermission();
    await handler.bind(
      player,
      mediaItemForSong(song, duration: player.duration),
    );
  }

  Future<void> detach() async {
    final handler = _handler;
    if (handler == null) {
      return;
    }
    await handler.unbind();
  }

  void detachSync() {
    _handler?.unbindSync();
  }

  Future<void> _ensureNotificationPermission() async {
    try {
      await _notificationsChannel.invokeMethod('ensureNotificationPermission');
    } catch (_) {
      // In-app playback still works if the permission prompt is unavailable.
    }
  }
}
