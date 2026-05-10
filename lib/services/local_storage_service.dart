import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/note_model.dart';
import '../models/task_model.dart';

class LocalStorageService {
  static const String _guestNotesKey = 'guest_notes';
  static const String _guestTasksKey = 'guest_tasks';
  static const String _notesPrefix = 'notes_cache';
  static const String _tasksPrefix = 'tasks_cache';

  static final LocalStorageService _instance = LocalStorageService._internal();
  factory LocalStorageService() => _instance;
  LocalStorageService._internal();

  String _scope(String? uid) => (uid == null || uid.isEmpty) ? 'guest' : uid;

  String _notesKey(String? uid) => '$_notesPrefix::${_scope(uid)}';
  String _tasksKey(String? uid) => '$_tasksPrefix::${_scope(uid)}';

  Future<List<NoteModel>> getNotes(String? uid) async {
    final prefs = await SharedPreferences.getInstance();
    final String? notesJson = (uid == null || uid.isEmpty)
        ? (prefs.getString(_notesKey(uid)) ?? prefs.getString(_guestNotesKey))
        : prefs.getString(_notesKey(uid));
    if (notesJson == null) return [];

    final List<dynamic> decoded = jsonDecode(notesJson);
    return decoded
        .map((e) => NoteModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveNotes(String? uid, List<NoteModel> notes) async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded =
        jsonEncode(notes.map((n) => n.toLocalMap()).toList());
    await prefs.setString(_notesKey(uid), encoded);
    if (uid == null || uid.isEmpty) {
      await prefs.setString(_guestNotesKey, encoded);
    }
  }

  Future<List<TaskModel>> getTasks(String? uid) async {
    final prefs = await SharedPreferences.getInstance();
    final String? tasksJson = (uid == null || uid.isEmpty)
        ? (prefs.getString(_tasksKey(uid)) ?? prefs.getString(_guestTasksKey))
        : prefs.getString(_tasksKey(uid));
    if (tasksJson == null) return [];

    final List<dynamic> decoded = jsonDecode(tasksJson);
    return decoded
        .map((e) => TaskModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTasks(String? uid, List<TaskModel> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded =
        jsonEncode(tasks.map((t) => t.toLocalMap()).toList());
    await prefs.setString(_tasksKey(uid), encoded);
    if (uid == null || uid.isEmpty) {
      await prefs.setString(_guestTasksKey, encoded);
    }
  }

  Future<void> clearNotes(String? uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_notesKey(uid));
    if (uid == null || uid.isEmpty) {
      await prefs.remove(_guestNotesKey);
    }
  }

  Future<void> clearTasks(String? uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tasksKey(uid));
    if (uid == null || uid.isEmpty) {
      await prefs.remove(_guestTasksKey);
    }
  }

  Future<void> clearGuestData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_guestNotesKey);
    await prefs.remove(_guestTasksKey);
    await prefs.remove(_notesKey(null));
    await prefs.remove(_tasksKey(null));
  }

  Future<void> migrateGuestNotesToUser(String uid) async {
    final guestNotes = await getNotes(null);
    if (guestNotes.isEmpty) return;

    final existing = await getNotes(uid);
    final merged = [...existing];
    final existingIds = merged.map((note) => note.id).toSet();

    for (final note in guestNotes) {
      final migrated = note.copyWith(
        userId: uid,
        isSynced: false,
        isDeleted: false,
        updatedAt: DateTime.now(),
      );
      if (!existingIds.contains(migrated.id)) {
        merged.add(migrated);
      }
    }

    await saveNotes(uid, merged);
    await clearNotes(null);
  }

  Future<void> migrateGuestTasksToUser(String uid) async {
    final guestTasks = await getTasks(null);
    if (guestTasks.isEmpty) return;

    final existing = await getTasks(uid);
    final merged = [...existing];
    final existingIds = merged.map((task) => task.id).toSet();

    for (final task in guestTasks) {
      final migrated = task.copyWith(
        userId: uid,
        isSynced: false,
        isDeleted: false,
        updatedAt: DateTime.now(),
      );
      if (!existingIds.contains(migrated.id)) {
        merged.add(migrated);
      }
    }

    await saveTasks(uid, merged);
    await clearTasks(null);
  }
}
