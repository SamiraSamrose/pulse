import 'package:flutter/material.dart';

enum AlertSeverity {
  critical,
  warning,
  info,
}

class ExpandableAlertCard extends StatefulWidget {
  final String title;
  final String message;
  final AlertSeverity severity;
  final VoidCallback onDismiss;

  const ExpandableAlertCard({
    Key? key,
    required this.title,
    required this.message,
    required this.severity,
    required this.onDismiss,
  }) : super(key: key);

  @override
  State<ExpandableAlertCard> createState() => _ExpandableAlertCardState();
}

class _ExpandableAlertCardState extends State<ExpandableAlertCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  Color _getSeverityColor() {
    switch (widget.severity) {
      case AlertSeverity.critical:
        return const Color(0xFFF44336);
      case AlertSeverity.warning:
        return const Color(0xFFFF9800);
      case AlertSeverity.info:
        return const Color(0xFF2196F3);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getSeverityColor();

    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          transform: _isExpanded
              ? (Matrix4.identity()..scale(1.05))
              : Matrix4.identity(),
          child: Card(
            elevation: _isExpanded ? 8 : 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: color.withOpacity(0.3 + (_glowController.value * 0.4)),
                width: 2,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: widget.severity == AlertSeverity.critical
                    ? [
                        BoxShadow(
                          color: color.withOpacity(0.2 + (_glowController.value * 0.3)),
                          blurRadius: 12 + (_glowController.value * 8),
                          spreadRadius: 2 + (_glowController.value * 2),
                        ),
                      ]
                    : null,
              ),
              child: InkWell(
                onTap: () => setState(() => _isExpanded = !_isExpanded),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              widget.title,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: color,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                          IconButton(
                            icon: const Text('×', style: TextStyle(fontSize: 20)),
                            onPressed: widget.onDismiss,
                            padding: const EdgeInsets.all(4),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.message,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              height: 1.6,
                            ),
                      ),
                      if (_isExpanded) ...[
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 16),
                        _buildActionButton('View Details', () {}),
                        const SizedBox(height: 8),
                        _buildActionButton('Resolve Conflict', () {}),
                        const SizedBox(height: 8),
                        _buildActionButton('Contact Owner', () {}),
                      ] else ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => setState(() => _isExpanded = true),
                          child: const Text('Show Actions'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionButton(String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          title,
          style: const TextStyle(fontSize: 13),
        ),
      ),
    );
  }
}