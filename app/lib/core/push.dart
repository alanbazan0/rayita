import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import 'api.dart';
import 'reminders.dart';

/// Avisos push del servidor (Firebase). Cualquier fallo se ignora: la app sigue con los
/// avisos locales y nunca debe romperse por esto.
abstract class PushService {
  /// Pide permiso, registra este teléfono en el servidor y devuelve true si el servidor
  /// puede enviar push (entonces los avisos locales sobran y se quitan).
  Future<bool> register(Api api, String languageCode);

  /// Quita este teléfono del servidor (al cerrar sesión).
  Future<void> unregister(Api api);
}

class NoopPushService implements PushService {
  const NoopPushService();

  @override
  Future<bool> register(Api api, String languageCode) async => false;

  @override
  Future<void> unregister(Api api) async {}
}

class FirebasePushService implements PushService {
  FirebasePushService({this.onOpenHabit});

  final void Function(int habitId)? onOpenHabit;

  Future<void>? _ready;
  String? _token;
  StreamSubscription<String>? _refresh;

  Future<void> _init() => _ready ??= _doInit();

  Future<void> _doInit() async {
    await Firebase.initializeApp();
    void open(RemoteMessage m) {
      final id = int.tryParse('${m.data['habit_id'] ?? ''}');
      if (id != null) onOpenHabit?.call(id);
    }

    FirebaseMessaging.onMessageOpenedApp.listen(open);
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) open(initial);
  }

  Future<String> _timezone() async {
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (_) {
      return 'UTC';
    }
  }

  @override
  Future<bool> register(Api api, String languageCode) async {
    try {
      await _init();
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return false;
      }
      // El servidor envía por token FCM clásico; la API nueva (por FID) está desactivada por defecto.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token == null) return false;
      _token = token;
      final zone = await _timezone();
      final push = await api.registerDevice(
        token: token,
        timezone: zone,
        languageCode: languageCode,
      );
      // Si Firebase cambia el token, se vuelve a registrar sin esperar al próximo arranque.
      // ignore: deprecated_member_use
      _refresh ??= messaging.onTokenRefresh.listen((t) async {
        _token = t;
        try {
          await api.registerDevice(
            token: t,
            timezone: await _timezone(),
            languageCode: languageCode,
          );
        } catch (_) {}
      });
      return push;
    } catch (e) {
      debugPrint('Push: $e');
      return false;
    }
  }

  @override
  Future<void> unregister(Api api) async {
    final token = _token;
    if (token == null) return;
    try {
      await api.unregisterDevice(token);
    } catch (_) {
      // Sin conexión: el servidor descarta el token cuando Firebase lo rechace.
    }
    _token = null;
  }
}

final pushServiceProvider = Provider<PushService>((ref) {
  if (kIsWeb) return const NoopPushService();
  return FirebasePushService(
    onOpenHabit: (id) =>
        ref.read(openHabitRequestProvider.notifier).request(id),
  );
});
