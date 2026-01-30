import 'package:flutter/material.dart';
import 'package:pulse_client/pulse_client.dart';

class TeamCollaborationCard extends StatefulWidget {
  final Client client;
  final String repository;

  const TeamCollaborationCard({
    Key? key,
    required this.client,
    required this.repository,
  }) : super(key: key);

  @override
  State<TeamCollaborationCard> createState() => _TeamCollaborationCardState();
}

class _TeamCollaborationCardState extends State<TeamCollaborationCard> {
  Map<String, dynamic>? _collaborationData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final data = await widget.client.analytics.getTeamCollaboration(widget.repository);
      setState(() {
        _collaborationData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint('Error loading collaboration data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Team Collaboration',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_collaborationData != null)
              _buildCollaborationContent()
            else
              const Text('No collaboration data available'),
          ],
        ),
      ),
    );
  }

  Widget _buildCollaborationContent() {
    final workOverlap = _collaborationData!['workOverlap'] as List;
    
    if (workOverlap.isEmpty) {
      return const Text('No collaboration patterns detected');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Top Collaborations:',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ...workOverlap.take(5).map((overlap) => _buildOverlapItem(overlap)),
      ],
    );
  }

  Widget _buildOverlapItem(Map<String, dynamic> overlap) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${overlap['person1']} ↔ ${overlap['person2']}',
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${overlap['sharedFiles']} files',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
