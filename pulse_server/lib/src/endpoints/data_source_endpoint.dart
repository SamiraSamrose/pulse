import 'package:serverpod/serverpod.dart';
import '../services/stackoverflow_service.dart';
import '../services/enron_email_service.dart';
import '../services/isolate_processor_service.dart';

class DataSourceEndpoint extends Endpoint {
  final StackOverflowService _stackOverflowService = StackOverflowService();
  final EnronEmailService _enronService = EnronEmailService();
  final IsolateProcessorService _isolateService = IsolateProcessorService();

  Future<void> ingestStackOverflowData(Session session, String tag) async {
    await _stackOverflowService.ingestQuestionsIntoKnowledgeGraph(session, tag);
  }

  Future<Map<String, dynamic>> getStackOverflowPatterns(Session session) async {
    return await _stackOverflowService.analyzeQuestionPatterns(session);
  }

  Future<void> ingestEnronEmails(Session session) async {
    await _enronService.downloadAndProcessEnronDataset(session);
  }

  Future<Map<String, dynamic>> getEmailPatterns(Session session) async {
    return await _enronService.analyzeEmailPatterns(session);
  }

  Future<List<Map<String, dynamic>>> searchEmailDecisions(
    Session session,
    String keyword,
  ) async {
    final nodes = await _enronService.searchEmailDecisions(session, keyword);
    return nodes.map((n) => n.toJson()).toList();
  }

  Future<Map<String, dynamic>> processLargeDataset(
    Session session,
    List<String> jsonLines,
  ) async {
    return await _isolateService.processGitHubArchiveWithIsolates(jsonLines);
  }
}
