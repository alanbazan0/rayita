import 'package:calendar_check/widgets/toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  void Function(ScaffoldMessengerState) show,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => show(ScaffoldMessenger.of(context)),
            child: const Text('mostrar'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('mostrar'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('aviso de éxito: texto y ícono de palomita', (tester) async {
    await _pump(tester, (m) => m.toast('Listo', kind: ToastKind.success));

    expect(find.text('Listo'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
  });

  testWidgets('aviso de error: ícono de error', (tester) async {
    await _pump(tester, (m) => m.toast('Falló', kind: ToastKind.error));

    expect(find.text('Falló'), findsOneWidget);
    expect(find.byIcon(Icons.error_rounded), findsOneWidget);
  });

  testWidgets('aviso informativo por defecto', (tester) async {
    await _pump(tester, (m) => m.toast('Aviso'));

    expect(find.byIcon(Icons.info_rounded), findsOneWidget);
  });

  testWidgets('un aviso nuevo reemplaza al anterior', (tester) async {
    await _pump(tester, (m) {
      m.toast('Primero');
      m.toast('Segundo');
    });
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Segundo'), findsOneWidget);
    expect(find.text('Primero'), findsNothing);
  });
}
