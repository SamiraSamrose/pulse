import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:serverpod/serverpod.dart';
import '../models/knowledge_node.dart';
import '../models/knowledge_edge.dart';

class SlackService {
  final String _botToken;
  
  SlackService({required String botToken}) : _botToken = botToken;

  Future<List<Map<String, dynamic>>> fetchChannelHistory({
    required String channelId,
    int limit = 100,
    DateTime? oldest,
  }) async {
    final url = Uri.parse('https://slack.com/api/conversations.history');
    
    final params = {
      'channel': channelId,
      'limit': limit.toString(),
      if (oldest != null) 'oldest': (oldest.millisecondsSinceEpoch / 1000).toString(),
    };

    final response = await http.get(
      url.replace(queryParameters: params),
      headers: {
        'Authorization': 'Bearer $_botToken',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['ok'] == true) {
        return List<Map<String, dynamic>>.from(data['messages'] ?? []);
      }
    }

    return [];
  }

  Future<void> ingestChannelAsKnowledge(
    Session session,
    String channelId,
    String channelName,
  ) async {
    final messages = await fetchChannelHistory(
      channelId: channelId,
      limit: 200,
      oldest: DateTime.now().subtract(const Duration(days: 30)),
    );

    final threads = <String, List<Map<String, dynamic>>>{};
    
    for (final msg in messages) {
      final threadTs = msg['thread_ts'] ?? msg['ts'];
      threads[threadTs] ??= [];
      threads[threadTs]!.add(msg);
    }

    for (final thread in threads.values) {
      if (thread.isEmpty) continue;
      
      final firstMessage = thread.first;
      final text = firstMessage['text'] ?? '';
      
      if (text.length < 20) continue;
      
      final isDecision = _detectDecisionMessage(text);
      
      if (isDecision) {
        await _createSlackKnowledgeNode(session, thread, channelName);
      }
    }
  }

  bool _detectDecisionMessage(String text) {
    final decisionKeywords = [
      'decided',
      'decision',
      'agreed',
      'consensus',
      'going with',
      'we will',
      'plan is',
      'approach',
      'strategy',
      'agreed on',
    ];

    final textLower = text.toLowerCase();
    return decisionKeywords.any((keyword) => textLower.contains(keyword));
  }

  Future<void> _createSlackKnowledgeNode(
    Session session,
    List<Map<String, dynamic>> thread,
    String channelName,
  ) async {
    final firstMsg = thread.first;
    final title = _extractTitle(firstMsg['text']);
    final content = thread.map((m) => m['text']).join('\n\n');

    final existing = await session.db.findFirstRow<KnowledgeNode>(
      where: (t) => t.sourceUrl.equals('slack://${firstMsg['ts']}'),
    );

    if (existing != null) return;

    final node = KnowledgeNode(
      title: title,
      content: content,
      nodeType: 'slack_decision',
      sourceUrl: 'slack://${firstMsg['ts']}',
      metadata: {
        'channel': channelName,
        'thread_ts': firstMsg['thread_ts'] ?? firstMsg['ts'],
        'user': firstMsg['user'],
        'reply_count': thread.length,
      },
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (double.parse(firstMsg['ts']) * 1000).toInt()
      ),
      updatedAt: DateTime.now(),
    );

    await session.db.insertRow(node);
  }

  String _extractTitle(String text) {
    final firstLine = text.split('\n').first;
    if (firstLine.length > 100) {
      return '${firstLine.substring(0, 97)}...';
    }
    return firstLine;
  }

  Future<void> postMessage({
    required String channelId,
    required String text,
    List<Map<String, dynamic>>? blocks,
  }) async {
    await http.post(
      Uri.parse('https://slack.com/api/chat.postMessage'),
      headers: {
        'Authorization': 'Bearer $_botToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'channel': channelId,
        'text': text,
        if (blocks != null) 'blocks': blocks,
      }),
    );
  }

  Future<void> notifyConflict({
    required String channelId,
    required String filePath,
    required String conflictDescription,
    required List<String> contributors,
  }) async {
    final text = 'Potential code conflict detected in $filePath';
    final blocks = [
      {
        'type': 'section',
        'text': {
          'type': 'mrkdwn',
          'text': '*Conflict Alert*\n\nFile: `$filePath`',
        },
      },
      {
        'type': 'section',
        'text': {
          'type': 'mrkdwn',
          'text': conflictDescription,
        },
      },
      {
        'type': 'section',
        'text': {
          'type': 'mrkdwn',
          'text': '*Contributors:*\n${contributors.map((c) => '• $c').join('\n')}',
        },
      },
    ];

    await postMessage(
      channelId: channelId,
      text: text,
      blocks: blocks,
    );
  }
}
