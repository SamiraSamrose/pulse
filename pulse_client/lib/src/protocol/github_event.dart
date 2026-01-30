class GitHubEvent {
  int? id;
  late String eventId;
  late String eventType;
  late String actor;
  late String repository;
  Map<String, dynamic>? payload;
  late DateTime createdAt;

  GitHubEvent({
    this.id,
    required this.eventId,
    required this.eventType,
    required this.actor,
    required this.repository,
    this.payload,
    required this.createdAt,
  });

  factory GitHubEvent.fromJson(Map<String, dynamic> json) {
    return GitHubEvent(
      id: json['id'],
      eventId: json['eventId'],
      eventType: json['eventType'],
      actor: json['actor'],
      repository: json['repository'],
      payload: json['payload'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'eventId': eventId,
      'eventType': eventType,
      'actor': actor,
      'repository': repository,
      'payload': payload,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
