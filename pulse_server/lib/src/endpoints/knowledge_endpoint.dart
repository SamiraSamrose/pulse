import 'package:serverpod/serverpod.dart';
import '../services/knowledge_graph_service.dart';
import '../services/rag_service.dart';
import '../models/knowledge_node.dart';
import '../models/knowledge_edge.dart';

class KnowledgeEndpoint extends Endpoint {
  final KnowledgeGraphService _graphService = KnowledgeGraphService();
  final RAGService _ragService = RAGService();

  Future<Map<String, dynamic>> queryKnowledge(Session session, String query) async {
    final context = await _ragService.retrieveContext(session, query);
    final answer = await _ragService.generateAnswer(query, context);
    
    return {
      'query': query,
      'answer': answer,
      'sources': context.map((c) => c.toJson()).toList(),
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  Future<List<KnowledgeNode>> searchNodes(Session session, String searchTerm) async {
    return await session.db.find<KnowledgeNode>(
      where: (t) => t.title.like('%$searchTerm%') | t.content.like('%$searchTerm%'),
      orderBy: (t) => t.createdAt,
      orderDescending: true,
      limit: 50,
    );
  }

  Future<Map<String, dynamic>> getNodeGraph(Session session, int nodeId) async {
    final node = await session.db.findById<KnowledgeNode>(nodeId);
    
    if (node == null) {
      throw Exception('Node not found');
    }

    final outgoingEdges = await session.db.find<KnowledgeEdge>(
      where: (t) => t.sourceId.equals(nodeId),
    );

    final incomingEdges = await session.db.find<KnowledgeEdge>(
      where: (t) => t.targetId.equals(nodeId),
    );

    final relatedNodeIds = [
      ...outgoingEdges.map((e) => e.targetId),
      ...incomingEdges.map((e) => e.sourceId),
    ].toSet().toList();

    final relatedNodes = await Future.wait(
      relatedNodeIds.map((id) => session.db.findById<KnowledgeNode>(id)),
    );

    return {
      'node': node.toJson(),
      'outgoingEdges': outgoingEdges.map((e) => e.toJson()).toList(),
      'incomingEdges': incomingEdges.map((e) => e.toJson()).toList(),
      'relatedNodes': relatedNodes.where((n) => n != null).map((n) => n!.toJson()).toList(),
    };
  }

  Future<List<Map<String, dynamic>>> getEvolutionTimeline(
    Session session,
    String topic,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final nodes = await session.db.find<KnowledgeNode>(
      where: (t) => t.content.like('%$topic%') & 
                    t.createdAt.between(startDate, endDate),
      orderBy: (t) => t.createdAt,
    );

    return nodes.map((node) => {
      'id': node.id,
      'title': node.title,
      'summary': node.content.substring(0, node.content.length > 200 ? 200 : node.content.length),
      'createdAt': node.createdAt.toIso8601String(),
      'nodeType': node.nodeType,
      'metadata': node.metadata,
    }).toList();
  }

  Future<KnowledgeNode> createNode(Session session, Map<String, dynamic> nodeData) async {
    final node = KnowledgeNode(
      title: nodeData['title'],
      content: nodeData['content'],
      nodeType: nodeData['nodeType'],
      sourceUrl: nodeData['sourceUrl'],
      metadata: nodeData['metadata'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await session.db.insertRow(node);
    
    if (nodeData['embedding'] != null) {
      await _graphService.storeEmbedding(session, node.id!, nodeData['embedding']);
    }

    return node;
  }
}
