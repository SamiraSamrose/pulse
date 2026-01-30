import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AdaptiveLayoutWrapper extends StatelessWidget {
  final Widget Function(BuildContext context, bool isDesktop) builder;

  const AdaptiveLayoutWrapper({Key? key, required this.builder}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 800;
        
        return builder(context, isDesktop);
      },
    );
  }
}

class AdaptiveCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const AdaptiveCard({Key? key, required this.child, this.onTap}) : super(key: key);

  @override
  State<AdaptiveCard> createState() => _AdaptiveCardState();
}

class _AdaptiveCardState extends State<AdaptiveCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 800;
        
        return MouseRegion(
          onEnter: isDesktop ? (_) => setState(() => _isHovered = true) : null,
          onExit: isDesktop ? (_) => setState(() => _isHovered = false) : null,
          child: GestureDetector(
            onTap: () {
              if (!isDesktop) {
                HapticFeedback.lightImpact();
              }
              widget.onTap?.call();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              transform: isDesktop && _isHovered
                  ? (Matrix4.identity()..scale(1.02))
                  : Matrix4.identity(),
              child: Card(
                elevation: isDesktop && _isHovered ? 8 : 2,
                child: widget.child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class AdaptiveButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;

  const AdaptiveButton({Key? key, required this.child, this.onPressed}) : super(key: key);

  @override
  State<AdaptiveButton> createState() => _AdaptiveButtonState();
}

class _AdaptiveButtonState extends State<AdaptiveButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 800;
        
        return MouseRegion(
          onEnter: isDesktop ? (_) => setState(() => _isHovered = true) : null,
          onExit: isDesktop ? (_) => setState(() => _isHovered = false) : null,
          cursor: isDesktop ? SystemMouseCursors.click : SystemMouseCursors.basic,
          child: ElevatedButton(
            onPressed: () {
              if (!isDesktop) {
                HapticFeedback.mediumImpact();
              }
              widget.onPressed?.call();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _isHovered
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
            ),
            child: widget.child,
          ),
        );
      },
    );
  }
}

class AdaptiveSidebar extends StatelessWidget {
  final Widget child;

  const AdaptiveSidebar({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 800;
        
        if (isDesktop) {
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
            child: child,
          );
        }
        
        return const SizedBox.shrink();
      },
    );
  }
}

class AdaptiveBottomSheet extends StatelessWidget {
  final Widget child;

  const AdaptiveBottomSheet({Key? key, required this.child}) : super(key: key);

  static void show(BuildContext context, Widget child) {
    showModalBottomSheet(
      context: context,
      builder: (context) => AdaptiveBottomSheet(child: child),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    HapticFeedback.lightImpact();
    
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Flexible(child: child),
        ],
      ),
    );
  }
}
