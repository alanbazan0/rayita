// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Rayita';

  @override
  String get signIn => 'Inicia sesión';

  @override
  String get createYourAccount => 'Crea tu cuenta';

  @override
  String get name => 'Nombre';

  @override
  String get email => 'Correo';

  @override
  String get password => 'Contraseña';

  @override
  String get validationName => 'Escribe tu nombre.';

  @override
  String get validationEmail => 'Escribe un correo válido.';

  @override
  String get validationPassword => 'Mínimo 8 caracteres.';

  @override
  String get register => 'Registrarme';

  @override
  String get enter => 'Entrar';

  @override
  String get haveAccount => 'Ya tengo cuenta';

  @override
  String get createAccount => 'Crear una cuenta';

  @override
  String get myHabits => 'Mis hábitos';

  @override
  String get logout => 'Cerrar sesión';

  @override
  String get newHabit => 'Nuevo hábito';

  @override
  String get noHabits =>
      'Aún no tienes hábitos.\nCrea el primero con el botón de abajo.';

  @override
  String get retry => 'Reintentar';

  @override
  String get editHabit => 'Editar hábito';

  @override
  String get deleteHabit => 'Eliminar hábito';

  @override
  String get deleteHabitTitle => '¿Eliminar hábito?';

  @override
  String deleteHabitBody(String name) {
    return 'Se borrará \"$name\" junto con todas sus marcas.';
  }

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Eliminar';

  @override
  String get save => 'Guardar';

  @override
  String get create => 'Crear';

  @override
  String get habitNameLabel => 'Nombre (ej. Ir al gym)';

  @override
  String get color => 'Color';

  @override
  String get iconOptional => 'Ícono (opcional)';

  @override
  String iconSemantic(String name) {
    return 'Ícono $name';
  }

  @override
  String get previousMonth => 'Mes anterior';

  @override
  String get nextMonth => 'Mes siguiente';

  @override
  String get tapDayHint =>
      'Toca un día para marcarlo como cumplido, o tócalo de nuevo para quitarlo.';

  @override
  String get currentStreak => 'Racha actual';

  @override
  String get longestStreak => 'Racha más larga';

  @override
  String get thisMonth => 'Este mes';

  @override
  String get total => 'Total';

  @override
  String doneCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cumplidos',
      one: '1 cumplido',
    );
    return '$_temp0';
  }

  @override
  String get noMarks => 'Sin marcas';

  @override
  String marksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marcas',
      one: '1 marca',
    );
    return '$_temp0';
  }

  @override
  String get statusNone => 'sin marca';

  @override
  String get statusDone => 'cumplido';

  @override
  String get weekdayInitials => 'L,M,M,J,V,S,D';

  @override
  String get errorConnection => 'No se pudo conectar con el servidor.';

  @override
  String get errorUnexpected => 'Ocurrió un error inesperado.';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Automático';

  @override
  String get tagline => 'Construye hábitos, un día a la vez.';

  @override
  String get todayLabel => 'Hoy';

  @override
  String todayProgress(int done, int total) {
    return '$done de $total cumplidos';
  }

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get markToday => 'Marcar hoy';

  @override
  String get unmarkToday => 'Quitar la marca de hoy';

  @override
  String doneWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cumplidos',
      one: 'cumplido',
    );
    return '$_temp0';
  }

  @override
  String get confirmPassword => 'Confirmar contraseña';

  @override
  String get validationPasswordMatch => 'Las contraseñas no coinciden.';

  @override
  String get verifyTitle => 'Verifica tu correo';

  @override
  String verifySubtitle(String email) {
    return 'Enviamos un código de 6 dígitos a $email.';
  }

  @override
  String get codeLabel => 'Código de verificación';

  @override
  String get validationCode => 'Escribe el código de 6 dígitos.';

  @override
  String get verifyButton => 'Verificar';

  @override
  String get resendCode => 'Reenviar código';

  @override
  String resendIn(int seconds) {
    return 'Reenviar en $seconds s';
  }

  @override
  String get codeSent => 'Te enviamos un nuevo código.';

  @override
  String get useAnotherAccount => 'Usar otra cuenta';

  @override
  String get checkSpam => 'Si no lo ves, revisa la carpeta de spam.';

  @override
  String get goalSection => 'Meta (opcional)';

  @override
  String get goalEnable => 'Definir una meta';

  @override
  String get goalByDays => 'Por días';

  @override
  String get goalByDates => 'Por fechas';

  @override
  String get goalDaysLabel => 'Número de días';

  @override
  String get goalStartLabel => 'Inicio';

  @override
  String get goalEndLabel => 'Fin';

  @override
  String get goalOnFail => 'Si fallas un día';

  @override
  String get goalReset => 'Reiniciar';

  @override
  String get goalAccumulate => 'Acumular';

  @override
  String get goalResetHint => 'El conteo vuelve a empezar desde 0.';

  @override
  String get goalAccumulateHint =>
      'Cuentan los días cumplidos, aunque no sean seguidos.';

  @override
  String goalProgress(int progress, int target) {
    return '$progress / $target días';
  }

  @override
  String get goalAchieved => '¡Meta lograda! 🎉';

  @override
  String get goalFailed => 'Meta no lograda';

  @override
  String goalDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count días',
      one: 'Queda 1 día',
      zero: 'Último día',
    );
    return '$_temp0';
  }

  @override
  String get goalTitle => 'Meta';

  @override
  String get validationGoalDays => 'Escribe los días (1 a 3650).';

  @override
  String get validationGoalDates => 'Elige las fechas de inicio y fin.';

  @override
  String get validationGoalRange =>
      'El fin debe ser igual o posterior al inicio.';

  @override
  String get pickDate => 'Elegir fecha';

  @override
  String get activeDays => 'Días activos';

  @override
  String get activeDaysHint =>
      'Solo estos días cuentan; los demás no rompen la racha.';

  @override
  String get inactiveDayHint =>
      'Ese día no está activo para este hábito. Cambia los días en Editar para marcarlo.';

  @override
  String get notToday => 'Hoy no toca';

  @override
  String habitSince(String date) {
    return 'Desde el $date';
  }

  @override
  String goalPeriodFrom(String date) {
    return 'Desde el $date';
  }

  @override
  String goalPeriodRange(String start, String end) {
    return 'Del $start al $end';
  }

  @override
  String goalRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Faltan $count días',
      one: 'Falta 1 día',
    );
    return '$_temp0';
  }

  @override
  String get doneToday => 'Cumplidos hoy';

  @override
  String get bestStreak => 'Mejor racha';

  @override
  String streakLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'días de racha',
      one: 'día de racha',
    );
    return '$_temp0';
  }

  @override
  String get welcome => 'Bienvenido';

  @override
  String get haveAccountQuestion => '¿Ya tienes cuenta?';

  @override
  String get noAccountQuestion => '¿No tienes cuenta?';

  @override
  String get welcomeSubtitle =>
      'Marca cada día, mira crecer tus rayitas y construye hábitos que duran.';

  @override
  String get viewList => 'Vista de lista';

  @override
  String get viewWide => 'Vista de tarjetas anchas';

  @override
  String get viewCompact => 'Vista de tarjetas bajas';

  @override
  String get notebookTitle => 'Cuaderno';

  @override
  String get notebookMore => 'Ver todos los meses';

  @override
  String get notebookLess => 'Ver menos';

  @override
  String get inviteCode => 'Código de invitación';

  @override
  String get validationInviteCode => 'Escribe el código de invitación.';

  @override
  String get continueWithGoogle => 'Continuar con Google';

  @override
  String get orDivider => 'o';

  @override
  String get googleInviteBody =>
      'Para crear tu cuenta con Google necesitas un código de invitación.';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get googleFailed => 'No se pudo iniciar sesión con Google.';

  @override
  String get account => 'Cuenta';

  @override
  String get deleteAccount => 'Eliminar cuenta';

  @override
  String get deleteAccountTitle => '¿Eliminar tu cuenta?';

  @override
  String get deleteAccountBody =>
      'Se borrarán para siempre tu cuenta, tus hábitos y todas tus marcas. No se puede deshacer.';

  @override
  String deleteAccountConfirm(String email) {
    return 'Escribe tu correo ($email) para confirmar';
  }

  @override
  String get deleteAccountButton => 'Eliminar para siempre';

  @override
  String get accountDeleted => 'Tu cuenta fue eliminada.';

  @override
  String get dangerZone => 'Zona de peligro';

  @override
  String get deleteAccountHint =>
      'Elimina tu cuenta y todos tus datos para siempre.';

  @override
  String memberSince(String date) {
    return 'Miembro desde $date';
  }

  @override
  String monthMarks(int count) {
    return '$count este mes';
  }

  @override
  String goalMarks(int count) {
    return '$count en la meta';
  }

  @override
  String goalSince(String date) {
    return 'Meta desde el $date';
  }

  @override
  String get goalStartAuto => 'Inicio de mi racha';

  @override
  String get goalStartUseStreak => 'Usar el inicio de mi racha';

  @override
  String get goalStartHint =>
      'Si ya llevas días, elige cuándo empezaste: las rayitas y el avance cuentan desde esa fecha.';

  @override
  String get statusInGoal => 'en la meta';

  @override
  String get statusOutsideGoal => 'fuera de la meta';

  @override
  String get splashTagline => 'Hábitos día a día';

  @override
  String get splashConnecting => 'Conectando…';

  @override
  String habitsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hábitos',
      one: '1 hábito',
      zero: 'Sin hábitos',
    );
    return '$_temp0';
  }

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get termsOfService => 'Términos y condiciones';

  @override
  String get contactSupport => 'Contacto y ayuda';

  @override
  String get couldNotOpenLink => 'No se pudo abrir el enlace.';

  @override
  String get verifiedEmail => 'Correo verificado';

  @override
  String get legalSection => 'Información';

  @override
  String get adsSection => 'Anuncios';

  @override
  String get removeAds => 'Quitar anuncios';

  @override
  String get removeAdsHint =>
      'Pago único. Sin banners, para siempre y en todos tus dispositivos Android.';

  @override
  String get adsRemovedThanks =>
      'Los anuncios están desactivados. ¡Gracias por apoyar Rayita!';

  @override
  String get restorePurchase => 'Restaurar compra';

  @override
  String get purchaseUnavailable =>
      'La compra aún no está disponible. Inténtalo más tarde.';

  @override
  String get purchaseDone => 'Listo, ya no verás anuncios. ¡Gracias!';

  @override
  String get purchaseRestored => 'Compra restaurada. Anuncios desactivados.';

  @override
  String get purchaseNothingToRestore =>
      'No encontramos una compra para restaurar.';

  @override
  String get purchaseFailed => 'No se pudo completar la compra.';

  @override
  String get forgotLink => '¿Olvidaste tu contraseña?';

  @override
  String get forgotTitle => 'Recupera tu contraseña';

  @override
  String get forgotSubtitle =>
      'Escribe el correo de tu cuenta y te enviaremos un código de 6 dígitos.';

  @override
  String get sendCode => 'Enviar código';

  @override
  String get resetTitle => 'Crea una contraseña nueva';

  @override
  String resetSubtitle(String email) {
    return 'Enviamos un código a $email. Escríbelo y elige tu nueva contraseña.';
  }

  @override
  String get resetCodeLabel => 'Código de 6 dígitos';

  @override
  String get newPassword => 'Nueva contraseña';

  @override
  String get resetButton => 'Cambiar contraseña';

  @override
  String get changeEmail => 'Usar otro correo';

  @override
  String get showPassword => 'Mostrar contraseña';

  @override
  String get hidePassword => 'Ocultar contraseña';

  @override
  String get webLockedTitle => 'La web es para quienes quitaron los anuncios';

  @override
  String get webLockedBody =>
      'Esta versión web está disponible para las cuentas que compraron «Quitar anuncios» en la app de Android. Cómpralo allí y vuelve a entrar con la misma cuenta.';

  @override
  String get webWelcomeSubtitle =>
      'La versión web es para quienes quitaron los anuncios en la app de Android. Entra con tu cuenta.';

  @override
  String get webLockedPlay => 'Abrir en Google Play';

  @override
  String get webLockedRefresh => 'Ya lo compré, actualizar';

  @override
  String get newCountdown => 'Nueva cuenta regresiva';

  @override
  String get editCountdown => 'Editar cuenta regresiva';

  @override
  String get addMenuTitle => '¿Qué quieres crear?';

  @override
  String get addMenuHabit => 'Hábito';

  @override
  String get addMenuHabitHint => 'Se marca cada día y suma rachas';

  @override
  String get addMenuCountdown => 'Cuenta regresiva';

  @override
  String get addMenuCountdownHint =>
      'Cuenta los días hacia una fecha y te avisa';

  @override
  String get countdownsSection => 'Cuentas regresivas';

  @override
  String get countdownNameLabel => 'Nombre (ej. Cancelar Netflix)';

  @override
  String get countdownDate => 'Fecha objetivo';

  @override
  String countdownInDays(int n) {
    return 'En $n días';
  }

  @override
  String get countdownRemind => 'Avisarme';

  @override
  String remindBefore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n días antes',
      one: '1 día antes',
      zero: 'El mismo día',
    );
    return '$_temp0';
  }

  @override
  String get remindOther => 'Otro…';

  @override
  String get remindCustomTitle => '¿Cuántos días antes?';

  @override
  String get remindCustomLabel => 'Días';

  @override
  String get remindTime => 'Hora del aviso';

  @override
  String get remindEmail => 'Avisarme también por correo';

  @override
  String get validationCountdownDate => 'Elige una fecha de hoy o posterior.';

  @override
  String get validationRemindDays => 'Escribe un número de 0 a 365.';

  @override
  String daysLeftNumber(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'días restantes',
      one: 'día restante',
    );
    return '$_temp0';
  }

  @override
  String get countdownToday => '¡Es hoy!';

  @override
  String countdownOverdue(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n días',
      one: '1 día',
    );
    return 'Venció hace $_temp0';
  }

  @override
  String get countdownDoneLabel => 'Hecha';

  @override
  String countdownDueOn(String date) {
    return 'Vence el $date';
  }

  @override
  String countdownStartedOn(String date) {
    return 'Inició el $date';
  }

  @override
  String get countdownReminders => 'Avisos';

  @override
  String get countdownNoReminders => 'Sin avisos';

  @override
  String get markDone => 'Ya lo hice';

  @override
  String get reopen => 'Reabrir';

  @override
  String postponeDays(int n) {
    return 'Posponer $n días';
  }

  @override
  String get deleteCountdownTitle => '¿Eliminar cuenta regresiva?';

  @override
  String deleteCountdownBody(String name) {
    return 'Se borrará \"$name\" y sus avisos.';
  }

  @override
  String reminderTitleToday(String name) {
    return '$name: ¡es hoy!';
  }

  @override
  String reminderTitleOne(String name) {
    return '$name: falta 1 día';
  }

  @override
  String reminderTitleMany(String name, int count) {
    return '$name: faltan $count días';
  }

  @override
  String reminderBodyDue(String date) {
    return 'Vence el $date.';
  }

  @override
  String get reminderBodyToday => 'Hoy es la fecha límite.';

  @override
  String get reminderChannelName => 'Cuentas regresivas';

  @override
  String get reminderChannelDesc =>
      'Avisos antes de la fecha de tus cuentas regresivas';

  @override
  String get notificationsDenied =>
      'Activa las notificaciones de Rayita en los ajustes del teléfono para recibir los avisos.';
}
