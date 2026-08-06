class FeedbackModel {
  const FeedbackModel({
    required this.id,
    required this.clientName,
    required this.clientProfileImage,
    required this.comment,
    required this.drawingRating,
    required this.comfortRating,
    required this.tattooerRating,
    required this.resultRating,
    required this.style,
  });

  final int id;
  final String clientName;
  final String clientProfileImage;
  final String comment;
  final int drawingRating;
  final int comfortRating;
  final int tattooerRating;
  final int resultRating;
  final String style;

  double get average =>
      (drawingRating + comfortRating + tattooerRating + resultRating) / 4;

  factory FeedbackModel.fromJson(Map<String, dynamic> json) => FeedbackModel(
        id: json['id'],
        clientName: json['clientName'] ?? 'Cliente',
        clientProfileImage: json['clientProfileImage'] ?? '',
        comment: json['comment'] ?? '',
        drawingRating: json['drawingRating'] ?? 0,
        comfortRating: json['comfortRating'] ?? 0,
        tattooerRating: json['tattooerRating'] ?? 0,
        resultRating: json['resultRating'] ?? 0,
        style: json['style'] ?? '',
      );
}
