import 'package:flutter/foundation.dart';
import 'package:pulse_client/pulse_client.dart';

class KnowledgeProvider extends ChangeNotifier {
  final Client _client;
  
  List<KnowledgeNode> _nodes = [];
  Map<String, dynamic>? _currentGraph;
  bool _isLoading = false;
  String? _error;

  List<KnowledgeNode> get nodes => _nodes;
  Map<String, dynamic>? get currentGraph => _currentGraph;
  bool get isLoading => _isLoading;
  String? get error => _error;

  KnowledgeProvider(this._client);

  Future<void> searchNodes(String query) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _nodes = await _client.knowledge.searchNodes(query);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadNodeGraph(int nodeId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _currentGraph = await _client.knowledge.getNodeGraph(nodeId);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> queryKnowledge(String query) async {
    try {
      return await _client.knowledge.queryKnowledge(query);
    } catch (e) {
      return {
        'error': e.toString(),
        'query': query,
      };
    }
  }

  Future<List<Map<String, dynamic>>> getEvolutionTimeline(
    String topic,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      return await _client.knowledge.getEvolutionTimeline(topic, startDate, endDate);
    } catch (e) {
      return [];
    }
  }
}
