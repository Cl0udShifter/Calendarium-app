import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/calendarium_core.dart';
import '../theme/calendarium_theme.dart';
import '../theme/date_formatting.dart';
import 'occurrence_card.dart';

enum _TimelineRange { next30Days, currentMonth, currentYear }

enum _SourceFilter { all, remindersOnly, brazilDatesOnly }

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({
    super.key,
    required this.core,
    required this.settings,
    required this.today,
    required this.onCreateReminder,
    required this.onEditOccurrence,
    required this.onToggleOccurrence,
    required this.onDeleteReminder,
    required this.onScrollDirectionChanged,
  });

  final CalendariumCore core;
  final AppSettings settings;
  final LocalDate today;
  final VoidCallback onCreateReminder;
  final ValueChanged<TimelineOccurrence> onEditOccurrence;
  final ValueChanged<TimelineOccurrence> onToggleOccurrence;
  final Future<void> Function(TimelineOccurrence occurrence) onDeleteReminder;
  final ValueChanged<bool> onScrollDirectionChanged;

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final TextEditingController _searchController = TextEditingController();
  _TimelineRange _range = _TimelineRange.next30Days;
  _SourceFilter _source = _SourceFilter.all;
  bool _includeCompleted = true;
  late Stream<List<TimelineOccurrence>> _timelineStream;

  @override
  void initState() {
    super.initState();
    _rebuildStream();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  TimelineFilter _currentFilter() {
    final today = widget.today;
    final ({LocalDate from, LocalDate to}) bounds = switch (_range) {
      _TimelineRange.next30Days => (
          from: today.addDays(-1),
          to: today.addDays(30),
        ),
      _TimelineRange.currentMonth => (
          from: LocalDate(today.year, today.month, 1),
          to: LocalDate(
            today.year,
            today.month,
            LocalDate.daysInMonth(today.year, today.month),
          ),
        ),
      _TimelineRange.currentYear => (
          from: LocalDate(today.year, 1, 1),
          to: LocalDate(today.year, 12, 31),
        ),
    };

    final query = _searchController.text.trim();
    return TimelineFilter(
      fromDate: bounds.from,
      toDate: bounds.to,
      includeCompleted: _includeCompleted,
      includeUserReminders: _source != _SourceFilter.brazilDatesOnly,
      includeAutoBrazilDates: _source != _SourceFilter.remindersOnly,
      searchQuery: query.isEmpty ? null : query,
    );
  }

  void _rebuildStream() {
    _timelineStream = widget.core.watchTimeline(_currentFilter());
  }

  void _updateFilter(VoidCallback mutate) {
    setState(() {
      mutate();
      _rebuildStream();
    });
  }

  String _rangeLabel(_TimelineRange range) {
    return switch (range) {
      _TimelineRange.next30Days => '30 dias',
      _TimelineRange.currentMonth => 'Este mês',
      _TimelineRange.currentYear => 'Ano ${widget.today.year}',
    };
  }

  String _rangeSubtitle(_TimelineRange range) {
    return switch (range) {
      _TimelineRange.next30Days => 'Ontem até os próximos 30 dias',
      _TimelineRange.currentMonth =>
        'Todo o mês de ${CalendariumFormat.monthFull(widget.today.month).toLowerCase()}',
      _TimelineRange.currentYear =>
        'Janeiro a dezembro de ${widget.today.year}',
    };
  }

  Future<void> _openRangePickerSheet() async {
    final picked = await showModalBottomSheet<_TimelineRange>(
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
                      borderRadius: BorderRadius.circular(
                        CalendariumRadii.full,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Período exibido',
                    style: CalendariumTypography.title(c.ink)),
                const SizedBox(height: 10),
                for (final range in _TimelineRange.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: range == _range ? c.surfaceElevated : c.surface,
                      borderRadius: BorderRadius.circular(CalendariumRadii.md),
                      child: InkWell(
                        key: ValueKey<String>('range_option_${range.name}'),
                        borderRadius: BorderRadius.circular(
                          CalendariumRadii.md,
                        ),
                        onTap: () => Navigator.of(ctx).pop(range),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      _rangeLabel(range),
                                      style: CalendariumTypography.bodyMedium(
                                        range == _range ? c.primary : c.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _rangeSubtitle(range),
                                      style: CalendariumTypography.caption(
                                        c.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (range == _range)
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
    if (picked != null && picked != _range && mounted) {
      unawaited(HapticFeedback.selectionClick());
      _updateFilter(() => _range = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Lembretes',
                  style: CalendariumTypography.headline(c.ink),
                ),
              ),
              Material(
                color: c.surface,
                borderRadius: BorderRadius.circular(CalendariumRadii.full),
                child: InkWell(
                  key: const ValueKey<String>('timeline_range_button'),
                  onTap: _openRangePickerSheet,
                  borderRadius: BorderRadius.circular(CalendariumRadii.full),
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          _rangeLabel(_range),
                          style: CalendariumTypography.caption(c.ink).copyWith(
                            fontWeight: FontWeight.w600,
                            fontFeatures: CalendariumTypography.tabular,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: c.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  key: const ValueKey<String>('timeline_search_field'),
                  controller: _searchController,
                  onChanged: (_) => _updateFilter(() {}),
                  decoration: InputDecoration(
                    hintText: 'Buscar lembretes ou datas',
                    prefixIcon:
                        Icon(Icons.search_rounded, size: 20, color: c.muted),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              _updateFilter(() {});
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: c.muted,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: _includeCompleted
                    ? 'Ocultar lembretes concluídos'
                    : 'Mostrar lembretes concluídos',
                child: Semantics(
                  button: true,
                  toggled: !_includeCompleted,
                  label: _includeCompleted
                      ? 'Ocultar lembretes concluídos'
                      : 'Mostrar lembretes concluídos',
                  child: Material(
                    color: _includeCompleted
                        ? c.surface
                        : c.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(CalendariumRadii.md),
                    child: InkWell(
                      key: const ValueKey<String>('toggle_completed_button'),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _updateFilter(
                          () => _includeCompleted = !_includeCompleted,
                        );
                      },
                      borderRadius: BorderRadius.circular(CalendariumRadii.md),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          _includeCompleted
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                          color: _includeCompleted ? c.muted : c.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _SourceSegmentedControl(
            current: _source,
            onSelected: (value) {
              HapticFeedback.selectionClick();
              _updateFilter(() => _source = value);
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: StreamBuilder<List<TimelineOccurrence>>(
            stream: _timelineStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'Não foi possível carregar sua agenda.',
                          style: CalendariumTypography.title(c.ink),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => _updateFilter(() {}),
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: <Widget>[
                      for (var i = 0; i < 4; i++) ...<Widget>[
                        Container(
                          height: 60,
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius:
                                BorderRadius.circular(CalendariumRadii.lg),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                );
              }

              final items = snapshot.data ?? const <TimelineOccurrence>[];
              if (items.isEmpty) {
                final hasActiveFilters =
                    _searchController.text.trim().isNotEmpty ||
                        _source != _SourceFilter.all ||
                        !_includeCompleted;
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius:
                            BorderRadius.circular(CalendariumRadii.lg),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            hasActiveFilters
                                ? 'Nenhum resultado encontrado'
                                : 'Nada agendado neste período',
                            style: CalendariumTypography.title(c.ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            hasActiveFilters
                                ? 'Tente outro termo ou ajuste os filtros acima.'
                                : 'Crie um lembrete rápido ou amplie o período para ver datas futuras.',
                            style: CalendariumTypography.body(c.muted),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: hasActiveFilters
                                ? () {
                                    _searchController.clear();
                                    _updateFilter(() {
                                      _source = _SourceFilter.all;
                                      _includeCompleted = true;
                                    });
                                  }
                                : widget.onCreateReminder,
                            style: FilledButton.styleFrom(
                              backgroundColor: c.primary,
                              foregroundColor: c.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(CalendariumRadii.md),
                              ),
                            ),
                            child: Text(
                              hasActiveFilters
                                  ? 'Limpar filtros'
                                  : 'Novo lembrete',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final groups =
                  <({LocalDate date, List<TimelineOccurrence> items})>[];
              for (final item in items) {
                if (groups.isEmpty || groups.last.date != item.date) {
                  groups.add((
                    date: item.date,
                    items: <TimelineOccurrence>[item],
                  ));
                } else {
                  groups.last.items.add(item);
                }
              }

              return NotificationListener<UserScrollNotification>(
                onNotification: (notification) {
                  if (notification.direction.name == 'reverse') {
                    widget.onScrollDirectionChanged(false);
                  } else if (notification.direction.name == 'forward') {
                    widget.onScrollDirectionChanged(true);
                  }
                  return false;
                },
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: groups.length,
                  itemBuilder: (context, groupIndex) {
                    final group = groups[groupIndex];
                    final isToday = group.date == widget.today;
                    return Padding(
                      padding: EdgeInsets.only(
                        top: groupIndex == 0 ? 0 : 16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(left: 2, bottom: 8),
                            child: Text(
                              CalendariumFormat.dayHeading(
                                group.date,
                                today: widget.today,
                              ),
                              style: CalendariumTypography.label(
                                isToday ? c.primary : c.muted,
                              ).copyWith(
                                fontFeatures: CalendariumTypography.tabular,
                              ),
                            ),
                          ),
                          for (var i = 0;
                              i < group.items.length;
                              i++) ...<Widget>[
                            if (i > 0) const SizedBox(height: 8),
                            _buildItemTile(context, group.items[i]),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildItemTile(BuildContext context, TimelineOccurrence item) {
    final c = context.colors;
    final isReminder = item.kind == TimelineItemKind.userReminder &&
        item.sourceReminderId != null;

    final card = OccurrenceCard(
      key: ValueKey<String>('timeline_${item.occurrenceId}'),
      occurrence: item,
      defaultAllDayTime: widget.settings.defaultAllDayNotifyTime,
      onTap: isReminder ? () => widget.onEditOccurrence(item) : null,
      onLongPress: isReminder ? () => widget.onDeleteReminder(item) : null,
      onToggleComplete:
          isReminder ? () => widget.onToggleOccurrence(item) : null,
    );

    if (!isReminder) {
      return card;
    }

    return Dismissible(
      key: ValueKey<String>('dismiss_${item.occurrenceId}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: c.holidayBg,
          borderRadius: BorderRadius.circular(CalendariumRadii.lg),
        ),
        child: Icon(Icons.delete_outline_rounded, color: c.statusError),
      ),
      confirmDismiss: (_) async {
        await widget.onDeleteReminder(item);
        return false;
      },
      child: card,
    );
  }
}

class _SourceSegmentedControl extends StatelessWidget {
  const _SourceSegmentedControl({
    required this.current,
    required this.onSelected,
  });

  final _SourceFilter current;
  final ValueChanged<_SourceFilter> onSelected;

  String _label(_SourceFilter filter) {
    return switch (filter) {
      _SourceFilter.all => 'Tudo',
      _SourceFilter.remindersOnly => 'Lembretes',
      _SourceFilter.brazilDatesOnly => 'Datas',
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const filters = _SourceFilter.values;
    final activeIndex = filters.indexOf(current);
    final pillColor =
        c.brightness == Brightness.dark ? c.surfaceElevated : c.bg;

    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(CalendariumRadii.md),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / filters.length;
          return Stack(
            children: <Widget>[
              AnimatedPositioned(
                duration: CalendariumMotion.resolve(
                  context,
                  CalendariumMotion.standard,
                ),
                curve: CalendariumMotion.easeOut,
                left: activeIndex * segmentWidth,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: pillColor,
                    borderRadius: BorderRadius.circular(CalendariumRadii.sm),
                  ),
                ),
              ),
              Row(
                children: <Widget>[
                  for (final filter in filters)
                    Expanded(
                      child: GestureDetector(
                        key: ValueKey<String>('source_filter_${filter.name}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelected(filter),
                        child: Center(
                          child: Text(
                            _label(filter),
                            style: CalendariumTypography.label(
                              filter == current ? c.primary : c.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
