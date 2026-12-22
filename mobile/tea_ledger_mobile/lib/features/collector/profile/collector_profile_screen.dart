import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_providers.dart';
import '../../../../shared/widgets/tea_ledger_confirm_dialog.dart';
import 'collector_profile_model.dart';
import 'collector_profile_repository.dart';

class CollectorProfileScreen extends ConsumerStatefulWidget {
  const CollectorProfileScreen({super.key});

  @override
  ConsumerState<CollectorProfileScreen> createState() =>
      _CollectorProfileScreenState();
}

class _CollectorProfileScreenState
    extends ConsumerState<CollectorProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _areaController = TextEditingController();

  late final CollectorProfileRepository _repository;

  CollectorProfile? _profile;
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _repository = CollectorProfileRepository(ref.read(apiClientProvider));

    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _repository.getMyProfile();

      if (!mounted) return;

      _profile = result;
      _fillForm(result);

      setState(() {
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = _repository.getErrorMessage(error);
        _isLoading = false;
      });
    }
  }

  void _fillForm(CollectorProfile profile) {
    _nameController.text = profile.fullName;
    _phoneController.text = profile.phoneNumber;
    _areaController.text = profile.area ?? '';
  }

  void _startEditing() {
    if (_profile == null) return;

    _fillForm(_profile!);

    setState(() {
      _isEditing = true;
      _errorMessage = null;
    });
  }

  void _cancelEditing() {
    if (_profile != null) {
      _fillForm(_profile!);
    }

    setState(() {
      _isEditing = false;
      _errorMessage = null;
    });
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final updated = await _repository.updateMyProfile(
        fullName: _nameController.text,
        phoneNumber: _phoneController.text,
        area: _areaController.text.trim().isEmpty
            ? null
            : _areaController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _profile = updated;
        _isEditing = false;
        _isSaving = false;
      });

      _fillForm(updated);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Collector profile updated successfully.'),
          backgroundColor: Color(0xFF28683A),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = _repository.getErrorMessage(error);
        _isSaving = false;
      });
    }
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
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F7),
      appBar: AppBar(
        title: const Text('Collector Profile'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF17231A),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh profile',
            onPressed: _isLoading || _isSaving ? null : _loadProfile,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _profile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_profile == null) {
      return _buildErrorView(
        _errorMessage ?? 'Collector profile is unavailable.',
      );
    }

    final profile = _profile!;

    return RefreshIndicator(
      onRefresh: _loadProfile,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _buildIdentityCard(profile),
          const SizedBox(height: 18),

          _buildSummaryCard(profile),
          const SizedBox(height: 22),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _sectionTitle('PROFILE INFORMATION'),
              if (!_isEditing)
                TextButton.icon(
                  onPressed: _startEditing,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit'),
                ),
            ],
          ),
          const SizedBox(height: 10),

          if (_errorMessage != null) _buildInlineError(_errorMessage!),

          if (_isEditing) _buildEditForm() else _buildProfileDetails(profile),

          const SizedBox(height: 22),

          _sectionTitle('SECURITY'),
          const SizedBox(height: 10),

          Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(Icons.lock_outline, color: Color(0xFF28683A)),
              title: const Text('Change password'),
              subtitle: const Text('Update your account password'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/account/change-password'),
            ),
          ),

          Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(
                Icons.security_outlined,
                color: Color(0xFF193358),
              ),
              title: const Text('Recovery Codes'),
              subtitle: const Text('Set up free password recovery'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(
                '/account/recovery-codes',
                extra: Localizations.localeOf(context).languageCode == 'si',
              ),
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
  }

  Widget _buildIdentityCard(CollectorProfile profile) {
    final parts = profile.fullName.trim().split(RegExp(r'\s+'));
    final initials = parts.length > 1
        ? '${parts.first[0]}${parts.last[0]}'
        : parts.first[0];

    return Container(
      width: double.infinity,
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
            profile.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF17231A),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Collector • ${profile.collectorCode}',
            style: const TextStyle(color: Color(0xFF526653)),
          ),
          const SizedBox(height: 10),
          _statusBadge(profile.isActive),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(CollectorProfile profile) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFFE8F2E8),
              child: Icon(Icons.people_outline, color: Color(0xFF28683A)),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Assigned farmers',
                    style: TextStyle(color: Color(0xFF758075), fontSize: 12),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Farmers linked to your account',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Text(
              profile.assignedFarmerCount.toString(),
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: Color(0xFF28683A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileDetails(CollectorProfile profile) {
    return Column(
      children: [
        _profileItem(Icons.person_outline, 'Full name', profile.fullName),
        _profileItem(Icons.phone_outlined, 'Phone number', profile.phoneNumber),
        _profileItem(
          Icons.badge_outlined,
          'Collector code',
          profile.collectorCode,
        ),
        _profileItem(
          Icons.location_on_outlined,
          'Collection area',
          profile.area ?? 'Not assigned',
        ),
        _profileItem(
          Icons.calendar_today_outlined,
          'Account created',
          _formatDate(profile.createdAt),
        ),
      ],
    );
  }

  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          _textField(
            controller: _nameController,
            label: 'Full name',
            icon: Icons.person_outline,
            validator: (value) {
              if (value == null || value.trim().length < 2) {
                return 'Enter a valid full name.';
              }
              if (value.trim().length > 100) {
                return 'Name cannot exceed 100 characters.';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          _textField(
            controller: _phoneController,
            label: 'Phone number',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: (value) {
              final phone = value?.trim() ?? '';
              if (phone.isEmpty) return 'Phone number is required.';
              if (phone.length > 20) return 'Phone number is too long.';
              return null;
            },
          ),
          const SizedBox(height: 12),
          _textField(
            controller: _areaController,
            label: 'Collection area',
            icon: Icons.location_on_outlined,
            validator: (value) {
              final area = value?.trim() ?? '';
              if (area.isNotEmpty && (area.length < 2 || area.length > 150)) {
                return 'Area must contain 2 to 150 characters.';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSaving ? null : _cancelEditing,
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveProfile,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Saving...' : 'Save changes'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF28683A),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF28683A)),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _profileItem(IconData icon, String label, String value) {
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
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF17231A),
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(bool isActive) {
    final color = isActive ? const Color(0xFF28683A) : Colors.red.shade700;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        isActive ? 'ACTIVE ACCOUNT' : 'INACTIVE ACCOUNT',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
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

  Widget _buildInlineError(String message) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEEEE),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(message, style: const TextStyle(color: Colors.red)),
    );
  }

  Widget _buildErrorView(String message) {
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
              onPressed: _loadProfile,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }
}
