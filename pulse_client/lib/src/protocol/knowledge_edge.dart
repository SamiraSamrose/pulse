class KnowledgeEdge {
  int? id;
  late int sourceId;
  late int targetId;
  late String relationshipType;
  double? weight;
  Map<String, dynamic>? metadata;
  late DateTime createdAt;

  KnowledgeEdge({
    this.id,
    required this.sourceId,
    required this.targetId,
    required this.relationshipType,
    this.weight,
    this.metadata,
    required this.createdAt,
  });

  factory KnowledgeEdge.fromJson(Map<String, dynamic> json) {
    return KnowledgeEdge(
      id: json['id'],
      sourceId: json['sourceId'],
      targetId: json['targetId'],
      relationshipType: json['relationshipType'],
      weight: json['weight']?.toDouble(),
      metadata: json['metadata'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sourceId': sourceId,
      'targetId': targetId,
      'relationshipType': relationshipType,
      'weight': weight,
      'metadata': metadata,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
