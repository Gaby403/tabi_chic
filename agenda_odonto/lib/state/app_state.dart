import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../data/sample_data.dart';
import '../models/appointment.dart';
import '../models/clinic.dart';
import '../models/patient.dart';
import '../utils/conflict_checker.dart';
import '../utils/finance.dart';
import '../utils/ids.dart';
import '../utils/time_utils.dart';

/// Estado unico do app: clinicas, pacientes e agenda, com persistencia local.
class AppState extends ChangeNotifier {
  AppState({LocalStore? store, ConflictChecker? checker})
      : _store = store ?? LocalStore(),
        _checker = checker ?? const ConflictChecker();

  final LocalStore _store;
  final ConflictChecker _checker;

  List<Clinic> _clinics = <Clinic>[];
  List<Patient> _patients = <Patient>[];
  List<Appointment> _appointments = <Appointment>[];
  bool _loading = true;

  bool get isLoading => _loading;

  List<Clinic> get clinics =>
      List<Clinic>.unmodifiable(_clinics.where((c) => !c.archived));

  List<Clinic> get allClinics => List<Clinic>.unmodifiable(_clinics);

  List<Patient> get patients =>
      List<Patient>.unmodifiable(_patients.where((p) => !p.archived));

  List<Appointment> get appointments =>
      List<Appointment>.unmodifiable(_appointments);

  Map<String, Clinic> get clinicsById =>
      <String, Clinic>{for (final c in _clinics) c.id: c};

  Map<String, Patient> get patientsById =>
      <String, Patient>{for (final p in _patients) p.id: p};

  bool get hasData =>
      _clinics.isNotEmpty || _patients.isNotEmpty || _appointments.isNotEmpty;

  Clinic? clinicById(String? id) {
    if (id == null) return null;
    for (final clinic in _clinics) {
      if (clinic.id == id) return clinic;
    }
    return null;
  }

  Appointment? appointmentById(String? id) {
    if (id == null) return null;
    for (final appointment in _appointments) {
      if (appointment.id == id) return appointment;
    }
    return null;
  }

  Patient? patientById(String? id) {
    if (id == null) return null;
    for (final patient in _patients) {
      if (patient.id == id) return patient;
    }
    return null;
  }

  Future<void> load() async {
    final snapshot = await _store.load();
    _clinics = List<Clinic>.from(snapshot.clinics);
    _patients = List<Patient>.from(snapshot.patients);
    _appointments = List<Appointment>.from(snapshot.appointments);
    _sortAppointments();
    _loading = false;
    notifyListeners();
  }

  // ------------------------------------------------------------------ agenda

  /// Atendimentos de um dia, ja ordenados por horario.
  List<Appointment> appointmentsOnDay(DateTime day, {String? clinicId}) {
    final result = _appointments
        .where((a) => isSameDay(a.start, day))
        .where((a) => clinicId == null || a.clinicId == clinicId)
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return result;
  }

  /// Atendimentos entre [from] (inclusive) e [to] (exclusivo).
  List<Appointment> appointmentsInRange(DateTime from, DateTime to,
      {String? clinicId}) {
    final result = _appointments
        .where((a) => !a.start.isBefore(from) && a.start.isBefore(to))
        .where((a) => clinicId == null || a.clinicId == clinicId)
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return result;
  }

  List<Appointment> appointmentsOfPatient(String patientId) {
    final result =
        _appointments.where((a) => a.patientId == patientId).toList()
          ..sort((a, b) => b.start.compareTo(a.start));
    return result;
  }

  List<Appointment> appointmentsOfClinic(String clinicId) {
    final result = _appointments.where((a) => a.clinicId == clinicId).toList()
      ..sort((a, b) => b.start.compareTo(a.start));
    return result;
  }

  /// Proximo atendimento ainda nao concluido a partir de agora.
  Appointment? nextAppointment([DateTime? from]) {
    final reference = from ?? DateTime.now();
    for (final appointment in _appointments) {
      if (appointment.start.isAfter(reference) &&
          appointment.status.occupiesSlot &&
          appointment.status != AppointmentStatus.concluido) {
        return appointment;
      }
    }
    return null;
  }

  /// Clinicas em que o dentista atende no dia informado.
  List<Clinic> clinicsOnDay(DateTime day) {
    final ids = <String>{
      for (final a in appointmentsOnDay(day))
        if (a.status.occupiesSlot) a.clinicId,
    };
    return ids.map(clinicById).whereType<Clinic>().toList();
  }

  /// Todos os problemas de agenda do dia (usado nos alertas do inicio).
  List<ScheduleConflict> conflictsOnDay(DateTime day) {
    final sameDay = appointmentsOnDay(day);
    final seen = <String>{};
    final result = <ScheduleConflict>[];
    for (final appointment in sameDay) {
      for (final conflict in conflictsFor(appointment)) {
        if (seen.add('${conflict.severity.name}|${conflict.message}')) {
          result.add(conflict);
        }
      }
    }
    result.sort((a, b) => a.severity.index.compareTo(b.severity.index));
    return result;
  }

  /// Conflitos de um atendimento (existente ou ainda em edicao).
  List<ScheduleConflict> conflictsFor(Appointment candidate) {
    final clinic = clinicById(candidate.clinicId);
    if (clinic == null) return const <ScheduleConflict>[];
    return _checker.check(
      candidate: candidate,
      clinic: clinic,
      sameDayAppointments: appointmentsOnDay(candidate.start),
      clinicsById: clinicsById,
    );
  }

  // -------------------------------------------------------------- financeiro

  FinanceSummary summaryForMonth(DateTime month) {
    final from = startOfMonth(month);
    final to = startOfNextMonth(month);
    return buildFinanceSummary(
      appointments: appointmentsInRange(from, to),
      clinicsById: clinicsById,
    );
  }

  FinanceSummary summaryForRange(DateTime from, DateTime to) =>
      buildFinanceSummary(
        appointments: appointmentsInRange(from, to),
        clinicsById: clinicsById,
      );

  // ------------------------------------------------------------------- CRUD

  Future<Clinic> saveClinic(Clinic clinic) async {
    final index = _clinics.indexWhere((c) => c.id == clinic.id);
    if (index >= 0) {
      _clinics[index] = clinic;
    } else {
      _clinics.add(clinic);
    }
    await _persist();
    return clinic;
  }

  Clinic newClinicDraft() => Clinic(id: newId('clinic'), name: '');

  /// Clinica so pode ser apagada quando nao tem historico; caso contrario,
  /// o certo e arquivar para nao perder o financeiro do passado.
  bool canDeleteClinic(String clinicId) =>
      !_appointments.any((a) => a.clinicId == clinicId);

  Future<void> deleteClinic(String clinicId) async {
    _clinics.removeWhere((c) => c.id == clinicId);
    await _persist();
  }

  Future<void> setClinicArchived(String clinicId, bool archived) async {
    final index = _clinics.indexWhere((c) => c.id == clinicId);
    if (index < 0) return;
    _clinics[index] = _clinics[index].copyWith(archived: archived);
    await _persist();
  }

  Future<Patient> savePatient(Patient patient) async {
    final index = _patients.indexWhere((p) => p.id == patient.id);
    if (index >= 0) {
      _patients[index] = patient;
    } else {
      _patients.add(patient);
    }
    _patients.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    await _persist();
    return patient;
  }

  Patient newPatientDraft() => Patient(id: newId('pat'), name: '');

  bool canDeletePatient(String patientId) =>
      !_appointments.any((a) => a.patientId == patientId);

  Future<void> deletePatient(String patientId) async {
    _patients.removeWhere((p) => p.id == patientId);
    await _persist();
  }

  Future<void> setPatientArchived(String patientId, bool archived) async {
    final index = _patients.indexWhere((p) => p.id == patientId);
    if (index < 0) return;
    _patients[index] = _patients[index].copyWith(archived: archived);
    await _persist();
  }

  Appointment newAppointmentDraft({
    required DateTime start,
    String? clinicId,
  }) =>
      Appointment(
        id: newId('apt'),
        clinicId: clinicId ?? (clinics.isNotEmpty ? clinics.first.id : ''),
        patientId: '',
        start: start,
      );

  Future<void> saveAppointment(Appointment appointment) async {
    final index = _appointments.indexWhere((a) => a.id == appointment.id);
    if (index >= 0) {
      _appointments[index] = appointment;
    } else {
      _appointments.add(appointment);
    }
    _sortAppointments();
    await _persist();
  }

  Future<void> deleteAppointment(String appointmentId) async {
    _appointments.removeWhere((a) => a.id == appointmentId);
    await _persist();
  }

  Future<void> updateAppointmentStatus(
      String appointmentId, AppointmentStatus status) async {
    final index = _appointments.indexWhere((a) => a.id == appointmentId);
    if (index < 0) return;
    _appointments[index] = _appointments[index].copyWith(status: status);
    await _persist();
  }

  Future<void> toggleAppointmentPaid(String appointmentId) async {
    final index = _appointments.indexWhere((a) => a.id == appointmentId);
    if (index < 0) return;
    final current = _appointments[index];
    _appointments[index] = current.copyWith(paid: !current.paid);
    await _persist();
  }

  // ------------------------------------------------------------------ dados

  Future<void> loadSampleData() async {
    final sample = buildSampleData();
    _clinics = List<Clinic>.from(sample.clinics);
    _patients = List<Patient>.from(sample.patients);
    _appointments = List<Appointment>.from(sample.appointments);
    _sortAppointments();
    await _persist();
  }

  Future<void> clearAll() async {
    _clinics = <Clinic>[];
    _patients = <Patient>[];
    _appointments = <Appointment>[];
    await _store.clear();
    notifyListeners();
  }

  void _sortAppointments() =>
      _appointments.sort((a, b) => a.start.compareTo(b.start));

  Future<void> _persist() async {
    notifyListeners();
    await _store.save(StoreSnapshot(
      clinics: _clinics,
      patients: _patients,
      appointments: _appointments,
    ));
  }
}
