import 'package:agenda_odonto/models/appointment.dart';
import 'package:agenda_odonto/models/clinic.dart';
import 'package:agenda_odonto/models/patient.dart';
import 'package:agenda_odonto/models/work_shift.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('clínica sobrevive à ida e volta do JSON', () {
    const clinic = Clinic(
      id: 'c1',
      name: 'Sorriso',
      address: 'Av. Paulista, 1200',
      phone: '(11) 3555-1200',
      colorValue: 0xFF00897B,
      commissionPercent: 40,
      travelBufferMinutes: 45,
      shifts: <WorkShift>[
        WorkShift(weekday: DateTime.monday, startMinutes: 480, endMinutes: 720),
      ],
      notes: 'Repasse dia 10',
    );

    final restored = Clinic.fromJson(clinic.toJson());

    expect(restored.name, clinic.name);
    expect(restored.commissionPercent, 40);
    expect(restored.travelBufferMinutes, 45);
    expect(restored.shifts.single.startMinutes, 480);
    expect(restored.notes, 'Repasse dia 10');
  });

  test('atendimento sobrevive à ida e volta do JSON', () {
    final appointment = Appointment(
      id: 'a1',
      clinicId: 'c1',
      patientId: 'p1',
      start: DateTime(2026, 8, 17, 9, 30),
      durationMinutes: 90,
      procedure: 'Canal',
      price: 890.5,
      status: AppointmentStatus.concluido,
      paid: true,
      paymentMethod: PaymentMethod.pix,
      notes: 'Retorno em 30 dias',
    );

    final restored = Appointment.fromJson(appointment.toJson());

    expect(restored.start, appointment.start);
    expect(restored.durationMinutes, 90);
    expect(restored.price, 890.5);
    expect(restored.status, AppointmentStatus.concluido);
    expect(restored.paymentMethod, PaymentMethod.pix);
    expect(restored.end, DateTime(2026, 8, 17, 11, 0));
  });

  test('paciente sobrevive à ida e volta do JSON', () {
    final patient = Patient(
      id: 'p1',
      name: 'Ana Beatriz Lima',
      phone: '(11) 98888-1010',
      birthDate: DateTime(1990, 5, 12),
      notes: 'Alergia a látex',
    );

    final restored = Patient.fromJson(patient.toJson());

    expect(restored.name, patient.name);
    expect(restored.birthDate, DateTime(1990, 5, 12));
    expect(restored.initials, 'AL');
  });

  test('divisão do valor com a clínica', () {
    const clinic = Clinic(id: 'c1', name: 'Sorriso', commissionPercent: 40);

    expect(clinic.dentistShare(1000), 600);
    expect(clinic.clinicShare(1000), 400);
  });

  test('turno cobre apenas o intervalo combinado', () {
    const shift =
        WorkShift(weekday: DateTime.monday, startMinutes: 480, endMinutes: 720);

    expect(shift.covers(540, 600), isTrue);
    expect(shift.covers(660, 780), isFalse);
    expect(shift.durationMinutes, 240);
  });
}
