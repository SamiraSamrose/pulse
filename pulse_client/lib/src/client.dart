import 'package:serverpod_flutter/serverpod_flutter.dart';
import 'protocol/github_event.dart';
import 'protocol/knowledge_node.dart';
import 'protocol/knowledge_edge.dart';
import 'protocol/notification.dart';

class Client extends ServerpodClient {
  late final GitHubEndpointCaller gitHub;
  late final KnowledgeEndpointCaller knowledge;
  late final AnalyticsEndpointCaller analytics;
  late final NotificationEndpointCaller notification;
  late final DataSourceEndpointCaller dataSource;
  late final SearchEndpointCaller search;

  Client(
    String host, {
    required AuthenticationKeyManager authenticationKeyManager,
  }) : super(
          host,
          authenticationKeyManager: authenticationKeyManager,
        ) {
    gitHub = GitHubEndpointCaller(this);
    knowledge = KnowledgeEndpointCaller(this);
    analytics = AnalyticsEndpointCaller(this);
    notification = NotificationEndpointCaller(this);
    dataSource = DataSourceEndpointCaller(this);
    search = SearchEndpointCaller(this);
  }
}

class GitHubEndpointCaller {
  final Client _client;

  GitHubEndpointCaller(this._client);

  Future<List<GitHubEvent>> fetchRecentEvents({int hours = 1}) async {
    return await _client.callServerEndpoint(
      'gitHub',
      'fetchRecentEvents',
      {'hours': hours},
    );
  }

  Future<Map<String, dynamic>> getProjectPulse(String repository) async {
    return await _client.callServerEndpoint(
      'gitHub',
      'getProjectPulse',
      {'repository': repository},
    );
  }

  Future<List<Map<String, dynamic>>> getHotspots(String repository) async {
    return await _client.callServerEndpoint(
      'gitHub',
      'getHotspots',
      {'repository': repository},
    );
  }
}

class KnowledgeEndpointCaller {
  final Client _client;

  KnowledgeEndpointCaller(this._client);

  Future<Map<String, dynamic>> queryKnowledge(String query) async {
    return await _client.callServerEndpoint(
      'knowledge',
      'queryKnowledge',
      {'query': query},
    );
  }

  Future<List<KnowledgeNode>> searchNodes(String searchTerm) async {
    return await _client.callServerEndpoint(
      'knowledge',
      'searchNodes',
      {'searchTerm': searchTerm},
    );
  }

  Future<Map<String, dynamic>> getNodeGraph(int nodeId) async {
    return await _client.callServerEndpoint(
      'knowledge',
      'getNodeGraph',
      {'nodeId': nodeId},
    );
  }

  Future<List<Map<String, dynamic>>> getEvolutionTimeline(
    String topic,
    DateTime startDate,
    DateTime endDate,
  ) async {
    return await _client.callServerEndpoint(
      'knowledge',
      'getEvolutionTimeline',
      {
        'topic': topic,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
      },
    );
  }
}

class AnalyticsEndpointCaller {
  final Client _client;

  AnalyticsEndpointCaller(this._client);

  Future<Map<String, dynamic>> getArchitecturalDebtReport(String repository) async {
    return await _client.callServerEndpoint(
      'analytics',
      'getArchitecturalDebtReport',
      {'repository': repository},
    );
  }

  Future<Map<String, dynamic>> getTeamCollaboration(String repository) async {
    return await _client.callServerEndpoint(
      'analytics',
      'getTeamCollaboration',
      {'repository': repository},
    );
  }

  Future<Map<String, dynamic>> getDailySummary(
    String repository,
    DateTime date,
  ) async {
    return await _client.callServerEndpoint(
      'analytics',
      'getDailySummary',
      {
        'repository': repository,
        'date': date.toIso8601String(),
      },
    );
  }
}

class NotificationEndpointCaller {
  final Client _client;

  NotificationEndpointCaller(this._client);

  Future<List<Notification>> getActiveNotifications(String userId) async {
    return await _client.callServerEndpoint(
      'notification',
      'getActiveNotifications',
      {'userId': userId},
    );
  }

  Future<void> markAsRead(int notificationId) async {
    await _client.callServerEndpoint(
      'notification',
      'markAsRead',
      {'notificationId': notificationId},
    );
  }

  Stream<Notification> watchNotifications(String userId) {
    return _client.openStreamingConnection(
      'notification',
      'watchNotifications',
      {'userId': userId},
    );
  }

  Future<Map<String, dynamic>> checkForConflicts(
    String repository,
    String filePath,
    String userId,
  ) async {
    return await _client.callServerEndpoint(
      'notification',
      'checkForConflicts',
      {
        'repository': repository,
        'filePath': filePath,
        'userId': userId,
      },
    );
  }
}

class DataSourceEndpointCaller {
  final Client _client;

  DataSourceEndpointCaller(this._client);

  Future<void> ingestStackOverflowData(String tag) async {
    await _client.callServerEndpoint(
      'dataSource',
      'ingestStackOverflowData',
      {'tag': tag},
    );
  }

  Future<Map<String, dynamic>> getStackOverflowPatterns() async {
    return await _client.callServerEndpoint(
      'dataSource',
      'getStackOverflowPatterns',
      {},
    );
  }

  Future<void> ingestEnronEmails() async {
    await _client.callServerEndpoint(
      'dataSource',
      'ingestEnronEmails',
      {},
    );
  }

  Future<Map<String, dynamic>> getEmailPatterns() async {
    return await _client.callServerEndpoint(
      'dataSource',
      'getEmailPatterns',
      {},
    );
  }

  Future<List<Map<String, dynamic>>> searchEmailDecisions(String keyword) async {
    return await _client.callServerEndpoint(
      'dataSource',
      'searchEmailDecisions',
      {'keyword': keyword},
    );
  }
}

class SearchEndpointCaller {
  final Client _client;

  SearchEndpointCaller(this._client);

  Future<Map<String, dynamic>> searchAsYouType(
    String query,
    {int limit = 10}
  ) async {
    return await _client.callServerEndpoint(
      'search',
      'searchAsYouType',
      {'query': query, 'limit': limit},
    );
  }

  Future<List<Map<String, dynamic>>> getRecentSearches(String userId) async {
    return await _client.callServerEndpoint(
      'search',
      'getRecentSearches',
      {'userId': userId},
    );
  }
}
