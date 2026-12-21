import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/features/expenses/viewmodels/expenses_provider.dart';
import 'package:oftal_web/features/sales_history/viewmodels/sales_history_provider.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_provider.dart';
import 'package:oftal_web/features/settings/viewmodels/sales_by_seller_provider.dart';
import 'package:oftal_web/shared/models/profile_model.dart';
import 'package:oftal_web/shared/providers/auth_general/auth_state.dart';
import 'package:oftal_web/shared/providers/security_lock/security_lock_provider.dart';
import 'package:oftal_web/shared/services/local_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

final authProvider = NotifierProvider<Auth, AuthState>(Auth.new);

class Auth extends Notifier<AuthState> {
  StreamSubscription<supabase.AuthState>? _authSub;

  @override
  AuthState build() {
    _authSub?.cancel();
    _authSub = supabase.Supabase.instance.client.auth.onAuthStateChange.listen(
      _onAuthStateChanged,
    );
    ref.onDispose(() {
      _authSub?.cancel();
      _authSub = null;
    });

    Future.microtask(_restoreSession);
    return const AuthState();
  }

  void _onAuthStateChanged(supabase.AuthState event) {
    switch (event.event) {
      case supabase.AuthChangeEvent.signedOut:
        _handleSignedOut();
      case supabase.AuthChangeEvent.tokenRefreshed:
        final token = event.session?.accessToken;
        if (token != null && token != state.token) {
          state = state.copyWith(token: token);
        }
      case supabase.AuthChangeEvent.signedIn:
        final userId = event.session?.user.id;
        if (userId != null && state.profile?.id != userId) {
          Future.microtask(() async {
            await _fetchUserProfile(
              userId,
              fallbackEmail: event.session?.user.email,
            );
            state = state.copyWith(
              token: event.session?.accessToken,
              status: AuthStatus.authenticated,
            );
          });
        }
      default:
        break;
    }
  }

  Future<ProfileModel?> _fetchUserProfile(
    String userId, {
    String? fallbackEmail,
  }) async {
    try {
      final response = await supabase.Supabase.instance.client
          .from('perfiles')
          .select()
          .eq('id', userId);
      if (response.isEmpty) return null;
      final raw = ProfileModel.fromJson(
        Map<String, Object?>.from(response.first),
      );
      final sessionEmail =
          fallbackEmail ??
          supabase.Supabase.instance.client.auth.currentUser?.email;
      final profile =
          (raw.email == null || raw.email!.trim().isEmpty) &&
              sessionEmail != null &&
              sessionEmail.trim().isNotEmpty
          ? raw.copyWith(email: sessionEmail.trim())
          : raw;
      await LocalStorage.saveProfile(profile);
      state = state.copyWith(profile: profile);
      return profile;
    } catch (e) {
      debugPrint('error al obtener datos del usuario $e');
      return null;
    }
  }

  Future<void> login(String email, String password) async {
    final loginResponse = await supabase.Supabase.instance.client.auth
        .signInWithPassword(
          email: email,
          password: password,
        );

    final newUserId = loginResponse.user?.id;
    if (state.profile?.id != null && state.profile?.id != newUserId) {
      _resetSessionScopedProviders();
    }

    state = state.copyWith(
      token: loginResponse.session?.accessToken,
      authResponse: loginResponse,
    );

    if (newUserId != null && newUserId.isNotEmpty) {
      await _fetchUserProfile(
        newUserId,
        fallbackEmail: loginResponse.user?.email ?? email,
      );
    }

    state = state.copyWith(status: AuthStatus.authenticated);
  }

  Future<bool> _restoreSession() async {
    final session = supabase.Supabase.instance.client.auth.currentSession;

    if (session == null || session.isExpired) {
      await LocalStorage.removeProfile();
      state = const AuthState(status: AuthStatus.notAuthenticated);
      return false;
    }

    final sessionEmail = session.user.email?.trim();
    final cached = await LocalStorage.getProfile();
    if (cached.id == session.user.id) {
      final hydrated =
          (cached.email == null || cached.email!.trim().isEmpty) &&
              sessionEmail != null &&
              sessionEmail.isNotEmpty
          ? cached.copyWith(email: sessionEmail)
          : cached;
      state = state.copyWith(
        token: session.accessToken,
        profile: hydrated,
      );
    } else {
      state = state.copyWith(token: session.accessToken);
    }

    await _fetchUserProfile(session.user.id, fallbackEmail: sessionEmail);
    state = state.copyWith(status: AuthStatus.authenticated);
    return true;
  }

  /// Actualiza en memoria y caché local las banderas de bloqueo de seguridad del perfil.
  Future<void> updateSecurityLocks({
    required bool protectSettings,
    required bool protectDashboard,
  }) async {
    final current = state.profile;
    if (current == null) return;
    final updated = current.copyWith(
      protectSettings: protectSettings,
      protectDashboard: protectDashboard,
    );
    state = state.copyWith(profile: updated);
    await LocalStorage.saveProfile(updated);
  }

  /// Limpia los providers `keepAlive` de negocio que no observan `authProvider` para evitar
  /// fugas de estado entre usuarios distintos en equipos compartidos de mostrador.
  /// (Los providers que usan `ref.watch(authProvider.select(...))` se recalculan solos.)
  void _resetSessionScopedProviders() {
    ref.read(securityLockProvider.notifier).lock();
    ref.invalidate(salesHistoryProvider);
    ref.invalidate(expensesProvider);
    ref.invalidate(sellProvider);
    ref.invalidate(salesBySellerProvider);
  }

  void _handleSignedOut() {
    if (state.status == AuthStatus.notAuthenticated && state.profile == null) {
      return;
    }
    state = const AuthState(status: AuthStatus.notAuthenticated);
    _resetSessionScopedProviders();
    Future.microtask(LocalStorage.removeProfile);
  }

  Future<void> logout() async {
    // 1. Cambia el estado de inmediato para que GoRouter redirija a `/auth/login`
    //    y ningún provider invalidado vuelva a pedir datos con la sesión saliente.
    state = const AuthState(status: AuthStatus.notAuthenticated);
    _resetSessionScopedProviders();

    // 2. Cierra la sesión en Supabase con respaldo local: incluso si falla la petición
    //    remota (red/403/sesión expirada), se limpia la sesión del navegador.
    try {
      await supabase.Supabase.instance.client.auth.signOut();
    } catch (e) {
      debugPrint('signOut remoto falló ($e); limpiando sesión local');
      try {
        await supabase.Supabase.instance.client.auth.signOut(
          scope: supabase.SignOutScope.local,
        );
      } catch (_) {}
    } finally {
      await LocalStorage.removeProfile();
    }
  }
}
