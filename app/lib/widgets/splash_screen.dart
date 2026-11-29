import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api.dart' show errorMessage;
import '../core/locale.dart';
import '../core/theme.dart';

/// Cómo se muestra el arranque: completo la primera vez tras instalar, y rápido después.
enum SplashMode { full, quick }

/// Se sustituye en main() (y en los tests).
final splashModeProvider = Provider<SplashMode>((ref) => SplashMode.full);

const _seenKey = 'splash_seen';

/// Completo en el primer arranque tras instalar; rápido en los siguientes. Si no hay
/// almacenamiento, siempre completo.
Future<SplashMode> loadSplashMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool(_seenKey) ?? false;
    if (!seen) await prefs.setBool(_seenKey, true);
    return seen ? SplashMode.quick : SplashMode.full;
  } catch (_) {
    return SplashMode.full;
  }
}

/// Duración de la intro en "tiempo completo" (segundos). La versión rápida es la misma
/// animación comprimida: el pintor siempre trabaja en este tiempo.
const splashFullSeconds = 2.5;

/// Momento (en tiempo completo) en que cae el tachado: ahí va el toque háptico.
const splashSlashMoment = 1.12;

/// Avance 0..1 de un tramo de la línea de tiempo (con su curva) entre [start] y
/// [start] + [dur] segundos.
double splashSeg(
  double t,
  double start,
  double dur, [
  Curve curve = Curves.linear,
]) {
  final x = ((t - start) / dur).clamp(0.0, 1.0);
  return curve.transform(x);
}

const _shadowColor = Color(0xFF2B2D9E);
const _gold = Color(0xFFFFD166);

/// Dibuja la intro en el instante [t] (tiempo completo): degradado de la marca, brillo,
/// las cuatro rayas con sombra, la diagonal dorada con destello y chispas, y el nombre
/// letra por letra. Las coordenadas están en unidades de un diseño de 176 × 326.
class SplashPainter extends CustomPainter {
  SplashPainter({
    required this.t,
    required this.name,
    required this.tagline,
    required this.nameStyle,
    required this.tagStyle,
    this.breath = 0,
  });

  final double t;
  final String name;
  final String tagline;
  final TextStyle nameStyle;
  final TextStyle tagStyle;

  /// 0..1: el logo "respira" mientras se espera a la sesión.
  final double breath;

  @override
  void paint(Canvas canvas, Size size) {
    final u = math.min(size.width / 176, size.height / 326);
    final center = Offset(size.width / 2, size.height * 0.39);

    // El degradado aparece sobre el color liso del arranque nativo: así el paso no se nota.
    final g = Curves.easeOut.transform(splashSeg(t, 0, 0.6));
    if (g > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryLight.withValues(alpha: g),
              AppColors.primary.withValues(alpha: g),
            ],
          ).createShader(Offset.zero & size),
      );
    }

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(u);

    _glow(canvas, 76, 0.10);
    _glow(canvas, 48, 0.14);
    _ring(canvas, 1.12);
    _ring(canvas, 1.24);

    canvas.save();
    canvas.scale(_snap() * (1 + 0.035 * breath));
    _bars(canvas);
    _slash(canvas);
    _sparks(canvas);
    canvas.restore();

    _wordmark(canvas);
    canvas.restore();
  }

  void _glow(Canvas canvas, double r, double peak) {
    final p = splashSeg(t, 1.1, 0.8);
    if (p <= 0) return;
    final opacity = p < 0.4
        ? peak * (p / 0.4)
        : peak + (0.05 - peak) * ((p - 0.4) / 0.6);
    final scale = 0.6 + 0.4 * Curves.easeOut.transform(p);
    canvas.drawCircle(
      Offset.zero,
      r * scale,
      Paint()..color = Colors.white.withValues(alpha: opacity),
    );
  }

  void _ring(Canvas canvas, double delay) {
    final p = splashSeg(t, delay, 0.7, Curves.easeOut);
    if (p <= 0 || p >= 1) return;
    canvas.drawCircle(
      Offset.zero,
      40 * (0.4 + 2.2 * p),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.55 * (1 - p)),
    );
  }

  /// El logo da un pequeño golpe al caer el tachado.
  double _snap() {
    final p = splashSeg(t, splashSlashMoment, 0.35);
    if (p <= 0 || p >= 1) return 1;
    return p < 0.45
        ? 1 + 0.07 * Curves.easeOut.transform(p / 0.45)
        : 1.07 - 0.07 * Curves.easeOut.transform((p - 0.45) / 0.55);
  }

  static const _barX = [-35.7, -11.9, 11.9, 35.7];
  static const _barDelay = [0.10, 0.20, 0.30, 0.40];

  double _barProgress(int i) => math.min(
    1.0,
    splashSeg(t, _barDelay[i], 0.38, const Cubic(0.2, 0.9, 0.3, 1.2)),
  );

  void _bars(Canvas canvas) {
    final shadow = Paint()
      ..color = _shadowColor.withValues(alpha: 0.28)
      ..strokeWidth = 12.7
      ..strokeCap = StrokeCap.round;
    final white = Paint()
      ..color = Colors.white
      ..strokeWidth = 12.7
      ..strokeCap = StrokeCap.round;
    for (var pass = 0; pass < 2; pass++) {
      for (var i = 0; i < 4; i++) {
        final p = _barProgress(i);
        if (p <= 0) continue;
        // Cada raya se dibuja de abajo hacia arriba.
        final top = 40.4 - 80.8 * p;
        if (pass == 0) {
          canvas.drawLine(
            Offset(_barX[i], 44.4),
            Offset(_barX[i], top + 4),
            shadow,
          );
        } else {
          canvas.drawLine(Offset(_barX[i], 40.4), Offset(_barX[i], top), white);
        }
      }
    }
  }

  static const _slashFrom = Offset(-53.1, 31.4);
  static const _slashTo = Offset(53.1, -31.4);

  void _slash(Canvas canvas) {
    final p = math.min(
      1.0,
      splashSeg(t, 0.78, 0.42, const Cubic(0.3, 0.7, 0.2, 1)),
    );
    if (p <= 0) return;
    final end = Offset.lerp(_slashFrom, _slashTo, p)!;
    canvas.drawLine(
      _slashFrom.translate(0, 4),
      end.translate(0, 4),
      Paint()
        ..color = _shadowColor.withValues(alpha: 0.28)
        ..strokeWidth = 12.7
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      _slashFrom,
      end,
      Paint()
        ..color = _gold
        ..strokeWidth = 12.7
        ..strokeCap = StrokeCap.round,
    );

    // Destello que recorre la diagonal ya dibujada.
    final gp = splashSeg(t, 1.2, 0.5, Curves.easeInOut);
    if (gp > 0 && gp < 1) {
      const length = 123.4;
      final d = -14 + (length + 14) * gp;
      final a = math.max(0.0, d);
      final b = math.min(length, d + 14);
      if (b > a) {
        final dir = (_slashTo - _slashFrom) / length;
        canvas.drawLine(
          _slashFrom + dir * a,
          _slashFrom + dir * b,
          Paint()
            ..color = Colors.white
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  static const _sparkVectors = [
    (14.0, -22.0, 2.4, true),
    (26.0, -8.0, 2.0, false),
    (22.0, 10.0, 2.2, true),
    (2.0, -28.0, 2.0, false),
    (-10.0, -24.0, 2.2, true),
    (28.0, -20.0, 1.8, false),
  ];

  void _sparks(Canvas canvas) {
    final p = splashSeg(t, 1.15, 0.65, Curves.easeOut);
    if (p <= 0 || p >= 1) return;
    for (final (dx, dy, r, gold) in _sparkVectors) {
      canvas.drawCircle(
        Offset(53 + dx * p, -31 + dy * p),
        r * (1 - 0.7 * p),
        Paint()..color = (gold ? _gold : Colors.white).withValues(alpha: 1 - p),
      );
    }
  }

  void _wordmark(Canvas canvas) {
    final lift = (1 - Curves.easeOut.transform(splashSeg(t, 1.25, 0.6))) * 8;
    final full = TextPainter(
      text: TextSpan(text: name, style: nameStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    final baseline = full.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final left = -full.width / 2;
    for (var i = 0; i < name.length; i++) {
      final alpha = splashSeg(t, 1.25 + i * 0.07, 0.35);
      if (alpha <= 0) continue;
      final boxes = full.getBoxesForSelection(
        TextSelection(baseOffset: i, extentOffset: i + 1),
      );
      if (boxes.isEmpty) continue;
      final letter = TextPainter(
        text: TextSpan(
          text: name[i],
          style: nameStyle.copyWith(
            color: Colors.white.withValues(alpha: alpha),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      letter.paint(
        canvas,
        Offset(left + boxes.first.left, 84 - baseline + lift),
      );
    }

    final tp = splashSeg(t, 1.8, 0.5, Curves.easeOut);
    if (tp > 0) {
      final tag = TextPainter(
        text: TextSpan(
          text: tagline,
          style: tagStyle.copyWith(
            color: Colors.white.withValues(alpha: 0.85 * tp),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final tagBase = tag.computeDistanceToActualBaseline(
        TextBaseline.alphabetic,
      );
      tag.paint(canvas, Offset(-tag.width / 2, 104 - tagBase + (1 - tp) * 8));
    }
  }

  @override
  bool shouldRepaint(SplashPainter old) =>
      old.t != t ||
      old.breath != breath ||
      old.name != name ||
      old.tagline != tagline;
}

/// Recorta el círculo que se va abriendo: por ahí se ve la pantalla de la app.
class _HoleClipper extends CustomClipper<Path> {
  const _HoleClipper(this.center, this.radius);

  final Offset center;
  final double radius;

  @override
  Path getClip(Size size) => Path.combine(
    PathOperation.difference,
    Path()..addRect(Offset.zero & size),
    Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
  );

  @override
  bool shouldReclip(_HoleClipper old) =>
      old.radius != radius || old.center != center;
}

/// Arranque animado. Muestra la intro y, cuando la sesión está lista, se abre con un
/// círculo que revela [destination]. Si la sesión falla (sin conexión), se queda con un
/// aviso y "Reintentar" en vez de mandar a iniciar sesión: el usuario sigue con sesión.
class SplashGate extends ConsumerStatefulWidget {
  const SplashGate({
    super.key,
    required this.destination,
    required this.failed,
    required this.onRetry,
    this.error,
  });

  /// Pantalla a mostrar; null mientras la sesión se restaura.
  final Widget? destination;
  final bool failed;
  final Object? error;
  final VoidCallback onRetry;

  @override
  ConsumerState<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends ConsumerState<SplashGate>
    with TickerProviderStateMixin {
  late final SplashMode _mode = ref.read(splashModeProvider);
  late final bool _reduce = WidgetsBinding
      .instance
      .platformDispatcher
      .accessibilityFeatures
      .disableAnimations;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: _reduce ? 250 : (_mode == SplashMode.full ? 2500 : 900),
    ),
  );
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: _reduce ? 250 : (_mode == SplashMode.full ? 600 : 350),
    ),
  );

  bool _introDone = false;
  bool _revealing = false;
  bool _done = false;
  bool _showDestination = false;
  bool _buzzed = false;
  bool _slow = false;
  Timer? _slowTimer;

  @override
  void initState() {
    super.initState();
    _intro.addListener(_onIntro);
    _intro.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _introDone = true;
        _sync();
      }
    });
    _reveal.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
      }
    });
    _intro.forward();
  }

  @override
  void didUpdateWidget(SplashGate old) {
    super.didUpdateWidget(old);
    if (widget.destination != null &&
        !_showDestination &&
        _intro.value >= 0.75) {
      _showDestination = true;
    }
    _sync();
  }

  void _onIntro() {
    if (!_buzzed &&
        !_reduce &&
        _intro.value * splashFullSeconds >= splashSlashMoment) {
      _buzzed = true;
      unawaited(HapticFeedback.lightImpact().catchError((_) {}));
    }
    // La pantalla se construye debajo un poco antes de abrirse, para que cargue sus datos.
    if (!_showDestination &&
        widget.destination != null &&
        _intro.value >= 0.75) {
      setState(() => _showDestination = true);
    }
  }

  /// Decide qué toca ahora: esperar (respirando), abrirse o quedarse con el aviso.
  void _sync() {
    if (!mounted || _revealing) return;
    if (_introDone && widget.destination != null) {
      _revealing = true;
      _showDestination = true;
      _slowTimer?.cancel();
      _breath.stop();
      setState(() {});
      _reveal.forward();
      return;
    }
    final waiting = _introDone && !widget.failed;
    if (waiting) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
      _slowTimer ??= Timer(const Duration(seconds: 8), () {
        if (mounted) setState(() => _slow = true);
      });
    } else {
      _breath.stop();
      _slowTimer?.cancel();
      _slowTimer = null;
      if (_slow) setState(() => _slow = false);
    }
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    _intro.dispose();
    _breath.dispose();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      return widget.destination ??
          const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final destinationScale = Tween<double>(
      begin: 1.06,
      end: 1,
    ).animate(CurvedAnimation(parent: _reveal, curve: Curves.easeOut));
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_showDestination && widget.destination != null)
          ScaleTransition(scale: destinationScale, child: widget.destination),
        IgnorePointer(
          ignoring: _revealing,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              return AnimatedBuilder(
                animation: Listenable.merge([_intro, _breath, _reveal]),
                builder: (context, _) => _layer(context, size),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _layer(BuildContext context, Size size) {
    final l = context.l10n;
    final theme = Theme.of(context).textTheme;
    final t = _reduce ? splashFullSeconds : _intro.value * splashFullSeconds;
    final reveal = _reveal.value;

    Widget layer = AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        color: AppColors.primary,
        child: Semantics(
          label: 'Rayita',
          container: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: SplashPainter(
                  t: t,
                  breath: Curves.easeInOut.transform(_breath.value),
                  name: 'Rayita',
                  tagline: l.splashTagline,
                  nameStyle: (theme.headlineMedium ?? const TextStyle())
                      .copyWith(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1,
                      ),
                  tagStyle: (theme.bodyMedium ?? const TextStyle()).copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    height: 1,
                  ),
                ),
              ),
              if (_introDone && widget.failed)
                Align(
                  alignment: const Alignment(0, 0.62),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          errorMessage(widget.error ?? Exception(), l),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: widget.onRetry,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primary,
                          ),
                          child: Text(l.retry),
                        ),
                      ],
                    ),
                  ),
                )
              else if (_slow && !_revealing)
                Align(
                  alignment: const Alignment(0, 0.62),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l.splashConnecting,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (reveal > 0) {
      if (_reduce) {
        layer = Opacity(opacity: 1 - reveal, child: layer);
      } else {
        final center = Offset(size.width / 2, size.height * 0.39);
        final far = math.max(
          math.max(center.distance, (Offset(size.width, 0) - center).distance),
          math.max(
            (Offset(0, size.height) - center).distance,
            (Offset(size.width, size.height) - center).distance,
          ),
        );
        final radius =
            far * 1.05 * const Cubic(0.6, 0, 0.2, 1).transform(reveal);
        layer = ClipPath(clipper: _HoleClipper(center, radius), child: layer);
      }
    }
    return layer;
  }
}
