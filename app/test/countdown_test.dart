import 'package:calendar_check/core/api.dart';
import 'package:calendar_check/core/locale.dart';
import 'package:calendar_check/core/models.dart';
import 'package:calendar_check/core/providers.dart';
import 'package:calendar_check/core/push.dart';
import 'package:calendar_check/core/reminders.dart';
import 'package:calendar_check/l10n/app_localizations.dart';
import 'package:calendar_check/screens/countdown_detail_screen.dart';
import 'package:calendar_check/screens/habits_screen.dart';
import 'package:calendar_check/widgets/countdown_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'test_app.dart';

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Habit _countdown({
  int id = 7,
  String name = 'Cancelar Netflix',
  int inDays = 3,
  List<int> remind = const [3, 1, 0],
  String time = '09:00',
  bool done = false,
}) {
  final target = DateTime.now().add(Duration(days: inDays));
  return Habit.fromJson({
    'id': id,
    'name': name,
    'kind': 'countdown',
    'target_date': _day(target),
    'remind_days': remind,
    'remind_time': time,
    'remind_email': false,
    'completed_at': done ? DateTime.now().toIso8601String() : null,
    'created_at': DateTime.now()
        .subtract(const Duration(days: 27))
        .toIso8601String(),
  });
}

class _FakeApi extends Api {
  _FakeApi(this.items);

  List<Habit> items;
  final calls = <String>[];
  CountdownForm? created;

  @override
  Future<List<Habit>> habits() async => items;

  @override
  Future<HabitStats> stats(int habitId, String month) async =>
      HabitStats.fromJson({
        'current_streak': 0,
        'longest_streak': 0,
        'month': {
          'done': 0,
          'partial': 0,
          'tally': {'total': 0, 'groups': 0, 'remainder': 0},
        },
        'total': {
          'done': 0,
          'partial': 0,
          'tally': {'total': 0, 'groups': 0, 'remainder': 0},
        },
        'goal': null,
      });

  @override
  Future<List<HabitLog>> logs(int habitId, String month) async => [];

  @override
  Future<Habit> createCountdown(CountdownForm form, String languageCode) async {
    created = form;
    calls.add('create');
    return _countdown(id: 99, name: form.name);
  }

  @override
  Future<Habit> patchCountdown(int id, {bool? done, String? targetDate}) async {
    calls.add('patch done=$done date=$targetDate');
    return items.first;
  }

  @override
  Future<void> deleteHabit(int id) async => calls.add('delete $id');
}

class _FakeReminders implements ReminderService {
  int syncs = 0;
  int permissionRequests = 0;
  List<Habit> last = const [];

  @override
  Future<void> sync(List<Habit> habits, String languageCode) async {
    syncs++;
    last = habits;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> cancelAll() async {}
}

class _FakePush implements PushService {
  _FakePush(this.serverPush);

  final bool serverPush;
  int registers = 0;

  @override
  Future<bool> register(Api api, String languageCode) async {
    registers++;
    return serverPush;
  }

  @override
  Future<void> unregister(Api api) async {}
}

class _CountingReminders extends _FakeReminders {
  int cancels = 0;

  @override
  Future<void> cancelAll() async => cancels++;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    await initializeDateFormatting('en');
  });

  group('Habit (cuenta regresiva)', () {
    test('lee los campos y calcula los días que faltan', () {
      final h = _countdown(inDays: 3);
      expect(h.isCountdown, isTrue);
      expect(h.isDone, isFalse);
      expect(h.remindDays, [3, 1, 0]);
      expect(h.remindTime, '09:00');
      expect(h.daysLeft(DateTime.now()), 3);
    });

    test('vencida da negativo y hoy da cero', () {
      expect(_countdown(inDays: -2).daysLeft(DateTime.now()), -2);
      expect(_countdown(inDays: 0).daysLeft(DateTime.now()), 0);
    });

    test('un hábito normal no es cuenta regresiva', () {
      final h = Habit.fromJson({'id': 1, 'name': 'Leer'});
      expect(h.isCountdown, isFalse);
      expect(h.daysLeft(DateTime.now()), isNull);
      expect(h.remindDays, isEmpty);
    });

    test('hecha cuando trae completed_at', () {
      expect(_countdown(done: true).isDone, isTrue);
    });
  });

  group('planReminders', () {
    final es = lookupAppLocalizations(const Locale('es'));
    final en = lookupAppLocalizations(const Locale('en'));
    final now = DateTime(2026, 12, 12, 10);

    Habit at(
      String date, {
      List<int> remind = const [7, 3, 1, 0],
      int id = 5,
    }) => Habit.fromJson({
      'id': id,
      'name': 'Netflix',
      'kind': 'countdown',
      'target_date': date,
      'remind_days': remind,
      'remind_time': '09:00',
    });

    test(
      'programa cada aviso a la hora elegida, del más próximo al más lejano',
      () {
        final plan = planReminders(
          [at('2026-12-22')],
          now,
          es,
          languageCode: 'es',
        );
        expect(plan.map((p) => p.when), [
          DateTime(2026, 12, 15, 9),
          DateTime(2026, 12, 19, 9),
          DateTime(2026, 12, 21, 9),
          DateTime(2026, 12, 22, 9),
        ]);
        // Los ids son estables: hábito * 100 + posición (de más a menos días).
        expect(plan.map((p) => p.id).toSet(), {500, 501, 502, 503});
      },
    );

    test('omite los avisos que ya pasaron', () {
      final plan = planReminders(
        [at('2026-12-14')],
        now,
        es,
        languageCode: 'es',
      );
      // 7 días antes (7 dic) y 3 (11 dic) ya pasaron.
      expect(plan.map((p) => p.when.day), [13, 14]);
    });

    test('textos en español e inglés', () {
      final plan = planReminders(
        [
          at('2026-12-22', remind: [3, 1, 0]),
        ],
        now,
        es,
        languageCode: 'es',
      );
      expect(plan[0].title, 'Netflix: faltan 3 días');
      expect(plan[1].title, 'Netflix: falta 1 día');
      expect(plan[2].title, 'Netflix: ¡es hoy!');
      expect(plan[2].body, 'Hoy es la fecha límite.');
      final english = planReminders(
        [
          at('2026-12-22', remind: [3]),
        ],
        now,
        en,
        languageCode: 'en',
      );
      expect(english.single.title, 'Netflix: 3 days left');
      expect(english.single.body, contains('December 22, 2026'));
    });

    test('ignora hechas, hábitos normales y fechas pasadas', () {
      final done = Habit.fromJson({
        'id': 1,
        'name': 'X',
        'kind': 'countdown',
        'target_date': '2026-12-30',
        'remind_days': [1],
        'completed_at': '2026-12-11T10:00:00Z',
      });
      final normal = Habit.fromJson({'id': 2, 'name': 'Leer'});
      expect(
        planReminders(
          [done, normal, at('2026-12-01')],
          now,
          es,
          languageCode: 'es',
        ),
        isEmpty,
      );
    });

    test('guarda como máximo $maxScheduledReminders avisos', () {
      final many = [
        for (var i = 1; i <= 20; i++)
          at('2027-03-01', remind: const [9, 8, 7, 6, 5, 4, 3, 2, 1, 0], id: i),
      ];
      expect(
        planReminders(many, now, es, languageCode: 'es'),
        hasLength(maxScheduledReminders),
      );
    });

    test('avisos con la misma cantidad de días no se repiten', () {
      final plan = planReminders(
        [
          at('2026-12-22', remind: [3, 3, 0]),
        ],
        now,
        es,
        languageCode: 'es',
      );
      expect(plan, hasLength(2));
    });
  });

  group('CountdownDialog', () {
    Future<CountdownForm?> openDialog(
      WidgetTester tester, {
      Habit? initial,
    }) async {
      CountdownForm? result;
      tester.view.physicalSize = const Size(900, 2200);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async => result = await showCountdownDialog(
                    context,
                    initial: initial,
                  ),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('sin fecha muestra el error y no cierra', (tester) async {
      await openDialog(tester);
      await tester.enterText(find.byType(TextField).first, 'Cancelar Netflix');
      await tester.tap(find.text('Crear'));
      await tester.pumpAndSettle();
      expect(find.text('Elige una fecha de hoy o posterior.'), findsOneWidget);
      expect(find.text('Nueva cuenta regresiva'), findsOneWidget);
    });

    testWidgets('sin nombre no se envía', (tester) async {
      await openDialog(tester);
      await tester.tap(find.text('En 30 días'));
      await tester.pump();
      await tester.tap(find.text('Crear'));
      await tester.pumpAndSettle();
      expect(find.text('Nueva cuenta regresiva'), findsOneWidget);
    });

    testWidgets('crea la cuenta con fecha rápida y los avisos por defecto', (
      tester,
    ) async {
      CountdownForm? out;
      tester.view.physicalSize = const Size(900, 2200);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async => out = await showCountdownDialog(context),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '  Seguro  ');
      await tester.tap(find.text('En 30 días'));
      await tester.pump();
      await tester.tap(find.text('Crear'));
      await tester.pumpAndSettle();

      expect(out, isNotNull);
      expect(out!.name, 'Seguro');
      expect(out!.remindDays, [1, 0]);
      expect(out!.remindTime, '09:00');
      expect(out!.remindEmail, isFalse);
      expect(
        out!.targetDate,
        _day(DateTime.now().add(const Duration(days: 30))),
      );
    });

    testWidgets('permite activar y quitar avisos', (tester) async {
      await openDialog(tester);
      // Por defecto: "1 día antes" y "El mismo día" activos; "7 días antes" no.
      FilterChip chip(String label) =>
          tester.widget<FilterChip>(find.widgetWithText(FilterChip, label));
      expect(chip('El mismo día').selected, isTrue);
      expect(chip('7 días antes').selected, isFalse);
      await tester.tap(find.text('7 días antes'));
      await tester.tap(find.text('El mismo día'));
      await tester.pump();
      expect(chip('7 días antes').selected, isTrue);
      expect(chip('El mismo día').selected, isFalse);
    });

    testWidgets('al editar una cuenta vencida no exige cambiar la fecha', (
      tester,
    ) async {
      final overdue = _countdown(inDays: -3, name: 'Vencida');
      CountdownForm? out;
      tester.view.physicalSize = const Size(900, 2200);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async =>
                    out = await showCountdownDialog(context, initial: overdue),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('Editar cuenta regresiva'), findsOneWidget);
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(out?.name, 'Vencida');
      expect(out?.targetDate, overdue.targetDate);
    });
  });

  group('pantalla principal', () {
    Future<(_FakeApi, _FakeReminders)> pumpHome(
      WidgetTester tester,
      List<Habit> items,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final api = _FakeApi(items);
      final reminders = _FakeReminders();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiProvider.overrideWithValue(api),
            reminderServiceProvider.overrideWithValue(reminders),
            pushServiceProvider.overrideWithValue(const NoopPushService()),
          ],
          child: testApp(home: const HabitsScreen()),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      return (api, reminders);
    }

    testWidgets(
      'comparten lista con los hábitos y se distinguen por su etiqueta',
      (tester) async {
        await pumpHome(tester, [
          const Habit(id: 1, name: 'Leer'),
          _countdown(inDays: 3),
        ]);
        expect(find.text('Cancelar Netflix'), findsOneWidget);
        expect(find.text('días restantes'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.byIcon(Icons.hourglass_bottom), findsWidgets);
        // El hábito normal sigue en la misma lista, después de la cuenta regresiva.
        expect(find.text('Leer'), findsOneWidget);
        final countdownY = tester.getTopLeft(find.text('Cancelar Netflix')).dy;
        final habitY = tester.getTopLeft(find.text('Leer')).dy;
        final sameRow = (countdownY - habitY).abs() < 40;
        expect(sameRow || countdownY < habitY, isTrue);
      },
    );

    testWidgets('las cuentas regresivas no cuentan en el resumen de hoy', (
      tester,
    ) async {
      await pumpHome(tester, [_countdown()]);
      expect(find.text('Cancelar Netflix'), findsOneWidget);
      // Sin hábitos no hay resumen de "Cumplidos hoy".
      expect(find.text('Cumplidos hoy'), findsNothing);
    });

    testWidgets('sin ninguna muestra el estado vacío y sin tira', (
      tester,
    ) async {
      await pumpHome(tester, const []);
      expect(find.text('Cuentas regresivas'), findsNothing);
    });

    testWidgets('reprograma los avisos con los datos cargados', (tester) async {
      final (_, reminders) = await pumpHome(tester, [_countdown()]);
      expect(reminders.syncs, greaterThanOrEqualTo(1));
      expect(reminders.last.single.isCountdown, isTrue);
    });

    testWidgets('hoy y vencida se leen con texto, y hecha se tacha', (
      tester,
    ) async {
      await pumpHome(tester, [
        _countdown(id: 1, name: 'Hoy', inDays: 0),
        _countdown(id: 2, name: 'Vieja', inDays: -2),
        _countdown(id: 3, name: 'Lista', inDays: 5, done: true),
      ]);
      expect(find.text('¡Es hoy!'), findsOneWidget);
      expect(find.text('Venció hace 2 días'), findsOneWidget);
      expect(find.text('Hecha'), findsOneWidget);
    });

    testWidgets('se ven bien en las tres vistas, sin desbordes', (
      tester,
    ) async {
      await pumpHome(tester, [
        const Habit(id: 1, name: 'Leer'),
        _countdown(id: 2, name: 'Cancelar un servicio con un nombre muy largo'),
        _countdown(id: 3, name: 'Hoy', inDays: 0),
        _countdown(id: 4, name: 'Vieja', inDays: -2),
        _countdown(id: 5, name: 'Lista', done: true),
      ]);
      for (final tooltip in [
        'Vista de lista',
        'Vista de tarjetas anchas',
        'Vista de tarjetas bajas',
      ]) {
        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tooltip);
        expect(find.text('¡Es hoy!'), findsOneWidget, reason: tooltip);
        expect(find.text('Hecha'), findsOneWidget, reason: tooltip);
      }
    });

    testWidgets('el + ofrece hábito o cuenta regresiva', (tester) async {
      await pumpHome(tester, [const Habit(id: 1, name: 'Leer')]);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('¿Qué quieres crear?'), findsOneWidget);
      expect(find.text('Hábito'), findsOneWidget);
      expect(find.text('Cuenta regresiva'), findsOneWidget);
    });

    testWidgets('crear una cuenta regresiva la envía y pide el permiso', (
      tester,
    ) async {
      final (api, reminders) = await pumpHome(tester, [
        const Habit(id: 1, name: 'Leer'),
      ]);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cuenta regresiva'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Cancelar Spotify');
      await tester.tap(find.text('En 7 días'));
      await tester.pump();
      await tester.tap(find.text('Crear'));
      await tester.pumpAndSettle();

      expect(api.created?.name, 'Cancelar Spotify');
      expect(reminders.permissionRequests, 1);
    });
  });

  group('push del servidor', () {
    Future<(_FakePush, _CountingReminders)> load(
      bool serverPush,
      List<Habit> items,
    ) async {
      final push = _FakePush(serverPush);
      final reminders = _CountingReminders();
      final container = ProviderContainer(
        overrides: [
          apiProvider.overrideWithValue(_FakeApi(items)),
          reminderServiceProvider.overrideWithValue(reminders),
          pushServiceProvider.overrideWithValue(push),
        ],
      );
      addTearDown(container.dispose);
      await container.read(habitsProvider.future);
      await Future<void>.delayed(Duration.zero);
      return (push, reminders);
    }

    test('con push del servidor se quitan los avisos locales', () async {
      final (push, reminders) = await load(true, [_countdown()]);
      expect(push.registers, 1);
      expect(reminders.cancels, 1);
      expect(reminders.syncs, 0);
    });

    test('sin push del servidor quedan los avisos locales', () async {
      final (push, reminders) = await load(false, [_countdown()]);
      expect(push.registers, 1);
      expect(reminders.syncs, 1);
      expect(reminders.cancels, 0);
    });

    test(
      'sin cuentas regresivas pendientes no se registra el teléfono',
      () async {
        final (push, _) = await load(true, [_countdown(done: true)]);
        expect(push.registers, 0);
      },
    );
  });

  group('detalle', () {
    Future<(_FakeApi, _FakeReminders)> pumpDetail(
      WidgetTester tester,
      Habit habit,
    ) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final api = _FakeApi([habit]);
      final reminders = _FakeReminders();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiProvider.overrideWithValue(api),
            reminderServiceProvider.overrideWithValue(reminders),
            pushServiceProvider.overrideWithValue(const NoopPushService()),
          ],
          child: testApp(home: CountdownDetailScreen(habit: habit)),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      return (api, reminders);
    }

    testWidgets('muestra días, avisos y acciones', (tester) async {
      await pumpDetail(tester, _countdown(inDays: 3));
      expect(find.text('3'), findsOneWidget);
      expect(find.text('días restantes'), findsOneWidget);
      expect(find.text('3 días antes'), findsOneWidget);
      expect(find.text('1 día antes'), findsOneWidget);
      expect(find.text('El mismo día'), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text('Ya lo hice'), findsOneWidget);
      expect(find.text('Posponer 30 días'), findsOneWidget);
    });

    testWidgets('"Ya lo hice" marca como hecha', (tester) async {
      final (api, _) = await pumpDetail(tester, _countdown());
      await tester.tap(find.text('Ya lo hice'));
      await tester.pumpAndSettle();
      expect(api.calls, contains('patch done=true date=null'));
    });

    testWidgets('una hecha se puede reabrir y ya no se pospone', (
      tester,
    ) async {
      final (api, _) = await pumpDetail(tester, _countdown(done: true));
      expect(find.text('Posponer 30 días'), findsNothing);
      await tester.tap(find.text('Reabrir'));
      await tester.pumpAndSettle();
      expect(api.calls, contains('patch done=false date=null'));
    });

    testWidgets('posponer suma 30 días a la fecha objetivo', (tester) async {
      final h = _countdown(inDays: 3);
      final (api, _) = await pumpDetail(tester, h);
      await tester.tap(find.text('Posponer 30 días'));
      await tester.pumpAndSettle();
      final expected = _day(DateTime.now().add(const Duration(days: 33)));
      expect(api.calls, contains('patch done=null date=$expected'));
    });

    testWidgets('posponer una vencida cuenta desde hoy', (tester) async {
      final (api, _) = await pumpDetail(tester, _countdown(inDays: -5));
      await tester.tap(find.text('Posponer 30 días'));
      await tester.pumpAndSettle();
      final expected = _day(DateTime.now().add(const Duration(days: 30)));
      expect(api.calls, contains('patch done=null date=$expected'));
    });

    testWidgets('eliminar pide confirmación', (tester) async {
      final (api, _) = await pumpDetail(tester, _countdown());
      await tester.tap(find.byTooltip('Eliminar'));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar cuenta regresiva?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(api.calls, isNot(contains('delete 7')));

      await tester.tap(find.byTooltip('Eliminar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await tester.pumpAndSettle();
      expect(api.calls, contains('delete 7'));
    });
  });
}
