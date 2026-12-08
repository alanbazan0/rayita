import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Tipo de aviso: define el ícono y su color.
enum ToastKind { info, success, error }

/// Avisos breves de la app (en vez de un SnackBar de texto plano): con ícono,
/// colores de la marca y un solo aviso a la vez.
extension AppToast on ScaffoldMessengerState {
  void toast(
    String text, {
    ToastKind kind = ToastKind.info,
    Duration duration = const Duration(seconds: 4),
  }) {
    final (icon, color) = switch (kind) {
      ToastKind.success => (
        Icons.check_circle_rounded,
        const Color(0xFF6EE0A8),
      ),
      ToastKind.error => (Icons.error_rounded, const Color(0xFFFF8F8F)),
      ToastKind.info => (Icons.info_rounded, AppColors.primaryLight),
    };
    hideCurrentSnackBar();
    showSnackBar(
      SnackBar(
        duration: duration,
        content: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}
