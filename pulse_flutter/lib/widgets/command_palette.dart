import 'package:flutter/material.dart';
import 'package:pulse_client/pulse_client.dart';
import 'dart:ui';
import 'dart:async';
import '../screens/knowledge_graph_screen.dart';

class CommandPalette extends StatefulWidget {
  final Client client;
  final VoidCallback onClose;

  const CommandPalette({
    Key? key,
    required this.client,
    required this.onClose,
  }) : super(key: key);

  @override
  State<CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<CommandPalette> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  List<Map<String, dynamic>> _suggestions = [];
  bool _isSearching = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
    _loadDefaultSuggestions();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _loadDefaultSuggestions() async {
    try {
      final result = await widget.client.search.searchAsYouType('', limit: 5);
      setState(() {
        _suggestions = List<Map<String, dynamic>>.from(result['suggestions'] ?? []);
      });
    } catch (e) {
      debugPrint('Error loading default suggestions: $e');
    }
  }

  void _onQueryChanged(String query) {
    _debounceTimer?.cancel();
    
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _performSearch(query);
    });
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      _loadDefaultSuggestions();
      return;
    }

    setState(() => _isSearching = true);

    try {
      final result = await widget.client.search.searchAsYouType(query, limit: 15);
      
      setState(() {
        _suggestions = [
          ...List<Map<String, dynamic>>.from(result['suggestions'] ?? []),
          ...List<Map<String, dynamic>>.from(result['nodes'] ?? [])
              .map((node) => {
                'icon': 'article',
                'title': node['title'],
                'subtitle': node['nodeType'],
                'action': 'open_node',
                'nodeId': node['id'],
              }),
        ];
      });
    } catch (e) {
      debugPrint('Search error: $e');
    } finally {
      setState(() => _isSearching = false);
    }
  }

  void _executeSuggestion(Map<String, dynamic> suggestion) async {
    final action = suggestion['action'] as String?;
    
    switch (action) {
      case 'open_node':
        final nodeId = suggestion['nodeId'] as int?;
        if (nodeId != null) {
          widget.onClose();
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => KnowledgeGraphScreen(
                client: widget.client,
                initialNodeId: nodeId,
              ),
            ),
          );
        }
        break;
        
      case 'knowledge_search':
        final query = suggestion['query'] as String? ?? _controller.text;
        widget.onClose();
        _showSearchResults(query);
        break;
        
      case 'check_conflicts':
        widget.onClose();
        _showConflictCheck();
        break;
        
      case 'debt_report':
        widget.onClose();
        _showDebtReport();
        break;
        
      case 'timeline':
        widget.onClose();
        _showEvolutionTimeline();
        break;
        
      case 'team_analysis':
        widget.onClose();
        _showTeamAnalysis();
        break;
      case 'analyze_repository':
        final repository = suggestion['repository'] as String?;
        if (repository != null) {
          widget.onClose();
          _analyzeRepository(repository);
        }
        break;
        
      default:
        widget.onClose();
    }
  }

  void _showSearchResults(String query) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Search Results: $query'),
        content: FutureBuilder<List<KnowledgeNode>>(
          future: widget.client.knowledge.searchNodes(query),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Text('No results found');
            }
            
            return SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final node = snapshot.data![index];
                  return ListTile(
                    title: Text(node.title),
                    subtitle: Text(node.nodeType),
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => KnowledgeGraphScreen(
                            client: widget.client,
                            initialNodeId: node.id!,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showConflictCheck() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Check for Conflicts'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Repository',
                hintText: 'owner/repo',
              ),
              onSubmitted: (repo) {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ConflictCheckScreen(
                      client: widget.client,
                      repository: repo,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showDebtReport() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Architectural Debt Report'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Repository',
                hintText: 'owner/repo',
              ),
              onSubmitted: (repo) {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => DebtReportScreen(
                      client: widget.client,
                      repository: repo,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showEvolutionTimeline() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Evolution Timeline'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Topic',
                hintText: 'e.g., authentication, database',
              ),
              onSubmitted: (topic) {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => EvolutionTimelineScreen(
                      client: widget.client,
                      topic: topic,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showTeamAnalysis() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Team Collaboration Analysis'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Repository',
                hintText: 'owner/repo',
              ),
              onSubmitted: (repo) {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => TeamAnalysisScreen(
                      client: widget.client,
                      repository: repo,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _analyzeRepository(String repository) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RepositoryAnalysisScreen(
          client: widget.client,
          repository: repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onClose,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          color: Colors.black.withOpacity(0.3),
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                width: 600,
                height: 400,
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildSearchField(),
                    const Divider(height: 1),
                    Expanded(child: _buildSuggestions()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        decoration: InputDecoration(
          hintText: 'Type a command or search...',
          prefixIcon: _isSearching 
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        onChanged: _onQueryChanged,
        onSubmitted: (value) {
          if (_suggestions.isNotEmpty) {
            _executeSuggestion(_suggestions.first);
          }
        },
      ),
    );
  }

  Widget _buildSuggestions() {
    if (_suggestions.isEmpty) {
      return const Center(
        child: Text('No results found'),
      );
    }

    return ListView.builder(
      itemCount: _suggestions.length,
      itemBuilder: (context, index) {
        final suggestion = _suggestions[index];
        
        return ListTile(
          leading: _getIcon(suggestion['icon'] as String?),
          title: Text(suggestion['title']),
          subtitle: suggestion['subtitle'] != null 
              ? Text(
                  suggestion['subtitle'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : null,
          onTap: () => _executeSuggestion(suggestion),
        );
      },
    );
  }

  Icon _getIcon(String? iconName) {
    switch (iconName) {
      case 'search':
        return const Icon(Icons.search);
      case 'analytics':
        return const Icon(Icons.analytics);
      case 'timeline':
        return const Icon(Icons.timeline);
      case 'people':
        return const Icon(Icons.people);
      case 'notification':
        return const Icon(Icons.notification_important);
      case 'article':
        return const Icon(Icons.article);
      default:
        return const Icon(Icons.info);
    }
  }
}

class ConflictCheckScreen extends StatelessWidget {
  final Client client;
  final String repository;

  const ConflictCheckScreen({
    Key? key,
    required this.client,
    required this.repository,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Conflict Check')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('Checking conflicts for: $repository'),
            const SizedBox(height: 20),
            TextField(
              decoration: const InputDecoration(
                labelText: 'File Path',
                hintText: 'lib/src/services/auth_service.dart',
              ),
              onSubmitted: (filePath) async {
                final result = await client.notification.checkForConflicts(
                  repository,
                  filePath,
                  'current_user',
                );
                
                if (context.mounted) {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Conflict Check Result'),
                      content: Text(
                        result['hasConflicts'] == true
                            ? 'Conflicts detected: ${result['conflicts'].length}'
                            : 'No conflicts detected',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class DebtReportScreen extends StatelessWidget {
  final Client client;
  final String repository;

  const DebtReportScreen({
    Key? key,
    required this.client,
    required this.repository,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Debt Report')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: client.analytics.getArchitecturalDebtReport(repository),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (!snapshot.hasData) {
            return const Center(child: Text('No data available'));
          }
          
          final data = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Repository: ${data['repository']}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 20),
                Text(
                  'Debt Score: ${data['technicalDebtScore']}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 20),
                Text(
                  'Recommendations:',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ...List<String>.from(data['recommendations'] ?? [])
                    .map((r) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text('- $r'),
                        )),
              ],
            ),
          );
        },
      ),
    );
  }
}

class EvolutionTimelineScreen extends StatelessWidget {
  final Client client;
  final String topic;

  const EvolutionTimelineScreen({
    Key? key,
    required this.client,
    required this.topic,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final endDate = DateTime.now();
    final startDate = endDate.subtract(const Duration(days: 180));

    return Scaffold(
      appBar: AppBar(title: Text('Evolution: $topic')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: client.knowledge.getEvolutionTimeline(topic, startDate, endDate),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No timeline data found'));
          }
          
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final item = snapshot.data![index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(item['title']),
                  subtitle: Text(item['summary']),
                  trailing: Text(
                    DateTime.parse(item['createdAt']).toString().split(' ')[0],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class TeamAnalysisScreen extends StatelessWidget {
  final Client client;
  final String repository;

  const TeamAnalysisScreen({
    Key? key,
    required this.client,
    required this.repository,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Team Analysis')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: client.analytics.getTeamCollaboration(repository),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (!snapshot.hasData) {
            return const Center(child: Text('No data available'));
          }
          
          final data = snapshot.data!;
          final workOverlap = List<Map<String, dynamic>>.from(data['workOverlap'] ?? []);
          
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: workOverlap.length,
            itemBuilder: (context, index) {
              final overlap = workOverlap[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text('${overlap['person1']} ↔ ${overlap['person2']}'),
                  trailing: Text('${overlap['sharedFiles']} files'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class RepositoryAnalysisScreen extends StatelessWidget {
  final Client client;
  final String repository;

  const RepositoryAnalysisScreen({
    Key? key,
    required this.client,
    required this.repository,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Analysis: $repository')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: client.gitHub.getProjectPulse(repository),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (!snapshot.hasData) {
            return const Center(child: Text('No data available'));
          }
          
          final data = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  repository,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 20),
                _buildMetric('Total Events', data['totalEvents'].toString()),
                _buildMetric('Commits', data['commits'].toString()),
                _buildMetric('Pull Requests', data['pullRequests'].toString()),
                _buildMetric('Issues', data['issues'].toString()),
                _buildMetric('Active Contributors', data['activeContributors'].toString()),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMetric(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
