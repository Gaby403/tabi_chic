import 'package:flutter/material.dart';

/// Paleta base do app — verde-azulado clinico, legivel em tela pequena.
const Color kSeedColor = Color(0xFF00796B);

/// Cores sugeridas ao cadastrar uma clinica.
const List<Color> kClinicPalette = <Color>[
  Color(0xFF00897B),
  Color(0xFF3949AB),
  Color(0xFFD81B60),
  Color(0xFFF57C00),
  Color(0xFF6D4C41),
  Color(0xFF43A047),
  Color(0xFF8E24AA),
  Color(0xFF00ACC1),
];

ThemeData buildAppTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: kSeedColor,
    brightness: brightness,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 2,
      centerTitle: false,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      filled: true,
    ),
    listTileTheme: const ListTileThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    chipTheme: ChipThemeData(
      side: BorderSide(color: scheme.outlineVariant),
    ),
  );
}

/// Cor de destaque conforme a situacao do atendimento.
Color statusColor(ColorScheme scheme, String statusName) => switch (statusName) {
      'confirmado' => const Color(0xFF2E7D32),
      'concluido' => scheme.primary,
      'cancelado' => scheme.outline,
      'faltou' => const Color(0xFFC62828),
      _ => const Color(0xFF1565C0),
    };
