import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/appointment.dart';
import '../models/clinic.dart';
import '../models/patient.dart';

/// Snapshot de tudo que o app guarda no aparelho.
class StoreSnapshot {
  const StoreSnapshot({
    this.clinics = const <Clinic>[],
    this.patients = const <Patient>[],
    this.appointments = const <Appointment>[],
  });

  final List<Clinic> clinics;
  final List<Patient> patients;
  final List<Appointment> appointments;

  bool get isEmpty =>
      clinics.isEmpty && patients.isEmpty && appointments.isEmpty;
}

/// Persistencia local em JSON (SharedPreferences). Offline por design:
/// a agenda precisa abrir no corredor da clinica, sem depender de rede.
class LocalStore {
  static const String _clinicsKey = 'agenda_odonto.clinics';
  static const String _patientsKey = 'agenda_odonto.patients';
  static const String _appointmentsKey = 'agenda_odonto.appointments';

  Future<StoreSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();
    return StoreSnapshot(
      clinics: _decode(prefs.getString(_clinicsKey), Clinic.fromJson),
      patients: _decode(prefs.getString(_patientsKey), Patient.fromJson),
      appointments:
          _decode(prefs.getString(_appointmentsKey), Appointment.fromJson),
    );
  }

  Future<void> save(StoreSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _clinicsKey, _encode(snapshot.clinics.map((c) => c.toJson())));
    await prefs.setString(
        _patientsKey, _encode(snapshot.patients.map((p) => p.toJson())));
    await prefs.setString(_appointmentsKey,
        _encode(snapshot.appointments.map((a) => a.toJson())));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_clinicsKey);
    await prefs.remove(_patientsKey);
    await prefs.remove(_appointmentsKey);
  }

  String _encode(Iterable<Map<String, dynamic>> items) =>
      jsonEncode(items.toList());

  List<T> _decode<T>(String? raw, T Function(Map<String, dynamic>) parse) {
    if (raw == null || raw.isEmpty) return <T>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <T>[];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => parse(Map<String, dynamic>.from(e)))
          .toList();
    } on FormatException {
      return <T>[];
    }
  }
}
