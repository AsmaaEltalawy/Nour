import 'package:nour/repositories/auth_repository.dart';
import 'package:nour/repositories/profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._();

  static final AuthRepository _authRepository = AuthRepository();
  static final ProfileRepository _profileRepository = ProfileRepository();

  static User? get currentUser => _authRepository.currentUser;

  static Stream<AuthState> get authStateChanges =>
      _authRepository.authStateChanges;

  // Login
  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _authRepository.signIn(email: email, password: password);
  }

  // Get current user's profile
  static Future<Map<String, dynamic>?> getCurrentProfile() async {
    return _profileRepository.getCurrentProfile();
  }

  // Check if current user is Admin
  static Future<bool> isAdmin() async {
    final profile = await getCurrentProfile();

    return profile?['role'] == 'admin';
  }

  // Sign Up (we will remove it after checking its usages)
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) {
    return _authRepository.signUp(email: email, password: password);
  }

  static Future<void> sendPasswordResetLink({required String email}) async {
    await _authRepository.sendPasswordResetLink(email: email);
  }

  static Future<void> verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) async {
    await _authRepository.verifyPasswordResetOtp(email: email, otp: otp);
  }

  static Future<UserResponse> updatePassword({
    required String password,
    String? currentPassword,
  }) {
    return _authRepository.updatePassword(
      password: password,
      currentPassword: currentPassword,
    );
  }

  static Future<void> deleteAccount() async {
    await _authRepository.deleteAccount();
  }

  static Future<void> signOut({SignOutScope scope = SignOutScope.global}) =>
      _authRepository.signOut(scope: scope);
}
