import 'package:agenda_odonto/models/appointment.dart';
import 'package:agenda_odonto/models/clinic.dart';
import 'package:agenda_odonto/models/work_shift.dart';
import 'package:agenda_odonto/utils/conflict_checker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Segunda-feira usada como base dos cenarios.
final DateTime segunda = DateTime(2026, 8, 17);

const Clinic sorriso = Clinic(
  id: 'c1',
  name: 'Sorriso',
  travelBufferMinutes: 45,
  shifts: <WorkShift>[
    WorkShift(weekday: DateTime.monday, startMinutes: 480, endMinutes: 720),
  ],
);

const Clinic center = Clinic(
  id: 'c2',
  name: 'OdontoCenter',
  travelBufferMinutes: 60,
  shifts: <WorkShift>[
    WorkShift(weekday: DateTime.monday, startMinutes: 840, endMinutes: 1140),
  ],
);

Appointment appointment({
  required String id,
  required String clinicId,
  required int hour,
  int minute = 0,
  int duration = 60,
  AppointmentStatus status = AppointmentStatus.agendado,
}) =>
    Appointment(
      id: id,
      clinicId: clinicId,
      patientId: 'p1',
      start: DateTime(segunda.year, segunda.month, segunda.day, hour, minute),
      durationMinutes: duration,
      status: status,
    );

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR', null));

  const checker = ConflictChecker();
  final clinicsById = <String, Clinic>{sorriso.id: sorriso, center.id: center};

  List<ScheduleConflict> check(
    Appointment candidate,
    Clinic clinic,
    List<Appointment> outros,
  ) =>
      checker.check(
        candidate: candidate,
        clinic: clinic,
        sameDayAppointments: <Appointment>[...outros, candidate],
        clinicsById: clinicsById,
      );

  group('sobreposição de horário', () {
    test('acusa erro quando dois atendimentos se cruzam', () {
      final existente =
          appointment(id: 'a1', clinicId: sorriso.id, hour: 9);
      final novo =
          appointment(id: 'a2', clinicId: sorriso.id, hour: 9, minute: 30);

      final conflicts = check(novo, sorriso, <Appointment>[existente]);

      expect(conflicts.any((c) => c.isBlocking), isTrue);
      expect(
        conflicts.firstWhere((c) => c.isBlocking).relatedAppointmentId,
        'a1',
      );
    });

    test('atendimentos encostados não conflitam', () {
      final existente =
          appointment(id: 'a1', clinicId: sorriso.id, hour: 9);
      final novo = appointment(id: 'a2', clinicId: sorriso.id, hour: 10);

      final conflicts = check(novo, sorriso, <Appointment>[existente]);

      expect(conflicts.where((c) => c.isBlocking), isEmpty);
    });

    test('atendimento cancelado libera o horário', () {
      final cancelado = appointment(
        id: 'a1',
        clinicId: sorriso.id,
        hour: 9,
        status: AppointmentStatus.cancelado,
      );
      final novo = appointment(id: 'a2', clinicId: sorriso.id, hour: 9);

      final conflicts = check(novo, sorriso, <Appointment>[cancelado]);

      expect(conflicts.where((c) => c.isBlocking), isEmpty);
    });
  });

  group('deslocamento entre clínicas', () {
    test('avisa quando não dá tempo de chegar na próxima clínica', () {
      // Termina 11:00 na Sorriso e comeca 11:30 na OdontoCenter (precisa 60min).
      final manha = appointment(id: 'a1', clinicId: sorriso.id, hour: 10);
      final tarde =
          appointment(id: 'a2', clinicId: center.id, hour: 11, minute: 30);

      final conflicts = check(tarde, center, <Appointment>[manha]);

      expect(
        conflicts.any((c) =>
            !c.isBlocking && c.message.contains('Sorriso')),
        isTrue,
      );
    });

    test('não avisa quando o intervalo cobre o deslocamento', () {
      final manha = appointment(id: 'a1', clinicId: sorriso.id, hour: 10);
      final tarde = appointment(id: 'a2', clinicId: center.id, hour: 15);

      final conflicts = check(tarde, center, <Appointment>[manha]);

      expect(conflicts, isEmpty);
    });
  });

  group('turnos combinados com a clínica', () {
    test('avisa quando o horário está fora do turno', () {
      // Turno da Sorriso na segunda vai ate 12:00.
      final fora = appointment(id: 'a1', clinicId: sorriso.id, hour: 13);

      final conflicts = check(fora, sorriso, const <Appointment>[]);

      expect(conflicts.length, 1);
      expect(conflicts.single.severity, ConflictSeverity.aviso);
      expect(conflicts.single.message, contains('Fora do seu horário'));
    });

    test('avisa quando o dia da semana não tem turno na clínica', () {
      final terca = Appointment(
        id: 'a1',
        clinicId: sorriso.id,
        patientId: 'p1',
        start: DateTime(2026, 8, 18, 9),
      );

      final conflicts = check(terca, sorriso, const <Appointment>[]);

      expect(conflicts.single.message, contains('não tem turno fixo'));
    });

    test('dentro do turno não gera aviso', () {
      final dentro = appointment(id: 'a1', clinicId: sorriso.id, hour: 9);

      expect(check(dentro, sorriso, const <Appointment>[]), isEmpty);
    });
  });
}
