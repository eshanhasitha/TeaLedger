import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:material_ui/material_ui.dart' as material_ui;

import '../core/auth/auth_providers.dart';
import '../core/localization/locale_controller.dart';
import 'routes.dart';
import 'theme.dart';

class TeaLedgerApp extends ConsumerStatefulWidget {
  const TeaLedgerApp({super.key});

  @override
  ConsumerState<TeaLedgerApp> createState() => _TeaLedgerAppState();
}

class _TeaLedgerAppState extends ConsumerState<TeaLedgerApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.deferFirstFrame();

    Future.microtask(() async {
      try {
        if (mounted) {
          try {
            await ref.read(localeControllerProvider.notifier).restoreLanguage();
          } catch (_) {
            // Keep the default English locale if preference storage is unavailable.
          }

          if (mounted) {
            await ref.read(authControllerProvider).restoreSession();
          }
        }
      } finally {
        WidgetsBinding.instance.allowFirstFrame();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(localeControllerProvider);

    return material_ui.MaterialApp.router(
      title: 'TeaLedger',
      debugShowCheckedModeBanner: false,
      theme: TeaLedgerTheme.light,
      routerConfig: router,
      locale: locale,
      localizationsDelegates: [
        GlobalWidgetsLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        ...material_ui.GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: const [Locale('en'), Locale('si')],
    );
  }
}
