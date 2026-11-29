import 'package:calendar_check/core/ads.dart';
import 'package:calendar_check/core/api.dart';
import 'package:calendar_check/core/models.dart';
import 'package:calendar_check/core/providers.dart';
import 'package:calendar_check/core/view_mode.dart';
import 'package:calendar_check/screens/habit_detail_screen.dart';
import 'package:calendar_check/screens/habits_screen.dart';
import 'package:calendar_check/widgets/month_calendar.dart';
import 'package:calendar_check/widgets/tally_marks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_app.dart';

/// El reto empezó el 23: hay días marcados antes (20 y 21) que no cuentan para la meta.
String _day(DateTime d, int n) => formatDay(DateTime(d.year, d.month, n));

class _Api extends Api {
  _Api({this.withGoalMarks = true});

  final bool withGoalMarks;
  static final _now = DateTime.now();

  // Mes en curso: el reto empieza el día 3, con marcas desde el 1.
  Habit get habit => Habit(
    id: 1,
    name: 'No fumar',
    color: '#5C60DB',
    goalDays: 10,
    goalStart: _day(_now, 3),
    goalOnFail: 'reset',
  );

  @override
  Future<List<Habit>> habits() async => [habit];

  @override
  Future<List<HabitLog>> logs(int habitId, String month) async => [
    for (final d in [1, 2, 3, 4, 5])
      HabitLog(habitId: 1, date: _day(_now, d), status: LogStatus.done),
  ];

  @override
  Future<HabitStats> stats(int habitId, String month) async {
    Map<String, Object?> tally(int n) => {
      'total': n,
      'groups': n ~/ 5,
      'remainder': n % 5,
    };
    return HabitStats.fromJson({
      'current_streak': 5,
      'longest_streak': 5,
      'month': {'month': month, 'done': 5, 'tally': tally(5)},
      'total': {'done': 5, 'tally': tally(5)},
      'goal': {
        'target': 10,
        'progress': 3,
        'on_fail': 'reset',
        'status': 'active',
        'start': _day(_now, 3),
        if (withGoalMarks) 'marks': 3,
        if (withGoalMarks) 'tally': tally(3),
      },
      'since': _day(_now, 1),
      'history': [
        {'month': month, 'done': 5, 'in_goal': 3, 'tally': tally(5)},
      ],
    });
  }
}

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({'habits_view': 'compact'}),
  );

  Future<void> pumpHome(WidgetTester tester, _Api api, HabitsView view) async {
    SharedPreferences.setMockInitialValues({'habits_view': view.name});
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiProvider.overrideWithValue(api),
          adsEnabledProvider.overrideWithValue(false),
          windowFocusListenerProvider.overrideWithValue((_) => () {}),
        ],
        child: testApp(home: const HabitsScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final view in [HabitsView.compact, HabitsView.wide]) {
    testWidgets(
      '${view.name}: las rayitas cuentan desde el inicio de la meta',
      (tester) async {
        await pumpHome(tester, _Api(), view);
        // Hay 5 días marcados este mes, pero la meta empezó el día 3: son 3.
        expect(
          tester.widget<TallyMarks>(find.byType(TallyMarks)).tally.total,
          3,
        );
        expect(find.text('3 en la meta'), findsOneWidget);
        expect(find.textContaining('este mes'), findsNothing);
      },
    );

    testWidgets('${view.name}: con un servidor sin este dato usa las del mes', (
      tester,
    ) async {
      await pumpHome(tester, _Api(withGoalMarks: false), view);
      expect(tester.widget<TallyMarks>(find.byType(TallyMarks)).tally.total, 5);
      expect(find.text('5 este mes'), findsOneWidget);
    });
  }

  testWidgets(
    'el detalle dice desde cuándo es la meta y el cuaderno muestra todos los días',
    (tester) async {
      tester.view.physicalSize = const Size(800, 2600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final api = _Api();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiProvider.overrideWithValue(api),
            adsEnabledProvider.overrideWithValue(false),
          ],
          child: testApp(home: HabitDetailScreen(habit: api.habit)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Meta desde el'), findsOneWidget);
      // El cuaderno cuenta aparte: 2 días anteriores a la meta (suaves) y los 3 de la
      // meta, que arrancan su propio conteo desde 1.
      final notebook = tester.widget<TallyMarks>(find.byType(TallyMarks).first);
      expect(notebook.before!.total, 2);
      expect(notebook.tally.total, 3);
      // Leyenda del cuaderno y del calendario: dentro y fuera de la meta.
      expect(find.text('en la meta'), findsNWidgets(2));
      expect(find.text('fuera de la meta'), findsNWidgets(2));
    },
  );

  Future<_Api> pumpDetail(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final api = _Api();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiProvider.overrideWithValue(api),
          adsEnabledProvider.overrideWithValue(false),
        ],
        child: testApp(home: HabitDetailScreen(habit: api.habit)),
      ),
    );
    await tester.pumpAndSettle();
    return api;
  }

  testWidgets('la meta va arriba del cuaderno y este arriba del calendario', (
    tester,
  ) async {
    await pumpDetail(tester);
    final goal = tester.getTopLeft(find.text('Meta')).dy;
    final notebook = tester.getTopLeft(find.text('CUADERNO')).dy;
    final calendar = tester.getTopLeft(find.byTooltip('Mes anterior')).dy;
    expect(goal, lessThan(notebook));
    expect(notebook, lessThan(calendar));
    // El avance de la meta se ve en esa tarjeta.
    expect(find.textContaining('/ 10 días'), findsOneWidget);
  });

  testWidgets('la tarjeta de la meta no desaparece al ver otro mes', (
    tester,
  ) async {
    await pumpDetail(tester);
    await tester.tap(find.byTooltip('Mes anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Meta'), findsOneWidget);
    expect(find.text('CUADERNO'), findsOneWidget);
  });

  group('MonthCalendar', () {
    final month = DateTime(2020, 2, 10); // mes pasado: ningún día es futuro
    const logs = {
      '2020-02-04': LogStatus.done, // antes de la meta
      '2020-02-05': LogStatus.done, // antes de la meta
      '2020-02-10': LogStatus.done, // dentro
      '2020-02-11': LogStatus.done, // dentro
      '2020-02-20': LogStatus.done, // después del fin
    };

    Future<void> pumpCal(WidgetTester tester, {String? start, String? end}) =>
        tester.pumpWidget(
          testApp(
            home: Scaffold(
              body: MonthCalendar(
                month: month,
                color: Colors.indigo,
                logs: logs,
                onDayTap: (_, _) {},
                goalStart: start,
                goalEnd: end,
              ),
            ),
          ),
        );

    testWidgets(
      'los días marcados antes de la meta se distinguen de los de la meta',
      (tester) async {
        await pumpCal(tester, start: '2020-02-10');
        expect(
          find.bySemanticsLabel(
            RegExp(r'^4 de febrero: cumplido, fuera de la meta'),
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(
            RegExp(r'^5 de febrero: cumplido, fuera de la meta'),
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(RegExp(r'^10 de febrero: cumplido\n')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(RegExp(r'^11 de febrero: cumplido\n')),
          findsOneWidget,
        );
        // Sin fin, un día posterior al inicio sigue dentro.
        expect(
          find.bySemanticsLabel(RegExp(r'^20 de febrero: cumplido\n')),
          findsOneWidget,
        );
      },
    );

    testWidgets('una meta con fin deja fuera los días posteriores', (
      tester,
    ) async {
      await pumpCal(tester, start: '2020-02-10', end: '2020-02-15');
      expect(
        find.bySemanticsLabel(
          RegExp(r'^20 de febrero: cumplido, fuera de la meta'),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^11 de febrero: cumplido\n')),
        findsOneWidget,
      );
    });

    testWidgets('sin meta todos los días cumplidos se ven iguales', (
      tester,
    ) async {
      await pumpCal(tester);
      expect(find.bySemanticsLabel(RegExp('fuera de la meta')), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp(r'^4 de febrero: cumplido\n')),
        findsOneWidget,
      );
    });

    testWidgets('el día de inicio cuenta como parte de la meta', (
      tester,
    ) async {
      await pumpCal(tester, start: '2020-02-10');
      expect(
        find.bySemanticsLabel(
          RegExp(r'^10 de febrero: cumplido, fuera de la meta'),
        ),
        findsNothing,
      );
    });
  });

  test(
    'GoalProgress lee inicio, rayitas y su conteo; sin ellos usa el mes',
    () {
      final base = {
        'target': 10,
        'progress': 3,
        'on_fail': 'reset',
        'status': 'active',
      };
      final withData = GoalProgress.fromJson({
        ...base,
        'start': '2026-11-23',
        'marks': 6,
        'tally': {'total': 6, 'groups': 1, 'remainder': 1},
      });
      expect(withData.start, '2026-11-23');
      expect(withData.marks, 6);
      expect(withData.tally!.groups, 1);

      final without = GoalProgress.fromJson(base);
      expect(without.marks, isNull);
      expect(without.tally, isNull);
    },
  );
}
