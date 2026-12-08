import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/links.dart';
import '../core/locale.dart';
import '../core/providers.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/ui.dart';
import '../widgets/welcome_scene.dart';

/// Aviso de la versión web para cuentas que aún no quitaron los anuncios.
class WebLockedScreen extends ConsumerWidget {
  const WebLockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l = context.l10n;
    const navy = WelcomeColors.navy;

    return Scaffold(
      backgroundColor: WelcomeColors.cream,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerRight,
                    child: PlainLanguageButton(),
                  ),
                  const Center(
                    child: SizedBox(width: 220, child: WelcomeScene()),
                  ),
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    child: Column(
                      children: [
                        Text(
                          l.webLockedTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: navy,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l.webLockedBody,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: navy.withValues(alpha: 0.75),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  NavyButton(
                    label: l.webLockedPlay,
                    onPressed: () => ref.read(linkOpenerProvider)(playStoreUri),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    // Vuelve a pedir la cuenta: si ya compró, entra.
                    onPressed: () => ref.invalidate(authProvider),
                    style: TextButton.styleFrom(foregroundColor: navy),
                    child: Text(
                      l.webLockedRefresh,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: InkWell(
                      onTap: () => ref.read(authProvider.notifier).logout(),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Text(
                          l.useAnotherAccount,
                          style: const TextStyle(
                            color: navy,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
