import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/calendarium_core.dart';
import '../reminders/occurrence_card.dart';
import '../theme/calendarium_theme.dart';
import '../theme/date_formatting.dart';
import 'brazil_dates_screen.dart';

enum _CalendarZoomLevel { month, year, decade }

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
    required this.onDeleteReminder,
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
  final Future<void> Function(TimelineOccurrence occurrence) onDeleteReminder;
  final ValueChanged<bool> onScrollDirectionChanged;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const int _baseYear = LocalDate.minYear;
  static const int _totalMonths =
      (LocalDate.maxYear - LocalDate.minYear + 1) * 12;
  static const int _totalYears = LocalDate.maxYear - LocalDate.minYear + 1;
  static const int _yearsPerPage = 12;
  static const int _totalDecadePages =
      (_totalYears + _yearsPerPage - 1) ~/ _yearsPerPage;

  late PageController _monthPageController;
  late PageController _yearPageController;
  late PageController _decadePageController;

  late int _visibleYear;
  late int _visibleMonth;
  _CalendarZoomLevel _zoomLevel = _CalendarZoomLevel.month;
  // +1 = zooming out (month -> year -> decade), -1 = zooming in
  int _zoomDirection = 1;

  late Stream<List<TimelineOccurrence>> _dayStream;
  late LocalDate _streamDate;
  int _retryNonce = 0;

  // In-memory cache prevents blank first-frame flashes while swiping months.
  final Map<String, CalendarMonthData> _monthCache =
      <String, CalendarMonthData>{};

  static int _monthIndex(int year, int month) =>
      (year - _baseYear) * 12 + (month - 1);

  static ({int year, int month}) _fromMonthIndex(int index) {
    final year = _baseYear + (index ~/ 12);
    final month = (index % 12) + 1;
    return (year: year, month: month);
  }

  static int _yearIndex(int year) => year - _baseYear;

  static int _decadePageForYear(int year) =>
      ((year - _baseYear) ~/ _yearsPerPage).clamp(0, _totalDecadePages - 1);

  static ({int start, int end}) _decadeBoundsForPage(int page) {
    final start = _baseYear + page * _yearsPerPage;
    final end = (start + _yearsPerPage - 1).clamp(start, LocalDate.maxYear);
    return (start: start, end: end);
  }

  static String _cacheKey(int year, int month) => '$year-$month';

  @override
  void initState() {
    super.initState();
    _visibleYear = widget.selectedDate.year;
    _visibleMonth = widget.selectedDate.month;
    _monthPageController = PageController(
      initialPage: _monthIndex(_visibleYear, _visibleMonth),
    );
    _yearPageController = PageController(
      initialPage: _yearIndex(_visibleYear),
    );
    _decadePageController = PageController(
      initialPage: _decadePageForYear(_visibleYear),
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
    _monthPageController.dispose();
    _yearPageController.dispose();
    _decadePageController.dispose();
    super.dispose();
  }

  void _jumpToMonth(int year, int month) {
    final target = _monthIndex(year, month);
    setState(() {
      _visibleYear = year;
      _visibleMonth = month;
    });
    if (_monthPageController.hasClients) {
      final currentPage = _monthPageController.page?.round() ?? target;
      if ((currentPage - target).abs() <= 2) {
        unawaited(
          _monthPageController.animateToPage(
            target,
            duration:
                CalendariumMotion.resolve(context, CalendariumMotion.sheet),
            curve: CalendariumMotion.easeOut,
          ),
        );
      } else {
        _monthPageController.jumpToPage(target);
      }
    }
  }

  void _zoomOut() {
    HapticFeedback.selectionClick();
    if (_zoomLevel == _CalendarZoomLevel.month) {
      _yearPageController.dispose();
      _yearPageController = PageController(
        initialPage: _yearIndex(_visibleYear),
      );
      setState(() {
        _zoomDirection = 1;
        _zoomLevel = _CalendarZoomLevel.year;
      });
    } else if (_zoomLevel == _CalendarZoomLevel.year) {
      _decadePageController.dispose();
      _decadePageController = PageController(
        initialPage: _decadePageForYear(_visibleYear),
      );
      setState(() {
        _zoomDirection = 1;
        _zoomLevel = _CalendarZoomLevel.decade;
      });
    }
  }

  void _selectYearFromDecade(int year) {
    HapticFeedback.selectionClick();
    _yearPageController.dispose();
    _yearPageController = PageController(initialPage: _yearIndex(year));
    setState(() {
      _visibleYear = year;
      _zoomDirection = -1;
      _zoomLevel = _CalendarZoomLevel.year;
    });
  }

  void _selectMonthFromYear(int year, int month) {
    HapticFeedback.selectionClick();
    final clampedDay = widget.selectedDate.day.clamp(
      1,
      LocalDate.daysInMonth(year, month),
    );
    _monthPageController.dispose();
    _monthPageController = PageController(
      initialPage: _monthIndex(year, month),
    );
    setState(() {
      _visibleYear = year;
      _visibleMonth = month;
      _zoomDirection = -1;
      _zoomLevel = _CalendarZoomLevel.month;
    });
    widget.onSelectDate(LocalDate(year, month, clampedDay));
  }

  void _goToToday() {
    HapticFeedback.selectionClick();
    if (_zoomLevel != _CalendarZoomLevel.month) {
      _monthPageController.dispose();
      _monthPageController = PageController(
        initialPage: _monthIndex(widget.today.year, widget.today.month),
      );
      setState(() {
        _zoomDirection = -1;
        _zoomLevel = _CalendarZoomLevel.month;
        _visibleYear = widget.today.year;
        _visibleMonth = widget.today.month;
      });
      widget.onSelectDate(widget.today);
      return;
    }
    widget.onSelectDate(widget.today);
    _jumpToMonth(widget.today.year, widget.today.month);
  }

  void _openBrazilDatesGuide() {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BrazilDatesScreen(
            core: widget.core,
            initialYear: _visibleYear,
            today: widget.today,
            defaultAllDayTime: widget.settings.defaultAllDayNotifyTime,
            onSelectDate: (date) {
              widget.onSelectDate(date);
              if (_zoomLevel != _CalendarZoomLevel.month) {
                _selectMonthFromYear(date.year, date.month);
              } else {
                _jumpToMonth(date.year, date.month);
              }
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openExpandedDaySheet(LocalDate date) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _ExpandedDaySheet(
        date: date,
        today: widget.today,
        core: widget.core,
        defaultAllDayTime: widget.settings.defaultAllDayNotifyTime,
        onAddForDay: () {
          Navigator.of(ctx).pop();
          widget.onCreateReminderForDate(date);
        },
        onEditOccurrence: (occ) {
          Navigator.of(ctx).pop();
          widget.onEditOccurrence(occ);
        },
        onToggleOccurrence: widget.onToggleOccurrence,
        onDeleteReminder: widget.onDeleteReminder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final showTodayPill = _zoomLevel != _CalendarZoomLevel.month ||
        widget.selectedDate != widget.today ||
        _visibleYear != widget.today.year ||
        _visibleMonth != widget.today.month;

    final decadeBounds = _decadeBoundsForPage(_decadePageForYear(_visibleYear));

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 640;
        final horizontalPadding = constraints.maxWidth >= 430 ? 20.0 : 16.0;

        final header = _CalendarHeader(
          zoomLevel: _zoomLevel,
          year: _visibleYear,
          month: _visibleMonth,
          decadeStart: decadeBounds.start,
          decadeEnd: decadeBounds.end,
          showTodayPill: showTodayPill,
          horizontalPadding: horizontalPadding,
          onTapTitle: _zoomLevel == _CalendarZoomLevel.decade ? null : _zoomOut,
          onTapToday: _goToToday,
          onTapBrazilDates: _openBrazilDatesGuide,
        );

        final zoomableCalendar = AnimatedSwitcher(
          duration: CalendariumMotion.resolve(
            context,
            const Duration(milliseconds: 210),
          ),
          switchInCurve: CalendariumMotion.easeOut,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            if (MediaQuery.disableAnimationsOf(context)) {
              return FadeTransition(opacity: animation, child: child);
            }
            final isIncoming =
                child.key == ValueKey<_CalendarZoomLevel>(_zoomLevel);
            // Zooming out: incoming grows from 0.90 -> 1.0, outgoing grows 1.0 -> 1.10
            // Zooming in:  incoming shrinks from 1.10 -> 1.0, outgoing shrinks 1.0 -> 0.90
            final double beginScale;
            if (_zoomDirection > 0) {
              beginScale = isIncoming ? 0.90 : 1.10;
            } else {
              beginScale = isIncoming ? 1.10 : 0.90;
            }
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: beginScale, end: 1.0)
                    .animate(animation),
                child: child,
              ),
            );
          },
          child: switch (_zoomLevel) {
            _CalendarZoomLevel.month => _MonthMosaicPanel(
                key: const ValueKey<_CalendarZoomLevel>(
                  _CalendarZoomLevel.month,
                ),
                core: widget.core,
                settings: widget.settings,
                visibleYear: _visibleYear,
                visibleMonth: _visibleMonth,
                today: widget.today,
                selectedDate: widget.selectedDate,
                pageController: _monthPageController,
                totalMonths: _totalMonths,
                horizontalPadding: horizontalPadding,
                monthCache: _monthCache,
                onCacheUpdate: (year, month, data) {
                  _monthCache[_cacheKey(year, month)] = data;
                },
                onPageChanged: (index) {
                  final ym = _fromMonthIndex(index);
                  setState(() {
                    _visibleYear = ym.year;
                    _visibleMonth = ym.month;
                  });
                },
                onSelectDate: (date) {
                  HapticFeedback.selectionClick();
                  widget.onSelectDate(date);
                },
                onLongPressDate: (date) {
                  HapticFeedback.mediumImpact();
                  widget.onSelectDate(date);
                  widget.onCreateReminderForDate(date);
                },
              ),
            _CalendarZoomLevel.year => _YearMonthsMosaic(
                key: const ValueKey<_CalendarZoomLevel>(
                  _CalendarZoomLevel.year,
                ),
                pageController: _yearPageController,
                totalYears: _totalYears,
                today: widget.today,
                selectedYear: _visibleYear,
                selectedMonth: _visibleMonth,
                horizontalPadding: horizontalPadding,
                onPageChanged: (index) {
                  setState(() => _visibleYear = _baseYear + index);
                },
                onSelectMonth: _selectMonthFromYear,
              ),
            _CalendarZoomLevel.decade => _DecadeYearsMosaic(
                key: const ValueKey<_CalendarZoomLevel>(
                  _CalendarZoomLevel.decade,
                ),
                pageController: _decadePageController,
                totalPages: _totalDecadePages,
                todayYear: widget.today.year,
                selectedYear: _visibleYear,
                horizontalPadding: horizontalPadding,
                onPageChanged: (page) {
                  final bounds = _decadeBoundsForPage(page);
                  setState(() => _visibleYear = bounds.start);
                },
                onSelectYear: _selectYearFromDecade,
              ),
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
          onExpandDay: () =>
              unawaited(_openExpandedDaySheet(widget.selectedDate)),
          onEditOccurrence: widget.onEditOccurrence,
          onToggleOccurrence: widget.onToggleOccurrence,
          onDeleteReminder: widget.onDeleteReminder,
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
                    SizedBox(width: 368, child: zoomableCalendar),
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
            zoomableCalendar,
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
    required this.zoomLevel,
    required this.year,
    required this.month,
    required this.decadeStart,
    required this.decadeEnd,
    required this.showTodayPill,
    required this.horizontalPadding,
    required this.onTapTitle,
    required this.onTapToday,
    required this.onTapBrazilDates,
  });

  final _CalendarZoomLevel zoomLevel;
  final int year;
  final int month;
  final int decadeStart;
  final int decadeEnd;
  final bool showTodayPill;
  final double horizontalPadding;
  final VoidCallback? onTapTitle;
  final VoidCallback onTapToday;
  final VoidCallback onTapBrazilDates;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final String subtitle;
    final String mainTitle;
    switch (zoomLevel) {
      case _CalendarZoomLevel.month:
        subtitle = '$year';
        mainTitle = CalendariumFormat.monthFull(month);
      case _CalendarZoomLevel.year:
        subtitle = 'Meses do ano';
        mainTitle = '$year';
      case _CalendarZoomLevel.decade:
        subtitle = 'Selecionar ano';
        mainTitle = '$decadeStart - $decadeEnd';
    }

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
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  key: const ValueKey<String>('month_year_selector'),
                  onTap: onTapTitle,
                  borderRadius: BorderRadius.circular(CalendariumRadii.sm),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              CalendariumTypography.caption(c.muted).copyWith(
                            fontFeatures: CalendariumTypography.tabular,
                            height: 1.0,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Flexible(
                              child: AnimatedSwitcher(
                                duration: CalendariumMotion.resolve(
                                  context,
                                  CalendariumMotion.fast,
                                ),
                                child: Text(
                                  mainTitle,
                                  key: ValueKey<String>(
                                    '$zoomLevel-$mainTitle',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: CalendariumTypography.headline(c.ink)
                                      .copyWith(
                                    fontFeatures: CalendariumTypography.tabular,
                                  ),
                                ),
                              ),
                            ),
                            if (onTapTitle != null) ...<Widget>[
                              const SizedBox(width: 2),
                              Icon(
                                Icons.unfold_less_rounded,
                                size: 18,
                                color: c.muted,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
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

class _YearMonthsMosaic extends StatelessWidget {
  const _YearMonthsMosaic({
    super.key,
    required this.pageController,
    required this.totalYears,
    required this.today,
    required this.selectedYear,
    required this.selectedMonth,
    required this.horizontalPadding,
    required this.onPageChanged,
    required this.onSelectMonth,
  });

  final PageController pageController;
  final int totalYears;
  final LocalDate today;
  final int selectedYear;
  final int selectedMonth;
  final double horizontalPadding;
  final ValueChanged<int> onPageChanged;
  final void Function(int year, int month) onSelectMonth;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: 268,
      child: PageView.builder(
        controller: pageController,
        itemCount: totalYears,
        onPageChanged: onPageChanged,
        itemBuilder: (context, index) {
          final year = LocalDate.minYear + index;
          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 6,
            ),
            child: Column(
              children: <Widget>[
                for (var row = 0; row < 4; row++) ...<Widget>[
                  if (row > 0) const SizedBox(height: 8),
                  Expanded(
                    child: Row(
                      children: <Widget>[
                        for (var col = 0; col < 3; col++) ...<Widget>[
                          if (col > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _ZoomTile(
                              key: ValueKey<String>(
                                'year_month_${year}_${row * 3 + col + 1}',
                              ),
                              label: CalendariumFormat.monthFull(
                                row * 3 + col + 1,
                              ),
                              isSelected: year == selectedYear &&
                                  (row * 3 + col + 1) == selectedMonth,
                              isToday: year == today.year &&
                                  (row * 3 + col + 1) == today.month,
                              colors: c,
                              onTap: () =>
                                  onSelectMonth(year, row * 3 + col + 1),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DecadeYearsMosaic extends StatelessWidget {
  const _DecadeYearsMosaic({
    super.key,
    required this.pageController,
    required this.totalPages,
    required this.todayYear,
    required this.selectedYear,
    required this.horizontalPadding,
    required this.onPageChanged,
    required this.onSelectYear,
  });

  final PageController pageController;
  final int totalPages;
  final int todayYear;
  final int selectedYear;
  final double horizontalPadding;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onSelectYear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: 268,
      child: PageView.builder(
        controller: pageController,
        itemCount: totalPages,
        onPageChanged: onPageChanged,
        itemBuilder: (context, pageIndex) {
          final startYear = LocalDate.minYear + pageIndex * 12;
          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 6,
            ),
            child: Column(
              children: <Widget>[
                for (var row = 0; row < 4; row++) ...<Widget>[
                  if (row > 0) const SizedBox(height: 8),
                  Expanded(
                    child: Row(
                      children: <Widget>[
                        for (var col = 0; col < 3; col++) ...<Widget>[
                          if (col > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _buildYearTile(
                              c,
                              startYear + row * 3 + col,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildYearTile(CalendariumColors c, int year) {
    if (year > LocalDate.maxYear) {
      return const SizedBox.shrink();
    }
    return _ZoomTile(
      key: ValueKey<String>('decade_year_$year'),
      label: '$year',
      isSelected: year == selectedYear,
      isToday: year == todayYear,
      colors: c,
      tabular: true,
      onTap: () => onSelectYear(year),
    );
  }
}

class _ZoomTile extends StatelessWidget {
  const _ZoomTile({
    super.key,
    required this.label,
    required this.isSelected,
    required this.isToday,
    required this.colors,
    required this.onTap,
    this.tabular = false,
  });

  final String label;
  final bool isSelected;
  final bool isToday;
  final CalendariumColors colors;
  final VoidCallback onTap;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final bg = isSelected ? colors.primary : colors.surface;
    final fg =
        isSelected ? colors.onPrimary : (isToday ? colors.primary : colors.ink);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(CalendariumRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(CalendariumRadii.md),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(CalendariumRadii.md),
            border: isToday && !isSelected
                ? Border.all(color: colors.primary, width: 1.5)
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: CalendariumTypography.label(fg).copyWith(
              fontSize: 14,
              fontFeatures: tabular ? CalendariumTypography.tabular : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthMosaicPanel extends StatelessWidget {
  const _MonthMosaicPanel({
    super.key,
    required this.core,
    required this.settings,
    required this.visibleYear,
    required this.visibleMonth,
    required this.today,
    required this.selectedDate,
    required this.pageController,
    required this.totalMonths,
    required this.horizontalPadding,
    required this.monthCache,
    required this.onCacheUpdate,
    required this.onPageChanged,
    required this.onSelectDate,
    required this.onLongPressDate,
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
  final Map<String, CalendarMonthData> monthCache;
  final void Function(int year, int month, CalendarMonthData data)
      onCacheUpdate;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<LocalDate> onSelectDate;
  final ValueChanged<LocalDate> onLongPressDate;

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
                initialData: monthCache['$year-$month'],
                onData: (data) => onCacheUpdate(year, month, data),
                onSelectDate: onSelectDate,
                onLongPressDate: onLongPressDate,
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
    required this.initialData,
    required this.onData,
    required this.onSelectDate,
    required this.onLongPressDate,
  });

  final CalendariumCore core;
  final int year;
  final int month;
  final bool weekStartsOnMonday;
  final LocalDate today;
  final LocalDate selectedDate;
  final double horizontalPadding;
  final CalendarMonthData? initialData;
  final ValueChanged<CalendarMonthData> onData;
  final ValueChanged<LocalDate> onSelectDate;
  final ValueChanged<LocalDate> onLongPressDate;

  @override
  State<_MonthGridPage> createState() => _MonthGridPageState();
}

class _MonthGridPageState extends State<_MonthGridPage> {
  StreamSubscription<CalendarMonthData>? _sub;
  CalendarMonthData? _monthData;

  @override
  void initState() {
    super.initState();
    _monthData = widget.initialData;
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant _MonthGridPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.year != widget.year || oldWidget.month != widget.month) {
      _monthData = widget.initialData;
      _subscribe();
    }
  }

  void _subscribe() {
    unawaited(_sub?.cancel());
    _sub = widget.core.watchMonth(widget.year, widget.month).listen((data) {
      widget.onData(data);
      if (mounted) {
        setState(() => _monthData = data);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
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
      cells.add(_safeAddDays(first, -i));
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
    final daysMap = _monthData?.days ?? const <LocalDate, CalendarDaySummary>{};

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
                      isSelected: cells[row * 7 + col] == widget.selectedDate,
                      isToday: cells[row * 7 + col] == widget.today,
                      summary: cells[row * 7 + col] != null
                          ? daysMap[cells[row * 7 + col]!]
                          : null,
                      onTap: cells[row * 7 + col] != null
                          ? () => widget.onSelectDate(cells[row * 7 + col]!)
                          : null,
                      onLongPress: cells[row * 7 + col] != null
                          ? () => widget.onLongPressDate(cells[row * 7 + col]!)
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
    required this.onLongPress,
  });

  final LocalDate? date;
  final bool inCurrentMonth;
  final bool isSelected;
  final bool isToday;
  final CalendarDaySummary? summary;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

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

    // Resolve markers with pending vs completed distinction.
    final rawMarkers = summary?.reminderMarkers ?? const <CalendarDayMarker>[];
    final markers = rawMarkers.isNotEmpty
        ? rawMarkers
        : <CalendarDayMarker>[
            for (final tok
                in summary?.reminderColors ?? const <ReminderColorToken>[])
              CalendarDayMarker(color: tok, isCompleted: false),
          ];

    // Use opaque canvas bg (never Colors.transparent = 0x00000000) to avoid dark lerp flash.
    Color bg = c.bg;
    Color textColor = inCurrentMonth ? c.ink : c.faint.withValues(alpha: 0.45);

    if (isSelected) {
      bg = c.primary;
      textColor = c.onPrimary;
    } else if (inCurrentMonth) {
      if (hasNationalHoliday) {
        bg = c.holidayBg;
        textColor = c.holiday;
      } else if (reminderCount > 0) {
        bg = Color.alphaBlend(c.heatmapFill(reminderCount), c.bg);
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

    final overflowCount = reminderCount >= 4 ? reminderCount - 2 : 0;
    final visibleMarkers =
        overflowCount > 0 ? markers.take(2).toList() : markers.take(3).toList();

    final markerWidgets = <Widget>[];
    for (var i = 0; i < visibleMarkers.length; i++) {
      final m = visibleMarkers[i];
      if (i > 0) markerWidgets.add(const SizedBox(width: 2.5));
      final baseDotColor = isSelected ? c.onPrimary : c.colorForToken(m.color);
      final dotColor = m.isCompleted
          ? baseDotColor.withValues(alpha: isSelected ? 0.34 : 0.28)
          : baseDotColor.withValues(alpha: isSelected ? 0.92 : 1.0);
      markerWidgets.add(
        Container(
          width: 4.5,
          height: 4.5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: dotColor,
          ),
        ),
      );
    }

    if (overflowCount > 0) {
      markerWidgets.add(const SizedBox(width: 2));
      markerWidgets.add(
        Text(
          '+$overflowCount',
          style: TextStyle(
            fontFamily: CalendariumTypography.fontFamily,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            height: 1.0,
            color: isSelected ? c.onPrimary.withValues(alpha: 0.90) : c.muted,
            fontFeatures: CalendariumTypography.tabular,
          ),
        ),
      );
    } else if (visibleMarkers.isEmpty && hasCommemorative && inCurrentMonth) {
      markerWidgets.add(
        Container(
          width: 4.5,
          height: 4.5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected
                ? c.onPrimary.withValues(alpha: 0.85)
                : c.commemorative,
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${date!.day} de ${CalendariumFormat.monthFull(date!.month)}'
          '${hasNationalHoliday ? ', feriado nacional' : ''}'
          '${reminderCount > 0 ? ', $reminderCount lembretes' : ''}',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(CalendariumRadii.md),
        child: InkWell(
          key: ValueKey<String>('day_cell_${date!.toIsoString()}'),
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(CalendariumRadii.md),
          child: Container(
            height: 44,
            decoration: BoxDecoration(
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
                  height: 9,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: markerWidgets,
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
    required this.onExpandDay,
    required this.onEditOccurrence,
    required this.onToggleOccurrence,
    required this.onDeleteReminder,
    required this.onScrollDirectionChanged,
  });

  final LocalDate date;
  final LocalDate today;
  final Stream<List<TimelineOccurrence>> stream;
  final LocalTime defaultAllDayTime;
  final double horizontalPadding;
  final VoidCallback onRetry;
  final VoidCallback onAddForDay;
  final VoidCallback onExpandDay;
  final ValueChanged<TimelineOccurrence> onEditOccurrence;
  final ValueChanged<TimelineOccurrence> onToggleOccurrence;
  final Future<void> Function(TimelineOccurrence occurrence) onDeleteReminder;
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
                  if (count >= 4) ...<Widget>[
                    Material(
                      color: c.surface,
                      borderRadius:
                          BorderRadius.circular(CalendariumRadii.full),
                      child: InkWell(
                        key: const ValueKey<String>('expand_day_button'),
                        onTap: onExpandDay,
                        borderRadius:
                            BorderRadius.circular(CalendariumRadii.full),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                'Expandir',
                                style: CalendariumTypography.caption(c.primary)
                                    .copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.open_in_full_rounded,
                                size: 12,
                                color: c.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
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
                    'Não foi possível carregar os itens deste dia.',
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
          return _buildRemovableCard(context, item);
        },
      ),
    );
  }

  Widget _buildRemovableCard(BuildContext context, TimelineOccurrence item) {
    final c = context.colors;
    final isReminder = item.kind == TimelineItemKind.userReminder &&
        item.sourceReminderId != null;

    final card = OccurrenceCard(
      key: ValueKey<String>(item.occurrenceId),
      occurrence: item,
      defaultAllDayTime: defaultAllDayTime,
      onTap: isReminder ? () => onEditOccurrence(item) : null,
      onLongPress: isReminder ? () => unawaited(onDeleteReminder(item)) : null,
      onToggleComplete: isReminder ? () => onToggleOccurrence(item) : null,
    );

    if (!isReminder) return card;

    return Dismissible(
      key: ValueKey<String>('day_dismiss_${item.occurrenceId}'),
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
        await onDeleteReminder(item);
        return false;
      },
      child: card,
    );
  }
}

class _ExpandedDaySheet extends StatelessWidget {
  const _ExpandedDaySheet({
    required this.date,
    required this.today,
    required this.core,
    required this.defaultAllDayTime,
    required this.onAddForDay,
    required this.onEditOccurrence,
    required this.onToggleOccurrence,
    required this.onDeleteReminder,
  });

  final LocalDate date;
  final LocalDate today;
  final CalendariumCore core;
  final LocalTime defaultAllDayTime;
  final VoidCallback onAddForDay;
  final ValueChanged<TimelineOccurrence> onEditOccurrence;
  final ValueChanged<TimelineOccurrence> onToggleOccurrence;
  final Future<void> Function(TimelineOccurrence occurrence) onDeleteReminder;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return SizedBox(
      height: maxHeight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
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
                    CalendariumFormat.dayHeading(date, today: today),
                    style: CalendariumTypography.headline(c.ink).copyWith(
                      fontFeatures: CalendariumTypography.tabular,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: onAddForDay,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.primary,
                    foregroundColor: c.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(CalendariumRadii.md),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Novo'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<List<TimelineOccurrence>>(
                stream: core.watchDayOccurrences(date),
                builder: (context, snapshot) {
                  final items = snapshot.data ?? const <TimelineOccurrence>[];
                  if (items.isEmpty) {
                    return Center(
                      child: Text(
                        'Dia livre',
                        style: CalendariumTypography.body(c.muted),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final isReminder =
                          item.kind == TimelineItemKind.userReminder &&
                              item.sourceReminderId != null;
                      final card = OccurrenceCard(
                        key: ValueKey<String>('expanded_${item.occurrenceId}'),
                        occurrence: item,
                        defaultAllDayTime: defaultAllDayTime,
                        onTap: isReminder ? () => onEditOccurrence(item) : null,
                        onLongPress: isReminder
                            ? () => unawaited(onDeleteReminder(item))
                            : null,
                        onToggleComplete:
                            isReminder ? () => onToggleOccurrence(item) : null,
                      );
                      if (!isReminder) return card;
                      return Dismissible(
                        key: ValueKey<String>(
                          'expanded_dismiss_${item.occurrenceId}',
                        ),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: c.holidayBg,
                            borderRadius:
                                BorderRadius.circular(CalendariumRadii.lg),
                          ),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            color: c.statusError,
                          ),
                        ),
                        confirmDismiss: (_) async {
                          await onDeleteReminder(item);
                          return false;
                        },
                        child: card,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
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
