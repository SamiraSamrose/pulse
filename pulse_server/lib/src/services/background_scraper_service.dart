import 'package:serverpod/serverpod.dart';
import 'github_service.dart';
import 'embedding_service.dart';
import 'knowledge_graph_service.dart';
import '../models/github_event.dart';
import '../models/knowledge_node.dart';

class BackgroundScraperService {
  final GitHubService _gitHubService = GitHubService();
  final EmbeddingService _embeddingService = EmbeddingService();
  final KnowledgeGraphService _graphService = KnowledgeGraphService();

  Future<void> scheduleHourlyScraping(Session session) async {
    await session.serverpod.futureCallAtTime(
      'scrapeGitHubArchive',
      null,
      DateTime.now().add(const Duration(hours: 1)),
    );
  }

  Future<void> scrapeGitHubArchive(Session session) async {
    try {
      print('Starting GitHub Archive scraping...');
      
      final events = await _gitHubService.fetchArchiveEvents(hours: 1);
      
      var insertedCount = 0;
      for (final event in events) {
        final existing = await session.db.findFirstRow<GitHubEvent>(
          where: (t) => t.eventId.equals(event.eventId),
        );
        
        if (existing == null) {
          await session.db.insertRow(event);
          insertedCount++;
        }
      }
      
      print('Scraped $insertedCount new events from GitHub Archive');
      
      await scheduleHourlyScraping(session);
    } catch (e) {
      print('Error scraping GitHub Archive: $e');
      await scheduleHourlyScraping(session);
    }
  }

  Future<void> processEventsIntoKnowledgeGraph(Session session) async {
    final recentEvents = await session.db.find<GitHubEvent>(
      where: (t) => t.createdAt.between(
        DateTime.now().subtract(const Duration(hours: 24)),
        DateTime.now(),
      ),
      limit: 1000,
    );

    for (final event in recentEvents) {
      if (event.eventType == 'IssuesEvent' || event.eventType == 'PullRequestEvent') {
        await _createKnowledgeNodeFromEvent(session, event);
      }
    }

    await generateEmbeddingsForNodes(session);
  }

  Future<void> _createKnowledgeNodeFromEvent(
    Session session,
    GitHubEvent event,
  ) async {
    String title = '';
    String content = '';
    String nodeType = '';

    if (event.eventType == 'IssuesEvent') {
      title = event.payload?['issue']?['title'] ?? 'Untitled Issue';
      content = event.payload?['issue']?['body'] ?? '';
      nodeType = 'issue';
    } else if (event.eventType == 'PullRequestEvent') {
      title = event.payload?['pull_request']?['title'] ?? 'Untitled PR';
      content = event.payload?['pull_request']?['body'] ?? '';
      nodeType = 'pull_request';
    }

    if (title.isEmpty || content.isEmpty || content.length < 20) return;

    final existing = await session.db.findFirstRow<KnowledgeNode>(
      where: (t) => t.title.equals(title) & t.nodeType.equals(nodeType),
    );

    if (existing == null) {
      final node = KnowledgeNode(
        title: title,
        content: content,
        nodeType: nodeType,
        sourceUrl: event.payload?['html_url'],
        metadata: event.payload,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await session.db.insertRow(node);

      if (node.id != null) {
        final embedding = await _embeddingService.generateEmbedding('$title $content');
        await _graphService.storeEmbedding(session, node.id!, embedding);
        await _graphService.buildEdgesFromSemanticSimilarity(session, node.id!, threshold: 0.7);
      }
    }
  }

  Future<void> generateEmbeddingsForNodes(Session session) async {
    final nodesWithoutEmbeddings = await session.db.query(
      'SELECT kn.id, kn.title, kn.content '
      'FROM knowledge_nodes kn '
      'LEFT JOIN node_embeddings ne ON kn.id = ne.node_id '
      'WHERE ne.id IS NULL '
      'LIMIT 50',
      {},
    );

    for (final row in nodesWithoutEmbeddings) {
      final nodeId = row[0] as int;
      final title = row[1] as String;
      final content = row[2] as String;

      try {
        final embedding = await _embeddingService.generateEmbedding('$title $content');
        await _graphService.storeEmbedding(session, nodeId, embedding);
        await _graphService.buildEdgesFromSemanticSimilarity(session, nodeId, threshold: 0.7);
      } catch (e) {
        print('Error generating embedding for node $nodeId: $e');
      }
    }
  }
}
