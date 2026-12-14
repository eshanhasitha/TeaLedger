
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../shared/widgets/login_language_switch.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() =>
      _LoginScreenState();
}

class _LoginScreenState
    extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  final _passwordFocus = FocusNode();

  LoginLanguage _language = LoginLanguage.english;

  bool _obscurePassword = true;
  bool _isSubmitting = false;

  String? _errorMessage;

  static const _navy = Color(0xFF193358);
  static const _green = Color(0xFF19764C);
  static const _secondary = Color(0xFF596579);
  static const _placeholder = Color(0xFF8794A8);
  static const _border = Color(0xFFDCE3ED);

  bool get _isSinhala =>
      _language == LoginLanguage.sinhala;

  String _tr(String english, String sinhala) {
    return _isSinhala ? sinhala : english;
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_isSubmitting) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final auth = ref.read(authControllerProvider);

      await auth.login(
        phoneNumber: _identifierController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (auth.isAuthenticated) {
        if (auth.isFarmer) {
          context.go('/farmer');
        } else if (auth.isCollector) {
          context.go('/collector');
        } else {
          await auth.logout();

          if (!mounted) return;

          setState(() {
            _errorMessage = _tr(
              'This account cannot access the mobile app.',
              'මෙම ගිණුමට ජංගම යෙදුම භාවිත කළ නොහැක.',
            );
          });
        }
      } else {
        setState(() {
          _errorMessage = _tr(
            'Login failed. Please check your credentials.',
            'පිවිසීම අසාර්ථකයි. ඔබගේ තොරතුරු පරීක්ෂා කරන්න.',
          );
        });
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = _tr(
          'Unable to log in. Please try again.',
          'පිවිසීමට නොහැක. නැවත උත්සාහ කරන්න.',
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _forgotPassword() {
    // Replace this dialog with the password recovery
    // route when the backend recovery API is verified.

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            _tr(
              'Forgot password?',
              'මුරපදය අමතකද?',
            ),
          ),
          content: Text(
            _tr(
              'Please contact your TeaLedger administrator '
                  'for assistance resetting your password.',
              'මුරපදය නැවත සැකසීමට TeaLedger '
                  'පරිපාලක අමතන්න.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(),
              child: Text(_tr('OK', 'හරි')),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: IntrinsicHeight(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 480,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          24, 24, 24, 24,
                        ),
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.stretch,
                          children: [
                            _buildLanguageSelector(),

                            const Spacer(flex: 4),

                            _buildBrand(),

                            const SizedBox(height: 40),

                            _buildLoginForm(),

                            const Spacer(flex: 4),

                            const SizedBox(height: 32),

                            _buildFooter(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLanguageSelector() {
    return Align(
      alignment: Alignment.centerRight,
      child: LoginLanguageSwitch(
        language: _language,
        enabled: !_isSubmitting,
        onChanged: (language) {
          setState(() {
            _language = language;
            _errorMessage = null;
          });
        },
      ),
    );
  }

  Widget _buildBrand() {
    return Column(
      children: [
        Image.asset(
          'assets/images/tea_ledger_logo.png',
          width: 112,
          height: 112,
          fit: BoxFit.contain,
          semanticLabel: 'TeaLedger logo',
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F2E8),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.eco,
                size: 56,
                color: _green,
              ),
            );
          },
        ),

        const SizedBox(height: 20),

        const Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Tea',
                style: TextStyle(color: _green),
              ),
              TextSpan(
                text: 'Ledger',
                style: TextStyle(color: _navy),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),

        const SizedBox(height: 14),

        Text(
          _tr(
            'Digital Tea Collection and Farmer Management',
            'ඩිජිටල් තේ එකතු කිරීම සහ ගොවි කළමනාකරණය',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _secondary,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,
          children: [
            _buildLabel(
              _tr(
                'Phone number or username',
                'දුරකථන අංකය හෝ පරිශීලක නාමය',
              ),
            ),

            const SizedBox(height: 6),

            TextFormField(
              controller: _identifierController,
              enabled: !_isSubmitting,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              autofillHints: const [
                AutofillHints.username,
              ],
              autocorrect: false,
              style: const TextStyle(
                fontSize: 14,
                color: _navy,
              ),
              decoration: _inputDecoration(
                hint: _tr(
                  'Enter your phone number',
                  'ඔබගේ දුරකථන අංකය ඇතුළත් කරන්න',
                ),
              ),
              onFieldSubmitted: (_) {
                _passwordFocus.requestFocus();
              },
              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return _tr(
                    'Enter your phone number or username.',
                    'දුරකථන අංකය හෝ පරිශීලක නාමය ඇතුළත් කරන්න.',
                  );
                }

                return null;
              },
            ),

            const SizedBox(height: 12),

            _buildLabel(
              _tr('Password', 'මුරපදය'),
            ),

            const SizedBox(height: 6),

            TextFormField(
              controller: _passwordController,
              focusNode: _passwordFocus,
              enabled: !_isSubmitting,
              obscureText: _obscurePassword,
              keyboardType:
              TextInputType.visiblePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [
                AutofillHints.password,
              ],
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(
                fontSize: 14,
                color: _navy,
              ),
              decoration: _inputDecoration(
                hint: _tr(
                  'Enter your password',
                  'ඔබගේ මුරපදය ඇතුළත් කරන්න',
                ),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? _tr('Show password', 'මුරපදය පෙන්වන්න')
                      : _tr('Hide password', 'මුරපදය සඟවන්න'),
                  onPressed: () {
                    setState(() {
                      _obscurePassword =
                      !_obscurePassword;
                    });
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: const Color(0xFF94A3B8),
                    size: 20,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return _tr(
                    'Enter your password.',
                    'ඔබගේ මුරපදය ඇතුළත් කරන්න.',
                  );
                }

                return null;
              },
              onFieldSubmitted: (_) => _login(),
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              _buildError(),
            ],

            const SizedBox(height: 16),

            _buildLoginButton(),

            const SizedBox(height: 4),

            Center(
              child: TextButton(
                onPressed: _isSubmitting
                    ? null
                    : _forgotPassword,
                child: Text(
                  _tr(
                    'Forgot password?',
                    'මුරපදය අමතකද?',
                  ),
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: _secondary,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: _placeholder,
        fontSize: 14,
        fontWeight: FontWeight.w400,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 15,
      ),
      border: _outlineBorder(_border),
      enabledBorder: _outlineBorder(_border),
      focusedBorder: _outlineBorder(_navy),
      disabledBorder: _outlineBorder(_border),
      errorBorder: _outlineBorder(
        const Color(0xFFB42318),
      ),
      focusedErrorBorder: _outlineBorder(
        const Color(0xFFB42318),
      ),
      errorMaxLines: 3,
    );
  }

  OutlineInputBorder _outlineBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(
        color: color,
        width: 1,
      ),
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _login,
        style: ElevatedButton.styleFrom(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor:
          const Color(0xFF71829B),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: _isSubmitting
            ? const SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : Text(
          _tr('Log in', 'පිවිසෙන්න'),
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3F2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFFECDCA),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline,
            size: 19,
            color: Color(0xFFB42318),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: const TextStyle(
                color: Color(0xFFB42318),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Text(
      _tr(
        'Collector and Farmer sign in here. '
            'Your role decides what you can see.',
        'තේ එකතු කරන්නන් සහ ගොවීන් මෙතැනින් '
            'පිවිසෙන්න. ඔබගේ භූමිකාව අනුව ප්‍රවේශය තීරණය වේ.',
      ),
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: _placeholder,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.3,
      ),
    );
  }
}
