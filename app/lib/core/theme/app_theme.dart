import 'package:flutter/material.dart';

/// Central place for the app theme. Colors are placeholders until the
/// visual identity is defined.
class AppTheme {
  const AppTheme._();

  static const _seed = Color(0xFF1F7A4D);

  static ThemeData light() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _seed),
      );

  static ThemeData dark() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seed,
          brightness: Brightness.dark,
        ),
      );
}
