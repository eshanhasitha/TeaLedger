import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/localization/app_strings.dart';
import '../../features/collector/dashboard/collector_dashboard_screen.dart';
import '../../features/collector/collections/collection_review_provider.dart';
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
    this.isRecordCollection = false,
    this.isMonthlyTeaPrice = false,
    this.isCollectionRequests = false,
    this.isRequestDetails = false,
    this.isFarmerProfile = false,
    this.isFarmerDeduction = false,
  });

  final StatefulNavigationShell navigationShell;

  final bool isRecordCollection;
  final bool isMonthlyTeaPrice;
  final bool isCollectionRequests;
  final bool isRequestDetails;
  final bool isFarmerProfile;
  final bool isFarmerDeduction;

  // Position of the Settlement tab in CollectorDashboardScreen.navItems.
  static const _settlementIndex = 3;
  static const _farmersIndex = 1;

  static const navy = Color(0xFF193358);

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
    final isVerifyingCollection = isRecordCollection
        ? ref.watch(collectionReviewProvider)
        : false;

    // Monthly Tea Price belongs to Settlement, even when it is opened from
    // the Today dashboard. Collection requests always belong to Today.
    final selectedIndex = isCollectionRequests || isRequestDetails
        ? 0
        : isMonthlyTeaPrice
        ? _settlementIndex
        : isFarmerProfile || isFarmerDeduction
        ? _farmersIndex
        : navigationShell.currentIndex;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      body: SafeArea(
        bottom: false,

        child: Column(
          children: [
            if (isRequestDetails)
              _buildPageHeader(
                context,
                fullName,
                title: 'Request Details',
                fallbackRoute: '/collector/requests',
              )
            else if (isCollectionRequests)
              _buildPageHeader(
                context,
                fullName,
                title: 'Collection Requests',
                fallbackRoute: '/collector',
              )
            else if (isRecordCollection)
              _buildPageHeader(
                context,
                fullName,
                title: isVerifyingCollection
                    ? 'Verify Collection'
                    : 'Record Collection',
                fallbackRoute: '/collector',
              )
            else if (isMonthlyTeaPrice)
              _buildPageHeader(
                context,
                fullName,
                title: 'Monthly Tea Price',
                fallbackRoute: '/collector/settlement',
              )
            else if (isFarmerDeduction)
              _buildPageHeader(
                context,
                fullName,
                title: 'Add Deduction',
                fallbackRoute: '/collector/farmers',
              )
            else if (isFarmerProfile)
              _buildPageHeader(
                context,
                fullName,
                title: 'Farmer Profile',
                fallbackRoute: '/collector/farmers',
              )
            else
              DashboardHeader(
                roleLabel: 'COLLECTOR PORTAL',

                fullName: fullName,

                primaryColor: navy,

                avatarBackgroundColor: const Color(0xFFD8E4FC),

                onNotifications: () =>
                    _showComingSoon(context, 'Notifications'),

                onSyncStatus: () => context.push('/collector/sync-status'),

                onProfile: () => context.push('/collector/profile'),
              ),

            const OfflineSyncBanner(),

            Expanded(child: navigationShell),
          ],
        ),
      ),

      bottomNavigationBar: DashboardBottomNav(
        items: CollectorDashboardScreen.navItems,

        selectedIndex: selectedIndex,

        activeColor: navy,

        inactiveColor: const Color(0xFF8C95A1),

        selectedBackgroundColor: const Color(0xFFE8EDF9),

        itemRadius: 12,

        onTap: (index) async {
          if (selectedIndex != navigationShell.currentIndex) {
            // Close the pushed page first so the origin tab does not keep it.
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

  Widget _buildPageHeader(
    BuildContext context,
    String fullName, {
    required String title,
    required String fallbackRoute,
  }) {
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
                context.go(fallbackRoute);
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
              AppStrings.of(context, title),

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

          IconButton(
            tooltip: 'Sync status',
            onPressed: () => context.push('/collector/sync-status'),
            icon: const Icon(Icons.sync_rounded, color: navy, size: 22),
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
}
