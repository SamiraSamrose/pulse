import 'package:serverpod/serverpod.dart';
import '../models/knowledge_node.dart';
import '../models/github_event.dart';
import '../services/embedding_service.dart';
import '../services/knowledge_graph_service.dart';

class SearchEndpoint extends Endpoint {
  final EmbeddingService _embeddingService = EmbeddingService();
  final KnowledgeGraphService _graphService = KnowledgeGraphService();

  Future<Map<String, dynamic>> searchAsYouType(
    Session session,
    String query,
    {int limit = 10}
  ) async {
    if (query.length < 2) {
      return {
        'nodes': [],
        'events': [],
        'suggestions': _getDefaultSuggestions(),
      };
    }

    final nodes = await _searchNodes(session, query, limit);
    final events = await _searchEvents(session, query, limit ~/ 2);
    final suggestions = await _generateSuggestions(session, query);

    return {
      'nodes': nodes.map((n) => n.toJson()).toList(),
      'events': events.map((e) => e.toJson()).toList(),
      'suggestions': suggestions,
    };
  }

  Future<List<KnowledgeNode>> _searchNodes(
    Session session,
    String query,
    int limit,
  ) async {
    final result = await session.db.query(
      'SELECT id, title, content, node_type, source_url, metadata, created_at, updated_at, '
      'similarity(title, @query) + similarity(content, @query) as rank '
      'FROM knowledge_nodes '
      'WHERE title ILIKE @pattern OR content ILIKE @pattern '
      'ORDER BY rank DESC, created_at DESC '
      'LIMIT @limit',
      {
        'query': query,
        'pattern': '%$query%',
        'limit': limit,
      },
    );

    return result.map((row) => KnowledgeNode(
      id: row[0],
      title: row[1],
      content: row[2],
      nodeType: row[3],
      sourceUrl: row[4],
      metadata: row[5] != null ? Map<String, dynamic>.from(row[5]) : null,
      createdAt: DateTime.parse(row[6].toString()),
      updatedAt: DateTime.parse(row[7].toString()),
    )).toList();
  }

  Future<List<GitHubEvent>> _searchEvents(
    Session session,
    String query,
    int limit,
  ) async {
    return await session.db.find<GitHubEvent>(
      where: (t) => t.repository.like('%$query%') | t.actor.like('%$query%'),
      orderBy: (t) => t.createdAt,
      orderDescending: true,
      limit: limit,
    );
  }

  Future<List<Map<String, dynamic>>> _generateSuggestions(
    Session session,
    String query,
  ) async {
    final suggestions = <Map<String, dynamic>>[];

    if (query.toLowerCase().startsWith('show') || 
        query.toLowerCase().startsWith('list') ||
        query.toLowerCase().startsWith('find')) {
      suggestions.add({
        'icon': 'search',
        'title': 'Search knowledge: "$query"',
        'action': 'knowledge_search',
        'query': query,
      });
    }

    if (query.toLowerCase().contains('conflict') || 
        query.toLowerCase().contains('decision')) {
      suggestions.add({
        'icon': 'notification',
        'title': 'Check for conflicts related to "$query"',
        'action': 'check_conflicts',
        'query': query,
      });
    }

    if (query.contains('/') && query.split('/').length == 2) {
      suggestions.add({'icon': 'analytics',
        'title': 'Analyze repository: $query',
        'action': 'analyze_repository',
        'repository': query,
      });
    }

    final recentNodes = await session.db.find<KnowledgeNode>(
      where: (t) => t.title.like('%$query%'),
      orderBy: (t) => t.createdAt,
      orderDescending: true,
      limit: 3,
    );

    for (final node in recentNodes) {
      suggestions.add({
        'icon': 'article',
        'title': node.title,
        'subtitle': node.nodeType,
        'action': 'open_node',
        'nodeId': node.id,
      });
    }

    return suggestions;
  }

  List<Map<String, dynamic>> _getDefaultSuggestions() {
    return [
      {
        'icon': 'search',
        'title': 'Search knowledge base',
        'action': 'knowledge_search',
      },
      {
        'icon': 'analytics',
        'title': 'Generate architectural debt report',
        'action': 'debt_report',
      },
      {
        'icon': 'timeline',
        'title': 'View evolution timeline',
        'action': 'timeline',
      },
      {
        'icon': 'people',
        'title': 'Team collaboration analysis',
        'action': 'team_analysis',
      },
      {
        'icon': 'notification',
        'title': 'Check for code conflicts',
        'action': 'check_conflicts',
      },
    ];
  }

  Future<List<Map<String, dynamic>>> getRecentSearches(
    Session session,
    String userId,
  ) async {
    final result = await session.db.query(
      'SELECT DISTINCT query_text, created_at '
      'FROM search_cache '
      'WHERE created_at > NOW() - INTERVAL \'7 days\' '
      'ORDER BY created_at DESC '
      'LIMIT 10',
      {},
    );

    return result.map((row) => {
      'query': row[0],
      'timestamp': row[1].toString(),
    }).toList();
  }
}
