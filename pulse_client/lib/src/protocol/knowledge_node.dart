class KnowledgeNode {
  int? id;
  late String title;
  late String content;
  late String nodeType;
  String? sourceUrl;
  Map<String, dynamic>? metadata;
  late DateTime createdAt;
  late DateTime updatedAt;

  KnowledgeNode({
    this.id,
    required this.title,
    required this.content,
    required this.nodeType,
    this.sourceUrl,
    this.metadata,
    required this.createdAt,
    required this.updatedAt,
  });

  factory KnowledgeNode.fromJson(Map<String, dynamic> json) {
    return KnowledgeNode(
      id: json['id'],
      title: json['title'],
      content: json['content'],
      nodeType: json['nodeType'],
      sourceUrl: json['sourceUrl'],
      metadata: json['metadata'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'nodeType': nodeType,
      'sourceUrl': sourceUrl,
      'metadata': metadata,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
