import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../shared/widgets/tea_ledger_confirm_dialog.dart';

import '../../../core/auth/auth_providers.dart';

import 'farmer_notification_controller.dart';
import 'farmer_notification_model.dart';

class FarmerNotificationsScreen extends ConsumerStatefulWidget {
  const FarmerNotificationsScreen({super.key});

  @override
  ConsumerState<FarmerNotificationsScreen> createState() =>
      _FarmerNotificationsScreenState();
}

class _FarmerNotificationsScreenState
    extends ConsumerState<FarmerNotificationsScreen> {
  static const navy = Color(0xFF193458);
  static const green = Color(0xFF19764C);
  static const dark = Color(0xFF20252A);
  static const secondary = Color(0xFF737B85);
  static const border = Color(0xFFE1E5E9);
  static const background = Color(0xFFF5F7FA);

  FarmerNotificationFilter _filter = FarmerNotificationFilter.all;

  final Set<String> _pending = {};
  final CancelToken _cancelToken = CancelToken();

  @override
  void dispose() {
    _cancelToken.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.refresh(farmerNotificationsProvider.future).then((_) {});
    } catch (_) {
      // Provider handles the error state.
    }
  }

  Future<void> _openNotification(FarmerNotification item) async {
    if (_pending.contains(item.id)) return;

    final originalUser = ref.read(authControllerProvider).user;

    setState(() {
      _pending.add(item.id);
    });

    try {
      if (item.isUnread) {
        await ref
            .read(farmerNotificationRepositoryProvider)
            .markAsRead(item.id, cancelToken: _cancelToken);

        if (!mounted) return;

        ref.invalidate(farmerNotificationsProvider);
      }

      if (!mounted) return;

      final auth = ref.read(authControllerProvider);

      if (!auth.isAuthenticated ||
          !auth.isFarmer ||
          auth.user != originalUser) {
        return;
      }

      if (item.isCollection) {
        context.go('/farmer/passbook');
      } else if (item.isSettlement) {
        context.go('/farmer/settlement');
      }
    } catch (error) {
      if (!mounted) return;

      final message = ref
          .read(farmerNotificationRepositoryProvider)
          .getErrorMessage(error);

      showTeaLedgerMessage(context, message, type: TeaLedgerMessageType.error);
    } finally {
      if (mounted) {
        setState(() {
          _pending.remove(item.id);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(farmerNotificationsProvider);

    return ColoredBox(
      color: background,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: _buildFilters(),
          ),

          Expanded(
            child: RefreshIndicator(
              color: navy,
              onRefresh: _refresh,

              child: notifications.when(
                skipLoadingOnReload: false,
                skipLoadingOnRefresh: false,

                loading: () => _buildState(
                  const CircularProgressIndicator(color: navy),
                  'Loading notifications...',
                ),

                error: (error, stackTrace) {
                  return _buildState(
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 42,
                      color: secondary,
                    ),
                    ref
                        .read(farmerNotificationRepositoryProvider)
                        .getErrorMessage(error),
                    retry: true,
                  );
                },

                data: (items) {
                  final filtered = items
                      .where((item) => item.matches(_filter))
                      .toList();

                  if (filtered.isEmpty) {
                    return _buildState(
                      const Icon(
                        Icons.notifications_none_rounded,
                        size: 42,
                        color: secondary,
                      ),
                      'No notifications yet',
                    );
                  }

                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),

                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),

                    itemCount: filtered.length,

                    separatorBuilder: (_, _) => const SizedBox(height: 12),

                    itemBuilder: (context, index) {
                      return _buildNotificationCard(filtered[index]);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(4),

      decoration: BoxDecoration(
        color: const Color(0xFFEFF1F5),
        borderRadius: BorderRadius.circular(10),
      ),

      child: Row(
        children: [
          _buildFilter('All', FarmerNotificationFilter.all),

          _buildFilter('Collections', FarmerNotificationFilter.collections),

          _buildFilter('Settlements', FarmerNotificationFilter.settlements),
        ],
      ),
    );
  }

  Widget _buildFilter(String label, FarmerNotificationFilter value) {
    final selected = _filter == value;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,

        child: Material(
          color: selected ? Colors.white : Colors.transparent,

          borderRadius: BorderRadius.circular(8),

          child: InkWell(
            borderRadius: BorderRadius.circular(8),

            onTap: () {
              setState(() {
                _filter = value;
              });
            },

            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),

              child: Text(
                label,
                textAlign: TextAlign.center,

                style: TextStyle(
                  color: selected ? navy : secondary,
                  fontSize: 13,

                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(FarmerNotification item) {
    final icon = item.isCollection
        ? Icons.check_rounded
        : item.isSettlement
        ? Icons.description_outlined
        : Icons.notifications_none_rounded;

    final iconBackground = item.isCollection
        ? const Color(0xFFDDF2E8)
        : const Color(0xFFD9E5FC);

    final iconColor = item.isCollection ? green : navy;

    return Semantics(
      button: true,
      label: item.isUnread ? 'Unread notification' : 'Read notification',

      child: Material(
        color: Colors.white,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: border),
        ),

        child: InkWell(
          borderRadius: BorderRadius.circular(12),

          onTap: _pending.contains(item.id)
              ? null
              : () => _openNotification(item),

          child: Padding(
            padding: const EdgeInsets.all(14),

            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Container(
                  width: 40,
                  height: 40,

                  decoration: BoxDecoration(
                    color: iconBackground,
                    shape: BoxShape.circle,
                  ),

                  child: Icon(icon, color: iconColor, size: 22),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        item.displayTitle,

                        style: const TextStyle(
                          fontSize: 14,
                          color: dark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        item.message,

                        style: const TextStyle(
                          fontSize: 13,
                          color: secondary,
                          height: 1.25,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        _formatTime(item),

                        style: const TextStyle(fontSize: 11, color: secondary),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                if (_pending.contains(item.id))
                  const SizedBox(
                    width: 12,
                    height: 12,

                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: navy,
                    ),
                  )
                else
                  SizedBox(
                    width: 8,
                    height: 14,

                    child: item.isUnread
                        ? const Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: navy,
                                shape: BoxShape.circle,
                              ),
                              child: SizedBox(width: 8, height: 8),
                            ),
                          )
                        : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(FarmerNotification item) {
    final now = DateTime.now().toUtc();

    final difference = now.difference(item.createdAt);

    if (difference.isNegative || difference.inMinutes < 1) {
      return 'Just now';
    }

    if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    }

    final sriLankaNow = now.add(const Duration(hours: 5, minutes: 30));

    final date = item.sriLankaCreatedAt;

    return DateFormat(
      date.year == sriLankaNow.year ? 'd MMM' : 'd MMM yyyy',
      'en',
    ).format(date);
  }

  Widget _buildState(Widget icon, String message, {bool retry = false}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),

      padding: const EdgeInsets.all(24),

      children: [
        const SizedBox(height: 60),

        Center(child: icon),

        const SizedBox(height: 16),

        Text(
          message,
          textAlign: TextAlign.center,

          style: const TextStyle(fontSize: 14, color: secondary),
        ),

        if (retry) ...[
          const SizedBox(height: 16),

          Center(
            child: OutlinedButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ),
        ],
      ],
    );
  }
}
