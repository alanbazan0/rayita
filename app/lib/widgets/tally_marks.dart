import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/locale.dart';
import '../core/models.dart';

/// Conteo estilo "palitos": grupos de 4 rayas verticales tachadas por una
/// diagonal (el 5.º) y, al final, las rayas sueltas del resto.
/// Si no caben en el ancho disponible, los grupos pasan a la siguiente fila.
///
/// Con [before], el conteo se separa en dos: primero los días anteriores a una meta
/// (en [softColor]) y después el conteo principal, que arranca un grupo nuevo desde 1.
class TallyMarks extends StatelessWidget {
  const TallyMarks({
    super.key,
    required this.tally,
    required this.color,
    this.height = 28,
    this.emptyColor,
    this.before,
    this.softColor,
  });

  /// Conteo principal (el de la meta, si la hay).
  final Tally tally;
  final Color color;

  /// Días anteriores a la meta: se cuentan aparte, antes del principal, y se dibujan
  /// con [softColor] para distinguirlos de los que cuentan para la meta.
  final Tally? before;
  final Color? softColor;

  /// Alto de cada fila de palitos.
  final double height;

  /// Color del texto "sin marcas" (por defecto el del tema).
  final Color? emptyColor;

  @override
  Widget build(BuildContext context) {
    final soft = before ?? const Tally(total: 0, groups: 0, remainder: 0);
    final total = tally.total + soft.total;
    if (total == 0) {
      return Text(
        context.l10n.noMarks,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: emptyColor),
      );
    }
    final units = [
      ..._unitsOf(soft, soft: true),
      ..._unitsOf(tally, soft: false),
    ];
    return Semantics(
      label: context.l10n.marksCount(total),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = _TallyLayout(
            units.length,
            height,
            constraints.maxWidth,
          );
          return CustomPaint(
            size: Size(layout.width, layout.totalHeight),
            painter: _TallyPainter(
              units: units,
              color: color,
              softColor: softColor ?? color,
              layout: layout,
            ),
          );
        },
      ),
    );
  }
}

/// Un bloque de palitos: un grupo completo (4 y la diagonal) o el resto suelto.
class _Unit {
  const _Unit(this.bars, {required this.slashed, required this.soft});

  final int bars;
  final bool slashed;
  final bool soft;
}

List<_Unit> _unitsOf(Tally t, {required bool soft}) => [
  for (var g = 0; g < t.groups; g++) _Unit(4, slashed: true, soft: soft),
  if (t.remainder > 0) _Unit(t.remainder, slashed: false, soft: soft),
];

class _TallyLayout {
  _TallyLayout(this.units, this.rowHeight, double maxWidth) {
    groupW = rowHeight * 0.9;
    step = groupW + rowHeight * 0.35;
    final fit = maxWidth.isFinite
        ? ((maxWidth - groupW) / step).floor() + 1
        : units;
    perRow = math.max(1, math.min(units, fit));
    rows = (units / perRow).ceil();
    width = groupW + (perRow - 1) * step + rowHeight * 0.1;
    totalHeight = rows * rowHeight + (rows - 1) * rowHeight * 0.25;
  }

  final int units;
  final double rowHeight;
  late final double groupW;
  late final double step;
  late final int perRow;
  late final int rows;
  late final double width;
  late final double totalHeight;
}

class _TallyPainter extends CustomPainter {
  _TallyPainter({
    required this.units,
    required this.color,
    required this.softColor,
    required this.layout,
  });

  final List<_Unit> units;
  final Color color;
  final Color softColor;
  final _TallyLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final h = layout.rowHeight;
    final groupW = layout.groupW;
    Paint paintOf(Color c) => Paint()
      ..color = c
      ..strokeWidth = h * 0.09
      ..strokeCap = StrokeCap.round;
    final strong = paintOf(color);
    final soft = paintOf(softColor);

    for (var index = 0; index < units.length; index++) {
      final unit = units[index];
      final stroke = unit.soft ? soft : strong;
      final row = index ~/ layout.perRow;
      final col = index % layout.perRow;
      final x0 = col * layout.step + h * 0.05;
      final y0 = row * (h * 1.25);
      final spacing = groupW / 4;
      for (var i = 0; i < unit.bars; i++) {
        final x = x0 + spacing * 0.5 + spacing * i;
        canvas.drawLine(
          Offset(x, y0 + h * 0.08),
          Offset(x, y0 + h * 0.92),
          stroke,
        );
      }
      if (unit.slashed) {
        canvas.drawLine(
          Offset(x0 - groupW * 0.05, y0 + h * 0.78),
          Offset(x0 + groupW * 1.05, y0 + h * 0.22),
          stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TallyPainter old) =>
      old.units.length != units.length ||
      old.color != color ||
      old.softColor != softColor ||
      old.layout.perRow != layout.perRow ||
      !_sameUnits(old.units, units);

  static bool _sameUnits(List<_Unit> a, List<_Unit> b) {
    for (var i = 0; i < a.length && i < b.length; i++) {
      if (a[i].bars != b[i].bars ||
          a[i].slashed != b[i].slashed ||
          a[i].soft != b[i].soft) {
        return false;
      }
    }
    return true;
  }
}
