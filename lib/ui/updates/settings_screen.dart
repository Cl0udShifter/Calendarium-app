import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/calendarium_core.dart';
import '../theme/calendarium_theme.dart';
import '../theme/date_formatting.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.core,
    required this.settings,
    required this.updateProgress,
    required this.onFeedback,
  });

  final CalendariumCore core;
  final AppSettings settings;
  final UpdateProgress updateProgress;
  final void Function(String message, {bool isError}) onFeedback;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busyUpdate = false;
  bool _busyBackup = false;
  bool _busyNotifications = false;

  Future<void> _saveSettings(AppSettings updated) async {
    final res = await widget.core.updateSettings(updated);
    res.fold(
      onOk: (_) {},
      onErr: (f) => widget.onFeedback(
        CalendariumFormat.failureMessage(f),
        isError: true,
      ),
    );
  }

  Future<void> _pickDefaultNotifyTime() async {
    final current = widget.settings.defaultAllDayNotifyTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: 'Horario padrao de lembretes dia inteiro',
      cancelText: 'Cancelar',
      confirmText: 'Salvar',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null || !mounted) return;
    await _saveSettings(
      widget.settings.copyWith(
        defaultAllDayNotifyTime: LocalTime(picked.hour, picked.minute),
      ),
    );
  }

  Future<void> _requestNotificationPermission() async {
    if (_busyNotifications) return;
    setState(() => _busyNotifications = true);
    final res = await widget.core.requestNotificationPermission();
    if (!mounted) return;
    setState(() => _busyNotifications = false);
    res.fold(
      onOk: (granted) {
        widget.onFeedback(
          granted
              ? 'Notificacoes autorizadas com sucesso.'
              : 'Permissao de notificacao nao foi concedida.',
          isError: !granted,
        );
      },
      onErr: (f) => widget.onFeedback(
        CalendariumFormat.failureMessage(f),
        isError: true,
      ),
    );
  }

  Future<void> _rescheduleNotifications() async {
    if (_busyNotifications) return;
    setState(() => _busyNotifications = true);
    final res = await widget.core.rescheduleAllNotifications();
    if (!mounted) return;
    setState(() => _busyNotifications = false);
    res.fold(
      onOk: (_) => widget.onFeedback('Notificacoes sincronizadas.'),
      onErr: (f) => widget.onFeedback(
        CalendariumFormat.failureMessage(f),
        isError: true,
      ),
    );
  }

  Future<void> _exportBackup() async {
    if (_busyBackup) return;
    setState(() => _busyBackup = true);
    final res = await widget.core.exportBackupJson();
    if (!mounted) return;
    setState(() => _busyBackup = false);

    await res.fold<Future<void>>(
      onOk: (jsonPayload) async {
        await showDialog<void>(
          context: context,
          builder: (ctx) {
            final c = ctx.colors;
            return AlertDialog(
              title: Text(
                'Backup JSON exportado',
                style: CalendariumTypography.title(c.ink),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Copie e guarde este conteudo em local seguro para restaurar seus lembretes e ajustes.',
                      style: CalendariumTypography.caption(c.muted),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 200),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius:
                            BorderRadius.circular(CalendariumRadii.sm),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          jsonPayload,
                          style: CalendariumTypography.caption(c.ink),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Fechar'),
                ),
                FilledButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: jsonPayload));
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    widget.onFeedback(
                      'Backup JSON copiado para a area de transferencia.',
                    );
                  },
                  child: const Text('Copiar JSON'),
                ),
              ],
            );
          },
        );
      },
      onErr: (f) async {
        widget.onFeedback(CalendariumFormat.failureMessage(f), isError: true);
      },
    );
  }

  Future<void> _importBackup() async {
    if (_busyBackup) return;
    final controller = TextEditingController();
    var replaceExisting = false;
    String? inlineError;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final c = ctx.colors;
            return AlertDialog(
              title: Text(
                'Importar backup JSON',
                style: CalendariumTypography.title(c.ink),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    TextField(
                      key: const ValueKey<String>('backup_import_field'),
                      controller: controller,
                      minLines: 4,
                      maxLines: 6,
                      decoration: InputDecoration(
                        hintText: 'Cole aqui o JSON do backup...',
                        errorText: inlineError,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Substituir lembretes atuais',
                            style: CalendariumTypography.body(c.ink),
                          ),
                        ),
                        Switch(
                          value: replaceExisting,
                          onChanged: (v) =>
                              setDialogState(() => replaceExisting = v),
                        ),
                      ],
                    ),
                    Text(
                      replaceExisting
                          ? 'Todos os lembretes atuais serao apagados antes da restauracao.'
                          : 'Modo mesclar: preserva itens existentes e importa apenas novos.',
                      style: CalendariumTypography.caption(c.muted),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  key: const ValueKey<String>('backup_import_confirm'),
                  onPressed: () async {
                    final payload = controller.text.trim();
                    if (payload.isEmpty) {
                      setDialogState(
                        () => inlineError = 'Cole um JSON de backup valido.',
                      );
                      return;
                    }
                    final res = await widget.core.importBackupJson(
                      payload,
                      replaceExisting: replaceExisting,
                    );
                    res.fold(
                      onOk: (report) {
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        widget.onFeedback(
                          'Backup restaurado: ${report.importedCount} importados, ${report.skippedCount} ignorados.',
                        );
                      },
                      onErr: (failure) {
                        setDialogState(
                          () => inlineError =
                              CalendariumFormat.failureMessage(failure),
                        );
                      },
                    );
                  },
                  child: const Text('Importar'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
  }

  Future<void> _checkForUpdates() async {
    if (_busyUpdate) return;
    setState(() => _busyUpdate = true);
    final res = await widget.core.checkForUpdate(ignoreSkippedTag: true);
    if (!mounted) return;
    setState(() => _busyUpdate = false);
    res.fold(
      onOk: (release) {
        if (release == null) {
          widget.onFeedback('Voce ja esta na versao mais recente.');
        } else {
          widget.onFeedback('Nova versao ${release.tagName} encontrada.');
        }
      },
      onErr: (f) => widget.onFeedback(
        CalendariumFormat.failureMessage(f),
        isError: true,
      ),
    );
  }

  Future<void> _installRelease(ReleaseInfo release) async {
    final res = release.channel == UpdateChannel.androidApk
        ? await widget.core.startAndroidUpdate(release)
        : await widget.core.openIosSideStoreUpdate(release);
    if (!mounted) return;
    res.fold(
      onOk: (_) {
        if (release.channel == UpdateChannel.iosSideStore) {
          widget.onFeedback('Fonte SideStore aberta para atualizacao no iOS.');
        }
      },
      onErr: (f) => widget.onFeedback(
        CalendariumFormat.failureMessage(f),
        isError: true,
      ),
    );
  }

  Future<void> _skipRelease(ReleaseInfo release) async {
    final res = await widget.core.skipReleaseTag(release.tagName);
    if (!mounted) return;
    res.fold(
      onOk: (_) => widget.onFeedback('Versao ${release.tagName} ignorada.'),
      onErr: (f) => widget.onFeedback(
        CalendariumFormat.failureMessage(f),
        isError: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = widget.settings;

    return ListView(
      key: const ValueKey<String>('settings_list'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: <Widget>[
        Text('Ajustes', style: CalendariumTypography.headline(c.ink)),
        const SizedBox(height: 16),

        // Section: Appearance
        const _SectionTitle(title: 'Aparência'),
        const SizedBox(height: 8),
        _ThemeModeSelector(
          current: s.themeMode,
          onSelected: (mode) => _saveSettings(s.copyWith(themeMode: mode)),
        ),
        const SizedBox(height: 20),

        // Section: Calendar & Brazil dates
        const _SectionTitle(title: 'Calendário e Datas do Brasil'),
        const SizedBox(height: 8),
        _SettingsGroup(
          children: <Widget>[
            _SwitchRow(
              title: 'Semana começa na segunda',
              subtitle: s.weekStartsOnMonday
                  ? 'Grade de segunda a domingo'
                  : 'Grade de domingo a sábado (padrão BR)',
              value: s.weekStartsOnMonday,
              onChanged: (v) =>
                  _saveSettings(s.copyWith(weekStartsOnMonday: v)),
            ),
            _SwitchRow(
              title: 'Feriados nacionais',
              subtitle: 'Fixos e móveis oficiais do Brasil',
              value: s.showNationalHolidays,
              onChanged: (v) =>
                  _saveSettings(s.copyWith(showNationalHolidays: v)),
            ),
            _SwitchRow(
              title: 'Pontos facultativos',
              subtitle: 'Carnaval, Quarta de Cinzas e Corpus Christi',
              value: s.showOptionalPoints,
              onChanged: (v) =>
                  _saveSettings(s.copyWith(showOptionalPoints: v)),
            ),
            _SwitchRow(
              title: 'Datas comemorativas',
              subtitle: 'Dia das Mães, Pais, Namorados, Crianças e mais',
              value: s.showCommemorativeDates,
              onChanged: (v) =>
                  _saveSettings(s.copyWith(showCommemorativeDates: v)),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Section: Notifications
        const _SectionTitle(title: 'Notificações'),
        const SizedBox(height: 8),
        _SettingsGroup(
          children: <Widget>[
            _ActionRow(
              key: const ValueKey<String>('settings_default_time_row'),
              title: 'Horário padrão (dia inteiro)',
              subtitle: 'Dispara lembretes sem hora definida neste horário',
              trailing: Text(
                s.defaultAllDayNotifyTime.toIsoString(),
                style: CalendariumTypography.label(c.primary).copyWith(
                  fontFeatures: CalendariumTypography.tabular,
                ),
              ),
              onTap: _pickDefaultNotifyTime,
            ),
            _SwitchRow(
              title: 'Notificar feriados nacionais',
              subtitle:
                  'Aviso opt-in às ${s.defaultAllDayNotifyTime.toIsoString()}',
              value: s.notifyOnBrazilHolidays,
              onChanged: (v) =>
                  _saveSettings(s.copyWith(notifyOnBrazilHolidays: v)),
            ),
            _ActionRow(
              title: 'Permissão de notificações',
              subtitle: 'Solicitar autorização do sistema',
              trailing: Icon(Icons.chevron_right_rounded, color: c.muted),
              onTap: _requestNotificationPermission,
            ),
            _ActionRow(
              title: 'Reagendar alertas agora',
              subtitle: 'Reconcilia fuso horário e próximas 60 notificações',
              trailing: _busyNotifications
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: c.primary,
                      ),
                    )
                  : Icon(Icons.refresh_rounded, size: 18, color: c.muted),
              onTap: _rescheduleNotifications,
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Section: Backup JSON
        const _SectionTitle(title: 'Backup local (JSON)'),
        const SizedBox(height: 8),
        _SettingsGroup(
          children: <Widget>[
            _ActionRow(
              key: const ValueKey<String>('settings_export_backup'),
              title: 'Exportar backup JSON',
              subtitle: 'Gera cópia completa de lembretes e preferências',
              trailing: Icon(Icons.upload_rounded, size: 18, color: c.primary),
              onTap: _exportBackup,
            ),
            _ActionRow(
              key: const ValueKey<String>('settings_import_backup'),
              title: 'Importar backup JSON',
              subtitle: 'Restaura em modo mesclar ou substituir',
              trailing:
                  Icon(Icons.download_rounded, size: 18, color: c.primary),
              onTap: _importBackup,
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Section: Updates
        const _SectionTitle(title: 'Atualizações'),
        const SizedBox(height: 8),
        _SettingsGroup(
          children: <Widget>[
            _SwitchRow(
              title: 'Verificar ao abrir o app',
              subtitle: 'Consultar atualizações automaticamente',
              value: s.autoCheckUpdatesOnLaunch,
              onChanged: (v) =>
                  _saveSettings(s.copyWith(autoCheckUpdatesOnLaunch: v)),
            ),
            _ActionRow(
              key: const ValueKey<String>('settings_check_updates'),
              title: 'Verificar atualizações agora',
              subtitle: _updateStatusSubtitle(widget.updateProgress),
              trailing: _busyUpdate ||
                      widget.updateProgress.status == UpdateStatus.checking
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: c.primary,
                      ),
                    )
                  : Icon(Icons.system_update_rounded,
                      size: 18, color: c.primary),
              onTap: _checkForUpdates,
            ),
          ],
        ),
        if (widget.updateProgress.release != null ||
            widget.updateProgress.status == UpdateStatus.downloading ||
            widget.updateProgress.status == UpdateStatus.failed) ...<Widget>[
          const SizedBox(height: 12),
          _UpdateCard(
            progress: widget.updateProgress,
            onInstall: _installRelease,
            onSkip: _skipRelease,
            onRetryCheck: _checkForUpdates,
          ),
        ],
      ],
    );
  }

  String _updateStatusSubtitle(UpdateProgress progress) {
    return switch (progress.status) {
      UpdateStatus.idle => 'Canal Android APK / iOS SideStore',
      UpdateStatus.checking => 'Consultando GitHub Releases...',
      UpdateStatus.upToDate => 'Aplicativo atualizado',
      UpdateStatus.updateAvailable =>
        'Versao ${progress.release?.tagName ?? ''} disponivel',
      UpdateStatus.downloading => 'Baixando pacote e validando SHA-256...',
      UpdateStatus.readyToInstall => 'Instalador verificado e pronto',
      UpdateStatus.requiresExternalStore =>
        'Atualizacao via SideStore / AltStore',
      UpdateStatus.failed => progress.failure != null
          ? CalendariumFormat.failureMessage(progress.failure!)
          : 'Falha ao verificar atualizacoes',
    };
  }
}

class _UpdateCard extends StatelessWidget {
  const _UpdateCard({
    required this.progress,
    required this.onInstall,
    required this.onSkip,
    required this.onRetryCheck,
  });

  final UpdateProgress progress;
  final ValueChanged<ReleaseInfo> onInstall;
  final ValueChanged<ReleaseInfo> onSkip;
  final VoidCallback onRetryCheck;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final release = progress.release;

    if (progress.status == UpdateStatus.failed && progress.failure != null) {
      return Container(
        key: const ValueKey<String>('update_error_card'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.holidayBg,
          borderRadius: BorderRadius.circular(CalendariumRadii.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Falha na atualizacao',
              style: CalendariumTypography.title(c.holiday),
            ),
            const SizedBox(height: 4),
            Text(
              CalendariumFormat.failureMessage(progress.failure!),
              style: CalendariumTypography.body(c.ink),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetryCheck,
              style: TextButton.styleFrom(
                foregroundColor: c.primary,
                padding: EdgeInsets.zero,
              ),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }

    if (release == null) return const SizedBox.shrink();

    final isDownloading = progress.status == UpdateStatus.downloading;
    final double? ratio =
        (progress.totalBytes != null && progress.totalBytes! > 0)
            ? (progress.bytesReceived / progress.totalBytes!).clamp(0.0, 1.0)
            : null;
    final isAndroid = release.channel == UpdateChannel.androidApk;

    return Container(
      key: const ValueKey<String>('update_release_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(CalendariumRadii.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Versao ${release.tagName}',
                  style: CalendariumTypography.title(c.ink).copyWith(
                    fontFeatures: CalendariumTypography.tabular,
                  ),
                ),
              ),
              if (release.assetSizeBytes != null)
                Text(
                  CalendariumFormat.bytesLabel(release.assetSizeBytes!),
                  style: CalendariumTypography.caption(c.muted).copyWith(
                    fontFeatures: CalendariumTypography.tabular,
                  ),
                ),
            ],
          ),
          if (release.releaseNotes.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              release.releaseNotes.trim(),
              style: CalendariumTypography.body(c.muted),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (isDownloading) ...<Widget>[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(CalendariumRadii.full),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 4,
                backgroundColor: c.surfaceElevated,
                color: c.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              ratio != null
                  ? '${(ratio * 100).round()}% · ${CalendariumFormat.bytesLabel(progress.bytesReceived)} / ${CalendariumFormat.bytesLabel(progress.totalBytes!)} (SHA-256)'
                  : 'Baixando ${CalendariumFormat.bytesLabel(progress.bytesReceived)}...',
              style: CalendariumTypography.caption(c.muted).copyWith(
                fontFeatures: CalendariumTypography.tabular,
              ),
            ),
          ] else ...<Widget>[
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: FilledButton(
                      key: const ValueKey<String>('update_install_button'),
                      onPressed: () => onInstall(release),
                      style: FilledButton.styleFrom(
                        backgroundColor: c.primary,
                        foregroundColor: c.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(CalendariumRadii.md),
                        ),
                      ),
                      child: Text(
                        isAndroid ? 'Baixar e instalar' : 'Abrir no SideStore',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 44,
                  child: TextButton(
                    key: const ValueKey<String>('update_skip_button'),
                    onPressed: () => onSkip(release),
                    style: TextButton.styleFrom(foregroundColor: c.muted),
                    child: const Text('Ignorar'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector({
    required this.current,
    required this.onSelected,
  });

  final AppThemeMode current;
  final ValueChanged<AppThemeMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final modes = AppThemeMode.values;
    final activeIndex = modes.indexOf(current);
    final pillColor =
        c.brightness == Brightness.dark ? c.surfaceElevated : c.bg;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(CalendariumRadii.md),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / modes.length;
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
                  for (final mode in modes)
                    Expanded(
                      child: GestureDetector(
                        key: ValueKey<String>('theme_mode_${mode.wireValue}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelected(mode);
                        },
                        child: Center(
                          child: Text(
                            CalendariumFormat.themeModeLabel(mode),
                            style: CalendariumTypography.label(
                              mode == current ? c.primary : c.muted,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(title, style: CalendariumTypography.label(c.muted)),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(CalendariumRadii.lg),
      ),
      child: Column(
        children: <Widget>[
          for (var i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0)
              Divider(height: 1, indent: 16, endIndent: 16, color: c.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: CalendariumTypography.bodyMedium(c.ink)),
                const SizedBox(height: 2),
                Text(subtitle, style: CalendariumTypography.caption(c.muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(CalendariumRadii.lg),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: CalendariumTypography.bodyMedium(c.ink)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: CalendariumTypography.caption(c.muted)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            trailing,
          ],
        ),
      ),
    );
  }
}
