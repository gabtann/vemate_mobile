/// Pengguna aplikasi v2. `role`: `pelanggan`, `mitra`, atau `admin`.
/// Password TIDAK disimpan di model ini (hanya di lapisan penyimpanan).
class AppUser {
  const AppUser({
    required this.id,
    required this.role,
    required this.name,
    required this.phone,
    required this.isActive,
    required this.createdAt,
  });

  static const rolePelanggan = 'pelanggan';
  static const roleMitra = 'mitra';
  static const roleAdmin = 'admin';

  final int id;
  final String role;
  final String name;
  final String phone;
  final bool isActive;
  final DateTime createdAt;

  AppUser copyWith({String? name, String? phone, bool? isActive}) => AppUser(
        id: id,
        role: role,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
      );

  factory AppUser.fromMap(Map<String, Object?> map) => AppUser(
        id: map['id'] as int,
        role: map['role'] as String,
        name: map['name'] as String,
        phone: map['phone'] as String,
        isActive: (map['is_active'] as int) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'role': role,
        'name': name,
        'phone': phone,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };
}
