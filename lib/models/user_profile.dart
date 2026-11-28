/// Model profil pengguna yang terautentikasi dari tabel `public.profiles`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.whatsappNumber,
    required this.role,
  });

  final String id;
  final String name;
  final String whatsappNumber;
  final String role;

  bool get isAdmin => role == 'admin';
  bool get isOwner => role == 'owner';

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      whatsappNumber: (json['whatsapp_number'] ?? '').toString(),
      role: (json['role'] ?? 'owner').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'whatsapp_number': whatsappNumber,
      'role': role,
    };
  }
}
