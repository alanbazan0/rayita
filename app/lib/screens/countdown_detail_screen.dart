import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/api.dart';
import '../core/locale.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../core/theme.dart';
import '../widgets/countdown_dialog.dart';
import '../widgets/toast.dart';

/// Detalle de una cuenta regresiva: días que faltan, avisos y acciones
/// (marcar como hecha, posponer, editar, eliminar).
class CountdownDetailScreen extends ConsumerWidget {
  const CountdownDetailScreen({super.key, required this.habit});

  final Habit habit;

  Habit _latest(List<Habit>? list) =>
      list?.where((h) => h.id == habit.id).firstOrNull ?? habit;

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .toast(errorMessage(e, context.l10n), kind: ToastKind.error);
      }
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Habit h) async {
    final result = await showCountdownDialog(context, initial: h);
    if (result == null || !context.mounted) return;
    await _run(
      context,
      () => ref.read(habitsProvider.notifier).editCountdown(h.id, result),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Habit h) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.deleteCountdownTitle),
        content: Text(ctx.l10n.deleteCountdownBody(h.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(context, () async {
      await ref.read(habitsProvider.notifier).remove(h.id);
      if (context.mounted) Navigator.of(context).pop();
    });
  }

  /// Pospone 30 días desde la fecha objetivo (o desde hoy si ya venció).
  String _postponedDate(Habit h) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final base = h.targetDay != null && h.targetDay!.isAfter(today)
        ? h.targetDay!
        : today;
    return formatDay(base.add(const Duration(days: 30)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = _latest(ref.watch(habitsProvider).value);
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final left = h.daysLeft(now) ?? 0;
    final color = h.displayColor;
    final target = h.targetDay;
    final start = h.createdAt == null
        ? null
        : DateTime(h.createdAt!.year, h.createdAt!.month, h.createdAt!.day);
    // Avance del plazo: desde que se creó hasta la fecha objetivo.
    double fraction = 1;
    if (!h.isDone && target != null && start != null) {
      final total = target.difference(start).inDays;
      final elapsed = DateTime(
        now.year,
        now.month,
        now.day,
      ).difference(start).inDays;
      fraction = total <= 0 ? 1 : (elapsed / total).clamp(0.0, 1.0);
    }
    final days = h.remindDays.toList()..sort((a, b) => b.compareTo(a));
    final headline = h.isDone
        ? l.countdownDoneLabel
        : left < 0
        ? l.countdownOverdue(-left)
        : left == 0
        ? l.countdownToday
        : '$left';

    return Scaffold(
      appBar: AppBar(
        title: Text(h.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: l.editCountdown,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _edit(context, ref, h),
          ),
          IconButton(
            tooltip: l.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, ref, h),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Text(
                    headline,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: !h.isDone && left > 0 ? 64 : 28,
                      height: 1.1,
                    ),
                  ),
                  if (!h.isDone && left > 0)
                    Text(
                      l.daysLeftNumber(left),
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: fraction,
                      minHeight: 8,
                      color: Colors.white,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    [
                      if (start != null)
                        l.countdownStartedOn(
                          DateFormat.yMMMd(locale).format(start),
                        ),
                      if (target != null)
                        l.countdownDueOn(
                          DateFormat.yMMMd(locale).format(target),
                        ),
                    ].join(' · '),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l.countdownReminders,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (days.isEmpty)
              Text(
                l.countdownNoReminders,
                style: const TextStyle(color: AppColors.muted),
              )
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final d in days) Chip(label: Text(l.remindBefore(d))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.schedule, size: 18, color: AppColors.muted),
                  const SizedBox(width: 6),
                  Text(
                    h.remindTime,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  if (h.remindEmail) ...[
                    const SizedBox(width: 16),
                    const Icon(
                      Icons.mail_outline,
                      size: 18,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l.remindEmail,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _run(
                context,
                () => ref
                    .read(habitsProvider.notifier)
                    .setCountdownDone(h.id, !h.isDone),
              ),
              icon: Icon(h.isDone ? Icons.restart_alt : Icons.check),
              label: Text(h.isDone ? l.reopen : l.markDone),
            ),
            if (!h.isDone) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _run(
                  context,
                  () => ref
                      .read(habitsProvider.notifier)
                      .postponeCountdown(h.id, _postponedDate(h)),
                ),
                icon: const Icon(Icons.update),
                label: Text(l.postponeDays(30)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
