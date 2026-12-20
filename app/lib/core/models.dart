import 'package:flutter/material.dart';

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.emailVerified = false,
    this.createdAt,
    this.adsRemoved = false,
    this.avatarUrl,
  });

  final int id;
  final String name;
  final String email;
  final bool emailVerified;

  /// El servidor ya validó con Google Play la compra de "quitar anuncios".
  final bool adsRemoved;

  /// Foto de perfil de Google (solo si entró con Google); null si no hay.
  final String? avatarUrl;

  /// Cuándo se creó la cuenta (hora local); null si el servidor no lo envía.
  final DateTime? createdAt;

  factory User.fromJson(Map<String, dynamic> j) => User(
    id: j['id'] as int,
    name: j['name'] as String,
    email: j['email'] as String,
    emailVerified: j['email_verified_at'] != null,
    createdAt: DateTime.tryParse(j['created_at'] as String? ?? '')?.toLocal(),
    adsRemoved: j['ads_removed'] == true,
    avatarUrl: j['avatar_url'] as String?,
  );
}

/// Ajustes públicos del servidor (GET /config).
class AppConfig {
  const AppConfig({
    this.requiresInviteCode = false,
    this.googleWebClientId,
    this.googleIosClientId,
  });

  static const empty = AppConfig();

  final bool requiresInviteCode;

  /// Client ID "web" de Google: audiencia del token y serverClientId en móvil.
  final String? googleWebClientId;
  final String? googleIosClientId;

  /// El botón de Google solo se muestra si el servidor tiene Google configurado.
  bool get googleEnabled =>
      googleWebClientId != null && googleWebClientId!.isNotEmpty;

  factory AppConfig.fromJson(Map<String, dynamic> j) {
    final registration = j['registration'];
    final google = j['google'];
    String? id(Object? v) => v is String && v.isNotEmpty ? v : null;
    return AppConfig(
      requiresInviteCode:
          registration is Map && registration['requires_invite_code'] == true,
      googleWebClientId: google is Map ? id(google['web_client_id']) : null,
      googleIosClientId: google is Map ? id(google['ios_client_id']) : null,
    );
  }
}

const allWeekdays = [1, 2, 3, 4, 5, 6, 7];

class Habit {
  const Habit({
    required this.id,
    required this.name,
    this.color,
    this.icon,
    this.activeDays = allWeekdays,
    this.createdAt,
    this.goalDays,
    this.goalStart,
    this.goalEnd,
    this.goalOnFail,
    this.kind = 'habit',
    this.targetDate,
    this.remindDays = const [],
    this.remindTime = '09:00',
    this.remindEmail = false,
    this.completedAt,
  });

  final int id;
  final String name;
  final String? color;
  final String? icon;

  /// 'habit' (se marca cada día) o 'countdown' (cuenta regresiva hacia una fecha).
  final String kind;

  /// Solo en cuentas regresivas: fecha objetivo (AAAA-MM-DD), avisos (días antes,
  /// 0 = el mismo día), hora local del aviso (HH:MM), correo opcional y cuándo se
  /// marcó como hecha.
  final String? targetDate;
  final List<int> remindDays;
  final String remindTime;
  final bool remindEmail;
  final DateTime? completedAt;

  bool get isCountdown => kind == 'countdown';
  bool get isDone => completedAt != null;

  /// Fecha objetivo como día local (sin hora); null si no es cuenta regresiva.
  DateTime? get targetDay {
    final t = DateTime.tryParse(targetDate ?? '');
    return t == null ? null : DateTime(t.year, t.month, t.day);
  }

  /// Días que faltan para la fecha objetivo (0 = hoy, negativo = ya venció).
  int? daysLeft(DateTime now) {
    final t = targetDay;
    if (t == null) return null;
    return t.difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  /// Días de la semana en que aplica el hábito (ISO: 1 = lunes … 7 = domingo).
  final List<int> activeDays;

  /// Cuándo se creó el hábito (hora local); null si el servidor no lo envía.
  final DateTime? createdAt;

  bool isActiveOn(DateTime d) => activeDays.contains(d.weekday);

  /// Meta opcional: días objetivo, rango (AAAA-MM-DD) y qué hacer al fallar.
  final int? goalDays;
  final String? goalStart;
  final String? goalEnd;
  final String? goalOnFail; // 'reset' | 'accumulate'

  bool get hasGoal => goalDays != null;

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
    id: j['id'] as int,
    name: j['name'] as String,
    color: j['color'] as String?,
    icon: j['icon'] as String?,
    activeDays:
        (j['active_days'] as List?)?.map((e) => e as int).toList() ??
        allWeekdays,
    createdAt: DateTime.tryParse(j['created_at'] as String? ?? '')?.toLocal(),
    goalDays: j['goal_days'] as int?,
    goalStart: j['goal_start'] as String?,
    goalEnd: j['goal_end'] as String?,
    goalOnFail: j['goal_on_fail'] as String?,
    kind: j['kind'] as String? ?? 'habit',
    targetDate: j['target_date'] as String?,
    remindDays:
        (j['remind_days'] as List?)?.map((e) => e as int).toList() ?? const [],
    remindTime: j['remind_time'] as String? ?? '09:00',
    remindEmail: j['remind_email'] == true,
    completedAt: DateTime.tryParse(j['completed_at'] as String? ?? '')
        ?.toLocal(),
  );

  /// Color del hábito; si no tiene, uno por defecto.
  Color get displayColor => parseHexColor(color) ?? const Color(0xFF4F46E5);
}

Color? parseHexColor(String? hex) {
  if (hex == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) return null;
  return Color(int.parse('FF${hex.substring(1)}', radix: 16));
}

String colorToHex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Meta elegida en el formulario. Con `end` los días se calculan del rango.
class GoalForm {
  const GoalForm({this.days, this.start, this.end, this.onFail = 'reset'});

  final int? days;
  final String? start;
  final String? end;
  final String onFail; // 'reset' | 'accumulate'
}

/// Cuenta regresiva elegida en el formulario.
class CountdownForm {
  const CountdownForm({
    required this.name,
    required this.color,
    required this.targetDate,
    required this.remindDays,
    this.icon,
    this.remindTime = '09:00',
    this.remindEmail = false,
  });

  final String name;
  final String color;
  final String? icon;
  final String targetDate; // AAAA-MM-DD
  final List<int> remindDays;
  final String remindTime; // HH:MM
  final bool remindEmail;
}

/// Avance de la meta que calcula el servidor.
class GoalProgress {
  const GoalProgress({
    required this.target,
    required this.progress,
    required this.onFail,
    required this.status,
    this.end,
    this.daysLeft,
    this.start,
    this.marks,
    this.tally,
  });

  final int target;
  final int progress;
  final String onFail;
  final String status; // 'active' | 'achieved' | 'failed'
  final String? end;
  final int? daysLeft;

  /// Inicio de la meta (AAAA-MM-DD): los días marcados antes no cuentan para ella.
  final String? start;

  /// Días cumplidos desde el inicio de la meta y sus rayitas. Null con un servidor
  /// anterior a este dato: entonces se usan las del mes.
  final int? marks;
  final Tally? tally;

  bool get achieved => status == 'achieved';
  bool get failed => status == 'failed';
  double get fraction => target == 0 ? 0 : (progress / target).clamp(0.0, 1.0);

  factory GoalProgress.fromJson(Map<String, dynamic> j) => GoalProgress(
    target: j['target'] as int,
    progress: j['progress'] as int,
    onFail: j['on_fail'] as String,
    status: j['status'] as String,
    end: j['end'] as String?,
    daysLeft: j['days_left'] as int?,
    start: j['start'] as String?,
    marks: j['marks'] as int?,
    tally: j['tally'] is Map<String, dynamic>
        ? Tally.fromJson(j['tally'] as Map<String, dynamic>)
        : null,
  );
}

/// Un día solo puede estar cumplido o sin marca. (El estado "parcial" ya no existe.)
enum LogStatus { done }

class HabitLog {
  const HabitLog({
    required this.habitId,
    required this.date,
    required this.status,
  });

  final int habitId;
  final String date; // AAAA-MM-DD
  final LogStatus status;

  factory HabitLog.fromJson(Map<String, dynamic> j) => HabitLog(
    habitId: j['habit_id'] as int,
    date: j['date'] as String,
    status: LogStatus.done,
  );
}

class Tally {
  const Tally({
    required this.total,
    required this.groups,
    required this.remainder,
  });

  final int total;
  final int groups;
  final int remainder;

  /// Conteo de [n] marcas: grupos de 5 y el resto.
  factory Tally.fromCount(int n) {
    final c = n < 0 ? 0 : n;
    return Tally(total: c, groups: c ~/ 5, remainder: c % 5);
  }

  factory Tally.fromJson(Map<String, dynamic> j) => Tally(
    total: j['total'] as int,
    groups: j['groups'] as int,
    remainder: j['remainder'] as int,
  );
}

/// Rayitas de un mes (una línea del cuaderno).
class MonthTally {
  const MonthTally({
    required this.month,
    required this.done,
    required this.tally,
    int? inGoal,
  }) : inGoal = inGoal ?? done;

  final String month; // AAAA-MM
  final int done;
  final Tally tally;

  /// Cuántos de esos días son de la meta (desde su inicio). Sin meta, o con un servidor
  /// que no lo informa, son todos.
  final int inGoal;

  /// Días cumplidos antes de la meta (o fuera de su rango): se dibujan más suaves.
  int get beforeGoal => (done - inGoal).clamp(0, done);

  /// Rayitas de la meta y de los días anteriores, contadas por separado: la meta
  /// arranca un grupo nuevo desde 1.
  Tally get goalTally => Tally.fromCount(inGoal.clamp(0, done));
  Tally get beforeTally => Tally.fromCount(beforeGoal);

  factory MonthTally.fromJson(Map<String, dynamic> j) => MonthTally(
    month: j['month'] as String,
    done: j['done'] as int,
    tally: Tally.fromJson(j['tally'] as Map<String, dynamic>),
    inGoal: j['in_goal'] as int?,
  );
}

class HabitStats {
  const HabitStats({
    required this.currentStreak,
    required this.longestStreak,
    required this.monthDone,
    required this.monthTally,
    required this.totalDone,
    required this.totalTally,
    this.goal,
    this.since,
    this.history = const [],
  });

  final int currentStreak;
  final int longestStreak;
  final int monthDone;
  final Tally monthTally;
  final int totalDone;
  final Tally totalTally;
  final GoalProgress? goal;

  /// Primera marca del hábito (puede ser anterior al día en que se creó, porque
  /// se pueden registrar días atrás); null si aún no hay marcas.
  final DateTime? since;

  /// Días cumplidos por mes, del más reciente al más antiguo (el cuaderno).
  final List<MonthTally> history;

  /// Las rayitas que se muestran en la tarjeta: las de la meta (desde su inicio) si el
  /// hábito tiene una, y si no las del mes.
  Tally get cardTally => goal?.tally ?? monthTally;
  int get cardMarks => goal?.marks ?? monthDone;
  bool get marksFromGoal => goal?.marks != null;

  factory HabitStats.fromJson(Map<String, dynamic> j) {
    final month = j['month'] as Map<String, dynamic>;
    final total = j['total'] as Map<String, dynamic>;
    return HabitStats(
      currentStreak: j['current_streak'] as int,
      longestStreak: j['longest_streak'] as int,
      monthDone: month['done'] as int,
      monthTally: Tally.fromJson(month['tally'] as Map<String, dynamic>),
      totalDone: total['done'] as int,
      totalTally: Tally.fromJson(total['tally'] as Map<String, dynamic>),
      goal: j['goal'] == null
          ? null
          : GoalProgress.fromJson(j['goal'] as Map<String, dynamic>),
      since: DateTime.tryParse(j['since'] as String? ?? ''),
      history: j['history'] is List
          ? [
              for (final m in j['history'] as List)
                MonthTally.fromJson(m as Map<String, dynamic>),
            ]
          // Servidor anterior al cuaderno: al menos se ve el mes que sí conoce.
          : [
              if (month['month'] is String)
                MonthTally(
                  month: month['month'] as String,
                  done: month['done'] as int,
                  tally: Tally.fromJson(month['tally'] as Map<String, dynamic>),
                ),
            ],
    );
  }
}
