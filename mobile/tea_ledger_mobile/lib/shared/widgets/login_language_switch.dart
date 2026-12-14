
import 'package:flutter/material.dart';

enum LoginLanguage {
  english,
  sinhala,
}

class LoginLanguageSwitch extends StatelessWidget {
  const LoginLanguageSwitch({
    super.key,
    required this.language,
    required this.onChanged,
    this.enabled = true,
  });

  final LoginLanguage language;
  final ValueChanged<LoginLanguage> onChanged;
  final bool enabled;

  static const _navy = Color(0xFF193358);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F5),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildOption(
            label: 'English',
            value: LoginLanguage.english,
          ),
          _buildOption(
            label: 'Sinhala',
            value: LoginLanguage.sinhala,
          ),
        ],
      ),
    );
  }

  Widget _buildOption({
    required String label,
    required LoginLanguage value,
  }) {
    final selected = language == value;

    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: enabled ? () => onChanged(value) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white
                : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected
                  ? _navy
                  : const Color(0xFF596579),
            ),
          ),
        ),
      ),
    );
  }
}
