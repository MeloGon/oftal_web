import 'package:oftal_web/shared/models/profile_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum AuthStatus {
  checking,
  authenticated,
  notAuthenticated,
}

const Object _unset = Object();

/// Estado de autenticación (clase inmutable estándar, sin codegen).
class AuthState {
  const AuthState({
    this.token,
    this.status = AuthStatus.checking,
    this.authResponse,
    this.profile,
  });

  final String? token;
  final AuthStatus status;
  final AuthResponse? authResponse;
  final ProfileModel? profile;

  AuthState copyWith({
    Object? token = _unset,
    AuthStatus? status,
    Object? authResponse = _unset,
    Object? profile = _unset,
  }) {
    return AuthState(
      token: identical(token, _unset) ? this.token : token as String?,
      status: status ?? this.status,
      authResponse: identical(authResponse, _unset)
          ? this.authResponse
          : authResponse as AuthResponse?,
      profile: identical(profile, _unset) ? this.profile : profile as ProfileModel?,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AuthState &&
            other.token == token &&
            other.status == status &&
            other.authResponse == authResponse &&
            other.profile == profile);
  }

  @override
  int get hashCode => Object.hash(token, status, authResponse, profile);
}
