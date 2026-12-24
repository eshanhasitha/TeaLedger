import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/sync/sync_queue.dart';

class OfflineSyncBanner extends ConsumerStatefulWidget {
  const OfflineSyncBanner({super.key});

  @override
  ConsumerState<OfflineSyncBanner> createState() => _OfflineSyncBannerState();
}

class _OfflineSyncBannerState extends ConsumerState<OfflineSyncBanner> {
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _hideTimer;
  bool? _online;
  bool _visible = false;
  int _pending = 0;

  @override
  void initState() {
    super.initState();
    _subscription = Connectivity().onConnectivityChanged.listen(
      _onConnectivity,
    );
    unawaited(_initialize());
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _initialize() async {
    final results = await Connectivity().checkConnectivity();
    final online = results.any((result) => result != ConnectivityResult.none);
    final userId = ref.read(authControllerProvider).user?.userId;
    final pending = userId == null
        ? 0
        : (await SyncQueue().pending(userId)).length;
    if (!mounted) return;
    setState(() {
      _online = online;
      _pending = pending;
    });
    if (!online) _showForFiveSeconds();
  }

  Future<void> _onConnectivity(List<ConnectivityResult> results) async {
    final online = results.any((result) => result != ConnectivityResult.none);
    if (_online == online) return;
    final userId = ref.read(authControllerProvider).user?.userId;
    final pending = userId == null
        ? 0
        : (await SyncQueue().pending(userId)).length;
    if (!mounted) return;
    setState(() {
      _online = online;
      _pending = pending;
      _visible = true;
    });
    _showForFiveSeconds();
  }

  void _showForFiveSeconds() {
    _hideTimer?.cancel();
    if (mounted) setState(() => _visible = true);
    _hideTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible || _online == null) return const SizedBox.shrink();

    final online = _online!;
    final foreground = online
        ? const Color(0xFF28683A)
        : const Color(0xFF725000);
    final background = online
        ? const Color(0xFFE5F4E8)
        : const Color(0xFFFFF1CC);
    final message = online
        ? (_pending > 0
              ? 'Connection restored · $_pending item(s) ready to sync'
              : 'Connection restored')
        : (_pending > 0
              ? 'You are offline · $_pending item(s) saved on this device'
              : 'You are offline');

    return Material(
      color: background,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Icon(
              online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
              size: 20,
              color: foreground,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
