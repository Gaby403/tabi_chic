import 'package:flutter/material.dart';

import '../utils/conflict_checker.dart';

/// Lista compacta de conflitos (choque de horario, deslocamento, turno).
class ConflictBanner extends StatelessWidget {
  const ConflictBanner({super.key, required this.conflicts, this.title});

  final List<ScheduleConflict> conflicts;
  final String? title;

  @override
  Widget build(BuildContext context) {
    if (conflicts.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final hasBlocking = conflicts.any((c) => c.isBlocking);
    final color =
        hasBlocking ? const Color(0xFFC62828) : const Color(0xFFEF6C00);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                hasBlocking
                    ? Icons.error_outline
                    : Icons.warning_amber_rounded,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                title ?? (hasBlocking ? 'Conflito na agenda' : 'Atenção'),
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...conflicts.map(
            (conflict) => Padding(
              padding: const EdgeInsets.only(top: 4, left: 28),
              child: Text(
                '• ${conflict.message}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
