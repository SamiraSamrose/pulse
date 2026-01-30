import 'package:serverpod/serverpod.dart';
import 'endpoints/github_endpoint.dart';
import 'endpoints/knowledge_endpoint.dart';
import 'endpoints/analytics_endpoint.dart';
import 'endpoints/notification_endpoint.dart';
import 'endpoints/data_source_endpoint.dart';
import 'endpoints/search_endpoint.dart';
import 'services/background_scraper_service.dart';
import 'services/embedding_service.dart';
import 'models/github_event.dart';
import 'models/knowledge_node.dart';
import 'models/knowledge_edge.dart';
import 'models/notification.dart';

class Protocol extends SerializationManager {
  Protocol() {
    addClassSerialization(GitHubEvent());
    addClassSerialization(KnowledgeNode());
    addClassSerialization(KnowledgeEdge());
    addClassSerialization(Notification());
  }
}

class Endpoints extends EndpointDispatch {
  @override
  void initializeEndpoints(Server server) {
    server.addEndpoint(GitHubEndpoint());
    server.addEndpoint(KnowledgeEndpoint());
    server.addEndpoint(AnalyticsEndpoint());
    server.addEndpoint(NotificationEndpoint());
    server.addEndpoint(DataSourceEndpoint());
    server.addEndpoint(SearchEndpoint());
    
    _initializeBackgroundTasks(server);
  }

  void _initializeBackgroundTasks(Server server) {
    final scraperService = BackgroundScraperService();
    
    server.registerFutureCall('scrapeGitHubArchive', (session, params) async {
      await scraperService.scrapeGitHubArchive(session);
    });
    
    server.registerFutureCall('processKnowledgeGraph', (session, params) async {
      await scraperService.processEventsIntoKnowledgeGraph(session);
    });

    server.registerFutureCall('generateEmbeddings', (session, params) async {
      await scraperService.generateEmbeddingsForNodes(session);
    });
  }
}
