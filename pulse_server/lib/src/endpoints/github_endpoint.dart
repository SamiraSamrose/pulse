import 'package:serverpod/serverpod.dart';
import '../services/github_service.dart';
import '../models/github_event.dart';

class GitHubEndpoint extends Endpoint {
  final GitHubService _gitHubService = GitHubService();

  Future<List<GitHubEvent>> fetchRecentEvents(Session session, {int hours = 1}) async {
    return await _gitHubService.fetchArchiveEvents(hours: hours);
  }

  Future<Map<String, dynamic>> getProjectPulse(Session session, String repository) async {
    final events = await session.db.find<GitHubEvent>(
      where: (t) => t.repository.equals(repository),
      orderBy: (t) => t.createdAt,
      orderDescending: true,
      limit: 100,
    );

    final commits = events.where((e) => e.eventType == 'PushEvent').length;
    final prs = events.where((e) => e.eventType == 'PullRequestEvent').length;
    final issues = events.where((e) => e.eventType == 'IssuesEvent').length;

    final contributors = events.map((e) => e.actor).toSet().toList();

    return {
      'repository': repository,
      'totalEvents': events.length,
      'commits': commits,
      'pullRequests': prs,
      'issues': issues,
      'activeContributors': contributors.length,
      'contributors': contributors,
      'recentEvents': events.take(10).map((e) => e.toJson()).toList(),
    };
  }

  Future<List<Map<String, dynamic>>> getHotspots(Session session, String repository) async {
    final events = await session.db.find<GitHubEvent>(
      where: (t) => t.repository.equals(repository),
      orderBy: (t) => t.createdAt,
      orderDescending: true,
      limit: 500,
    );

    final fileChanges = <String, int>{};
    
    for (final event in events) {
      if (event.eventType == 'PushEvent' && event.payload != null) {
        final files = event.payload['commits']?.expand((c) => c['modified'] ?? []).toList() ?? [];
        for (final file in files) {
          fileChanges[file.toString()] = (fileChanges[file.toString()] ?? 0) + 1;
        }
      }
    }

    final sortedFiles = fileChanges.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedFiles.take(20).map((entry) => {
      'file': entry.key,
      'changeCount': entry.value,
    }).toList();
  }
}
