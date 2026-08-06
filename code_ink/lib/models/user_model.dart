class UserModel {
  final int? id;
  final String name;
  final String email;
  final String phone;
  final String cpf;
  final String role;
  final String profileImage;
  final String biography;
  final String mainStyle;
  final String instagram;

  UserModel({
    this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.cpf = '',
    this.role = 'CLIENTE',
    this.profileImage = '',
    this.biography = '',
    this.mainStyle = '',
    this.instagram = '',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'],
    name: json['name'] ?? '',
    email: json['email'] ?? '',
    phone: json['phone'] ?? '',
    cpf: json['cpf'] ?? '',
    role: json['role'] ?? 'CLIENTE',
    profileImage: json['profileImage'] ?? '',
    biography: json['biography'] ?? '',
    mainStyle: json['mainStyle'] ?? '',
    instagram: json['instagram'] ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'cpf': cpf,
    'role': role,
    'profileImage': profileImage,
    'biography': biography,
    'mainStyle': mainStyle,
    'instagram': instagram,
  };
}
