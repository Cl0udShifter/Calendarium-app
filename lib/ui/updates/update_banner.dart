import 'package:material_ui/material_ui.dart';

import '../../core/calendarium_core.dart';
import '../theme/calendarium_theme.dart';

class UpdateBanner extends StatelessWidget {
  const UpdateBanner({
    super.key,
    required this.progress,
    required this.onInspect,
    required this.onDismiss,
  });

  final UpdateProgress progress;
  final VoidCallback onInspect;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final release = progress.release;
    if (release == null) return const SizedBox.shrink();
    final visible = progress.status == UpdateStatus.updateAvailable ||
        progress.status == UpdateStatus.readyToInstall;
    if (!visible) return const SizedBox.shrink();

    final c = context.colors;
    final label = progress.status == UpdateStatus.readyToInstall
        ? 'Instalador ${release.tagName} pronto'
        : 'Nova versao ${release.tagName} disponivel';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        key: const ValueKey<String>('update_banner'),
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(CalendariumRadii.md),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: CalendariumTypography.label(c.ink).copyWith(
                  fontFeatures: CalendariumTypography.tabular,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: onInspect,
              style: TextButton.styleFrom(
                foregroundColor: c.primary,
                minimumSize: const Size(44, 34),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text('Ver', style: CalendariumTypography.label(c.primary)),
            ),
            IconButton(
              tooltip: 'Dispensar aviso',
              onPressed: onDismiss,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.close_rounded, size: 18, color: c.muted),
            ),
          ],
        ),
      ),
    );
  }
}
