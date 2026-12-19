import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'theme.dart';

/// Cut-paper office scenes, after the PonyUp trail scene: flat card and
/// paper pieces with slightly hand-cut edges, one hard shadow below and to
/// the right (one light source, no blur), and coworkers built as jointed
/// puppets held together with brass split pins.
///
/// Three layers, so commissioned art can replace any one of them: the room
/// behind, the coworker, and the desk and props in front.
enum EmployeeExpression { neutral, amused, skeptical }

/// Switches the idle animation off everywhere. Widget tests turn it off so
/// `pumpAndSettle` can settle; reduced-motion settings stop it per scene.
class CutoutMotion {
  CutoutMotion._();

  static final enabled = ValueNotifier<bool>(true);
}

class OfficeScene extends StatelessWidget {
  const OfficeScene({
    super.key,
    required this.npc,
    required this.sign,
    this.reaction,
    this.expression,
    this.day = 1,
  });
  final String npc;
  final String sign;
  final bool? reaction;
  final EmployeeExpression? expression;

  /// The story day, which decides what everyone is wearing.
  final int day;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${npc == 'gary'
            ? 'Gary at his computer'
            : npc == 'judy'
            ? 'Judy behind her accounting desk'
            : 'Marlene at reception'}. Wall sign: $sign',
    image: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: AspectRatio(
        aspectRatio: 2.05,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _CutoutStage(
              npc: npc,
              sign: sign,
              day: day,
              expression:
                  expression ??
                  (reaction == true
                      ? EmployeeExpression.amused
                      : reaction == false
                      ? EmployeeExpression.skeptical
                      : EmployeeExpression.neutral),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Reuses the same puppet in compact personnel layouts.
class EmployeePortrait extends StatelessWidget {
  const EmployeePortrait({
    super.key,
    required this.npc,
    this.expression = EmployeeExpression.neutral,
    this.day = 1,
  });
  final String npc;
  final EmployeeExpression expression;
  final int day;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label:
        '${npc == 'gary'
            ? 'Gary'
            : npc == 'judy'
            ? 'Judy'
            : 'Marlene'}, ${expression.name} expression',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: ColoredBox(
        color: sage,
        child: _CutoutStage(
          npc: npc,
          expression: expression,
          day: day,
          portraitOnly: true,
        ),
      ),
    ),
  );
}

// ------------------------------------------------------------------ stage

/// Scene time, stepped at 12 drawings a second ("on twos"), the way
/// cut-out animation is shot. Listeners hear only about new drawings.
class _SceneClock extends ChangeNotifier {
  double raw = 0;
  double t = 0;

  /// When the coworker last reacted, in scene time.
  double reactAt = -100;

  void set(double seconds) {
    raw = seconds;
    final step = (seconds * 12).floor() / 12;
    if (step != t) {
      t = step;
      notifyListeners();
    }
  }
}

class _CutoutStage extends StatefulWidget {
  const _CutoutStage({
    required this.npc,
    required this.expression,
    this.sign = '',
    this.portraitOnly = false,
    this.day = 1,
  });

  final String npc;
  final String sign;
  final int day;
  final EmployeeExpression expression;
  final bool portraitOnly;

  @override
  State<_CutoutStage> createState() => _CutoutStageState();
}

class _CutoutStageState extends State<_CutoutStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _clock = _SceneClock();
  double _from = 0;
  bool _still = false;

  @override
  void initState() {
    super.initState();
    CutoutMotion.enabled.addListener(_sync);
  }

  void _tick(Duration elapsed) =>
      _clock.set(_from + elapsed.inMicroseconds / 1e6);

  void _sync() {
    final run = CutoutMotion.enabled.value && !_still;
    if (run && !_ticker.isActive) {
      _from = _clock.raw;
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _sync();
  }

  @override
  void didUpdateWidget(_CutoutStage old) {
    super.didUpdateWidget(old);
    if (old.expression != widget.expression && _ticker.isActive) {
      _clock.reactAt = _clock.t;
    }
  }

  @override
  void dispose() {
    CutoutMotion.enabled.removeListener(_sync);
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!w.portraitOnly)
            CustomPaint(painter: _RoomPainter(_clock, w.npc, w.sign)),
          CustomPaint(
            painter: _PuppetPainter(
              _clock,
              w.npc,
              w.expression,
              day: w.day,
              portraitOnly: w.portraitOnly,
            ),
          ),
          if (!w.portraitOnly)
            CustomPaint(painter: _DeskPainter(_clock, w.npc)),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- palette

const _shadow = Color(0x52172620);
const _pinGold = Color(0xFFD8B35E);
const _pinDark = Color(0xFF8E6F2C);
const _kraft = Color(0xFFBC976B);
const _kraftEdge = Color(0xFFE0C9A3);
const _kraftTop = Color(0xFFD8BD92);
const _forest = Color(0xFF3F5E4C);
const _forestEdge = Color(0xFF6F8D78);
const _mustard = Color(0xFFE4BC55);
const _charcoal = Color(0xFF34443D);
const _charcoalEdge = Color(0xFF5E7068);
const _mouth = Color(0xFF5B2B22);

/// What [npc] wears on story [day]: one colour per weekday, cycling.
Color outfit(String npc, int day) {
  final week = _wardrobe[npc] ?? _wardrobe['gary']!;
  return week[(day - 1) % week.length];
}

/// Monday to Friday, per coworker.
const _wardrobe = {
  // Cardigans: forest, plum, mustard, teal, brick.
  'marlene': [
    Color(0xFF4E6A55),
    Color(0xFF6E4A66),
    Color(0xFFC0913A),
    Color(0xFF3E6F75),
    Color(0xFFA4553A),
  ],
  // Polos: grey-green, faded blue, maroon, olive, navy.
  'gary': [
    Color(0xFF667A73),
    Color(0xFF5E7FA0),
    Color(0xFF7D4646),
    Color(0xFF77753F),
    Color(0xFF3D4D66),
  ],
  // Cardigans: rust, lavender, forest, teal, cranberry.
  'judy': [
    Color(0xFFB06C4C),
    Color(0xFF8A7BA8),
    Color(0xFF5A7A5E),
    Color(0xFF3F7A80),
    Color(0xFF9E4153),
  ],
};

// ---------------------------------------------------------------- shapes

/// Every cut shape is built once, then given its own slightly uneven
/// scissor edge from a seed derived from its name.
final _shapes = <String, Path>{};

int _seed(String key) {
  var h = 17;
  for (final u in key.codeUnits) {
    h = (h * 31 + u) & 0x7fffffff;
  }
  return h;
}

Path _rough(Path src, int seed, double amp) {
  final r = math.Random(seed);
  final out = Path();
  for (final m in src.computeMetrics()) {
    final n = math.max(8, (m.length / 9).round());
    for (var i = 0; i < n; i++) {
      final tan = m.getTangentForOffset(m.length * i / n);
      if (tan == null) continue;
      final normal = Offset(-tan.vector.dy, tan.vector.dx);
      final p = tan.position + normal * ((r.nextDouble() * 2 - 1) * amp);
      i == 0 ? out.moveTo(p.dx, p.dy) : out.lineTo(p.dx, p.dy);
    }
    if (m.isClosed) {
      out.close();
    } else {
      final end = m.getTangentForOffset(m.length);
      if (end != null) out.lineTo(end.position.dx, end.position.dy);
    }
  }
  return out;
}

Path _cut(String key, Path Function() build, {double amp = .75}) =>
    _shapes[key] ??= _rough(build(), _seed(key), amp);

Path _box(String key, double x, double y, double w, double h) =>
    _cut(key, () => Path()..addRect(Rect.fromLTWH(x, y, w, h)));

Path _round(String key, double x, double y, double w, double h, double r) =>
    _cut(
      key,
      () => Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
        ),
    );

Path _oval(String key, double cx, double cy, double rx, double ry) => _cut(
  key,
  () => Path()
    ..addOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
    ),
);

Path _poly(String key, List<double> xy) => _cut(key, () {
  final p = Path()..moveTo(xy[0], xy[1]);
  for (var i = 2; i < xy.length; i += 2) {
    p.lineTo(xy[i], xy[i + 1]);
  }
  return p..close();
});

double _ease(double e0, double e1, double x) {
  final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

Color _shade(Color c, [double by = .16]) =>
    Color.lerp(c, const Color(0xFF1B140F), by)!;

/// Each coworker keeps their own time, so their loops never line up.
double _offset(String npc) => switch (npc) {
  'gary' => 1.7,
  'judy' => 3.1,
  _ => 0,
};

/// Judy's rubber stamp: raise, slam, hold, return, every 5.2 seconds.
/// [down] is 1 while the stamp is on the paper; [marked] once it has been.
({Offset hand, double up, double down, bool marked}) _stamp(double t) {
  final p = t % 5.2;
  final up = _ease(0, .45, p) * (1 - _ease(.55, .62, p));
  final down = _ease(.55, .62, p) * (1 - _ease(1.0, 1.5, p));
  const idle = Offset(44, 206),
      raised = Offset(40, 174),
      slam = Offset(34, 226);
  return (
    hand: idle + (raised - idle) * up + (slam - idle) * down,
    up: up,
    down: down,
    marked: p > .6,
  );
}

// ------------------------------------------------------------- painting

abstract class _Cutout extends CustomPainter {
  _Cutout(this.clock) : super(repaint: clock);

  final _SceneClock clock;
  late Canvas c;

  final _fill = Paint()..isAntiAlias = true;
  final _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// A cut-paper piece: a hard offset shadow under a flat fill.
  void fill(Path p, Color col, [double s = 3]) {
    if (s > 0) {
      c.save();
      c.translate(s * .3, s * .85);
      c.drawPath(p, _fill..color = _shadow);
      c.restore();
    }
    c.drawPath(p, _fill..color = col);
  }

  /// Corrugated card: its pale cut edge shows up and to the left.
  void card(Path p, Color face, Color edge, [double s = 4]) {
    if (s > 0) {
      c.save();
      c.translate(s * .3, s * .85);
      c.drawPath(p, _fill..color = _shadow);
      c.restore();
    }
    c.save();
    c.translate(-1.2, -1.2);
    c.drawPath(p, _fill..color = edge);
    c.restore();
    c.drawPath(p, _fill..color = face);
  }

  void line(Path p, Color col, double width) {
    _stroke
      ..color = col
      ..strokeWidth = width;
    c.drawPath(p, _stroke);
  }

  void seg(Offset a, Offset b, Color col, double width) {
    _stroke
      ..color = col
      ..strokeWidth = width;
    c.drawLine(a, b, _stroke);
  }

  void dot(Offset at, double r, Color col) =>
      c.drawCircle(at, r, _fill..color = col);

  /// Runs [f] with the canvas turned [a] radians about (x, y).
  void pivot(double x, double y, double a, void Function() f) {
    c.save();
    c.translate(x, y);
    if (a != 0) c.rotate(a);
    c.translate(-x, -y);
    f();
    c.restore();
  }

  void at(double x, double y, double a, void Function() f) {
    c.save();
    c.translate(x, y);
    if (a != 0) c.rotate(a);
    f();
    c.restore();
  }

  /// A brass split pin, holding two pieces of card together.
  void pin(Offset p) {
    dot(p + const Offset(.4, 1), 3, _shadow);
    dot(p, 2.8, _pinGold);
    seg(p - const Offset(1.3, 0), p + const Offset(1.3, 0), _pinDark, .9);
  }

  TextPainter label(
    String text, {
    double size = 10,
    Color color = ink,
    FontWeight weight = FontWeight.w800,
    double spacing = .8,
    double? width,
    String? family,
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: size,
        height: 1.3,
        fontWeight: weight,
        letterSpacing: spacing,
        fontFamily: family,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width ?? double.infinity);
}

// ------------------------------------------------------------------ room

class _RoomPainter extends _Cutout {
  _RoomPainter(super.clock, this.npc, this.sign);

  final String npc;
  final String sign;

  late final TextPainter _sign = label(
    sign,
    size: 14,
    spacing: 1.8,
    width: 156,
  );

  double get t => clock.t + _offset(npc);

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(size.width / 600, size.height / 293);
    _room();
    c.restore();
  }

  void _room() {
    final wall = switch (npc) {
      'gary' => const Color(0xFFA9BCB5),
      'judy' => const Color(0xFFDAC9A3),
      _ => const Color(0xFFBDCDB6),
    };
    final stripe = Color.lerp(wall, cream, .16)!;
    final low = _shade(wall, .1);
    c.drawRect(const Rect.fromLTWH(0, 0, 600, 293), _fill..color = wall);
    for (var x = 8.0; x < 600; x += 46) {
      c.drawRect(Rect.fromLTWH(x, 20, 20, 154), _fill..color = stripe);
    }
    c.drawRect(const Rect.fromLTWH(0, 174, 600, 76), _fill..color = low);
    fill(_box('rail', -4, 168, 608, 7), Color.lerp(wall, cream, .45)!, 2);

    // Drop ceiling, and a light panel that is mostly on.
    const ceiling = Color(0xFFEDE9D8);
    fill(_box('ceiling', -4, -4, 608, 25), ceiling, 3);
    for (var x = 75.0; x < 600; x += 75) {
      seg(Offset(x, 0), Offset(x, 19), _shade(ceiling, .12), 1.2);
    }
    final k = t % 7.3;
    final flicker =
        npc == 'gary' && ((k > 6.5 && k < 6.65) || (k > 6.8 && k < 6.9));
    fill(
      _box('lamp', 250, 4, 130, 11),
      flicker ? const Color(0xFFCAC6B2) : const Color(0xFFFFFBE6),
      2,
    );

    // Carpet and baseboard.
    c.drawRect(
      const Rect.fromLTWH(0, 250, 600, 43),
      _fill..color = const Color(0xFF6E7D69),
    );
    for (var j = 0; j < 48; j++) {
      c.drawRect(
        Rect.fromLTWH(7.0 + j * 97 % 590, 256.0 + j * 13 % 34, 3, 2),
        _fill..color = const Color(0xFF808F7A),
      );
    }
    fill(_box('baseboard', -4, 244, 608, 9), const Color(0xFF56644F), 2);

    _window();
    _clockFace();
    _poster();
    switch (npc) {
      case 'gary':
        _stickies();
      case 'judy':
        _cabinet();
      default:
        _plant();
    }
  }

  void _window() {
    fill(_box('window', 452, 32, 138, 152), cream, 4);
    c.save();
    const glass = Rect.fromLTWH(461, 41, 120, 134);
    c.clipRect(glass);
    c.drawRect(glass, _fill..color = const Color(0xFFCFE1DF));
    // The building across the street, which also has meetings.
    fill(_box('tower1', 468, 108, 34, 70), const Color(0xFFA6C0C0), 0);
    fill(_box('tower2', 506, 84, 36, 94), const Color(0xFF97B2B3), 0);
    fill(_box('tower3', 546, 122, 40, 56), const Color(0xFFB2C9C8), 0);
    for (var r = 0; r < 6; r++) {
      for (var q = 0; q < 3; q++) {
        c.drawRect(
          Rect.fromLTWH(511.0 + q * 10, 92.0 + r * 13, 5, 6),
          _fill..color = const Color(0xFFD6E5E2),
        );
      }
    }
    final drift = (t * 4) % 190;
    at(440 + drift, 70, 0, () {
      fill(_oval('cloud1', 0, 0, 20, 8), cream, 1.5);
      fill(_oval('cloud2', 14, -5, 12, 8), cream, 0);
    });
    c.restore();
    fill(_box('mullion', 518, 41, 6, 134), cream, 2);
    for (var i = 0; i < 7; i++) {
      fill(
        _box('slat$i', 457, 43.0 + i * 8, 128, 6),
        const Color(0xFFF2ECDB),
        1.6,
      );
    }
    final sway = 1.4 * math.sin(t * 1.3);
    seg(
      const Offset(577, 47),
      Offset(577 + sway, 128),
      const Color(0xFF9C9480),
      1.2,
    );
    dot(Offset(577 + sway, 131), 3.5, rust);
  }

  /// Stopped at 11:58, just before lunch. The second hand tries anyway.
  void _clockFace() {
    at(267, 50, 0, () {
      fill(_oval('clock-rim', 0, 0, 25, 25), ink, 3);
      fill(_oval('clock-face', 0, 0, 21, 21), cream, 0);
      for (var h = 0; h < 12; h++) {
        final a = h * math.pi / 6;
        dot(Offset(16 * math.sin(a), -16 * math.cos(a)), 1.2, ink);
      }
      void hand(double turns, double length, Color col, double width) {
        final a = turns * 2 * math.pi;
        seg(
          Offset.zero,
          Offset(length * math.sin(a), -length * math.cos(a)),
          col,
          width,
        );
      }

      hand((11 + 58 / 60) / 12, 9, ink, 3);
      hand(58 / 60, 14, ink, 2.2);
      hand((t.floor().isEven ? 58 : 59) / 60, 16, rust, 1.2);
      pin(Offset.zero);
    });
  }

  void _poster() {
    at(123, 30, -.018 + .01 * math.sin(t * .9), () {
      fill(_box('poster', -96, -2, 192, 130), cream, 4);
      c.drawRect(
        const Rect.fromLTWH(-88, 8, 176, 112),
        _stroke
          ..color = ink.withValues(alpha: .55)
          ..strokeWidth = 1,
      );
      _sign.paint(c, Offset(-_sign.width / 2, 12 + (104 - _sign.height) / 2));
      fill(_oval('pushpin', 0, 3, 5.5, 5.5), rust, 2);
      dot(const Offset(-1.6, 1.4), 1.5, const Color(0xFFE59A7E));
    });
  }

  /// A small plant, somehow still employed.
  void _plant() {
    for (var i = 0; i < 7; i++) {
      final a = -.95 + i * .32 + .035 * math.sin(t * 1.1 + i);
      final len = .7 + (i * 37 % 5) / 10;
      at(246, 218, a, () {
        c.scale(len);
        fill(
          _cut(
            'leaf',
            () => Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(13, -26, 0, -58)
              ..quadraticBezierTo(-13, -26, 0, 0)
              ..close(),
          ),
          i.isEven ? const Color(0xFF5D8360) : const Color(0xFF466A4C),
          2,
        );
      });
    }
    card(
      _poly('pot', [226, 214, 266, 214, 260, 250, 232, 250]),
      const Color(0xFFB9704E),
      const Color(0xFFE0A587),
      3,
    );
    fill(_box('pot-rim', 222, 210, 48, 8), const Color(0xFFA35F40), 2);
  }

  /// Gary's monitor overflowed some time ago.
  void _stickies() {
    const notes = [
      (232.0, 92.0, .08, _mustard),
      (262.0, 100.0, -.12, Color(0xFFF2B8A0)),
      (240.0, 124.0, -.05, Color(0xFFF3E28A)),
      (270.0, 130.0, .14, _mustard),
    ];
    for (var i = 0; i < notes.length; i++) {
      final (x, y, a, col) = notes[i];
      final flutter = i == 3 ? .06 * math.sin(t * 2.6) : 0.0;
      at(x, y, a + flutter, () {
        fill(_box('sticky$i', -12, 0, 24, 22), col, 2);
        for (var l = 0; l < 3; l++) {
          seg(
            Offset(-8, 6.0 + l * 5),
            Offset(4.0 - l * 3, 6.0 + l * 5),
            ink.withValues(alpha: .6),
            1,
          );
        }
      });
    }
  }

  /// A filing cabinet with one drawer that will not quite close.
  void _cabinet() {
    const metal = Color(0xFF8E9B84);
    for (final (i, col, lean) in [
      (0, rust, -.06),
      (1, _forest, .0),
      (2, _mustard, .05),
    ]) {
      at(232.0 + i * 15, 112, lean, () {
        fill(_box('binder$i', 0, -36, 13, 36), col, 2);
        fill(_box('binder-label$i', 3, -28, 7, 10), cream, 0);
      });
    }
    card(_box('cabinet', 222, 112, 72, 140), metal, const Color(0xFFB8C3AE));
    for (var d = 0; d < 3; d++) {
      final y = 120.0 + d * 42;
      final ajar = d == 1 ? 3.0 : 0.0;
      if (d == 1) {
        for (var s = 0; s < 3; s++) {
          fill(_box('papers$s', 232.0 + s * 14, y - 6 + s, 12, 10), cream, 1);
        }
      }
      fill(
        _box('drawer$d', 228 - ajar, y + ajar, 60, 36),
        _shade(metal, .06),
        2,
      );
      fill(_box('pull$d', 249 - ajar, y + 10 + ajar, 18, 5), ink, 1);
      fill(_box('tag$d', 251 - ajar, y + 20 + ajar, 14, 8), cream, 0);
    }
  }

  @override
  bool shouldRepaint(_RoomPainter old) => old.npc != npc || old.sign != sign;
}

// ----------------------------------------------------------------- desks

class _DeskPainter extends _Cutout {
  _DeskPainter(super.clock, this.npc);

  final String npc;

  late final TextPainter _welcome = label(
    'WELCOME*',
    size: 13,
    color: cream,
    spacing: 2,
  );
  late final TextPainter _terms = label(
    '*CONDITIONS APPLY',
    size: 6,
    color: cream,
    weight: FontWeight.w600,
  );
  late final TextPainter _screen = label(
    'TICKET #4812\nPRIORITY: LOW\nOPEN SINCE 2019',
    size: 9,
    color: const Color(0xFFE4EFD9),
    weight: FontWeight.w700,
    family: 'monospace',
  );

  double get t => clock.t + _offset(npc);

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(size.width / 600, size.height / 293);
    switch (npc) {
      case 'gary':
        _itDesk();
      case 'judy':
        _ledgerDesk();
      default:
        _reception();
    }
    c.restore();
  }

  void _reception() {
    fill(
      _poly('reception-top', [262, 204, 604, 198, 604, 214, 256, 218]),
      const Color(0xFFE9DFC6),
      3,
    );
    card(
      _cut(
        'reception',
        () => Path()
          ..moveTo(258, 216)
          ..lineTo(604, 211)
          ..lineTo(604, 297)
          ..lineTo(274, 297)
          ..quadraticBezierTo(250, 252, 258, 216)
          ..close(),
      ),
      _forest,
      _forestEdge,
      5,
    );
    fill(_box('reception-trim', 270, 270, 334, 6), _shade(_forest, .2), 0);
    card(
      _box('welcome-plate', 318, 228, 132, 32),
      rust,
      const Color(0xFFD88A6E),
      3,
    );
    _welcome.paint(c, Offset(384 - _welcome.width / 2, 231));
    _terms.paint(c, Offset(384 - _terms.width / 2, 249));
    pin(const Offset(324, 234));
    pin(const Offset(444, 234));

    // The bell, which nobody has been brave enough to ring.
    fill(_box('bell-base', 488, 194, 30, 5), ink, 2);
    fill(
      _cut(
        'bell',
        () => Path()
          ..moveTo(490, 195)
          ..quadraticBezierTo(491, 178, 503, 177)
          ..quadraticBezierTo(515, 178, 516, 195)
          ..close(),
      ),
      _pinGold,
      2,
    );
    fill(_box('bell-knob', 501, 172, 4, 6), ink, 1);

    // The visitor log, leaning on its stand.
    at(552, 199, .08, () {
      card(_box('log', -22, -40, 44, 40), _kraft, _kraftEdge, 3);
      fill(_box('log-sheet', -17, -33, 34, 30), cream, 1);
      fill(_box('log-clip', -8, -43, 16, 6), const Color(0xFF9CA29A), 1);
      for (var l = 0; l < 4; l++) {
        seg(
          Offset(-13, -26.0 + l * 6),
          Offset(13, -26.0 + l * 6),
          ink.withValues(alpha: .35),
          .8,
        );
      }
    });
  }

  void _desk(Color face) {
    fill(
      _poly('desk-top', [-4, 238, 604, 233, 604, 246, -4, 250]),
      _kraftTop,
      3,
    );
    card(
      _cut(
        'desk',
        () => Path()
          ..moveTo(-4, 247)
          ..lineTo(604, 243)
          ..lineTo(604, 297)
          ..lineTo(-4, 297)
          ..close(),
      ),
      face,
      _kraftEdge,
      4,
    );
    // Corrugation flecks, so it reads as card and not wood.
    for (var j = 0; j < 36; j++) {
      c.drawRect(
        Rect.fromLTWH(11.0 + j * 83 % 585, 256.0 + j * 7 % 34, 4, 1.4),
        _fill..color = _shade(face, .08),
      );
    }
  }

  void _itDesk() {
    _desk(_kraft);
    // Monitor.
    fill(
      _poly('monitor-stand', [118, 238, 150, 238, 142, 226, 126, 226]),
      _charcoal,
      2,
    );
    card(_box('monitor', 40, 150, 188, 78), _charcoal, _charcoalEdge, 4);
    c.drawRect(
      const Rect.fromLTWH(50, 158, 168, 62),
      _fill..color = const Color(0xFF5F806E),
    );
    _screen.paint(c, const Offset(58, 162));
    if ((t * 2).floor().isEven) {
      c.drawRect(
        const Rect.fromLTWH(58, 207, 6, 9),
        _fill..color = const Color(0xFFE4EFD9),
      );
    }
    // Keyboard.
    fill(
      _poly('keyboard', [298, 240, 422, 237, 426, 246, 294, 249]),
      const Color(0xFFE7E1CF),
      2,
    );
    for (var k = 0; k < 9; k++) {
      c.drawRect(
        Rect.fromLTWH(304.0 + k * 13, 241, 9, 2.5),
        _fill..color = const Color(0xFFB9B3A0),
      );
    }
    // The server, blinking at its own pace.
    card(_box('server', 520, 156, 58, 82), _charcoal, _charcoalEdge, 4);
    for (var i = 0; i < 4; i++) {
      final off = ((t * 3).floor() + i * 7) % 5 == 0;
      dot(
        Offset(532, 170.0 + i * 12),
        2.6,
        off
            ? const Color(0xFF46564F)
            : i == 2
            ? const Color(0xFFE38A63)
            : const Color(0xFF9ED68F),
      );
      seg(
        Offset(542, 170.0 + i * 12),
        Offset(568, 170.0 + i * 12),
        const Color(0xFF26332E),
        2,
      );
    }
  }

  void _ledgerDesk() {
    _desk(const Color(0xFFB2875D));
    // Paperwork, in the towers it has chosen for itself.
    for (final (i, x, n) in [(0, 64.0, 9), (1, 108.0, 16), (2, 154.0, 6)]) {
      for (var k = 0; k < n; k++) {
        fill(
          _box('sheet$i-$k', x + (k * 7 % 5) - 2, 232.0 - k * 5, 44, 5),
          k.isEven ? cream : const Color(0xFFEDE4CC),
          1.2,
        );
      }
    }
    at(132, 152, -.1 + .05 * math.sin(t * 2.2), () {
      fill(_box('urgent', -11, -10, 22, 18), const Color(0xFFF2B8A0), 1.5);
    });

    // The form under Judy's stamp.
    final s = _stamp(t);
    fill(_poly('form', [372, 241, 432, 238, 438, 247, 366, 250]), cream, 1.5);
    if (s.marked) {
      fill(
        _poly('stamp-mark', [389, 243, 411, 242, 413, 246, 387, 247]),
        rust,
        0,
      );
    }
    if (s.down > .9) {
      for (final (dx, dy) in [(-30.0, -2.0), (34.0, -2.0)]) {
        seg(
          Offset(400 + dx, 236 + dy),
          Offset(400 + dx * 1.4, 230 + dy),
          ink,
          1.6,
        );
      }
    }

    // Desk lamp.
    fill(_oval('lamp-pool', 545, 239, 34, 4), const Color(0xFFE9D9B0), 0);
    fill(_box('lamp-base', 532, 232, 28, 6), _forest, 2);
    seg(const Offset(546, 233), const Offset(530, 196), _forest, 4);
    seg(const Offset(530, 196), const Offset(552, 168), _forest, 4);
    pin(const Offset(530, 196));
    fill(
      _poly('lamp-shade', [540, 160, 566, 172, 562, 186, 534, 170]),
      _forest,
      3,
    );
  }

  @override
  bool shouldRepaint(_DeskPainter old) => old.npc != npc;
}

// ---------------------------------------------------------------- puppet

class _PuppetPainter extends _Cutout {
  _PuppetPainter(
    super.clock,
    this.npc,
    this.expression, {
    this.portraitOnly = false,
    this.day = 1,
  });

  final String npc;
  final EmployeeExpression expression;
  final bool portraitOnly;
  final int day;

  late final TextPainter _no = label('NO.', size: 9, spacing: .4);

  double get t => clock.t + _offset(npc);

  Color get skin => switch (npc) {
    'marlene' => const Color(0xFFAE7656),
    'judy' => const Color(0xFFDDB094),
    _ => const Color(0xFFE0B596),
  };
  Color get hair => switch (npc) {
    'marlene' => const Color(0xFF2E2622),
    'judy' => const Color(0xFFDAD7CB),
    _ => const Color(0xFF5B4A3A),
  };
  Color get brow => npc == 'judy' ? const Color(0xFF8F8A7D) : hair;

  /// Nobody wears the same thing two days running. One colour per weekday,
  /// cycling after Friday; each set suits its wearer and reads against
  /// their wall.
  Color get shirt => outfit(npc, day);

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    c.clipRect(Offset.zero & size);
    if (portraitOnly) {
      c.scale(size.width / 180, size.height / 240);
      c.translate(90, -16);
    } else {
      c.scale(size.width / 600, size.height / 293);
      c.translate(366, 0);
    }
    _puppet();
    c.restore();
  }

  void _puppet() {
    final e = expression;
    final since = clock.t - clock.reactAt;
    final pop = since >= 0 && since < 1.2
        ? math.exp(-since * 5) * math.sin(since * 16)
        : 0.0;
    final breathe = .5 + .5 * math.sin(t * 2.2);
    final lean =
        .008 * math.sin(t * .7) +
        (e == EmployeeExpression.skeptical ? -.03 : 0) +
        (e == EmployeeExpression.skeptical ? -.05 : .02) * pop;
    final hop = e == EmployeeExpression.amused ? -9 * pop : -2 * pop;

    c.save();
    c.translate(0, hop - 1.4 * breathe);
    pivot(0, 300, lean, () {
      _backHair();
      _body();
      pivot(0, 152, _headTilt(pop), _head);
      _arms();
    });
    c.restore();
  }

  double _headTilt(double pop) {
    var tilt = .025 * math.sin(t * 1.3);
    switch (expression) {
      case EmployeeExpression.amused:
        tilt += .045 + .06 * pop;
      case EmployeeExpression.skeptical:
        tilt -= .07 + .05 * pop;
      case EmployeeExpression.neutral:
        break;
    }
    if (npc == 'gary') tilt -= .07 * _sip();
    if (npc == 'judy') tilt += .05 * _stamp(t).down;
    return tilt;
  }

  double _sip() {
    final p = t % 7.4;
    return _ease(0, .6, p) * (1 - _ease(1.6, 2.2, p));
  }

  // ------------------------------------------------------------- body

  void _backHair() {
    switch (npc) {
      case 'marlene':
        fill(_oval('m-puff', 4, 60, 52, 44), hair, 4);
        fill(_oval('m-side-l', -38, 98, 17, 32), hair, 3);
        fill(_oval('m-side-r', 44, 98, 17, 32), hair, 3);
      case 'judy':
        fill(_round('j-bob', -51, 46, 104, 100, 44), hair, 4);
    }
  }

  void _body() {
    final torso = _cut(
      'torso',
      () => Path()
        ..moveTo(-80, 302)
        ..lineTo(-72, 190)
        ..quadraticBezierTo(-64, 160, -30, 156)
        ..lineTo(30, 156)
        ..quadraticBezierTo(64, 160, 72, 190)
        ..lineTo(80, 302)
        ..close(),
    );
    fill(_box('neck', -13, 124, 26, 46), _shade(skin, .14), 0);
    fill(torso, shirt, 4);

    switch (npc) {
      case 'marlene':
        fill(_poly('m-blouse', [-24, 157, 24, 157, 0, 204]), cream, 1.5);
        fill(_box('neck-front', -13, 124, 26, 40), _shade(skin, .14), 0);
        fill(_poly('m-collar-l', [-24, 156, -2, 160, -14, 178]), cream, 1.5);
        fill(_poly('m-collar-r', [24, 156, 2, 160, 14, 178]), cream, 1.5);
        for (var b = 0; b < 3; b++) {
          dot(Offset(0, 214.0 + b * 18), 2.6, _pinGold);
        }
        // Visitor badge, issued to herself.
        fill(_box('m-badge', -54, 202, 26, 17), cream, 2);
        c.drawRect(const Rect.fromLTWH(-54, 202, 26, 5), _fill..color = rust);
      case 'judy':
        fill(_poly('j-blouse', [-30, 157, 30, 157, 0, 198]), cream, 1.5);
        fill(_box('neck-front', -13, 124, 26, 40), _shade(skin, .14), 0);
        for (var p = 0; p < 9; p++) {
          final a = (p - 4) * .2;
          dot(
            Offset(30 * math.sin(a), 162 + 22 * math.cos(a)),
            3.1,
            const Color(0xFFF7F1E3),
          );
        }
        // Glasses chain, looping from both temples.
        for (var d = 0; d < 16; d++) {
          final u = d / 15;
          final x = (1 - u) * (1 - u) * -34 + 2 * u * (1 - u) * 0 + u * u * 36;
          final y =
              (1 - u) * (1 - u) * 108 + 2 * u * (1 - u) * 248 + u * u * 108;
          dot(Offset(x, y), 1.2, _pinGold);
        }
      default:
        fill(_box('neck-front', -13, 124, 26, 38), _shade(skin, .14), 0);
        fill(
          _poly('g-collar-l', [-26, 154, 0, 166, -8, 182, -30, 168]),
          _shade(shirt, .1),
          1.5,
        );
        fill(
          _poly('g-collar-r', [26, 154, 0, 166, 8, 182, 30, 168]),
          _shade(shirt, .1),
          1.5,
        );
        seg(const Offset(-16, 162), const Offset(-3, 210), rust, 3);
        seg(const Offset(16, 162), const Offset(3, 210), rust, 3);
        fill(_box('g-badge', -12, 208, 24, 30), cream, 2);
        c.drawRect(
          const Rect.fromLTWH(-7, 213, 14, 12),
          _fill..color = _shade(sage, .2),
        );
        fill(_box('g-pocket', 28, 196, 22, 18), _shade(shirt, .08), 1);
        fill(_box('g-pen', 34, 186, 4, 13), rust, 1);
    }
  }

  // ------------------------------------------------------------- head

  void _head() {
    final e = expression;
    fill(_oval('ear-l', -40, 108, 8, 13), skin, 2);
    fill(_oval('ear-r', 41, 108, 8, 13), skin, 2);
    fill(
      _round('head-$npc', -39, 54, 80, 100, npc == 'gary' ? 26 : 34),
      skin,
      3,
    );
    fill(
      _cut(
        'nose',
        () => Path()
          ..moveTo(2, 104)
          ..quadraticBezierTo(-7, 120, 1, 122)
          ..quadraticBezierTo(9, 122, 7, 115)
          ..close(),
      ),
      _shade(skin, .14),
      1.4,
    );

    if (e == EmployeeExpression.amused) {
      for (final x in [-26.0, 29.0]) {
        c.drawOval(
          Rect.fromCenter(center: Offset(x, 121), width: 14, height: 8),
          _fill..color = Color.lerp(skin, rust, .3)!,
        );
      }
    }

    // Eyes: whites, pupils that wander, and a blink every few seconds.
    final blink = t % 3.9 < .13;
    final glance = math.sin(t * .6) > .55;
    final sip = npc == 'gary' ? _sip() : 0.0;
    final gaze = e == EmployeeExpression.skeptical
        ? const Offset(2.6, 0)
        : glance
        ? const Offset(-2.2, .6)
        : const Offset(0, .4);
    for (final x in [-17.0, 19.0]) {
      final eye = Offset(x, 103);
      if (e == EmployeeExpression.amused || sip > .8) {
        line(
          Path()
            ..moveTo(x - 7, 105)
            ..quadraticBezierTo(x, 97, x + 7, 105),
          ink,
          2.6,
        );
      } else if (blink) {
        seg(eye - const Offset(7, 0), eye + const Offset(7, 0), ink, 2.4);
      } else {
        c.drawOval(
          Rect.fromCenter(center: eye, width: 16, height: 12),
          _fill..color = cream,
        );
        dot(eye + gaze, 3.3, ink);
      }
    }

    // Brows: strips of paper, angled by mood.
    final (lY, lA, rY, rA) = switch (e) {
      EmployeeExpression.amused => (83.0, -.14, 83.0, .14),
      EmployeeExpression.skeptical => (79.0, -.22, 91.0, .16),
      EmployeeExpression.neutral => (88.0, .05, 88.0, -.05),
    };
    at(
      -17,
      lY,
      lA,
      () => fill(_round('brow-l', -10, -2.5, 20, 5, 2.5), brow, 1),
    );
    at(
      19,
      rY,
      rA,
      () => fill(_round('brow-r', -10, -2.5, 20, 5, 2.5), brow, 1),
    );

    switch (npc) {
      case 'gary':
        for (final x in [-17.0, 19.0]) {
          c.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(x, 103), width: 28, height: 20),
              const Radius.circular(3),
            ),
            _stroke
              ..color = ink
              ..strokeWidth = 2.6,
          );
        }
        seg(const Offset(-3, 101), const Offset(5, 101), ink, 2.4);
      case 'judy':
        const frame = Color(0xFF7A4E3A);
        for (final x in [-17.0, 19.0]) {
          c.drawCircle(
            Offset(x, 104),
            12.5,
            _stroke
              ..color = frame
              ..strokeWidth = 2.4,
          );
        }
        seg(const Offset(-4.5, 102), const Offset(6.5, 102), frame, 2.2);
    }

    // Mouth.
    switch (e) {
      case EmployeeExpression.amused:
        fill(
          _cut(
            'smile',
            () => Path()
              ..moveTo(-12, 128)
              ..quadraticBezierTo(2, 147, 17, 128)
              ..close(),
          ),
          _mouth,
          1,
        );
        c.drawRect(const Rect.fromLTWH(-6, 128, 17, 3), _fill..color = cream);
      case EmployeeExpression.skeptical:
        at(
          7,
          134,
          .2,
          () => fill(_round('smirk', -9, -1.6, 18, 3.4, 1.7), _mouth, 0),
        );
      case EmployeeExpression.neutral:
        at(
          2,
          133,
          0,
          () => fill(_round('flat', -8, -1.6, 16, 3.4, 1.7), _mouth, 0),
        );
    }

    _frontHair();
  }

  void _frontHair() {
    switch (npc) {
      case 'marlene':
        fill(
          _cut(
            'm-fringe',
            () => Path()
              ..moveTo(-41, 96)
              ..quadraticBezierTo(-44, 50, 2, 46)
              ..quadraticBezierTo(48, 48, 43, 96)
              ..quadraticBezierTo(36, 70, 6, 68)
              ..quadraticBezierTo(-26, 70, -41, 96)
              ..close(),
          ),
          hair,
          2,
        );
        // Headset: band, earpiece, and a microphone for every occasion.
        line(
          Path()
            ..moveTo(-45, 106)
            ..quadraticBezierTo(0, -2, 47, 106),
          const Color(0xFF1C1C1C),
          4,
        );
        fill(_oval('earpiece', -44, 108, 8, 11), const Color(0xFF1C1C1C), 2);
        line(
          Path()
            ..moveTo(-42, 116)
            ..quadraticBezierTo(-36, 136, -14, 134),
          const Color(0xFF1C1C1C),
          2.6,
        );
        dot(const Offset(-13, 134), 3.4, rust);
        c.drawCircle(
          const Offset(43, 126),
          5,
          _stroke
            ..color = _pinGold
            ..strokeWidth = 2,
        );
      case 'judy':
        fill(
          _cut(
            'j-fringe',
            () => Path()
              ..moveTo(-45, 102)
              ..quadraticBezierTo(-48, 44, 4, 42)
              ..quadraticBezierTo(54, 44, 47, 102)
              ..quadraticBezierTo(42, 74, 26, 68)
              ..quadraticBezierTo(4, 80, -26, 70)
              ..quadraticBezierTo(-40, 78, -45, 102)
              ..close(),
          ),
          hair,
          2,
        );
      default:
        fill(
          _poly('g-side-l', [-41, 100, -39, 74, -27, 68, -31, 92]),
          hair,
          1.5,
        );
        fill(_poly('g-side-r', [42, 100, 40, 74, 28, 68, 32, 92]), hair, 1.5);
        // One surviving tuft, which bounces.
        at(2, 57, .18 * math.sin(t * 3), () {
          fill(
            _cut(
              'g-tuft',
              () => Path()
                ..moveTo(-5, 1)
                ..quadraticBezierTo(-2, -16, 10, -12)
                ..quadraticBezierTo(2, -8, 5, 1)
                ..close(),
            ),
            hair,
            1,
          );
        });
    }
  }

  // ------------------------------------------------------------- arms

  /// One limb of card from [a] to [b], pinned at [a].
  void limb(Offset a, Offset b, double w, Color col) {
    final d = b - a;
    at(a.dx, a.dy, math.atan2(d.dy, d.dx), () {
      fill(
        Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(-w / 2, -w / 2, d.distance + w / 2, w / 2),
            Radius.circular(w / 2),
          ),
        ),
        col,
        2.5,
      );
    });
  }

  void arm(
    Offset shoulder,
    Offset elbow,
    Offset hand, [
    void Function()? prop,
    bool propInFront = false,
  ]) {
    // A shade darker than the torso, so each jointed piece reads.
    final sleeve = _shade(shirt, .24);
    limb(shoulder, elbow, 24, sleeve);
    limb(elbow, hand, 20, sleeve);
    if (!propInFront) prop?.call();
    fill(
      Path()..addOval(Rect.fromCenter(center: hand, width: 21, height: 18)),
      skin,
      2,
    );
    if (propInFront) prop?.call();
    pin(shoulder);
    pin(elbow);
  }

  void _arms() {
    const left = Offset(-56, 178), right = Offset(58, 178);
    switch (npc) {
      case 'marlene':
        arm(left, const Offset(-74, 222), const Offset(-32, 198));
        // Pen taps on the desk, in bursts.
        final p = t % 4.6;
        final tap = p < 1.4 ? math.max(0.0, math.sin(p * math.pi / .18)) : 0.0;
        const hand = Offset(42, 180);
        arm(right, const Offset(80, 206), hand, () {
          at(hand.dx, hand.dy, 2.15 - .28 * tap, () {
            fill(_box('pen', -4, -2, 34, 4), rust, 1.5);
            c.drawRect(const Rect.fromLTWH(-6, -2, 4, 4), _fill..color = cream);
          });
        });
      case 'judy':
        arm(left, const Offset(-72, 230), const Offset(-40, 236));
        final s = _stamp(t);
        final elbow = Offset.lerp(
          const Offset(74, 226),
          const Offset(80, 196),
          s.up,
        )!;
        arm(right, elbow, s.hand, () {
          at(s.hand.dx, s.hand.dy, 0, () {
            fill(_box('stamp-neck', -4, -10, 8, 16), ink, 1);
            fill(_oval('stamp-knob', 0, -12, 7, 7), ink, 2);
            card(
              _box('stamp-base', -14, 4, 28, 10),
              rust,
              const Color(0xFFD88A6E),
              2,
            );
          });
        });
      default:
        arm(left, const Offset(-70, 232), const Offset(-36, 238));
        final s = _sip();
        final hand = Offset.lerp(
          const Offset(46, 214),
          const Offset(22, 150),
          s,
        )!;
        final elbow = Offset.lerp(
          const Offset(76, 228),
          const Offset(70, 196),
          s,
        )!;
        arm(right, elbow, hand, () {
          at(hand.dx - 4, hand.dy - 8, -.55 * s, () {
            c.drawArc(
              const Rect.fromLTWH(8, -9, 16, 16),
              -math.pi / 2,
              math.pi,
              false,
              _stroke
                ..color = cream
                ..strokeWidth = 4,
            );
            fill(_box('mug', -14, -16, 28, 32), cream, 2);
            _no.paint(c, Offset(-_no.width / 2, -6));
          });
        }, true);
    }
  }

  @override
  bool shouldRepaint(_PuppetPainter old) =>
      old.npc != npc ||
      old.expression != expression ||
      old.portraitOnly != portraitOnly ||
      old.day != day;
}
