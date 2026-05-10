class NoteModel {
  final String id;
  final String userId;
  final String? title;
  final String? content;
  final bool isPinned;
  final bool isDraft;
  final String color;
  final String? pin;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSynced;
  final bool isDeleted;

  const NoteModel({
    required this.id,
    required this.userId,
    this.title,
    this.content,
    this.isPinned = false,
    this.isDraft = false,
    this.color = '#FFFFFF',
    this.pin,
    required this.createdAt,
    required this.updatedAt,
    this.isSynced = true,
    this.isDeleted = false,
  });

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map['id'] as String,
      userId: (map['user_id'] as String?) ?? '',
      title: map['title'] as String?,
      content: map['content'] as String?,
      isPinned: (map['is_pinned'] as bool?) ?? false,
      isDraft: (map['is_draft'] as bool?) ?? false,
      color: (map['color'] as String?) ?? '#FFFFFF',
      pin: map['pin'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      isSynced: (map['is_synced'] as bool?) ?? true,
      isDeleted: (map['is_deleted'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'title': title,
      'content': content,
      'is_pinned': isPinned,
      'is_draft': isDraft,
      'color': color,
      'pin': pin,
    };
  }

  Map<String, dynamic> toLocalMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'content': content,
      'is_pinned': isPinned,
      'is_draft': isDraft,
      'color': color,
      'pin': pin,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_synced': isSynced,
      'is_deleted': isDeleted,
    };
  }

  NoteModel copyWith({
    String? userId,
    String? title,
    String? content,
    bool? isPinned,
    bool? isDraft,
    String? color,
    String? pin,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isSynced,
    bool? isDeleted,
  }) {
    return NoteModel(
      id: id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      content: content ?? this.content,
      isPinned: isPinned ?? this.isPinned,
      isDraft: isDraft ?? this.isDraft,
      color: color ?? this.color,
      pin: pin == '' ? null : (pin ?? this.pin),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      isSynced: isSynced ?? this.isSynced,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  bool get isLocked => pin != null && pin!.isNotEmpty;

  bool get isEmpty =>
      (title == null || title!.isEmpty) &&
      (content == null || content!.isEmpty);
  String get displayTitle =>
      (title != null && title!.isNotEmpty) ? title! : 'Catatan tanpa judul';
  String get preview => content != null && content!.isNotEmpty
      ? content!.length > 100
          ? '${content!.substring(0, 100)}...'
          : content!
      : '';
}
