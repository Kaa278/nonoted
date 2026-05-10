import '../core/constants.dart';
import '../core/supabase_client.dart';
import '../models/task_model.dart';
import '../models/subtask_model.dart';

class TaskService {
  Future<List<TaskModel>> fetchTasks(String uid) async {
    final data = await supabase
        .from(AppConstants.tasksTable)
        .select()
        .eq('user_id', uid)
        .order('position', ascending: true);
    return (data as List).map((e) => TaskModel.fromMap(e)).toList();
  }

  Future<TaskModel> upsertTask(TaskModel task) async {
    final data = await supabase
        .from(AppConstants.tasksTable)
        .upsert({
          'id': task.id,
          'user_id': task.userId,
          'title': task.title,
          'description': task.description,
          'is_done': task.isDone,
          'repeat': task.repeat.value,
          'subtasks': task.subtasks.map((s) => s.toMap()).toList(),
          'due_date': task.dueDate?.toIso8601String(),
          'created_at': task.createdAt.toIso8601String(),
          'updated_at': task.updatedAt.toIso8601String(),
          'position': task.position,
          'reminder_minutes': task.reminderMinutes,
        }, onConflict: 'id')
        .select()
        .single();
    return TaskModel.fromMap(data);
  }

  Future<TaskModel> createTask({
    required String userId,
    required String title,
    String? description,
    TaskRepeat repeat = TaskRepeat.none,
    List<SubtaskModel> subtasks = const [],
    DateTime? dueDate,
    int position = 0,
  }) async {
    final data = await supabase
        .from(AppConstants.tasksTable)
        .insert({
          'user_id': userId,
          'title': title,
          'description': description,
          'is_done': false,
          'repeat': repeat.value,
          'subtasks': subtasks.map((s) => s.toMap()).toList(),
          'due_date': dueDate?.toIso8601String(),
          'position': position,
        })
        .select()
        .single();
    return TaskModel.fromMap(data);
  }

  Future<TaskModel> updateTask(TaskModel task) async {
    return upsertTask(task);
  }

  Future<void> deleteTask(String id) async {
    await supabase.from(AppConstants.tasksTable).delete().eq('id', id);
  }

  Future<TaskModel> toggleDone(TaskModel task) async {
    return updateTask(task.copyWith(isDone: !task.isDone));
  }

  Future<void> updateTasksPositions(List<TaskModel> tasks) async {
    for (var task in tasks) {
      await supabase
          .from(AppConstants.tasksTable)
          .update({'position': task.position}).eq('id', task.id);
    }
  }
}
