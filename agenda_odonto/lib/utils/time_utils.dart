import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Nomes dos dias da semana usando a convencao do Dart (1 = segunda ... 7 = domingo).
const List<String> kWeekdayNames = <String>[
  'Segunda-feira',
  'Terça-feira',
  'Quarta-feira',
  'Quinta-feira',
  'Sexta-feira',
  'Sábado',
  'Domingo',
];

const List<String> kWeekdayShort = <String>[
  'Seg',
  'Ter',
  'Qua',
  'Qui',
  'Sex',
  'Sáb',
  'Dom',
];

String weekdayName(int weekday) => kWeekdayNames[(weekday - 1).clamp(0, 6)];

String weekdayShort(int weekday) => kWeekdayShort[(weekday - 1).clamp(0, 6)];

/// Converte minutos desde a meia-noite em "HH:mm".
String minutesToLabel(int minutes) {
  final normalized = minutes.clamp(0, 24 * 60);
  final h = (normalized ~/ 60).toString().padLeft(2, '0');
  final m = (normalized % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

int timeOfDayToMinutes(TimeOfDay time) => time.hour * 60 + time.minute;

TimeOfDay minutesToTimeOfDay(int minutes) {
  final normalized = minutes.clamp(0, 24 * 60 - 1);
  return TimeOfDay(hour: normalized ~/ 60, minute: normalized % 60);
}

/// Meia-noite do dia informado (util para comparar datas ignorando a hora).
DateTime dayStart(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime dayEnd(DateTime date) =>
    DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Segunda-feira da semana da data informada.
DateTime startOfWeek(DateTime date) =>
    dayStart(date).subtract(Duration(days: date.weekday - DateTime.monday));

DateTime startOfMonth(DateTime date) => DateTime(date.year, date.month);

DateTime startOfNextMonth(DateTime date) => date.month == 12
    ? DateTime(date.year + 1)
    : DateTime(date.year, date.month + 1);

/// Duracao em minutos formatada como "1h30" / "45min".
String durationLabel(int minutes) {
  if (minutes < 60) return '${minutes}min';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '${h}h' : '${h}h${m.toString().padLeft(2, '0')}';
}

final DateFormat _dayMonth = DateFormat("d 'de' MMMM", 'pt_BR');
final DateFormat _fullDay = DateFormat("EEEE, d 'de' MMMM", 'pt_BR');
final DateFormat _monthYear = DateFormat("MMMM 'de' y", 'pt_BR');
final DateFormat _shortDate = DateFormat('dd/MM/yyyy', 'pt_BR');
final DateFormat _hourMinute = DateFormat('HH:mm', 'pt_BR');

String formatDayMonth(DateTime date) => _dayMonth.format(date);
String formatFullDay(DateTime date) => _capitalize(_fullDay.format(date));
String formatMonthYear(DateTime date) => _capitalize(_monthYear.format(date));
String formatShortDate(DateTime date) => _shortDate.format(date);
String formatHour(DateTime date) => _hourMinute.format(date);

String _capitalize(String value) =>
    value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

final NumberFormat _currency =
    NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

String formatMoney(double value) => _currency.format(value);
