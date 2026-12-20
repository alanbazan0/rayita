import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/app_localizations.dart';
import 'models.dart';

/// Un aviso por programar en el teléfono.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.habitId,
    required this.when,
    required this.title,
    required this.body,
  });

  final int id;
  final int habitId;
  final DateTime when;
  final String title;
  final String body;
}

/// Android limita las alarmas programadas por app; se dejan los 60 avisos más próximos.
const maxScheduledReminders = 60;

/// Avisos de las cuentas regresivas pendientes que aún no pasan, del más próximo al más lejano.
/// Cada uno toca "N días antes" de la fecha objetivo, a la hora elegida (hora local).
List<PlannedReminder> planReminders(
  List<Habit> habits,
  DateTime now,
  AppLocalizations l, {
  required String languageCode,
}) {
  final out = <PlannedReminder>[];
  for (final h in habits) {
    final target = h.targetDay;
    if (!h.isCountdown || h.isDone || target == null) continue;
    final time = _parseTime(h.remindTime);
    final days = h.remindDays.toSet().toList()..sort((a, b) => b.compareTo(a));
    final date = DateFormat.yMMMMd(languageCode).format(target);
    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final when = DateTime(
        target.year,
        target.month,
        target.day - d,
        time.hour,
        time.minute,
      );
      if (!when.isAfter(now)) continue;
      out.add(
        PlannedReminder(
          id: h.id * 100 + i,
          habitId: h.id,
          when: when,
          title: switch (d) {
            0 => l.reminderTitleToday(h.name),
            1 => l.reminderTitleOne(h.name),
            _ => l.reminderTitleMany(h.name, d),
          },
          body: d == 0 ? l.reminderBodyToday : l.reminderBodyDue(date),
        ),
      );
    }
  }
  out.sort((a, b) => a.when.compareTo(b.when));
  return out.take(maxScheduledReminders).toList();
}

TimeOfDay _parseTime(String hhmm) {
  final p = hhmm.split(':');
  final h = int.tryParse(p.first) ?? 9;
  final m = p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0;
  return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
}

/// Programa los avisos en el teléfono. Es el respaldo de los push del servidor: funciona
/// sin internet. Cualquier fallo (permiso, plataforma sin soporte) se ignora: los avisos
/// nunca deben romper la app.
abstract class ReminderService {
  /// Reemplaza todos los avisos programados por los de estas cuentas regresivas.
  Future<void> sync(List<Habit> habits, String languageCode);

  /// Pide el permiso de notificaciones; true si está concedido.
  Future<bool> requestPermission();

  /// Quita todos los avisos (al cerrar sesión).
  Future<void> cancelAll();
}

class NoopReminderService implements ReminderService {
  const NoopReminderService();

  @override
  Future<void> sync(List<Habit> habits, String languageCode) async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> cancelAll() async {}
}

class LocalReminderService implements ReminderService {
  LocalReminderService({this.onOpenHabit});

  /// Se llama con el id del hábito cuando el usuario toca un aviso.
  final void Function(int habitId)? onOpenHabit;

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  Future<void> _init() => _ready ??= _doInit();

  Future<void> _doInit() async {
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      // Sin zona conocida se usa UTC: los avisos saldrían a otra hora; el servidor los corrige.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (r) {
        final id = int.tryParse(r.payload ?? '');
        if (id != null) onOpenHabit?.call(id);
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final id = int.tryParse(launch?.notificationResponse?.payload ?? '');
    if (launch?.didNotificationLaunchApp == true && id != null) {
      onOpenHabit?.call(id);
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> requestPermission() async {
    try {
      await _init();
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (e) {
      debugPrint('Permiso de notificaciones: $e');
      return false;
    }
  }

  @override
  Future<void> sync(List<Habit> habits, String languageCode) async {
    try {
      await _init();
      final l = lookupAppLocalizations(Locale(languageCode));
      final plan = planReminders(
        habits,
        DateTime.now(),
        l,
        languageCode: languageCode,
      );
      await _plugin.cancelAllPendingNotifications();
      if (plan.isEmpty) return;
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          'countdowns',
          l.reminderChannelName,
          channelDescription: l.reminderChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      for (final r in plan) {
        await _plugin.zonedSchedule(
          id: r.id,
          title: r.title,
          body: r.body,
          scheduledDate: tz.TZDateTime.from(r.when, tz.local),
          notificationDetails: details,
          // Aproximado: no exige el permiso especial de alarmas exactas, que Play revisa.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: '${r.habitId}',
        );
      }
    } catch (e) {
      debugPrint('Avisos locales: $e');
    }
  }

  @override
  Future<void> cancelAll() async {
    try {
      await _init();
      await _plugin.cancelAllPendingNotifications();
    } catch (e) {
      debugPrint('Avisos locales: $e');
    }
  }
}

/// Id del hábito cuyo aviso tocó el usuario; la pantalla principal lo abre y lo limpia.
class OpenHabitRequest extends Notifier<int?> {
  @override
  int? build() => null;

  void request(int habitId) => state = habitId;

  void clear() => state = null;
}

final openHabitRequestProvider = NotifierProvider<OpenHabitRequest, int?>(
  OpenHabitRequest.new,
);

final reminderServiceProvider = Provider<ReminderService>((ref) {
  if (kIsWeb) return const NoopReminderService();
  return LocalReminderService(
    onOpenHabit: (id) =>
        ref.read(openHabitRequestProvider.notifier).request(id),
  );
});
