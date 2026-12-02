import 'package:material_ui/material_ui.dart';

import '../../authentication/presentation/account_profile_screen.dart';

class CollectorProfileScreen extends StatelessWidget {
  const CollectorProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AccountProfileScreen(
      expectedRole: 'Collector',
      title: 'Collector Profile',
    );
  }
}
