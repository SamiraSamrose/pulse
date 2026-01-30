import 'package:serverpod/serverpod.dart';

class Notification extends TableRow {
  @override
  int? id;

  late String userId;
  late String title;
  late String message;
  late String notificationType;
  Map<String, dynamic>? metadata;
  late bool isRead;
  DateTime? readAt;
  late DateTime createdAt;
}
