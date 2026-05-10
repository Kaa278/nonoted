import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';

class PinDialog extends StatefulWidget {
  final bool isVerifying;
  final String? currentPin;

  const PinDialog({
    super.key,
    required this.isVerifying,
    this.currentPin,
  });

  @override
  State<PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<PinDialog> {
  final _pinCtrl = TextEditingController();
  String _error = '';
  bool _obscureText = true;

  void _submit() {
    final input = _pinCtrl.text.trim();
    if (widget.isVerifying) {
      if (input == widget.currentPin) {
        Navigator.pop(context, true); // Verified
      } else {
        setState(() {
          _error = 'PIN salah, coba lagi.';
          _pinCtrl.clear();
        });
      }
    } else {
      // Setting a new PIN (can be empty to remove)
      Navigator.pop(context, input);
    }
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        widget.isVerifying
            ? 'Masukkan PIN'
            : 'Atur PIN (Kosongkan untuk hapus)',
        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _pinCtrl,
            maxLength: 6,
            obscureText: _obscureText,
            keyboardType: TextInputType.number,
            style: GoogleFonts.poppins(fontSize: 18, letterSpacing: 4),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: 'PIN',
              hintStyle: GoogleFonts.poppins(fontSize: 14, letterSpacing: 1),
              counterText: '',
              filled: true,
              fillColor: AppColors.grey200,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureText
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: AppColors.grey500,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscureText = !_obscureText;
                  });
                },
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error,
                style:
                    GoogleFonts.poppins(color: AppColors.error, fontSize: 12),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Batal',
              style: GoogleFonts.poppins(color: AppColors.grey500)),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(
            widget.isVerifying ? 'Buka' : 'Simpan',
            style: GoogleFonts.poppins(
                color: AppColors.primary, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Helper method to show the PIN Dialog
Future<dynamic> showPinDialog(BuildContext context,
    {required bool isVerifying, String? currentPin}) {
  return showDialog(
    context: context,
    builder: (_) => PinDialog(
      isVerifying: isVerifying,
      currentPin: currentPin,
    ),
  );
}
