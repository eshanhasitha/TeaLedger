import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_strings.dart';

import 'farmer_tea_price_controller.dart';
import 'farmer_tea_price_model.dart';

class FarmerTeaPriceScreen extends ConsumerWidget {
  const FarmerTeaPriceScreen({super.key});

  static const navy = Color(0xFF193458);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5E9);
  static const dark = Color(0xFF20252A);
  static const secondary = Color(0xFF737B85);

  static const lightText = Color(0xFFC6D5E9);

  static const green = Color(0xFF19764C);
  static const greenLight = Color(0xFFDDF3E7);

  static const amber = Color(0xFF91600F);
  static const amberLight = Color(0xFFFFF3DB);

  static const infoBackground = Color(0xFFE8EDF9);

  String tr(BuildContext context, String value) {
    return AppStrings.of(context, value);
  }

  String _money(double value) {
    return 'Rs. ${NumberFormat('#,##0.##', 'en').format(value)}';
  }

  String _month(DateTime value) {
    return DateFormat('MMM yyyy', 'en').format(value);
  }

  String _fullMonth(DateTime value) {
    return DateFormat('MMMM yyyy', 'en').format(value).toUpperCase();
  }

  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(farmerTeaPriceProvider);
      await ref.read(farmerTeaPriceProvider.future);
    } catch (_) {
      // Riverpod displays the error state.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prices = ref.watch(farmerTeaPriceProvider);

    return ColoredBox(
      color: background,

      child: RefreshIndicator(
        color: navy,

        onRefresh: () => _refresh(ref),

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

          children: [
            prices.when(
              skipLoadingOnRefresh: false,
              skipLoadingOnReload: false,

              loading: () => _buildLoading(context),

              error: (error, stackTrace) {
                final repository = ref.read(farmerTeaPriceRepositoryProvider);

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

  Widget _buildContent(BuildContext context, FarmerTeaPriceData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        _buildCurrentPriceCard(context, data),

        const SizedBox(height: 12),

        _buildHistoryCard(context, data),

        const SizedBox(height: 12),

        _buildInformationCard(context),
      ],
    );
  }

  Widget _buildCurrentPriceCard(BuildContext context, FarmerTeaPriceData data) {
    final current = data.current;

    final month = current?.priceMonth ?? data.fetchedAt.toUtc();

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: navy,

        borderRadius: BorderRadius.circular(12),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            '${tr(context, 'CURRENT PRICE')}'
            ' · ${_fullMonth(month)}',

            style: const TextStyle(
              color: lightText,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
          ),

          const SizedBox(height: 12),

          if (current == null) ...[
            Text(
              tr(context, 'Price not set'),

              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              tr(
                context,
                'No applicable tea price has '
                'been configured.',
              ),

              style: const TextStyle(
                color: lightText,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ] else ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,

              spacing: 8,

              children: [
                Text(
                  _money(current.pricePerKg),

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(bottom: 2),

                  child: Text(
                    tr(context, 'per kg'),

                    style: const TextStyle(color: lightText, fontSize: 13),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              tr(context, 'Effective from {date}').replaceAll(
                '{date}',

                DateFormat(
                  'dd MMM yyyy',
                  'en',
                ).format(current.sriLankaEffectiveFrom),
              ),

              style: const TextStyle(color: lightText, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context, FarmerTeaPriceData data) {
    return _card(
      children: [
        Text(
          tr(context, 'Price history'),

          style: const TextStyle(
            color: dark,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 4),

        if (data.history.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),

            child: Center(
              child: Text(
                tr(context, 'No tea price history available.'),

                textAlign: TextAlign.center,

                style: const TextStyle(color: secondary, fontSize: 13),
              ),
            ),
          )
        else
          for (int index = 0; index < data.history.length; index++) ...[
            _buildHistoryRow(
              context,

              data.history[index],

              isCurrent: data.isCurrent(data.history[index]),

              isScheduled: data.isScheduled(data.history[index]),
            ),

            if (index != data.history.length - 1)
              const Divider(height: 1, thickness: 1, color: border),
          ],
      ],
    );
  }

  Widget _buildHistoryRow(
    BuildContext context,
    FarmerTeaPrice price, {
    required bool isCurrent,
    required bool isScheduled,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),

      child: Row(
        children: [
          Expanded(
            child: Text(
              _month(price.priceMonth),

              style: const TextStyle(
                color: dark,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          Flexible(
            flex: 2,

            child: Wrap(
              alignment: WrapAlignment.end,

              crossAxisAlignment: WrapCrossAlignment.center,

              spacing: 8,
              runSpacing: 5,

              children: [
                if (isCurrent)
                  _buildBadge(tr(context, 'Current'), green, greenLight)
                else if (isScheduled)
                  _buildBadge(tr(context, 'Scheduled'), amber, amberLight),

                Text(
                  '${_money(price.pricePerKg)} / kg',

                  textAlign: TextAlign.right,

                  style: const TextStyle(
                    color: dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String label, Color color, Color fill) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),

      decoration: BoxDecoration(
        color: fill,

        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        label,

        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildInformationCard(BuildContext context) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: infoBackground,

        borderRadius: BorderRadius.circular(12),
      ),

      child: Text(
        tr(
          context,
          'The price applied to monthly tea earnings '
          'is the one effective for that month.',
        ),

        style: const TextStyle(color: navy, fontSize: 13, height: 1.4),
      ),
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
                  tr(context, 'Loading tea prices...'),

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

              Text(
                tr(context, 'Unable to load tea prices'),

                textAlign: TextAlign.center,

                style: const TextStyle(
                  color: dark,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),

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

                style: OutlinedButton.styleFrom(foregroundColor: navy),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
