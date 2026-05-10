import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/subtask_model.dart';
import '../models/task_model.dart';
import '../services/local_storage_service.dart';
import '../services/notification_service.dart';
import '../services/task_service.dart';

class TaskProvider extends ChangeNotifier {
  final TaskService _service = TaskService();
  final LocalStorageService _localStorage = LocalStorageService();
  final _uuid = const Uuid();

  List<TaskModel> _tasks = [];
  bool _isLoading = false;
  bool _isSyncing = false;
  String? _errorMessage;
  String? _lastUid;

  List<TaskModel> get tasks => _visibleTasks;
  List<TaskModel> get pendingTasks =>
      _visibleTasks.where((t) => !t.isDone).toList();
  List<TaskModel> get doneTasks =>
      _visibleTasks.where((t) => t.isDone).toList();
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get errorMessage => _errorMessage;

  List<TaskModel> get _visibleTasks =>
      _tasks.where((task) => !task.isDeleted).toList();

  void _sortTasks() {
    _tasks.sort((a, b) => a.position.compareTo(b.position));
  }

  Future<void> _persistTasks(String? uid) async {
    _sortTasks();
    await _localStorage.saveTasks(uid, _tasks);
  }

  Future<void> _refreshTaskNotification(TaskModel task) async {
    await NotificationService().cancelTaskNotification(task.id);
    if (!task.isDone && task.dueDate != null && !task.isDeleted) {
      await NotificationService().scheduleTaskNotification(task);
    }
  }

  Future<void> _scheduleAllPendingNotifications() async {
    for (final task in _visibleTasks) {
      await _refreshTaskNotification(task);
    }
  }

  Future<void> loadTasks(String? uid, {bool force = false}) async {
    if (!force && _lastUid == uid && _tasks.isNotEmpty) return;

    _isLoading = true;
    _lastUid = uid;
    notifyListeners();

    try {
      _tasks = await _localStorage.getTasks(uid);
      _sortTasks();
      await _scheduleAllPendingNotifications();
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
    _tasks = [];
    _lastUid = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> createTask({
    String? uid,
    required String title,
    String? description,
    TaskRepeat repeat = TaskRepeat.none,
    List<SubtaskModel> subtasks = const [],
    DateTime? dueDate,
    int? reminderMinutes,
  }) async {
    _errorMessage = null;
    final resolvedUid = (uid == null || uid.isEmpty) ? null : uid;

    try {
      final task = TaskModel(
        id: _uuid.v4(),
        userId: resolvedUid ?? '',
        title: title,
        description: description,
        repeat: repeat,
        subtasks: subtasks,
        dueDate: dueDate,
        reminderMinutes: reminderMinutes,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        position: _visibleTasks.length,
        isSynced: resolvedUid == null,
      );

      _tasks.add(task);
      await _persistTasks(resolvedUid);
      await _refreshTaskNotification(task);
      notifyListeners();

      if (resolvedUid != null) {
        unawaited(_syncWithServer(resolvedUid));
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> updateTask(TaskModel task) async {
    _errorMessage = null;
    final resolvedUid = task.userId.isEmpty ? null : task.userId;

    try {
      final idx = _tasks.indexWhere((t) => t.id == task.id);
      if (idx == -1) return;

      _tasks[idx] = task.copyWith(
        isSynced: resolvedUid == null,
        isDeleted: false,
        updatedAt: DateTime.now(),
      );

      await _persistTasks(resolvedUid);
      await _refreshTaskNotification(_tasks[idx]);
      notifyListeners();

      if (resolvedUid != null) {
        unawaited(_syncWithServer(resolvedUid));
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> toggleSubtask(TaskModel task, int subtaskIndex) async {
    final newSubtasks = List<SubtaskModel>.from(task.subtasks);
    final st = newSubtasks[subtaskIndex];
    newSubtasks[subtaskIndex] = st.copyWith(isDone: !st.isDone);
    await updateTask(task.copyWith(subtasks: newSubtasks));
  }

  Future<void> toggleDone(TaskModel task) async {
    await updateTask(task.copyWith(isDone: !task.isDone));
  }

  Future<void> deleteTask(String id) async {
    try {
      final idx = _tasks.indexWhere((t) => t.id == id);
      if (idx == -1) return;

      final task = _tasks[idx];
      final resolvedUid = task.userId.isEmpty ? null : task.userId;

      if (resolvedUid == null) {
        _tasks.removeAt(idx);
      } else {
        _tasks[idx] = task.copyWith(
          isDeleted: true,
          isSynced: false,
          updatedAt: DateTime.now(),
        );
      }

      await _persistTasks(resolvedUid);
      await NotificationService().cancelTaskNotification(id);
      notifyListeners();

      if (resolvedUid != null) {
        unawaited(_syncWithServer(resolvedUid));
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> reorderTasks(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }

    final movedTask = _visibleTasks[oldIndex];
    final oldRawIndex = _tasks.indexWhere((task) => task.id == movedTask.id);
    final removed = _tasks.removeAt(oldRawIndex);
    final visibleAfterRemoval = _visibleTasks;

    if (newIndex >= visibleAfterRemoval.length) {
      _tasks.add(removed);
    } else {
      final targetTask = visibleAfterRemoval[newIndex];
      final targetRawIndex =
          _tasks.indexWhere((task) => task.id == targetTask.id);
      _tasks.insert(targetRawIndex, removed);
    }

    final visibleIds = _visibleTasks.map((task) => task.id).toList();
    for (int i = 0; i < visibleIds.length; i++) {
      final idx = _tasks.indexWhere((task) => task.id == visibleIds[i]);
      _tasks[idx] = _tasks[idx].copyWith(
        position: i,
        updatedAt: DateTime.now(),
        isSynced: _tasks[idx].userId.isEmpty,
      );
    }

    final uid = _lastUid;
    await _persistTasks(uid);
    notifyListeners();

    if (uid != null && uid.isNotEmpty) {
      unawaited(_syncWithServer(uid));
    }
  }

  Future<void> bulkDelete(List<String> ids) async {
    _isLoading = true;
    notifyListeners();

    try {
      for (final id in ids) {
        final idx = _tasks.indexWhere((task) => task.id == id);
        if (idx == -1) continue;

        final task = _tasks[idx];
        if (task.userId.isEmpty) {
          _tasks.removeAt(idx);
        } else {
          _tasks[idx] = task.copyWith(
            isDeleted: true,
            isSynced: false,
            updatedAt: DateTime.now(),
          );
        }
        await NotificationService().cancelTaskNotification(id);
      }

      await _persistTasks(_lastUid);
      _errorMessage = null;

      if (_lastUid != null && _lastUid!.isNotEmpty) {
        unawaited(_syncWithServer(_lastUid!));
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> bulkToggleDone(
      List<TaskModel> selectedTasks, bool isDone) async {
    _isLoading = true;
    notifyListeners();

    try {
      for (final task in selectedTasks) {
        if (task.isDone == isDone) continue;

        final idx = _tasks.indexWhere((item) => item.id == task.id);
        if (idx == -1) continue;

        _tasks[idx] = task.copyWith(
          isDone: isDone,
          updatedAt: DateTime.now(),
          isSynced: task.userId.isEmpty,
        );
        await _refreshTaskNotification(_tasks[idx]);
      }

      await _persistTasks(_lastUid);
      _errorMessage = null;

      if (_lastUid != null && _lastUid!.isNotEmpty) {
        unawaited(_syncWithServer(_lastUid!));
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> syncLocalStorage(String uid) async {
    await _localStorage.migrateGuestTasksToUser(uid);
    await loadTasks(uid, force: true);
  }

  Future<void> _syncWithServer(String uid) async {
    if (_isSyncing) return;

    _isSyncing = true;
    notifyListeners();

    try {
      final localTasks = await _localStorage.getTasks(uid);
      final remoteTasks = await _service.fetchTasks(uid);
      final remoteMap = {for (final task in remoteTasks) task.id: task};
      final merged = <TaskModel>[];
      final processedIds = <String>{};

      for (final localTask in localTasks) {
        final remoteTask = remoteMap[localTask.id];

        if (localTask.isDeleted) {
          if (remoteTask != null) {
            await _service.deleteTask(localTask.id);
          }
          processedIds.add(localTask.id);
          continue;
        }

        if (remoteTask == null ||
            !localTask.isSynced ||
            localTask.updatedAt.isAfter(remoteTask.updatedAt)) {
          final synced = await _service.upsertTask(
            localTask.copyWith(
              userId: uid,
              isSynced: true,
              isDeleted: false,
            ),
          );
          merged.add(synced.copyWith(isSynced: true, isDeleted: false));
          processedIds.add(localTask.id);
          continue;
        }

        if (remoteTask.updatedAt.isAfter(localTask.updatedAt)) {
          merged.add(remoteTask.copyWith(isSynced: true, isDeleted: false));
          processedIds.add(remoteTask.id);
          continue;
        }

        merged.add(localTask.copyWith(isSynced: true, isDeleted: false));
        processedIds.add(localTask.id);
      }

      for (final remoteTask in remoteTasks) {
        if (!processedIds.contains(remoteTask.id)) {
          merged.add(remoteTask.copyWith(isSynced: true, isDeleted: false));
        }
      }

      _tasks = merged;
      await _persistTasks(uid);
      await _scheduleAllPendingNotifications();
      _errorMessage = null;
    } catch (_) {
      // Stay on local data when the network is unavailable.
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
