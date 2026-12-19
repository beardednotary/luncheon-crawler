import 'package:flutter/material.dart';

const ink = Color(0xFF263C33);
const paper = Color(0xFFF5F2E9);
const cream = Color(0xFFFFFDF7);
const muted = Color(0xFF626A5D);
const rule = Color(0xFFD8DACD);
const rust = Color(0xFFA9492B);
const sage = Color(0xFFE3E9DC);

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: ink,
    brightness: Brightness.light,
  ).copyWith(primary: ink, secondary: rust, surface: cream, onSurface: ink);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: paper,
    textTheme: base.textTheme
        .apply(bodyColor: ink, displayColor: ink)
        .copyWith(
          displaySmall: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 40,
            height: 1.12,
            color: ink,
          ),
          headlineMedium: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 30,
            height: 1.2,
            color: ink,
          ),
          headlineSmall: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 24,
            height: 1.25,
            color: ink,
          ),
          bodyLarge: const TextStyle(fontSize: 16, height: 1.65, color: ink),
          bodyMedium: const TextStyle(fontSize: 14, height: 1.5, color: ink),
        ),
    dividerColor: rule,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: rule),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cream,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: muted),
        borderRadius: BorderRadius.circular(6),
      ),
    ),
  );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color = muted});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.8,
      color: color,
    ),
  );
}

class PaperPanel extends StatelessWidget {
  const PaperPanel({
    super.key,
    required this.child,
    this.padding = 24,
    this.color = cream,
  });
  final Widget child;
  final double padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: rule),
      borderRadius: BorderRadius.circular(8),
    ),
    child: child,
  );
}

String signed(int value) => value >= 0 ? '+$value' : '−${value.abs()}';
