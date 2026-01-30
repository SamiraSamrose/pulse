import 'package:flutter/material.dart';
import 'package:pulse_client/pulse_client.dart';
import 'animated_ai_helper.dart';

class AdaptiveAISidebar extends StatefulWidget {
  final Client client;

  const AdaptiveAISidebar({Key? key, required this.client}) : super(key: key);

  @override
  State<AdaptiveAISidebar> createState() => _AdaptiveAISidebarState();
}

class _AdaptiveAISidebarState extends State<AdaptiveAISidebar> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          right: BorderSide(
            color: Theme.of(context).dividerColor,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 1,
                ),
              ),
            ),
            child: Column(
              children: [
                AnimatedAIHelper(isProcessing: _isProcessing),
                const SizedBox(height: 16),
                Text(
                  'AI Assistant',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  _isProcessing ? 'Processing...' : 'Ready to help',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'QUICK ACTIONS',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                      ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildQuickActionCard('Search Knowledge', () {}),
                _buildQuickActionCard('Generate Report', () {}),
                _buildQuickActionCard('Team Insights', () {}),
                _buildQuickActionCard('Check Conflicts', () {}),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard(String label, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 14),
              ),
              const Text(
                '→',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
