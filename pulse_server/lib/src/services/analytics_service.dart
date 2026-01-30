import '../models/github_event.dart';

class AnalyticsService {
  Map<String, dynamic> calculateCodeChurn(List<GitHubEvent> events) {
    final fileModifications = <String, int>{};
    
    for (final event in events) {
      if (event.eventType == 'PushEvent' && event.payload != null) {
        final commits = event.payload['commits'] as List? ?? [];
        
        for (final commit in commits) {
          final modified = commit['modified'] as List? ?? [];
          for (final file in modified) {
            fileModifications[file.toString()] = 
                (fileModifications[file.toString()] ?? 0) + 1;
          }
        }
      }
    }

    final sortedFiles = fileModifications.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return {
      'totalFiles': fileModifications.length,
      'topChurnFiles': sortedFiles.take(10).map((e) => {
        'file': e.key,
        'modifications': e.value,
      }).toList(),
      'averageChurn': fileModifications.values.isEmpty 
          ? 0 
          : fileModifications.values.reduce((a, b) => a + b) / fileModifications.length,
    };
  }

  List<Map<String, dynamic>> identifyComplexityHotspots(List<GitHubEvent> events) {
    final fileActivity = <String, Map<String, dynamic>>{};
    
    for (final event in events) {
      if (event.eventType == 'PushEvent' && event.payload != null) {
        final commits = event.payload['commits'] as List? ?? [];
        
        for (final commit in commits) {
          final modified = commit['modified'] as List? ?? [];
          final added = commit['added'] as List? ?? [];
          final removed = commit['removed'] as List? ?? [];
          
          for (final file in [...modified, ...added, ...removed]) {
            final fileName = file.toString();
            fileActivity[fileName] ??= {
              'file': fileName,
              'commits': 0,
              'contributors': <String>{},
            };
            
            fileActivity[fileName]!['commits'] = 
                (fileActivity[fileName]!['commits'] as int) + 1;
            (fileActivity[fileName]!['contributors'] as Set<String>).add(event.actor);
          }
        }
      }
    }

    final hotspots = fileActivity.values.where((file) {
      return (file['commits'] as int) > 5 && 
             (file['contributors'] as Set).length > 2;
    }).map((file) => {
      'file': file['file'],
      'commits': file['commits'],
      'contributorCount': (file['contributors'] as Set).length,
      'complexityScore': (file['commits'] as int) * (file['contributors'] as Set).length,
    }).toList();

    hotspots.sort((a, b) => (b['complexityScore'] as int).compareTo(a['complexityScore'] as int));

    return hotspots.take(15).toList();
  }

  Map<String, dynamic> assessTechnicalDebt(List<GitHubEvent> events) {
    final hotspots = identifyComplexityHotspots(events);
    final churn = calculateCodeChurn(events);
    
    final debtScore = (hotspots.length * 10) + 
                     ((churn['averageChurn'] as double) * 5).round();

    final areas = <Map<String, String>>[];
    
    if (hotspots.length > 10) {
      areas.add({
        'area': 'High Complexity Concentration',
        'description': 'Multiple files showing high modification frequency and contributor count',
      });
    }
    
    if ((churn['averageChurn'] as double) > 3) {
      areas.add({
        'area': 'Code Instability',
        'description': 'Files are being modified frequently, indicating possible design issues',
      });
    }

    final recommendations = <String>[];
    
    if (debtScore > 100) {
      recommendations.add('Consider refactoring the top complexity hotspots');
      recommendations.add('Implement better code review processes for frequently changed files');
      recommendations.add('Create architectural documentation for complex modules');
    } else if (debtScore > 50) {
      recommendations.add('Monitor the identified hotspots for continued growth');
      recommendations.add('Consider pair programming for complex areas');
    } else {
      recommendations.add('Technical debt levels are manageable');
    }

    return {
      'score': debtScore,
      'areas': areas,
      'recommendations': recommendations,
    };
  }

  Map<String, Map<String, int>> buildCollaborationMatrix(List<GitHubEvent> events) {
    final matrix = <String, Map<String, int>>{};
    final fileContributors = <String, Set<String>>{};
    
    for (final event in events) {
      if (event.eventType == 'PushEvent' && event.payload != null) {
        final commits = event.payload['commits'] as List? ?? [];
        
        for (final commit in commits) {
          final files = [
            ...(commit['modified'] as List? ?? []),
            ...(commit['added'] as List? ?? []),
          ];
          
          for (final file in files) {
            fileContributors[file.toString()] ??= {};
            fileContributors[file.toString()]!.add(event.actor);
          }
        }
      }
    }

    for (final contributors in fileContributors.values) {
      for (final contributor1 in contributors) {
        matrix[contributor1] ??= {};
        
        for (final contributor2 in contributors) {
          if (contributor1 != contributor2) {
            matrix[contributor1]![contributor2] = 
                (matrix[contributor1]![contributor2] ?? 0) + 1;
          }
        }
      }
    }

    return matrix;
  }

  List<Map<String, dynamic>> calculateWorkOverlap(List<GitHubEvent> events) {
    final matrix = buildCollaborationMatrix(events);
    final overlaps = <Map<String, dynamic>>[];
    
    final processed = <String>{};
    
    for (final entry in matrix.entries) {
      final person1 = entry.key;
      
      for (final collaboration in entry.value.entries) {
        final person2 = collaboration.key;
        final count = collaboration.value;
        
        final pair = [person1, person2]..sort();
        final pairKey = pair.join('_');
        
        if (!processed.contains(pairKey)) {
          overlaps.add({
            'person1': person1,
            'person2': person2,
            'sharedFiles': count,
          });
          processed.add(pairKey);
        }
      }
    }

    overlaps.sort((a, b) => (b['sharedFiles'] as int).compareTo(a['sharedFiles'] as int));
    
    return overlaps.take(20).toList();
  }

  Map<String, dynamic> generateDailySummary(List<GitHubEvent> events) {
    final contributors = events.map((e) => e.actor).toSet();
    final commits = events.where((e) => e.eventType == 'PushEvent').length;
    final prs = events.where((e) => e.eventType == 'PullRequestEvent').length;
    final issues = events.where((e) => e.eventType == 'IssuesEvent').length;

    final highlights = <String>[];
    
    if (commits > 20) {
      highlights.add('High development activity with $commits commits');
    }
    
    if (prs > 5) {
      highlights.add('$prs pull requests opened or updated');
    }
    
    if (issues > 3) {
      highlights.add('$issues issues created or updated');
    }
    
    if (highlights.isEmpty) {
      highlights.add('Normal development activity');
    }

    final majorChanges = events
        .where((e) => e.eventType == 'PushEvent')
        .take(5)
        .map((e) => {
          'actor': e.actor,
          'type': e.eventType,
          'timestamp': e.createdAt.toIso8601String(),
        })
        .toList();

    return {
      'highlights': highlights,
      'contributors': contributors.toList(),
      'majorChanges': majorChanges,
    };
  }
}
