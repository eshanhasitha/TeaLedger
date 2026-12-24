import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_l10n;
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

    return MaterialApp.router(
      title: 'TeaLedger',
      debugShowCheckedModeBanner: false,
      theme: TeaLedgerTheme.light,
      routerConfig: router,
      locale: locale,
      localizationsDelegates: [
        // Screens that use Flutter's Material library (such as
        // ChangePasswordScreen) need Flutter's MaterialLocalizations type.
        // ignore: deprecated_member_use
        flutter_l10n.GlobalMaterialLocalizations.delegate,
        flutter_l10n.GlobalWidgetsLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: const [Locale('en'), Locale('si')],
    );
  }
}
