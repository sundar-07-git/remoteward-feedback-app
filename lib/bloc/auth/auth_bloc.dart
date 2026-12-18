import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/feedback_entry.dart';
import '../../data/services/auth_service.dart';

// ---- Events -------------------------------------------------------------------
sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthStarted extends AuthEvent {
  const AuthStarted();
}

class AuthGoogleSignInRequested extends AuthEvent {
  const AuthGoogleSignInRequested();
}

class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}

// ---- State --------------------------------------------------------------------
enum AuthStatus { unknown, loading, authenticated, unauthenticated }

class AuthState extends Equatable {
  final AuthStatus status;
  final DeviceOwner? owner;
  final String? error;
  const AuthState({this.status = AuthStatus.unknown, this.owner, this.error});

  AuthState copyWith({AuthStatus? status, DeviceOwner? owner, String? error, bool clearError = false}) =>
      AuthState(
        status: status ?? this.status,
        owner: owner ?? this.owner,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [status, owner, error];
}

// ---- Bloc ---------------------------------------------------------------------
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthService _auth;

  AuthBloc(this._auth) : super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<AuthGoogleSignInRequested>(_onSignIn);
    on<AuthSignOutRequested>(_onSignOut);
  }

  Future<void> _onStarted(AuthStarted e, Emitter<AuthState> emit) async {
    final owner = await _auth.currentOwner();
    emit(owner == null
        ? const AuthState(status: AuthStatus.unauthenticated)
        : AuthState(status: AuthStatus.authenticated, owner: owner));
  }

  Future<void> _onSignIn(AuthGoogleSignInRequested e, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    try {
      final owner = await _auth.signInWithGoogle();
      emit(AuthState(status: AuthStatus.authenticated, owner: owner));
    } on AuthFailure catch (f) {
      emit(AuthState(status: AuthStatus.unauthenticated, error: f.message));
    } catch (err) {
      emit(AuthState(status: AuthStatus.unauthenticated, error: 'Google sign-in failed: $err'));
    }
  }

  Future<void> _onSignOut(AuthSignOutRequested e, Emitter<AuthState> emit) async {
    await _auth.signOut();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }
}
