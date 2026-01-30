import 'package:serverpod/serverpod.dart';
import '../services/analytics_service.dart';
import '../models/github_event.dart';

class AnalyticsEndpoint extends Endpoint {
  final AnalyticsService _analyticsService = AnalyticsService();

  Future<Map<String, dynamic>> getArchitecturalDebtReport(
    Session session,
    String repository,
  ) async {
    final events = await session.db.find<GitHubEvent>(
      where: (t) => t.repository.equals(repository),
      orderBy: (t) => t.createdAt,
      orderDescending: true,
      limit: 1000,
    );

    final codeChurn = _analyticsService.calculateCodeChurn(events);
    final complexityHotspots = _analyticsService.identifyComplexityHotspots(events);
    final technicalDebt = _analyticsService.assessTechnicalDebt(events);

    return {
      'repository': repository,
      'generatedAt': DateTime.now().toIso8601String(),
      'codeChurn': codeChurn,
      'complexityHotspots': complexityHotspots,
      'technicalDebtScore': technicalDebt['score'],
      'debtAreas': technicalDebt['areas'],
      'recommendations': technicalDebt['recommendations'],
    };
  }

  Future<Map<String, dynamic>> getTeamCollaboration(
    Session session,
    String repository,
  ) async {
    final events = await session.db.find<GitHubEvent>(
      where: (t) => t.repository.equals(repository),
      orderBy: (t) => t.createdAt,
      orderDescending: true,
      limit: 2000,
    );

    final collaborationMatrix = _analyticsService.buildCollaborationMatrix(events);
    final workOverlap = _analyticsService.calculateWorkOverlap(events);

    return {
      'repository': repository,
      'collaborationMatrix': collaborationMatrix,
      'workOverlap': workOverlap,
      'teamMembers': collaborationMatrix.keys.toList(),
    };
  }

  Future<Map<String, dynamic>> getDailySummary(
    Session session,
    String repository,
    DateTime date,
  ) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final events = await session.db.find<GitHubEvent>(
      where: (t) => t.repository.equals(repository) & 
                    t.createdAt.between(startOfDay, endOfDay),
      orderBy: (t) => t.createdAt,
    );

    final summary = _analyticsService.generateDailySummary(events);

    return {
      'date': date.toIso8601String(),
      'repository': repository,
      'totalActivity': events.length,
      'keyHighlights': summary['highlights'],
      'activeContributors': summary['contributors'],
      'majorChanges': summary['majorChanges'],
    };
  }
}
