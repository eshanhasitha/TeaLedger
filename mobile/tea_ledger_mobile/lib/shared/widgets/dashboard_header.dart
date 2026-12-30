import 'package:material_ui/material_ui.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.roleLabel,
    required this.fullName,
    this.onNotifications,
    this.onSyncStatus,
    this.onProfile,
    this.primaryColor = const Color(0xFF193458),
    this.avatarBackgroundColor = const Color(0xFFD9E5FC),
  });

  final String roleLabel;
  final String fullName;

  final VoidCallback? onNotifications;
  final VoidCallback? onSyncStatus;
  final VoidCallback? onProfile;
  final Color primaryColor;
  final Color avatarBackgroundColor;

  static const navy = Color(0xFF193458);
  static const green = Color(0xFF19764C);

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return 'TL';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      // Grows when the phone uses a larger text size.
      constraints: const BoxConstraints(minHeight: 60),

      padding: const EdgeInsets.symmetric(horizontal: 16),

      decoration: const BoxDecoration(
        color: Colors.white,

        border: Border(bottom: BorderSide(color: Color(0xFFE1E5E9))),
      ),

      child: Row(
        children: [
          Image.asset(
            'assets/images/tea_ledger_logo.png',
            width: 32,
            height: 36,
            fit: BoxFit.contain,
          ),

          const SizedBox(width: 10),

          Expanded(
            // Keeps each line whole on narrow phones instead of wrapping it.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Tea',
                          style: TextStyle(color: green),
                        ),

                        TextSpan(text: 'Ledger'),
                      ],
                    ),

                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: primaryColor,
                    ),
                  ),

                  Text(
                    roleLabel.toUpperCase(),

                    style: const TextStyle(
                      fontSize: 9,
                      letterSpacing: 0.8,
                      color: Color(0xFF737B85),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (onSyncStatus != null)
            IconButton(
              onPressed: onSyncStatus,
              tooltip: 'Sync status',
              icon: Icon(Icons.sync_rounded, color: primaryColor, size: 22),
            ),

          IconButton(
            onPressed: onNotifications,
            tooltip: 'Notifications',

            icon: Icon(
              Icons.notifications_none_rounded,
              color: primaryColor,
              size: 23,
            ),
          ),

          Tooltip(
            message: 'Profile',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onProfile,
              child: CircleAvatar(
                radius: 17,
                backgroundColor: avatarBackgroundColor,
                child: Text(
                  initials,
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
