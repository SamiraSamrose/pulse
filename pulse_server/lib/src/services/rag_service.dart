import 'package:serverpod/serverpod.dart';
import '../models/knowledge_node.dart';
import 'embedding_service.dart';
import 'knowledge_graph_service.dart';
import 'dart:convert';

class RAGService {
  final EmbeddingService _embeddingService = EmbeddingService();
  final KnowledgeGraphService _graphService = KnowledgeGraphService();

  Future<List<KnowledgeNode>> retrieveContext(
    Session session,
    String query,
    {int topK = 5}
  ) async {
    final queryEmbedding = await _embeddingService.generateEmbedding(query);
    
    final cacheHash = _generateQueryHash(query);
    final cachedResult = await _checkCache(session, cacheHash);
    
    if (cachedResult != null) {
      return cachedResult;
    }

    final similarNodes = await _graphService.findSimilarNodes(
      session,
      queryEmbedding,
      limit: topK * 2,
      threshold: 0.3,
    );

    final nodes = <KnowledgeNode>[];
    final seenIds = <int>{};
    
    for (final result in similarNodes) {
      if (seenIds.contains(result['nodeId'])) continue;
      
      final node = await session.db.findById<KnowledgeNode>(result['nodeId']);
      if (node != null) {
        nodes.add(node);
        seenIds.add(node.id!);
        
        if (nodes.length >= topK) break;
      }
    }

    final keywordNodes = await _keywordSearch(session, query, topK);
    for (final node in keywordNodes) {
      if (!seenIds.contains(node.id)) {
        nodes.add(node);
        seenIds.add(node.id!);
      }
    }

    await _updateCache(session, cacheHash, query, nodes.map((n) => n.id!).toList());

    return nodes.take(topK).toList();
  }

  Future<List<KnowledgeNode>> _keywordSearch(
    Session session,
    String query,
    int limit,
  ) async {
    final keywords = query.toLowerCase().split(RegExp(r'\s+'))
        .where((w) => w.length > 3)
        .toList();
    
    if (keywords.isEmpty) return [];

    final conditions = keywords.map((k) => 
      "(title ILIKE '%$k%' OR content ILIKE '%$k%')"
    ).join(' OR ');

    final result = await session.db.query(
      'SELECT id, title, content, node_type, source_url, metadata, created_at, updated_at '
      'FROM knowledge_nodes '
      'WHERE $conditions '
      'ORDER BY created_at DESC '
      'LIMIT @limit',
      {'limit': limit},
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

  String _generateQueryHash(String query) {
    return query.toLowerCase().replaceAll(RegExp(r'\s+'), '_').hashCode.abs().toString();
  }

  Future<List<KnowledgeNode>?> _checkCache(
    Session session,
    String queryHash,
  ) async {
    final result = await session.db.query(
      'SELECT result_node_ids FROM search_cache '
      'WHERE query_hash = @hash AND created_at > NOW() - INTERVAL \'1 hour\'',
      {'hash': queryHash},
    );

    if (result.isEmpty) return null;

    final nodeIds = List<int>.from(result.first[0] as List);
    final nodes = await Future.wait(
      nodeIds.map((id) => session.db.findById<KnowledgeNode>(id))
    );

    return nodes.whereType<KnowledgeNode>().toList();
  }

  Future<void> _updateCache(
    Session session,
    String queryHash,
    String queryText,
    List<int> nodeIds,
  ) async {
    await session.db.query(
      'INSERT INTO search_cache (query_hash, query_text, result_node_ids) '
      'VALUES (@hash, @text, @ids) '
      'ON CONFLICT (query_hash) DO UPDATE SET result_node_ids = @ids, created_at = NOW()',
      {
        'hash': queryHash,
        'text': queryText,
        'ids': nodeIds,
      },
    );
  }

  Future<String> generateAnswer(
    String query,
    List<KnowledgeNode> context,
  ) async {
    if (context.isEmpty) {
      return 'No relevant information found in the knowledge base. The query may be too specific or the knowledge base needs more data.';
    }

    final rankedContext = _rankContextByRelevance(query, context);
    
    final answer = _constructDetailedAnswer(query, rankedContext);
    
    return answer;
  }

  List<KnowledgeNode> _rankContextByRelevance(
    String query,
    List<KnowledgeNode> nodes,
  ) {
    final queryTerms = query.toLowerCase().split(RegExp(r'\s+'))
        .where((w) => w.length > 3)
        .toSet();

    final scored = nodes.map((node) {
      var score = 0.0;
      final titleLower = node.title.toLowerCase();
      final contentLower = node.content.toLowerCase();

      for (final term in queryTerms) {
        if (titleLower.contains(term)) score += 3.0;
        if (contentLower.contains(term)) score += 1.0;
      }

      if (node.nodeType == 'decision' || node.nodeType == 'email_decision') {
        score *= 1.5;
      }

      final age = DateTime.now().difference(node.createdAt).inDays;
      final recencyBoost = 1.0 / (1.0 + age / 30.0);
      score *= recencyBoost;

      return {'node': node, 'score': score};
    }).toList();

    scored.sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));

    return scored.map((s) => s['node'] as KnowledgeNode).toList();
  }

  String _constructDetailedAnswer(
    String query,
    List<KnowledgeNode> rankedNodes,
  ) {
    final queryLower = query.toLowerCase();
    final buffer = StringBuffer();

    if (queryLower.contains('how') || queryLower.contains('what') || queryLower.contains('why')) {
      buffer.writeln('Based on the knowledge base:\n');
      
      final primary = rankedNodes.first;
      final sentences = primary.content.split(RegExp(r'[.!?]+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      for (final sentence in sentences.take(3)) {
        if (sentence.length > 20) {
          buffer.writeln('$sentence.');
        }
      }
      
      buffer.writeln();
    } else if (queryLower.contains('show') || queryLower.contains('list')) {
      buffer.writeln('Found ${rankedNodes.length} relevant items:\n');
      
      for (final node in rankedNodes.take(5)) {
        buffer.writeln('- ${node.title}');
        final preview = node.content.substring(
          0,
          node.content.length > 100 ? 100 : node.content.length
        );
        buffer.writeln('  $preview...\n');
      }
    } else {
      buffer.writeln('Relevant information found:\n');
      
      for (final node in rankedNodes.take(3)) {
        buffer.writeln('From "${node.title}":');
        final excerpt = _extractRelevantExcerpt(query, node.content);
        buffer.writeln('$excerpt\n');
      }
    }

    buffer.writeln('\nSources:');
    for (var i = 0; i < rankedNodes.take(3).length; i++) {
      final node = rankedNodes[i];
      buffer.writeln('${i + 1}. ${node.title} (${node.nodeType})');
    }

    return buffer.toString();
  }

  String _extractRelevantExcerpt(String query, String content) {
    final queryTerms = query.toLowerCase().split(RegExp(r'\s+'))
        .where((w) => w.length > 3)
        .toList();
    
    final sentences = content.split(RegExp(r'[.!?]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    var bestSentence = '';
    var bestScore = 0;

    for (final sentence in sentences) {
      final sentenceLower = sentence.toLowerCase();
      var score = 0;
      
      for (final term in queryTerms) {
        if (sentenceLower.contains(term)) score++;
      }

      if (score > bestScore) {
        bestScore = score;
        bestSentence = sentence;
      }
    }

    if (bestSentence.isEmpty && sentences.isNotEmpty) {
      bestSentence = sentences.first;
    }

    return bestSentence.length > 200 
        ? '${bestSentence.substring(0, 200)}...'
        : bestSentence;
  }

  Future<Map<String, dynamic>> explainReasoning(
    Session session,
    String query,
    List<KnowledgeNode> context,
    String answer,
  ) async {
    return {
      'query': query,
      'contextNodesUsed': context.length,
      'reasoning': 'Retrieved ${context.length} nodes using semantic similarity and keyword matching',
      'nodeTypes': context.map((n) => n.nodeType).toSet().toList(),
      'sourceTitles': context.map((n) => n.title).toList(),
      'answer': answer,
    };
  }
}
