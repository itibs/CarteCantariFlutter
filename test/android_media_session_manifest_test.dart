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
    expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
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
    expect(activity, contains('ensureNotificationPermission'));
    expect(activity, contains('dismissSongMediaNotification'));
    expect(
        activity, contains('SongMediaForeground.leaveAndRemoveNotification'));
    expect(activity, contains('POST_NOTIFICATIONS'));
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

  test('Media notification uses a reset icon instead of the app book', () {
    final session =
        File('lib/services/song_media_session.dart').readAsStringSync();
    final keep =
        File('android/app/src/main/res/raw/keep.xml').readAsStringSync();
    final icon = File('android/app/src/main/res/drawable/ic_stat_song.xml')
        .readAsStringSync();

    expect(
        session, contains("androidNotificationIcon: 'drawable/ic_stat_song'"));
    expect(session, isNot(contains('artUri')));
    expect(keep, contains('@drawable/ic_stat_song'));
    expect(icon, contains('M12,5V1L7,6l5,5V7'));
    expect(icon, isNot(contains('book')));
    expect(
      File('android/app/src/main/res/drawable/ic_stat_song.xml').existsSync(),
      isTrue,
    );
    for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      expect(
        File('android/app/src/main/res/drawable-$density/ic_stat_song.png')
            .existsSync(),
        isFalse,
      );
    }
  });
}
