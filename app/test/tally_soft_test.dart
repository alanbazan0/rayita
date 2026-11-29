import 'package:calendar_check/core/models.dart';
import 'package:calendar_check/widgets/tally_marks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  const strong = Color(0xFF3333FF);
  const soft = Color(0x553333FF);

  Future<void> pump(WidgetTester tester, Tally tally, Tally? before) =>
      tester.pumpWidget(
        testApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: TallyMarks(
                tally: tally,
                before: before,
                color: strong,
                softColor: soft,
                height: 30,
              ),
            ),
          ),
        ),
      );

  Finder painted() => find.descendant(
    of: find.byType(TallyMarks),
    matching: find.byType(CustomPaint),
  );

  testWidgets(
    'la meta arranca su propio grupo desde 1, aparte de los días anteriores',
    (tester) async {
      // Antes de la meta: 6 días (un grupo de 5 y 1 suelta). La meta: 3 días, desde 1.
      await pump(tester, Tally.fromCount(3), Tally.fromCount(6));
      expect(
        painted().first,
        paints
          // Grupo completo anterior: 4 verticales y la diagonal, suaves.
          ..line(color: soft)
          ..line(color: soft)
          ..line(color: soft)
          ..line(color: soft)
          ..line(color: soft)
          // La suelta de los anteriores, sola en su bloque.
          ..line(color: soft)
          // La meta: 3 rayitas nuevas, a color pleno, sin continuar el bloque de arriba.
          ..line(color: strong)
          ..line(color: strong)
          ..line(color: strong),
      );
    },
  );

  testWidgets('cada conteo ocupa sus propios bloques', (tester) async {
    // 6 anteriores (un grupo y 1 suelta) + 3 de la meta: 3 bloques de ancho.
    await pump(tester, Tally.fromCount(3), Tally.fromCount(6));
    final separated = tester
        .renderObject<RenderBox>(painted().first)
        .size
        .width;
    // Un solo conteo continuo de 9 marcas serían solo 2 bloques (grupo + 4 sueltas).
    await pump(tester, Tally.fromCount(9), null);
    final continuous = tester
        .renderObject<RenderBox>(painted().first)
        .size
        .width;
    expect(separated, greaterThan(continuous));
  });

  testWidgets('sin días anteriores se dibuja como siempre', (tester) async {
    await pump(tester, Tally.fromCount(3), null);
    expect(
      painted().first,
      paints
        ..line(color: strong)
        ..line(color: strong)
        ..line(color: strong),
    );
  });

  testWidgets('todo anterior a la meta: solo bloques suaves', (tester) async {
    await pump(tester, Tally.fromCount(0), Tally.fromCount(3));
    expect(
      painted().first,
      paints
        ..line(color: soft)
        ..line(color: soft)
        ..line(color: soft),
    );
  });

  testWidgets(
    'una meta de un solo día es una rayita, no la continuación de otra',
    (tester) async {
      // 4 anteriores (suaves) y 1 de la meta: la de la meta va sola, a color pleno.
      await pump(tester, Tally.fromCount(1), Tally.fromCount(4));
      expect(
        painted().first,
        paints
          ..line(color: soft)
          ..line(color: soft)
          ..line(color: soft)
          ..line(color: soft)
          ..line(color: strong),
      );
    },
  );

  testWidgets('el texto de accesibilidad dice el total de los dos conteos', (
    tester,
  ) async {
    await pump(tester, Tally.fromCount(3), Tally.fromCount(6));
    expect(find.bySemanticsLabel('9 marcas'), findsOneWidget);
  });

  testWidgets('sin marcas en ninguno se muestra el texto vacío', (
    tester,
  ) async {
    await pump(tester, Tally.fromCount(0), Tally.fromCount(0));
    expect(find.text('Sin marcas'), findsOneWidget);
  });

  test(
    'Tally.fromCount arma grupos de 5 y el resto, y no admite negativos',
    () {
      final t = Tally.fromCount(13);
      expect((t.total, t.groups, t.remainder), (13, 2, 3));
      expect(Tally.fromCount(5).remainder, 0);
      expect(Tally.fromCount(-4).total, 0);
    },
  );
}
