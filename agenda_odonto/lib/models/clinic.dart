import 'work_shift.dart';

/// Clinica onde o dentista autonomo presta servico.
class Clinic {
  const Clinic({
    required this.id,
    required this.name,
    this.address = '',
    this.phone = '',
    this.colorValue = 0xFF00897B,
    this.commissionPercent = 0,
    this.travelBufferMinutes = 30,
    this.shifts = const <WorkShift>[],
    this.notes = '',
    this.archived = false,
  });

  final String id;
  final String name;
  final String address;
  final String phone;

  /// Cor usada para identificar a clinica na agenda (ARGB).
  final int colorValue;

  /// Percentual do valor do procedimento que fica com a clinica.
  final double commissionPercent;

  /// Tempo de deslocamento (em minutos) que o dentista precisa reservar
  /// para chegar nesta clinica vindo de outra.
  final int travelBufferMinutes;

  /// Turnos fixos de atendimento nesta clinica.
  final List<WorkShift> shifts;

  final String notes;
  final bool archived;

  /// Parte do valor que fica com o dentista.
  double dentistShare(double price) =>
      price * (1 - commissionPercent.clamp(0, 100) / 100);

  /// Parte do valor repassada a clinica.
  double clinicShare(double price) => price - dentistShare(price);

  List<WorkShift> shiftsOnWeekday(int weekday) =>
      shifts.where((s) => s.weekday == weekday).toList()
        ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

  bool worksOnWeekday(int weekday) => shifts.any((s) => s.weekday == weekday);

  Clinic copyWith({
    String? name,
    String? address,
    String? phone,
    int? colorValue,
    double? commissionPercent,
    int? travelBufferMinutes,
    List<WorkShift>? shifts,
    String? notes,
    bool? archived,
  }) =>
      Clinic(
        id: id,
        name: name ?? this.name,
        address: address ?? this.address,
        phone: phone ?? this.phone,
        colorValue: colorValue ?? this.colorValue,
        commissionPercent: commissionPercent ?? this.commissionPercent,
        travelBufferMinutes: travelBufferMinutes ?? this.travelBufferMinutes,
        shifts: shifts ?? this.shifts,
        notes: notes ?? this.notes,
        archived: archived ?? this.archived,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'address': address,
        'phone': phone,
        'color': colorValue,
        'commission': commissionPercent,
        'travel': travelBufferMinutes,
        'shifts': shifts.map((s) => s.toJson()).toList(),
        'notes': notes,
        'archived': archived,
      };

  factory Clinic.fromJson(Map<String, dynamic> json) => Clinic(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Clínica',
        address: json['address'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        colorValue: (json['color'] as num?)?.toInt() ?? 0xFF00897B,
        commissionPercent: (json['commission'] as num?)?.toDouble() ?? 0,
        travelBufferMinutes: (json['travel'] as num?)?.toInt() ?? 30,
        shifts: (json['shifts'] as List<dynamic>? ?? <dynamic>[])
            .map((e) => WorkShift.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        notes: json['notes'] as String? ?? '',
        archived: json['archived'] as bool? ?? false,
      );
}
