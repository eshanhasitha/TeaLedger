import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_strings.dart';

class DashboardNavItem {
  const DashboardNavItem({
    required this.label,
    required this.icon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final String route;
}

class DashboardBottomNav extends StatelessWidget {
  const DashboardBottomNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onTap,
  });

  final List<DashboardNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  static const navy = Color(0xFF193458);
  static const secondary = Color(0xFF89919C);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,

      child: SafeArea(
        top: false,

        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 5),

          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFFE1E5E9))),
          ),

          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];

              final selected = selectedIndex == index;

              final color = selected ? navy : secondary;

              return Expanded(
                child: Semantics(
                  selected: selected,
                  button: true,

                  child: InkWell(
                    onTap: () => onTap(index),

                    borderRadius: BorderRadius.circular(10),

                    child: Container(
                      constraints: const BoxConstraints(minHeight: 54),

                      padding: const EdgeInsets.symmetric(
                        vertical: 7,
                        horizontal: 2,
                      ),

                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFE8EDF9)
                            : Colors.transparent,

                        borderRadius: BorderRadius.circular(10),
                      ),

                      child: Column(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          Icon(item.icon, color: color, size: 22),

                          const SizedBox(height: 4),

                          Text(
                            AppStrings.of(context, item.label),
                            maxLines: 1,

                            overflow: TextOverflow.ellipsis,

                            style: TextStyle(
                              fontSize: 10,
                              color: color,

                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
