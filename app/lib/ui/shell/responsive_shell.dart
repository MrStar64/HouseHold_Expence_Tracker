import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/cycle_providers.dart';
import '../../providers/sync_provider.dart';
import '../analytics/analytics_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../dashboard/new_cycle_dialog.dart';
import '../expenses/expenses_screen.dart';
import '../expenses/quick_expense_sheet.dart';
import '../settings/settings_screen.dart';

class ResponsiveShell extends ConsumerStatefulWidget {
  const ResponsiveShell({super.key});

  @override
  ConsumerState<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends ConsumerState<ResponsiveShell> {
  int _selectedIndex = 0;

  static const _destinations = [
    (
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
    ),
    (
      label: 'Expenses',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
    ),
    (
      label: 'Analytics',
      icon: Icons.pie_chart_outline,
      selectedIcon: Icons.pie_chart,
    ),
    (
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
    ),
  ];

  static const _screens = [
    DashboardScreen(),
    ExpensesScreen(),
    AnalyticsScreen(),
    SettingsScreen(),
  ];

  void _onFabPressed() {
    final activeCycle = ref.read(activeCycleProvider).valueOrNull;
    if (activeCycle == null) {
      showNewCycleDialog(context, ref);
    } else {
      showQuickExpenseSheet(context: context, cycleId: activeCycle.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 800;
    final syncState = ref.watch(syncControllerProvider);
    final activeCycle = ref.watch(activeCycleProvider).valueOrNull;

    final appBar = AppBar(
      title: Text(_destinations[_selectedIndex].label),
      actions: [
        _SyncStatusBadge(
          state: syncState,
          onTap: () => ref.read(syncControllerProvider.notifier).syncNow(),
        ),
        const SizedBox(width: 12),
      ],
    );

    if (isWide) {
      return Scaffold(
        appBar: appBar,
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: FloatingActionButton.extended(
                  onPressed: _onFabPressed,
                  icon: const Icon(Icons.add),
                  label: Text(activeCycle == null ? 'New Cycle' : 'Add Expense'),
                ),
              ),
              destinations: _destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: _screens[_selectedIndex]),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: _screens[_selectedIndex],
      floatingActionButton: FloatingActionButton(
        onPressed: _onFabPressed,
        tooltip: activeCycle == null ? 'Start New Cycle' : 'Add Expense',
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: _destinations
            .map(
              (d) => NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: d.label,
              ),
            )
            .toList(),
      ),
    );
  }
}

class _SyncStatusBadge extends StatelessWidget {
  const _SyncStatusBadge({
    required this.state,
    required this.onTap,
  });

  final SyncStatusInfo state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, icon, color) = switch (state.badge) {
      SyncBadgeState.synced => (
          'Synced',
          Icons.cloud_done_outlined,
          Colors.green,
        ),
      SyncBadgeState.pending => (
          'Pending (${state.pendingCount})',
          Icons.cloud_upload_outlined,
          Colors.orange,
        ),
      SyncBadgeState.offline => (
          'Offline',
          Icons.cloud_off_outlined,
          scheme.error,
        ),
      SyncBadgeState.syncing => (
          'Syncing...',
          Icons.sync,
          scheme.primary,
        ),
    };

    return ActionChip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label),
      onPressed: state.badge == SyncBadgeState.syncing ? null : onTap,
    );
  }
}
