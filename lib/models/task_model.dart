import 'subtask_model.dart';

enum TaskRepeat { none, daily, weekly, monthly }

extension TaskRepeatExt on TaskRepeat {
  String get label {
    switch (this) {
      case TaskRepeat.none:
        return 'Tidak ada';
      case TaskRepeat.daily:
        return 'Harian';
      case TaskRepeat.weekly:
        return 'Mingguan';
      case TaskRepeat.monthly:
        return 'Bulanan';
    }
  }

  String get value {
    switch (this) {
      case TaskRepeat.none:
        return 'none';
      case TaskRepeat.daily:
        return 'daily';
      case TaskRepeat.weekly:
        return 'weekly';
      case TaskRepeat.monthly:
        return 'monthly';
    }
  }

  static TaskRepeat fromString(String? v) {
    switch (v) {
      case 'daily':
        return TaskRepeat.daily;
      case 'weekly':
        return TaskRepeat.weekly;
      case 'monthly':
        return TaskRepeat.monthly;
      default:
        return TaskRepeat.none;
    }
  }
}

class TaskModel {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final bool isDone;
  final TaskRepeat repeat;
  final List<SubtaskModel> subtasks;
  final DateTime? dueDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int position;
  final int? reminderMinutes;
  final bool isSynced;
  final bool isDeleted;

  const TaskModel({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.isDone = false,
    this.repeat = TaskRepeat.none,
    this.subtasks = const [],
    this.dueDate,
    required this.createdAt,
    required this.updatedAt,
    this.position = 0,
    this.reminderMinutes,
    this.isSynced = true,
    this.isDeleted = false,
  });

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] as String,
      userId: (map['user_id'] as String?) ?? '',
      title: map['title'] as String,
      description: map['description'] as String?,
      isDone: (map['is_done'] as bool?) ?? false,
      repeat: TaskRepeatExt.fromString(map['repeat'] as String?),
      subtasks: (map['subtasks'] as List?)
              ?.map((s) => SubtaskModel.fromMap(s as Map<String, dynamic>))
              .toList() ??
          [],
      dueDate: map['due_date'] != null
          ? DateTime.parse(map['due_date'] as String)
          : null,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      position: (map['position'] as int?) ?? 0,
      reminderMinutes: map['reminder_minutes'] as int?,
      isSynced: (map['is_synced'] as bool?) ?? true,
      isDeleted: (map['is_deleted'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'title': title,
      'description': description,
      'is_done': isDone,
      'repeat': repeat.value,
      'subtasks': subtasks.map((s) => s.toMap()).toList(),
      'due_date': dueDate?.toIso8601String(),
      'position': position,
      'reminder_minutes': reminderMinutes,
    };
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'is_done': isDone,
      'repeat': repeat.value,
      'subtasks': subtasks.map((s) => s.toMap()).toList(),
      'due_date': dueDate?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'position': position,
      'reminder_minutes': reminderMinutes,
      'is_synced': isSynced,
      'is_deleted': isDeleted,
    };
  }

  TaskModel copyWith({
    String? userId,
    String? title,
    String? description,
    bool? isDone,
    TaskRepeat? repeat,
    List<SubtaskModel>? subtasks,
    DateTime? dueDate,
    int? position,
    int? reminderMinutes,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isSynced,
    bool? isDeleted,
  }) {
    return TaskModel(
      id: id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      isDone: isDone ?? this.isDone,
      repeat: repeat ?? this.repeat,
      subtasks: subtasks ?? this.subtasks,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      position: position ?? this.position,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      isSynced: isSynced ?? this.isSynced,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  int get completedSubtasksCount => subtasks.where((s) => s.isDone).length;
}
