import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileRepository {
  ProfileRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<Map<String, dynamic>?> getCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _client
        .from('profiles')
        .select('id, name, email, role')
        .eq('id', user.id)
        .maybeSingle();
  }

  Future<bool> isAdmin() async {
    final profile = await getCurrentProfile();
    return profile?['role'] == 'admin';
  }

  Future<List<Map<String, dynamic>>> listProfiles() async {
    final response = await _client
        .from('profiles')
        .select('id, name, email, role')
        .order('name');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> createStaff({
    required String name,
    required String email,
    required String password,
  }) {
    return _client.functions
        .invoke(
          'create-user',
          body: {
            'name': name,
            'email': email,
            'password': password,
            'role': 'staff',
          },
        )
        .then((_) {});
  }

  Future<void> updateUser({
    required String userId,
    required String name,
    required String email,
    required String role,
  }) async {
    final response = await _client.functions.invoke(
      'manage-user',
      body: {
        'action': 'update',
        'user_id': userId,
        'name': name,
        'email': email,
        'role': role,
      },
    );
    if (response.data is! Map || response.data['success'] != true) {
      throw StateError('The server did not confirm the user update.');
    }

    final profile = await _client
        .from('profiles')
        .select('name, email, role')
        .eq('id', userId)
        .maybeSingle();
    if (profile == null ||
        profile['name'] != name ||
        profile['email'] != email ||
        profile['role'] != role) {
      throw StateError(
        'The saved profile does not match the submitted values.',
      );
    }
  }

  Future<void> deleteUser(String userId) async {
    await _client.functions.invoke(
      'manage-user',
      body: {'action': 'delete', 'user_id': userId},
    );
  }

  String? get currentUserId => _client.auth.currentUser?.id;
}
