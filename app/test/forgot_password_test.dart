import 'package:calendar_check/core/api.dart';
import 'package:calendar_check/core/models.dart';
import 'package:calendar_check/core/providers.dart';
import 'package:calendar_check/screens/forgot_password_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

const _user = User(
  id: 1,
  name: 'Ana',
  email: 'ana@example.com',
  emailVerified: true,
);

class FakeApi extends Api {
  final List<String> forgot = [];
  final List<List<String>> resets = [];

  @override
  Future<User?> restoreSession() async => null;

  @override
  Future<int> forgotPassword(String email) async {
    forgot.add(email);
    return 60;
  }

  @override
  Future<User> resetPassword(
    String email,
    String code,
    String password,
    String confirmation,
  ) async {
    resets.add([email, code, password, confirmation]);
    if (code != '123456') {
      throw DioException(
        requestOptions: RequestOptions(path: '/password/reset'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/password/reset'),
          statusCode: 422,
          data: {'message': 'El código es incorrecto.', 'code': 'code_invalid'},
        ),
      );
    }
    return _user;
  }
}

void main() {
  Future<FakeApi> open(WidgetTester tester) async {
    final api = FakeApi();
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiProvider.overrideWithValue(api)],
        child: testApp(
          home: const ForgotPasswordScreen(initialEmail: 'ana@example.com'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return api;
  }

  testWidgets('envía el código y pasa al paso 2', (tester) async {
    final api = await open(tester);
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(api.forgot, ['ana@example.com']);
    expect(find.text('Cambiar contraseña'), findsOneWidget);
  });

  testWidgets('valida correo vacío sin llamar al API', (tester) async {
    final api = FakeApi();
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiProvider.overrideWithValue(api)],
        child: testApp(home: const ForgotPasswordScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(api.forgot, isEmpty);
    expect(find.text('Escribe un correo válido.'), findsOneWidget);
  });

  testWidgets('contraseñas distintas no se envían', (tester) async {
    final api = await open(tester);
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '123456');
    await tester.enterText(fields.at(1), 'password1');
    await tester.enterText(fields.at(2), 'password2');
    await tester.tap(find.text('Cambiar contraseña'));
    await tester.pumpAndSettle();
    expect(api.resets, isEmpty);
    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
  });

  testWidgets('código incorrecto muestra el error del servidor', (
    tester,
  ) async {
    final api = await open(tester);
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '000000');
    await tester.enterText(fields.at(1), 'password1');
    await tester.enterText(fields.at(2), 'password1');
    await tester.tap(find.text('Cambiar contraseña'));
    await tester.pumpAndSettle();
    expect(api.resets.single[1], '000000');
    expect(find.text('El código es incorrecto.'), findsOneWidget);
  });

  testWidgets('código correcto restablece y abre sesión', (tester) async {
    final api = await open(tester);
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '123456');
    await tester.enterText(fields.at(1), 'password1');
    await tester.enterText(fields.at(2), 'password1');
    await tester.tap(find.text('Cambiar contraseña'));
    await tester.pumpAndSettle();
    expect(api.resets.single, [
      'ana@example.com',
      '123456',
      'password1',
      'password1',
    ]);
  });

  testWidgets('el ícono muestra y oculta la contraseña nueva', (tester) async {
    await open(tester);
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    bool obscured(int i) =>
        tester.widget<TextField>(find.byType(TextField).at(i)).obscureText;
    expect(obscured(1), isTrue);
    expect(obscured(2), isTrue);
    await tester.tap(find.byTooltip('Mostrar contraseña'));
    await tester.pumpAndSettle();
    expect(obscured(1), isFalse);
    expect(obscured(2), isFalse);
    await tester.tap(find.byTooltip('Ocultar contraseña'));
    await tester.pumpAndSettle();
    expect(obscured(1), isTrue);
  });
}
