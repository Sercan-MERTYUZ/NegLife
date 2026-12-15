import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Deniz canlılarının mercanı; seri ve vurgu için tek sıcak renk.
const coral = Color(0xFFFF8357);

/// Deniz tabanının en alt tonu. Ana ekran paneli bu rengin üstüne oturur.
const seabed = Color(0xFF0B3F55);

const display = 'Baloo2';

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final ink = dark ? const Color(0xFFE6F4F8) : const Color(0xFF0B2E42);
  final muted = dark ? const Color(0xFF9DBCCB) : const Color(0xFF4A6B7C);
  final card = dark ? const Color(0xFF0F2B40) : Colors.white;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF0C7F95),
        brightness: b,
      ).copyWith(
        surface: dark ? const Color(0xFF071C2C) : const Color(0xFFE9F4F8),
        surfaceContainer: card,
        surfaceContainerHigh: card,
        surfaceContainerHighest: dark
            ? const Color(0xFF1C3D54)
            : const Color(0xFFD5E8EF),
        onSurface: ink,
        onSurfaceVariant: muted,
        primary: dark ? const Color(0xFF55CBDB) : const Color(0xFF0B7489),
        onPrimary: dark ? const Color(0xFF04222F) : Colors.white,
        secondaryContainer: dark
            ? const Color(0xFF17485A)
            : const Color(0xFFC4E6ED),
        onSecondaryContainer: ink,
      );
  TextStyle big(double size) => TextStyle(
    fontFamily: display,
    fontSize: size,
    height: 1.15,
    fontWeight: FontWeight.w600,
    color: ink,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: 'Nunito',
    textTheme: TextTheme(
      displaySmall: big(48),
      headlineMedium: big(30),
      titleLarge: big(22),
      titleMedium: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: ink,
      ),
      bodyLarge: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      bodyMedium: TextStyle(
        fontSize: 15,
        height: 1.4,
        fontWeight: FontWeight.w500,
        color: muted,
      ),
      labelLarge: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        textStyle: const TextStyle(
          fontFamily: display,
          fontSize: 19,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: card,
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Nunito',
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: s.contains(WidgetState.selected) ? ink : muted,
        ),
      ),
    ),
    sliderTheme: const SliderThemeData(
      trackHeight: 12,
      tickMarkShape: RoundSliderTickMarkShape(tickMarkRadius: 0),
      rangeTickMarkShape: RoundRangeSliderTickMarkShape(tickMarkRadius: 0),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: card),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

final _number = NumberFormat.decimalPattern('tr');
String ml(int v) => '${_number.format(v)} ml';
String number(int v) => _number.format(v);
String hour(int h) => '${h.toString().padLeft(2, '0')}:00';
