import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_strings.dart';

import 'collection_detail_controller.dart';
import 'collection_detail_model.dart';

class CollectionDetailScreen extends ConsumerWidget {
  const CollectionDetailScreen({super.key, required this.collectionId});

  final String collectionId;

  static const navy = Color(0xFF193458);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5E9);
  static const dark = Color(0xFF20252A);
  static const secondary = Color(0xFF737B85);

  static const green = Color(0xFF19764C);
  static const greenLight = Color(0xFFDDF3E7);

  static const red = Color(0xFFB42318);
  static const redLight = Color(0xFFFDE8E7);

  static const amber = Color(0xFF91600F);
  static const amberLight = Color(0xFFFFF3DB);

  static const infoBackground = Color(0xFFE8EDF9);

  String tr(BuildContext context, String value) {
    return AppStrings.of(context, value);
  }

  String _weight(double value) {
    return '${NumberFormat('#,##0.00', 'en').format(value)} kg';
  }

  String _money(double value) {
    return 'Rs. ${NumberFormat('#,##0.00', 'en').format(value)}';
  }

  Future<void> _refresh(WidgetRef ref) async {
    try {
        await ref
          .refresh(collectionDetailProvider(collectionId).future)
          .then<void>((_) {});
    } catch (_) {
      // Provider error state handles failures.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(collectionDetailProvider(collectionId));

    return ColoredBox(
      color: background,

      child: RefreshIndicator(
        color: navy,

        onRefresh: () => _refresh(ref),

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

          children: [
            detail.when(
              skipLoadingOnRefresh: false,
              skipLoadingOnReload: false,

              loading: () => _buildLoading(context),

              error: (error, stackTrace) {
                final repository = ref.read(collectionDetailRepositoryProvider);

                return _buildError(
                  context,
                  repository.getErrorMessage(error),
                  () => _refresh(ref),
                );
              },

              data: (data) => _buildContent(context, data),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, FarmerCollectionDetail data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        _buildSummaryCard(context, data),

        const SizedBox(height: 12),

        if (data.isPending)
          _buildInfo(
            tr(
              context,
              'Weight verification is pending. '
              'Final weight and income will appear '
              'after processing.',
            ),
          )
        else if (data.isCancelled)
          _buildInfo(tr(context, 'This collection has been cancelled.'))
        else ...[
          _buildWeightBreakdown(context, data),

          const SizedBox(height: 12),

          _buildValueCard(context, data),
        ],

        const SizedBox(height: 12),

        _buildCollectorInfo(context, data),

        const SizedBox(height: 12),

        _buildPassbookButton(context, data),
      ],
    );
  }

  Widget _buildSummaryCard(BuildContext context, FarmerCollectionDetail data) {
    final date = DateFormat(
      'dd MMM yyyy · HH:mm',
      'en',
    ).format(data.sriLankaCollectedAt);

    final weight = data.hasFinalValues
        ? NumberFormat('#,##0.00', 'en').format(data.finalWeight)
        : '—';

    return _card(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                date,

                style: const TextStyle(color: secondary, fontSize: 13),
              ),
            ),

            const SizedBox(width: 8),

            _buildStatusBadge(context, data),
          ],
        ),

        const SizedBox(height: 12),

        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,

          spacing: 8,

          children: [
            Text(
              weight,

              style: const TextStyle(
                color: navy,
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),

            Padding(
              padding: const EdgeInsets.only(bottom: 2),

              child: Text(
                tr(context, 'kg final weight'),

                style: const TextStyle(color: secondary, fontSize: 13),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusBadge(BuildContext context, FarmerCollectionDetail data) {
    final Color color;
    final Color fill;
    final String label;
    final IconData icon;

    if (data.isCancelled) {
      color = red;
      fill = redLight;
      label = 'Cancelled';
      icon = Icons.close_rounded;
    } else if (data.isVerified) {
      color = green;
      fill = greenLight;
      label = 'Verified';
      icon = Icons.check_rounded;
    } else if (data.isPending) {
      color = amber;
      fill = amberLight;
      label = 'Pending';
      icon = Icons.schedule_rounded;
    } else {
      color = navy;
      fill = infoBackground;
      label = data.status.displayName;
      icon = Icons.info_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),

      decoration: BoxDecoration(
        color: fill,

        borderRadius: BorderRadius.circular(20),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Icon(icon, size: 12, color: color),

          const SizedBox(width: 3),

          Text(
            tr(context, label),

            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeightBreakdown(
    BuildContext context,
    FarmerCollectionDetail data,
  ) {
    return _card(
      children: [
        _sectionTitle(tr(context, 'Weight breakdown')),

        const SizedBox(height: 12),

        _detailRow(tr(context, 'Gross bag weight'), _weight(data.grossWeight)),

        const SizedBox(height: 9),

        _detailRow(
          tr(context, 'Bag tare deduction'),
          _deduction(data.bagWeight),
          valueColor: red,
        ),

        const SizedBox(height: 9),

        _detailRow(
          tr(context, 'Moisture deduction'),
          _deduction(data.waterReduction),
          valueColor: red,
        ),

        if (data.otherReduction != 0) ...[
          const SizedBox(height: 9),

          _detailRow(
            tr(context, 'Other reductions'),
            _deduction(data.otherReduction),
            valueColor: red,
          ),
        ],

        const Divider(height: 24, color: border),

        _detailRow(
          tr(context, 'Net accepted weight'),
          _weight(data.finalWeight),
          valueColor: navy,
          bold: true,
        ),
      ],
    );
  }

  String _deduction(double value) {
    if (value == 0) {
      return _weight(value);
    }

    return '− ${_weight(value.abs())}';
  }

  Widget _buildValueCard(BuildContext context, FarmerCollectionDetail data) {
    return _card(
      children: [
        _sectionTitle(tr(context, 'Value')),

        const SizedBox(height: 12),

        _detailRow(
          tr(context, 'Price applied'),

          '${_money(data.pricePerKg)} / kg',
        ),

        const SizedBox(height: 9),

        _detailRow(
          tr(
            context,

            data.isPosted ? 'Income (posted to passbook)' : 'Collection income',
          ),

          _money(data.totalAmount),

          bold: true,
        ),

        const SizedBox(height: 10),

        Text(
          tr(
            context,
            data.isPosted
                ? 'The amount shown uses the price '
                      'recorded for this collection.'
                : 'Passbook posting has not been '
                      'confirmed.',
          ),

          style: const TextStyle(color: secondary, fontSize: 12, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildCollectorInfo(
    BuildContext context,
    FarmerCollectionDetail data,
  ) {
    final name = data.collectorName?.trim();

    final message = name != null && name.isNotEmpty
        ? tr(
            context,
            'Collected by {collector}',
          ).replaceAll('{collector}', name)
        : tr(context, 'Collector information unavailable.');

    return _buildInfo(message);
  }

  Widget _buildInfo(String message) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: infoBackground,

        borderRadius: BorderRadius.circular(12),
      ),

      child: Text(
        message,

        style: const TextStyle(color: navy, fontSize: 13, height: 1.4),
      ),
    );
  }

  Widget _buildPassbookButton(
    BuildContext context,
    FarmerCollectionDetail data,
  ) {
    final localDate = data.sriLankaCollectedAt;

    final month =
        '${localDate.year}-'
        '${localDate.month.toString().padLeft(2, '0')}';

    return SizedBox(
      height: 48,
      width: double.infinity,

      child: OutlinedButton(
        onPressed: data.isPosted
            ? () {
                context.go('/farmer/passbook?month=$month');
              }
            : null,

        style: OutlinedButton.styleFrom(
          foregroundColor: navy,
          backgroundColor: Colors.white,

          side: const BorderSide(color: navy),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),

        child: Text(
          tr(context, 'View in passbook'),

          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,

      style: const TextStyle(
        color: dark,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    Color valueColor = dark,
    bool bold = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Expanded(
          flex: 3,

          child: Text(
            label,

            style: const TextStyle(color: secondary, fontSize: 13),
          ),
        ),

        const SizedBox(width: 10),

        Flexible(
          flex: 2,

          child: Text(
            value,

            textAlign: TextAlign.right,

            style: TextStyle(
              color: valueColor,
              fontSize: 13,

              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: border),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: children,
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return _card(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),

            child: Column(
              children: [
                const CircularProgressIndicator(color: navy),

                const SizedBox(height: 16),

                Text(
                  tr(context, 'Loading collection details...'),

                  style: const TextStyle(color: secondary, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context, String message, VoidCallback retry) {
    return _card(
      children: [
        Center(
          child: Column(
            children: [
              const Icon(Icons.cloud_off_outlined, color: secondary, size: 42),

              const SizedBox(height: 12),

              _sectionTitle(tr(context, 'Unable to load collection details')),

              const SizedBox(height: 8),

              Text(
                tr(context, message),

                textAlign: TextAlign.center,

                style: const TextStyle(color: secondary, fontSize: 13),
              ),

              const SizedBox(height: 16),

              OutlinedButton.icon(
                onPressed: retry,

                icon: const Icon(Icons.refresh),

                label: Text(tr(context, 'Try again')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
