import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/locale.dart';
import 'core/providers.dart';
import 'core/theme.dart';
import 'screens/auth_screen.dart';
import 'screens/habits_screen.dart';
import 'screens/web_locked_screen.dart';
import 'screens/verify_email_screen.dart';
import 'widgets/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  // Completo la primera vez tras instalar; rápido en los siguientes arranques.
  final splash = await loadSplashMode();
  runApp(
    ProviderScope(
      overrides: [splashModeProvider.overrideWithValue(splash)],
      child: const CalendarCheckApp(),
    ),
  );
}

class CalendarCheckApp extends ConsumerWidget {
  const CalendarCheckApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      locale: ref.watch(localeProvider),
      // Modo automático: español si el sistema está en español; si no, inglés.
      localeResolutionCallback: (device, _) => resolveSystemLocale(device),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AppRoot(),
    );
  }
}

/// Decide qué pantalla ve la persona según su sesión, detrás del arranque animado.
class AppRoot extends ConsumerWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final (destination, failed, error) = auth.when(
      loading: () => (null, false, null),
      // Sin conexión no es "sin sesión": se queda en el arranque con "Reintentar".
      error: (e, _) => (null, true, e),
      data: (user) {
        final Widget screen;
        if (user == null) {
          screen = const AuthScreen();
        } else if (user.emailVerified) {
          // Sin correo verificado solo se ve la pantalla del código.
          // La web es un extra para quien quitó los anuncios.
          screen = ref.watch(webRequiresPurchaseProvider) && !user.adsRemoved
              ? const WebLockedScreen()
              : const HabitsScreen();
        } else {
          screen = VerifyEmailScreen(user: user);
        }
        return (screen, false, null);
      },
    );
    return SplashGate(
      destination: destination,
      failed: failed,
      error: error,
      onRetry: () => ref.invalidate(authProvider),
    );
  }
}
