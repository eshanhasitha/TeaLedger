import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/sync/sync_queue.dart';

import '../collection_requests/collection_request_model.dart';
import '../collection_requests/collection_request_repository.dart';

import '../dashboard/collector_today_provider.dart';

import 'farmer_controller.dart';
import 'farmer_model.dart';

class FarmerDetailsScreen extends ConsumerStatefulWidget {
  const FarmerDetailsScreen({required this.farmerId, super.key});

  final String farmerId;

  @override
  ConsumerState<FarmerDetailsScreen> createState() =>
      _FarmerDetailsScreenState();
}

class _FarmerDetailsScreenState extends ConsumerState<FarmerDetailsScreen> {
  static const navy = Color(0xFF193358);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5EB);
  static const secondary = Color(0xFF68717D);
  static const dark = Color(0xFF17212C);

  static const green = Color(0xFF19764C);
  static const lightGreen = Color(0xFFDCF2E7);

  static const red = Color(0xFFB42318);

  static const avatarBackground = Color(0xFFD8E4FC);

  final _numberFormat = NumberFormat('#,##0.##', 'en');

  bool _openingAction = false;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (mounted) {
        _load();
      }
    });
  }

  @override
  void didUpdateWidget(covariant FarmerDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.farmerId != widget.farmerId) {
      Future.microtask(() {
        if (mounted) {
          _load();
        }
      });
    }
  }

  Future<void> _load() async {
    await ref.read(farmerControllerProvider).loadFarmerDetails(widget.farmerId);
  }

  String _formatWeight(double? weight) {
    if (weight == null) return '—';

    return '${_numberFormat.format(weight)} kg';
  }

  String _formatMoney(double? amount) {
    if (amount == null) return '—';

    return 'Rs. ${_numberFormat.format(amount)}';
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(backgroundColor: background, body: SizedBox.shrink());
  }
}
