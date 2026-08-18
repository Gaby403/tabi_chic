/// Paciente atendido pelo dentista (pode ser atendido em mais de uma clinica).
class Patient {
  const Patient({
    required this.id,
    required this.name,
    this.phone = '',
    this.birthDate,
    this.notes = '',
    this.archived = false,
  });

  final String id;
  final String name;
  final String phone;
  final DateTime? birthDate;
  final String notes;
  final bool archived;

  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters1();
    return '${parts.first.characters1()}${parts.last.characters1()}';
  }

  Patient copyWith({
    String? name,
    String? phone,
    DateTime? birthDate,
    bool clearBirthDate = false,
    String? notes,
    bool? archived,
  }) =>
      Patient(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        birthDate: clearBirthDate ? null : (birthDate ?? this.birthDate),
        notes: notes ?? this.notes,
        archived: archived ?? this.archived,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'phone': phone,
        'birthDate': birthDate?.toIso8601String(),
        'notes': notes,
        'archived': archived,
      };

  factory Patient.fromJson(Map<String, dynamic> json) => Patient(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Paciente',
        phone: json['phone'] as String? ?? '',
        birthDate: json['birthDate'] == null
            ? null
            : DateTime.tryParse(json['birthDate'] as String),
        notes: json['notes'] as String? ?? '',
        archived: json['archived'] as bool? ?? false,
      );
}

extension on String {
  String characters1() => isEmpty ? '' : substring(0, 1).toUpperCase();
}
