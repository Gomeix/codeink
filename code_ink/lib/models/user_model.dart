class UserModel {
  final int? id;
  final String name;
  final String email;
  final String phone;
  final String cpf;
  final String role;

  UserModel({
    this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.cpf = '',
    this.role = 'CLIENTE',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'],
    name: json['name'] ?? '',
    email: json['email'] ?? '',
    phone: json['phone'] ?? '',
    cpf: json['cpf'] ?? '',
    role: json['role'] ?? 'CLIENTE',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'cpf': cpf,
    'role': role,
  };
}
