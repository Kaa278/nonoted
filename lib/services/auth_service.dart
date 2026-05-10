import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/supabase_client.dart';

class AuthService {
  String _aliasEmail(String email) {
    if (!email.contains('@')) return email;
    final parts = email.split('@');
    final local = parts[0];
    final domain = parts[1];
    if (local.contains('+')) return email; // Already aliased
    return '$local+nonoted@$domain';
  }

  Future<void> init() async {
    // Supabase handles session automatically
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    // Register with Supabase Auth
    final response = await supabase.auth.signUp(
      email: _aliasEmail(email),
      password: password,
    );

    if (response.user == null) {
      throw Exception('Gagal mendaftar, silakan coba lagi.');
    }

    // Insert to profiles (no password stored here)
    await supabase.from('nonoted_profiles').insert({
      'id': response.user!.id,
      'email': email,
      'display_name': displayName,
      'updated_at': DateTime.now().toIso8601String(),
    });

    return true;
  }

  Future<bool> verifyOTP({required String email, required String token}) async {
    final response = await supabase.auth.verifyOTP(
      email: _aliasEmail(email),
      token: token,
      type: OtpType.signup,
    );
    return response.user != null;
  }

  Future<void> resendOTP({required String email}) async {
    await supabase.auth.resend(
      email: _aliasEmail(email),
      type: OtpType.signup,
    );
  }

  Future<bool> signIn({required String email, required String password}) async {
    final response = await supabase.auth.signInWithPassword(
      email: _aliasEmail(email),
      password: password,
    );

    if (response.user == null) {
      throw Exception('Gagal login, silakan coba lagi.');
    }

    return true;
  }

  Future<void> signOut() async {
    await supabase.auth.signOut();
  }

  bool get isLoggedIn => supabase.auth.currentSession != null;
  String? get currentUserId => supabase.auth.currentUser?.id;
  String? get currentEmail => supabase.auth.currentUser?.email;
}
