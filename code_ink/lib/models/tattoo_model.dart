class TattooModel {
  final int? id;
  final String title;
  final String style;
  final String image;
  final int? tattooerId;
  final String tattooerName;
  final String tattooerProfileImage;

  TattooModel({
    this.id,
    required this.title,
    required this.style,
    required this.image,
    this.tattooerId,
    this.tattooerName = '',
    this.tattooerProfileImage = '',
  });

  factory TattooModel.fromJson(Map<String, dynamic> json) => TattooModel(
    id: json['id'],
    title: json['title'] ?? '',
    style: json['style'] ?? '',
    image: json['image'] ?? '',
    tattooerId: json['tattooerId'],
    tattooerName: json['tattooerName'] ?? '',
    tattooerProfileImage: json['tattooerProfileImage'] ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'style': style,
    'image': image,
    'tattooerId': tattooerId,
  };
}
