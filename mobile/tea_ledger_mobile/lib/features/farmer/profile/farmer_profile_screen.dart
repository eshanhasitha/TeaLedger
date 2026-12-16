import 'package:flutter/material.dart';

import '../../authentication/presentation/account_profile_screen.dart';

class FarmerProfileScreen extends StatelessWidget {
  const FarmerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AccountProfileScreen(
      expectedRole: 'Farmer',
      title: 'Farmer Profile',
    );
  }
}
