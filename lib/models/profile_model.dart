class ProfileModel {
  final String id;
  final String? displayName;
  final String? bio;
  final String? avatars;
  final DateTime? updatedAt;

  const ProfileModel({
    required this.id,
    this.displayName,
    this.bio,
    this.avatars,
    this.updatedAt,
  });

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id'] as String,
      displayName: map['display_name'] as String?,
      bio: map['bio'] as String?,
      avatars: map['avatars'] as String?,
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'display_name': displayName,
      'bio': bio,
      'avatars': avatars,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  ProfileModel copyWith({
    String? id,
    String? displayName,
    String? bio,
    String? avatars,
    DateTime? updatedAt,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      avatars: avatars ?? this.avatars,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String get initials {
    if (displayName == null || displayName!.isEmpty) return '?';
    final parts = displayName!.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return displayName![0].toUpperCase();
  }
}
