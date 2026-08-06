class BookingModel {
  final int? id;
  final String date;
  final String time;
  final String style;
  final String note;
  final int? userId;
  final String clientName;
  final double value;
  final double cost;
  final String status;
  final int? tattooerId;
  final String tattooerName;
  final int? drawingRating;
  final int? comfortRating;
  final int? tattooerRating;
  final String tattooerProfileImage;
  final int? resultRating;

  BookingModel({
    this.id,
    required this.date,
    required this.time,
    required this.style,
    required this.note,
    this.userId,
    this.clientName = '',
    this.value = 0,
    this.cost = 0,
    this.status = 'PENDENTE',
    this.tattooerId,
    this.tattooerName = '',
    this.drawingRating,
    this.comfortRating,
    this.tattooerRating,
    this.tattooerProfileImage = '',
    this.resultRating,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) => BookingModel(
    id: json['id'],
    date: (json['date'] ?? '').toString().split('T').first,
    time: json['time'] ?? '',
    style: json['style'] ?? '',
    note: json['note'] ?? '',
    userId: json['userId'],
    clientName: json['clientName'] ?? '',
    value: double.tryParse('${json['value'] ?? 0}') ?? 0,
    cost: double.tryParse('${json['cost'] ?? 0}') ?? 0,
    status: json['status'] ?? 'PENDENTE',
    tattooerId: json['tattooerId'],
    tattooerName: json['tattooerName'] ?? '',
    drawingRating: json['drawingRating'],
    comfortRating: json['comfortRating'],
    tattooerRating: json['tattooerRating'],
    tattooerProfileImage: json['tattooerProfileImage'] ?? '',
    resultRating: json['resultRating'],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'time': time,
    'style': style,
    'note': note,
    'userId': userId,
    'value': value,
    'cost': cost,
    'status': status,
    'tattooerId': tattooerId,
  };

  double get profit => value - cost;
}
