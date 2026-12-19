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
    this.isTeaReady = false,
    this.isNotifications = false,
  });

  final StatefulNavigationShell navigationShell;

  final bool isTeaReady;
  final bool isNotifications;

  void _showNotifications(BuildContext context) {
    if (isNotifications) return;

    context.push('/farmer/notifications');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    final fullName = auth.user?.fullName ?? 'Farmer';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      body: SafeArea(
        bottom: false,

        child: Column(
          children: [
            if (isTeaReady || isNotifications)
              _buildFarmerPageHeader(
                context,
                fullName,
                isNotifications ? 'Notifications' : 'Tea Ready',
              )
            else
              DashboardHeader(
                roleLabel: 'Farmer Portal',

                fullName: fullName,

                onNotifications: () => _showNotifications(context),

                onProfile: () => context.push('/farmer/profile'),
              ),

            Expanded(child: navigationShell),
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

  Widget _buildFarmerPageHeader(
    BuildContext context,
    String fullName,
    String title,
  ) {
    const navy = Color(0xFF193458);

    final names = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((name) => name.isNotEmpty)
        .toList();

    final initials = names.isEmpty
        ? 'F'
        : names.length == 1
        ? names.first[0].toUpperCase()
        : '${names.first[0]}${names.last[0]}'.toUpperCase();

    return Container(
      height: 60,

      padding: const EdgeInsets.only(left: 4, right: 16),

      decoration: const BoxDecoration(
        color: Colors.white,

        border: Border(bottom: BorderSide(color: Color(0xFFE1E5E9))),
      ),

      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',

            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/farmer');
              }
            },

            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: navy,
            ),
          ),

          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: navy,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          IconButton(
            tooltip: 'Notifications',

            onPressed: () => _showNotifications(context),

            icon: const Icon(
              Icons.notifications_none_rounded,
              color: navy,
              size: 23,
            ),
          ),

          InkWell(
            borderRadius: BorderRadius.circular(30),

            onTap: () => context.push('/farmer/profile'),

            child: CircleAvatar(
              radius: 16,

              backgroundColor: const Color(0xFFD9E5FC),

              child: Text(
                initials,

                style: const TextStyle(
                  color: navy,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CollectorShellScaffold extends ConsumerWidget {
  const CollectorShellScaffold({super.key, required this.navigationShell});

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
            ),
            Expanded(child: navigationShell),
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
