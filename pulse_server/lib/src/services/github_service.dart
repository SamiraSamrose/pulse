import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:serverpod/serverpod.dart';
import '../models/github_event.dart';

class GitHubService {
  static const String archiveBaseUrl = 'https://data.gharchive.org';

  Future<List<GitHubEvent>> fetchArchiveEvents({int hours = 1}) async {
    final events = <GitHubEvent>[];
    final now = DateTime.now().toUtc();

    for (var i = 0; i < hours; i++) {
      final targetTime = now.subtract(Duration(hours: i));
      final filename = '${targetTime.year}-${_padZero(targetTime.month)}-${_padZero(targetTime.day)}-${_padZero(targetTime.hour)}.json.gz';
      
      try {
        final url = '$archiveBaseUrl/$filename';
        final response = await http.get(Uri.parse(url));
        
        if (response.statusCode == 200) {
          final lines = response.body.split('\n');
          
          for (final line in lines) {
            if (line.trim().isEmpty) continue;
            
            try {
              final json = jsonDecode(line);
              events.add(_parseGitHubEvent(json));
            } catch (e) {
              continue;
            }
          }
        }
      } catch (e) {
        print('Error fetching archive for $filename: $e');
      }
    }

    return events;
  }

  GitHubEvent _parseGitHubEvent(Map<String, dynamic> json) {
    return GitHubEvent(
      eventId: json['id']?.toString() ?? '',
      eventType: json['type'] ?? '',
      actor: json['actor']?['login'] ?? '',
      repository: json['repo']?['name'] ?? '',
      payload: json['payload'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  String _padZero(int value) {
    return value.toString().padLeft(2, '0');
  }

  Future<Map<String, dynamic>> analyzeRepository(String owner, String repo) async {
    final apiUrl = 'https://api.github.com/repos/$owner/$repo';
    
    try {
      final response = await http.get(
        Uri.parse(apiUrl),
        headers: {'Accept': 'application/vnd.github.v3+json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        return {
          'name': data['name'],
          'description': data['description'],
          'stars': data['stargazers_count'],
          'forks': data['forks_count'],
          'openIssues': data['open_issues_count'],
          'language': data['language'],
          'createdAt': data['created_at'],
          'updatedAt': data['updated_at'],
        };
      }
    } catch (e) {
      print('Error analyzing repository: $e');
    }

    return {};
  }
}
