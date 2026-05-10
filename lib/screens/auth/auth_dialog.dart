import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/note_provider.dart';
import '../../providers/task_provider.dart';

class AuthDialog extends StatefulWidget {
  final bool initialIsLogin;
  const AuthDialog({super.key, this.initialIsLogin = true});

  @override
  State<AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<AuthDialog> {
  late bool _isLogin;
  bool _isVerifying = false;
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  bool _obscure = true;
  String? _localMessage;
  bool _isError = false;

  // Timer for Resend
  Timer? _resendTimer;
  int _secondsRemaining = 0;

  @override
  void initState() {
    super.initState();
    _isLogin = widget.initialIsLogin;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _otpCtrl.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _setMessage(String? msg, {bool isError = false}) {
    setState(() {
      _localMessage = msg;
      _isError = isError;
    });
  }

  void _startResendTimer() {
    setState(() => _secondsRemaining = 60);
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining == 0) {
        timer.cancel();
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();

    _setMessage(null);

    if (_isLogin) {
      final ok = await auth.signIn(_emailCtrl.text.trim(), _passCtrl.text);
      if (ok && mounted) {
        _handleLoginSuccess(auth);
      } else if (mounted) {
        _setMessage(auth.errorMessage ?? 'Gagal masuk', isError: true);
      }
    } else {
      final ok = await auth.signUp(
          _emailCtrl.text.trim(), _passCtrl.text, _nameCtrl.text.trim());
      if (ok && mounted) {
        setState(() {
          _isVerifying = true;
          _localMessage = 'Kode verifikasi telah dikirim ke email kamu.';
          _isError = false;
        });
        _startResendTimer();
      } else if (mounted) {
        _setMessage(auth.errorMessage ?? 'Gagal mendaftar', isError: true);
      }
    }
  }

  Future<void> _verifyOTP() async {
    if (_otpCtrl.text.length < 6) {
      _setMessage('Masukkan minimal 6 digit kode', isError: true);
      return;
    }

    final auth = context.read<AuthProvider>();
    final ok = await auth.verifyRegisterOTP(
        _emailCtrl.text.trim(), _otpCtrl.text.trim());

    if (ok && mounted) {
      _handleLoginSuccess(auth);
    } else if (mounted) {
      _setMessage(auth.errorMessage ?? 'Kode salah', isError: true);
    }
  }

  Future<void> _resendCode() async {
    if (_secondsRemaining > 0) return;

    final auth = context.read<AuthProvider>();
    final ok = await auth.resendRegisterOTP(_emailCtrl.text.trim());
    if (ok && mounted) {
      _setMessage('Kode baru telah dikirim.');
      _startResendTimer();
    } else if (mounted) {
      _setMessage(auth.errorMessage ?? 'Gagal mengirim ulang', isError: true);
    }
  }

  void _handleLoginSuccess(AuthProvider auth) {
    _setMessage('Berhasil! Tunggu sebentar...');
    final uid = auth.userId;
    if (uid != null) {
      context.read<NoteProvider>().syncLocalStorage(uid);
      context.read<TaskProvider>().syncLocalStorage(uid);
    }
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 48, 28, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Logo
                    Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryLight],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          _isVerifying
                              ? Icons.verified_user_rounded
                              : Icons.edit_note_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Header
                    Center(
                      child: Column(
                        children: [
                          Text(
                            _isVerifying
                                ? 'Verifikasi Email'
                                : (_isLogin
                                    ? 'Selamat datang'
                                    : 'Buat akun baru'),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: AppColors.grey900,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isVerifying
                                ? 'Masukkan kode yang dikirim ke\n${_emailCtrl.text}'
                                : (_isLogin
                                    ? 'Masuk ke akun Nonoted kamu'
                                    : 'Bergabung dengan Nonoted sekarang'),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: AppColors.grey500,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Error/Info Message
                    if (_localMessage != null) ...[
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: _isError
                              ? AppColors.error.withOpacity(0.08)
                              : AppColors.success.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _isError
                                ? AppColors.error.withOpacity(0.2)
                                : AppColors.success.withOpacity(0.2),
                          ),
                        ),
                        child: Text(
                          _localMessage!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color:
                                _isError ? AppColors.error : AppColors.success,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),

                    // MAIN CONTENT
                    if (_isVerifying)
                      _buildVerifyUI(auth)
                    else
                      _buildAuthUI(auth),

                    const SizedBox(height: 24),

                    // Toggle & Back
                    if (!_isVerifying)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isLogin
                                ? 'Belum punya akun? '
                                : 'Sudah punya akun? ',
                            style: GoogleFonts.poppins(
                                color: AppColors.grey500, fontSize: 13),
                          ),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _isLogin = !_isLogin;
                                _setMessage(null);
                              });
                            },
                            child: Text(
                              _isLogin ? 'Daftar' : 'Masuk',
                              style: GoogleFonts.poppins(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Center(
                        child: TextButton(
                          onPressed: () => setState(() {
                            _isVerifying = false;
                            _setMessage(null);
                          }),
                          child: Text(
                            'Ganti Email',
                            style: GoogleFonts.poppins(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Close Button
              Positioned(
                top: 12,
                right: 12,
                child: IconButton(
                  icon:
                      const Icon(Icons.close_rounded, color: AppColors.grey500),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthUI(AuthProvider auth) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          if (!_isLogin) ...[
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Email wajib diisi';
              if (!v.contains('@')) return 'Email tidak valid';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passCtrl,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(_obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Password wajib diisi';
              if (!_isLogin && v.length < 6) return 'Minimal 6 karakter';
              return null;
            },
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: auth.isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16)),
              child: auth.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text(_isLogin ? 'Masuk Sekarang' : 'Daftar Sekarang'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifyUI(AuthProvider auth) {
    return Column(
      children: [
        TextField(
          controller: _otpCtrl,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 8,
          style: GoogleFonts.poppins(
              fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 6),
          decoration: InputDecoration(
            counterText: '',
            hintText: '000000',
            hintStyle: TextStyle(color: AppColors.grey300, letterSpacing: 6),
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: auth.isLoading ? null : _verifyOTP,
            style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16)),
            child: auth.isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Text('Verifikasi Kode'),
          ),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: _secondsRemaining > 0 ? null : _resendCode,
          child: Text(
            _secondsRemaining > 0
                ? 'Kirim ulang dalam ${_secondsRemaining}s'
                : 'Kirim Ulang Kode',
            style: GoogleFonts.poppins(
              color:
                  _secondsRemaining > 0 ? AppColors.grey400 : AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
