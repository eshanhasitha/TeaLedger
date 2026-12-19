import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_strings.dart';

import '../my_requests/my_requests_utils.dart';

import 'request_submitted_args.dart';
import 'tea_ready_model.dart';

class RequestSubmittedScreen extends StatelessWidget {
  const RequestSubmittedScreen({super.key, required this.args});

  final RequestSubmittedArgs args;

  static const navy = Color(0xFF193458);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5E9);
  static const dark = Color(0xFF20252A);
  static const secondary = Color(0xFF737B85);

  static const green = Color(0xFF19764C);
  static const greenLight = Color(0xFFDDF3E7);

  static const amber = Color(0xFF91600F);
  static const amberLight = Color(0xFFFFF3DB);

  static const red = Color(0xFFB42318);
  static const redLight = Color(0xFFFDE8E7);

  static const infoBackground = Color(0xFFE8EDF9);

  String tr(BuildContext context, String value) {
    return AppStrings.of(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,

      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 30, 16, 24),

        children: [
          _buildSuccessHeader(context),

          const SizedBox(height: 12),

          _buildRequestDetails(context),

          const SizedBox(height: 12),

          _buildNotificationInfo(context),

          const SizedBox(height: 12),

          _buildViewRequestsButton(context),

          const SizedBox(height: 12),

          _buildBackHomeButton(context),
        ],
      ),
    );
  }

  Widget _buildSuccessHeader(BuildContext context) {
    final collectorName = args.collectorName?.trim();

    final message = collectorName != null && collectorName.isNotEmpty
        ? tr(
            context,
            '{collector} has been notified about your request.',
          ).replaceAll('{collector}', collectorName)
        : tr(context, 'Your collector has been notified about your request.');

    return Column(
      children: [
        Semantics(
          label: tr(context, 'Request sent'),

          child: Container(
            width: 72,
            height: 72,

            decoration: const BoxDecoration(
              color: greenLight,
              shape: BoxShape.circle,
            ),

            child: const Icon(Icons.check_rounded, color: green, size: 38),
          ),
        ),

        const SizedBox(height: 8),

        Text(
          tr(context, 'Request sent'),

          textAlign: TextAlign.center,

          style: const TextStyle(
            color: navy,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          message,

          textAlign: TextAlign.center,

          style: const TextStyle(color: secondary, fontSize: 13, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildRequestDetails(BuildContext context) {
    final request = args.request;

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: border),
      ),

      child: Column(
        children: [
          _detailRow(tr(context, 'Request ID'), '#${request.requestNumber}'),

          const SizedBox(height: 10),

          _detailRow(
            tr(context, 'Estimated quantity'),
            '${formatRequestWeight(request.estimatedQuantityKg)} kg',
          ),

          const SizedBox(height: 10),

          _detailRow(
            tr(context, 'Bags'),
            request.numberOfBags?.toString() ?? '—',
          ),

          const SizedBox(height: 10),

          _detailRow(
            tr(context, 'Submitted'),

            formatSubmittedDate(
              request.requestedAt,
              todayLabel: tr(context, 'Today'),
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: Text(
                  tr(context, 'Status'),

                  style: const TextStyle(color: secondary, fontSize: 13),
                ),
              ),

              const SizedBox(width: 8),

              _buildStatusBadge(context, request.status),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Expanded(
          child: Text(
            label,

            style: const TextStyle(color: secondary, fontSize: 13),
          ),
        ),

        const SizedBox(width: 12),

        Flexible(
          child: Text(
            value,

            textAlign: TextAlign.right,

            style: const TextStyle(
              color: dark,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(
    BuildContext context,
    CollectionRequestStatus status,
  ) {
    final Color color;
    final Color fill;
    final IconData icon;

    switch (status) {
      case CollectionRequestStatus.pending:
        color = amber;
        fill = amberLight;
        icon = Icons.circle;

      case CollectionRequestStatus.accepted:
        color = green;
        fill = greenLight;
        icon = Icons.circle;

      case CollectionRequestStatus.collected:
        color = green;
        fill = greenLight;
        icon = Icons.check_rounded;

      case CollectionRequestStatus.rejected:
      case CollectionRequestStatus.cancelled:
      case CollectionRequestStatus.notCollected:
        color = red;
        fill = redLight;
        icon = Icons.close_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),

      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Icon(icon, color: color, size: 9),

          const SizedBox(width: 4),

          Text(
            tr(context, status.displayName),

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

  Widget _buildNotificationInfo(BuildContext context) {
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
          'You will get a notification when your collector accepts or collects.',
        ),

        style: const TextStyle(color: navy, fontSize: 13, height: 1.4),
      ),
    );
  }

  Widget _buildViewRequestsButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,

      child: ElevatedButton(
        onPressed: () {
          context.go('/farmer/my-requests');
        },

        style: ElevatedButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),

        child: Text(
          tr(context, 'View my requests'),

          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildBackHomeButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,

      child: OutlinedButton(
        onPressed: () {
          context.go('/farmer');
        },

        style: OutlinedButton.styleFrom(
          foregroundColor: navy,
          backgroundColor: Colors.white,

          side: const BorderSide(color: navy),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),

        child: Text(
          tr(context, 'Back to home'),

          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
