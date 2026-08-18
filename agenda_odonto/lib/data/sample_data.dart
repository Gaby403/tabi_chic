import '../models/appointment.dart';
import '../models/clinic.dart';
import '../models/patient.dart';
import '../models/work_shift.dart';
import '../utils/time_utils.dart';
import 'local_store.dart';

/// Dados de demonstracao: tres clinicas com turnos diferentes, para o app
/// abrir mostrando o problema que ele resolve (dia dividido entre clinicas).
StoreSnapshot buildSampleData({DateTime? reference}) {
  final today = dayStart(reference ?? DateTime.now());
  final monday = startOfWeek(today);

  const sorriso = Clinic(
    id: 'clinic-sorriso',
    name: 'Clínica Sorriso',
    address: 'Av. Paulista, 1200 — Bela Vista',
    phone: '(11) 3555-1200',
    colorValue: 0xFF00897B,
    commissionPercent: 40,
    travelBufferMinutes: 45,
    shifts: <WorkShift>[
      WorkShift(weekday: DateTime.monday, startMinutes: 480, endMinutes: 720),
      WorkShift(weekday: DateTime.wednesday, startMinutes: 480, endMinutes: 720),
      WorkShift(weekday: DateTime.friday, startMinutes: 480, endMinutes: 720),
    ],
    notes: 'Repasse cai todo dia 10.',
  );

  const odontoCenter = Clinic(
    id: 'clinic-center',
    name: 'OdontoCenter',
    address: 'R. Augusta, 780 — Consolação',
    phone: '(11) 3333-0780',
    colorValue: 0xFF3949AB,
    commissionPercent: 30,
    travelBufferMinutes: 30,
    shifts: <WorkShift>[
      WorkShift(weekday: DateTime.monday, startMinutes: 840, endMinutes: 1140),
      WorkShift(weekday: DateTime.thursday, startMinutes: 840, endMinutes: 1140),
    ],
  );

  const vidaOral = Clinic(
    id: 'clinic-vida',
    name: 'Vida Oral',
    address: 'R. das Palmeiras, 45 — Santana',
    phone: '(11) 2222-4545',
    colorValue: 0xFFD81B60,
    commissionPercent: 50,
    travelBufferMinutes: 60,
    shifts: <WorkShift>[
      WorkShift(weekday: DateTime.tuesday, startMinutes: 540, endMinutes: 1080),
      WorkShift(weekday: DateTime.saturday, startMinutes: 540, endMinutes: 780),
    ],
    notes: 'Clínica cobra material à parte.',
  );

  const patients = <Patient>[
    Patient(id: 'pat-1', name: 'Ana Beatriz Lima', phone: '(11) 98888-1010'),
    Patient(id: 'pat-2', name: 'Carlos Eduardo Souza', phone: '(11) 97777-2020'),
    Patient(id: 'pat-3', name: 'Marina Alves', phone: '(11) 96666-3030', notes: 'Alergia a látex.'),
    Patient(id: 'pat-4', name: 'Rafael Nogueira', phone: '(11) 95555-4040'),
    Patient(id: 'pat-5', name: 'Juliana Prado', phone: '(11) 94444-5050'),
    Patient(id: 'pat-6', name: 'Pedro Henrique Rocha', phone: '(11) 93333-6060'),
  ];

  DateTime at(DateTime day, int hour, int minute) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  final appointments = <Appointment>[
    // Segunda: manhã na Sorriso, tarde na OdontoCenter.
    Appointment(
      id: 'apt-1',
      clinicId: sorriso.id,
      patientId: 'pat-1',
      start: at(monday, 8, 30),
      durationMinutes: 60,
      procedure: 'Restauração em resina',
      price: 320,
      status: AppointmentStatus.concluido,
      paid: true,
      paymentMethod: PaymentMethod.pix,
    ),
    Appointment(
      id: 'apt-2',
      clinicId: sorriso.id,
      patientId: 'pat-2',
      start: at(monday, 10, 0),
      durationMinutes: 90,
      procedure: 'Tratamento de canal',
      price: 890,
      status: AppointmentStatus.concluido,
      paymentMethod: PaymentMethod.cartao,
    ),
    Appointment(
      id: 'apt-3',
      clinicId: odontoCenter.id,
      patientId: 'pat-3',
      start: at(monday, 14, 30),
      durationMinutes: 60,
      procedure: 'Limpeza e profilaxia',
      price: 250,
      status: AppointmentStatus.concluido,
      paid: true,
      paymentMethod: PaymentMethod.dinheiro,
    ),
    // Terça: dia inteiro na Vida Oral.
    Appointment(
      id: 'apt-4',
      clinicId: vidaOral.id,
      patientId: 'pat-4',
      start: at(monday.add(const Duration(days: 1)), 9, 30),
      durationMinutes: 120,
      procedure: 'Implante — 1ª etapa',
      price: 2400,
      status: AppointmentStatus.confirmado,
    ),
    Appointment(
      id: 'apt-5',
      clinicId: vidaOral.id,
      patientId: 'pat-5',
      start: at(monday.add(const Duration(days: 1)), 14, 0),
      durationMinutes: 60,
      procedure: 'Clareamento',
      price: 700,
      status: AppointmentStatus.agendado,
    ),
    // Quarta: Sorriso de manhã.
    Appointment(
      id: 'apt-6',
      clinicId: sorriso.id,
      patientId: 'pat-6',
      start: at(monday.add(const Duration(days: 2)), 8, 0),
      durationMinutes: 45,
      procedure: 'Avaliação inicial',
      price: 180,
      status: AppointmentStatus.agendado,
    ),
    Appointment(
      id: 'apt-7',
      clinicId: sorriso.id,
      patientId: 'pat-1',
      start: at(monday.add(const Duration(days: 2)), 9, 0),
      durationMinutes: 60,
      procedure: 'Retorno — restauração',
      price: 150,
      status: AppointmentStatus.agendado,
    ),
    // Quinta: OdontoCenter à tarde.
    Appointment(
      id: 'apt-8',
      clinicId: odontoCenter.id,
      patientId: 'pat-2',
      start: at(monday.add(const Duration(days: 3)), 15, 0),
      durationMinutes: 90,
      procedure: 'Prótese — moldagem',
      price: 1100,
      status: AppointmentStatus.confirmado,
    ),
    // Sexta: Sorriso de manhã.
    Appointment(
      id: 'apt-9',
      clinicId: sorriso.id,
      patientId: 'pat-3',
      start: at(monday.add(const Duration(days: 4)), 10, 30),
      durationMinutes: 60,
      procedure: 'Extração de siso',
      price: 950,
      status: AppointmentStatus.agendado,
    ),
    // Sábado: Vida Oral.
    Appointment(
      id: 'apt-10',
      clinicId: vidaOral.id,
      patientId: 'pat-5',
      start: at(monday.add(const Duration(days: 5)), 10, 0),
      durationMinutes: 60,
      procedure: 'Manutenção de aparelho',
      price: 220,
      status: AppointmentStatus.agendado,
    ),
  ];

  return StoreSnapshot(
    clinics: const <Clinic>[sorriso, odontoCenter, vidaOral],
    patients: patients,
    appointments: appointments,
  );
}
