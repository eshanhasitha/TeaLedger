import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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

    Future.microtask(() async {
      if (!mounted) return;

      try {
        await ref.read(localeControllerProvider.notifier).restoreLanguage();
      } catch (_) {
        // Keep the default English locale
        // if preference storage is unavailable.
      }

      if (!mounted) return;

      await ref.read(authControllerProvider).restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(localeControllerProvider);

    return MaterialApp.router(
      title: 'TeaLedger',
      debugShowCheckedModeBanner: false,
      theme: TeaLedgerTheme.light,
      routerConfig: router,
      locale: locale,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('si')],
    );
  }
}
