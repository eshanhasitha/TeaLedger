import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'farmer_controller.dart';

class AddFarmerScreen extends ConsumerStatefulWidget {
  const AddFarmerScreen({super.key});

  @override
  ConsumerState<AddFarmerScreen> createState() =>
      _AddFarmerScreenState();
}

class _AddFarmerScreenState
    extends ConsumerState<AddFarmerScreen> {
  static const _navy = Color(0xFF193358);
  static const _background = Color(0xFFF5F7FA);
  static const _secondary = Color(0xFF64748B);
  static const _border = Color(0xFFE1E5EB);
  static const _text = Color(0xFF17212C);
  static const _green = Color(0xFF19764C);
  static const _red = Color(0xFFB42318);

  final _formKey = GlobalKey<FormState>();

  final _fullName = TextEditingController();
  final _phoneNumber = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _farmerCode = TextEditingController();
  final _address = TextEditingController();
  final _farmSize = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _saving = false;

  String? _error;

  @override
  void dispose() {
    _fullName.dispose();
    _phoneNumber.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _farmerCode.dispose();
    _address.dispose();
    _farmSize.dispose();

    super.dispose();
  }

  String _normalizePhone(String value) {
    var phone = value.replaceAll(
      RegExp(r'[\s-]'),
      '',
    );

    if (phone.startsWith('+94')) {
      phone = '0${phone.substring(3)}';
    }

    return phone;
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.length < 2 ||
        name.length > 100) {
      return 'Enter a valid full name.';
    }

    return null;
  }

  String? _validatePhone(String? value) {
    final phone = _normalizePhone(value ?? '');

    if (!RegExp(r'^07[0-9]{8}$').hasMatch(phone)) {
      return 'Enter a valid Sri Lankan mobile number.';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';

    if (password.trim().isEmpty ||
        password.length < 8 ||
        password.length > 100) {
      return 'Password must contain 8–100 characters.';
    }

    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Confirm the password.';
    }

    if (value != _password.text) {
      return 'Passwords do not match.';
    }

    return null;
  }

  String? _validateFarmerCode(String? value) {
    final code = (value ?? '')
        .trim()
        .replaceAll(' ', '');

    if (code.length < 3 || code.length > 30) {
      return 'Farmer code must contain 3–30 characters.';
    }

    return null;
  }

  String? _validateAddress(String? value) {
    final address = value?.trim() ?? '';

    if (address.length < 5 ||
        address.length > 250) {
      return 'Enter a valid address.';
    }

    return null;
  }

  String? _validateFarmSize(String? value) {
    final size = double.tryParse(
      value?.trim() ?? '',
    );

    if (size == null ||
        !size.isFinite ||
        size < 0.01 ||
        size > 100000) {
      return 'Enter a valid farm size in hectares.';
    }

    return null;
  }

  Future<void> _saveFarmer() async {
    if (_saving) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final repository =
        ref.read(farmerRepositoryProvider);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final farmer = await repository.createFarmer(
        fullName: _fullName.text,

        phoneNumber: _normalizePhone(
          _phoneNumber.text,
        ),

        password: _password.text,

        confirmPassword: _confirmPassword.text,

        farmerCode: _farmerCode.text,

        address: _address.text,

        farmSizeHectares: double.parse(
          _farmSize.text.trim(),
        ),
      );

      if (!mounted) return;

      _password.clear();
      _confirmPassword.clear();

      setState(() {
        _saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${farmer.fullName} was added successfully.',
          ),

          backgroundColor: _green,
        ),
      );

      context.pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = repository.getErrorMessage(error);
      });
    } finally {
      if (mounted && _saving) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,

      child: Scaffold(
        backgroundColor: _background,

        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: _navy,

          surfaceTintColor: Colors.transparent,

          elevation: 0,

          automaticallyImplyLeading: false,

          leading: IconButton(
            tooltip: 'Back',

            onPressed: _saving
                ? null
                : () => context.pop(false),

            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 19,
            ),
          ),

          title: const Text(
            'Add farmer',

            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),

          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),

            child: Divider(
              height: 1,
              thickness: 1,
              color: _border,
            ),
          ),
        ),

        body: SafeArea(
          child: Form(
            key: _formKey,

            autovalidateMode:
                AutovalidateMode.onUserInteraction,

            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                16, 16, 16, 24,
              ),

              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,

              children: [
                const Text(
                  'Create farmer account',

                  style: TextStyle(
                    color: _navy,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Register a new farmer and assign '
                  'them to your collector account.',

                  style: TextStyle(
                    color: _secondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 16),

                if (_error != null) ...[
                  _buildError(),

                  const SizedBox(height: 12),
                ],

                _buildAccountSection(),

                const SizedBox(height: 12),

                _buildFarmerSection(),

                const SizedBox(height: 12),

                _buildAssignmentInfo(),

                const SizedBox(height: 16),

                _buildSaveButton(),

                const SizedBox(height: 6),

                TextButton(
                  onPressed: _saving
                      ? null
                      : () => context.pop(false),

                  child: const Text(
                    'Cancel',

                    style: TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccountSection() {
    return _section(
      title: 'Account information',

      children: [
        _field(
          label: 'Full name',
          hint: 'Enter farmer’s full name',

          controller: _fullName,
          validator: _validateName,

          textCapitalization:
              TextCapitalization.words,
        ),

        const SizedBox(height: 14),

        _field(
          label: 'Mobile number',
          hint: '07X XXX XXXX',

          controller: _phoneNumber,
          validator: _validatePhone,

          keyboardType: TextInputType.phone,
        ),

        const SizedBox(height: 14),

        _field(
          label: 'Initial password',
          hint: 'Enter password',

          controller: _password,
          validator: _validatePassword,

          obscureText: _hidePassword,

          onChanged: (_) {
            setState(() {});
          },

          suffixIcon: IconButton(
            tooltip: _hidePassword
                ? 'Show password'
                : 'Hide password',

            onPressed: _saving
                ? null
                : () {
                    setState(() {
                      _hidePassword = !_hidePassword;
                    });
                  },

            icon: Icon(
              _hidePassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,

              size: 20,
              color: _secondary,
            ),
          ),
        ),

        const SizedBox(height: 8),

        _buildPasswordRequirement(),

        const SizedBox(height: 14),

        _field(
          label: 'Confirm password',
          hint: 'Re-enter password',

          controller: _confirmPassword,
          validator: _validateConfirmPassword,

          obscureText: _hideConfirmPassword,

          suffixIcon: IconButton(
            tooltip: _hideConfirmPassword
                ? 'Show password'
                : 'Hide password',

            onPressed: _saving
                ? null
                : () {
                    setState(() {
                      _hideConfirmPassword =
                          !_hideConfirmPassword;
                    });
                  },

            icon: Icon(
              _hideConfirmPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,

              size: 20,
              color: _secondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFarmerSection() {
    return _section(
      title: 'Farmer details',

      children: [
        _field(
          label: 'Farmer code',
          hint: 'e.g. TR-1001',

          controller: _farmerCode,
          validator: _validateFarmerCode,

          textCapitalization:
              TextCapitalization.characters,
        ),

        const SizedBox(height: 14),

        _field(
          label: 'Address / area',
          hint: 'Enter farmer address',

          controller: _address,
          validator: _validateAddress,

          maxLines: 2,

          textCapitalization:
              TextCapitalization.sentences,
        ),

        const SizedBox(height: 14),

        _field(
          label: 'Farm size (hectares)',
          hint: '0.00',

          controller: _farmSize,
          validator: _validateFarmSize,

          keyboardType:
              const TextInputType.numberWithOptions(
            decimal: true,
          ),

          suffixIcon: const Padding(
            padding: EdgeInsets.only(right: 12),

            child: Center(
              widthFactor: 1,

              child: Text(
                'ha',

                style: TextStyle(
                  color: _secondary,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _section({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: _border),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Text(
            title,

            style: const TextStyle(
              color: _text,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 16),

          ...children,
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required String? Function(String?) validator,

    TextInputType keyboardType =
        TextInputType.text,

    TextCapitalization textCapitalization =
        TextCapitalization.none,

    bool obscureText = false,

    int maxLines = 1,

    Widget? suffixIcon,

    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Text(
          label,

          style: const TextStyle(
            color: _secondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),

        const SizedBox(height: 6),

        TextFormField(
          controller: controller,
          validator: validator,

          enabled: !_saving,

          keyboardType: keyboardType,

          textCapitalization:
              textCapitalization,

          obscureText: obscureText,

          maxLines: maxLines,

          autocorrect: false,

          enableSuggestions: false,

          onChanged: onChanged,

          style: const TextStyle(
            color: _text,
            fontSize: 14,
          ),

          decoration: InputDecoration(
            hintText: hint,

            hintStyle: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 13,
            ),

            suffixIcon: suffixIcon,

            filled: true,

            fillColor: Colors.white,

            contentPadding:
                const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 13,
            ),

            border: _inputBorder(_border),

            enabledBorder:
                _inputBorder(_border),

            focusedBorder:
                _inputBorder(_navy),

            errorBorder:
                _inputBorder(_red),

            focusedErrorBorder:
                _inputBorder(_red),

            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _inputBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),

      borderSide: BorderSide(color: color),
    );
  }

  Widget _buildPasswordRequirement() {
    final valid =
        _validatePassword(_password.text) == null;

    return Row(
      children: [
        Icon(
          valid
              ? Icons.check_circle_rounded
              : Icons.info_outline_rounded,

          color: valid ? _green : _secondary,

          size: 15,
        ),

        const SizedBox(width: 6),

        Expanded(
          child: Text(
            'Use 8–100 characters and a unique password.',

            style: TextStyle(
              color: valid ? _green : _secondary,

              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAssignmentInfo() {
    return Container(
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: const Color(0xFFE9EEFA),

        borderRadius: BorderRadius.circular(10),
      ),

      child: const Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(
            Icons.people_outline_rounded,
            color: _navy,
            size: 21,
          ),

          SizedBox(width: 10),

          Expanded(
            child: Text(
              'This farmer will be automatically assigned '
              'to your collector account. They can log in '
              'using their mobile number and initial password.',

              style: TextStyle(
                color: _navy,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: const Color(0xFFFDE4E1),

        borderRadius: BorderRadius.circular(10),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Icon(
            Icons.error_outline,
            color: _red,
            size: 20,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              _error!,

              style: const TextStyle(
                color: _red,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,

      child: ElevatedButton.icon(
        onPressed: _saving
            ? null
            : _saveFarmer,

        icon: _saving
            ? const SizedBox(
                width: 18,
                height: 18,

                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(
                Icons.person_add_alt_1_rounded,
                size: 20,
              ),

        label: Text(
          _saving
              ? 'Creating account...'
              : 'Create farmer account',

          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),

        style: ElevatedButton.styleFrom(
          backgroundColor: _navy,

          foregroundColor: Colors.white,

          disabledBackgroundColor:
              const Color(0xFF8192A9),

          disabledForegroundColor:
              Colors.white,

          elevation: 0,

          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
