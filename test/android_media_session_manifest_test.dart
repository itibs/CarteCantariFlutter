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
    expect(activity, contains('POST_NOTIFICATIONS'));
  });
}
