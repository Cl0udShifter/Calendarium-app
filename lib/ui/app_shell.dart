import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import '../core/calendarium_core.dart';
import 'calendar/calendar_screen.dart';
import 'reminders/reminder_editor_sheet.dart';
import 'reminders/reminders_screen.dart';
import 'theme/calendarium_theme.dart';
import 'theme/date_formatting.dart';
import 'updates/settings_screen.dart';
import 'updates/update_banner.dart';

class CalendariumApp extends StatefulWidget {
  const CalendariumApp({
    super.key,
    required this.core,
    this.initialFailure,
    this.todayOverride,
    this.themeMode,
    this.autoCheckUpdates = true,
  });

  final CalendariumCore core;
  final CoreFailure? initialFailure;
  final LocalDate? todayOverride;
  final ThemeMode? themeMode;
  final bool autoCheckUpdates;

  @override
  State<CalendariumApp> createState() => _CalendariumAppState();
}

class _CalendariumAppState extends State<CalendariumApp>
    with WidgetsBindingObserver {
  CoreFailure? _startupFailure;
  bool _retryingInit = false;
  AppThemeMode _persistedThemeMode = AppThemeMode.system;
  StreamSubscription<AppSettings>? _themeSub;

  @override
  void initState() {
    super.initState();
    _startupFailure = widget.initialFailure;
    WidgetsBinding.instance.addObserver(this);
    if (_startupFailure == null) {
      _subscribeTheme();
    }
  }

  void _subscribeTheme() {
    unawaited(_themeSub?.cancel());
    _themeSub = widget.core.watchSettings().listen((settings) {
      if (!mounted) return;
      if (settings.themeMode != _persistedThemeMode) {
        setState(() => _persistedThemeMode = settings.themeMode);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_themeSub?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _startupFailure == null) {
      unawaited(widget.core.onAppResumed());
    }
  }

  Future<void> _retryInitialize() async {
    if (_retryingInit) return;
    setState(() => _retryingInit = true);
    final res = await widget.core.initialize();
    if (!mounted) return;
    setState(() {
      _retryingInit = false;
      _startupFailure = res.failureOrNull;
    });
    if (_startupFailure == null) {
      _subscribeTheme();
    }
  }

  ThemeMode _resolveThemeMode() {
    if (widget.themeMode != null) return widget.themeMode!;
    return switch (_persistedThemeMode) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
    };
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calendarium',
      debugShowCheckedModeBanner: false,
      theme: CalendariumTheme.light(),
      darkTheme: CalendariumTheme.dark(),
      themeMode: _resolveThemeMode(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const <Locale>[Locale('pt', 'BR')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final clampedScaler = media.textScaler.clamp(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.35,
        );
        return MediaQuery(
          data: media.copyWith(textScaler: clampedScaler),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: _startupFailure != null
          ? _StartupErrorView(
              failure: _startupFailure!,
              retrying: _retryingInit,
              onRetry: _retryInitialize,
            )
          : CalendariumHomeShell(
              core: widget.core,
              today: widget.todayOverride ??
                  LocalDate.fromDateTime(DateTime.now()),
              autoCheckUpdates: widget.autoCheckUpdates,
            ),
    );
  }
}

class _StartupErrorView extends StatelessWidget {
  const _StartupErrorView({
    required this.failure,
    required this.retrying,
    required this.onRetry,
  });

  final CoreFailure failure;
  final bool retrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(CalendariumRadii.lg),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'Falha ao iniciar o Calendarium',
                      style: CalendariumTypography.title(c.ink),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      CalendariumFormat.failureMessage(failure),
                      style: CalendariumTypography.body(c.muted),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: retrying ? null : onRetry,
                        style: FilledButton.styleFrom(
                          backgroundColor: c.primary,
                          foregroundColor: c.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(CalendariumRadii.md),
                          ),
                        ),
                        child: retrying
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: c.onPrimary,
                                ),
                              )
                            : const Text('Tentar novamente'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CalendariumHomeShell extends StatefulWidget {
  const CalendariumHomeShell({
    super.key,
    required this.core,
    required this.today,
    this.autoCheckUpdates = true,
  });

  final CalendariumCore core;
  final LocalDate today;
  final bool autoCheckUpdates;

  @override
  State<CalendariumHomeShell> createState() => _CalendariumHomeShellState();
}

class _CalendariumHomeShellState extends State<CalendariumHomeShell>
    with SingleTickerProviderStateMixin {
  int _tabIndex = 0;
  int _tabDirection = 1;
  late LocalDate _selectedDate;
  bool _fabVisible = true;
  bool _bannerDismissed = false;
  bool _didCheckUpdates = false;

  AppSettings _settings = const AppSettings();
  UpdateProgress _updateProgress = UpdateProgress.idle;

  StreamSubscription<AppSettings>? _settingsSub;
  StreamSubscription<UpdateProgress>? _updateSub;
  late final AnimationController _tabTransitionController;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.today;
    _tabTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
      value: 1.0,
    );
    _settingsSub = widget.core.watchSettings().listen((settings) {
      if (!mounted) return;
      setState(() => _settings = settings);
      if (widget.autoCheckUpdates &&
          !_didCheckUpdates &&
          settings.autoCheckUpdatesOnLaunch) {
        _didCheckUpdates = true;
        unawaited(widget.core.checkForUpdate());
      }
    });
    _updateSub = widget.core.watchUpdateProgress().listen((progress) {
      if (!mounted) return;
      setState(() => _updateProgress = progress);
    });
  }

  @override
  void dispose() {
    _tabTransitionController.dispose();
    unawaited(_settingsSub?.cancel());
    unawaited(_updateSub?.cancel());
    super.dispose();
  }

  void _selectTab(int nextIndex) {
    if (nextIndex == _tabIndex) return;
    HapticFeedback.selectionClick();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _tabDirection = nextIndex > _tabIndex ? 1 : -1;
      _tabIndex = nextIndex;
      _fabVisible = true;
    });
    if (disableAnimations) {
      _tabTransitionController.value = 1.0;
    } else {
      _tabTransitionController
        ..value = 0.0
        ..forward();
    }
  }

  void _showFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? context.colors.statusError : null,
      ),
    );
  }

  Future<void> _openCreateReminder(LocalDate initialDate) async {
    final outcome = await showReminderEditorSheet(
      context: context,
      core: widget.core,
      initialDate: initialDate,
      defaultAllDayTime: _settings.defaultAllDayNotifyTime,
    );
    if (!mounted || outcome == null) return;
    if (outcome == ReminderEditorOutcome.saved) {
      _showFeedback('Lembrete salvo.');
    }
  }

  Future<void> _openEditOccurrence(TimelineOccurrence occurrence) async {
    final reminderId = occurrence.sourceReminderId;
    if (reminderId == null) return;
    final res = await widget.core.getReminderById(reminderId);
    if (!mounted) return;
    await res.fold<Future<void>>(
      onOk: (reminder) async {
        final outcome = await showReminderEditorSheet(
          context: context,
          core: widget.core,
          initialDate: reminder.date,
          defaultAllDayTime: _settings.defaultAllDayNotifyTime,
          existing: reminder,
        );
        if (!mounted || outcome == null) return;
        if (outcome == ReminderEditorOutcome.deleted) {
          _showFeedback('Lembrete excluído.');
        } else if (outcome == ReminderEditorOutcome.notFound) {
          _showFeedback('Este lembrete não existe mais.');
        }
      },
      onErr: (failure) async {
        _showFeedback(
          CalendariumFormat.failureMessage(failure),
          isError: failure is! NotFoundFailure,
        );
      },
    );
  }

  Future<void> _toggleOccurrence(TimelineOccurrence occurrence) async {
    final reminderId = occurrence.sourceReminderId;
    if (reminderId == null) return;
    final res = await widget.core.toggleOccurrenceCompletion(
      reminderId: reminderId,
      occurrenceDate: occurrence.date,
    );
    if (!mounted) return;
    res.fold(
      onOk: (_) {},
      onErr: (failure) => _showFeedback(
        CalendariumFormat.failureMessage(failure),
        isError: true,
      ),
    );
  }

  Future<void> _confirmAndDeleteReminder(TimelineOccurrence occurrence) async {
    final reminderId = occurrence.sourceReminderId;
    if (reminderId == null) return;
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
            'Remover "${occurrence.title}" permanentemente?',
            style: CalendariumTypography.body(c.muted),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              key: const ValueKey<String>('confirm_delete_reminder_button'),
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
    final res = await widget.core.deleteReminder(reminderId);
    if (!mounted) return;
    res.fold(
      onOk: (_) => _showFeedback('Lembrete excluído.'),
      onErr: (f) => _showFeedback(
        CalendariumFormat.failureMessage(f),
        isError: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasUpdateBadge =
        _updateProgress.status == UpdateStatus.updateAvailable ||
            _updateProgress.status == UpdateStatus.readyToInstall;
    final showFab = _tabIndex != 2;

    final curvedTabAnim = CurvedAnimation(
      parent: _tabTransitionController,
      curve: CalendariumMotion.easeOut,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            if (!_bannerDismissed && _tabIndex != 2)
              UpdateBanner(
                progress: _updateProgress,
                onInspect: () => _selectTab(2),
                onDismiss: () => setState(() => _bannerDismissed = true),
              ),
            Expanded(
              child: AnimatedBuilder(
                animation: curvedTabAnim,
                builder: (context, child) {
                  final t = curvedTabAnim.value;
                  final dx = (1.0 - t) * 14.0 * _tabDirection;
                  return Opacity(
                    opacity: (0.45 + 0.55 * t).clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(dx, 0),
                      child: child,
                    ),
                  );
                },
                child: IndexedStack(
                  index: _tabIndex,
                  children: <Widget>[
                    CalendarScreen(
                      core: widget.core,
                      settings: _settings,
                      today: widget.today,
                      selectedDate: _selectedDate,
                      onSelectDate: (date) =>
                          setState(() => _selectedDate = date),
                      onCreateReminderForDate: _openCreateReminder,
                      onEditOccurrence: _openEditOccurrence,
                      onToggleOccurrence: _toggleOccurrence,
                      onDeleteReminder: _confirmAndDeleteReminder,
                      onScrollDirectionChanged: (visible) {
                        if (_fabVisible != visible) {
                          setState(() => _fabVisible = visible);
                        }
                      },
                    ),
                    RemindersScreen(
                      core: widget.core,
                      settings: _settings,
                      today: widget.today,
                      onCreateReminder: () =>
                          _openCreateReminder(_selectedDate),
                      onEditOccurrence: _openEditOccurrence,
                      onToggleOccurrence: _toggleOccurrence,
                      onDeleteReminder: _confirmAndDeleteReminder,
                      onScrollDirectionChanged: (visible) {
                        if (_fabVisible != visible) {
                          setState(() => _fabVisible = visible);
                        }
                      },
                    ),
                    SettingsScreen(
                      core: widget.core,
                      settings: _settings,
                      updateProgress: _updateProgress,
                      onFeedback: _showFeedback,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: showFab
          ? AnimatedScale(
              scale: _fabVisible ? 1.0 : 0.85,
              duration: CalendariumMotion.resolve(
                context,
                CalendariumMotion.fast,
              ),
              curve: CalendariumMotion.easeOut,
              child: AnimatedOpacity(
                opacity: _fabVisible ? 1.0 : 0.0,
                duration: CalendariumMotion.resolve(
                  context,
                  CalendariumMotion.fast,
                ),
                child: IgnorePointer(
                  ignoring: !_fabVisible,
                  child: _QuickAddFab(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      unawaited(_openCreateReminder(_selectedDate));
                    },
                  ),
                ),
              ),
            )
          : null,
      bottomNavigationBar: _BottomNavBar(
        currentIndex: _tabIndex,
        showUpdateDot: hasUpdateBadge,
        borderColor: c.border,
        onSelect: _selectTab,
      ),
    );
  }
}

class _QuickAddFab extends StatelessWidget {
  const _QuickAddFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'Novo lembrete',
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.primary,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: c.fabShadow,
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            key: const ValueKey<String>('quick_add_fab'),
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Icon(Icons.add_rounded, size: 26, color: c.onPrimary),
          ),
        ),
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({
    required this.currentIndex,
    required this.showUpdateDot,
    required this.borderColor,
    required this.onSelect,
  });

  final int currentIndex;
  final bool showUpdateDot;
  final Color borderColor;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: <Widget>[
              _NavDestination(
                key: const ValueKey<String>('nav_calendar'),
                label: 'Calendário',
                icon: currentIndex == 0
                    ? Icons.calendar_month_rounded
                    : Icons.calendar_month_outlined,
                selected: currentIndex == 0,
                onTap: () => onSelect(0),
              ),
              _NavDestination(
                key: const ValueKey<String>('nav_reminders'),
                label: 'Lembretes',
                icon: currentIndex == 1
                    ? Icons.checklist_rounded
                    : Icons.checklist_outlined,
                selected: currentIndex == 1,
                onTap: () => onSelect(1),
              ),
              _NavDestination(
                key: const ValueKey<String>('nav_settings'),
                label: 'Ajustes',
                icon: currentIndex == 2
                    ? Icons.settings_rounded
                    : Icons.settings_outlined,
                selected: currentIndex == 2,
                showBadge: showUpdateDot,
                onTap: () => onSelect(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavDestination extends StatelessWidget {
  const _NavDestination({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.showBadge = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.primary : c.muted;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Icon(icon, size: 22, color: fg),
                if (showBadge)
                  Positioned(
                    right: -3,
                    top: -2,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: CalendariumTypography.caption(fg).copyWith(
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
