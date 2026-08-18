import 'package:agenda_odonto/models/appointment.dart';
import 'package:agenda_odonto/models/clinic.dart';
import 'package:agenda_odonto/utils/finance.dart';
import 'package:flutter_test/flutter_test.dart';

const Clinic sorriso =
    Clinic(id: 'c1', name: 'Sorriso', commissionPercent: 40);
const Clinic vida = Clinic(id: 'c2', name: 'Vida Oral', commissionPercent: 50);

Appointment apt({
  required String id,
  required String clinicId,
  required double price,
  AppointmentStatus status = AppointmentStatus.concluido,
  bool paid = true,
}) =>
    Appointment(
      id: id,
      clinicId: clinicId,
      patientId: 'p1',
      start: DateTime(2026, 8, 10, 9),
      price: price,
      status: status,
      paid: paid,
    );

void main() {
  final clinicsById = <String, Clinic>{sorriso.id: sorriso, vida.id: vida};

  test('divide o valor conforme o repasse de cada clínica', () {
    final summary = buildFinanceSummary(
      appointments: <Appointment>[
        apt(id: 'a1', clinicId: sorriso.id, price: 1000),
        apt(id: 'a2', clinicId: vida.id, price: 400),
      ],
      clinicsById: clinicsById,
    );

    expect(summary.gross, 1400);
    expect(summary.clinicCut, 600); // 400 + 200
    expect(summary.net, 800); // 600 + 200
    expect(summary.doneCount, 2);
  });

  test('separa o que já foi atendido do que ainda está agendado', () {
    final summary = buildFinanceSummary(
      appointments: <Appointment>[
        apt(id: 'a1', clinicId: sorriso.id, price: 1000),
        apt(
          id: 'a2',
          clinicId: sorriso.id,
          price: 500,
          status: AppointmentStatus.agendado,
        ),
      ],
      clinicsById: clinicsById,
    );

    expect(summary.net, 600);
    expect(summary.scheduledNet, 300);
    expect(summary.scheduledCount, 1);
    expect(summary.doneCount, 1);
  });

  test('conta como a receber apenas o concluído sem pagamento', () {
    final summary = buildFinanceSummary(
      appointments: <Appointment>[
        apt(id: 'a1', clinicId: sorriso.id, price: 1000, paid: false),
        apt(id: 'a2', clinicId: sorriso.id, price: 1000),
        apt(
          id: 'a3',
          clinicId: sorriso.id,
          price: 900,
          status: AppointmentStatus.agendado,
          paid: false,
        ),
      ],
      clinicsById: clinicsById,
    );

    expect(summary.receivable, 600);
  });

  test('ignora cancelados e faltas no faturamento', () {
    final summary = buildFinanceSummary(
      appointments: <Appointment>[
        apt(
          id: 'a1',
          clinicId: sorriso.id,
          price: 1000,
          status: AppointmentStatus.cancelado,
        ),
        apt(
          id: 'a2',
          clinicId: vida.id,
          price: 800,
          status: AppointmentStatus.faltou,
        ),
      ],
      clinicsById: clinicsById,
    );

    expect(summary.gross, 0);
    expect(summary.scheduledNet, 0);
    expect(summary.isEmpty, isTrue);
  });

  test('agrupa por clínica ordenando pelo líquido', () {
    final summary = buildFinanceSummary(
      appointments: <Appointment>[
        apt(id: 'a1', clinicId: sorriso.id, price: 300),
        apt(id: 'a2', clinicId: vida.id, price: 2000),
      ],
      clinicsById: clinicsById,
    );

    expect(summary.byClinic.first.clinic.id, vida.id);
    expect(summary.byClinic.first.net, 1000);
    expect(summary.byClinic.last.net, 180);
  });

  test('atendimento em clínica removida não entra no total', () {
    final summary = buildFinanceSummary(
      appointments: <Appointment>[
        apt(id: 'a1', clinicId: 'clinica-inexistente', price: 500),
      ],
      clinicsById: clinicsById,
    );

    expect(summary.gross, 0);
    expect(summary.byClinic, isEmpty);
  });
}
