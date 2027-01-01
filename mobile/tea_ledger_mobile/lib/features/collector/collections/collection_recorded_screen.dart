import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class CollectionRecordedScreen extends StatelessWidget {
  const CollectionRecordedScreen({
    super.key,
    required this.farmerName,
    required this.netWeight,
    required this.recordedAt,
    required this.isVerified,
    required this.onNextRequest,
    required this.onBackToToday,
    this.isLoading = false,
    this.syncError,
  });

  final String farmerName;
  final double netWeight;
  final DateTime recordedAt;
  final bool isVerified;

  final VoidCallback onNextRequest;
  final VoidCallback onBackToToday;

  final bool isLoading;
  final String? syncError;

  static const navy = Color(0xFF193358);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5EB);
  static const secondary = Color(0xFF68717D);

  static const green = Color(0xFF19764C);
  static const lightGreen = Color(0xFFDCF2E7);

  static const amber = Color(0xFFA65D08);
  static const lightAmber = Color(0xFFFFF1D8);

  static const lightBlue = Color(0xFFE8EDF9);

  String _formatRecordedAt() {
    const offset = Duration(hours: 5, minutes: 30);

    final date = recordedAt.toUtc().add(offset);
    final now = DateTime.now().toUtc().add(offset);

    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;

    if (isToday) {
      return 'Today, ${DateFormat('HH:mm').format(date)}';
    }

    return DateFormat('dd MMM yyyy, HH:mm').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 30, 16, 24),
        children: [
          _buildStatusIcon(),

          const SizedBox(height: 10),

          _buildHeading(),

          const SizedBox(height: 6),

          _buildDescription(),

          const SizedBox(height: 14),

          _buildSummaryCard(),

          if (!isVerified) ...[
            const SizedBox(height: 12),
            _buildSyncInformation(),
          ],

          const SizedBox(height: 12),

          _buildNextRequestButton(),

          const SizedBox(height: 12),

          _buildBackButton(),
        ],
      ),
    );
  }

  Widget _buildStatusIcon() {
    return Center(
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: isVerified ? lightGreen : lightAmber,
          shape: BoxShape.circle,
        ),
        child: Icon(
          isVerified ? Icons.check_rounded : Icons.schedule_rounded,
          size: 40,
          color: isVerified ? green : amber,
        ),
      ),
    );
  }

  Widget _buildHeading() {
    return Text(
      isVerified ? 'Collection recorded' : 'Collection saved locally',
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: navy,
      ),
    );
  }

  Widget _buildDescription() {
    return Text(
      isVerified
          ? '$farmerName’s collection has been '
                'verified by the server.'
          : 'Measurements for $farmerName are '
                'saved securely on this device.',
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 13, color: secondary, height: 1.4),
    );
  }

  Widget _buildSummaryCard() {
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
          _detailRow('Farmer', farmerName),

          const SizedBox(height: 9),

          _detailRow(
            'Net weight',
            '${NumberFormat('#,##0.00#').format(netWeight)} kg',
            bold: true,
          ),

          const SizedBox(height: 9),

          _detailRow('Recorded', _formatRecordedAt()),

          const SizedBox(height: 9),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Status',
                  style: TextStyle(fontSize: 13, color: secondary),
                ),
              ),

              _buildStatusBadge(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool bold = false}) {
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
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isVerified ? lightGreen : lightAmber,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isVerified ? Icons.check : Icons.schedule,
            size: 12,
            color: isVerified ? green : amber,
          ),

          const SizedBox(width: 4),

          Text(
            isVerified ? 'Verified' : 'Awaiting sync',
            style: TextStyle(fontSize: 11, color: isVerified ? green : amber),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncInformation() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: lightBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.cloud_upload_outlined, color: navy, size: 20),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'The farmer’s passbook will update '
                  'after successful server synchronization.',
                  style: TextStyle(color: navy, fontSize: 13, height: 1.4),
                ),

                if (syncError != null) ...[
                  const SizedBox(height: 6),

                  Text(
                    syncError!,
                    style: const TextStyle(color: amber, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextRequestButton() {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onNextRequest,
        style: ElevatedButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text(
                'Next request',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }

  Widget _buildBackButton() {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: isLoading ? null : onBackToToday,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: navy,
          side: const BorderSide(color: navy),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: const Text(
          'Back to today list',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
