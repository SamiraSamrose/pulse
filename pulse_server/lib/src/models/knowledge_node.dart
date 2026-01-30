import 'package:serverpod/serverpod.dart';

class KnowledgeNode extends TableRow {
  @override
  int? id;

  late String title;
  late String content;
  late String nodeType;
  String? sourceUrl;
  Map<String, dynamic>? metadata;
  late DateTime createdAt;
  late DateTime updatedAt;
}
