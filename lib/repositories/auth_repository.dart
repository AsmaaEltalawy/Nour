
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  AuthRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  // Current authenticated user
  User? get currentUser => _client.auth.currentUser;

  // Authentication state changes
  Stream<AuthState> get authStateChanges =>
      _client.auth.onAuthStateChange;

  // Sign in
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Sign up
  Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
    );
  }

  // Send password reset link
  Future<void> sendPasswordResetLink({
    required String email,
  }) {
    return _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: 'com.example.nour://reset-password',
    );
  }

  // Verify OTP (kept in case OTP recovery is needed)
  Future<void> verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) {
    return _client.auth.verifyOTP(
      email: email.trim(),
      token: otp.trim(),
      type: OtpType.recovery,
    );
  }

  // Update password
  Future<UserResponse> updatePassword({
    required String password,
    String? currentPassword,
  }) async {
    if (_client.auth.currentSession == null) {
      throw Exception(
        'No active session. Please open the password reset link again.',
      );
    }

    if (password.length < 6) {
      throw Exception(
        'Password must be at least 6 characters.',
      );
    }

    // Recovery flow: no current password is required.
    // Normal password change: current password may be supplied.
    return await _client.auth.updateUser(
      UserAttributes(
        password: password,
        currentPassword: currentPassword,
      ),
    );
  }

  // Delete account
  Future<void> deleteAccount() async {
    await _client.rpc('delete_my_account');
  }

  // Sign out
  Future<void> signOut({
    SignOutScope scope = SignOutScope.global,
  }) {
    return _client.auth.signOut(scope: scope);
  }
}
