import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'farmer_controller.dart';

class AddFarmerScreen extends ConsumerStatefulWidget {
  const AddFarmerScreen({super.key});

  @override
  ConsumerState<AddFarmerScreen> createState() => _AddFarmerScreenState();
}

class _AddFarmerScreenState extends ConsumerState<AddFarmerScreen> {
  static const _navy = Color(0xFF193358);
  static const _background = Color(0xFFF5F7FA);
  static const _secondary = Color(0xFF64748B);
  static const _border = Color(0xFFE1E5EB);

  final _formKey = GlobalKey<FormState>();

  final _userId = TextEditingController();
  final _farmerCode = TextEditingController();
  final _address = TextEditingController();
  final _farmSize = TextEditingController();

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _userId.dispose();
    _farmerCode.dispose();
    _address.dispose();
    _farmSize.dispose();

    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final repository = ref.read(farmerRepositoryProvider);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await repository.createFarmer(
        userId: _userId.text,
        farmerCode: _farmerCode.text,
        address: _address.text,
        farmSizeHectares: double.parse(_farmSize.text.trim()),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Farmer added successfully.'),
          backgroundColor: Color(0xFF19764C),
        ),
      );

      context.pop(true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = repository.getErrorMessage(error);
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  String? _validateUserId(String? value) {
    final id = value?.trim() ?? '';

    final valid = RegExp(
      r'^[0-9a-fA-F]{8}-'
      r'[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{12}$',
    ).hasMatch(id);

    if (!valid || id == '00000000-0000-0000-0000-000000000000') {
      return 'Enter a valid registered user ID.';
    }

    return null;
  }

  String? _validateFarmerCode(String? value) {
    final code = value?.trim() ?? '';

    if (code.length < 3 || code.length > 30) {
      return 'Enter a code with 3–30 characters.';
    }

    return null;
  }

  String? _validateAddress(String? value) {
    final address = value?.trim() ?? '';

    if (address.length < 5 || address.length > 250) {
      return 'Enter an address with 5–250 characters.';
    }

    return null;
  }

  String? _validateFarmSize(String? value) {
    final size = double.tryParse(value?.trim() ?? '');

    if (size == null || !size.isFinite || size < 0.01 || size > 100000) {
      return 'Enter a valid farm size.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text(
          'Add farmer',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Farmer information',
                style: TextStyle(
                  color: _navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Create a profile for an existing '
                'registered Farmer account.',
                style: TextStyle(color: _secondary, fontSize: 13),
              ),
              const SizedBox(height: 20),
              _field(
                label: 'Registered user ID',
                hint: 'Enter Farmer user ID',
                controller: _userId,
                validator: _validateUserId,
              ),
              const SizedBox(height: 16),
              _field(
                label: 'Farmer code',
                hint: 'e.g. 8492',
                controller: _farmerCode,
                validator: _validateFarmerCode,
              ),
              const SizedBox(height: 16),
              _field(
                label: 'Address',
                hint: 'Enter Farmer address',
                controller: _address,
                validator: _validateAddress,
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              _field(
                label: 'Farm size (hectares)',
                hint: '0.00',
                controller: _farmSize,
                validator: _validateFarmSize,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDE4E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: Color(0xFFB42318),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save farmer',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _navy,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          maxLines: maxLines,
          enabled: !_saving,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: _secondary, fontSize: 13),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(14),
            border: _inputBorder(_border),
            enabledBorder: _inputBorder(_border),
            focusedBorder: _inputBorder(_navy),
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
}
