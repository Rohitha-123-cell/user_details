import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'name': fullName.trim(),
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'mobile': phone.trim(),
      },
    );
  }

  Future<void> signOut() => _client.auth.signOut();
}
