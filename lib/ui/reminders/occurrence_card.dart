import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/calendarium_core.dart';
import '../theme/calendarium_theme.dart';
import '../theme/date_formatting.dart';

class OccurrenceCard extends StatelessWidget {
  const OccurrenceCard({
    super.key,
    required this.occurrence,
    required this.defaultAllDayTime,
    this.onTap,
    this.onLongPress,
    this.onToggleComplete,
  });

  final TimelineOccurrence occurrence;
  final LocalTime defaultAllDayTime;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onToggleComplete;

  @override
  Widget build(BuildContext context) {
    if (occurrence.kind == TimelineItemKind.autoBrazilDate) {
      return _BrazilDateCard(occurrence: occurrence, onTap: onTap);
    }
    return _UserReminderCard(
      occurrence: occurrence,
      defaultAllDayTime: defaultAllDayTime,
      onTap: onTap,
      onLongPress: onLongPress,
      onToggleComplete: onToggleComplete,
    );
  }
}

class _BrazilDateCard extends StatelessWidget {
  const _BrazilDateCard({
    required this.occurrence,
    this.onTap,
  });

  final TimelineOccurrence occurrence;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final category = occurrence.autoCategory ?? AutoDateCategory.commemorative;
    final pair = c.colorsForCategory(category);
    final badge = CalendariumFormat.autoCategoryBadge(category);
    final desc =
        occurrence.subtitle ?? CalendariumFormat.autoCategoryFull(category);

    return Material(
      color: pair.background,
      borderRadius: BorderRadius.circular(CalendariumRadii.lg),
      child: InkWell(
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
                    Text(
                      occurrence.title,
                      style: CalendariumTypography.bodyMedium(pair.foreground)
                          .copyWith(fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      style: CalendariumTypography.caption(c.muted),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: c.bg,
                  borderRadius: BorderRadius.circular(CalendariumRadii.full),
                ),
                child: Text(
                  badge,
                  style: CalendariumTypography.caption(pair.foreground)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserReminderCard extends StatelessWidget {
  const _UserReminderCard({
    required this.occurrence,
    required this.defaultAllDayTime,
    this.onTap,
    this.onLongPress,
    this.onToggleComplete,
  });

  final TimelineOccurrence occurrence;
  final LocalTime defaultAllDayTime;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onToggleComplete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tokenColor = c.colorForToken(
      occurrence.color ?? ReminderColorToken.sky,
    );
    final isDone = occurrence.isCompleted;
    final timeLabel = occurrence.time != null
        ? occurrence.time!.toIsoString()
        : 'Dia inteiro (${defaultAllDayTime.toIsoString()})';

    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(CalendariumRadii.lg),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress != null
            ? () {
                HapticFeedback.mediumImpact();
                onLongPress!();
              }
            : null,
        borderRadius: BorderRadius.circular(CalendariumRadii.lg),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 16, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              _SpringCheckButton(
                checked: isDone,
                color: tokenColor,
                checkIconColor:
                    c.brightness == Brightness.dark ? c.onPrimary : c.bg,
                semanticLabel: isDone
                    ? 'Desmarcar ${occurrence.title}'
                    : 'Concluir ${occurrence.title}',
                onTap: () {
                  HapticFeedback.lightImpact();
                  onToggleComplete?.call();
                },
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AnimatedDefaultTextStyle(
                        duration: CalendariumMotion.resolve(
                          context,
                          CalendariumMotion.fast,
                        ),
                        style: CalendariumTypography.bodyMedium(
                          isDone ? c.muted : c.ink,
                        ).copyWith(
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationColor: c.muted,
                        ),
                        child: Text(
                          occurrence.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: <Widget>[
                          Text(
                            timeLabel,
                            style:
                                CalendariumTypography.caption(c.muted).copyWith(
                              fontFeatures: CalendariumTypography.tabular,
                            ),
                          ),
                          if (occurrence.isRecurring) ...<Widget>[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.repeat_rounded,
                              size: 13,
                              color: c.muted,
                            ),
                          ],
                          if (occurrence.subtitle != null &&
                              occurrence.subtitle!.isNotEmpty) ...<Widget>[
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                occurrence.subtitle!,
                                style: CalendariumTypography.caption(c.faint),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpringCheckButton extends StatefulWidget {
  const _SpringCheckButton({
    required this.checked,
    required this.color,
    required this.checkIconColor,
    required this.semanticLabel,
    required this.onTap,
  });

  final bool checked;
  final Color color;
  final Color checkIconColor;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  State<_SpringCheckButton> createState() => _SpringCheckButtonState();
}

class _SpringCheckButtonState extends State<_SpringCheckButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void didUpdateWidget(covariant _SpringCheckButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checked != widget.checked &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 0.84;
      final sim = SpringSimulation(
        CalendariumMotion.checkboxSpring,
        0.84,
        1.0,
        2.4,
      );
      unawaited(_controller.animateWith(sim));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: widget.checked,
      label: widget.semanticLabel,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(CalendariumRadii.full),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: _controller.value.clamp(0.8, 1.15),
                  child: child,
                );
              },
              child: AnimatedContainer(
                duration: CalendariumMotion.resolve(
                  context,
                  CalendariumMotion.fast,
                ),
                curve: CalendariumMotion.easeOut,
                width: 21,
                height: 21,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.checked ? widget.color : Colors.transparent,
                  border: Border.all(
                    color: widget.color,
                    width: 2,
                  ),
                ),
                child: widget.checked
                    ? Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: widget.checkIconColor,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
