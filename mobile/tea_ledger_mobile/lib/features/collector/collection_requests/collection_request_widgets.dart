import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'collection_request_model.dart';

// Shared by the Collection Requests and Request Details screens.
const requestNavy = Color(0xFF193358);
const requestBackground = Color(0xFFF5F7FA);
const requestBorder = Color(0xFFE1E5EB);
const requestMuted = Color(0xFF68717D);
const requestText = Color(0xFF17212C);
const requestGreen = Color(0xFF19764C);
const requestRed = Color(0xFFB42318);
const requestAmber = Color(0xFF965700);

String requestWeight(double value) =>
    '${NumberFormat('#,##0.##', 'en').format(value)} kg';

// The same short reference the farmer sees for this request.
String requestReference(CollectionRequest request) {
  final id = request.id.replaceAll('-', '').toUpperCase();

  return '#TR-${id.length > 8 ? id.substring(0, 8) : id}';
}

// Dates are shown in Sri Lanka time, whatever the phone is set to.
String requestDate(DateTime date) {
  const offset = Duration(hours: 5, minutes: 30);

  final local = date.toUtc().add(offset);
  final now = DateTime.now().toUtc().add(offset);

  final today = DateTime.utc(now.year, now.month, now.day);
  final requestDay = DateTime.utc(local.year, local.month, local.day);

  final time = DateFormat('HH:mm', 'en').format(local);

  if (requestDay == today) return 'Today $time';

  if (requestDay == today.subtract(const Duration(days: 1))) {
    return 'Yesterday $time';
  }

  return DateFormat('dd/MM/yyyy HH:mm', 'en').format(local);
}

class RequestAvatar extends StatelessWidget {
  const RequestAvatar({super.key, required this.request, this.radius = 20});

  final CollectionRequest request;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFD8E4FC),
      child: Text(
        request.initials,
        style: TextStyle(
          color: requestNavy,
          fontSize: radius * 0.65,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class RequestStatusBadge extends StatelessWidget {
  const RequestStatusBadge({super.key, required this.status});

  final CollectionRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = switch (status) {
      CollectionRequestStatus.pending => (
        requestAmber,
        const Color(0xFFFFF1D8),
      ),
      CollectionRequestStatus.accepted => (
        requestGreen,
        const Color(0xFFDCF2E7),
      ),
      CollectionRequestStatus.collected => (
        const Color(0xFF176B87),
        const Color(0xFFE1F3F8),
      ),
      CollectionRequestStatus.rejected ||
      CollectionRequestStatus.cancelled ||
      CollectionRequestStatus.notCollected => (
        requestRed,
        const Color(0xFFFDECEA),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),

          const SizedBox(width: 4),

          Text(
            status.displayName,
            style: TextStyle(
              color: foreground,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
