import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';

import '../data/recovery_repository.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.isSinhala = false});

  final bool isSinhala;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  static const _navy = Color(0xFF193358);
  static const _background = Color(0xFFF5F7FA);
  static const _secondary = Color(0xFF596579);
  static const _border = Color(0xFFDCE3ED);

  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  String? _error;

  CancelToken? _cancelToken;

  String _tr(String en, String si) => widget.isSinhala ? si : en;

  String _normalizePhone(String value) {
    var phone = value.trim().replaceAll(RegExp(r'[\s\-()]'), '');

    if (phone.startsWith('+94')) {
      phone = '0${phone.substring(3)}';
    } else if (phone.startsWith('0094')) {
      phone = '0${phone.substring(4)}';
    } else if (phone.startsWith('94') && phone.length == 11) {
      phone = '0${phone.substring(2)}';
    }

    return phone;
  }

  String _normalizeCode(String value) {
    return value.replaceAll(RegExp(r'[\s\-]'), '').toUpperCase();
  }

  Future<void> _resetPassword() async {
    if (_loading) return;

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final cancelToken = CancelToken();

    _cancelToken = cancelToken;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await ref
          .read(recoveryRepositoryProvider)
          .resetPassword(
            phoneNumber: _normalizePhone(_phoneController.text),
            recoveryCode: _normalizeCode(_codeController.text),
            newPassword: _passwordController.text,
            confirmNewPassword: _confirmController.text,
            cancelToken: cancelToken,
          );

      if (!mounted) return;

      _codeController.clear();
      _passwordController.clear();
      _confirmController.clear();

      context.go('/recovery-success', extra: widget.isSinhala);
    } on DioException catch (error) {
      if (!mounted || CancelToken.isCancel(error)) {
        return;
      }

      final status = error.response?.statusCode;

      setState(() {
        if (status == 429) {
          _error = _tr(
            'Too many attempts. Try again later.',
            'උත්සාහයන් වැඩියි. පසුව නැවත උත්සාහ කරන්න.',
          );
        } else if (status == 400) {
          _error = _tr(
            'Check your phone number, recovery code and password.',
            'දුරකථන අංකය, ප්‍රතිසාධන කේතය සහ මුරපදය පරීක්ෂා කරන්න.',
          );
        } else {
          _error = _tr(
            'Unable to connect. Please try again.',
            'සම්බන්ධ වීමට නොහැක. නැවත උත්සාහ කරන්න.',
          );
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = _tr('Something went wrong.', 'දෝෂයක් ඇති විය.');
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  InputDecoration _decoration(String label, {String? hint, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _navy),
      ),
    );
  }

  @override
  void dispose() {
    _cancelToken?.cancel();

    _phoneController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.go('/login'),
          icon: const Icon(Icons.chevron_left),
        ),
        title: Text(
          _tr('Reset Password', 'මුරපදය නැවත සැකසීම'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _tr('Forgot your password?', 'ඔබගේ මුරපදය අමතකද?'),
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _tr(
                        'Enter your registered phone number '
                            'and one of your saved recovery codes.',
                        'ලියාපදිංචි දුරකථන අංකය සහ '
                            'සුරකින ලද ප්‍රතිසාධන කේතයක් '
                            'ඇතුළත් කරන්න.',
                      ),
                      style: const TextStyle(
                        color: _secondary,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _phoneController,
                      enabled: !_loading,
                      keyboardType: TextInputType.phone,
                      decoration: _decoration(
                        _tr('Phone number', 'දුරකථන අංකය'),
                        hint: '07X XXX XXXX',
                      ),
                      validator: (value) {
                        final phone = _normalizePhone(value ?? '');

                        if (!RegExp(r'^07[0-9]{8}$').hasMatch(phone)) {
                          return _tr(
                            'Enter a valid mobile number.',
                            'වලංගු දුරකථන අංකයක් ඇතුළත් කරන්න.',
                          );
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _codeController,
                      enabled: !_loading,
                      autocorrect: false,
                      enableSuggestions: false,
                      obscureText: true,
                      decoration: _decoration(
                        _tr('Recovery code', 'ප්‍රතිසාධන කේතය'),
                      ),
                      validator: (value) {
                        final code = _normalizeCode(value ?? '');

                        if (!RegExp(r'^[A-F0-9]{32}$').hasMatch(code)) {
                          return _tr(
                            'Enter a valid recovery code.',
                            'වලංගු ප්‍රතිසාධන කේතයක් ඇතුළත් කරන්න.',
                          );
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordController,
                      enabled: !_loading,
                      obscureText: _obscurePassword,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: _decoration(
                        _tr('New password', 'නව මුරපදය'),
                        suffix: IconButton(
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                      validator: (value) {
                        final length = value?.length ?? 0;

                        if (length < 8 || length > 100) {
                          return _tr(
                            'Use 8–100 characters.',
                            'අක්ෂර 8–100 අතර භාවිත කරන්න.',
                          );
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmController,
                      enabled: !_loading,
                      obscureText: _obscureConfirm,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: _decoration(
                        _tr('Confirm new password', 'නව මුරපදය තහවුරු කරන්න'),
                        suffix: IconButton(
                          onPressed: () {
                            setState(() {
                              _obscureConfirm = !_obscureConfirm;
                            });
                          },
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value != _passwordController.text) {
                          return _tr(
                            'Passwords do not match.',
                            'මුරපද නොගැලපේ.',
                          );
                        }

                        return null;
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFB42318),
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _resetPassword,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _navy,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_tr('Reset password', 'මුරපදය නැවත සකසන්න')),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8EDF9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _tr(
                          'Recovery codes can only be used once. '
                              'If you have lost all your codes, '
                              'contact your TeaLedger administrator.',
                          'ප්‍රතිසාධන කේතයක් එක් වරක් පමණක් '
                              'භාවිත කළ හැකිය. සියලු කේත නැති වී '
                              'ඇත්නම් පරිපාලක අමතන්න.',
                        ),
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/login'),
                      child: Text(
                        _tr('Back to login', 'පිවිසුම වෙත ආපසු'),
                        style: const TextStyle(color: _navy),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
