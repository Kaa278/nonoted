import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../core/theme.dart';
import '../../providers/task_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/task_model.dart';
import '../../models/subtask_model.dart';
import '../../widgets/task_card.dart';
import '../../widgets/animated_fab.dart';
import '../../services/notification_service.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  bool _isSearching = false;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  bool _isSelecting = false;
  final Set<String> _selectedIds = {};

  bool _pendingExpanded = true;
  bool _doneExpanded = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _searchQuery = _searchCtrl.text.toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _enterSelectionMode(TaskModel task) {
    setState(() {
      _isSelecting = true;
      _selectedIds.add(task.id);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelecting = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) _isSelecting = false;
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _bulkDelete(TaskProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus Terpilih?',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        content: Text('Hapus ${_selectedIds.length} task yang dipilih?',
            style: GoogleFonts.poppins()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Hapus', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      provider.bulkDelete(_selectedIds.toList());
      _exitSelectionMode();
    }
  }

  void _bulkToggleDone(TaskProvider provider, bool isDone) {
    final selectedTasks =
        provider.tasks.where((t) => _selectedIds.contains(t.id)).toList();
    provider.bulkToggleDone(selectedTasks, isDone);
    _exitSelectionMode();
  }

  void _showAddTaskSheet({TaskModel? task}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddTaskSheet(task: task),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: _isSelecting
            ? Text('${_selectedIds.length} terpilih',
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700, fontSize: 18))
            : _isSearching
                ? TextField(
                    controller: _searchCtrl,
                    autofocus: false, // Jangan otomatis buka keyboard
                    decoration: const InputDecoration(
                      hintText: 'Cari task...',
                      border: InputBorder.none,
                      filled: false,
                    ),
                    style: GoogleFonts.poppins(fontSize: 16),
                  )
                : Text('Task',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700, fontSize: 22)),
        backgroundColor: AppColors.surface,
        leading: _isSelecting
            ? IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: _exitSelectionMode)
            : _isSearching
                ? IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => setState(() {
                      _isSearching = false;
                      _searchCtrl.clear();
                    }),
                  )
                : null,
        actions: [
          if (_isSelecting) ...[
            Consumer<TaskProvider>(builder: (ctx, provider, _) {
              return Row(
                children: [
                  if (_selectedIds.length == 1)
                    IconButton(
                      icon: const Icon(Icons.edit_rounded,
                          color: AppColors.primary),
                      onPressed: () {
                        final task = provider.tasks
                            .firstWhere((t) => _selectedIds.contains(t.id));
                        _exitSelectionMode();
                        _showAddTaskSheet(task: task);
                      },
                      tooltip: 'Edit',
                    ),
                  IconButton(
                    icon: const Icon(Icons.check_circle_outline_rounded,
                        color: AppColors.success),
                    onPressed: () => _bulkToggleDone(provider, true),
                    tooltip: 'Tandai Selesai',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.error),
                    onPressed: () => _bulkDelete(provider),
                    tooltip: 'Hapus',
                  ),
                ],
              );
            }),
          ] else ...[
            IconButton(
              icon: Icon(
                  _isSearching ? Icons.close_rounded : Icons.search_rounded),
              onPressed: () => setState(() {
                if (_isSearching) {
                  _searchCtrl.clear();
                } else {
                  _isSearching = true;
                }
              }),
            ),
          ],
        ],
      ),
      body: Consumer<TaskProvider>(
        builder: (ctx, provider, _) {
          if (provider.isLoading) {
            return Skeletonizer(
              enabled: true,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                itemCount: 5,
                itemBuilder: (ctx, i) => TaskCard(
                  task: TaskModel(
                    id: 'skele-$i',
                    userId: 'fake',
                    title: 'Loading Task Title',
                    description: 'Loading task description for skeletonizer.',
                    repeat: TaskRepeat.none,
                    isDone: false,
                    createdAt: DateTime.now(),
                    updatedAt: DateTime.now(),
                  ),
                ),
              ),
            );
          }
          final allTasks = provider.tasks.where((t) {
            if (_searchQuery.isEmpty) return true;
            return t.title.toLowerCase().contains(_searchQuery) ||
                (t.description?.toLowerCase().contains(_searchQuery) ?? false);
          }).toList();

          if (allTasks.isEmpty && !provider.isLoading) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                      _searchQuery.isEmpty
                          ? Icons.check_circle_outline_rounded
                          : Icons.search_off_rounded,
                      size: 64,
                      color: AppColors.grey300),
                  const SizedBox(height: 12),
                  Text(
                      _searchQuery.isEmpty
                          ? 'Belum ada task'
                          : 'Task tidak ditemukan',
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
              return provider.loadTasks(auth.userId);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                _buildCollapsibleSection(
                  title: 'Belum selesai',
                  count: allTasks.where((t) => !t.isDone).length,
                  color: AppColors.primary,
                  isExpanded: _pendingExpanded,
                  onToggle: () =>
                      setState(() => _pendingExpanded = !_pendingExpanded),
                  tasks: allTasks.where((t) => !t.isDone).toList(),
                  provider: provider,
                  startIndex: 0,
                ),
                const SizedBox(height: 24),
                _buildCollapsibleSection(
                  title: 'Selesai',
                  count: allTasks.where((t) => t.isDone).length,
                  color: AppColors.success,
                  isExpanded: _doneExpanded,
                  onToggle: () =>
                      setState(() => _doneExpanded = !_doneExpanded),
                  tasks: allTasks.where((t) => t.isDone).toList(),
                  provider: provider,
                  startIndex: allTasks.where((t) => !t.isDone).length,
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: AnimatedFab(
        onPressed: _showAddTaskSheet,
        icon: Icons.add_rounded,
      ),
    );
  }

  Widget _buildCollapsibleSection({
    required String title,
    required int count,
    required Color color,
    required bool isExpanded,
    required VoidCallback onToggle,
    required List<TaskModel> tasks,
    required TaskProvider provider,
    required int startIndex,
  }) {
    // Selalu tampilkan header meskipun kosong, biar user gak bingung pas klik collapse
    return Column(
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(width: 8),
                Text(title,
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppColors.grey700)),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('$count',
                      style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: color,
                          fontWeight: FontWeight.w600)),
                ),
                const Spacer(),
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppColors.grey400,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (isExpanded)
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles:
                false, // We use custom drag handle in TaskCard
            itemCount: tasks.length,
            onReorder: (oldIdx, newIdx) {
              if (_searchQuery.isNotEmpty) return;

              // Map local section index back to global provider index if needed
              // or just reorder within the global list if that's easier.
              // Since provider.reorderTasks works on the whole _tasks,
              // we need to find the actual indices.
              final actualOldIdx = provider.tasks.indexOf(tasks[oldIdx]);
              var actualNewIdx = provider.tasks
                  .indexOf(tasks[newIdx == tasks.length ? newIdx - 1 : newIdx]);
              if (newIdx == tasks.length) actualNewIdx++;

              provider.reorderTasks(actualOldIdx, actualNewIdx);
            },
            itemBuilder: (ctx, index) {
              final t = tasks[index];
              return TaskCard(
                key: ValueKey(t.id),
                task: t,
                index: _searchQuery.isEmpty
                    ? index
                    : null, // Hide drag handle during search
                isSelecting: _isSelecting,
                isSelected: _selectedIds.contains(t.id),
                onLongPress: () => _enterSelectionMode(t),
                onSelect: () => _toggleSelection(t.id),
              );
            },
          ),
      ],
    );
  }
}

class _AddTaskSheet extends StatefulWidget {
  final TaskModel? task;
  const _AddTaskSheet({this.task});
  @override
  State<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<_AddTaskSheet> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _subtaskCtrls = <TextEditingController>[];
  TaskRepeat _repeat = TaskRepeat.none;
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  int? _reminderMinutes;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.task != null) {
      _titleCtrl.text = widget.task!.title;
      _descCtrl.text = widget.task!.description ?? '';
      _repeat = widget.task!.repeat;
      _dueDate = widget.task!.dueDate;
      if (widget.task!.dueDate != null) {
        _dueTime = TimeOfDay.fromDateTime(widget.task!.dueDate!);
      }
      for (var s in widget.task!.subtasks) {
        _subtaskCtrls.add(TextEditingController(text: s.title));
      }
      _reminderMinutes = widget.task!.reminderMinutes;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    for (var ctrl in _subtaskCtrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _addSubtask() {
    setState(() {
      _subtaskCtrls.add(TextEditingController());
    });
  }

  void _removeSubtask(int index) {
    setState(() {
      _subtaskCtrls[index].dispose();
      _subtaskCtrls.removeAt(index);
    });
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty) return;
    final auth = context.read<AuthProvider>();
    // Removed guest restriction: savings are now handled by TaskProvider (local storage for guests)
    setState(() => _saving = true);

    final subtasks = _subtaskCtrls
        .where((c) => c.text.trim().isNotEmpty)
        .map((c) => SubtaskModel(title: c.text.trim()))
        .toList();

    DateTime? finalDueDate;
    if (_dueDate != null) {
      finalDueDate = DateTime(
        _dueDate!.year,
        _dueDate!.month,
        _dueDate!.day,
        _dueTime?.hour ?? 0,
        _dueTime?.minute ?? 0,
      );
    }

    if (widget.task != null) {
      await context.read<TaskProvider>().updateTask(
            widget.task!.copyWith(
              title: _titleCtrl.text.trim(),
              description:
                  _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
              repeat: _repeat,
              subtasks: subtasks,
              dueDate: finalDueDate,
              reminderMinutes: _reminderMinutes,
            ),
          );
    } else {
      await context.read<TaskProvider>().createTask(
            uid: auth.userId,
            title: _titleCtrl.text.trim(),
            description:
                _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
            repeat: _repeat,
            subtasks: subtasks,
            dueDate: finalDueDate,
            reminderMinutes: _reminderMinutes,
          );
    }

    if (mounted) {
      final taskProvider = context.read<TaskProvider>();
      if (taskProvider.errorMessage != null) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Gagal: ${taskProvider.errorMessage}',
                      style: GoogleFonts.poppins(fontSize: 14)),
                ),
              ],
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      } else {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline_rounded,
                    color: Colors.white),
                const SizedBox(width: 12),
                Text('Task berhasil disimpan!',
                    style: GoogleFonts.poppins(
                        fontSize: 14, fontWeight: FontWeight.w500)),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 0)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) setState(() => _dueDate = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? TimeOfDay.now(),
    );
    if (t != null) {
      setState(() {
        _dueTime = t;
        // Jika belum pilih tanggal, otomatis kasih hari ini
        if (_dueDate == null) {
          _dueDate = DateTime.now();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(widget.task != null ? 'Edit task' : 'Task baru',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextField(
              controller: _titleCtrl,
              style: GoogleFonts.poppins(fontSize: 15),
              decoration: const InputDecoration(
                labelText: 'Judul task',
                prefixIcon: Icon(Icons.task_alt_rounded),
              ),
              autofocus: false,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              style: GoogleFonts.poppins(fontSize: 14),
              decoration: const InputDecoration(
                labelText: 'Deskripsi (opsional)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Ulangi:',
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: AppColors.grey500)),
                const SizedBox(width: 12),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: TaskRepeat.values
                          .map((r) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(r.label,
                                      style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: _repeat == r
                                              ? Colors.white
                                              : AppColors.primary)),
                                  selected: _repeat == r,
                                  selectedColor: AppColors.primary,
                                  backgroundColor:
                                      AppColors.primary.withOpacity(0.08),
                                  onSelected: (_) =>
                                      setState(() => _repeat = r),
                                  side: BorderSide.none,
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Subtugas:',
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: AppColors.grey500)),
                TextButton.icon(
                  onPressed: _addSubtask,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label:
                      Text('Tambah', style: GoogleFonts.poppins(fontSize: 12)),
                ),
              ],
            ),
            ...List.generate(_subtaskCtrls.length, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _subtaskCtrls[index],
                        style: GoogleFonts.poppins(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Nama subtugas',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          prefixIcon: const Icon(Icons.subdirectory_arrow_right,
                              size: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: AppColors.grey200),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline,
                          size: 20, color: AppColors.error),
                      onPressed: () => _removeSubtask(index),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.grey100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text(
                            _dueDate != null
                                ? '${_dueDate!.day}/${_dueDate!.month}/${_dueDate!.year}'
                                : 'Pilih Tanggal',
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: _dueDate != null
                                    ? AppColors.grey900
                                    : AppColors.grey500),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: _pickTime,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.grey100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_rounded,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text(
                            _dueTime != null
                                ? '${_dueTime!.hour.toString().padLeft(2, '0')}:${_dueTime!.minute.toString().padLeft(2, '0')}'
                                : 'Pilih Jam',
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: _dueTime != null
                                    ? AppColors.grey900
                                    : AppColors.grey500),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_dueDate != null || _dueTime != null) ...[
              const SizedBox(height: 12),
              FutureBuilder<bool>(
                future: Future.wait([
                  NotificationService().isExactAlarmPermissionGranted(),
                  NotificationService().isNotificationPermissionGranted(),
                ]).then((results) => results.every((r) => r)),
                builder: (context, snapshot) {
                  if (snapshot.hasData && snapshot.data == false) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: AppColors.error.withOpacity(0.1)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded,
                              color: AppColors.error, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Notifikasi mungkin tidak muncul',
                                  style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.error),
                                ),
                                Text(
                                  'Klik di sini untuk mengaktifkan izin.',
                                  style: GoogleFonts.poppins(
                                      fontSize: 11, color: AppColors.grey700),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => _showPermissionGuideDialogInside(),
                            child: Text('Perbaiki',
                                style: GoogleFonts.poppins(
                                    fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
            const SizedBox(height: 16),
            Text('Pengingat sebelum deadline:',
                style: GoogleFonts.poppins(
                    fontSize: 13, color: AppColors.grey500)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildReminderChip(null, 'Mati'),
                  _buildReminderChip(10, '10m'),
                  _buildReminderChip(15, '15m'),
                  _buildReminderChip(30, '30m'),
                  _buildReminderChip(60, '1j'),
                  _buildReminderChip(1440, '1h'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text('Simpan Task',
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPermissionGuideDialogInside() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Izin Notifikasi',
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPermissionItem(
              icon: Icons.alarm_on_rounded,
              title: 'Alarms & Reminders',
              subtitle: 'Izin untuk menjadwalkan tugas',
              onTap: () => NotificationService().openAlarmSettings(),
            ),
            const SizedBox(height: 12),
            _buildPermissionItem(
              icon: Icons.notifications_active_rounded,
              title: 'Notification Access',
              subtitle: 'Aktifkan semua notifikasi',
              onTap: () => NotificationService().openNotificationSettings(),
            ),
            const SizedBox(height: 12),
            _buildPermissionItem(
              icon: Icons.notifications_paused_rounded,
              title: 'Coba Notifikasi',
              subtitle: 'Tes apakah HP lu bisa bunyi sekarang',
              onTap: () => NotificationService().showTestNotification(
                title: 'Mantap!',
                body: 'Kalau lu liat ini, berarti sistem notifikasi aman.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Tutup', style: GoogleFonts.poppins()),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(subtitle,
                      style: GoogleFonts.poppins(
                          fontSize: 11, color: AppColors.grey500)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.grey400, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderChip(int? minutes, String label) {
    bool isSelected = _reminderMinutes == minutes;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label,
            style: GoogleFonts.poppins(
                fontSize: 12,
                color: isSelected ? Colors.white : AppColors.primary)),
        selected: isSelected,
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.primary.withOpacity(0.08),
        onSelected: (_) => setState(() => _reminderMinutes = minutes),
        side: BorderSide.none,
      ),
    );
  }
}
