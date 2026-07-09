class BookingModel {
  final int? id;
  final String date;
  final String time;
  final String style;
  final String note;
  final int? userId;

  BookingModel({
    this.id,
    required this.date,
    required this.time,
    required this.style,
    required this.note,
    this.userId,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) => BookingModel(
    id: json['id'],
    date: json['date'] ?? '',
    time: json['time'] ?? '',
    style: json['style'] ?? '',
    note: json['note'] ?? '',
    userId: json['userId'],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'time': time,
    'style': style,
    'note': note,
    'userId': userId,
  };
}
