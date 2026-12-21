import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../shared/widgets/dashboard_bottom_nav.dart';
import 'farmer_dashboard_controller.dart';
import 'farmer_dashboard_model.dart';

class FarmerDashboardScreen extends ConsumerWidget {
  const FarmerDashboardScreen({super.key});

  void _openCollectionDetail(
    BuildContext context,
    DashboardCollection? collection,
  ) {
    if (collection == null || collection.id.isEmpty) return;

    context.push('/farmer/collection-detail/${collection.id}');
  }

  static const navy = Color(0xFF193458);
  static const green = Color(0xFF19764C);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5E9);
  static const secondary = Color(0xFF737B85);
  static const dark = Color(0xFF20252A);

  static const List<DashboardNavItem> navItems = [
    DashboardNavItem(
      label: 'Home',
      icon: Icons.home_outlined,
      route: '/farmer',
    ),
    DashboardNavItem(
      label: 'Passbook',
      icon: Icons.menu_book_outlined,
      route: '/farmer/passbook',
    ),
    DashboardNavItem(
      label: 'Earnings',
      icon: Icons.currency_rupee,
      route: '/farmer/earnings',
    ),
    DashboardNavItem(
      label: 'Finance',
      icon: Icons.description_outlined,
      route: '/farmer/finance',
    ),
    DashboardNavItem(
      label: 'Settlement',
      icon: Icons.bar_chart_outlined,
      route: '/farmer/settlement',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(farmerDashboardProvider);

    return ColoredBox(
      color: background,
      child: dashboard.when(
        skipLoadingOnReload: false,
        skipLoadingOnRefresh: false,

        loading: () =>
            const Center(child: CircularProgressIndicator(color: navy)),

        error: (error, stackTrace) {
          final repository = ref.read(farmerDashboardRepositoryProvider);

          return _buildError(
            repository.getErrorMessage(error),
            () => ref.invalidate(farmerDashboardProvider),
          );
        },

        data: (data) => RefreshIndicator(
          color: navy,

          onRefresh: () async {
            try {
              await ref
                  .refresh(farmerDashboardProvider.future)
                  .then<void>((_) {});
            } catch (_) {
              // Riverpod renders the error state.
            }
          },

          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),

            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

            children: [
              _buildWelcomeCard(data),

              const SizedBox(height: 12),

              _buildTeaReadyCard(context, ref, data),

              const SizedBox(height: 12),

              _buildMonthHeading(data),

              const SizedBox(height: 12),

              _buildStatistics(context, data),

              const SizedBox(height: 12),

              _buildPassbookCard(context, data),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(FarmerDashboard data) {
    final names = data.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((name) => name.isNotEmpty)
        .toList();

    final firstName = names.isEmpty ? 'Farmer' : names.first;

    final initials = names.isEmpty
        ? 'F'
        : names.length == 1
        ? names.first[0].toUpperCase()
        : '${names.first[0]}${names.last[0]}'.toUpperCase();

    final farmerCode = data.farmerCode.startsWith('#')
        ? data.farmerCode
        : '#${data.farmerCode}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),

      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0xFFD9E5FC),

            child: Text(
              initials,
              style: const TextStyle(
                color: navy,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  '${_greeting()}, $firstName',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: dark,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  'Farmer ID $farmerCode · '
                  'Collector: '
                  '${data.collectorName ?? 'Not assigned'}',

                  style: const TextStyle(
                    fontSize: 11,
                    color: secondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),

            decoration: BoxDecoration(
              color: data.isActive
                  ? const Color(0xFFDDF3E7)
                  : const Color(0xFFFEE4E2),

              borderRadius: BorderRadius.circular(20),
            ),

            child: Text(
              data.isActive ? 'Active' : 'Inactive',

              style: TextStyle(
                color: data.isActive ? green : const Color(0xFFB42318),

                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeaReadyCard(
    BuildContext context,
    WidgetRef ref,
    FarmerDashboard data,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: navy,
        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Is your tea ready?',

            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            data.collectorName == null
                ? 'Contact your administrator to '
                      'get an assigned collector.'
                : 'Tell your collector when your '
                      'leaves are ready for collection.',

            style: const TextStyle(
              fontSize: 13,
              height: 1.3,
              color: Color(0xFFC6D5E9),
            ),
          ),

          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            height: 48,

            child: ElevatedButton.icon(
              onPressed: !data.isActive || data.collectorName == null
                  ? null
                  : () async {
                      await context.push('/farmer/tea-ready');

                      if (context.mounted) {
                        ref.invalidate(farmerDashboardProvider);
                      }
                    },

              icon: const Icon(Icons.eco_outlined, size: 19),

              label: const Text(
                'Tea is ready',

                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),

              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: navy,
                elevation: 0,

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthHeading(FarmerDashboard data) {
    const monthNames = [
      'JANUARY',
      'FEBRUARY',
      'MARCH',
      'APRIL',
      'MAY',
      'JUNE',
      'JULY',
      'AUGUST',
      'SEPTEMBER',
      'OCTOBER',
      'NOVEMBER',
      'DECEMBER',
    ];
    final reportingDate = data.fromUtc.toUtc();
    final month =
        '${monthNames[reportingDate.month - 1]} ${reportingDate.year}';

    return Text(
      'THIS MONTH · $month',

      style: const TextStyle(
        color: secondary,
        fontSize: 10,
        letterSpacing: 0.8,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildStatistics(BuildContext context, FarmerDashboard data) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth < 280
            ? constraints.maxWidth
            : (constraints.maxWidth - 12) / 2;

        final cards = [
          _statCard(
            title: 'Last collection',

            value: _weight(data.lastCollection?.finalWeightKg),

            subtitle: data.lastCollection == null
                ? 'No collections yet'
                : _date(data.lastCollection!.collectionDate),

            onTap:
                data.lastCollection == null || data.lastCollection!.id.isEmpty
                ? null
                : () => _openCollectionDetail(context, data.lastCollection),
          ),

          _statCard(
            title: 'Collected so far',

            value: _weight(data.monthlyCollectedWeightKg),

            subtitle: '${data.monthlyCollectionCount} collections',

            onTap: () => context.go('/farmer/passbook'),
          ),

          _statCard(
            title: 'Earnings so far',

            value: _money(data.monthlyEarnings),

            subtitle: data.teaPricePerKg == null
                ? 'Price not set'
                : '${_money(data.teaPricePerKg)} / kg',

            onTap: () => context.go('/farmer/earnings'),

            onSubtitleTap: () {
              context.push('/farmer/tea-price');
            },
          ),

          _statCard(
            title: 'Loan balance',

            value: _money(data.outstandingLoanBalance),

            subtitle: data.originalLoanAmount == null
                ? '—'
                : data.originalLoanAmount == 0
                ? 'No active loans'
                : '${_money(data.originalLoanAmount)} loan',

            onTap: () => context.go('/farmer/finance'),
          ),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,

          children: cards.map((card) {
            return SizedBox(width: width, child: card);
          }).toList(),
        );
      },
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required String subtitle,
    required VoidCallback? onTap,
    VoidCallback? onSubtitleTap,
  }) {
    return Material(
      color: Colors.white,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: border),
      ),

      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,

        child: Container(
          constraints: const BoxConstraints(minHeight: 90),

          padding: const EdgeInsets.all(14),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                title,

                style: const TextStyle(fontSize: 12, color: secondary),
              ),

              const SizedBox(height: 4),

              Text(
                value,

                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: navy,
                ),
              ),

              const SizedBox(height: 4),

              InkWell(
                onTap: onSubtitleTap,

                borderRadius: BorderRadius.circular(4),

                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                  ),

                  child: Row(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      Flexible(
                        child: Text(
                          subtitle,

                          style: TextStyle(
                            color: onSubtitleTap == null
                                ? secondary
                                : navy,

                            fontSize: 11,

                            decoration: onSubtitleTap == null
                                ? TextDecoration.none
                                : TextDecoration.underline,
                          ),
                        ),
                      ),

                      if (onSubtitleTap != null) ...[
                        const SizedBox(width: 4),

                        const Icon(
                          Icons.chevron_right,
                          color: navy,
                          size: 14,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPassbookCard(BuildContext context, FarmerDashboard data) {
    final entry = data.latestPassbookEntry;

    return Material(
      color: Colors.white,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: border),
      ),

      child: InkWell(
        borderRadius: BorderRadius.circular(12),

        onTap: entry == null || entry.id.isEmpty
            ? null
            : () => _openCollectionDetail(context, entry),

        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Latest passbook entry',

                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: dark,
                      ),
                    ),
                  ),

                  Text(
                    _date(entry?.collectionDate),

                    style: const TextStyle(fontSize: 11, color: secondary),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              if (entry == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),

                  child: Text(
                    'No passbook entries yet.',

                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
                )
              else ...[
                _weightRow('Gross weight', _weight(entry.grossWeightKg)),

                const SizedBox(height: 7),

                _weightRow(
                  'Reductions',
                  '− ${_weight(entry.reductionsKg)}',
                  color: const Color(0xFFB42318),
                ),

                const Divider(color: border, height: 18),

                _weightRow(
                  'Final weight',
                  _weight(entry.finalWeightKg),
                  color: navy,
                  emphasized: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _weightRow(
    String label,
    String value, {
    Color color = dark,
    bool emphasized = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,

            style: TextStyle(
              fontSize: 13,
              color: emphasized ? dark : secondary,
            ),
          ),
        ),

        Text(
          value,

          style: TextStyle(
            color: color,
            fontSize: emphasized ? 16 : 13,

            fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildError(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const Icon(Icons.cloud_off_outlined, size: 48, color: secondary),

            const SizedBox(height: 16),

            const Text(
              'Unable to load dashboard',

              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: navy,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              message,
              textAlign: TextAlign.center,

              style: const TextStyle(color: secondary),
            ),

            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;

    if (hour < 12) return 'Good morning';

    if (hour < 17) return 'Good afternoon';

    return 'Good evening';
  }

  String _weight(double? value) {
    if (value == null) return '—';

    return '${NumberFormat('#,##0.##', 'en').format(value)} kg';
  }

  String _money(double? value) {
    if (value == null) return '—';

    return 'Rs. ${NumberFormat('#,##0.##', 'en').format(value)}';
  }

  String _date(DateTime? value) {
    if (value == null) return '—';

    return DateFormat('dd/MM', 'en').format(value.toLocal());
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: border),
    );
  }
}
