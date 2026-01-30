import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';
import 'package:pulse_client/pulse_client.dart';
import '../providers/notification_provider.dart';
import '../widgets/command_palette.dart';
import '../widgets/project_pulse_card.dart';
import '../widgets/hotspots_card.dart';
import '../widgets/team_collaboration_card.dart';
import '../widgets/ai_assistant_drawer.dart';
import '../widgets/notification_badge.dart';
import '../widgets/adaptive_layout_wrapper.dart';
import '../widgets/adaptive_ai_sidebar.dart';
import '../widgets/expandable_alert_card.dart';

class DashboardScreen extends StatefulWidget {
  final Client client;

  const DashboardScreen({Key? key, required this.client}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _showCommandPalette = false;
  bool _hasConflictAlert = true;
  bool _hasDebtAlert = true;

  @override
  Widget build(BuildContext context) {
    return AdaptiveLayoutWrapper(
      builder: (context, isDesktop) {
        return Scaffold(
          key: _scaffoldKey,
          appBar: AppBar(
            title: const Text('Pulse'),
            actions: [
              TextButton(
                onPressed: () {
                  setState(() => _showCommandPalette = true);
                },
                child: const Text('Search'),
              ),
              Stack(
                children: [
                  TextButton(
                    onPressed: () {
                      _scaffoldKey.currentState?.openEndDrawer();
                    },
                    child: const Text('Notifications'),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '3',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
            ],
          ),
          drawer: isDesktop ? null : _buildMobileDrawer(),
          endDrawer: AIAssistantDrawer(client: widget.client),
          body: Row(
            children: [
              if (isDesktop) AdaptiveAISidebar(client: widget.client),
              Expanded(
                child: Stack(
                  children: [
                    _buildBentoGrid(isDesktop),
                    if (_showCommandPalette)
                      CommandPalette(
                        client: widget.client,
                        onClose: () => setState(() => _showCommandPalette = false),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMobileDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
            ),
            child: const Text(
              'Pulse Menu',
              style: TextStyle(color: Colors.white, fontSize: 24),
            ),
          ),
          ListTile(
            leading: const Text('Dashboard'),
            title: const Text(''),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Text('Analytics'),
            title: const Text(''),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Text('Settings'),
            title: const Text(''),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildBentoGrid(bool isDesktop) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = isDesktop
            ? (constraints.maxWidth > 1400 ? 4 : 3)
            : (constraints.maxWidth > 600 ? 2 : 1);

        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: MasonryGridView.count(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            itemCount: _getGridItems().length,
            itemBuilder: (context, index) {
              return _getGridItems()[index];
            },
          ),
        );
      },
    );
  }

  List<Widget> _getGridItems() {
    return [
      if (_hasConflictAlert)
        ExpandableAlertCard(
          title: 'Critical Code Conflict',
          message: 'Potential conflict detected in auth-service.dart with architectural decision made 2 weeks ago regarding JWT implementation strategy.',
          severity: AlertSeverity.critical,
          onDismiss: () => setState(() => _hasConflictAlert = false),
        ),
      ProjectPulseCard(client: widget.client, repository: 'flutter/flutter'),
      HotspotsCard(client: widget.client, repository: 'flutter/flutter'),
      TeamCollaborationCard(client: widget.client, repository: 'flutter/flutter'),
      _buildQuickActionsCard(),
      _buildRecentQueriesCard(),
      if (_hasDebtAlert)
        ExpandableAlertCard(
          title: 'High Architectural Debt',
          message: 'Technical debt score exceeded threshold (65/100). Immediate review and refactoring recommended for auth module and API layer.',
          severity: AlertSeverity.warning,
          onDismiss: () => setState(() => _hasDebtAlert = false),
        ),
      _buildArchitecturalDebtCard(),
      _buildDataSourcesCard(),
    ];
  }

  Widget _buildQuickActionsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Quick Actions',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildActionListItem('Generate Report'),
            _buildActionListItem('View Evolution'),
            _buildActionListItem('Search Knowledge'),
          ],
        ),
      ),
    );
  }

  Widget _buildActionListItem(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        onTap: () {},
        child: Text(title, style: const TextStyle(fontSize: 14)),
      ),
    );
  }

  Widget _buildRecentQueriesCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Queries',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            _buildQueryItem('How does auth-service work?'),
            _buildQueryItem('Database schema changes last month'),
            _buildQueryItem('API design decisions'),
          ],
        ),
      ),
    );
  }

  Widget _buildQueryItem(String query) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Text(
        query,
        style: const TextStyle(fontSize: 14),
      ),
    );
  }

  Widget _buildArchitecturalDebtCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Architectural Debt',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 20),
            Container(
              height: 10,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(5),
              ),
              child: FractionallySizedBox(
                widthFactor: 0.65,
                alignment: Alignment.centerLeft,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF9800),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Debt Score: 65/100',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            const Text(
              'Top Issues:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('High complexity in auth module', style: TextStyle(fontSize: 14)),
            const SizedBox(height: 4),
            const Text('Frequent changes to API layer', style: TextStyle(fontSize: 14)),
            const SizedBox(height: 4),
            const Text('Insufficient test coverage in core services', style: TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildDataSourcesCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Data Sources',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            _buildDataSourceItem('GitHub Archive', 'Active', const Color(0xFF4CAF50)),
            _buildDataSourceItem('Stack Overflow', 'Syncing', const Color(0xFFFF9800)),
            _buildDataSourceItem('Email Decisions', 'Ready', const Color(0xFF2196F3)),
          ],
        ),
      ),
    );
  }

  Widget _buildDataSourceItem(String title, String status, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 14)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              status,
              style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}