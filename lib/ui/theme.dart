import 'package:flutter/material.dart';

/// Desk stationery: the interface is office supplies, cut from the same
/// paper and card as the scenes. Colours come from the rooms themselves.

/// Near-black green ink, for type and rules.
const ink = Color(0xFF1F2B26);

/// The desk the paperwork sits on: kraft card.
const kraft = Color(0xFFC6A77B);
const kraftDeep = Color(0xFFB08F62);

/// Sheet paper, and the whiter stock of index cards.
const paper = Color(0xFFFAF5E8);
const cream = Color(0xFFFFFDF6);

/// Secondary text on paper. Measured 6.7:1 on [paper], 4.9:1 on [manila].
const muted = Color(0xFF5A564C);

/// Fine rules on paper.
const rule = Color(0xFFD9D0BC);

const rust = Color(0xFFA9492B);
const forest = Color(0xFF3F5E4C);
const mustard = Color(0xFFE2B851);

/// Manila folders, and sticky notes.
const manila = Color(0xFFE8D29E);
const sticky = Color(0xFFF7DE74);

/// Index-card rules: blue lines and the red header line.
const cardBlue = Color(0xFFBCD2E0);
const cardRed = Color(0xFFDB8E86);

/// Highlight stock for secondary panels (kept for older call sites).
const sage = manila;

/// The one shadow everything casts: hard, below and to the right, no blur.
const paperShadow = [
  BoxShadow(color: Color(0x4D1B140C), offset: Offset(1.6, 3.4)),
];

const display = 'YoungSerif';
const prose = 'LibreBaskerville';
const typed = 'CourierPrime';

ThemeData appTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: forest).copyWith(
    primary: forest,
    onPrimary: cream,
    secondary: rust,
    surface: paper,
    onSurface: ink,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: prose,
  );
  const square = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(2)),
  );
  return base.copyWith(
    scaffoldBackgroundColor: kraft,
    textTheme: base.textTheme
        .apply(bodyColor: ink, displayColor: ink, fontFamily: prose)
        .copyWith(
          displaySmall: const TextStyle(
            fontFamily: display,
            fontSize: 38,
            height: 1.1,
            color: ink,
          ),
          headlineMedium: const TextStyle(
            fontFamily: display,
            fontSize: 28,
            height: 1.18,
            color: ink,
          ),
          headlineSmall: const TextStyle(
            fontFamily: display,
            fontSize: 22,
            height: 1.25,
            color: ink,
          ),
          bodyLarge: const TextStyle(
            fontFamily: prose,
            fontSize: 16,
            height: 1.72,
            color: ink,
          ),
          bodyMedium: const TextStyle(
            fontFamily: prose,
            fontSize: 14,
            height: 1.55,
            color: ink,
          ),
          labelLarge: const TextStyle(
            fontFamily: typed,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
    dividerColor: rule,
    dividerTheme: const DividerThemeData(color: rule, thickness: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: forest,
        foregroundColor: cream,
        disabledBackgroundColor: const Color(0xFFDDD5C2),
        disabledForegroundColor: muted,
        minimumSize: const Size(0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: square,
        elevation: 0,
        textStyle: const TextStyle(fontFamily: display, fontSize: 18),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: ink, width: 1.2),
        shape: square,
        textStyle: const TextStyle(fontFamily: typed, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ink,
        textStyle: const TextStyle(
          fontFamily: typed,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: false,
      labelStyle: TextStyle(fontFamily: typed, color: muted),
      floatingLabelStyle: TextStyle(fontFamily: typed, color: ink),
      hintStyle: TextStyle(fontFamily: typed, color: muted),
      border: UnderlineInputBorder(borderSide: BorderSide(color: ink)),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: muted, width: 1.2),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: ink, width: 2),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: paper,
      shape: square,
      titleTextStyle: TextStyle(fontFamily: display, fontSize: 24, color: ink),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: paper,
      shape: square,
      textStyle: TextStyle(fontFamily: typed, fontSize: 15, color: ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: paper,
      indicatorColor: manila,
      indicatorShape: square,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontFamily: typed, fontSize: 13, color: ink),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: forest),
  );
}

/// A typed label: the line at the top of a form or memo that says what it
/// is. Typewriter type in ordinary case, not spaced-out capitals.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color = muted});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: typed,
      fontSize: 13,
      height: 1.3,
      fontWeight: FontWeight.w700,
      color: color,
    ),
  );
}

/// A sheet of paper on the desk: square cut, hard shadow, optionally a
/// little crooked.
class PaperPanel extends StatelessWidget {
  const PaperPanel({
    super.key,
    required this.child,
    this.padding = 24,
    this.color = paper,
    this.tilt = 0,
  });
  final Widget child;
  final double padding;
  final Color color;

  /// Rotation in radians. Keep it under about 0.012; it is a desk, not a mess.
  final double tilt;
  @override
  Widget build(BuildContext context) {
    final sheet = DecoratedBox(
      decoration: BoxDecoration(color: color, boxShadow: paperShadow),
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    );
    if (tilt == 0) return sheet;
    return Transform.rotate(angle: tilt, child: sheet);
  }
}

String signed(int value) => value >= 0 ? '+$value' : '−${value.abs()}';
