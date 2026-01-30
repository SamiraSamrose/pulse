import 'package:serverpod/serverpod.dart';

class GitHubEvent extends TableRow {
  @override
  int? id;

  late String eventId;
  late String eventType;
  late String actor;
  late String repository;
  Map<String, dynamic>? payload;
  late DateTime createdAt;
}
