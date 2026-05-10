import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../core/theme.dart';
import '../../providers/note_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/note_model.dart';
import '../../widgets/note_card.dart';
import '../../widgets/animated_fab.dart';
import 'note_editor_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isSearching = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(
          'Catatan',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 22),
        ),
        actions: [
          IconButton(
            icon: Icon(
                _isSearching ? Icons.search_off_rounded : Icons.search_rounded),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchQuery = '';
                  _searchController.clear();
                  FocusScope.of(context).unfocus();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.grey200)),
            ),
            child: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Semua'),
                Tab(text: 'Pinned'),
                Tab(text: 'Draft'),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Animated Search Bar
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            height: _isSearching ? 60 : 0,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Container(
                height: 48,
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.grey200),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  autofocus: false,
                  decoration: InputDecoration(
                    hintText: 'Cari catatan...',
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: AppColors.grey400, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded,
                                color: AppColors.grey400, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    filled: false,
                    hintStyle: GoogleFonts.poppins(
                      fontWeight: FontWeight.w400,
                      fontSize: 14,
                      color: AppColors.grey400,
                    ),
                  ),
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                    color: AppColors.grey900,
                  ),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: Consumer<NoteProvider>(
              builder: (ctx, provider, _) {
                if (provider.isLoading) {
                  return Skeletonizer(
                    enabled: true,
                    child: _NoteList(
                      notes: List.generate(
                        6,
                        (index) => NoteModel(
                          id: 'skele-$index',
                          userId: 'fake',
                          title: 'Loading Note Title',
                          content:
                              'This is a long loading content for the skeletonizer effect to look real.',
                          color: '#FFFFFF',
                          createdAt: DateTime.now(),
                          updatedAt: DateTime.now(),
                        ),
                      ),
                      searchQuery: '',
                    ),
                  );
                }
                List<NoteModel> filterNotes(List<NoteModel> notes) {
                  if (_searchQuery.isEmpty) return notes;
                  final q = _searchQuery.toLowerCase();
                  return notes.where((n) {
                    final titleMatch =
                        n.title?.toLowerCase().contains(q) ?? false;
                    final contentMatch =
                        n.content?.toLowerCase().contains(q) ?? false;
                    return titleMatch || contentMatch;
                  }).toList();
                }

                return TabBarView(
                  controller: _tabController,
                  children: [
                    _NoteList(
                        notes: filterNotes(provider.allNotes),
                        searchQuery: _searchQuery),
                    _NoteList(
                        notes: filterNotes(provider.pinnedNotes),
                        emptyLabel: 'Belum ada catatan yang di-pin',
                        searchQuery: _searchQuery),
                    _NoteList(
                        notes: filterNotes(provider.draftNotes),
                        emptyLabel: 'Belum ada draft',
                        searchQuery: _searchQuery),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: AnimatedFab(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const NoteEditorScreen())),
        icon: Icons.add_rounded,
      ),
    );
  }
}

class _NoteList extends StatelessWidget {
  final List<NoteModel> notes;
  final String emptyLabel;
  final String searchQuery;

  const _NoteList({
    required this.notes,
    this.emptyLabel = 'Belum ada catatan',
    required this.searchQuery,
  });

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notes_rounded, size: 64, color: AppColors.grey300),
            const SizedBox(height: 12),
            Text(emptyLabel,
                style: GoogleFonts.poppins(
                    color: AppColors.grey400, fontSize: 15)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () {
        final auth = context.read<AuthProvider>();
        return context.read<NoteProvider>().loadNotes(auth.userId);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.85,
          ),
          itemCount: notes.length,
          itemBuilder: (ctx, i) =>
              NoteCard(note: notes[i], searchQuery: searchQuery),
        ),
      ),
    );
  }
}
