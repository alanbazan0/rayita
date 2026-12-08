import 'package:calendar_check/core/api.dart';
import 'package:calendar_check/core/links.dart';
import 'package:calendar_check/core/models.dart';
import 'package:calendar_check/core/providers.dart';
import 'package:calendar_check/main.dart';
import 'package:calendar_check/screens/habits_screen.dart';
import 'package:calendar_check/screens/web_locked_screen.dart';
import 'package:calendar_check/widgets/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

class _FakeApi extends Api {
  _FakeApi(this.user);

  User? user;
  int restoreCalls = 0;
  int logouts = 0;

  @override
  Future<User?> restoreSession() async {
    restoreCalls++;
    return user;
  }

  @override
  Future<void> logout() async => logouts++;

  @override
  Future<List<Habit>> habits() async => const [];

  @override
  Future<AppConfig> fetchConfig() async => AppConfig.empty;
}

User _user({required bool adsRemoved}) => User(
  id: 1,
  name: 'Ana',
  email: 'ana@example.com',
  emailVerified: true,
  adsRemoved: adsRemoved,
);

void main() {
  Future<void> pumpRoot(
    WidgetTester tester,
    _FakeApi api, {
    bool webRequiresPurchase = true,
    List<Uri>? opened,
  }) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiProvider.overrideWithValue(api),
          splashModeProvider.overrideWithValue(SplashMode.quick),
          webRequiresPurchaseProvider.overrideWithValue(webRequiresPurchase),
          linkOpenerProvider.overrideWithValue((uri) async {
            opened?.add(uri);
            return true;
          }),
        ],
        child: testApp(home: const AppRoot()),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  testWidgets('en la web, sin la compra se ve el aviso y no los hábitos', (
    tester,
  ) async {
    await pumpRoot(tester, _FakeApi(_user(adsRemoved: false)));

    expect(find.byType(WebLockedScreen), findsOneWidget);
    expect(find.byType(HabitsScreen), findsNothing);
    expect(
      find.text('La web es para quienes quitaron los anuncios'),
      findsOneWidget,
    );
  });

  testWidgets('en la web, con la compra entra a los hábitos', (tester) async {
    await pumpRoot(tester, _FakeApi(_user(adsRemoved: true)));

    expect(find.byType(HabitsScreen), findsOneWidget);
    expect(find.byType(WebLockedScreen), findsNothing);
  });

  testWidgets(
    'fuera de la web (Android) no hay bloqueo aunque no haya compra',
    (tester) async {
      await pumpRoot(
        tester,
        _FakeApi(_user(adsRemoved: false)),
        webRequiresPurchase: false,
      );

      expect(find.byType(HabitsScreen), findsOneWidget);
      expect(find.byType(WebLockedScreen), findsNothing);
    },
  );

  testWidgets('el botón abre la ficha de Google Play', (tester) async {
    final opened = <Uri>[];
    await pumpRoot(tester, _FakeApi(_user(adsRemoved: false)), opened: opened);

    await tester.tap(find.text('Abrir en Google Play'));
    await tester.pump();

    expect(opened, [playStoreUri]);
    expect(playStoreUri.toString(), contains('id=com.rayita.app'));
  });

  testWidgets('«Ya lo compré» vuelve a consultar la cuenta y entra', (
    tester,
  ) async {
    final api = _FakeApi(_user(adsRemoved: false));
    await pumpRoot(tester, api);
    expect(find.byType(WebLockedScreen), findsOneWidget);

    api.user = _user(adsRemoved: true); // la compra ya consta en el servidor
    await tester.tap(find.text('Ya lo compré, actualizar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(api.restoreCalls, 2);
    expect(find.byType(HabitsScreen), findsOneWidget);
  });

  testWidgets('«Usar otra cuenta» cierra la sesión', (tester) async {
    final api = _FakeApi(_user(adsRemoved: false));
    await pumpRoot(tester, api);

    await tester.tap(find.text('Usar otra cuenta'));
    await tester.pump();

    expect(api.logouts, 1);
  });

  testWidgets('el aviso también sale en inglés', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiProvider.overrideWithValue(_FakeApi(null))],
        child: testApp(
          locale: const Locale('en'),
          home: const WebLockedScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('The web is for people who removed the ads'),
      findsOneWidget,
    );
    expect(find.text('Open in Google Play'), findsOneWidget);
  });

  group('sin sesión en la web no se crean cuentas', () {
    testWidgets('la bienvenida ofrece entrar y Google Play, no crear cuenta', (
      tester,
    ) async {
      final opened = <Uri>[];
      await pumpRoot(tester, _FakeApi(null), opened: opened);

      expect(find.text('Crear una cuenta'), findsNothing);
      expect(find.text('Entrar'), findsOneWidget);
      expect(find.textContaining('quitaron los anuncios'), findsOneWidget);

      await tester.tap(find.text('Abrir en Google Play'));
      await tester.pump();
      expect(opened, [playStoreUri]);
    });

    testWidgets('el formulario de entrada no enlaza a crear cuenta', (
      tester,
    ) async {
      await pumpRoot(tester, _FakeApi(null));

      await tester.tap(find.text('Entrar'));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Crear una cuenta'), findsNothing);
      expect(find.text('Registrarme'), findsNothing);
    });

    testWidgets('en Android sí se puede crear cuenta', (tester) async {
      await pumpRoot(tester, _FakeApi(null), webRequiresPurchase: false);

      expect(find.text('Crear una cuenta'), findsOneWidget);
      expect(find.text('Abrir en Google Play'), findsNothing);
    });
  });
}
