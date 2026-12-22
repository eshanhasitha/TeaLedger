import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class RecoverySuccessScreen extends StatelessWidget {
  const RecoverySuccessScreen({super.key, this.isSinhala = false});

  final bool isSinhala;

  String _tr(String en, String si) => isSinhala ? si : en;

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF193358);
    const green = Color(0xFF19764C);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE8F2E8),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_outline,
                      color: green,
                      size: 52,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _tr(
                      'Password reset successful',
                      'මුරපදය සාර්ථකව නැවත සකසා ඇත',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: navy,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _tr(
                      'You can now log in using your new password. '
                          'Your used recovery code is no longer valid.',
                      'ඔබට දැන් නව මුරපදය භාවිතයෙන් '
                          'පිවිසිය හැකිය. භාවිත කළ ප්‍රතිසාධන '
                          'කේතය තවදුරටත් වලංගු නොවේ.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF596579),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => context.go('/login'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: navy,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(_tr('Back to login', 'පිවිසුම වෙත ආපසු')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
