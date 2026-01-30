import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:serverpod/serverpod.dart';
import '../models/knowledge_node.dart';

class StackOverflowService {
  static const String apiBase = 'https://api.stackexchange.com/2.3';
  
  Future<List<Map<String, dynamic>>> fetchTechnicalQuestions(
    String tag,
    {int pageSize = 50}
  ) async {
    final url = Uri.parse(
      '$apiBase/questions?order=desc&sort=activity&tagged=$tag&site=stackoverflow&pagesize=$pageSize'
    );
    
    try {
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['items'] ?? []);
      }
    } catch (e) {
      print('Error fetching Stack Overflow questions: $e');
    }
    
    return [];
  }
  
  Future<void> ingestQuestionsIntoKnowledgeGraph(
    Session session,
    String tag,
  ) async {
    final questions = await fetchTechnicalQuestions(tag);
    
    for (final question in questions) {
      final title = question['title'] ?? '';
      final body = question['body'] ?? '';
      final questionId = question['question_id']?.toString() ?? '';
      
      if (title.isEmpty) continue;
      
      final existing = await session.db.findFirstRow<KnowledgeNode>(
        where: (t) => t.sourceUrl.equals('https://stackoverflow.com/questions/$questionId'),
      );
      
      if (existing == null) {
        final node = KnowledgeNode(
          title: title,
          content: body,
          nodeType: 'stackoverflow_question',
          sourceUrl: 'https://stackoverflow.com/questions/$questionId',
          metadata: {
            'tags': question['tags'],
            'score': question['score'],
            'answer_count': question['answer_count'],
            'view_count': question['view_count'],
          },
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        
        await session.db.insertRow(node);
      }
    }
  }
  
  Future<Map<String, dynamic>> analyzeQuestionPatterns(
    Session session,
  ) async {
    final nodes = await session.db.find<KnowledgeNode>(
      where: (t) => t.nodeType.equals('stackoverflow_question'),
      limit: 1000,
    );
    
    final tagFrequency = <String, int>{};
    var totalScore = 0;
    
    for (final node in nodes) {
      final tags = node.metadata?['tags'] as List? ?? [];
      for (final tag in tags) {
        tagFrequency[tag.toString()] = (tagFrequency[tag.toString()] ?? 0) + 1;
      }
      
      totalScore += (node.metadata?['score'] as int? ?? 0);
    }
    
    final sortedTags = tagFrequency.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return {
      'totalQuestions': nodes.length,
      'averageScore': nodes.isEmpty ? 0 : totalScore / nodes.length,
      'topTags': sortedTags.take(10).map((e) => {
        'tag': e.key,
        'count': e.value,
      }).toList(),
    };
  }
}
