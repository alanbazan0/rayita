// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Rayita';

  @override
  String get signIn => 'Sign in';

  @override
  String get createYourAccount => 'Create your account';

  @override
  String get name => 'Name';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get validationName => 'Enter your name.';

  @override
  String get validationEmail => 'Enter a valid email.';

  @override
  String get validationPassword => 'At least 8 characters.';

  @override
  String get register => 'Sign up';

  @override
  String get enter => 'Sign in';

  @override
  String get haveAccount => 'I already have an account';

  @override
  String get createAccount => 'Create an account';

  @override
  String get myHabits => 'My habits';

  @override
  String get logout => 'Sign out';

  @override
  String get newHabit => 'New habit';

  @override
  String get noHabits =>
      'You don\'t have any habits yet.\nCreate the first one with the button below.';

  @override
  String get retry => 'Retry';

  @override
  String get editHabit => 'Edit habit';

  @override
  String get deleteHabit => 'Delete habit';

  @override
  String get deleteHabitTitle => 'Delete habit?';

  @override
  String deleteHabitBody(String name) {
    return '\"$name\" will be deleted along with all its marks.';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get save => 'Save';

  @override
  String get create => 'Create';

  @override
  String get habitNameLabel => 'Name (e.g. Go to the gym)';

  @override
  String get color => 'Color';

  @override
  String get iconOptional => 'Icon (optional)';

  @override
  String iconSemantic(String name) {
    return 'Icon $name';
  }

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get tapDayHint =>
      'Tap a day to mark it as done, or tap again to clear it.';

  @override
  String get currentStreak => 'Current streak';

  @override
  String get longestStreak => 'Longest streak';

  @override
  String get thisMonth => 'This month';

  @override
  String get total => 'Total';

  @override
  String doneCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count done',
      one: '1 done',
    );
    return '$_temp0';
  }

  @override
  String get noMarks => 'No marks';

  @override
  String marksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marks',
      one: '1 mark',
    );
    return '$_temp0';
  }

  @override
  String get statusNone => 'no mark';

  @override
  String get statusDone => 'done';

  @override
  String get weekdayInitials => 'M,T,W,T,F,S,S';

  @override
  String get errorConnection => 'Could not connect to the server.';

  @override
  String get errorUnexpected => 'An unexpected error occurred.';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get tagline => 'Build habits, one day at a time.';

  @override
  String get todayLabel => 'Today';

  @override
  String todayProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get markToday => 'Mark today';

  @override
  String get unmarkToday => 'Remove today\'s mark';

  @override
  String doneWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'done',
      one: 'done',
    );
    return '$_temp0';
  }

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get validationPasswordMatch => 'Passwords don\'t match.';

  @override
  String get verifyTitle => 'Verify your email';

  @override
  String verifySubtitle(String email) {
    return 'We sent a 6-digit code to $email.';
  }

  @override
  String get codeLabel => 'Verification code';

  @override
  String get validationCode => 'Enter the 6-digit code.';

  @override
  String get verifyButton => 'Verify';

  @override
  String get resendCode => 'Resend code';

  @override
  String resendIn(int seconds) {
    return 'Resend in $seconds s';
  }

  @override
  String get codeSent => 'We sent you a new code.';

  @override
  String get useAnotherAccount => 'Use another account';

  @override
  String get checkSpam => 'If you don\'t see it, check your spam folder.';

  @override
  String get goalSection => 'Goal (optional)';

  @override
  String get goalEnable => 'Set a goal';

  @override
  String get goalByDays => 'By days';

  @override
  String get goalByDates => 'By dates';

  @override
  String get goalDaysLabel => 'Number of days';

  @override
  String get goalStartLabel => 'Start';

  @override
  String get goalEndLabel => 'End';

  @override
  String get goalOnFail => 'If you miss a day';

  @override
  String get goalReset => 'Restart';

  @override
  String get goalAccumulate => 'Keep counting';

  @override
  String get goalResetHint => 'The count starts over from 0.';

  @override
  String get goalAccumulateHint =>
      'Done days count, even if they aren\'t consecutive.';

  @override
  String goalProgress(int progress, int target) {
    return '$progress / $target days';
  }

  @override
  String get goalAchieved => 'Goal achieved! 🎉';

  @override
  String get goalFailed => 'Goal not reached';

  @override
  String goalDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
      zero: 'Last day',
    );
    return '$_temp0';
  }

  @override
  String get goalTitle => 'Goal';

  @override
  String get validationGoalDays => 'Enter the days (1 to 3650).';

  @override
  String get validationGoalDates => 'Pick the start and end dates.';

  @override
  String get validationGoalRange => 'The end must be on or after the start.';

  @override
  String get pickDate => 'Pick a date';

  @override
  String get activeDays => 'Active days';

  @override
  String get activeDaysHint =>
      'Only these days count; the others don\'t break the streak.';

  @override
  String get inactiveDayHint =>
      'That day isn\'t active for this habit. Change its days in Edit to mark it.';

  @override
  String get notToday => 'Not today';

  @override
  String habitSince(String date) {
    return 'Since $date';
  }

  @override
  String goalPeriodFrom(String date) {
    return 'Since $date';
  }

  @override
  String goalPeriodRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String goalRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days to go',
      one: '1 day to go',
    );
    return '$_temp0';
  }

  @override
  String get doneToday => 'Done today';

  @override
  String get bestStreak => 'Best streak';

  @override
  String streakLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'day streak',
      one: 'day streak',
    );
    return '$_temp0';
  }

  @override
  String get welcome => 'Welcome';

  @override
  String get haveAccountQuestion => 'Already have an account?';

  @override
  String get noAccountQuestion => 'Don\'t have an account?';

  @override
  String get welcomeSubtitle =>
      'Check off each day, watch your tally marks grow and build habits that last.';

  @override
  String get viewList => 'List view';

  @override
  String get viewWide => 'Wide cards view';

  @override
  String get viewCompact => 'Short cards view';

  @override
  String get notebookTitle => 'Notebook';

  @override
  String get notebookMore => 'Show all months';

  @override
  String get notebookLess => 'Show less';

  @override
  String get inviteCode => 'Invitation code';

  @override
  String get validationInviteCode => 'Enter the invitation code.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get orDivider => 'or';

  @override
  String get googleInviteBody =>
      'To create your account with Google you need an invitation code.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get googleFailed => 'Couldn\'t sign in with Google.';

  @override
  String get account => 'Account';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'Your account, habits and all your marks will be permanently deleted. This can\'t be undone.';

  @override
  String deleteAccountConfirm(String email) {
    return 'Type your email ($email) to confirm';
  }

  @override
  String get deleteAccountButton => 'Delete forever';

  @override
  String get accountDeleted => 'Your account has been deleted.';

  @override
  String get dangerZone => 'Danger zone';

  @override
  String get deleteAccountHint =>
      'Permanently delete your account and all your data.';

  @override
  String memberSince(String date) {
    return 'Member since $date';
  }

  @override
  String monthMarks(int count) {
    return '$count this month';
  }

  @override
  String goalMarks(int count) {
    return '$count in the goal';
  }

  @override
  String goalSince(String date) {
    return 'Goal since $date';
  }

  @override
  String get goalStartAuto => 'Start of my streak';

  @override
  String get goalStartUseStreak => 'Use the start of my streak';

  @override
  String get goalStartHint =>
      'If you already have days, pick when you started: marks and progress count from that date.';

  @override
  String get statusInGoal => 'in the goal';

  @override
  String get statusOutsideGoal => 'outside the goal';

  @override
  String get splashTagline => 'Habits, day by day';

  @override
  String get splashConnecting => 'Connecting…';

  @override
  String habitsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count habits',
      one: '1 habit',
      zero: 'No habits',
    );
    return '$_temp0';
  }

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get termsOfService => 'Terms and conditions';

  @override
  String get contactSupport => 'Contact and help';

  @override
  String get couldNotOpenLink => 'Couldn\'t open the link.';

  @override
  String get verifiedEmail => 'Email verified';

  @override
  String get legalSection => 'Information';

  @override
  String get adsSection => 'Ads';

  @override
  String get removeAds => 'Remove ads';

  @override
  String get removeAdsHint =>
      'One-time payment. No banners, forever and on all your Android devices.';

  @override
  String get adsRemovedThanks =>
      'Ads are turned off. Thanks for supporting Rayita!';

  @override
  String get restorePurchase => 'Restore purchase';

  @override
  String get purchaseUnavailable =>
      'The purchase isn\'t available yet. Please try again later.';

  @override
  String get purchaseDone => 'Done, you won\'t see ads anymore. Thank you!';

  @override
  String get purchaseRestored => 'Purchase restored. Ads are turned off.';

  @override
  String get purchaseNothingToRestore =>
      'We couldn\'t find a purchase to restore.';

  @override
  String get purchaseFailed => 'The purchase couldn\'t be completed.';

  @override
  String get forgotLink => 'Forgot your password?';

  @override
  String get forgotTitle => 'Recover your password';

  @override
  String get forgotSubtitle =>
      'Enter your account email and we\'ll send you a 6-digit code.';

  @override
  String get sendCode => 'Send code';

  @override
  String get resetTitle => 'Create a new password';

  @override
  String resetSubtitle(String email) {
    return 'We sent a code to $email. Enter it and choose your new password.';
  }

  @override
  String get resetCodeLabel => '6-digit code';

  @override
  String get newPassword => 'New password';

  @override
  String get resetButton => 'Change password';

  @override
  String get changeEmail => 'Use another email';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get webLockedTitle => 'The web is for people who removed the ads';

  @override
  String get webLockedBody =>
      'This web version is available to accounts that bought “Remove ads” in the Android app. Buy it there and sign in again with the same account.';

  @override
  String get webWelcomeSubtitle =>
      'The web version is for people who removed the ads in the Android app. Sign in with your account.';

  @override
  String get webLockedPlay => 'Open in Google Play';

  @override
  String get webLockedRefresh => 'I already bought it, refresh';

  @override
  String get newCountdown => 'New countdown';

  @override
  String get editCountdown => 'Edit countdown';

  @override
  String get addMenuTitle => 'What do you want to create?';

  @override
  String get addMenuHabit => 'Habit';

  @override
  String get addMenuHabitHint => 'Checked off every day, builds streaks';

  @override
  String get addMenuCountdown => 'Countdown';

  @override
  String get addMenuCountdownHint =>
      'Counts the days to a date and reminds you';

  @override
  String get countdownsSection => 'Countdowns';

  @override
  String get countdownNameLabel => 'Name (e.g. Cancel Netflix)';

  @override
  String get countdownDate => 'Target date';

  @override
  String countdownInDays(int n) {
    return 'In $n days';
  }

  @override
  String get countdownRemind => 'Remind me';

  @override
  String remindBefore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days before',
      one: '1 day before',
      zero: 'On the day',
    );
    return '$_temp0';
  }

  @override
  String get remindOther => 'Other…';

  @override
  String get remindCustomTitle => 'How many days before?';

  @override
  String get remindCustomLabel => 'Days';

  @override
  String get remindTime => 'Reminder time';

  @override
  String get remindEmail => 'Also remind me by email';

  @override
  String get validationCountdownDate => 'Pick today or a later date.';

  @override
  String get validationRemindDays => 'Enter a number from 0 to 365.';

  @override
  String daysLeftNumber(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'days left',
      one: 'day left',
    );
    return '$_temp0';
  }

  @override
  String get countdownToday => 'It\'s today!';

  @override
  String countdownOverdue(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return 'Overdue by $_temp0';
  }

  @override
  String get countdownDoneLabel => 'Done';

  @override
  String countdownDueOn(String date) {
    return 'Due on $date';
  }

  @override
  String countdownStartedOn(String date) {
    return 'Started on $date';
  }

  @override
  String get countdownReminders => 'Reminders';

  @override
  String get countdownNoReminders => 'No reminders';

  @override
  String get markDone => 'Mark as done';

  @override
  String get reopen => 'Reopen';

  @override
  String postponeDays(int n) {
    return 'Postpone $n days';
  }

  @override
  String get deleteCountdownTitle => 'Delete countdown?';

  @override
  String deleteCountdownBody(String name) {
    return '\"$name\" and its reminders will be deleted.';
  }

  @override
  String reminderTitleToday(String name) {
    return '$name: it\'s today!';
  }

  @override
  String reminderTitleOne(String name) {
    return '$name: 1 day left';
  }

  @override
  String reminderTitleMany(String name, int count) {
    return '$name: $count days left';
  }

  @override
  String reminderBodyDue(String date) {
    return 'Due on $date.';
  }

  @override
  String get reminderBodyToday => 'Today is the deadline.';

  @override
  String get reminderChannelName => 'Countdowns';

  @override
  String get reminderChannelDesc =>
      'Reminders before the date of your countdowns';

  @override
  String get notificationsDenied =>
      'Turn on Rayita\'s notifications in your phone settings to get reminders.';
}
