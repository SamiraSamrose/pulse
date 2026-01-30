import 'package:flutter/material.dart';

class BreadcrumbGraph extends StatelessWidget {
  final List<int> navigationPath;
  final Function(int) onNodeTap;

  const BreadcrumbGraph({
    Key? key,
    required this.navigationPath,
    required this.onNodeTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(
                  navigationPath.length,
                  (index) {
                    final isLast = index == navigationPath.length - 1;
                    
                    return Row(
                      children: [
                        _buildBreadcrumbNode(
                          context,
                          navigationPath[index],
                          index,
                          isLast,
                        ),
                        if (!isLast) _buildArrow(context),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreadcrumbNode(
    BuildContext context,
    int nodeId,
    int index,
    bool isLast,
  ) {
    return InkWell(
      onTap: isLast ? null : () => onNodeTap(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isLast
              ? Theme.of(context).colorScheme.primaryContainer
              : Theme.of(context).colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              Icons.circle,
              size: 8,
              color: isLast
                  ? Theme.of(context).colorScheme.onPrimaryContainer
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              'Node $nodeId',
              style: TextStyle(
                fontSize: 12,
                color: isLast
                    ? Theme.of(context).colorScheme.onPrimaryContainer
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArrow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Icon(
        Icons.arrow_forward_ios,
        size: 12,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
