import 'package:calendar_check/core/models.dart';
import 'package:calendar_check/widgets/tally_marks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  const strong = Color(0xFF3333FF);
  const soft = Color(0x553333FF);

  Future<void> pump(WidgetTester tester, Tally tally, int softMarks) =>
      tester.pumpWidget(
        testApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: TallyMarks(
                tally: tally,
                color: strong,
                softColor: soft,
                softMarks: softMarks,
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
    'las primeras rayitas se dibujan suaves y el resto a color pleno',
    (tester) async {
      // 6 marcas: cuatro verticales, la diagonal (5.ª) y una vertical suelta (6.ª).
      await pump(tester, const Tally(total: 6, groups: 1, remainder: 1), 3);
      expect(
        painted().first,
        paints
          ..line(color: soft)
          ..line(color: soft)
          ..line(color: soft)
          ..line(color: strong)
          ..line(color: strong) // la diagonal
          ..line(color: strong),
      );
    },
  );

  testWidgets('la diagonal del grupo cuenta como la quinta marca', (
    tester,
  ) async {
    await pump(tester, const Tally(total: 6, groups: 1, remainder: 1), 5);
    expect(
      painted().first,
      paints
        ..line(color: soft)
        ..line(color: soft)
        ..line(color: soft)
        ..line(color: soft)
        ..line(color: soft) // la diagonal ya es suave
        ..line(color: strong),
    );
  });

  testWidgets('sin marcas suaves todo va a color pleno', (tester) async {
    await pump(tester, const Tally(total: 3, groups: 0, remainder: 3), 0);
    expect(
      painted().first,
      paints
        ..line(color: strong)
        ..line(color: strong)
        ..line(color: strong),
    );
  });

  testWidgets('todas suaves si todos los días son anteriores', (tester) async {
    await pump(tester, const Tally(total: 3, groups: 0, remainder: 3), 3);
    expect(
      painted().first,
      paints
        ..line(color: soft)
        ..line(color: soft)
        ..line(color: soft),
    );
  });

  testWidgets('el texto de accesibilidad sigue diciendo el total', (
    tester,
  ) async {
    await pump(tester, const Tally(total: 6, groups: 1, remainder: 1), 2);
    expect(find.bySemanticsLabel('6 marcas'), findsOneWidget);
  });
}
