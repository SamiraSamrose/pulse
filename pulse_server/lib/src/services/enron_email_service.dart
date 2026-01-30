import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:serverpod/serverpod.dart';
import '../models/knowledge_node.dart';

class EnronEmailService {
  Future<void> downloadAndProcessEnronDataset(Session session) async {
    final url = 'https://www.cs.cmu.edu/~enron/enron_mail_20150507.tar.gz';
    
    print('Enron dataset processing would download from: $url');
    print('For this implementation, using simulated email patterns');
    
    await _processSimulatedEmails(session);
  }
  
  Future<void> _processSimulatedEmails(Session session) async {
    final emailPatterns = [
      {
        'subject': 'Re: Database Migration Strategy',
        'body': 'We need to migrate from MySQL to PostgreSQL. The main concerns are data integrity and downtime.',
        'sender': 'john.doe@company.com',
        'recipients': ['jane.smith@company.com', 'tech-team@company.com'],
        'thread_id': 'thread_001',
      },
      {
        'subject': 'API Authentication Decision',
        'body': 'After reviewing OAuth2 and JWT, we decided to use JWT with refresh tokens for better scalability.',
        'sender': 'jane.smith@company.com',
        'recipients': ['john.doe@company.com', 'api-team@company.com'],
        'thread_id': 'thread_002',
      },
      {
        'subject': 'Architecture Review: Microservices vs Monolith',
        'body': 'The team consensus is to start with a modular monolith and extract microservices as needed.',
        'sender': 'architect@company.com',
        'recipients': ['engineering@company.com'],
        'thread_id': 'thread_003',
      },
    ];
    
    for (final email in emailPatterns) {
      final node = KnowledgeNode(
        title: email['subject'] as String,
        content: email['body'] as String,
        nodeType: 'email_decision',
        sourceUrl: 'internal://email/${email['thread_id']}',
        metadata: {
          'sender': email['sender'],
          'recipients': email['recipients'],
          'thread_id': email['thread_id'],
          'email_type': 'decision',
        },
        createdAt: DateTime.now().subtract(Duration(days: 14)),
        updatedAt: DateTime.now().subtract(Duration(days: 14)),
      );
      
      await session.db.insertRow(node);
    }
  }
  
  Future<List<KnowledgeNode>> searchEmailDecisions(
    Session session,
    String keyword,
  ) async {
    return await session.db.find<KnowledgeNode>(
      where: (t) => t.nodeType.equals('email_decision') & 
                    t.content.like('%$keyword%'),
      orderBy: (t) => t.createdAt,
      orderDescending: true,
      limit: 20,
    );
  }
  
  Future<Map<String, dynamic>> analyzeEmailPatterns(Session session) async {
    final emails = await session.db.find<KnowledgeNode>(
      where: (t) => t.nodeType.equals('email_decision'),
    );
    
    final senderFrequency = <String, int>{};
    final decisionTypes = <String, int>{};
    
    for (final email in emails) {
      final sender = email.metadata?['sender'] as String? ?? 'unknown';
      senderFrequency[sender] = (senderFrequency[sender] ?? 0) + 1;
      
      if (email.content.toLowerCase().contains('decided')) {
        decisionTypes['decision_made'] = (decisionTypes['decision_made'] ?? 0) + 1;
      }
      if (email.content.toLowerCase().contains('review')) {
        decisionTypes['review_requested'] = (decisionTypes['review_requested'] ?? 0) + 1;
      }
    }
    
    return {
      'totalEmails': emails.length,
      'senderDistribution': senderFrequency,
      'decisionTypes': decisionTypes,
    };
  }
}
