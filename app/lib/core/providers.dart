import 'dart:async';

import 'package:flutter/foundation.dart' show VoidCallback, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'google_auth.dart';
import 'window_focus.dart';
import 'locale.dart';
import 'models.dart';
import 'push.dart';
import 'reminders.dart';

/// Inicio de sesión de Google en Android/iOS (en web se usa el botón oficial).
final googleAuthProvider = Provider<GoogleAuthService>(
  (ref) => const GoogleAuthService(),
);

/// Escucha cuándo la ventana del navegador recupera el foco (solo web). Se
/// sustituye en los tests.
final windowFocusListenerProvider =
    Provider<VoidCallback Function(VoidCallback)>((ref) => listenWindowFocus);

/// Abre un enlace fuera de la app (navegador o correo). Se sustituye en los tests.
final linkOpenerProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// En la versión web, solo entran las cuentas que quitaron los anuncios. Se
/// sustituye en los tests.
final webRequiresPurchaseProvider = Provider<bool>((ref) => kIsWeb);

final apiProvider = Provider<Api>(
  (ref) => Api(language: () => effectiveLanguageCode(ref.read(localeProvider))),
);

/// Sesión actual: null = sin sesión.
class AuthNotifier extends AsyncNotifier<User?> {
  @override
  Future<User?> build() => ref.read(apiProvider).restoreSession();

  Future<void> login(String email, String password) async {
    final user = await ref.read(apiProvider).login(email, password);
    state = AsyncData(user);
  }

  Future<void> register(
    String name,
    String email,
    String password,
    String passwordConfirmation, {
    String? inviteCode,
  }) async {
    final user = await ref
        .read(apiProvider)
        .register(
          name,
          email,
          password,
          passwordConfirmation,
          inviteCode: inviteCode,
        );
    state = AsyncData(user);
  }

  /// Entra con un ID token de Google; si la cuenta es nueva y el servidor
  /// exige invitación, lanza un error 422 con `invite_code`.
  Future<void> loginWithGoogle(String idToken, {String? inviteCode}) async {
    final user = await ref
        .read(apiProvider)
        .googleLogin(idToken, inviteCode: inviteCode);
    state = AsyncData(user);
  }

  /// Restablece la contraseña con el código del correo y deja la sesión abierta.
  Future<void> resetPassword(
    String email,
    String code,
    String password,
    String confirmation,
  ) async {
    final user = await ref
        .read(apiProvider)
        .resetPassword(email, code, password, confirmation);
    state = AsyncData(user);
  }

  Future<void> verifyEmail(String code) async {
    final user = await ref.read(apiProvider).verifyEmail(code);
    state = AsyncData(user);
  }

  /// Elimina la cuenta y deja la app sin sesión.
  Future<void> deleteAccount(String email) async {
    await ref.read(apiProvider).deleteAccount(email);
    state = const AsyncData(null);
    if (!kIsWeb) unawaited(ref.read(googleAuthProvider).signOut());
  }

  /// Valida la compra en el servidor y guarda el usuario ya sin anuncios.
  Future<void> verifyPurchase(String productId, String purchaseToken) async {
    final user = await ref
        .read(apiProvider)
        .verifyPurchase(productId, purchaseToken);
    state = AsyncData(user);
  }

  Future<void> logout() async {
    await ref.read(pushServiceProvider).unregister(ref.read(apiProvider));
    try {
      await ref.read(apiProvider).logout();
    } catch (_) {
      // El token local ya se borró; la sesión se cierra igual.
    }
    // Que la próxima vez Google deje elegir la cuenta (no aplica en web).
    state = const AsyncData(null);
    unawaited(ref.read(reminderServiceProvider).cancelAll());
    if (!kIsWeb) unawaited(ref.read(googleAuthProvider).signOut());
  }
}

/// Ajustes públicos del servidor (invitación y Google). Si no se pueden
/// consultar, se asume el caso más simple: el servidor igual valida y avisa.
final appConfigProvider = FutureProvider<AppConfig>((ref) async {
  try {
    return await ref.read(apiProvider).fetchConfig();
  } catch (_) {
    return AppConfig.empty;
  }
});

final authProvider = AsyncNotifierProvider<AuthNotifier, User?>(
  AuthNotifier.new,
  // Sin reintentos automáticos: si no hay conexión, el arranque lo avisa y la persona
  // decide cuándo reintentar. Con reintentos en silencio el aviso nunca se quedaría.
  retry: (_, _) => null,
);

class HabitsNotifier extends AsyncNotifier<List<Habit>> {
  @override
  Future<List<Habit>> build() async {
    final habits = await ref.read(apiProvider).habits();
    unawaited(_syncReminders(habits));
    return habits;
  }

  String get _languageCode => effectiveLanguageCode(ref.read(localeProvider));

  /// Reprograma en el teléfono los avisos de las cuentas regresivas pendientes.
  ///
  /// Si el servidor puede enviar push, esos avisos bastan y los locales se quitan para no
  /// duplicarlos; si no (o sin permiso), los locales son el respaldo.
  Future<void> _syncReminders(List<Habit> habits) async {
    final reminders = ref.read(reminderServiceProvider);
    final pending = habits.any((h) => h.isCountdown && !h.isDone);
    var serverPush = false;
    if (pending) {
      serverPush = await ref
          .read(pushServiceProvider)
          .register(ref.read(apiProvider), _languageCode);
    }
    if (serverPush) {
      await reminders.cancelAll();
    } else {
      await reminders.sync(habits, _languageCode);
    }
  }

  Future<void> createCountdown(CountdownForm form) async {
    await ref.read(apiProvider).createCountdown(form, _languageCode);
    await _reload();
  }

  Future<void> editCountdown(int id, CountdownForm form) async {
    await ref.read(apiProvider).updateCountdown(id, form, _languageCode);
    await _reload();
  }

  /// "Ya lo hice" (done = true) o reabrir (false).
  Future<void> setCountdownDone(int id, bool done) async {
    await ref.read(apiProvider).patchCountdown(id, done: done);
    await _reload();
  }

  /// Cambia la fecha objetivo (posponer); los avisos se vuelven a armar con la nueva.
  Future<void> postponeCountdown(int id, String targetDate) async {
    await ref.read(apiProvider).patchCountdown(id, targetDate: targetDate);
    await _reload();
  }

  /// Tras crear, editar o borrar un hábito se vuelve a pedir todo lo suyo: la
  /// lista y también sus estadísticas y marcas (la meta o los días activos
  /// cambian la racha, las rayitas y el avance que muestran las tarjetas).
  Future<void> _reload() async {
    ref.invalidate(statsProvider);
    ref.invalidate(logsProvider);
    ref.invalidateSelf();
    await future;
  }

  Future<void> create(
    String name,
    String color, {
    String? icon,
    GoalForm? goal,
    List<int>? activeDays,
  }) async {
    await ref
        .read(apiProvider)
        .createHabit(
          name,
          color: color,
          icon: icon,
          goal: goal,
          activeDays: activeDays,
        );
    await _reload();
  }

  Future<void> edit(
    int id,
    String name,
    String color, {
    String? icon,
    GoalForm? goal,
    List<int>? activeDays,
  }) async {
    await ref
        .read(apiProvider)
        .updateHabit(
          id,
          name,
          color: color,
          icon: icon,
          goal: goal,
          activeDays: activeDays,
        );
    await _reload();
  }

  Future<void> remove(int id) async {
    await ref.read(apiProvider).deleteHabit(id);
    await _reload();
  }
}

final habitsProvider = AsyncNotifierProvider<HabitsNotifier, List<Habit>>(
  HabitsNotifier.new,
);

typedef HabitMonth = ({int habitId, String month});

final logsProvider = FutureProvider.family<List<HabitLog>, HabitMonth>(
  (ref, key) => ref.read(apiProvider).logs(key.habitId, key.month),
);

final statsProvider = FutureProvider.family<HabitStats, HabitMonth>(
  (ref, key) => ref.read(apiProvider).stats(key.habitId, key.month),
);

/// Marcas de "hoy" que ya se muestran mientras el servidor las confirma, para que
/// el check responda al instante (habitId -> cumplido). Se limpia al terminar.
class PendingTodayNotifier extends Notifier<Map<int, bool>> {
  @override
  Map<int, bool> build() => {};

  void set(int habitId, bool done) => state = {...state, habitId: done};

  void clear(int habitId) => state = {...state}..remove(habitId);
}

final pendingTodayProvider =
    NotifierProvider<PendingTodayNotifier, Map<int, bool>>(
      PendingTodayNotifier.new,
    );

/// Si hoy está cumplido: lo pendiente manda sobre lo que dijo el servidor.
final doneTodayProvider = Provider.family<bool, int>((ref, habitId) {
  final pending = ref.watch(pendingTodayProvider.select((m) => m[habitId]));
  if (pending != null) return pending;
  final now = DateTime.now();
  final logs = ref
      .watch(logsProvider((habitId: habitId, month: formatMonth(now))))
      .value;
  final today = formatDay(now);
  return logs?.any((x) => x.date == today && x.status == LogStatus.done) ??
      false;
});

/// Vuelve a pedir las marcas y estadísticas de UN hábito (no las de todos) y
/// espera a que lleguen las del mes actual, que son las que muestra la lista.
/// [day] es el día que se cambió: si es de otro mes, también se invalida ese mes.
Future<void> refreshHabitMarks(
  WidgetRef ref,
  int habitId, {
  DateTime? day,
}) async {
  final current = (habitId: habitId, month: formatMonth(DateTime.now()));
  final months = {current.month, if (day != null) formatMonth(day)};
  for (final month in months) {
    final key = (habitId: habitId, month: month);
    ref.invalidate(logsProvider(key));
    ref.invalidate(statsProvider(key));
  }
  await Future.wait([
    ref.read(logsProvider(current).future),
    ref.read(statsProvider(current).future),
  ]);
}
