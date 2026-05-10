import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';

class TaskCard extends StatefulWidget {
  final TaskModel task;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback? onLongPress;
  final VoidCallback? onSelect;
  final int? index; // For ReorderableListView

  const TaskCard({
    super.key,
    required this.task,
    this.isSelecting = false,
    this.isSelected = false,
    this.onLongPress,
    this.onSelect,
    this.index,
  });

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late AnimationController _checkController;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _checkController.addStatusListener((status) async {
      if (status == AnimationStatus.completed && !widget.task.isDone) {
        // Checking task
        await Future.delayed(const Duration(milliseconds: 150));
        if (mounted) {
          // Gak usah di-reset, biar dia tetep ijo sampe dipindah ke list Selesai
          context.read<TaskProvider>().toggleDone(widget.task);
          setState(() => _isChecking = false);
        }
      } else if (status == AnimationStatus.dismissed && widget.task.isDone) {
        // Unchecking task
        await Future.delayed(const Duration(milliseconds: 100));
        if (mounted) {
          context.read<TaskProvider>().toggleDone(widget.task);
          setState(() => _isChecking = false);
        }
      }
    });

    if (widget.task.isDone) {
      _checkController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _checkController.dispose();
    super.dispose();
  }

  String _formatDueDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year;
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '$d/$m/$y • $hh:$mm';
  }

  bool get _hasExtraContent =>
      (widget.task.description != null &&
          widget.task.description!.trim().isNotEmpty) ||
      widget.task.subtasks.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.isSelected
              ? AppColors.primary
              : _expanded
                  ? AppColors.grey200
                  : Colors.transparent,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.grey300.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.isSelecting
              ? widget.onSelect
              : (_hasExtraContent
                  ? () => setState(() => _expanded = !_expanded)
                  : null),
          onLongPress: widget.onLongPress,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
                leading: widget.isSelecting
                    ? Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.isSelected
                              ? AppColors.primary
                              : Colors.transparent,
                          border: Border.all(
                            color: widget.isSelected
                                ? AppColors.primary
                                : AppColors.grey300,
                            width: 2,
                          ),
                        ),
                        child: widget.isSelected
                            ? const Icon(Icons.check_rounded,
                                color: Colors.white, size: 14)
                            : null,
                      )
                    : GestureDetector(
                        onTap: () {
                          if (!_isChecking) {
                            setState(() => _isChecking = true);
                            if (widget.task.isDone) {
                              _checkController.reverse();
                            } else {
                              _checkController.forward();
                            }
                          } else {
                            // Cancel animation
                            if (widget.task.isDone) {
                              _checkController.forward();
                            } else {
                              _checkController.reverse();
                            }
                            setState(() => _isChecking = false);
                          }
                        },
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Lingkaran Dasar / Border
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.grey300,
                                  width: 2,
                                ),
                              ),
                            ),
                            // Animasi "Isi" (Fill) & Arc
                            AnimatedBuilder(
                              animation: _checkController,
                              builder: (context, child) {
                                final val = _checkController.value;
                                return Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Solid fill background (hanya kalau hampir selesai atau sudah selesai)
                                    if (val > 0.8)
                                      Transform.scale(
                                        scale: (val - 0.8) / 0.2,
                                        child: Container(
                                          width: 24,
                                          height: 24,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppColors.success,
                                          ),
                                        ),
                                      ),
                                    // Arc muter-muter
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        value: val,
                                        strokeWidth: 2,
                                        color: AppColors.success,
                                        backgroundColor: Colors.transparent,
                                      ),
                                    ),
                                    // Icon Centang (Pop in during fill)
                                    if (val > 0.5)
                                      Transform.scale(
                                        scale: (val - 0.5) / 0.5,
                                        child: Icon(
                                          Icons.check_rounded,
                                          color: val > 0.8
                                              ? Colors.white
                                              : AppColors.success,
                                          size: 14,
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                title: Text(
                  widget.task.title,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: widget.task.isDone
                        ? AppColors.grey400
                        : AppColors.grey900,
                    decoration:
                        widget.task.isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: _buildSubtitle(),
                trailing: widget.isSelecting
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.index != null &&
                              context.read<TaskProvider>().errorMessage == null)
                            ReorderableDragStartListener(
                              index: widget.index!,
                              child: const Icon(Icons.drag_indicator_rounded,
                                  color: AppColors.grey300),
                            ),
                          const SizedBox(width: 4),
                        ],
                      ),
              ),
              if (_expanded) _buildExpandedContent(provider),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubtitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.task.description != null &&
            widget.task.description!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              widget.task.description!,
              maxLines: _expanded ? null : 2,
              overflow: _expanded ? null : TextOverflow.ellipsis,
              style:
                  GoogleFonts.poppins(fontSize: 12, color: AppColors.grey500),
            ),
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            if (widget.task.subtasks.isNotEmpty) ...[
              const Icon(Icons.checklist_rounded,
                  size: 14, color: AppColors.grey400),
              const SizedBox(width: 4),
              Text(
                '${widget.task.completedSubtasksCount}/${widget.task.subtasks.length}',
                style:
                    GoogleFonts.poppins(fontSize: 11, color: AppColors.grey400),
              ),
              const SizedBox(width: 12),
            ],
            if (widget.task.repeat != TaskRepeat.none) ...[
              const Icon(Icons.repeat_rounded,
                  size: 14, color: AppColors.primary),
              const SizedBox(width: 4),
              Text(
                widget.task.repeat.label,
                style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: 12),
            ],
            if (widget.task.dueDate != null) ...[
              const Icon(Icons.calendar_today_outlined,
                  size: 11, color: AppColors.grey400),
              const SizedBox(width: 4),
              Text(
                _formatDueDate(widget.task.dueDate!),
                style:
                    GoogleFonts.poppins(fontSize: 11, color: AppColors.grey400),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildExpandedContent(TaskProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 1),
          const SizedBox(height: 12),
          if (widget.task.subtasks.isNotEmpty) ...[
            // This divider was duplicated in the instruction, keeping only one
            // const Divider(height: 1),
            // const SizedBox(height: 12),
            ...List.generate(widget.task.subtasks.length, (index) {
              final subtask = widget.task.subtasks[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => provider.toggleSubtask(widget.task, index),
                  child: Row(
                    children: [
                      Icon(
                        subtask.isDone
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: 18,
                        color: subtask.isDone
                            ? AppColors.success
                            : AppColors.grey400,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          subtask.title,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: subtask.isDone
                                ? AppColors.grey400
                                : AppColors.grey700,
                            decoration: subtask.isDone
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
