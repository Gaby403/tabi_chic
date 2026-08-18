import 'package:flutter/material.dart';

import '../models/appointment.dart';
import '../models/clinic.dart';
import '../models/patient.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';

/// Linha da agenda: horario a esquerda, dados do atendimento no cartao,
/// com a faixa colorida identificando a clinica.
class AppointmentTile extends StatelessWidget {
  const AppointmentTile({
    super.key,
    required this.appointment,
    required this.clinic,
    required this.patient,
    this.onTap,
    this.showDate = false,
    this.dense = false,
  });

  final Appointment appointment;
  final Clinic? clinic;
  final Patient? patient;
  final VoidCallback? onTap;
  final bool showDate;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clinicColor = Color(clinic?.colorValue ?? 0xFF757575);
    final cancelled = !appointment.status.occupiesSlot;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Opacity(
        opacity: cancelled ? 0.55 : 1,
        child: Container(
          margin: EdgeInsets.only(bottom: dense ? 6 : 10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
            border: Border(left: BorderSide(color: clinicColor, width: 5)),
          ),
          padding: EdgeInsets.fromLTRB(12, dense ? 10 : 12, 12, dense ? 10 : 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 58,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      formatHour(appointment.start),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        decoration:
                            cancelled ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    Text(
                      durationLabel(appointment.durationMinutes),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      patient?.name ?? 'Paciente removido',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (appointment.procedure.isNotEmpty)
                      Text(
                        appointment.procedure,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        _Pill(
                          label: clinic?.name ?? 'Sem clínica',
                          color: clinicColor,
                        ),
                        _Pill(
                          label: appointment.status.label,
                          color: statusColor(
                              theme.colorScheme, appointment.status.name),
                        ),
                        if (showDate)
                          _Pill(
                            label: formatShortDate(appointment.start),
                            color: theme.colorScheme.outline,
                          ),
                        if (appointment.isReceivable)
                          const _Pill(
                            label: 'A receber',
                            color: Color(0xFFEF6C00),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (appointment.price > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    formatMoney(appointment.price),
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Aviso de deslocamento entre dois atendimentos em clinicas diferentes.
class TravelHint extends StatelessWidget {
  const TravelHint({
    super.key,
    required this.gapMinutes,
    required this.neededMinutes,
    required this.destination,
  });

  final int gapMinutes;
  final int neededMinutes;
  final String destination;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tight = gapMinutes < neededMinutes;
    final color = tight ? const Color(0xFFC62828) : theme.colorScheme.outline;
    return Padding(
      padding: const EdgeInsets.fromLTRB(70, 0, 8, 10),
      child: Row(
        children: <Widget>[
          Icon(tight ? Icons.warning_amber_rounded : Icons.directions_car,
              size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              tight
                  ? 'Apenas ${durationLabel(gapMinutes)} para chegar na $destination (precisa de ${durationLabel(neededMinutes)})'
                  : 'Deslocamento até $destination — ${durationLabel(gapMinutes)} de intervalo',
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
