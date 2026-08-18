import 'dart:math';

final Random _random = Random();

/// Identificador local simples (nao precisamos de UUID v4 real offline).
String newId(String prefix) {
  final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final noise = _random.nextInt(1 << 20).toRadixString(36);
  return '$prefix-$stamp-$noise';
}
