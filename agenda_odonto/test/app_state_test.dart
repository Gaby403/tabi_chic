import 'package:agenda_odonto/data/local_store.dart';
import 'package:agenda_odonto/data/sample_data.dart';
import 'package:agenda_odonto/models/appointment.dart';
import 'package:agenda_odonto/models/clinic.dart';
import 'package:agenda_odonto/models/patient.dart';
import 'package:agenda_odonto/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Store em memoria para nao depender do SharedPreferences nos testes.
class FakeStore implements LocalStore {
  StoreSnapshot snapshot = const StoreSnapshot();

  @override
  Future<StoreSnapshot> load() async => snapshot;

  @override
  Future<void> save(StoreSnapshot value) async => snapshot = value;

  @override
  Future<void> clear() async => snapshot = const StoreSnapshot();
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR', null));

  late FakeStore store;
  late AppState state;

  setUp(() async {
    store = FakeStore();
    state = AppState(store: store);
    await state.load();
  });

  test('começa vazio e sai do carregamento', () {
    expect(state.isLoading, isFalse);
    expect(state.hasData, isFalse);
  });

  test('salva clínica, paciente e atendimento e persiste no store', () async {
    const clinic = Clinic(id: 'c1', name: 'Sorriso');
    const patient = Patient(id: 'p1', name: 'Ana');
    final appointment = Appointment(
      id: 'a1',
      clinicId: 'c1',
      patientId: 'p1',
      start: DateTime(2026, 8, 17, 9),
      price: 500,
    );

    await state.saveClinic(clinic);
    await state.savePatient(patient);
    await state.saveAppointment(appointment);

    expect(state.clinics.single.name, 'Sorriso');
    expect(state.patients.single.name, 'Ana');
    expect(store.snapshot.appointments.single.id, 'a1');
  });

  test('agenda do dia vem ordenada por horário', () async {
    await state.saveClinic(const Clinic(id: 'c1', name: 'Sorriso'));
    final dia = DateTime(2026, 8, 17);
    await state.saveAppointment(Appointment(
      id: 'a2',
      clinicId: 'c1',
      patientId: 'p1',
      start: DateTime(2026, 8, 17, 15),
    ));
    await state.saveAppointment(Appointment(
      id: 'a1',
      clinicId: 'c1',
      patientId: 'p1',
      start: DateTime(2026, 8, 17, 8),
    ));

    final agenda = state.appointmentsOnDay(dia);

    expect(agenda.map((a) => a.id), <String>['a1', 'a2']);
  });

  test('filtra a agenda por clínica', () async {
    await state.saveClinic(const Clinic(id: 'c1', name: 'Sorriso'));
    await state.saveClinic(const Clinic(id: 'c2', name: 'Vida Oral'));
    await state.saveAppointment(Appointment(
      id: 'a1',
      clinicId: 'c1',
      patientId: 'p1',
      start: DateTime(2026, 8, 17, 8),
    ));
    await state.saveAppointment(Appointment(
      id: 'a2',
      clinicId: 'c2',
      patientId: 'p1',
      start: DateTime(2026, 8, 17, 14),
    ));

    final agenda =
        state.appointmentsOnDay(DateTime(2026, 8, 17), clinicId: 'c2');

    expect(agenda.single.id, 'a2');
    expect(state.clinicsOnDay(DateTime(2026, 8, 17)).length, 2);
  });

  test('clínica com histórico não pode ser excluída', () async {
    await state.saveClinic(const Clinic(id: 'c1', name: 'Sorriso'));
    expect(state.canDeleteClinic('c1'), isTrue);

    await state.saveAppointment(Appointment(
      id: 'a1',
      clinicId: 'c1',
      patientId: 'p1',
      start: DateTime(2026, 8, 17, 9),
    ));

    expect(state.canDeleteClinic('c1'), isFalse);

    await state.setClinicArchived('c1', true);
    expect(state.clinics, isEmpty);
    expect(state.allClinics.single.archived, isTrue);
  });

  test('atualiza situação e pagamento do atendimento', () async {
    await state.saveClinic(const Clinic(id: 'c1', name: 'Sorriso'));
    await state.saveAppointment(Appointment(
      id: 'a1',
      clinicId: 'c1',
      patientId: 'p1',
      start: DateTime(2026, 8, 17, 9),
      price: 200,
    ));

    await state.updateAppointmentStatus('a1', AppointmentStatus.concluido);
    expect(state.appointmentById('a1')!.isReceivable, isTrue);

    await state.toggleAppointmentPaid('a1');
    expect(state.appointmentById('a1')!.paid, isTrue);
    expect(state.appointmentById('a1')!.isReceivable, isFalse);
  });

  test('próximo atendimento ignora concluídos e cancelados', () async {
    await state.saveClinic(const Clinic(id: 'c1', name: 'Sorriso'));
    final base = DateTime(2026, 8, 17, 8);
    await state.saveAppointment(Appointment(
      id: 'a1',
      clinicId: 'c1',
      patientId: 'p1',
      start: base.add(const Duration(hours: 1)),
      status: AppointmentStatus.concluido,
    ));
    await state.saveAppointment(Appointment(
      id: 'a2',
      clinicId: 'c1',
      patientId: 'p1',
      start: base.add(const Duration(hours: 2)),
      status: AppointmentStatus.cancelado,
    ));
    await state.saveAppointment(Appointment(
      id: 'a3',
      clinicId: 'c1',
      patientId: 'p1',
      start: base.add(const Duration(hours: 3)),
    ));

    expect(state.nextAppointment(base)!.id, 'a3');
  });

  test('dados de exemplo carregam agenda em três clínicas', () async {
    await state.loadSampleData();

    expect(state.clinics.length, 3);
    expect(state.patients, isNotEmpty);
    expect(state.appointments, isNotEmpty);
    expect(store.snapshot.appointments, isNotEmpty);

    await state.clearAll();
    expect(state.hasData, isFalse);
    expect(store.snapshot.isEmpty, isTrue);
  });

  test('resumo do mês usa os dados de exemplo', () async {
    final sample = buildSampleData(reference: DateTime(2026, 8, 17));
    store.snapshot = sample;
    await state.load();

    final summary = state.summaryForMonth(DateTime(2026, 8, 17));

    expect(summary.doneCount, greaterThan(0));
    expect(summary.net, greaterThan(0));
    expect(summary.net, lessThan(summary.gross));
  });
}
