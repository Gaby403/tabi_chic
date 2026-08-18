import '../models/appointment.dart';
import '../models/clinic.dart';
import 'time_utils.dart';

enum ConflictSeverity { erro, aviso }

/// Problema encontrado ao encaixar um atendimento na agenda.
class ScheduleConflict {
  const ScheduleConflict({
    required this.severity,
    required this.message,
    this.relatedAppointmentId,
  });

  final ConflictSeverity severity;
  final String message;
  final String? relatedAppointmentId;

  bool get isBlocking => severity == ConflictSeverity.erro;
}

/// Regras de agenda de um dentista que roda varias clinicas no mesmo dia:
///
/// 1. dois atendimentos nao podem se sobrepor (erro);
/// 2. mudar de clinica exige o tempo de deslocamento da clinica de destino (aviso);
/// 3. atender fora dos turnos combinados com a clinica gera aviso.
class ConflictChecker {
  const ConflictChecker();

  List<ScheduleConflict> check({
    required Appointment candidate,
    required Clinic clinic,
    required List<Appointment> sameDayAppointments,
    required Map<String, Clinic> clinicsById,
  }) {
    final conflicts = <ScheduleConflict>[];
    if (!candidate.status.occupiesSlot) return conflicts;

    final others = sameDayAppointments
        .where((a) => a.id != candidate.id && a.status.occupiesSlot)
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));

    for (final other in others) {
      if (!candidate.overlaps(other)) continue;
      final otherClinic = clinicsById[other.clinicId];
      final where = otherClinic == null ? '' : ' na ${otherClinic.name}';
      conflicts.add(ScheduleConflict(
        severity: ConflictSeverity.erro,
        message:
            'Choca com o atendimento de ${formatHour(other.start)} às ${formatHour(other.end)}$where.',
        relatedAppointmentId: other.id,
      ));
    }

    conflicts.addAll(_travelConflicts(candidate, clinic, others, clinicsById));
    conflicts.addAll(_shiftConflicts(candidate, clinic));
    return conflicts;
  }

  List<ScheduleConflict> _travelConflicts(
    Appointment candidate,
    Clinic clinic,
    List<Appointment> others,
    Map<String, Clinic> clinicsById,
  ) {
    final conflicts = <ScheduleConflict>[];

    final before = others
        .where((a) => !a.end.isAfter(candidate.start) && a.clinicId != candidate.clinicId)
        .fold<Appointment?>(null, (prev, a) => prev == null || a.end.isAfter(prev.end) ? a : prev);
    if (before != null) {
      final gap = candidate.start.difference(before.end).inMinutes;
      if (gap < clinic.travelBufferMinutes) {
        final origin = clinicsById[before.clinicId]?.name ?? 'outra clínica';
        conflicts.add(ScheduleConflict(
          severity: ConflictSeverity.aviso,
          message:
              'Só ${durationLabel(gap)} depois do atendimento na $origin — o deslocamento até ${clinic.name} leva ${durationLabel(clinic.travelBufferMinutes)}.',
          relatedAppointmentId: before.id,
        ));
      }
    }

    final after = others
        .where((a) => !a.start.isBefore(candidate.end) && a.clinicId != candidate.clinicId)
        .fold<Appointment?>(null,
            (prev, a) => prev == null || a.start.isBefore(prev.start) ? a : prev);
    if (after != null) {
      final destination = clinicsById[after.clinicId];
      final needed = destination?.travelBufferMinutes ?? 0;
      final gap = after.start.difference(candidate.end).inMinutes;
      if (gap < needed) {
        conflicts.add(ScheduleConflict(
          severity: ConflictSeverity.aviso,
          message:
              'Sobram ${durationLabel(gap)} para chegar na ${destination?.name ?? 'próxima clínica'} (precisa de ${durationLabel(needed)}).',
          relatedAppointmentId: after.id,
        ));
      }
    }

    return conflicts;
  }

  List<ScheduleConflict> _shiftConflicts(Appointment candidate, Clinic clinic) {
    final shifts = clinic.shiftsOnWeekday(candidate.start.weekday);
    if (clinic.shifts.isEmpty) return const <ScheduleConflict>[];

    if (shifts.isEmpty) {
      return <ScheduleConflict>[
        ScheduleConflict(
          severity: ConflictSeverity.aviso,
          message:
              'Você não tem turno fixo na ${clinic.name} em ${weekdayName(candidate.start.weekday).toLowerCase()}.',
        ),
      ];
    }

    final fits = shifts.any(
      (s) => s.covers(candidate.startMinutesOfDay, candidate.endMinutesOfDay),
    );
    if (fits) return const <ScheduleConflict>[];

    final janelas = shifts.map((s) => s.label.split('  ').last).join(', ');
    return <ScheduleConflict>[
      ScheduleConflict(
        severity: ConflictSeverity.aviso,
        message: 'Fora do seu horário na ${clinic.name} ($janelas).',
      ),
    ];
  }
}
