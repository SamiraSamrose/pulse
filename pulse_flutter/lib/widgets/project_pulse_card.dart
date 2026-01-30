import 'package:flutter/material.dart';
import 'package:pulse_client/pulse_client.dart';
import 'package:shimmer/shimmer.dart';

class ProjectPulseCard extends StatefulWidget {
  final Client client;
  final String repository;

  const ProjectPulseCard({
    Key? key,
    required this.client,
    required this.repository,
  }) : super(key: key);

  @override
  State<ProjectPulseCard> createState() => _ProjectPulseCardState();
}

class _ProjectPulseCardState extends State<ProjectPulseCard> {
  Map<String, dynamic>? _pulseData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final data = await widget.client.gitHub.getProjectPulse(widget.repository);
      setState(() {
        _pulseData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint('Error loading pulse data: $e');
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Project Pulse',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadData,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              _buildShimmerLoading()
            else if (_pulseData != null)
              _buildPulseContent()
            else
              _buildErrorState(),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            height: 20,
            color: Colors.white,
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            height: 20,
            color: Colors.white,
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            height: 20,
            color: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildPulseContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.repository,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 16),
        _buildMetric('Total Events', _pulseData!['totalEvents'].toString()),
        _buildMetric('Commits', _pulseData!['commits'].toString()),
        _buildMetric('Pull Requests', _pulseData!['pullRequests'].toString()),
        _buildMetric('Issues', _pulseData!['issues'].toString()),
        _buildMetric('Active Contributors', _pulseData!['activeContributors'].toString()),
      ],
    );
  }

  Widget _buildMetric(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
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

  Widget _buildErrorState() {
    return const Center(
      child: Text('Unable to load pulse data'),
    );
  }
}
