import '../models/appointment.dart';
import '../models/clinic.dart';

/// Resultado financeiro de uma clinica em um periodo.
class ClinicRevenue {
  const ClinicRevenue({
    required this.clinic,
    required this.appointments,
    required this.gross,
    required this.clinicCut,
    required this.net,
    required this.receivable,
  });

  final Clinic clinic;
  final int appointments;

  /// Valor cheio cobrado dos pacientes.
  final double gross;

  /// Quanto ficou com a clinica (comissao/repasse).
  final double clinicCut;

  /// Quanto ficou com o dentista.
  final double net;

  /// Atendimentos concluidos que ainda nao foram recebidos.
  final double receivable;
}

/// Consolidado do periodo, ja separado por clinica.
class FinanceSummary {
  const FinanceSummary({
    required this.byClinic,
    required this.gross,
    required this.clinicCut,
    required this.net,
    required this.receivable,
    required this.scheduledNet,
    required this.doneCount,
    required this.scheduledCount,
  });

  final List<ClinicRevenue> byClinic;
  final double gross;
  final double clinicCut;
  final double net;
  final double receivable;

  /// Liquido ainda por atender (atendimentos agendados/confirmados no periodo).
  final double scheduledNet;
  final int doneCount;
  final int scheduledCount;

  bool get isEmpty => doneCount == 0 && scheduledCount == 0;

  static const FinanceSummary empty = FinanceSummary(
    byClinic: <ClinicRevenue>[],
    gross: 0,
    clinicCut: 0,
    net: 0,
    receivable: 0,
    scheduledNet: 0,
    doneCount: 0,
    scheduledCount: 0,
  );
}

/// Monta o consolidado financeiro considerando o percentual de repasse
/// combinado com cada clinica.
FinanceSummary buildFinanceSummary({
  required List<Appointment> appointments,
  required Map<String, Clinic> clinicsById,
}) {
  final grossByClinic = <String, double>{};
  final cutByClinic = <String, double>{};
  final netByClinic = <String, double>{};
  final receivableByClinic = <String, double>{};
  final countByClinic = <String, int>{};

  var doneCount = 0;
  var scheduledCount = 0;
  var scheduledNet = 0.0;

  for (final appointment in appointments) {
    final clinic = clinicsById[appointment.clinicId];
    if (clinic == null) continue;

    if (appointment.status.countsAsRevenue) {
      doneCount++;
      final net = clinic.dentistShare(appointment.price);
      final cut = clinic.clinicShare(appointment.price);
      grossByClinic.update(clinic.id, (v) => v + appointment.price,
          ifAbsent: () => appointment.price);
      cutByClinic.update(clinic.id, (v) => v + cut, ifAbsent: () => cut);
      netByClinic.update(clinic.id, (v) => v + net, ifAbsent: () => net);
      countByClinic.update(clinic.id, (v) => v + 1, ifAbsent: () => 1);
      if (!appointment.paid) {
        receivableByClinic.update(clinic.id, (v) => v + net, ifAbsent: () => net);
      }
    } else if (appointment.status.occupiesSlot) {
      scheduledCount++;
      scheduledNet += clinic.dentistShare(appointment.price);
    }
  }

  final rows = <ClinicRevenue>[];
  for (final clinicId in netByClinic.keys) {
    final clinic = clinicsById[clinicId];
    if (clinic == null) continue;
    rows.add(ClinicRevenue(
      clinic: clinic,
      appointments: countByClinic[clinicId] ?? 0,
      gross: grossByClinic[clinicId] ?? 0,
      clinicCut: cutByClinic[clinicId] ?? 0,
      net: netByClinic[clinicId] ?? 0,
      receivable: receivableByClinic[clinicId] ?? 0,
    ));
  }
  rows.sort((a, b) => b.net.compareTo(a.net));

  double total(Iterable<double> values) =>
      values.fold<double>(0, (sum, value) => sum + value);

  return FinanceSummary(
    byClinic: rows,
    gross: total(grossByClinic.values),
    clinicCut: total(cutByClinic.values),
    net: total(netByClinic.values),
    receivable: total(receivableByClinic.values),
    scheduledNet: scheduledNet,
    doneCount: doneCount,
    scheduledCount: scheduledCount,
  );
}
