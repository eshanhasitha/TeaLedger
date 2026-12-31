import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Shows a confirmation dialog styled with the TeaLedger color palette.
Future<bool> showTeaLedgerConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String cancelLabel = 'Cancel',
  String confirmLabel = 'Confirm',
  bool destructive = false,
  Widget? content,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: TeaLedgerTheme.textDark,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          content:
              content ??
              Text(
                message,
                style: const TextStyle(
                  color: Color(0xFF526057),
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF193358),
              ),
              child: Text(cancelLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF193358),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(confirmLabel),
            ),
          ],
        ),
      ) ??
      false;
}

Future<bool?> showTeaLedgerCustomConfirmDialog({
  required BuildContext context,
  required String title,
  required Widget content,
  required String confirmLabel,
  bool destructive = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        title,
        style: const TextStyle(
          color: TeaLedgerTheme.textDark,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: content,
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF193358)),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF193358),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}

enum TeaLedgerMessageType { success, error, info }

void showTeaLedgerMessage(
  BuildContext context,
  String message, {
  TeaLedgerMessageType type = TeaLedgerMessageType.info,
}) {
  final (background, icon) = switch (type) {
    TeaLedgerMessageType.success => (
      const Color(0xFF1B5E20),
      Icons.check_circle_outline,
    ),
    TeaLedgerMessageType.error => (
      const Color(0xFFB42318),
      Icons.error_outline,
    ),
    TeaLedgerMessageType.info => (const Color(0xFF193358), Icons.info_outline),
  };

  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: background,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}
