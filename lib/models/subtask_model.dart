class SubtaskModel {
  final String title;
  final bool isDone;

  const SubtaskModel({
    required this.title,
    this.isDone = false,
  });

  factory SubtaskModel.fromMap(Map<String, dynamic> map) {
    return SubtaskModel(
      title: map['title'] as String,
      isDone: (map['is_done'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'is_done': isDone,
    };
  }

  SubtaskModel copyWith({
    String? title,
    bool? isDone,
  }) {
    return SubtaskModel(
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
    );
  }
}
