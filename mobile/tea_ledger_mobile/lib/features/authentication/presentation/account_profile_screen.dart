import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_providers.dart';
import '../../../../shared/widgets/tea_ledger_confirm_dialog.dart';
import 'account_profile_controller.dart';

class AccountProfileScreen extends ConsumerStatefulWidget {
  const AccountProfileScreen({
    super.key,
    required this.expectedRole,
    required this.title,
  });

  final String expectedRole;
  final String title;

  @override
  ConsumerState<AccountProfileScreen> createState() =>
      _AccountProfileScreenState();
}

class _AccountProfileScreenState extends ConsumerState<AccountProfileScreen> {
  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref.read(accountProfileControllerProvider).loadProfile();
    });
  }

  Future<void> _logout() async {
    final confirmed = await showTeaLedgerConfirmDialog(
      context: context,
      title: 'Log out?',
      message: 'Are you sure you want to log out?',
      confirmLabel: 'Log out',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    await ref.read(authControllerProvider).logout();

    if (!mounted) return;

    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(accountProfileControllerProvider);
    final profile = controller.profile;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F7),
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF17231A),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh profile',
            onPressed: controller.isLoading
                ? null
                : () => controller.loadProfile(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            if (controller.isLoading && profile == null) {
              return const Center(child: CircularProgressIndicator());
            }

            if (controller.errorMessage != null && profile == null) {
              return _buildError(controller.errorMessage!);
            }

            if (profile == null) {
              return _buildError('Profile information is unavailable.');
            }

            if (profile.role != widget.expectedRole) {
              return _buildError(
                'This profile does not belong to the signed-in role.',
              );
            }

            return RefreshIndicator(
              onRefresh: controller.loadProfile,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  _buildIdentityCard(profile.fullName, profile.role),
                  const SizedBox(height: 18),

                  _buildSectionTitle('ACCOUNT INFORMATION'),
                  const SizedBox(height: 10),

                  _ProfileItem(
                    icon: Icons.person_outline,
                    label: 'Full name',
                    value: profile.fullName,
                  ),
                  _ProfileItem(
                    icon: Icons.phone_outlined,
                    label: 'Phone number',
                    value: profile.phoneNumber,
                  ),
                  _ProfileItem(
                    icon: Icons.badge_outlined,
                    label: 'Account role',
                    value: profile.role,
                  ),

                  if (profile.role == 'Farmer') ...[
                    _ProfileItem(
                      icon: Icons.eco_outlined,
                      label: 'Farmer code',
                      value: profile.farmerCode ?? 'Not available',
                    ),
                  ],

                  if (profile.role == 'Collector') ...[
                    _ProfileItem(
                      icon: Icons.agriculture_outlined,
                      label: 'Collector code',
                      value: profile.collectorCode ?? 'Not available',
                    ),
                  ],

                  _ProfileItem(
                    icon: Icons.verified_user_outlined,
                    label: 'Account status',
                    value: profile.isActive ? 'Active' : 'Inactive',
                    valueColor: profile.isActive
                        ? const Color(0xFF28683A)
                        : Colors.red,
                  ),

                  const SizedBox(height: 22),

                  _buildSectionTitle('SECURITY'),
                  const SizedBox(height: 10),

                  Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: const Icon(
                        Icons.lock_outline,
                        color: Color(0xFF28683A),
                      ),
                      title: const Text('Change password'),
                      subtitle: const Text('Update your account password'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        context.push('/account/change-password');
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                        side: BorderSide(color: Colors.red.shade200),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIdentityCard(String fullName, String role) {
    final initials = fullName.trim().isEmpty
        ? 'TL'
        : fullName.trim().split(RegExp(r'\s+')).length > 1
        ? '${fullName.trim().split(RegExp(r'\s+')).first[0]}'
              '${fullName.trim().split(RegExp(r'\s+')).last[0]}'
        : fullName.trim()[0];

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F2E8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: Colors.white,
            child: Text(
              initials.toUpperCase(),
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: Color(0xFF28683A),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF17231A),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '$role Account',
            style: const TextStyle(color: Color(0xFF526653)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 11,
        letterSpacing: 1,
        fontWeight: FontWeight.w800,
        color: Color(0xFF758075),
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 42),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                ref.read(accountProfileControllerProvider).loadProfile();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileItem extends StatelessWidget {
  const _ProfileItem({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF28683A)),
        title: Text(
          label,
          style: const TextStyle(fontSize: 12, color: Color(0xFF758075)),
        ),
        subtitle: Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: valueColor ?? const Color(0xFF17231A),
          ),
        ),
      ),
    );
  }
}
