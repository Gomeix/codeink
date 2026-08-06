class BookingNotificationModel {
  const BookingNotificationModel({
    required this.id,
    required this.bookingId,
    required this.clientId,
    required this.type,
    required this.title,
    required this.message,
    required this.price,
    required this.isRead,
  });

  final int id;
  final int bookingId;
  final int clientId;
  final String type;
  final String title;
  final String message;
  final double price;
  final bool isRead;

  factory BookingNotificationModel.fromJson(Map<String, dynamic> json) =>
      BookingNotificationModel(
        id: json['id'],
        bookingId: json['bookingId'],
        clientId: json['clientId'],
        type: json['type'] ?? 'QUOTE',
        title: json['title'] ?? '',
        message: json['message'] ?? '',
        price: double.tryParse('${json['price'] ?? 0}') ?? 0,
        isRead: json['readAt'] != null,
      );
}
