import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/calendarium_core.dart';
import '../reminders/occurrence_card.dart';
import '../theme/calendarium_theme.dart';
import '../theme/date_formatting.dart';
import 'brazil_dates_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.core,
    required this.settings,
    required this.today,
    required this.selectedDate,
    required this.onSelectDate,
    required this.onCreateReminderForDate,
    required this.onEditOccurrence,
    required this.onToggleOccurrence,
    required this.onScrollDirectionChanged,
  });

  final CalendariumCore core;
  final AppSettings settings;
  final LocalDate today;
  final LocalDate selectedDate;
  final ValueChanged<LocalDate> onSelectDate;
  final ValueChanged<LocalDate> onCreateReminderForDate;
  final ValueChanged<TimelineOccurrence> onEditOccurrence;
  final ValueChanged<TimelineOccurrence> onToggleOccurrence;
  final ValueChanged<bool> onScrollDirectionChanged;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const int _baseYear = LocalDate.minYear;
  static const int _totalMonths =
      (LocalDate.maxYear - LocalDate.minYear + 1) * 12;

  late final PageController _pageController;
  late int _visibleYear;
  late int _visibleMonth;
  late Stream<List<TimelineOccurrence>> _dayStream;
  late LocalDate _streamDate;
  int _retryNonce = 0;

  static int _monthIndex(int year, int month) =>
      (year - _baseYear) * 12 + (month - 1);

  static ({int year, int month}) _fromIndex(int index) {
    final year = _baseYear + (index ~/ 12);
    final month = (index % 12) + 1;
    return (year: year, month: month);
  }

  @override
  void initState() {
    super.initState();
    _visibleYear = widget.selectedDate.year;
    _visibleMonth = widget.selectedDate.month;
    _pageController = PageController(
      initialPage: _monthIndex(_visibleYear, _visibleMonth),
    );
    _streamDate = widget.selectedDate;
    _dayStream = widget.core.watchDayOccurrences(_streamDate);
  }

  @override
  void didUpdateWidget(covariant CalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDate != _streamDate) {
      _streamDate = widget.selectedDate;
      _dayStream = widget.core.watchDayOccurrences(_streamDate);
    }
    if (oldWidget.selectedDate != widget.selectedDate &&
        (widget.selectedDate.year != _visibleYear ||
            widget.selectedDate.month != _visibleMonth)) {
      _jumpToMonth(widget.selectedDate.year, widget.selectedDate.month);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _jumpToMonth(int year, int month) {
    final target = _monthIndex(year, month);
    setState(() {
      _visibleYear = year;
      _visibleMonth = month;
    });
    if (_pageController.hasClients) {
      final currentPage = _pageController.page?.round() ?? target;
      if ((currentPage - target).abs() <= 2) {
        _pageController.animateToPage(
          target,
          duration: CalendariumMotion.resolve(context, CalendariumMotion.sheet),
          curve: CalendariumMotion.easeOut,
        );
      } else {
        _pageController.jumpToPage(target);
      }
    }
  }

  void _goToToday() {
    HapticFeedback.selectionClick();
    widget.onSelectDate(widget.today);
    _jumpToMonth(widget.today.year, widget.today.month);
  }

  Future<void> _openMonthYearPicker() async {
    final picked = await showModalBottomSheet<({int year, int month})>(
      context: context,
      builder: (ctx) => _MonthYearPickerSheet(
        initialYear: _visibleYear,
        initialMonth: _visibleMonth,
      ),
    );
    if (picked == null || !mounted) return;
    final clampedDay = widget.selectedDate.day.clamp(
      1,
      LocalDate.daysInMonth(picked.year, picked.month),
    );
    widget.onSelectDate(LocalDate(picked.year, picked.month, clampedDay));
    _jumpToMonth(picked.year, picked.month);
  }

  void _openBrazilDatesGuide() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BrazilDatesScreen(
          core: widget.core,
          initialYear: _visibleYear,
          today: widget.today,
          defaultAllDayTime: widget.settings.defaultAllDayNotifyTime,
          onSelectDate: (date) {
            widget.onSelectDate(date);
            _jumpToMonth(date.year, date.month);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final showTodayPill = widget.selectedDate != widget.today ||
        _visibleYear != widget.today.year ||
        _visibleMonth != widget.today.month;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 640;
        final horizontalPadding = constraints.maxWidth >= 430 ? 20.0 : 16.0;

        final header = _CalendarHeader(
          year: _visibleYear,
          month: _visibleMonth,
          showTodayPill: showTodayPill,
          horizontalPadding: horizontalPadding,
          onTapMonthYear: _openMonthYearPicker,
          onTapToday: _goToToday,
          onTapBrazilDates: _openBrazilDatesGuide,
        );

        final monthMosaic = _MonthMosaicPanel(
          core: widget.core,
          settings: widget.settings,
          visibleYear: _visibleYear,
          visibleMonth: _visibleMonth,
          today: widget.today,
          selectedDate: widget.selectedDate,
          pageController: _pageController,
          totalMonths: _totalMonths,
          horizontalPadding: horizontalPadding,
          onPageChanged: (index) {
            final ym = _fromIndex(index);
            setState(() {
              _visibleYear = ym.year;
              _visibleMonth = ym.month;
            });
          },
          onSelectDate: (date) {
            HapticFeedback.selectionClick();
            widget.onSelectDate(date);
          },
        );

        final dayPanel = _SelectedDayPanel(
          key: ValueKey<String>(
            'day_${widget.selectedDate.toIsoString()}_$_retryNonce',
          ),
          date: widget.selectedDate,
          today: widget.today,
          stream: _dayStream,
          defaultAllDayTime: widget.settings.defaultAllDayNotifyTime,
          horizontalPadding: horizontalPadding,
          onRetry: () {
            setState(() {
              _retryNonce++;
              _dayStream = widget.core.watchDayOccurrences(widget.selectedDate);
            });
          },
          onAddForDay: () =>
              widget.onCreateReminderForDate(widget.selectedDate),
          onEditOccurrence: widget.onEditOccurrence,
          onToggleOccurrence: widget.onToggleOccurrence,
          onScrollDirectionChanged: widget.onScrollDirectionChanged,
        );

        if (isWide) {
          return Column(
            children: <Widget>[
              header,
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(width: 368, child: monthMosaic),
                    VerticalDivider(width: 1, thickness: 1, color: c.border),
                    Expanded(child: dayPanel),
                  ],
                ),
              ),
            ],
          );
        }

        return Column(
          children: <Widget>[
            header,
            monthMosaic,
            const SizedBox(height: CalendariumSpacing.xs),
            Expanded(child: dayPanel),
          ],
        );
      },
    );
  }
}

class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader({
    required this.year,
    required this.month,
    required this.showTodayPill,
    required this.horizontalPadding,
    required this.onTapMonthYear,
    required this.onTapToday,
    required this.onTapBrazilDates,
  });

  final int year;
  final int month;
  final bool showTodayPill;
  final double horizontalPadding;
  final VoidCallback onTapMonthYear;
  final VoidCallback onTapToday;
  final VoidCallback onTapBrazilDates;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        CalendariumSpacing.sm,
        horizontalPadding,
        CalendariumSpacing.xs,
      ),
      child: SizedBox(
        height: 48,
        child: Row(
          children: <Widget>[
            InkWell(
              key: const ValueKey<String>('month_year_selector'),
              onTap: onTapMonthYear,
              borderRadius: BorderRadius.circular(CalendariumRadii.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '$year',
                      style: CalendariumTypography.caption(c.muted).copyWith(
                        fontFeatures: CalendariumTypography.tabular,
                        height: 1.0,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          CalendariumFormat.monthFull(month),
                          style: CalendariumTypography.headline(c.ink),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: c.muted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            AnimatedSwitcher(
              duration: CalendariumMotion.resolve(
                context,
                CalendariumMotion.standard,
              ),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.92, end: 1.0).animate(anim),
                  child: child,
                ),
              ),
              child: showTodayPill
                  ? Padding(
                      key: const ValueKey<String>('today_pill_visible'),
                      padding: const EdgeInsets.only(right: 8),
                      child: Material(
                        color: c.surface,
                        borderRadius:
                            BorderRadius.circular(CalendariumRadii.full),
                        child: InkWell(
                          key: const ValueKey<String>('today_pill_button'),
                          onTap: onTapToday,
                          borderRadius:
                              BorderRadius.circular(CalendariumRadii.full),
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            child: Text(
                              'Hoje',
                              style: CalendariumTypography.label(c.primary),
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(
                      key: ValueKey<String>('today_pill_hidden'),
                    ),
            ),
            Semantics(
              button: true,
              label: 'Guia anual de datas do Brasil',
              child: Material(
                color: c.surface,
                borderRadius: BorderRadius.circular(CalendariumRadii.md),
                child: InkWell(
                  key: const ValueKey<String>('brazil_dates_guide_button'),
                  onTap: onTapBrazilDates,
                  borderRadius: BorderRadius.circular(CalendariumRadii.md),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.outlined_flag_rounded,
                      size: 20,
                      color: c.ink,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthMosaicPanel extends StatelessWidget {
  const _MonthMosaicPanel({
    required this.core,
    required this.settings,
    required this.visibleYear,
    required this.visibleMonth,
    required this.today,
    required this.selectedDate,
    required this.pageController,
    required this.totalMonths,
    required this.horizontalPadding,
    required this.onPageChanged,
    required this.onSelectDate,
  });

  final CalendariumCore core;
  final AppSettings settings;
  final int visibleYear;
  final int visibleMonth;
  final LocalDate today;
  final LocalDate selectedDate;
  final PageController pageController;
  final int totalMonths;
  final double horizontalPadding;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<LocalDate> onSelectDate;

  static int rowCountFor(int year, int month, {required bool startsOnMonday}) {
    final first = LocalDate(year, month, 1);
    final leading = startsOnMonday ? first.weekday - 1 : first.weekday % 7;
    final totalDays = LocalDate.daysInMonth(year, month);
    return (leading + totalDays) <= 35 ? 5 : 6;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final weekdayLetters = CalendariumFormat.weekdayLetters(
      startsOnMonday: settings.weekStartsOnMonday,
    );
    final sundayIndex = settings.weekStartsOnMonday ? 6 : 0;
    final rows = rowCountFor(
      visibleYear,
      visibleMonth,
      startsOnMonday: settings.weekStartsOnMonday,
    );
    final gridHeight = rows * 44.0 + (rows - 1) * 4.0 + 4.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Row(
            children: <Widget>[
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        weekdayLetters[i],
                        style: CalendariumTypography.caption(
                          i == sundayIndex ? c.holiday : c.faint,
                        ).copyWith(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        AnimatedContainer(
          duration: CalendariumMotion.resolve(
            context,
            CalendariumMotion.standard,
          ),
          curve: CalendariumMotion.easeOut,
          height: gridHeight,
          child: PageView.builder(
            controller: pageController,
            itemCount: totalMonths,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              final year = LocalDate.minYear + (index ~/ 12);
              final month = (index % 12) + 1;
              return _MonthGridPage(
                key: ValueKey<String>('month_${year}_$month'),
                core: core,
                year: year,
                month: month,
                weekStartsOnMonday: settings.weekStartsOnMonday,
                today: today,
                selectedDate: selectedDate,
                horizontalPadding: horizontalPadding,
                onSelectDate: onSelectDate,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MonthGridPage extends StatefulWidget {
  const _MonthGridPage({
    super.key,
    required this.core,
    required this.year,
    required this.month,
    required this.weekStartsOnMonday,
    required this.today,
    required this.selectedDate,
    required this.horizontalPadding,
    required this.onSelectDate,
  });

  final CalendariumCore core;
  final int year;
  final int month;
  final bool weekStartsOnMonday;
  final LocalDate today;
  final LocalDate selectedDate;
  final double horizontalPadding;
  final ValueChanged<LocalDate> onSelectDate;

  @override
  State<_MonthGridPage> createState() => _MonthGridPageState();
}

class _MonthGridPageState extends State<_MonthGridPage> {
  late Stream<CalendarMonthData> _monthStream;

  @override
  void initState() {
    super.initState();
    _monthStream = widget.core.watchMonth(widget.year, widget.month);
  }

  @override
  void didUpdateWidget(covariant _MonthGridPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.year != widget.year || oldWidget.month != widget.month) {
      _monthStream = widget.core.watchMonth(widget.year, widget.month);
    }
  }

  List<LocalDate?> _buildCells() {
    final first = LocalDate(widget.year, widget.month, 1);
    final leading =
        widget.weekStartsOnMonday ? first.weekday - 1 : first.weekday % 7;
    final totalDays = LocalDate.daysInMonth(widget.year, widget.month);
    final rowCount = (leading + totalDays) <= 35 ? 5 : 6;
    final totalCells = rowCount * 7;
    final cells = <LocalDate?>[];

    for (var i = leading; i > 0; i--) {
      final candidate = _safeAddDays(first, -i);
      cells.add(candidate);
    }
    for (var d = 1; d <= totalDays; d++) {
      cells.add(LocalDate(widget.year, widget.month, d));
    }
    var trailing = 1;
    final last = LocalDate(widget.year, widget.month, totalDays);
    while (cells.length < totalCells) {
      cells.add(_safeAddDays(last, trailing));
      trailing++;
    }
    return cells;
  }

  LocalDate? _safeAddDays(LocalDate origin, int delta) {
    final dt = DateTime.utc(origin.year, origin.month, origin.day)
        .add(Duration(days: delta));
    if (dt.year < LocalDate.minYear || dt.year > LocalDate.maxYear) {
      return null;
    }
    return LocalDate(dt.year, dt.month, dt.day);
  }

  @override
  Widget build(BuildContext context) {
    final cells = _buildCells();
    final rowCount = cells.length ~/ 7;

    return StreamBuilder<CalendarMonthData>(
      stream: _monthStream,
      builder: (context, snapshot) {
        final daysMap =
            snapshot.data?.days ?? const <LocalDate, CalendarDaySummary>{};
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
          child: Column(
            children: <Widget>[
              for (var row = 0; row < rowCount; row++) ...<Widget>[
                if (row > 0) const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    for (var col = 0; col < 7; col++) ...<Widget>[
                      if (col > 0) const SizedBox(width: 4),
                      Expanded(
                        child: _CalendarDayCell(
                          date: cells[row * 7 + col],
                          inCurrentMonth:
                              cells[row * 7 + col]?.month == widget.month &&
                                  cells[row * 7 + col]?.year == widget.year,
                          isSelected:
                              cells[row * 7 + col] == widget.selectedDate,
                          isToday: cells[row * 7 + col] == widget.today,
                          summary: cells[row * 7 + col] != null
                              ? daysMap[cells[row * 7 + col]!]
                              : null,
                          onTap: cells[row * 7 + col] != null
                              ? () => widget.onSelectDate(cells[row * 7 + col]!)
                              : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.inCurrentMonth,
    required this.isSelected,
    required this.isToday,
    required this.summary,
    required this.onTap,
  });

  final LocalDate? date;
  final bool inCurrentMonth;
  final bool isSelected;
  final bool isToday;
  final CalendarDaySummary? summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (date == null) {
      return const SizedBox(height: 44);
    }
    final c = context.colors;
    final hasNationalHoliday = summary?.hasNationalHoliday ?? false;
    final hasOptionalPoint = summary?.hasOptionalPoint ?? false;
    final hasCommemorative = summary?.hasCommemorativeDate ?? false;
    final reminderCount = summary?.reminderCount ?? 0;
    final colors = summary?.reminderColors ?? const <ReminderColorToken>[];

    Color bg = Colors.transparent;
    Color textColor = inCurrentMonth ? c.ink : c.faint.withValues(alpha: 0.45);

    if (isSelected) {
      bg = c.primary;
      textColor = c.onPrimary;
    } else if (inCurrentMonth) {
      if (hasNationalHoliday) {
        bg = c.holidayBg;
        textColor = c.holiday;
      } else if (reminderCount > 0) {
        bg = c.heatmapFill(reminderCount);
      } else if (hasOptionalPoint) {
        bg = c.optionalPointBg;
        textColor = c.optionalPoint;
      }
      if (isToday && !hasNationalHoliday) {
        textColor = c.primary;
      }
    }

    final border = isToday && !isSelected && inCurrentMonth
        ? Border.all(color: c.primary, width: 1.5)
        : null;

    final markerDots = <Color>[
      for (final tok in colors.take(3))
        isSelected ? c.onPrimary.withValues(alpha: 0.85) : c.colorForToken(tok),
      if (colors.isEmpty && hasCommemorative && inCurrentMonth)
        isSelected ? c.onPrimary.withValues(alpha: 0.85) : c.commemorative,
    ];

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${date!.day} de ${CalendariumFormat.monthFull(date!.month)}'
          '${hasNationalHoliday ? ', feriado nacional' : ''}'
          '${reminderCount > 0 ? ', $reminderCount lembretes' : ''}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey<String>('day_cell_${date!.toIsoString()}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(CalendariumRadii.md),
          child: AnimatedContainer(
            duration: CalendariumMotion.resolve(
              context,
              CalendariumMotion.standard,
            ),
            curve: CalendariumMotion.easeOut,
            height: 44,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(CalendariumRadii.md),
              border: border,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  '${date!.day}',
                  style: CalendariumTypography.dayNumber(
                    textColor,
                    weight: isSelected || isToday
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 4,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      for (var i = 0; i < markerDots.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: 3),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: markerDots[i],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedDayPanel extends StatelessWidget {
  const _SelectedDayPanel({
    super.key,
    required this.date,
    required this.today,
    required this.stream,
    required this.defaultAllDayTime,
    required this.horizontalPadding,
    required this.onRetry,
    required this.onAddForDay,
    required this.onEditOccurrence,
    required this.onToggleOccurrence,
    required this.onScrollDirectionChanged,
  });

  final LocalDate date;
  final LocalDate today;
  final Stream<List<TimelineOccurrence>> stream;
  final LocalTime defaultAllDayTime;
  final double horizontalPadding;
  final VoidCallback onRetry;
  final VoidCallback onAddForDay;
  final ValueChanged<TimelineOccurrence> onEditOccurrence;
  final ValueChanged<TimelineOccurrence> onToggleOccurrence;
  final ValueChanged<bool> onScrollDirectionChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return StreamBuilder<List<TimelineOccurrence>>(
      stream: stream,
      builder: (context, snapshot) {
        final items = snapshot.data;
        final count = items?.length ?? 0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                CalendariumSpacing.xs,
                horizontalPadding,
                CalendariumSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      CalendariumFormat.dayHeading(date, today: today),
                      style: CalendariumTypography.title(c.ink).copyWith(
                        fontFeatures: CalendariumTypography.tabular,
                      ),
                    ),
                  ),
                  if (items != null)
                    Text(
                      count == 1 ? '1 item' : '$count itens',
                      style: CalendariumTypography.caption(c.muted).copyWith(
                        fontFeatures: CalendariumTypography.tabular,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _buildBody(context, snapshot),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncSnapshot<List<TimelineOccurrence>> snapshot,
  ) {
    final c = context.colors;

    if (snapshot.hasError) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.holidayBg,
              borderRadius: BorderRadius.circular(CalendariumRadii.lg),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Nao foi possivel carregar os itens deste dia.',
                    style: CalendariumTypography.body(c.holiday),
                  ),
                ),
                TextButton(
                  onPressed: onRetry,
                  child: Text(
                    'Tentar',
                    style: CalendariumTypography.label(c.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Column(
          children: <Widget>[
            _SkeletonRow(color: c.surface),
            const SizedBox(height: 8),
            _SkeletonRow(color: c.surface),
          ],
        ),
      );
    }

    final items = snapshot.data ?? const <TimelineOccurrence>[];
    if (items.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(CalendariumRadii.lg),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Dia livre',
                    style: CalendariumTypography.body(c.muted),
                  ),
                ),
                TextButton(
                  key: const ValueKey<String>('empty_day_add_button'),
                  onPressed: onAddForDay,
                  style: TextButton.styleFrom(
                    foregroundColor: c.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                  child: Text(
                    '+ Adicionar neste dia',
                    style: CalendariumTypography.label(c.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return NotificationListener<UserScrollNotification>(
      onNotification: (notification) {
        if (notification.direction.name == 'reverse') {
          onScrollDirectionChanged(false);
        } else if (notification.direction.name == 'forward') {
          onScrollDirectionChanged(true);
        }
        return false;
      },
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          4,
          horizontalPadding,
          88,
        ),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = items[index];
          return OccurrenceCard(
            key: ValueKey<String>(item.occurrenceId),
            occurrence: item,
            defaultAllDayTime: defaultAllDayTime,
            onTap: item.kind == TimelineItemKind.userReminder
                ? () => onEditOccurrence(item)
                : null,
            onToggleComplete: item.kind == TimelineItemKind.userReminder
                ? () => onToggleOccurrence(item)
                : null,
          );
        },
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(CalendariumRadii.lg),
      ),
    );
  }
}

class _MonthYearPickerSheet extends StatefulWidget {
  const _MonthYearPickerSheet({
    required this.initialYear,
    required this.initialMonth,
  });

  final int initialYear;
  final int initialMonth;

  @override
  State<_MonthYearPickerSheet> createState() => _MonthYearPickerSheetState();
}

class _MonthYearPickerSheetState extends State<_MonthYearPickerSheet> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.initialYear;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(CalendariumRadii.full),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                IconButton(
                  onPressed: _year > LocalDate.minYear
                      ? () => setState(() => _year--)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  '$_year',
                  style: CalendariumTypography.headline(c.ink).copyWith(
                    fontFeatures: CalendariumTypography.tabular,
                  ),
                ),
                IconButton(
                  onPressed: _year < LocalDate.maxYear
                      ? () => setState(() => _year++)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.3,
              ),
              itemBuilder: (context, idx) {
                final m = idx + 1;
                final isCurrent =
                    _year == widget.initialYear && m == widget.initialMonth;
                return Material(
                  color: isCurrent ? c.primary : c.surface,
                  borderRadius: BorderRadius.circular(CalendariumRadii.md),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(CalendariumRadii.md),
                    onTap: () => Navigator.of(context).pop(
                      (year: _year, month: m),
                    ),
                    child: Center(
                      child: Text(
                        CalendariumFormat.monthFull(m),
                        style: CalendariumTypography.label(
                          isCurrent ? c.onPrimary : c.ink,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
