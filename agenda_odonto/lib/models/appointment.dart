import 'enums.dart';

export 'enums.dart';

/// Um atendimento marcado em uma clinica especifica.
class Appointment {
  const Appointment({
    required this.id,
    required this.clinicId,
    required this.patientId,
    required this.start,
    this.durationMinutes = 60,
    this.procedure = '',
    this.price = 0,
    this.status = AppointmentStatus.agendado,
    this.paid = false,
    this.paymentMethod,
    this.notes = '',
  });

  final String id;
  final String clinicId;
  final String patientId;
  final DateTime start;
  final int durationMinutes;
  final String procedure;
  final double price;
  final AppointmentStatus status;
  final bool paid;
  final PaymentMethod? paymentMethod;
  final String notes;

  DateTime get end => start.add(Duration(minutes: durationMinutes));

  int get startMinutesOfDay => start.hour * 60 + start.minute;

  int get endMinutesOfDay => startMinutesOfDay + durationMinutes;

  /// Dois atendimentos se sobrepoem quando compartilham qualquer instante.
  bool overlaps(Appointment other) =>
      start.isBefore(other.end) && other.start.isBefore(end);

  /// Intervalo livre (em minutos) entre este atendimento e o proximo.
  int gapToNext(Appointment next) => next.start.difference(end).inMinutes;

  bool get isReceivable => status.countsAsRevenue && !paid;

  Appointment copyWith({
    String? clinicId,
    String? patientId,
    DateTime? start,
    int? durationMinutes,
    String? procedure,
    double? price,
    AppointmentStatus? status,
    bool? paid,
    PaymentMethod? paymentMethod,
    bool clearPaymentMethod = false,
    String? notes,
  }) =>
      Appointment(
        id: id,
        clinicId: clinicId ?? this.clinicId,
        patientId: patientId ?? this.patientId,
        start: start ?? this.start,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        procedure: procedure ?? this.procedure,
        price: price ?? this.price,
        status: status ?? this.status,
        paid: paid ?? this.paid,
        paymentMethod: clearPaymentMethod
            ? null
            : (paymentMethod ?? this.paymentMethod),
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'clinicId': clinicId,
        'patientId': patientId,
        'start': start.toIso8601String(),
        'duration': durationMinutes,
        'procedure': procedure,
        'price': price,
        'status': status.name,
        'paid': paid,
        'method': paymentMethod?.name,
        'notes': notes,
      };

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: json['id'] as String,
        clinicId: json['clinicId'] as String? ?? '',
        patientId: json['patientId'] as String? ?? '',
        start: DateTime.tryParse(json['start'] as String? ?? '') ??
            DateTime.now(),
        durationMinutes: (json['duration'] as num?)?.toInt() ?? 60,
        procedure: json['procedure'] as String? ?? '',
        price: (json['price'] as num?)?.toDouble() ?? 0,
        status: AppointmentStatusX.parse(json['status'] as String?),
        paid: json['paid'] as bool? ?? false,
        paymentMethod: PaymentMethodX.parse(json['method'] as String?),
        notes: json['notes'] as String? ?? '',
      );
}
