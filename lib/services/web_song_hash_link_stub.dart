/// Phone and desktop builds leave the URL alone.
void configureWebSongHash() {}

/// Current song id from the URL hash. Always null off the web.
String? currentSongIdFromHash() => null;

/// Current page URL, including the song hash. Empty off the web.
String currentPageUrl() => '';

/// Writes [songId] into the URL hash. No-op off the web.
void setSongHash(String songId) {}

/// Removes the song hash. No-op off the web.
///
/// When [songId] is set, the hash is cleared only if it still names that song.
void clearSongHash([String? songId]) {}

/// Listens for hash changes. No-op off the web.
void listenToSongHash(void Function() onChanged) {}

/// Stops listening for hash changes. No-op off the web.
void stopListeningToSongHash() {}
