import 'package:flutter/material.dart';

/// The table. Everything else is tuned against these few colours.
class TableColors {
  static const feltDark = Color(0xFF0A3D28);
  static const felt = Color(0xFF0E5A3C);
  static const feltLight = Color(0xFF14764E);

  static const ivory = Color(0xFFF4EEE0);
  static const ivoryShade = Color(0xFFDDD3C0);
  static const pip = Color(0xFF23201B);

  static const backFace = Color(0xFF7C231F);
  static const backFaceDark = Color(0xFF5A1512);

  static const gold = Color(0xFFE8B44A);
  static const goldDim = Color(0xFF9A7628);

  static const parchment = Color(0xFFEDE4D2);

  static const feltGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [feltLight, felt, feltDark],
    stops: [0.0, 0.45, 1.0],
  );
}

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: TableColors.felt,
        brightness: Brightness.dark,
      ).copyWith(
        primary: TableColors.gold,
        onPrimary: TableColors.feltDark,
        surface: TableColors.feltDark,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: TableColors.felt,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: TableColors.parchment,
      ),
      iconTheme: IconThemeData(color: TableColors.parchment),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: TableColors.gold,
        foregroundColor: TableColors.feltDark,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: TableColors.parchment,
        side: const BorderSide(color: TableColors.goldDim, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: TableColors.feltDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: TableColors.gold,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 15,
        height: 1.45,
        color: TableColors.parchment,
      ),
    ),
    textTheme: const TextTheme(
      bodyMedium: TextStyle(color: TableColors.parchment),
      bodySmall: TextStyle(color: TableColors.parchment),
    ),
  );
}
