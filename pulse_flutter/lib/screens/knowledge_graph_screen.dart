import 'package:flutter/material.dart';
import 'package:pulse_client/pulse_client.dart';
import '../widgets/breadcrumb_graph.dart';
import '../widgets/contextual_action_bar.dart';

class KnowledgeGraphScreen extends StatefulWidget {
  final Client client;
  final int initialNodeId;

  const KnowledgeGraphScreen({
    Key? key,
    required this.client,
    required this.initialNodeId,
  }) : super(key: key);

  @override
  State<KnowledgeGraphScreen> createState() => _KnowledgeGraphScreenState();
}

class _KnowledgeGraphScreenState extends State<KnowledgeGraphScreen> {
  Map<String, dynamic>? _graphData;
  List<int> _navigationPath = [];
  bool _isLoading = true;
  String? _selectedText;
  Offset? _selectionPosition;

  @override
  void initState() {
    super.initState();
    _loadNodeGraph(widget.initialNodeId);
  }

  Future<void> _loadNodeGraph(int nodeId) async {
    setState(() => _isLoading = true);

    try {
      final data = await widget.client.knowledge.getNodeGraph(nodeId);
      setState(() {
        _graphData = data;
        _navigationPath.add(nodeId);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading graph: $e')),
        );
      }
    }
  }

  void _navigateToNode(int nodeId) {
    _loadNodeGraph(nodeId);
  }

  void _navigateBack(int index) {
    if (index < _navigationPath.length - 1) {
      final nodeId = _navigationPath[index];
      setState(() {
        _navigationPath = _navigationPath.sublist(0, index + 1);
      });
      _loadNodeGraph(nodeId);
    }
  }

  void _handleTextSelection(String text, Offset position) {
    setState(() {
      _selectedText = text;
      _selectionPosition = position;
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedText = null;
      _selectionPosition = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Knowledge Graph'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: BreadcrumbGraph(
            navigationPath: _navigationPath,
            onNodeTap: _navigateBack,
          ),
        ),
      ),
      body: Stack(
        children: [
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_graphData != null)
            _buildGraphView()
          else
            const Center(child: Text('No data available')),
          if (_selectedText != null && _selectionPosition != null)
            ContextualActionBar(
              position: _selectionPosition!,
              selectedText: _selectedText!,
              onSummarize: () {
                _clearSelection();
              },
              onFindOwner: () {
                _clearSelection();
              },
              onCreateTicket: () {
                _clearSelection();
              },
              onClose: _clearSelection,
            ),
        ],
      ),
    );
  }

  Widget _buildGraphView() {
    final node = KnowledgeNode.fromJson(_graphData!['node']);
    final relatedNodes = (_graphData!['relatedNodes'] as List)
        .map((n) => KnowledgeNode.fromJson(n))
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    node.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    node.nodeType,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SelectableText(
                    node.content,
                    onSelectionChanged: (selection, cause) {
                      if (selection.baseOffset != selection.extentOffset) {
                        final text = node.content.substring(
                          selection.baseOffset,
                          selection.extentOffset,
                        );
                        _handleTextSelection(text, Offset.zero);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Related Nodes',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          ...relatedNodes.map((relatedNode) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(relatedNode.title),
              subtitle: Text(relatedNode.nodeType),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () => _navigateToNode(relatedNode.id!),
            ),
          )),
        ],
      ),
    );
  }
}
