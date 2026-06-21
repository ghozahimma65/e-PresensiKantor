class UserModel {
  final int? id;
  final String name;
  final String nip;
  final String password;
  final String role; // 'Admin' | 'User'
  final String? jabatan;
  final String? noHp;

  const UserModel({
    this.id,
    required this.name,
    required this.nip,
    required this.password,
    required this.role,
    this.jabatan,
    this.noHp,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      nip: map['nip'] as String,
      password: map['password'] as String,
      role: map['role'] as String,
      jabatan: map['jabatan'] as String?,
      noHp: map['no_hp'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'nip': nip,
      'password': password,
      'role': role,
      'jabatan': jabatan,
      'no_hp': noHp,
    };
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? nip,
    String? password,
    String? role,
    String? jabatan,
    String? noHp,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      nip: nip ?? this.nip,
      password: password ?? this.password,
      role: role ?? this.role,
      jabatan: jabatan ?? this.jabatan,
      noHp: noHp ?? this.noHp,
    );
  }

  bool get isAdmin => role == 'Admin';
}
