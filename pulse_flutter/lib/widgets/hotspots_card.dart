import 'package:flutter/material.dart';
import 'package:pulse_client/pulse_client.dart';

class HotspotsCard extends StatefulWidget {
  final Client client;
  final String repository;

  const HotspotsCard({
    Key? key,
    required this.client,
    required this.repository,
  }) : super(key: key);

  @override
  State<HotspotsCard> createState() => _HotspotsCardState();
}

class _HotspotsCardState extends State<HotspotsCard> {
  List<Map<String, dynamic>> _hotspots = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHotspots();
  }

  Future<void> _loadHotspots() async {
    setState(() => _isLoading = true);

    try {
      final hotspots = await widget.client.gitHub.getHotspots(widget.repository);
      setState(() {
        _hotspots = hotspots;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint('Error loading hotspots: $e');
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
              'Code Hotspots',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_hotspots.isEmpty)
              const Text('No hotspots detected')
            else
              ..._hotspots.take(5).map((hotspot) => _buildHotspotItem(hotspot)),
          ],
        ),
      ),
    );
  }

  Widget _buildHotspotItem(Map<String, dynamic> hotspot) {
    final changeCount = hotspot['changeCount'] as int;
    final maxChanges = _hotspots.isEmpty ? 1 : _hotspots.first['changeCount'] as int;
    final intensity = changeCount / maxChanges;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hotspot['file'],
            style: Theme.of(context).textTheme.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: intensity,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getHotspotColor(intensity),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$changeCount changes',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getHotspotColor(double intensity) {
    if (intensity > 0.7) return Colors.red;
    if (intensity > 0.4) return Colors.orange;
    return Colors.yellow;
  }
}
