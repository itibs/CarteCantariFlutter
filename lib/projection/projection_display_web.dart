import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/scheduler.dart';
import 'package:web/web.dart';

StreamSubscription<MouseEvent>? _contextMenu;
JSFunction? _fullscreenListener;
String? _previousCursor;
void Function()? _onBrowserFullscreenExit;

/// Set while we call exitFullscreen ourselves (the F key, or closing the
/// route). The browser does not deliver the Esc that leaves fullscreen, so
/// that event closes the projection unless this is set.
var _ignoreFullscreenExit = false;

void setProjectionFullscreenExitHandler(void Function()? onExit) {
  _onBrowserFullscreenExit = onExit;
}

/// Hides the browser chrome and the pointer, the way a lyric output does.
void enterProjectionDisplay() {
  _listenForFullscreenExit();
  _requestFullscreen();
  _hideCursor();
  _blockContextMenu();
}

void leaveProjectionDisplay() {
  _contextMenu?.cancel();
  _contextMenu = null;
  _stopListeningForFullscreenExit();
  _onBrowserFullscreenExit = null;
  _restoreCursor();
  _exitFullscreen();
}

void toggleProjectionFullscreen() {
  try {
    if (document.fullscreenElement == null) {
      _requestFullscreen();
    } else {
      _exitFullscreen();
    }
  } catch (_) {
    // The browser can reject fullscreen without a user gesture.
  }
}

void _requestFullscreen() {
  try {
    final root = document.documentElement;
    if (root == null) return;
    root.requestFullscreen().toDart.catchError((Object _) => null);
  } catch (_) {
    // Fullscreen is optional; the route still covers the window.
  }
}

void _listenForFullscreenExit() {
  if (_fullscreenListener != null) return;
  // package:web's onFullscreenChange listens for the prefixed
  // webkitfullscreenchange event. Chrome and Edge fire fullscreenchange
  // and never the prefixed one, so Esc leaving fullscreen was invisible.
  _fullscreenListener = ((Event _) {
    _handleFullscreenChange();
  }).toJS;
  document.addEventListener('fullscreenchange', _fullscreenListener, true.toJS);
}

void _stopListeningForFullscreenExit() {
  final listener = _fullscreenListener;
  if (listener != null) {
    document.removeEventListener('fullscreenchange', listener, true.toJS);
  }
  _fullscreenListener = null;
}

void _handleFullscreenChange() {
  if (document.fullscreenElement != null) return;
  if (_ignoreFullscreenExit) return;
  final exit = _onBrowserFullscreenExit;
  if (exit == null) return;
  // The DOM callback arrives outside the widget tree. Schedule the pop on
  // the next Flutter frame so the navigator actually rebuilds.
  SchedulerBinding.instance.scheduleFrameCallback((_) => exit());
  SchedulerBinding.instance.scheduleFrame();
}

void _exitFullscreen() {
  try {
    if (document.fullscreenElement == null) return;
    _ignoreFullscreenExit = true;
    document.exitFullscreen().toDart.whenComplete(() {
      SchedulerBinding.instance.scheduleFrameCallback((_) {
        _ignoreFullscreenExit = false;
      });
      SchedulerBinding.instance.scheduleFrame();
    });
  } catch (_) {
    _ignoreFullscreenExit = false;
  }
}

void _hideCursor() {
  try {
    final style = document.body?.style;
    if (style == null) return;
    _previousCursor = style.getPropertyValue('cursor');
    style.setProperty('cursor', 'none');
  } catch (_) {
    // Cursor hiding is cosmetic.
  }
}

void _restoreCursor() {
  try {
    final style = document.body?.style;
    if (style == null) return;
    final previous = _previousCursor;
    if (previous == null || previous.isEmpty) {
      style.removeProperty('cursor');
    } else {
      style.setProperty('cursor', previous);
    }
  } catch (_) {
    // Restoring the cursor is cosmetic.
  }
}

void _blockContextMenu() {
  if (_contextMenu != null) return;
  final root = document.documentElement;
  if (root == null) return;
  _contextMenu = root.onContextMenu.listen((event) {
    event.preventDefault();
  });
}
