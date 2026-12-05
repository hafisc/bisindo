class UserProfile {
  final String id;
  final String name;
  final String email;
  final String? avatarUrl;
  final DateTime? joinedAt;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.joinedAt,
  });

  /// Profil kosong untuk pengguna yang belum login.
  static const empty = UserProfile(
    id: '',
    name: 'Pengguna',
    email: '-',
  );

  bool get isEmpty => id.isEmpty;
  bool get isNotEmpty => id.isNotEmpty;

  /// Nama yang aman ditampilkan di UI (tidak pernah kosong).
  String get displayName => name.trim().isEmpty ? 'Pengguna' : name.trim();

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? avatarUrl,
    DateTime? joinedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }
}
