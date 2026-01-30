import 'package:serverpod/serverpod.dart';

class KnowledgeEdge extends TableRow {
  @override
  int? id;

  late int sourceId;
  late int targetId;
  late String relationshipType;
  double? weight;
  Map<String, dynamic>? metadata;
  late DateTime createdAt;
}
