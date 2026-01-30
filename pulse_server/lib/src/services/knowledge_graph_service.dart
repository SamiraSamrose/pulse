import 'package:serverpod/serverpod.dart';
import '../models/knowledge_node.dart';
import '../models/knowledge_edge.dart';
import 'embedding_service.dart';
import 'dart:math' as math;

class KnowledgeGraphService {
  final EmbeddingService _embeddingService = EmbeddingService();

  Future<void> storeEmbedding(
    Session session,
    int nodeId,
    List<double> embedding,
  ) async {
    final embeddingJson = embedding.join(',');
    
    await session.db.query(
      'INSERT INTO node_embeddings (node_id, embedding) VALUES (@nodeId, @embedding::vector) '
      'ON CONFLICT (node_id) DO UPDATE SET embedding = @embedding::vector',
      {'nodeId': nodeId, 'embedding': '[$embeddingJson]'},
    );
  }

  Future<List<Map<String, dynamic>>> findSimilarNodes(
    Session session,
    List<double> queryEmbedding,
    {int limit = 10, double threshold = 0.5}
  ) async {
    final embeddingJson = queryEmbedding.join(',');
    
    final result = await session.db.query(
      'SELECT ne.node_id, kn.title, kn.node_type, '
      '(1 - (ne.embedding <=> @query::vector)) as similarity '
      'FROM node_embeddings ne '
      'JOIN knowledge_nodes kn ON kn.id = ne.node_id '
      'WHERE (1 - (ne.embedding <=> @query::vector)) > @threshold '
      'ORDER BY similarity DESC '
      'LIMIT @limit',
      {
        'query': '[$embeddingJson]',
        'threshold': threshold,
        'limit': limit
      },
    );

    return result.map((row) => {
      'nodeId': row[0],
      'title': row[1],
      'nodeType': row[2],
      'similarity': row[3],
    }).toList();
  }

  Future<void> buildEdgesFromSemanticSimilarity(
    Session session,
    int nodeId,
    {double threshold = 0.7}
  ) async {
    final node = await session.db.findById<KnowledgeNode>(nodeId);
    if (node == null) return;

    final embeddingResult = await session.db.query(
      'SELECT embedding FROM node_embeddings WHERE node_id = @nodeId',
      {'nodeId': nodeId},
    );

    if (embeddingResult.isEmpty) return;

    final embedding = _parseVectorFromDb(embeddingResult.first[0]);
    final similarNodes = await findSimilarNodes(
      session,
      embedding,
      limit: 20,
      threshold: threshold,
    );

    for (final similar in similarNodes) {
      if (similar['nodeId'] == nodeId) continue;

      final existingEdge = await session.db.findFirstRow<KnowledgeEdge>(
        where: (t) => t.sourceId.equals(nodeId) & t.targetId.equals(similar['nodeId']),
      );

      if (existingEdge == null) {
        final edge = KnowledgeEdge(
          sourceId: nodeId,
          targetId: similar['nodeId'],
          relationshipType: 'semantic_similarity',
          weight: similar['similarity'],
          metadata: {
            'auto_generated': true,
            'similarity_score': similar['similarity'],
          },
          createdAt: DateTime.now(),
        );
        await session.db.insertRow(edge);
      }
    }
  }

  List<double> _parseVectorFromDb(dynamic vectorStr) {
    final cleaned = vectorStr.toString()
        .replaceAll('[', '')
        .replaceAll(']', '')
        .trim();
    return cleaned.split(',').map((s) => double.parse(s.trim())).toList();
  }

  Future<Map<String, dynamic>> analyzeGraphCentrality(
    Session session,
  ) async {
    final edges = await session.db.find<KnowledgeEdge>(limit: 10000);
    final nodes = await session.db.find<KnowledgeNode>(limit: 5000);

    final inDegree = <int, int>{};
    final outDegree = <int, int>{};
    
    for (final edge in edges) {
      outDegree[edge.sourceId] = (outDegree[edge.sourceId] ?? 0) + 1;
      inDegree[edge.targetId] = (inDegree[edge.targetId] ?? 0) + 1;
    }

    final centralNodes = <Map<String, dynamic>>[];
    for (final node in nodes) {
      final totalDegree = (inDegree[node.id] ?? 0) + (outDegree[node.id] ?? 0);
      if (totalDegree > 0) {
        centralNodes.add({
          'nodeId': node.id,
          'title': node.title,
          'nodeType': node.nodeType,
          'inDegree': inDegree[node.id] ?? 0,
          'outDegree': outDegree[node.id] ?? 0,
          'totalDegree': totalDegree,
        });
      }
    }

    centralNodes.sort((a, b) => (b['totalDegree'] as int).compareTo(a['totalDegree'] as int));

    return {
      'totalNodes': nodes.length,
      'totalEdges': edges.length,
      'topCentralNodes': centralNodes.take(20).toList(),
      'averageDegree': edges.length > 0 ? (edges.length * 2.0) / nodes.length : 0.0,
    };
  }

  Future<List<Map<String, dynamic>>> findShortestPath(
    Session session,
    int startNodeId,
    int endNodeId,
  ) async {
    final visited = <int>{};
    final queue = <Map<String, dynamic>>[];
    final parent = <int, int>{};

    queue.add({'nodeId': startNodeId, 'depth': 0});
    visited.add(startNodeId);

    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      final currentId = current['nodeId'] as int;
      final currentDepth = current['depth'] as int;

      if (currentId == endNodeId) {
        return _reconstructPath(session, parent, startNodeId, endNodeId);
      }

      if (currentDepth > 5) continue;

      final edges = await session.db.find<KnowledgeEdge>(
        where: (t) => t.sourceId.equals(currentId),
        limit: 50,
      );

      for (final edge in edges) {
        if (!visited.contains(edge.targetId)) {
          visited.add(edge.targetId);
          parent[edge.targetId] = currentId;
          queue.add({'nodeId': edge.targetId, 'depth': currentDepth + 1});
        }
      }
    }

    return [];
  }

  Future<List<Map<String, dynamic>>> _reconstructPath(
    Session session,
    Map<int, int> parent,
    int startNodeId,
    int endNodeId,
  ) async {
    final path = <int>[];
    var current = endNodeId;

    while (current != startNodeId) {
      path.insert(0, current);
      current = parent[current]!;
    }
    path.insert(0, startNodeId);

    final pathNodes = <Map<String, dynamic>>[];
    for (final nodeId in path) {
      final node = await session.db.findById<KnowledgeNode>(nodeId);
      if (node != null) {
        pathNodes.add({
          'nodeId': node.id,
          'title': node.title,
          'nodeType': node.nodeType,
        });
      }
    }

    return pathNodes;
  }
}
