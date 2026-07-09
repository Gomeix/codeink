class TattooModel {
  final int? id;
  final String title;
  final String style;
  final String image;

  TattooModel({
    this.id,
    required this.title,
    required this.style,
    required this.image,
  });

  factory TattooModel.fromJson(Map<String, dynamic> json) => TattooModel(
    id: json['id'],
    title: json['title'] ?? '',
    style: json['style'] ?? '',
    image: json['image'] ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'style': style,
    'image': image,
  };
}
