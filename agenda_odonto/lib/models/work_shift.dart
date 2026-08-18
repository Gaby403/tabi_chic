import '../utils/time_utils.dart';

/// Janela fixa de atendimento do dentista em uma clinica
/// (ex.: toda terca-feira das 08:00 as 12:00).
class WorkShift {
  const WorkShift({
    required this.weekday,
    required this.startMinutes,
    required this.endMinutes,
  });

  /// 1 = segunda ... 7 = domingo (mesma convencao de [DateTime.weekday]).
  final int weekday;
  final int startMinutes;
  final int endMinutes;

  String get label =>
      '${weekdayShort(weekday)}  ${minutesToLabel(startMinutes)} – ${minutesToLabel(endMinutes)}';

  int get durationMinutes => endMinutes - startMinutes;

  bool contains(int minutesOfDay) =>
      minutesOfDay >= startMinutes && minutesOfDay <= endMinutes;

  /// Verdadeiro quando o intervalo [start, end] cabe inteiro no turno.
  bool covers(int start, int end) => start >= startMinutes && end <= endMinutes;

  WorkShift copyWith({int? weekday, int? startMinutes, int? endMinutes}) =>
      WorkShift(
        weekday: weekday ?? this.weekday,
        startMinutes: startMinutes ?? this.startMinutes,
        endMinutes: endMinutes ?? this.endMinutes,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'weekday': weekday,
        'start': startMinutes,
        'end': endMinutes,
      };

  factory WorkShift.fromJson(Map<String, dynamic> json) => WorkShift(
        weekday: (json['weekday'] as num?)?.toInt() ?? DateTime.monday,
        startMinutes: (json['start'] as num?)?.toInt() ?? 8 * 60,
        endMinutes: (json['end'] as num?)?.toInt() ?? 12 * 60,
      );

  @override
  String toString() => 'WorkShift($weekday, $startMinutes-$endMinutes)';
}
