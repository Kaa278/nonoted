import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/note_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/note_model.dart';
import '../../widgets/rich_text_controller.dart';

class NoteEditorScreen extends StatefulWidget {
  final NoteModel? note;
  final String? initialSearchQuery;
  const NoteEditorScreen({super.key, this.note, this.initialSearchQuery});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late TextEditingController _titleCtrl;
  late RichTextController _contentCtrl;
  late bool _isDraft;
  late bool _isPinned;
  late String _selectedColor;
  bool _isSaving = false;

  List<int> _matchIndices = [];
  int _currentMatchIndex = -1;
  bool _showSearchNav = false;

  bool _isSearching = false;
  final TextEditingController _localSearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.note?.title ?? '');
    _contentCtrl = RichTextController(
      text: widget.note?.content ?? '',
      defaultStyle: GoogleFonts.poppins(
          fontSize: 15, color: AppColors.grey700, height: 1.7),
      searchQuery: widget.initialSearchQuery,
    );
    _isDraft = widget.note?.isDraft ?? false;
    _isPinned = widget.note?.isPinned ?? false;
    _selectedColor = widget.note?.color ?? '#FFFFFF';

    if (widget.initialSearchQuery != null &&
        widget.initialSearchQuery!.isNotEmpty) {
      _findAllMatches(widget.initialSearchQuery!);
      if (_matchIndices.isNotEmpty) {
        _showSearchNav = true;
        _currentMatchIndex = 0;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _goToMatch(0);
        });
      }
    }
  }

  void _findAllMatches(String query) {
    if (query.isEmpty) {
      _matchIndices = [];
      return;
    }
    final text = _contentCtrl.text.toLowerCase();
    final q = query.toLowerCase();
    final List<int> indices = [];
    int start = 0;
    while (true) {
      final idx = text.indexOf(q, start);
      if (idx == -1) break;
      indices.add(idx);
      start = idx + q.length;
    }
    setState(() {
      _matchIndices = indices;
    });
  }

  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _contentFocusNode = FocusNode();
  final ScrollController _contentScrollCtrl = ScrollController();

  void _goToMatch(int matchIdx) {
    if (_matchIndices.isEmpty ||
        matchIdx < 0 ||
        matchIdx >= _matchIndices.length) return;

    setState(() => _currentMatchIndex = matchIdx);
    final idx = _matchIndices[matchIdx];

    // Delay to let the page transition finish if it's the first time
    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;

      final textSpan = _contentCtrl.buildTextSpan(
        context: context,
        withComposing: false,
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );

      final double width = MediaQuery.of(context).size.width - 40;
      textPainter.layout(minWidth: 0, maxWidth: width);

      int adjustedIdx = idx;
      final lines = _contentCtrl.text.substring(0, idx).split('\n');
      for (var line in lines) {
        if (line.startsWith('- ')) {
          adjustedIdx += 5;
        }
      }

      final caretOffset = textPainter.getOffsetForCaret(
          TextPosition(offset: adjustedIdx), Rect.zero);

      if (_contentScrollCtrl.hasClients) {
        final viewportHeight = _contentScrollCtrl.position.viewportDimension;
        final maxScroll = _contentScrollCtrl.position.maxScrollExtent;

        final targetScroll =
            (caretOffset.dy - (viewportHeight / 3)).clamp(0.0, maxScroll);

        _contentScrollCtrl.animateTo(
          targetScroll,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    _titleFocusNode.dispose();
    _contentFocusNode.dispose();
    _contentScrollCtrl.dispose();
    _localSearchCtrl.dispose();
    super.dispose();
  }

  void _toggleLocalSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _localSearchCtrl.clear();
        _contentCtrl.searchQuery = null;
        _matchIndices = [];
        _showSearchNav = false;
        _currentMatchIndex = -1;
      }
    });
  }

  void _onLocalSearchChanged(String query) {
    _contentCtrl.searchQuery = query;
    _findAllMatches(query);
    if (_matchIndices.isNotEmpty) {
      _showSearchNav = true;
      _currentMatchIndex = 0;
      _goToMatch(0);
    } else {
      _showSearchNav = false;
    }
  }

  Color _hexToColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final provider = context.read<NoteProvider>();
    final auth = context.read<AuthProvider>();

    // Removed guest restriction: savings are now handled by NoteProvider (local storage for guests)

    setState(() => _isSaving = true);
    if (widget.note == null) {
      await provider.createNote(
        uid: auth.userId,
        title: _titleCtrl.text.trim(),
        content: _contentCtrl.text.trim(),
        isDraft: _isDraft,
        color: _selectedColor,
      );
    } else {
      await provider.updateNote(
        widget.note!.copyWith(
          title: _titleCtrl.text.trim(),
          content: _contentCtrl.text.trim(),
          isDraft: _isDraft,
          isPinned: _isPinned,
          color: _selectedColor,
        ),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (widget.note == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus catatan?',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        content: Text('Catatan ini akan dihapus permanen.',
            style: GoogleFonts.poppins()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Hapus', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<NoteProvider>().deleteNote(widget.note!.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _hexToColor(_selectedColor);
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Search toggle
          IconButton(
            icon: Icon(
              _isSearching ? Icons.search_off_rounded : Icons.search_rounded,
              color: _isSearching ? AppColors.primary : AppColors.grey700,
            ),
            onPressed: _toggleLocalSearch,
          ),
          // Color picker
          PopupMenuButton<String>(
            icon: Icon(Icons.palette_outlined, color: AppColors.grey700),
            onSelected: (c) => setState(() => _selectedColor = c),
            itemBuilder: (_) => AppColors.noteColors.map((c) {
              final hex =
                  '#${c.value.toRadixString(16).substring(2).toUpperCase()}';
              return PopupMenuItem<String>(
                value: hex,
                child: Row(
                  children: [
                    CircleAvatar(backgroundColor: c, radius: 12),
                    const SizedBox(width: 8),
                    Text(hex, style: GoogleFonts.poppins(fontSize: 12)),
                  ],
                ),
              );
            }).toList(),
          ),
          // Pin toggle
          IconButton(
            icon: Icon(
              _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: _isPinned ? AppColors.primary : AppColors.grey500,
            ),
            onPressed: () => setState(() => _isPinned = !_isPinned),
          ),
          // Draft toggle
          IconButton(
            icon: Icon(
              _isDraft ? Icons.drafts_rounded : Icons.drafts_outlined,
              color: _isDraft ? AppColors.warning : AppColors.grey500,
            ),
            tooltip: _isDraft ? 'Batalkan draft' : 'Simpan sebagai draft',
            onPressed: () => setState(() => _isDraft = !_isDraft),
          ),
          if (widget.note != null)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              color: AppColors.error,
              onPressed: _delete,
            ),
          _isSaving
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        color: AppColors.primary, strokeWidth: 2),
                  ))
              : IconButton(
                  icon: const Icon(Icons.check_rounded),
                  color: AppColors.primary,
                  onPressed: _save,
                ),
        ],
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            child: Column(
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: !_isSearching
                      ? const SizedBox.shrink()
                      : Container(
                          margin: const EdgeInsets.only(top: 12, bottom: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.grey200),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.grey900.withOpacity(0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: _localSearchCtrl,
                            autofocus: true,
                            onChanged: _onLocalSearchChanged,
                            style: GoogleFonts.poppins(
                                fontSize: 13, color: AppColors.grey900),
                            decoration: InputDecoration(
                              hintText: 'Cari di catatan ini...',
                              hintStyle: GoogleFonts.poppins(
                                  fontSize: 13, color: AppColors.grey400),
                              prefixIcon: Icon(Icons.search_rounded,
                                  color: AppColors.grey400, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(Icons.close_rounded,
                                    size: 18, color: AppColors.grey400),
                                onPressed: () {
                                  _localSearchCtrl.clear();
                                  _onLocalSearchChanged('');
                                  FocusScope.of(context).unfocus();
                                },
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                            ),
                          ),
                        ),
                ),
                TextField(
                  controller: _titleCtrl,
                  focusNode: _titleFocusNode,
                  style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.grey900),
                  decoration: InputDecoration(
                    hintText: 'Judul',
                    hintStyle: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.grey300),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _contentCtrl,
                    focusNode: _contentFocusNode,
                    scrollController: _contentScrollCtrl,
                    maxLines: null,
                    expands: true,
                    style: GoogleFonts.poppins(
                        fontSize: 15, color: AppColors.grey700, height: 1.7),
                    decoration: InputDecoration(
                      hintText: 'Mulai menulis...',
                      hintStyle: GoogleFonts.poppins(
                          fontSize: 15, color: AppColors.grey300),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_showSearchNav && _matchIndices.isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 20,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_currentMatchIndex + 1} dari ${_matchIndices.length}',
                        style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.grey700),
                      ),
                      const SizedBox(width: 12),
                      _navIcon(Icons.keyboard_arrow_up_rounded, () {
                        int prev = _currentMatchIndex - 1;
                        if (prev < 0) prev = _matchIndices.length - 1;
                        _goToMatch(prev);
                      }),
                      _navIcon(Icons.keyboard_arrow_down_rounded, () {
                        int next = _currentMatchIndex + 1;
                        if (next >= _matchIndices.length) next = 0;
                        _goToMatch(next);
                      }),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: VerticalDivider(width: 1, thickness: 1),
                      ),
                      _navIcon(Icons.close_rounded, () {
                        setState(() => _showSearchNav = false);
                      }),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _navIcon(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, size: 22, color: AppColors.grey700),
      ),
    );
  }
}
