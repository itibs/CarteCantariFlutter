import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android manifest declares the media session service and permissions',
      () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

    expect(manifest, contains('android.permission.WAKE_LOCK'));
    expect(manifest, contains('android.permission.FOREGROUND_SERVICE'));
    expect(
      manifest,
      contains('android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK'),
    );
    expect(manifest, isNot(contains('android.permission.POST_NOTIFICATIONS')));
    expect(manifest, contains('android:name=".MainActivity"'));
    expect(manifest, contains('com.ryanheise.audioservice.AudioService'));
    expect(manifest, contains('android:foregroundServiceType="mediaPlayback"'));
    expect(
      manifest,
      contains('com.ryanheise.audioservice.MediaButtonReceiver'),
    );
    expect(manifest, contains('android.media.browse.MediaBrowserService'));
    expect(manifest, contains('android.intent.action.MEDIA_BUTTON'));
  });

  test('Android activity hosts the audio service engine', () {
    final activity = File(
      'android/app/src/main/kotlin/ro/ber/ccc_flutter/MainActivity.kt',
    ).readAsStringSync();

    expect(activity, contains('AudioServiceActivity'));
    expect(activity, contains('dismissSongMediaNotification'));
    expect(
        activity, contains('SongMediaForeground.leaveAndRemoveNotification'));
    expect(activity, isNot(contains('ensureNotificationPermission')));
    expect(activity, isNot(contains('requestPermissions')));
    expect(activity, isNot(contains('POST_NOTIFICATIONS')));
  });

  test('Opening the player does not request notification permission', () {
    final session =
        File('lib/services/song_media_session.dart').readAsStringSync();

    expect(session, contains('handler.bind('));
    expect(session, isNot(contains('ensureNotificationPermission')));
    expect(session, isNot(contains('POST_NOTIFICATIONS')));
  });

  test('Hiding the player leaves the audio foreground service', () {
    final helper = File(
      'android/app/src/main/kotlin/ro/ber/ccc_flutter/SongMediaForeground.kt',
    ).readAsStringSync();

    expect(helper, contains('STOP_FOREGROUND_REMOVE'));
    expect(helper, contains('notificationCreated'));
    expect(helper, contains('wakeLock'));
    expect(helper, contains('catch (_: Throwable)'));
  });

  test('Media notification uses the app book icon', () {
    final session =
        File('lib/services/song_media_session.dart').readAsStringSync();
    final keep =
        File('android/app/src/main/res/raw/keep.xml').readAsStringSync();

    expect(
        session, contains("androidNotificationIcon: 'drawable/ic_stat_song'"));
    expect(session, isNot(contains('artUri')));
    expect(keep, contains('@drawable/ic_stat_song'));
    expect(
      File('android/app/src/main/res/drawable-xxxhdpi/ic_stat_song.png')
          .existsSync(),
      isTrue,
    );
    expect(
      File('android/app/src/main/res/drawable/ic_stat_song.xml').existsSync(),
      isFalse,
    );
  });
}
