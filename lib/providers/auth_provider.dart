import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';

import '../models/profile_model.dart';
import '../services/profile_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();
  bool _isLoading = false;
  String? _errorMessage;
  ProfileModel? _userProfile;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    _setLoading(true);
    await _authService.init();
    if (_authService.isLoggedIn) {
      await reloadProfile();
    }
    _setLoading(false);
  }

  Future<void> reloadProfile() async {
    if (_authService.currentUserId != null) {
      _userProfile =
          await _profileService.fetchProfile(_authService.currentUserId!);
      debugPrint(
          "📍 AUTH_DEBUG: Current User ID = ${_authService.currentUserId}");
      notifyListeners();
    }
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _authService.isLoggedIn;
  String? get userId => _authService.currentUserId;
  String? get email => _authService.currentEmail;
  ProfileModel? get userProfile => _userProfile;

  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      await _authService.signIn(email: email, password: password);
      await reloadProfile();
      return true;
    } catch (e) {
      _errorMessage = _parseError(e.toString());
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signUp(String email, String password, String displayName) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      await _authService.signUp(
          email: email, password: password, displayName: displayName);
      return true;
    } catch (e) {
      _errorMessage = _parseError(e.toString());
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> verifyRegisterOTP(String email, String token) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final ok = await _authService.verifyOTP(email: email, token: token);
      if (ok) {
        await reloadProfile();
        return true;
      }
      _errorMessage = 'Kode verifikasi salah atau kedaluwarsa.';
      return false;
    } catch (e) {
      _errorMessage = _parseError(e.toString());
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resendRegisterOTP(String email) async {
    try {
      await _authService.resendOTP(email: email);
      return true;
    } catch (e) {
      _errorMessage = _parseError(e.toString());
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _userProfile = null;
    notifyListeners();
  }

  String _parseError(String e) {
    if (e.contains('Invalid login credentials')) {
      return 'Email atau password salah.';
    }
    if (e.contains('User already registered')) return 'Email sudah terdaftar.';
    if (e.contains('Password should be')) return 'Password minimal 6 karakter.';
    if (e.contains('Email not confirmed'))
      return 'Silakan verifikasi email Anda.';
    return 'Terjadi kesalahan autentikasi. Coba lagi.';
  }
}
