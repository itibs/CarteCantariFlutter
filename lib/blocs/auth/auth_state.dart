part of 'auth_cubit.dart';

class AuthState extends Equatable {
  final bool signedIn;
  final bool needsReauth;
  final String? email;
  final String? displayName;
  final String? photoUrl;

  const AuthState({
    required this.signedIn,
    this.needsReauth = false,
    this.email,
    this.displayName,
    this.photoUrl,
  });

  const AuthState.signedOut() : this(signedIn: false);

  @override
  List<Object?> get props =>
      [signedIn, needsReauth, email, displayName, photoUrl];
}
