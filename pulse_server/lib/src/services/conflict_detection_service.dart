import 'package:serverpod/serverpod.dart';
import '../models/knowledge_node.dart';
import '../models/github_event.dart';

class ConflictDetectionService {Future<List<Map<String, dynamic>>> detectConflicts(
    Session session,
    String repository,
    String filePath,
    String userId,
  ) async {
    final conflicts = <Map<String, dynamic>>[];
    
    final twoWeeksAgo = DateTime.now().subtract(const Duration(days: 14));
    
    final recentDecisions = await session.db.find<KnowledgeNode>(
      where: (t) => t.nodeType.equals('decision') & 
                    t.metadata.like('%$filePath%') &
                    t.createdAt.between(twoWeeksAgo, DateTime.now()),
    );

    for (final decision in recentDecisions) {
      conflicts.add({
        'type': 'architectural_decision',
        'message': 'A decision was made about ${decision.title} that may affect this file',
        'decisionTitle': decision.title,
        'decisionDate': decision.createdAt.toIso8601String(),
        'decisionContent': decision.content,
        'severity': 'medium',
      });
    }

    final recentEvents = await session.db.find<GitHubEvent>(
      where: (t) => t.repository.equals(repository) &
                    t.createdAt.between(twoWeeksAgo, DateTime.now()),
      limit: 500,
    );

    final fileModifiers = <String>{};
    
    for (final event in recentEvents) {
      if (event.eventType == 'PushEvent' && event.payload != null) {
        final commits = event.payload['commits'] as List? ?? [];
        
        for (final commit in commits) {
          final modified = commit['modified'] as List? ?? [];
          
          if (modified.contains(filePath)) {
            fileModifiers.add(event.actor);
          }
        }
      }
    }

    if (fileModifiers.length > 3) {
      conflicts.add({
        'type': 'high_contention',
        'message': 'This file has been modified by ${fileModifiers.length} different developers recently',
        'contributors': fileModifiers.toList(),
        'severity': 'high',
      });
    }

    return conflicts;
  }
}
