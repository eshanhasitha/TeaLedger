import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../finance/finance_widgets.dart';

class ReportChartPoint {
  const ReportChartPoint({
    required this.label,
    required this.value,
    required this.description,
  });

  final String label;
  final double value;
  final String description;
}

class ReportBarChart extends StatelessWidget {
  const ReportBarChart({super.key, required this.title, required this.points});

  final String title;
  final List<ReportChartPoint> points;

  static const _lightBlue = Color(0xFFD6E2FA);
  static const _maxBarHeight = 88.0;

  @override
  Widget build(BuildContext context) {
    final maxValue = points.fold<double>(
      0,
      (current, point) => math.max(current, point.value),
    );

    // Leave room for the labels when the phone uses a larger text size.
    final chartHeight = 110 + MediaQuery.textScalerOf(context).scale(30);

    return FinanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),

          const SizedBox(height: 20),

          SizedBox(
            height: chartHeight,
            child: points.isEmpty
                ? const Center(
                    child: Text(
                      'No collection data',
                      style: TextStyle(color: financeSecondary),
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final point in points)
                        Expanded(
                          child: _buildBar(
                            point,
                            maxValue: maxValue,
                            latest: identical(point, points.last),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBar(
    ReportChartPoint point, {
    required double maxValue,
    required bool latest,
  }) {
    final weight = NumberFormat('#,##0.##', 'en').format(point.value);

    // Days without collections keep a thin line so the day is still visible.
    final barHeight = maxValue > 0
        ? math.max(2.0, point.value / maxValue * _maxBarHeight)
        : 2.0;

    return Semantics(
      label: '${point.description}, $weight kilograms',
      excludeSemantics: true,
      child: Tooltip(
        message: '${point.description}\n$weight kg',
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  weight,
                  style: const TextStyle(fontSize: 9, color: financeSecondary),
                ),
              ),
            ),

            const SizedBox(height: 5),

            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              width: 26,
              height: barHeight,
              decoration: BoxDecoration(
                color: latest ? financeNavy : _lightBlue,
                borderRadius: BorderRadius.circular(4),
              ),
            ),

            const SizedBox(height: 9),

            Text(
              point.label,
              maxLines: 1,
              style: const TextStyle(color: financeSecondary, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
