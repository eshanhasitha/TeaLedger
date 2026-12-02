import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_providers.dart';
import '../../features/collector/dashboard/collector_dashboard_screen.dart';
import '../../features/farmer/dashboard/farmer_dashboard_screen.dart';
import 'dashboard_bottom_nav.dart';
import 'dashboard_header.dart';

class FarmerShellScaffold extends ConsumerWidget {
  const FarmerShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be implemented in an upcoming day.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final fullName = auth.user?.fullName ?? 'Farmer';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F7),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DashboardHeader(
              roleLabel: 'Farmer Portal',
              fullName: fullName,
              onNotifications: () => _showComingSoon(context, 'Notifications'),
              onProfile: () => context.push('/farmer/profile'),
              onLogout: () async {
                await ref.read(authControllerProvider).logout();
                if (context.mounted) {
                  context.go('/login');
                }
              },
            ),
            Expanded(
              child: navigationShell,
            ),
          ],
        ),
      ),
      bottomNavigationBar: DashboardBottomNav(
        items: FarmerDashboardScreen.navItems,
        selectedIndex: navigationShell.currentIndex,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}

class CollectorShellScaffold extends ConsumerWidget {
  const CollectorShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be implemented in an upcoming day.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final fullName = auth.user?.fullName ?? 'Collector';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F7),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DashboardHeader(
              roleLabel: 'Collector Portal',
              fullName: fullName,
              onNotifications: () => _showComingSoon(context, 'Notifications'),
              onProfile: () => context.push('/collector/profile'),
              onLogout: () async {
                await ref.read(authControllerProvider).logout();
                if (context.mounted) {
                  context.go('/login');
                }
              },
            ),
            Expanded(
              child: navigationShell,
            ),
          ],
        ),
      ),
      bottomNavigationBar: DashboardBottomNav(
        items: CollectorDashboardScreen.navItems,
        selectedIndex: navigationShell.currentIndex,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
