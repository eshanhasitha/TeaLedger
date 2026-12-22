import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/localization/locale_controller.dart';

import '../../authentication/data/auth_models.dart';

import 'farmer_profile_provider.dart';

class FarmerProfileScreen extends ConsumerStatefulWidget {
  const FarmerProfileScreen({super.key});

  @override
  ConsumerState<FarmerProfileScreen> createState() =>
      _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends ConsumerState<FarmerProfileScreen> {
  static const navy = Color(0xFF193458);
  static const dark = Color(0xFF20252A);
  static const secondary = Color(0xFF737B85);
  static const green = Color(0xFF19764C);
  static const red = Color(0xFFB42318);
  static const border = Color(0xFFE1E5E9);
  static const background = Color(0xFFF5F7FA);

  bool _savingLanguage = false;
  bool _loggingOut = false;

  String tr(String text) => AppStrings.of(context, text);

  Future<void> _refresh() async {
    try {
      ref.invalidate(farmerProfileProvider);
      await ref.read(farmerProfileProvider.future);
    } catch (_) {
      // The provider displays the error state.
    }
  }

  Future<void> _changeLanguage(String languageCode) async {
    if (_savingLanguage) return;

    if (ref.read(localeControllerProvider).languageCode == languageCode) {
      return;
    }

    setState(() => _savingLanguage = true);

    try {
      await ref
          .read(localeControllerProvider.notifier)
          .setLanguage(languageCode);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Unable to save language.'))));
    } finally {
      if (mounted) {
        setState(() => _savingLanguage = false);
      }
    }
  }

  Future<void> _logout() async {
    if (_loggingOut) return;

    setState(() => _loggingOut = true);

    try {
      final confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) {
          return AlertDialog(
            title: Text(tr('Log out')),

            content: Text(tr('Are you sure you want to log out?')),

            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),

                child: Text(tr('Cancel')),
              ),

              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),

                style: TextButton.styleFrom(foregroundColor: red),

                child: Text(tr('Log out')),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;

      await ref.read(authControllerProvider).logout();

      // Existing GoRouter authentication redirect
      // returns the user to /login.
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Unable to log out.'))));
    } finally {
      if (mounted) {
        setState(() => _loggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(farmerProfileProvider);

    final locale = ref.watch(localeControllerProvider);

    return ColoredBox(
      color: background,

      child: RefreshIndicator(
        color: navy,

        onRefresh: _refresh,

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

          children: [
            profile.when(
              loading: () => _card(
                child: Column(
                  children: [
                    const CircularProgressIndicator(color: navy),

                    const SizedBox(height: 12),

                    Text(tr('Loading profile...')),
                  ],
                ),
              ),

              error: (error, stackTrace) => _card(
                child: Column(
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      color: secondary,
                      size: 36,
                    ),

                    const SizedBox(height: 12),

                    Text(
                      tr('Unable to load profile.'),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 8),

                    TextButton.icon(
                      onPressed: _refresh,

                      icon: const Icon(Icons.refresh),

                      label: Text(tr('Try again')),
                    ),
                  ],
                ),
              ),

              data: (user) => Column(
                children: [
                  _buildIdentityCard(user),

                  const SizedBox(height: 12),

                  _buildInformationCard(user),
                ],
              ),
            ),

            const SizedBox(height: 12),

            _buildLanguageCard(locale.languageCode),

            const SizedBox(height: 12),

            _buildChangePasswordCard(),

            const SizedBox(height: 12),

            _buildRecoveryCodesCard(),

            const SizedBox(height: 12),

            _buildLogoutCard(),
          ],
        ),
      ),
    );
  }

  Widget _card({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      width: double.infinity,

      padding: padding,

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: border),
      ),

      child: child,
    );
  }

  Widget _buildIdentityCard(UserProfile profile) {
    final active = profile.isFarmerActive;

    final code = profile.farmerCode?.trim();

    final displayCode = code == null || code.isEmpty
        ? tr('Not available')
        : code.startsWith('#')
        ? code
        : '#$code';

    return _card(
      padding: const EdgeInsets.all(18),

      child: Row(
        children: [
          CircleAvatar(
            radius: 32,

            backgroundColor: const Color(0xFFD9E5FC),

            child: Text(
              profile.initials,

              style: const TextStyle(
                color: navy,
                fontSize: 23,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  profile.fullName,

                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: dark,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  '${tr('Farmer ID')} $displayCode',

                  style: const TextStyle(fontSize: 12, color: secondary),
                ),

                const SizedBox(height: 5),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),

                  decoration: BoxDecoration(
                    color: active
                        ? const Color(0xFFDDF2E8)
                        : const Color(0xFFFDE8E7),

                    borderRadius: BorderRadius.circular(20),
                  ),

                  child: Text(
                    tr(active ? 'Active' : 'Inactive'),

                    style: TextStyle(
                      fontSize: 11,

                      color: active ? green : red,

                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInformationCard(UserProfile profile) {
    return _card(
      child: Column(
        children: [
          _informationRow(tr('Phone'), _formatPhone(profile.phoneNumber)),

          const SizedBox(height: 10),

          _informationRow(tr('Address'), _valueOrFallback(profile.address)),

          const SizedBox(height: 10),

          _informationRow(
            tr('Land'),
            profile.teaLandSize == null
                ? tr('Not available')
                : '${NumberFormat('0.##').format(profile.teaLandSize)} ${tr('acres')}',
          ),

          const SizedBox(height: 10),

          _informationRow(
            tr('My collector'),
            _valueOrFallback(
              profile.assignedCollectorName,
              fallback: 'Not assigned',
            ),
          ),
        ],
      ),
    );
  }

  Widget _informationRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Expanded(
          flex: 2,

          child: Text(
            label,

            style: const TextStyle(fontSize: 13, color: secondary),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          flex: 3,

          child: Text(
            value,

            textAlign: TextAlign.right,

            style: const TextStyle(
              fontSize: 14,
              color: dark,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLanguageCard(String selectedLanguage) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            tr('Language'),

            style: const TextStyle(
              fontSize: 14,
              color: dark,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 10),

          _languageOption(
            label: 'English',
            languageCode: 'en',
            selectedLanguage: selectedLanguage,
          ),

          const SizedBox(height: 10),

          _languageOption(
            label: 'Sinhala',
            languageCode: 'si',
            selectedLanguage: selectedLanguage,
          ),
        ],
      ),
    );
  }

  Widget _languageOption({
    required String label,
    required String languageCode,
    required String selectedLanguage,
  }) {
    final selected = languageCode == selectedLanguage;

    return Semantics(
      button: true,
      selected: selected,

      child: Material(
        color: selected ? const Color(0xFFE8EDF9) : Colors.white,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),

          side: BorderSide(color: selected ? navy : border),
        ),

        child: InkWell(
          borderRadius: BorderRadius.circular(10),

          onTap: _savingLanguage ? null : () => _changeLanguage(languageCode),

          child: Container(
            constraints: const BoxConstraints(minHeight: 44),

            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),

            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,

                    style: TextStyle(
                      fontSize: 14,

                      color: selected ? navy : dark,

                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),

                if (selected)
                  const Icon(Icons.check_rounded, color: navy, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChangePasswordCard() {
    return Material(
      color: Colors.white,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: border),
      ),

      child: ListTile(
        leading: const Icon(Icons.lock_outline_rounded, color: navy, size: 21),

        title: Text(
          tr('Change password'),

          style: const TextStyle(
            fontSize: 14,
            color: dark,
            fontWeight: FontWeight.w500,
          ),
        ),

        trailing: const Icon(Icons.chevron_right_rounded, color: secondary),

        onTap: _loggingOut
            ? null
            : () => context.push('/account/change-password'),
      ),
    );
  }

  Widget _buildRecoveryCodesCard() {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: border),
      ),
      child: ListTile(
        leading: const Icon(Icons.security_outlined, color: Color(0xFF193358)),
        title: const Text('Recovery Codes'),
        subtitle: const Text('Set up free password recovery'),
        trailing: const Icon(Icons.chevron_right),
        onTap: _loggingOut
            ? null
            : () => context.push(
                '/account/recovery-codes',
                extra: ref.read(localeControllerProvider).languageCode == 'si',
              ),
      ),
    );
  }

  Widget _buildLogoutCard() {
    return SizedBox(
      width: double.infinity,

      child: OutlinedButton.icon(
        onPressed: _loggingOut ? null : _logout,

        icon: _loggingOut
            ? const SizedBox(
                width: 16,
                height: 16,

                child: CircularProgressIndicator(strokeWidth: 2, color: red),
              )
            : const Icon(Icons.logout_rounded, size: 20),

        label: Text(
          tr('Log out'),

          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),

        style: OutlinedButton.styleFrom(
          foregroundColor: red,

          backgroundColor: Colors.white,

          minimumSize: const Size(0, 48),

          side: const BorderSide(color: border),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  String _valueOrFallback(String? value, {String fallback = 'Not available'}) {
    if (value == null || value.trim().isEmpty) {
      return tr(fallback);
    }

    return value;
  }

  String _formatPhone(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.length == 10 && digits.startsWith('0')) {
      return '${digits.substring(0, 3)} '
          '${digits.substring(3, 6)} '
          '${digits.substring(6)}';
    }

    return _valueOrFallback(value);
  }
}
