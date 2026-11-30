import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/locale.dart';
import '../core/providers.dart';
import '../widgets/auth_widgets.dart';
import '../core/api.dart';
import '../widgets/welcome_scene.dart';

/// Recuperar contraseña: 1) correo → código; 2) código + contraseña nueva.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  Timer? _timer;
  int _cooldown = 0;
  bool _codeStep = false;
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    setState(() => _cooldown = seconds);
    if (seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown = _cooldown - 1);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _sendCode() async {
    final l = context.l10n;
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = l.validationEmail);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final wait = await ref.read(apiProvider).forgotPassword(email);
      if (!mounted) return;
      setState(() => _codeStep = true);
      _startCooldown(wait);
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    final l = context.l10n;
    if (_code.text.length != 6) {
      setState(() => _error = l.validationCode);
      return;
    }
    if (_password.text.length < 8) {
      setState(() => _error = l.validationPassword);
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() => _error = l.validationPasswordMatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authProvider.notifier)
          .resetPassword(
            _email.text.trim(),
            _code.text,
            _password.text,
            _confirm.text,
          );
      // Ya hay sesión: la app muestra la lista; cerramos esta pantalla.
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    const navy = WelcomeColors.navy;
    final canResend = _cooldown <= 0 && !_busy;

    return Scaffold(
      backgroundColor: WelcomeColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: navy,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: SizedBox(width: 180, child: WelcomeScene()),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _codeStep ? l.resetTitle : l.forgotTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _codeStep
                        ? l.resetSubtitle(_email.text.trim())
                        : l.forgotSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: navy.withValues(alpha: 0.75),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (!_codeStep)
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: l.email,
                        prefixIcon: const Icon(Icons.mail_outline),
                      ),
                      onSubmitted: (_) => _sendCode(),
                    )
                  else ...[
                    SpamHint(text: l.checkSpam),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _code,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      autofillHints: const [AutofillHints.oneTimeCode],
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 12,
                        color: navy,
                      ),
                      decoration: InputDecoration(
                        labelText: l.resetCodeLabel,
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _password,
                      obscureText: !_showPassword,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: l.newPassword,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _showPassword
                              ? l.hidePassword
                              : l.showPassword,
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _confirm,
                      obscureText: !_showPassword,
                      decoration: InputDecoration(
                        labelText: l.confirmPassword,
                        prefixIcon: const Icon(Icons.lock_reset),
                      ),
                      onSubmitted: (_) => _reset(),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                  if (!_codeStep) ...[
                    const SizedBox(height: 16),
                    SpamHint(text: l.checkSpam),
                  ],
                  const SizedBox(height: 20),
                  NavyButton(
                    label: _codeStep ? l.resetButton : l.sendCode,
                    busy: _busy,
                    onPressed: _busy ? null : (_codeStep ? _reset : _sendCode),
                  ),
                  if (_codeStep) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: canResend ? _sendCode : null,
                      style: TextButton.styleFrom(
                        foregroundColor: navy,
                        disabledForegroundColor: navy.withValues(alpha: 0.5),
                      ),
                      child: Text(
                        _cooldown > 0 ? l.resendIn(_cooldown) : l.resendCode,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _codeStep = false;
                              _error = null;
                            }),
                      style: TextButton.styleFrom(foregroundColor: navy),
                      child: Text(l.changeEmail),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
