class Notification {
  int? id;
  late String userId;
  late String title;
  late String message;
  late String notificationType;
  Map<String, dynamic>? metadata;
  late bool isRead;
  DateTime? readAt;
  late DateTime createdAt;

  Notification({
    this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.notificationType,
    this.metadata,
    this.isRead = false,
    this.readAt,
    required this.createdAt,
  });

  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: json['id'],
      userId: json['userId'],
      title: json['title'],
      message: json['message'],
      notificationType: json['notificationType'],
      metadata: json['metadata'],
      isRead: json['isRead'] ?? false,
      readAt: json['readAt'] != null ? DateTime.parse(json['readAt']) : null,
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'message': message,
      'notificationType': notificationType,
      'metadata': metadata,
      'isRead': isRead,
      'readAt': readAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
