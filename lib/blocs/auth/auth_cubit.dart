import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:ccc_flutter/auth_config.dart';
import 'package:ccc_flutter/constants.dart';
import 'package:ccc_flutter/repositories/user_data_repository/user_data_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'auth_state.dart';

/// Holds the app-level signed-in state.
///
/// The signed-in state and the device session are persisted in
/// SharedPreferences so a cold start stays logged in without contacting
/// Google. Google is used only for the interactive login that creates the
/// session.
class AuthCubit extends Cubit<AuthState> {
  final UserDataRepository _userDataRepository;
  GoogleSignInAccount? _account;
  String? _sessionToken;
  int _sessionExpiresAt = 0;
  Future<void>? _initFuture;
  final _signInEventsController =
      StreamController<GoogleSignInAccount>.broadcast();

  AuthCubit({UserDataRepository? userDataRepository})
      : _userDataRepository = userDataRepository ?? UserDataRepository(),
        super(const AuthState.signedOut());

  /// Emitted whenever the Google SDK reports a sign-in. Used by the web
  /// sign-in dialog, where the flow is driven by Google's rendered button.
  Stream<GoogleSignInAccount> get signInEvents =>
      _signInEventsController.stream;

  /// Restores the persisted signed-in state (offline-safe).
  ///
  /// Does not contact Google. Sync keeps using the saved device session until
  /// that session expires.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _sessionToken = prefs.getString(PREFS_AUTH_SESSION_TOKEN);
    _sessionExpiresAt = prefs.getInt(PREFS_AUTH_SESSION_EXPIRES) ?? 0;
    final sessionOk = _hasLiveSession;
    if (!sessionOk) {
      _sessionToken = null;
    }
    if (prefs.getBool(PREFS_AUTH_SIGNED_IN) ?? false) {
      emit(AuthState(
        signedIn: true,
        needsReauth: !sessionOk,
        email: prefs.getString(PREFS_AUTH_EMAIL),
        displayName: prefs.getString(PREFS_AUTH_DISPLAY_NAME),
        photoUrl: prefs.getString(PREFS_AUTH_PHOTO_URL),
      ));
    }
  }

  bool get _hasLiveSession =>
      _sessionToken != null &&
      DateTime.now().millisecondsSinceEpoch < _sessionExpiresAt * 1000;

  /// The device session used for sync, or null when it is missing or expired.
  Future<String?> getSessionToken() async {
    if (_hasLiveSession) {
      return _sessionToken;
    }
    if (_sessionToken == null) {
      final prefs = await SharedPreferences.getInstance();
      _sessionToken = prefs.getString(PREFS_AUTH_SESSION_TOKEN);
      _sessionExpiresAt = prefs.getInt(PREFS_AUTH_SESSION_EXPIRES) ?? 0;
    }
    if (_hasLiveSession) {
      return _sessionToken;
    }
    return null;
  }

  /// Remembers a session created from a Google sign-in. Other devices are left
  /// alone; this replaces only the session stored on this phone.
  Future<void> saveSession(String token, int expiresAt) async {
    _sessionToken = token;
    _sessionExpiresAt = expiresAt;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(PREFS_AUTH_SESSION_TOKEN, token);
    await prefs.setInt(PREFS_AUTH_SESSION_EXPIRES, expiresAt);
    if (state.signedIn && state.needsReauth) {
      emit(AuthState(
        signedIn: true,
        email: state.email,
        displayName: state.displayName,
        photoUrl: state.photoUrl,
      ));
    }
  }

  /// Drops the device session and asks for Google sign-in again. Local account
  /// data stays where it is.
  Future<void> markSessionExpired() async {
    _sessionToken = null;
    _sessionExpiresAt = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(PREFS_AUTH_SESSION_TOKEN);
    await prefs.remove(PREFS_AUTH_SESSION_EXPIRES);
    if (state.signedIn) {
      emit(AuthState(
        signedIn: true,
        needsReauth: true,
        email: state.email,
        displayName: state.displayName,
        photoUrl: state.photoUrl,
      ));
    }
  }

  /// Initializes the Google Sign-In SDK (once). Public so the web login flow
  /// can await it before rendering Google's sign-in button.
  Future<void> ensureInitialized() {
    return _initFuture ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      await GoogleSignIn.instance.initialize(
        clientId: kIsWeb ? GOOGLE_WEB_CLIENT_ID : null,
        serverClientId: kIsWeb ? null : GOOGLE_WEB_CLIENT_ID,
      );
      GoogleSignIn.instance.authenticationEvents
          .listen(_onAuthenticationEvent, onError: (_) {});
    } catch (e) {
      // Allow a later retry instead of caching the failure forever.
      _initFuture = null;
      rethrow;
    }
  }

  void _onAuthenticationEvent(GoogleSignInAuthenticationEvent event) {
    switch (event) {
      case GoogleSignInAuthenticationEventSignIn():
        _account = event.user;
        _signInEventsController.add(event.user);
      case GoogleSignInAuthenticationEventSignOut():
        _account = null;
    }
  }

  /// Starts the interactive sign-in flow (Android/iOS). Returns null if the
  /// user canceled. On web the flow is driven by [signInEvents] instead.
  Future<GoogleSignInAccount?> signInInteractive() async {
    await ensureInitialized();
    try {
      _account =
          await GoogleSignIn.instance.authenticate(scopeHint: const ['email']);
      return _account;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    }
  }

  /// Marks the account as signed in at the app level. Called only after the
  /// post-login sync flow succeeded.
  Future<void> completeSignIn(GoogleSignInAccount account) async {
    _account = account;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PREFS_AUTH_SIGNED_IN, true);
    await prefs.setString(PREFS_AUTH_EMAIL, account.email);
    if (account.displayName != null) {
      await prefs.setString(PREFS_AUTH_DISPLAY_NAME, account.displayName!);
    } else {
      await prefs.remove(PREFS_AUTH_DISPLAY_NAME);
    }
    if (account.photoUrl != null) {
      await prefs.setString(PREFS_AUTH_PHOTO_URL, account.photoUrl!);
    } else {
      await prefs.remove(PREFS_AUTH_PHOTO_URL);
    }
    emit(AuthState(
      signedIn: true,
      email: account.email,
      displayName: account.displayName,
      photoUrl: account.photoUrl,
    ));
  }

  Future<void> signOut() async {
    final token = _sessionToken;
    if (token != null) {
      try {
        await _userDataRepository.deleteSession(token);
      } catch (_) {}
    }
    try {
      await ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    _account = null;
    _sessionToken = null;
    _sessionExpiresAt = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PREFS_AUTH_SIGNED_IN, false);
    await prefs.remove(PREFS_AUTH_EMAIL);
    await prefs.remove(PREFS_AUTH_DISPLAY_NAME);
    await prefs.remove(PREFS_AUTH_PHOTO_URL);
    await prefs.remove(PREFS_AUTH_SESSION_TOKEN);
    await prefs.remove(PREFS_AUTH_SESSION_EXPIRES);
    emit(const AuthState.signedOut());
  }

  @override
  Future<void> close() {
    _signInEventsController.close();
    return super.close();
  }
}
