import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../core/api.dart' show formatDay;
import '../core/locale.dart';
import '../core/models.dart';
import 'habit_dialog.dart' show habitPalette;

/// Avisos que se ofrecen siempre; los que el usuario agrega se suman a la lista.
const defaultRemindOptions = [7, 3, 1, 0];

/// Diálogo para crear (initial == null) o editar una cuenta regresiva.
/// Devuelve null si se cancela.
Future<CountdownForm?> showCountdownDialog(
  BuildContext context, {
  Habit? initial,
}) {
  return showDialog<CountdownForm>(
    context: context,
    builder: (_) => CountdownDialog(initial: initial),
  );
}

class CountdownDialog extends StatefulWidget {
  const CountdownDialog({super.key, this.initial});

  final Habit? initial;

  @override
  State<CountdownDialog> createState() => _CountdownDialogState();
}

class _CountdownDialogState extends State<CountdownDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initial?.name,
  );
  late Color _color = widget.initial?.displayColor ?? habitPalette[2];
  late DateTime? _date = widget.initial?.targetDay;
  late final Set<int> _remind = {
    ...(widget.initial?.remindDays ?? const [1, 0]),
  };
  late TimeOfDay _time = _parseTime(widget.initial?.remindTime ?? '09:00');
  late bool _email = widget.initial?.remindEmail ?? false;
  String? _error;

  bool get _editing => widget.initial != null;

  static TimeOfDay _parseTime(String v) {
    final p = v.split(':');
    return TimeOfDay(
      hour: int.tryParse(p.first) ?? 9,
      minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0,
    );
  }

  static DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final date = _date;
    final l = context.l10n;
    final unchanged = _editing && date == widget.initial?.targetDay;
    if (date == null || (!unchanged && date.isBefore(_today))) {
      setState(() => _error = l.validationCountdownDate);
      return;
    }
    final days = _remind.toList()..sort((a, b) => b.compareTo(a));
    String two(int n) => n.toString().padLeft(2, '0');
    Navigator.of(context).pop(
      CountdownForm(
        name: name,
        color: colorToHex(_color),
        icon: widget.initial?.icon,
        targetDate: formatDay(date),
        remindDays: days,
        remindTime: '${two(_time.hour)}:${two(_time.minute)}',
        remindEmail: _email,
      ),
    );
  }

  Future<void> _pickDate() async {
    final today = _today;
    final current = _date ?? today.add(const Duration(days: 30));
    final first = current.isBefore(today) ? current : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: first,
      lastDate: DateTime(today.year + 10),
      helpText: context.l10n.countdownDate,
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _error = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _addCustom() async {
    final l = context.l10n;
    final controller = TextEditingController();
    final days = await showDialog<int>(
      context: context,
      builder: (ctx) {
        String? error;
        return StatefulBuilder(
          builder: (ctx, setInner) => AlertDialog(
            title: Text(l.remindCustomTitle),
            content: TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: l.remindCustomLabel,
                errorText: error,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () {
                  final n = int.tryParse(controller.text.trim());
                  if (n == null || n < 0 || n > 365) {
                    setInner(() => error = l.validationRemindDays);
                    return;
                  }
                  Navigator.pop(ctx, n);
                },
                child: Text(l.create),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (days != null && _remind.length < 10) setState(() => _remind.add(days));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final options = {...defaultRemindOptions, ..._remind}.toList()
      ..sort((a, b) => b.compareTo(a));

    return AlertDialog(
      scrollable: true,
      title: Text(_editing ? l.editCountdown : l.newCountdown),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: !_editing,
            maxLength: 100,
            decoration: InputDecoration(labelText: l.countdownNameLabel),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in habitPalette)
                Semantics(
                  button: true,
                  selected: c == _color,
                  label: l.color,
                  child: GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: c,
                      child: c == _color
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l.countdownDate, style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event_outlined, size: 18),
            label: Text(
              _date == null ? '—' : DateFormat.yMMMMd(locale).format(_date!),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (final n in const [7, 30, 90])
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(l.countdownInDays(n)),
                  onPressed: () => setState(() {
                    _date = _today.add(Duration(days: n));
                    _error = null;
                  }),
                ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          Text(l.countdownRemind, style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final d in options)
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  showCheckmark: false,
                  label: Text(l.remindBefore(d)),
                  selected: _remind.contains(d),
                  onSelected: (on) =>
                      setState(() => on ? _remind.add(d) : _remind.remove(d)),
                ),
              ActionChip(
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.add, size: 16),
                label: Text(l.remindOther),
                onPressed: _addCustom,
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickTime,
            icon: const Icon(Icons.schedule, size: 18),
            label: Text('${l.remindTime}: ${_time.format(context)}'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.remindEmail),
            value: _email,
            onChanged: (v) => setState(() => _email = v),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(_editing ? l.save : l.create),
        ),
      ],
    );
  }
}
