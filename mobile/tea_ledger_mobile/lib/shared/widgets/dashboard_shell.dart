import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/localization/app_strings.dart';
import '../../features/collector/dashboard/collector_dashboard_screen.dart';
import '../../features/farmer/dashboard/farmer_dashboard_screen.dart';
import 'dashboard_bottom_nav.dart';
import 'dashboard_header.dart';
import 'offline_sync_banner.dart';

class FarmerShellScaffold extends ConsumerWidget {
  const FarmerShellScaffold({
    super.key,
    required this.navigationShell,
    this.isTeaReady = false,
    this.isNotifications = false,
    this.isProfile = false,
    this.isMyRequests = false,
    this.isCollectionDetail = false,
    this.isTeaPrice = false,
  });

  final StatefulNavigationShell navigationShell;

  final bool isTeaReady;
  final bool isNotifications;
  final bool isProfile;
  final bool isMyRequests;
  final bool isCollectionDetail;
  final bool isTeaPrice;

  void _showNotifications(BuildContext context) {
    if (isNotifications) return;

    context.push('/farmer/notifications');
  }

  void _showProfile(BuildContext context) {
    if (isProfile) return;

    context.push('/farmer/profile');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    final fullName = auth.user?.fullName ?? 'Farmer';

    // A profile pushed from another tab keeps that tab's back stack.
    final selectedIndex =
        (isProfile || isMyRequests || isCollectionDetail || isTeaPrice)
        ? 0
        : navigationShell.currentIndex;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      body: SafeArea(
        bottom: false,

        child: Column(
          children: [
            if (isTeaReady ||
                isNotifications ||
                isProfile ||
                isMyRequests ||
                isCollectionDetail ||
                isTeaPrice)
              _buildFarmerPageHeader(
                context,

                fullName,

                AppStrings.of(
                  context,

                  isTeaPrice
                      ? 'Tea Price'
                      : isCollectionDetail
                      ? 'Collection Detail'
                      : isMyRequests
                      ? 'My Requests'
                      : isProfile
                      ? 'Profile'
                      : isNotifications
                      ? 'Notifications'
                      : 'Tea Ready',
                ),
              )
            else
              DashboardHeader(
                roleLabel: 'Farmer Portal',

                fullName: fullName,

                onNotifications: () => _showNotifications(context),

                onProfile: () => _showProfile(context),
              ),

            Expanded(child: navigationShell),
          ],
        ),
      ),

      bottomNavigationBar: DashboardBottomNav(
        items: FarmerDashboardScreen.navItems,

        selectedIndex: selectedIndex,

        onTap: (index) async {
          if (selectedIndex != navigationShell.currentIndex) {
            // Let the shell save the origin tab without Profile before leaving.
            context.pop();
            if (index == navigationShell.currentIndex) return;

            await WidgetsBinding.instance.endOfFrame;
            if (!context.mounted) return;
          }

          navigationShell.goBranch(
            index,
            initialLocation: index == selectedIndex,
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
            tooltip: AppStrings.of(context, 'Back'),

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
            tooltip: AppStrings.of(context, 'Notifications'),

            onPressed: () => _showNotifications(context),

            icon: const Icon(
              Icons.notifications_none_rounded,
              color: navy,
              size: 23,
            ),
          ),

          InkWell(
            borderRadius: BorderRadius.circular(30),

            onTap: () => _showProfile(context),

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
  const CollectorShellScaffold({
    super.key,
    required this.navigationShell,
<<<<<<< HEAD
<<<<<<< HEAD
    this.isRecordCollection = false,
=======
<<<<<<< Updated upstream
=======
    this.isRecordCollection = false,
    this.isMonthlyTeaPrice = false,
>>>>>>> Stashed changes
>>>>>>> c2c0af4 (feat(tea-price): integrate navigation and validate saving)
=======
    this.isMonthlyTeaPrice = false,
>>>>>>> 70556d9 (fix(mobile): resolve router and collector shell conflicts)
  });

  final StatefulNavigationShell navigationShell;

<<<<<<< HEAD
<<<<<<< HEAD
  final bool isRecordCollection;

  static const navy = Color(0xFF193358);

=======
<<<<<<< Updated upstream
=======
  final bool isRecordCollection;
=======
>>>>>>> 70556d9 (fix(mobile): resolve router and collector shell conflicts)
  final bool isMonthlyTeaPrice;

  static const navy = Color(0xFF193358);

<<<<<<< HEAD
>>>>>>> Stashed changes
>>>>>>> c2c0af4 (feat(tea-price): integrate navigation and validate saving)
=======
  String _initials(String fullName) {
    final names = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((name) => name.isNotEmpty)
        .toList();
    if (names.isEmpty) return 'C';
    if (names.length == 1) return names.first[0].toUpperCase();
    return '${names.first[0]}${names.last[0]}'.toUpperCase();
  }

>>>>>>> 70556d9 (fix(mobile): resolve router and collector shell conflicts)
  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature will be implemented in an upcoming day.'),
      ),
    );
  }

  String _initials(String fullName) {
    final names = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((name) => name.isNotEmpty)
        .toList();

    if (names.isEmpty) return 'C';

    if (names.length == 1) {
      return names.first[0].toUpperCase();
    }

    return (names.first[0] + names.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    final fullName = auth.user?.fullName ?? 'Collector';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      body: SafeArea(
        bottom: false,

        child: Column(
          children: [
<<<<<<< HEAD
<<<<<<< HEAD
            if (isRecordCollection)
=======
<<<<<<< Updated upstream
            DashboardHeader(
              roleLabel: 'COLLECTOR PORTAL',
              fullName: fullName,
              primaryColor: const Color(0xFF193358),
              avatarBackgroundColor: const Color(0xFFD8E4FC),
              onNotifications: () =>
                  _showComingSoon(context, 'Notifications'),
              onProfile: () => context.push('/collector/profile'),
            ),
=======
            if (isRecordCollection || isMonthlyTeaPrice)
>>>>>>> c2c0af4 (feat(tea-price): integrate navigation and validate saving)
              _buildRecordCollectionHeader(context, fullName)
=======
            if (isMonthlyTeaPrice)
              _buildMonthlyTeaPriceHeader(context, fullName)
>>>>>>> 70556d9 (fix(mobile): resolve router and collector shell conflicts)
            else
              DashboardHeader(
                roleLabel: 'COLLECTOR PORTAL',

                fullName: fullName,

                primaryColor: navy,

                avatarBackgroundColor: const Color(0xFFD8E4FC),

                onNotifications: () =>
                    _showComingSoon(context, 'Notifications'),

                onProfile: () => context.push('/collector/profile'),
              ),

<<<<<<< HEAD
            const OfflineSyncBanner(),

<<<<<<< HEAD
=======
>>>>>>> Stashed changes
>>>>>>> c2c0af4 (feat(tea-price): integrate navigation and validate saving)
=======
>>>>>>> 70556d9 (fix(mobile): resolve router and collector shell conflicts)
            Expanded(child: navigationShell),
          ],
        ),
      ),

      bottomNavigationBar: DashboardBottomNav(
        items: CollectorDashboardScreen.navItems,

        selectedIndex: navigationShell.currentIndex,

        activeColor: navy,

        inactiveColor: const Color(0xFF8C95A1),

        selectedBackgroundColor: const Color(0xFFE8EDF9),

        itemRadius: 12,

        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
<<<<<<< HEAD
<<<<<<< HEAD
=======
<<<<<<< Updated upstream
=======
>>>>>>> c2c0af4 (feat(tea-price): integrate navigation and validate saving)
=======
>>>>>>> 70556d9 (fix(mobile): resolve router and collector shell conflicts)

  Widget _buildMonthlyTeaPriceHeader(BuildContext context, String fullName) {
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
<<<<<<< HEAD
<<<<<<< HEAD
                context.go('/collector');
=======
                context.go(
                  isMonthlyTeaPrice ? '/collector/settlement' : '/collector',
                );
>>>>>>> c2c0af4 (feat(tea-price): integrate navigation and validate saving)
=======
                context.go('/collector/settlement');
>>>>>>> 70556d9 (fix(mobile): resolve router and collector shell conflicts)
              }
            },

            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: navy,
              size: 18,
            ),
          ),

          Expanded(
            child: Text(
<<<<<<< HEAD
<<<<<<< HEAD
              AppStrings.of(context, 'Record Collection'),
=======
              AppStrings.of(
                context,
                isMonthlyTeaPrice ? 'Monthly Tea Price' : 'Record Collection',
              ),
>>>>>>> c2c0af4 (feat(tea-price): integrate navigation and validate saving)
=======
              AppStrings.of(context, 'Monthly Tea Price'),
>>>>>>> 70556d9 (fix(mobile): resolve router and collector shell conflicts)

              style: const TextStyle(
                color: navy,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          IconButton(
            tooltip: 'Notifications',

            onPressed: () => _showComingSoon(context, 'Notifications'),

            icon: const Icon(
              Icons.notifications_none_rounded,
              color: navy,
              size: 23,
            ),
          ),

          InkWell(
            borderRadius: BorderRadius.circular(30),

            onTap: () => context.push('/collector/profile'),

            child: CircleAvatar(
              radius: 16,

              backgroundColor: const Color(0xFFD8E4FC),

              child: Text(
                _initials(fullName),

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
<<<<<<< HEAD
<<<<<<< HEAD
=======
>>>>>>> Stashed changes
>>>>>>> c2c0af4 (feat(tea-price): integrate navigation and validate saving)
=======
>>>>>>> 70556d9 (fix(mobile): resolve router and collector shell conflicts)
}
