import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:flutter_markdown/flutter_markdown.dart';
import '../core/theme.dart';
import '../models/note_model.dart';
import '../providers/note_provider.dart';
import '../screens/notes/note_editor_screen.dart';
import 'pin_dialog.dart';
import 'pin_security_dialogs.dart';

class NoteCard extends StatelessWidget {
  final NoteModel note;
  final String? searchQuery;
  const NoteCard({super.key, required this.note, this.searchQuery});

  Color _hexToColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _hexToColor(note.color);
    final isWhite = note.color == '#FFFFFF' || note.color == '#ffffff';
    return GestureDetector(
      onTap: () async {
        if (note.isLocked) {
          final success = await showPinDialog(context,
              isVerifying: true, currentPin: note.pin);
          if (success != true) return;
        }
        if (!context.mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => NoteEditorScreen(
              note: note,
              initialSearchQuery: searchQuery,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isWhite ? AppColors.grey200 : bgColor.withOpacity(0.6),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.grey900.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Badges row
            if (note.isPinned || note.isDraft)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 4,
                  children: [
                    if (note.isPinned)
                      _Badge(
                        icon: Icons.push_pin_rounded,
                        label: 'Pin',
                        color: AppColors.primary,
                      ),
                    if (note.isDraft)
                      _Badge(
                        icon: Icons.drafts_rounded,
                        label: 'Draft',
                        color: AppColors.warning,
                      ),
                  ],
                ),
              ),
            if (note.isLocked)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_rounded,
                          size: 28, color: AppColors.grey400),
                      const SizedBox(height: 8),
                      Text('Catatan Rahasia',
                          style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.grey700)),
                      const SizedBox(height: 2),
                      Text('Terkunci dengan PIN',
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: AppColors.grey500)),
                    ],
                  ),
                ),
              )
            else ...[
              if (note.title != null && note.title!.isNotEmpty) ...[
                _buildHighlightedTitle(context),
                const SizedBox(height: 6),
              ],
              if (note.content != null && note.content!.isNotEmpty)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: IgnorePointer(
                      child: ClipRect(
                        child: ShaderMask(
                          shaderCallback: (Rect bounds) {
                            return LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white,
                                Colors.white.withOpacity(0.0),
                              ],
                              stops: const [0.8, 1.0],
                            ).createShader(bounds);
                          },
                          blendMode: BlendMode.dstIn,
                          child: SingleChildScrollView(
                            physics: const NeverScrollableScrollPhysics(),
                            child: _buildPreviewContent(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
            // Time & actions row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    timeago.format(note.updatedAt, locale: 'id'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.grey400,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => _showOptions(context),
                  child: Icon(Icons.more_horiz_rounded,
                      size: 18, color: AppColors.grey400),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHighlightedTitle(BuildContext context) {
    if (searchQuery == null ||
        searchQuery!.isEmpty ||
        note.displayTitle.isEmpty) {
      return Text(
        note.displayTitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: AppColors.grey900,
        ),
      );
    }

    final query = searchQuery!.toLowerCase();
    final title = note.displayTitle;
    final lowerTitle = title.toLowerCase();

    final List<TextSpan> spans = [];
    int start = 0;
    while (true) {
      final idx = lowerTitle.indexOf(query, start);
      if (idx == -1) {
        if (start < title.length) {
          spans.add(TextSpan(text: title.substring(start)));
        }
        break;
      }

      if (idx > start) {
        spans.add(TextSpan(text: title.substring(start, idx)));
      }

      spans.add(TextSpan(
        text: title.substring(idx, idx + query.length),
        style: const TextStyle(
            backgroundColor: Colors.yellow, color: AppColors.grey900),
      ));

      start = idx + query.length;
    }

    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: AppColors.grey900,
        ),
        children: spans,
      ),
    );
  }

  Widget _buildPreviewContent(BuildContext context) {
    if (searchQuery == null || searchQuery!.isEmpty) {
      return MarkdownBody(
        data: note.preview,
        selectable: false,
        styleSheet: MarkdownStyleSheet(
          p: GoogleFonts.poppins(
            fontSize: 12,
            color: AppColors.grey500,
            height: 1.4,
          ),
          strong: GoogleFonts.poppins(
            fontSize: 12,
            color: AppColors.grey700,
            fontWeight: FontWeight.w700,
          ),
          listBullet: GoogleFonts.poppins(
            fontSize: 12,
            color: AppColors.grey500,
          ),
          pPadding: EdgeInsets.zero,
          listIndent: 12,
        ),
      );
    }

    final query = searchQuery!.toLowerCase();
    final content = note.content ?? '';
    final lowerContent = content.toLowerCase();
    final idx = lowerContent.indexOf(query);

    if (idx == -1) {
      return MarkdownBody(
        data: note.preview,
        selectable: false,
        styleSheet: MarkdownStyleSheet(
          p: GoogleFonts.poppins(
              fontSize: 12, color: AppColors.grey500, height: 1.4),
        ),
      );
    }

    final startWindow = (idx - 30).clamp(0, content.length).toInt();
    final endWindow =
        (idx + query.length + 100).clamp(0, content.length).toInt();
    final snippet = content
        .substring(startWindow, endWindow)
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');

    final lowerSnippet = snippet.toLowerCase();
    final List<TextSpan> spans = [];
    int start = 0;
    while (true) {
      final matchIdx = lowerSnippet.indexOf(query, start);
      if (matchIdx == -1) {
        if (start < snippet.length) {
          spans.add(TextSpan(text: snippet.substring(start)));
        }
        break;
      }
      if (matchIdx > start) {
        spans.add(TextSpan(text: snippet.substring(start, matchIdx)));
      }
      spans.add(TextSpan(
        text: snippet.substring(matchIdx, matchIdx + query.length),
        style: const TextStyle(
            backgroundColor: Colors.yellow,
            fontWeight: FontWeight.bold,
            color: AppColors.grey700),
      ));
      start = matchIdx + query.length;
    }

    return RichText(
      text: TextSpan(
        style: GoogleFonts.poppins(
          fontSize: 12,
          color: AppColors.grey500,
          height: 1.4,
        ),
        children: [
          if (startWindow > 0) const TextSpan(text: '...'),
          ...spans,
          if (endWindow < content.length) const TextSpan(text: '...'),
        ],
      ),
    );
  }

  void _showOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            ListTile(
              leading: Icon(
                note.isLocked
                    ? Icons.lock_open_rounded
                    : Icons.lock_outline_rounded,
                color: AppColors.primary,
              ),
              title: Text(note.isLocked ? 'Ubah / Hapus PIN' : 'Kunci Catatan',
                  style: GoogleFonts.poppins(fontSize: 14)),
              onTap: () async {
                Navigator.pop(context); // close menu

                if (note.isLocked) {
                  // 1. Verify current PIN first
                  final verified = await showPinDialog(context,
                      isVerifying: true, currentPin: note.pin);
                  if (verified != true) return;

                  if (!context.mounted) return;

                  // 2. Selection: Change or Remove?
                  final action = await showPinActionSelection(context);
                  if (action == null) return;

                  if (!context.mounted) return;

                  if (action == 'change') {
                    // 3. Change flow
                    final result =
                        await showPinDialog(context, isVerifying: false);
                    if (result != null && context.mounted) {
                      context
                          .read<NoteProvider>()
                          .updateNote(note.copyWith(pin: result));
                    }
                  } else if (action == 'remove') {
                    // 4. Force text confirmation for removal
                    final confirmed = await showTextConfirmation(
                      context,
                      requiredWord: 'hapus',
                      title: 'Hapus Kunci PIN?',
                      message:
                          'Tindakan ini akan menghapus perlindungan PIN pada catatan ini sehingga bisa dibaca oleh siapa saja.',
                      confirmLabel: 'Ya, Hapus Kunci',
                    );

                    if (confirmed == true && context.mounted) {
                      context
                          .read<NoteProvider>()
                          .updateNote(note.copyWith(pin: ''));
                    }
                  }
                } else {
                  // Not locked yet, just set a new PIN
                  final result =
                      await showPinDialog(context, isVerifying: false);
                  if (result != null && context.mounted) {
                    context
                        .read<NoteProvider>()
                        .updateNote(note.copyWith(pin: result));
                  }
                }
              },
            ),
            ListTile(
              leading: Icon(
                note.isPinned
                    ? Icons.push_pin_outlined
                    : Icons.push_pin_rounded,
                color: AppColors.primary,
              ),
              title: Text(note.isPinned ? 'Lepas pin' : 'Pin catatan',
                  style: GoogleFonts.poppins(fontSize: 14)),
              onTap: () {
                Navigator.pop(context);
                context.read<NoteProvider>().togglePin(note);
              },
            ),
            ListTile(
              leading: Icon(
                note.isDraft ? Icons.drafts_outlined : Icons.drafts_rounded,
                color: AppColors.warning,
              ),
              title: Text(
                  note.isDraft ? 'Batalkan draft' : 'Simpan sebagai draft',
                  style: GoogleFonts.poppins(fontSize: 14)),
              onTap: () {
                Navigator.pop(context);
                context.read<NoteProvider>().toggleDraft(note);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.error),
              title: Text('Hapus catatan',
                  style: GoogleFonts.poppins(
                      fontSize: 14, color: AppColors.error)),
              onTap: () {
                Navigator.pop(context);
                context.read<NoteProvider>().deleteNote(note.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _Badge({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 9, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
