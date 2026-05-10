import '../core/constants.dart';
import '../core/supabase_client.dart';
import '../models/note_model.dart';

class NoteService {
  Future<List<NoteModel>> fetchNotes(String uid) async {
    final data = await supabase
        .from(AppConstants.notesTable)
        .select()
        .eq('user_id', uid)
        .order('updated_at', ascending: false);
    return (data as List).map((e) => NoteModel.fromMap(e)).toList();
  }

  Future<NoteModel> upsertNote(NoteModel note) async {
    final data = await supabase
        .from(AppConstants.notesTable)
        .upsert({
          'id': note.id,
          'user_id': note.userId,
          'title': note.title,
          'content': note.content,
          'is_pinned': note.isPinned,
          'is_draft': note.isDraft,
          'color': note.color,
          'pin': note.pin,
          'created_at': note.createdAt.toIso8601String(),
          'updated_at': note.updatedAt.toIso8601String(),
        }, onConflict: 'id')
        .select()
        .single();
    return NoteModel.fromMap(data);
  }

  Future<NoteModel> createNote({
    required String userId,
    String? title,
    String? content,
    bool isDraft = false,
    String color = '#FFFFFF',
    String? pin,
  }) async {
    final note = NoteModel(
      id: '',
      userId: userId,
      title: title,
      content: content,
      isDraft: isDraft,
      color: color,
      pin: pin,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    final data = await supabase
        .from(AppConstants.notesTable)
        .insert(note.toMap())
        .select()
        .single();
    return NoteModel.fromMap(data);
  }

  Future<NoteModel> updateNote(NoteModel note) async {
    return upsertNote(note);
  }

  Future<void> deleteNote(String id) async {
    await supabase.from(AppConstants.notesTable).delete().eq('id', id);
  }

  Future<NoteModel> togglePin(NoteModel note) async {
    return updateNote(note.copyWith(isPinned: !note.isPinned));
  }

  Future<NoteModel> toggleDraft(NoteModel note) async {
    return updateNote(note.copyWith(isDraft: !note.isDraft));
  }
}
