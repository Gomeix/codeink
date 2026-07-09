class UserModel {
  final int? id;
  final String name;
  final String email;
  final String phone;
  final String cpf;

  UserModel({
    this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.cpf = '',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'],
    name: json['name'] ?? '',
    email: json['email'] ?? '',
    phone: json['phone'] ?? '',
    cpf: json['cpf'] ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'cpf': cpf,
  };
}
