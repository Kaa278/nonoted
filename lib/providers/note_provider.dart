import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/note_model.dart';
import '../services/local_storage_service.dart';
import '../services/note_service.dart';

class NoteProvider extends ChangeNotifier {
  final NoteService _service = NoteService();
  final LocalStorageService _localStorage = LocalStorageService();
  final _uuid = const Uuid();

  List<NoteModel> _notes = [];
  bool _isLoading = false;
  bool _isSyncing = false;
  String? _errorMessage;
  String? _lastUid;

  List<NoteModel> get notes => _visibleNotes;
  List<NoteModel> get pinnedNotes =>
      _visibleNotes.where((n) => n.isPinned && !n.isDraft).toList();
  List<NoteModel> get draftNotes =>
      _visibleNotes.where((n) => n.isDraft).toList();
  List<NoteModel> get allNotes =>
      _visibleNotes.where((n) => !n.isDraft).toList();
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get errorMessage => _errorMessage;

  List<NoteModel> get _visibleNotes =>
      _notes.where((note) => !note.isDeleted).toList();

  void _sortNotes() {
    _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  Future<void> _persistNotes(String? uid) async {
    _sortNotes();
    await _localStorage.saveNotes(uid, _notes);
  }

  Future<void> loadNotes(String? uid, {bool force = false}) async {
    if (!force && _lastUid == uid && _notes.isNotEmpty) return;

    _isLoading = true;
    _lastUid = uid;
    notifyListeners();

    try {
      _notes = await _localStorage.getNotes(uid);
      _sortNotes();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    if (uid != null && uid.isNotEmpty) {
      await _syncWithServer(uid);
    }
  }

  void clear() {
    _notes = [];
    _lastUid = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<NoteModel?> createNote({
    String? uid,
    String? title,
    String? content,
    bool isDraft = false,
    String color = '#FFFFFF',
    String? pin,
  }) async {
    final resolvedUid = (uid == null || uid.isEmpty) ? null : uid;

    try {
      final note = NoteModel(
        id: _uuid.v4(),
        userId: resolvedUid ?? '',
        title: title,
        content: content,
        isDraft: isDraft,
        color: color,
        pin: pin,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isSynced: resolvedUid == null,
      );

      _notes.insert(0, note);
      await _persistNotes(resolvedUid);
      _errorMessage = null;
      notifyListeners();

      if (resolvedUid != null) {
        unawaited(_syncWithServer(resolvedUid));
      }

      return note;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> updateNote(NoteModel note) async {
    final resolvedUid = note.userId.isEmpty ? null : note.userId;

    try {
      final idx = _notes.indexWhere((n) => n.id == note.id);
      if (idx == -1) return;

      _notes[idx] = note.copyWith(
        isSynced: resolvedUid == null,
        isDeleted: false,
        updatedAt: DateTime.now(),
      );

      await _persistNotes(resolvedUid);
      _errorMessage = null;
      notifyListeners();

      if (resolvedUid != null) {
        unawaited(_syncWithServer(resolvedUid));
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteNote(String id) async {
    try {
      final idx = _notes.indexWhere((n) => n.id == id);
      if (idx == -1) return;

      final note = _notes[idx];
      final resolvedUid = note.userId.isEmpty ? null : note.userId;

      if (resolvedUid == null) {
        _notes.removeAt(idx);
      } else {
        _notes[idx] = note.copyWith(
          isDeleted: true,
          isSynced: false,
          updatedAt: DateTime.now(),
        );
      }

      await _persistNotes(resolvedUid);
      _errorMessage = null;
      notifyListeners();

      if (resolvedUid != null) {
        unawaited(_syncWithServer(resolvedUid));
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> togglePin(NoteModel note) async {
    await updateNote(note.copyWith(isPinned: !note.isPinned));
  }

  Future<void> toggleDraft(NoteModel note) async {
    await updateNote(note.copyWith(isDraft: !note.isDraft));
  }

  Future<void> syncLocalStorage(String uid) async {
    await _localStorage.migrateGuestNotesToUser(uid);
    await loadNotes(uid, force: true);
  }

  Future<void> _syncWithServer(String uid) async {
    if (_isSyncing) return;

    _isSyncing = true;
    notifyListeners();

    try {
      final localNotes = await _localStorage.getNotes(uid);
      final remoteNotes = await _service.fetchNotes(uid);
      final remoteMap = {for (final note in remoteNotes) note.id: note};
      final merged = <NoteModel>[];
      final processedIds = <String>{};

      for (final localNote in localNotes) {
        final remoteNote = remoteMap[localNote.id];

        if (localNote.isDeleted) {
          if (remoteNote != null) {
            await _service.deleteNote(localNote.id);
          }
          processedIds.add(localNote.id);
          continue;
        }

        if (remoteNote == null ||
            !localNote.isSynced ||
            localNote.updatedAt.isAfter(remoteNote.updatedAt)) {
          final synced = await _service.upsertNote(
            localNote.copyWith(
              userId: uid,
              isSynced: true,
              isDeleted: false,
            ),
          );
          merged.add(synced.copyWith(isSynced: true, isDeleted: false));
          processedIds.add(localNote.id);
          continue;
        }

        if (remoteNote.updatedAt.isAfter(localNote.updatedAt)) {
          merged.add(remoteNote.copyWith(isSynced: true, isDeleted: false));
          processedIds.add(remoteNote.id);
          continue;
        }

        merged.add(localNote.copyWith(isSynced: true, isDeleted: false));
        processedIds.add(localNote.id);
      }

      for (final remoteNote in remoteNotes) {
        if (!processedIds.contains(remoteNote.id)) {
          merged.add(remoteNote.copyWith(isSynced: true, isDeleted: false));
        }
      }

      _notes = merged;
      await _persistNotes(uid);
      _errorMessage = null;
    } catch (_) {
      // Keep local data as the primary source when sync fails.
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
