import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/calendarium_core.dart';
import '../theme/calendarium_theme.dart';
import '../theme/date_formatting.dart';

enum ReminderEditorOutcome { saved, deleted, notFound }

Future<ReminderEditorOutcome?> showReminderEditorSheet({
  required BuildContext context,
  required CalendariumCore core,
  required LocalDate initialDate,
  required LocalTime defaultAllDayTime,
  Reminder? existing,
}) {
  return showModalBottomSheet<ReminderEditorOutcome>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      return _ReminderEditorSheet(
        core: core,
        initialDate: existing?.date ?? initialDate,
        defaultAllDayTime: defaultAllDayTime,
        existing: existing,
      );
    },
  );
}

class _ReminderEditorSheet extends StatefulWidget {
  const _ReminderEditorSheet({
    required this.core,
    required this.initialDate,
    required this.defaultAllDayTime,
    this.existing,
  });

  final CalendariumCore core;
  final LocalDate initialDate;
  final LocalTime defaultAllDayTime;
  final Reminder? existing;

  @override
  State<_ReminderEditorSheet> createState() => _ReminderEditorSheetState();
}

class _ReminderEditorSheetState extends State<_ReminderEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late LocalDate _date;
  LocalTime? _time;
  late RecurrenceRule _recurrence;
  late ReminderColorToken _color;
  late bool _notificationsEnabled;
  bool _saving = false;
  String? _titleError;
  String? _notesError;
  String? _generalError;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _date = e?.date ?? widget.initialDate;
    _time = e?.time;
    _recurrence = e?.recurrence ?? RecurrenceRule.none;
    _color = e?.color ?? ReminderColorToken.sky;
    _notificationsEnabled = e?.notificationsEnabled ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_date.year, _date.month, _date.day),
      firstDate: DateTime(LocalDate.minYear, 1, 1),
      lastDate: DateTime(LocalDate.maxYear, 12, 31),
      helpText: 'Selecionar data',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked != null && mounted) {
      setState(() {
        _date = LocalDate.fromDateTime(picked);
      });
    }
  }

  Future<void> _pickTime() async {
    final initial = _time ?? widget.defaultAllDayTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
      helpText: 'Horario do lembrete',
      cancelText: 'Dia inteiro',
      confirmText: 'Definir',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() => _time = LocalTime(picked.hour, picked.minute));
    } else if (_time != null) {
      setState(() => _time = null);
    }
  }

  Future<void> _pickRecurrence() async {
    final selected = await showModalBottomSheet<RecurrenceRule>(
      context: context,
      builder: (ctx) {
        final c = ctx.colors;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.border,
                      borderRadius:
                          BorderRadius.circular(CalendariumRadii.full),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Repeticao', style: CalendariumTypography.title(c.ink)),
                const SizedBox(height: 10),
                for (final rule in RecurrenceRule.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color:
                          rule == _recurrence ? c.surfaceElevated : c.surface,
                      borderRadius: BorderRadius.circular(CalendariumRadii.md),
                      child: InkWell(
                        borderRadius:
                            BorderRadius.circular(CalendariumRadii.md),
                        onTap: () => Navigator.of(ctx).pop(rule),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  CalendariumFormat.recurrenceLabel(rule),
                                  style: CalendariumTypography.bodyMedium(
                                    rule == _recurrence ? c.primary : c.ink,
                                  ),
                                ),
                              ),
                              if (rule == _recurrence)
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: c.primary,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (selected != null && mounted) {
      setState(() => _recurrence = selected);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _titleError = null;
      _notesError = null;
      _generalError = null;
    });

    final Result<Reminder, CoreFailure> result;
    if (_isEditing) {
      result = await widget.core.updateReminder(
        UpdateReminderInput(
          id: widget.existing!.id,
          title: _titleController.text,
          date: _date,
          time: _time,
          notes: _notesController.text,
          recurrence: _recurrence,
          color: _color,
          notificationsEnabled: _notificationsEnabled,
        ),
      );
    } else {
      result = await widget.core.createReminder(
        CreateReminderInput(
          title: _titleController.text,
          date: _date,
          time: _time,
          notes: _notesController.text,
          recurrence: _recurrence,
          color: _color,
          notificationsEnabled: _notificationsEnabled,
        ),
      );
    }

    if (!mounted) return;
    result.fold(
      onOk: (_) {
        HapticFeedback.lightImpact();
        Navigator.of(context).pop(ReminderEditorOutcome.saved);
      },
      onErr: (failure) {
        HapticFeedback.vibrate();
        if (failure is NotFoundFailure) {
          Navigator.of(context).pop(ReminderEditorOutcome.notFound);
          return;
        }
        setState(() {
          _saving = false;
          if (failure is ValidationFailure) {
            if (failure.field == 'title') {
              _titleError = CalendariumFormat.failureMessage(failure);
            } else if (failure.field == 'notes') {
              _notesError = CalendariumFormat.failureMessage(failure);
            } else {
              _generalError = CalendariumFormat.failureMessage(failure);
            }
          } else {
            _generalError = CalendariumFormat.failureMessage(failure);
          }
        });
      },
    );
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null || _saving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final c = ctx.colors;
        return AlertDialog(
          title: Text(
            'Excluir lembrete?',
            style: CalendariumTypography.title(c.ink),
          ),
          content: Text(
            'Esta acao remove "${existing.title}" e todas as suas recorrencias.',
            style: CalendariumTypography.body(c.muted),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'Cancelar',
                style: CalendariumTypography.label(c.muted),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                'Excluir',
                style: CalendariumTypography.label(c.statusError),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    final res = await widget.core.deleteReminder(existing.id);
    if (!mounted) return;
    res.fold(
      onOk: (_) => Navigator.of(context).pop(ReminderEditorOutcome.deleted),
      onErr: (failure) {
        if (failure is NotFoundFailure) {
          Navigator.of(context).pop(ReminderEditorOutcome.notFound);
          return;
        }
        setState(() {
          _saving = false;
          _generalError = CalendariumFormat.failureMessage(failure);
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final titleLength = _titleController.text.trim().length;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(CalendariumRadii.full),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _isEditing ? 'Editar lembrete' : 'Novo lembrete',
                    style: CalendariumTypography.title(c.ink),
                  ),
                ),
                if (titleLength >= 100)
                  Text(
                    '$titleLength/120',
                    style: CalendariumTypography.caption(
                      titleLength > 120 ? c.statusError : c.muted,
                    ).copyWith(fontFeatures: CalendariumTypography.tabular),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey<String>('reminder_title_field'),
              controller: _titleController,
              autofocus: !_isEditing,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_titleError != null || _titleController.text.length >= 98) {
                  setState(() => _titleError = null);
                }
              },
              decoration: InputDecoration(
                hintText: 'O que você precisa lembrar?',
                errorText: _titleError,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey<String>('reminder_notes_field'),
              controller: _notesController,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_notesError != null) setState(() => _notesError = null);
              },
              decoration: InputDecoration(
                hintText: 'Notas (opcional)',
                errorText: _notesError,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _PropertyChip(
                  icon: Icons.calendar_today_rounded,
                  label: CalendariumFormat.shortDate(_date),
                  highlighted: true,
                  onTap: _pickDate,
                ),
                _PropertyChip(
                  icon: Icons.schedule_rounded,
                  label: _time != null
                      ? _time!.toIsoString()
                      : 'Dia inteiro (${widget.defaultAllDayTime.toIsoString()})',
                  highlighted: _time != null,
                  onTap: _pickTime,
                  onClear:
                      _time != null ? () => setState(() => _time = null) : null,
                ),
                _PropertyChip(
                  icon: Icons.repeat_rounded,
                  label: CalendariumFormat.recurrenceLabel(_recurrence),
                  highlighted: _recurrence != RecurrenceRule.none,
                  onTap: _pickRecurrence,
                ),
                _PropertyChip(
                  icon: _notificationsEnabled
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  label: _notificationsEnabled ? 'Alerta ativo' : 'Sem alerta',
                  highlighted: _notificationsEnabled,
                  onTap: () => setState(
                    () => _notificationsEnabled = !_notificationsEnabled,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                for (final token in ReminderColorToken.values)
                  _ColorTokenButton(
                    token: token,
                    selected: token == _color,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _color = token);
                    },
                  ),
              ],
            ),
            if (_generalError != null) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: c.holidayBg,
                  borderRadius: BorderRadius.circular(CalendariumRadii.md),
                ),
                child: Text(
                  _generalError!,
                  style: CalendariumTypography.caption(c.statusError),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                if (_isEditing) ...<Widget>[
                  SizedBox(
                    height: 48,
                    child: TextButton(
                      key: const ValueKey<String>('reminder_delete_button'),
                      onPressed: _saving ? null : _confirmDelete,
                      style: TextButton.styleFrom(
                        foregroundColor: c.statusError,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(CalendariumRadii.md),
                        ),
                      ),
                      child: const Text('Excluir'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      key: const ValueKey<String>('reminder_save_button'),
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: c.primary,
                        foregroundColor: c.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(CalendariumRadii.md),
                        ),
                      ),
                      child: _saving
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: c.onPrimary,
                              ),
                            )
                          : Text(
                              _isEditing ? 'Salvar alteracoes' : 'Salvar',
                              style: CalendariumTypography.label(c.onPrimary),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PropertyChip extends StatelessWidget {
  const _PropertyChip({
    required this.icon,
    required this.label,
    required this.highlighted,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final bool highlighted;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: highlighted ? c.surfaceElevated : c.surface,
      borderRadius: BorderRadius.circular(CalendariumRadii.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(CalendariumRadii.full),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: 15,
                color: highlighted ? c.primary : c.muted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: CalendariumTypography.caption(
                  highlighted ? c.ink : c.muted,
                ).copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: CalendariumTypography.tabular,
                ),
              ),
              if (onClear != null) ...<Widget>[
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: onClear,
                  child: Icon(Icons.close_rounded, size: 14, color: c.muted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorTokenButton extends StatelessWidget {
  const _ColorTokenButton({
    required this.token,
    required this.selected,
    required this.onTap,
  });

  final ReminderColorToken token;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = c.colorForToken(token);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Cor ${CalendariumFormat.colorTokenLabel(token)}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(CalendariumRadii.full),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: AnimatedContainer(
              duration: CalendariumMotion.resolve(
                context,
                CalendariumMotion.fast,
              ),
              width: 28,
              height: 28,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? c.ink : Colors.transparent,
                  width: 2,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
