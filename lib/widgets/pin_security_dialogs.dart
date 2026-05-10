import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme.dart';

/// Dialog to select between changing the PIN or removing it
class PinActionSelectionDialog extends StatelessWidget {
  const PinActionSelectionDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Pengaturan Keamanan',
        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 18),
      ),
      content: Text(
        'Apa yang ingin Anda lakukan dengan kunci catatan ini?',
        style: GoogleFonts.poppins(fontSize: 14, color: AppColors.grey700),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, 'change'),
                child: const Text('Ganti PIN Baru'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, 'remove'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.error),
                  foregroundColor: AppColors.error,
                ),
                child: const Text('Hapus Kunci PIN'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Batal',
                  style: GoogleFonts.poppins(color: AppColors.grey500)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Dialog requiring the user to type a specific word to confirm removal
class TextConfirmationDialog extends StatefulWidget {
  final String requiredWord;
  final String title;
  final String message;
  final String confirmLabel;

  const TextConfirmationDialog({
    super.key,
    required this.requiredWord,
    required this.title,
    required this.message,
    required this.confirmLabel,
  });

  @override
  State<TextConfirmationDialog> createState() => _TextConfirmationDialogState();
}

class _TextConfirmationDialogState extends State<TextConfirmationDialog> {
  final _controller = TextEditingController();
  bool _canConfirm = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() {
        _canConfirm = _controller.text.trim().toUpperCase() ==
            widget.requiredWord.toUpperCase();
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        widget.title,
        style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600, fontSize: 18, color: AppColors.error),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.message,
            style: GoogleFonts.poppins(fontSize: 14, color: AppColors.grey700),
          ),
          const SizedBox(height: 20),
          Text(
            'Ketik "${widget.requiredWord}" untuk konfirmasi:',
            style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.grey400),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: widget.requiredWord,
              filled: true,
              fillColor: AppColors.grey100,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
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
        ElevatedButton(
          onPressed: _canConfirm ? () => Navigator.pop(context, true) : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: _canConfirm ? AppColors.error : AppColors.grey300,
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Helper to show action selection
Future<String?> showPinActionSelection(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const PinActionSelectionDialog(),
  );
}

/// Helper to show text confirmation
Future<bool?> showTextConfirmation(
  BuildContext context, {
  required String requiredWord,
  required String title,
  required String message,
  required String confirmLabel,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => TextConfirmationDialog(
      requiredWord: requiredWord,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    ),
  );
}
