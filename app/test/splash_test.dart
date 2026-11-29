import 'package:calendar_check/core/api.dart';
import 'package:calendar_check/core/models.dart';
import 'package:calendar_check/core/providers.dart';
import 'package:calendar_check/main.dart';
import 'package:calendar_check/screens/auth_screen.dart';
import 'package:calendar_check/widgets/splash_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app.dart';

const _gold = Color(0xFFFFD166);
final _shadow = const Color(0xFF2B2D9E).withValues(alpha: 0.28);

Finder get _painted => find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is SplashPainter,
);

SplashPainter _painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(_painted).painter! as SplashPainter;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('línea de tiempo', () {
    test(
      'splashSeg: 0 antes de empezar, 1 al terminar y sin salirse de rango',
      () {
        expect(splashSeg(0.0, 1.0, 0.5), 0);
        expect(splashSeg(1.0, 1.0, 0.5), 0);
        expect(splashSeg(1.25, 1.0, 0.5), closeTo(0.5, 1e-9));
        expect(splashSeg(1.5, 1.0, 0.5), 1);
        expect(splashSeg(9.0, 1.0, 0.5), 1);
      },
    );

    test('splashSeg aplica la curva', () {
      expect(splashSeg(0.25, 0.0, 0.5, Curves.easeIn), lessThan(0.5));
      expect(splashSeg(0.25, 0.0, 0.5, Curves.easeOut), greaterThan(0.5));
    });

    test('el tachado cae después de las cuatro rayas', () {
      expect(splashSlashMoment, greaterThan(0.40 + 0.38));
      expect(splashFullSeconds, greaterThan(splashSlashMoment + 1));
    });
  });

  group('SplashPainter', () {
    Future<void> draw(WidgetTester tester, double t) => tester.pumpWidget(
      testApp(
        home: SizedBox(
          width: 360,
          height: 760,
          child: CustomPaint(
            painter: SplashPainter(
              t: t,
              name: 'Rayita',
              tagline: 'Hábitos día a día',
              nameStyle: const TextStyle(fontSize: 25),
              tagStyle: const TextStyle(fontSize: 10.5),
            ),
          ),
        ),
      ),
    );

    RenderObject target(WidgetTester tester) => tester.renderObject(_painted);

    testWidgets(
      'al empezar no se dibuja nada (sigue el color liso del arranque)',
      (tester) async {
        await draw(tester, 0);
        // Solo se mueve y escala el lienzo; no se dibuja ninguna figura ni texto.
        for (final draw in [
          #drawLine,
          #drawCircle,
          #drawRect,
          #drawParagraph,
        ]) {
          expect(
            target(tester),
            paintsExactlyCountTimes(draw, 0),
            reason: '$draw',
          );
        }
      },
    );

    testWidgets('las rayas aparecen una a una (cada una con su sombra)', (
      tester,
    ) async {
      await draw(tester, 0.15); // solo la primera raya ha empezado
      expect(target(tester), paintsExactlyCountTimes(#drawLine, 2));
      await draw(tester, 0.5); // las cuatro, con sombra
      expect(target(tester), paintsExactlyCountTimes(#drawLine, 8));
    });

    testWidgets('antes del tachado solo hay rayas blancas y sus sombras', (
      tester,
    ) async {
      await draw(tester, 0.7);
      expect(target(tester), paintsExactlyCountTimes(#drawLine, 8));
      expect(
        target(tester),
        paints
          ..line(color: _shadow)
          ..line(color: _shadow)
          ..line(color: _shadow)
          ..line(color: _shadow)
          ..line(color: Colors.white)
          ..line(color: Colors.white)
          ..line(color: Colors.white)
          ..line(color: Colors.white),
      );
    });

    testWidgets('al final las rayas quedan tachadas por la diagonal dorada', (
      tester,
    ) async {
      await draw(tester, splashFullSeconds);
      expect(target(tester), paintsExactlyCountTimes(#drawLine, 10));
      expect(
        target(tester),
        paints
          ..line(color: _shadow)
          ..line(color: _shadow)
          ..line(color: _shadow)
          ..line(color: _shadow)
          ..line(color: Colors.white)
          ..line(color: Colors.white)
          ..line(color: Colors.white)
          ..line(color: Colors.white)
          ..line(color: _shadow)
          ..line(color: _gold),
      );
    });

    testWidgets('justo al tachar hay un destello que recorre la diagonal', (
      tester,
    ) async {
      await draw(tester, 1.3);
      // 8 de las rayas + 2 de la diagonal + 1 del destello.
      expect(target(tester), paintsExactlyCountTimes(#drawLine, 11));
    });

    testWidgets(
      'el degradado de la marca aparece poco a poco sobre el color liso',
      (tester) async {
        await draw(tester, 0.3);
        expect(target(tester), paints..rect());
      },
    );

    testWidgets('la respiración solo agranda el logo, no lo mueve de lugar', (
      tester,
    ) async {
      await draw(tester, splashFullSeconds);
      final still = tester.getSize(_painted);
      await tester.pumpWidget(
        testApp(
          home: SizedBox(
            width: 360,
            height: 760,
            child: CustomPaint(
              painter: SplashPainter(
                t: splashFullSeconds,
                breath: 1,
                name: 'Rayita',
                tagline: 'x',
                nameStyle: const TextStyle(fontSize: 25),
                tagStyle: const TextStyle(fontSize: 10),
              ),
            ),
          ),
        ),
      );
      expect(tester.getSize(_painted), still);
    });

    testWidgets('repinta si cambia el instante', (tester) async {
      final a = SplashPainter(
        t: 1,
        name: 'R',
        tagline: 't',
        nameStyle: const TextStyle(),
        tagStyle: const TextStyle(),
      );
      final b = SplashPainter(
        t: 1.1,
        name: 'R',
        tagline: 't',
        nameStyle: const TextStyle(),
        tagStyle: const TextStyle(),
      );
      expect(b.shouldRepaint(a), isTrue);
      expect(a.shouldRepaint(a), isFalse);
    });
  });

  group('SplashGate', () {
    Widget gate({
      Widget? destination,
      bool failed = false,
      Object? error,
      VoidCallback? onRetry,
      SplashMode mode = SplashMode.full,
    }) => ProviderScope(
      overrides: [splashModeProvider.overrideWithValue(mode)],
      child: testApp(
        home: SplashGate(
          destination: destination,
          failed: failed,
          error: error,
          onRetry: onRetry ?? () {},
        ),
      ),
    );

    const home = Text('pantalla-lista');

    testWidgets(
      'con la sesión lista, el arranque completo se abre y deja la pantalla',
      (tester) async {
        await tester.pumpWidget(gate(destination: home));
        // Durante la intro la pantalla aún no se ve: la cubre el arranque.
        await tester.pump(const Duration(milliseconds: 500));
        expect(_painted, findsOneWidget);
        await tester.pump(const Duration(milliseconds: 2500));
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();
        expect(_painted, findsNothing);
        expect(find.text('pantalla-lista'), findsOneWidget);
      },
    );

    testWidgets(
      'la pantalla se construye debajo poco antes de abrirse, no al inicio',
      (tester) async {
        await tester.pumpWidget(gate(destination: home));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('pantalla-lista'), findsNothing);
        await tester.pump(const Duration(milliseconds: 1500)); // pasa el 75 %
        expect(find.text('pantalla-lista'), findsOneWidget);
        expect(
          _painted,
          findsOneWidget,
          reason: 'todavía cubierta por el arranque',
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets('el arranque rápido dura menos', (tester) async {
      await tester.pumpWidget(gate(destination: home, mode: SplashMode.quick));
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(_painted, findsNothing);
      expect(find.text('pantalla-lista'), findsOneWidget);
    });

    testWidgets(
      'si la sesión tarda, espera respirando y no se abre hasta tenerla',
      (tester) async {
        await tester.pumpWidget(gate());
        await tester.pump(const Duration(milliseconds: 2600));
        await tester.pump(const Duration(seconds: 3));
        expect(_painted, findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(_painter(tester).t, closeTo(splashFullSeconds, 0.01));

        // Llega la sesión: se abre.
        await tester.pumpWidget(gate(destination: home));
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();
        expect(find.text('pantalla-lista'), findsOneWidget);
        expect(_painted, findsNothing);
      },
    );

    testWidgets('tras 8 segundos esperando avisa que está conectando', (
      tester,
    ) async {
      await tester.pumpWidget(gate());
      await tester.pump(const Duration(milliseconds: 2600));
      expect(find.text('Conectando…'), findsNothing);
      await tester.pump(const Duration(seconds: 8));
      expect(find.text('Conectando…'), findsOneWidget);
    });

    testWidgets(
      'sin conexión muestra el aviso y "Reintentar", sin mandar a iniciar sesión',
      (tester) async {
        var retries = 0;
        await tester.pumpWidget(
          gate(
            failed: true,
            error: DioException(
              requestOptions: RequestOptions(path: '/me'),
              type: DioExceptionType.connectionError,
            ),
            onRetry: () => retries++,
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          find.text('Reintentar'),
          findsNothing,
          reason: 'primero termina la intro',
        );
        await tester.pump(const Duration(milliseconds: 2600));
        expect(find.text('Reintentar'), findsOneWidget);
        expect(find.byType(FilledButton), findsOneWidget);

        await tester.tap(find.text('Reintentar'));
        expect(retries, 1);
      },
    );

    testWidgets('si falla y luego llega la sesión, se abre', (tester) async {
      await tester.pumpWidget(gate(failed: true, error: StateError('x')));
      await tester.pump(const Duration(milliseconds: 2600));
      expect(find.text('Reintentar'), findsOneWidget);
      await tester.pumpWidget(gate(destination: home));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      expect(find.text('pantalla-lista'), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);
    });

    testWidgets(
      'con "reducir movimiento" es un fundido corto, sin rayas animadas',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );

        await tester.pumpWidget(gate(destination: home));
        await tester.pump(const Duration(milliseconds: 10));
        // El logo ya está completo desde el primer cuadro.
        expect(_painter(tester).t, splashFullSeconds);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(_painted, findsNothing);
        expect(find.text('pantalla-lista'), findsOneWidget);
      },
    );

    testWidgets('mientras se abre, el arranque ya no recibe toques', (
      tester,
    ) async {
      await tester.pumpWidget(gate(destination: home));
      await tester.pump(const Duration(milliseconds: 2600));
      final ignoring = tester.widget<IgnorePointer>(
        find.ancestor(of: _painted, matching: find.byType(IgnorePointer)).first,
      );
      expect(ignoring.ignoring, isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('tiene etiqueta de accesibilidad con el nombre de la app', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(gate());
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.bySemanticsLabel('Rayita'), findsOneWidget);
      handle.dispose();
    });
  });

  group('modo guardado', () {
    test('la primera vez es completo y las siguientes, rápido', () async {
      expect(await loadSplashMode(), SplashMode.full);
      expect(await loadSplashMode(), SplashMode.quick);
      expect(await loadSplashMode(), SplashMode.quick);
    });

    test('si ya se vio antes, empieza en rápido', () async {
      SharedPreferences.setMockInitialValues({'splash_seen': true});
      expect(await loadSplashMode(), SplashMode.quick);
    });
  });

  group('AppRoot', () {
    Widget root(Api api) => ProviderScope(
      overrides: [
        apiProvider.overrideWithValue(api),
        splashModeProvider.overrideWithValue(SplashMode.quick),
      ],
      child: testApp(home: const AppRoot()),
    );

    testWidgets(
      'sin sesión guardada, tras el arranque aparece el inicio de sesión',
      (tester) async {
        await tester.pumpWidget(root(_FakeApi(session: null)));
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.byType(AuthScreen), findsOneWidget);
        expect(_painted, findsNothing);
      },
    );

    testWidgets('sin conexión no se pierde la sesión: avisa y reintenta', (
      tester,
    ) async {
      final api = _FakeApi(failures: 1);
      await tester.pumpWidget(root(api));
      await tester.pump(const Duration(milliseconds: 1200));
      // Se queda en el arranque con el aviso, no en el inicio de sesión.
      expect(find.byType(AuthScreen), findsNothing);
      expect(find.text('Reintentar'), findsOneWidget);
      expect(api.restoreCalls, 1);

      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(api.restoreCalls, 2);
      expect(find.byType(AuthScreen), findsOneWidget);
    });
  });
}

class _FakeApi extends Api {
  _FakeApi({this.session, this.failures = 0});

  final User? session;

  /// Cuántas veces falla restoreSession antes de funcionar.
  final int failures;
  int restoreCalls = 0;

  @override
  Future<User?> restoreSession() async {
    restoreCalls++;
    if (restoreCalls <= failures) {
      throw DioException(
        requestOptions: RequestOptions(path: '/me'),
        type: DioExceptionType.connectionError,
      );
    }
    return session;
  }

  @override
  Future<AppConfig> fetchConfig() async => AppConfig.empty;
}
