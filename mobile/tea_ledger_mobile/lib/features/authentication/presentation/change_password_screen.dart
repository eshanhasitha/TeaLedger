// This screen still uses Flutter's own Material widgets (see app.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';

import '../../../core/auth/auth_providers.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  static const _navy = Color(0xFF193358);
  static const _background = Color(0xFFF5F7FA);
  static const _secondary = Color(0xFF64748B);
  static const _border = Color(0xFFDCE3ED);
  static const _green = Color(0xFF19764C);
  static const _red = Color(0xFFB42318);

  final _formKey = GlobalKey<FormState>();

  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  bool _isLoading = false;
  bool _passwordChanged = false;

  String? _errorMessage;

  bool get _validLength =>
      _newController.text.length >= 8 &&
      _newController.text.length <= 100 &&
      _newController.text.trim().isNotEmpty;

  bool get _differentPassword =>
      _currentController.text.isNotEmpty &&
      _newController.text.isNotEmpty &&
      _newController.text != _currentController.text;

  bool get _passwordsMatch =>
      _newController.text.isNotEmpty &&
      _newController.text == _confirmController.text;

  void _onInputChanged(String value) {
    setState(() {
      _errorMessage = null;
    });
  }

  void _clearPasswords() {
    _currentController.clear();
    _newController.clear();
    _confirmController.clear();
  }

  void _goBack() {
    if (_isLoading || _passwordChanged) return;

    if (context.canPop()) {
      context.pop();
    } else {
      final auth = ref.read(authControllerProvider);

      context.go(auth.isFarmer ? '/farmer/profile' : '/collector/profile');
    }
  }

  Future<void> _finishLogout() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Capture the router before logout triggers a redirect.
    final router = GoRouter.of(context);

    try {
      await ref.read(authControllerProvider).logout();

      router.go('/change-password-success');
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Your password was changed, but signing out '
            'failed. Please retry.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _changePassword() async {
    if (_isLoading) return;

    if (_passwordChanged) {
      await _finishLogout();
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: _currentController.text,
            newPassword: _newController.text,
            confirmNewPassword: _confirmController.text,
          );

      if (!mounted) return;

      _passwordChanged = true;
      _clearPasswords();

      // The backend has invalidated the existing JWT.
      // Remove it from secure storage before continuing.
      await _finishLogout();
    } on DioException catch (error) {
      if (!mounted) return;

      final status = error.response?.statusCode;

      if (status == 401) {
        final router = GoRouter.of(context);

        await ref.read(authControllerProvider).logout();

        router.go('/login');
        return;
      }

      setState(() {
        if (status == 400) {
          _errorMessage =
              'Your current password is incorrect or '
              'the new password is invalid.';
        } else if (status == 429) {
          _errorMessage = 'Too many attempts. Please try again later.';
        } else if (status == 403) {
          _errorMessage = 'You do not have permission to perform this action.';
        } else if (status != null && status >= 500) {
          _errorMessage = 'Server error. Please try again later.';
        } else {
          _errorMessage =
              'Unable to confirm the password change. '
              'Check your connection before trying again.';
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading && !_passwordChanged,
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: _navy,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          leading: IconButton(
            tooltip: 'Back',
            onPressed: _isLoading || _passwordChanged ? null : _goBack,
            icon: const Icon(Icons.chevron_left, size: 28),
          ),
          title: const Text(
            'Change Password',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _navy,
            ),
          ),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, thickness: 1, color: _border),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Change your password',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Enter your current password and '
                        'choose a new password to keep '
                        'your TeaLedger account secure.',
                        style: TextStyle(
                          color: _secondary,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Current password
                      _passwordField(
                        label: 'Current password',
                        hint: 'Enter current password',
                        controller: _currentController,
                        obscure: _obscureCurrent,
                        autofillHints: const [AutofillHints.password],
                        toggle: () {
                          setState(() {
                            _obscureCurrent = !_obscureCurrent;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter your current password.';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // New password
                      _passwordField(
                        label: 'New password',
                        hint: 'Enter new password',
                        controller: _newController,
                        obscure: _obscureNew,
                        autofillHints: const [AutofillHints.newPassword],
                        toggle: () {
                          setState(() {
                            _obscureNew = !_obscureNew;
                          });
                        },
                        validator: (value) {
                          if (!_validLength) {
                            return 'Use 8–100 characters.';
                          }

                          if (!_differentPassword) {
                            return 'Choose a different password.';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Confirm new password
                      _passwordField(
                        label: 'Confirm new password',
                        hint: 'Re-enter new password',
                        controller: _confirmController,
                        obscure: _obscureConfirm,
                        toggle: () {
                          setState(() {
                            _obscureConfirm = !_obscureConfirm;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Confirm your new password.';
                          }

                          if (!_passwordsMatch) {
                            return 'Passwords do not match.';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      _buildPasswordRequirements(),

                      if (_errorMessage != null) ...[
                        const SizedBox(height: 16),
                        _buildErrorMessage(),
                      ],

                      const SizedBox(height: 24),

                      _buildUpdateButton(),

                      const SizedBox(height: 16),

                      _buildSecurityInformation(),

                      const SizedBox(height: 8),

                      TextButton(
                        onPressed: _isLoading || _passwordChanged
                            ? null
                            : _goBack,
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _passwordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback toggle,
    required String? Function(String?) validator,
    Iterable<String>? autofillHints,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF475569),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          enabled: !_isLoading && !_passwordChanged,
          obscureText: obscure,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: autofillHints,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.next,
          validator: validator,
          onChanged: _onInputChanged,
          style: const TextStyle(fontSize: 14, color: _navy),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 16,
            ),
            suffixIcon: IconButton(
              tooltip: obscure ? 'Show password' : 'Hide password',
              onPressed: toggle,
              icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 21,
                color: _secondary,
              ),
            ),
            border: _inputBorder(_border),
            enabledBorder: _inputBorder(_border),
            focusedBorder: _inputBorder(_navy),
            disabledBorder: _inputBorder(_border),
            errorBorder: _inputBorder(_red),
            focusedErrorBorder: _inputBorder(_red),
            errorMaxLines: 2,
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _inputBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color, width: 1),
    );
  }

  Widget _buildPasswordRequirements() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Password requirements',
          style: TextStyle(
            color: _navy,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 10),

        _requirement(
          label: 'Between 8 and 100 characters',
          isValid: _validLength,
        ),

        const SizedBox(height: 8),

        _requirement(
          label: 'Different from your current password',
          isValid: _differentPassword,
        ),

        const SizedBox(height: 8),

        _requirement(
          label: 'Both new passwords match',
          isValid: _passwordsMatch,
        ),
      ],
    );
  }

  Widget _requirement({required String label, required bool isValid}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          isValid ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 18,
          color: isValid ? _green : const Color(0xFF94A3B8),
        ),

        const SizedBox(width: 9),

        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: isValid ? _green : _secondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUpdateButton() {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _changePassword,
        style: ElevatedButton.styleFrom(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _navy.withValues(alpha: 0.65),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 21,
                width: 21,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                _passwordChanged ? 'Retry sign out' : 'Update password',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  Widget _buildSecurityInformation() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EDF9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_outlined, color: _navy, size: 23),

          SizedBox(width: 10),

          Expanded(
            child: Text(
              'For your security, you will need to '
              'log in again after changing your password.',
              style: TextStyle(color: _navy, fontSize: 13, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3F2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, color: _red, size: 20),

            const SizedBox(width: 8),

            Expanded(
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: _red, fontSize: 13, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
