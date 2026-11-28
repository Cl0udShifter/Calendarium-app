import 'package:material_ui/material_ui.dart';

import '../../core/calendarium_core.dart';
import '../reminders/reminder_editor_sheet.dart';
import '../theme/calendarium_theme.dart';
import '../theme/date_formatting.dart';

class BrazilDatesScreen extends StatefulWidget {
  const BrazilDatesScreen({
    super.key,
    required this.core,
    required this.initialYear,
    required this.today,
    required this.defaultAllDayTime,
    required this.onSelectDate,
  });

  final CalendariumCore core;
  final int initialYear;
  final LocalDate today;
  final LocalTime defaultAllDayTime;
  final ValueChanged<LocalDate> onSelectDate;

  @override
  State<BrazilDatesScreen> createState() => _BrazilDatesScreenState();
}

class _BrazilDatesScreenState extends State<BrazilDatesScreen> {
  late int _year;
  AutoDateCategory? _categoryFilter;

  @override
  void initState() {
    super.initState();
    _year = widget.initialYear;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final allDates = widget.core.getBrazilDatesForYear(_year);
    final filtered = _categoryFilter == null
        ? allDates
        : allDates.where((d) => d.category == _categoryFilter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Datas do Brasil'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                IconButton(
                  key: const ValueKey<String>('brazil_dates_prev_year'),
                  onPressed: _year > LocalDate.minYear
                      ? () => setState(() => _year--)
                      : null,
                  style: IconButton.styleFrom(backgroundColor: c.surface),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  '$_year',
                  style: CalendariumTypography.display(c.ink).copyWith(
                    fontFeatures: CalendariumTypography.tabular,
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('brazil_dates_next_year'),
                  onPressed: _year < LocalDate.maxYear
                      ? () => setState(() => _year++)
                      : null,
                  style: IconButton.styleFrom(backgroundColor: c.surface),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: <Widget>[
                _FilterPill(
                  label: 'Todas (${allDates.length})',
                  selected: _categoryFilter == null,
                  onTap: () => setState(() => _categoryFilter = null),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Feriados',
                  selected: _categoryFilter == AutoDateCategory.nationalHoliday,
                  onTap: () => setState(
                    () => _categoryFilter = AutoDateCategory.nationalHoliday,
                  ),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Facultativos',
                  selected: _categoryFilter == AutoDateCategory.optionalPoint,
                  onTap: () => setState(
                    () => _categoryFilter = AutoDateCategory.optionalPoint,
                  ),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Comemorativas',
                  selected: _categoryFilter == AutoDateCategory.commemorative,
                  onTap: () => setState(
                    () => _categoryFilter = AutoDateCategory.commemorative,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = filtered[index];
                final pair = c.colorsForCategory(item.category);
                final countdown =
                    CalendariumFormat.countdown(item.date, widget.today);

                return Material(
                  color: pair.background,
                  borderRadius: BorderRadius.circular(CalendariumRadii.lg),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(CalendariumRadii.lg),
                    onTap: () {
                      widget.onSelectDate(item.date);
                      Navigator.of(context).pop();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 52,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: c.bg,
                              borderRadius:
                                  BorderRadius.circular(CalendariumRadii.md),
                            ),
                            child: Column(
                              children: <Widget>[
                                Text(
                                  item.date.day.toString().padLeft(2, '0'),
                                  style: CalendariumTypography.title(
                                    pair.foreground,
                                  ).copyWith(
                                    fontFeatures: CalendariumTypography.tabular,
                                  ),
                                ),
                                Text(
                                  CalendariumFormat.monthShort(item.date.month),
                                  style: CalendariumTypography.caption(c.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  item.title,
                                  style: CalendariumTypography.bodyMedium(
                                    pair.foreground,
                                  ).copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${CalendariumFormat.weekdayShort(item.date.weekday)} · $countdown',
                                  style: CalendariumTypography.caption(c.muted)
                                      .copyWith(
                                    fontFeatures: CalendariumTypography.tabular,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Criar lembrete nesta data',
                            onPressed: () async {
                              await showReminderEditorSheet(
                                context: context,
                                core: widget.core,
                                initialDate: item.date,
                                defaultAllDayTime: widget.defaultAllDayTime,
                              );
                            },
                            icon: Icon(
                              Icons.add_rounded,
                              color: pair.foreground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? c.primary : c.surface,
      borderRadius: BorderRadius.circular(CalendariumRadii.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(CalendariumRadii.full),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: Text(
            label,
            style: CalendariumTypography.caption(
              selected ? c.onPrimary : c.muted,
            ).copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: CalendariumTypography.tabular,
            ),
          ),
        ),
      ),
    );
  }
}
