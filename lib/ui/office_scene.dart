import 'dart:math' as math;

import 'package:flutter/foundation.dart';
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
///
/// Dismayed is for the person a good outcome happened to: the colleague who
/// was just volunteered, the manager who was just found out.
enum EmployeeExpression { neutral, amused, skeptical, dismayed }

/// Switches the idle animation off everywhere. Widget tests turn it off so
/// `pumpAndSettle` can settle; reduced-motion settings stop it per scene.
class CutoutMotion {
  CutoutMotion._();

  static final enabled = ValueNotifier<bool>(true);
}

class OfficeScene extends StatelessWidget {
  const OfficeScene({
    super.key,
    required this.scene,
    required this.cast,
    required this.sign,
    this.reaction,
    this.expression,
    this.reactions = const {},
    this.day = 1,
  });

  /// The room: reception, it, accounting, strategy, whiteboard, conference
  /// (Keith's camera off) or conference_call (Keith's camera on).
  final String scene;

  /// Who is in the picture.
  final List<String> cast;
  final String sign;
  final bool? reaction;
  final EmployeeExpression? expression;

  /// Faces for particular people in the picture, over [reaction]. A group
  /// shot needs these: one person's good news can be another's bad news.
  final Map<String, EmployeeExpression> reactions;

  /// The story day, which decides what everyone is wearing.
  final int day;

  @override
  Widget build(BuildContext context) => Semantics(
    label: describeScene(scene, sign),
    image: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: AspectRatio(
        aspectRatio: 2.05,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _CutoutStage(
              scene: scene,
              cast: cast,
              sign: sign,
              day: day,
              reactions: reactions,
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
    label: '${_names[npc] ?? npc}, ${expression.name} expression',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: ColoredBox(
        color: sage,
        child: _CutoutStage(
          scene: _home[npc] ?? 'reception',
          cast: [npc],
          expression: expression,
          day: day,
          portraitOnly: true,
        ),
      ),
    ),
  );
}

const _names = {
  'marlene': 'Marlene',
  'gary': 'Gary',
  'judy': 'Judy',
  'priya': 'Priya',
  'keith': 'Keith',
};

/// Where each coworker is usually found.
const _home = {
  'marlene': 'reception',
  'gary': 'it',
  'judy': 'accounting',
  'priya': 'strategy',
  'keith': 'conference_call',
};

/// What a screen reader hears in place of the picture: everything the art
/// shows that matters, including the jokes.
String describeScene(String scene, String sign) => switch (scene) {
  'it' => 'Gary at his computer. Wall sign: $sign',
  'accounting' => 'Judy behind her accounting desk. Wall sign: $sign',
  'strategy' =>
    'Priya at her desk in Strategy, beside a laminator. Keith’s office door '
        'is shut, with a sticky note on it: AT OFFSITE. Wall sign: $sign',
  'whiteboard' =>
    'Close-up of a whiteboard headed $sign. Food, call with Keith, people: '
        'each crossed out in red. RSVPs: me, Keith (question mark). A sticky '
        'note says HELP. A marker keeps circling the call with Keith.',
  'conference' =>
    'The large conference room. Priya stands at the head of the table; '
        'Marlene, Gary and Judy sit along it, behind a tower of napkins and a '
        'covered tray. On the projector, Keith’s camera is off: just the '
        'letter K. Banner: $sign',
  'conference_call' =>
    'The large conference room. On the projector, Keith’s camera is on, '
        'freezing every few seconds. Behind him is a fern and a sign that '
        'reads PLEASE SIGN IN. PLEASE SIGN OUT. PLEASE. It is the lobby '
        'downstairs. Banner: $sign',
  _ => 'Marlene at reception. Wall sign: $sign',
};

/// Where a puppet stands in a scene, in the 600 × 293 scene space.
typedef _Place = ({
  String npc,
  Offset at,
  double scale,
  Rect? clip,
  bool laggy,
});

/// The projected picture on the conference-room screen.
const _projection = Rect.fromLTWH(36, 44, 190, 114);

List<_Place> _blocking(String scene, List<String> cast) {
  if (scene == 'whiteboard') return const [];
  if (!scene.startsWith('conference')) {
    return [
      if (cast.isNotEmpty)
        (
          npc: cast.first,
          at: const Offset(366, 0),
          scale: 1,
          clip: null,
          laggy: false,
        ),
    ];
  }
  const seats = [372.0, 452.0, 532.0];
  final seated = cast.where((id) => id != 'priya' && id != 'keith').toList();
  return [
    // Keith, on a video call that keeps freezing.
    if (scene == 'conference_call' && cast.contains('keith'))
      (
        npc: 'keith',
        at: const Offset(131, 42),
        scale: .56,
        clip: _projection,
        laggy: true,
      ),
    if (cast.contains('priya'))
      (
        npc: 'priya',
        at: const Offset(290, 44),
        scale: .58,
        clip: null,
        laggy: false,
      ),
    for (var i = 0; i < seated.length && i < seats.length; i++)
      (
        npc: seated[i],
        at: Offset(seats[i], 92),
        scale: .5,
        clip: null,
        laggy: false,
      ),
  ];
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
    required this.scene,
    required this.cast,
    required this.expression,
    this.reactions = const {},
    this.sign = '',
    this.portraitOnly = false,
    this.day = 1,
  });

  final String scene;
  final List<String> cast;
  final String sign;
  final int day;
  final EmployeeExpression expression;
  final Map<String, EmployeeExpression> reactions;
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
    if ((old.expression != widget.expression ||
            !mapEquals(old.reactions, widget.reactions)) &&
        _ticker.isActive) {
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
            CustomPaint(painter: _RoomPainter(_clock, w.scene, w.sign)),
          if (w.portraitOnly)
            CustomPaint(
              painter: _PuppetPainter(
                _clock,
                w.cast.first,
                w.expression,
                day: w.day,
                portraitOnly: true,
              ),
            )
          else
            for (final place in _blocking(w.scene, w.cast))
              CustomPaint(
                painter: _PuppetPainter(
                  _clock,
                  place.npc,
                  // A frozen video feed keeps its face, unless the story
                  // says how this person took it.
                  w.reactions[place.npc] ??
                      (place.laggy ? EmployeeExpression.neutral : w.expression),
                  day: w.day,
                  place: place,
                ),
              ),
          if (!w.portraitOnly)
            CustomPaint(painter: _DeskPainter(_clock, w.scene)),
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
  // Blazers: cranberry, cobalt, persimmon, pine, violet.
  'priya': [
    Color(0xFF9B4A5C),
    Color(0xFF3D6680),
    Color(0xFFC4623C),
    Color(0xFF3F6A55),
    Color(0xFF6B5A8E),
  ],
  // Quarter-zips: slate, heather, navy, olive, oxblood. All of them fleece.
  'keith': [
    Color(0xFF56657A),
    Color(0xFF7C8D9C),
    Color(0xFF2F4A63),
    Color(0xFF6F7A5A),
    Color(0xFF7A4A44),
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
  'priya' => 2.3,
  'keith' => .9,
  _ => 0,
};

/// The coworker whose clock a room keeps, so its props stay in step with
/// the scenes that existed before rooms and people were separate.
String _host(String scene) => switch (scene) {
  'it' => 'gary',
  'accounting' => 'judy',
  'reception' => 'marlene',
  _ => 'priya',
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
  _RoomPainter(super.clock, this.scene, this.sign);

  final String scene;
  final String sign;

  late final TextPainter _sign = label(
    sign,
    size: 14,
    spacing: 1.8,
    width: 156,
  );
  late final TextPainter _banner = label(
    sign,
    size: 9.5,
    spacing: 1.2,
    width: 168,
  );
  late final TextPainter _heading = label(
    sign,
    size: 20,
    color: _forest,
    spacing: 2,
  );
  late final List<TextPainter> _items = [
    for (final item in ['1. FOOD', '2. CALL W/ KEITH', '3. PEOPLE'])
      label(item, size: 15, spacing: 1.2),
  ];
  late final TextPainter _rsvps = label(
    'RSVPs:\nME\nKEITH (?)',
    size: 12,
    color: rust,
    spacing: 1,
  );
  late final TextPainter _help = label('HELP!!\n—P', size: 11, spacing: .6);
  late final TextPainter _keithPlate = label(
    'KEITH · STRATEGY',
    size: 6.5,
    color: cream,
    spacing: .8,
  );
  late final TextPainter _offsite = label('AT\nOFFSITE', size: 6.5);
  late final TextPainter _synergy = label(
    'SYN-\nERGY?',
    size: 9,
    color: _forest,
    spacing: 1,
  );
  late final TextPainter _lobbySign = label(
    'PLEASE SIGN IN.\nPLEASE SIGN OUT.\nPLEASE.',
    size: 4.6,
    spacing: .3,
  );
  late final TextPainter _initial = label(
    'K',
    size: 24,
    color: cream,
    spacing: 0,
  );

  double get t => clock.t + _offset(_host(scene));

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(size.width / 600, size.height / 293);
    switch (scene) {
      case 'whiteboard':
        _whiteboard();
      case 'conference' || 'conference_call':
        _conference(scene == 'conference_call');
      default:
        _room();
    }
    c.restore();
  }

  void _room() {
    _shell(switch (scene) {
      'it' => const Color(0xFFA9BCB5),
      'accounting' => const Color(0xFFDAC9A3),
      'strategy' => const Color(0xFFB9C5CC),
      _ => const Color(0xFFBDCDB6),
    });
    if (scene == 'strategy') {
      _keithsDoor();
    } else {
      _window();
    }
    _clockFace(267, 50);
    _poster();
    switch (scene) {
      case 'it':
        _stickies();
      case 'accounting':
        _cabinet();
      case 'strategy':
        _easel();
      default:
        _plant();
    }
  }

  /// Walls, dado rail, drop ceiling and carpet: every room has them.
  void _shell(Color wall) {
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
        scene == 'it' && ((k > 6.5 && k < 6.65) || (k > 6.8 && k < 6.9));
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
  void _clockFace(double x, double y, [double scale = 1]) {
    at(x, y, 0, () {
      c.scale(scale);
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

  /// Keith's office, which has a door, which is shut.
  void _keithsDoor() {
    card(
      _box('k-door', 468, 34, 116, 216),
      const Color(0xFFB98D60),
      const Color(0xFFDDBB91),
      4,
    );
    fill(_box('k-glass', 482, 50, 88, 104), const Color(0xFFDCE6E4), 2);
    for (var i = 0; i < 10; i++) {
      seg(
        Offset(486, 56.0 + i * 10),
        Offset(566, 56.0 + i * 10),
        const Color(0xFFB9C6C3),
        2,
      );
    }
    fill(_box('k-plate', 490, 164, 72, 16), _charcoal, 2);
    _keithPlate.paint(c, Offset(526 - _keithPlate.width / 2, 167));
    fill(_round('k-handle', 552, 198, 20, 6, 3), _pinGold, 2);
    at(526, 92, -.08 + .03 * math.sin(t * 1.7), () {
      fill(_box('k-note', -18, -14, 36, 30), _mustard, 2);
      _offsite.paint(c, Offset(-_offsite.width / 2, -9));
    });
  }

  /// A flip chart, on which somebody has asked the big question.
  void _easel() {
    const leg = Color(0xFF8C6A45);
    seg(const Offset(236, 250), const Offset(258, 112), leg, 4);
    seg(const Offset(280, 250), const Offset(258, 112), leg, 4);
    seg(const Offset(258, 250), const Offset(258, 120), leg, 3);
    fill(_box('easel-pad', 226, 104, 64, 84), cream, 3);
    fill(_box('easel-bar', 222, 99, 72, 7), _charcoal, 2);
    _synergy.paint(c, Offset(258 - _synergy.width / 2, 132));
    c.drawOval(
      Rect.fromCenter(center: const Offset(258, 146), width: 52, height: 38),
      _stroke
        ..color = rust
        ..strokeWidth = 1.6,
    );
    for (final (dx, dy) in [(-24.0, -24.0), (25.0, -22.0), (22.0, 26.0)]) {
      seg(
        Offset(258 + dx * .9, 146 + dy * .7),
        Offset(258 + dx * 1.2, 146 + dy),
        rust,
        1.4,
      );
    }
  }

  /// The large conference room: a projector screen, bunting, and a clock
  /// that still says 11:58 although it is now lunch.
  void _conference(bool cameraOn) {
    _shell(const Color(0xFFC9C3B2));
    _clockFace(568, 56, .78);

    // The pull-down screen, and what is projected on it.
    fill(_box('scr-case', 22, 24, 220, 9), _charcoal, 3);
    fill(_box('scr', 28, 32, 208, 136), const Color(0xFFF7F4EA), 3);
    fill(_box('scr-bar', 26, 166, 212, 5), _charcoal, 2);
    seg(const Offset(132, 171), const Offset(132, 184), ink, 1);
    dot(const Offset(132, 186), 2.6, rust);
    c.drawRect(_projection, _fill..color = const Color(0xFF2E3A36));
    if (cameraOn) {
      // Keith's background, which is the lobby, downstairs.
      c.save();
      c.clipRect(_projection);
      const lobby = Color(0xFFBDCDB6);
      c.drawRect(_projection, _fill..color = lobby);
      for (var x = 40.0; x < 226; x += 24) {
        c.drawRect(
          Rect.fromLTWH(x, 44, 10, 74),
          _fill..color = Color.lerp(lobby, cream, .16)!,
        );
      }
      c.drawRect(
        const Rect.fromLTWH(36, 118, 190, 40),
        _fill..color = _shade(lobby, .1),
      );
      at(72, 56, -.02, () {
        fill(_box('lobby-sign', -24, 0, 48, 30), cream, 1.5);
        _lobbySign.paint(c, Offset(-_lobbySign.width / 2, 5));
      });
      for (var i = 0; i < 6; i++) {
        at(206, 150, -.9 + i * .36, () {
          c.scale(.42);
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
      fill(_box('lobby-pot', 198, 148, 16, 12), const Color(0xFFB9704E), 1);
      c.restore();
    } else {
      fill(_oval('k-tile', 131, 96, 24, 24), _forest, 0);
      _initial.paint(
        c,
        Offset(131 - _initial.width / 2, 96 - _initial.height / 2),
      );
    }

    // Bunting, and the banner Priya made.
    line(
      Path()
        ..moveTo(256, 22)
        ..quadraticBezierTo(398, 42, 540, 22),
      ink.withValues(alpha: .5),
      1,
    );
    const colours = [_mustard, rust, cream, _forest];
    for (var i = 0; i < 12; i++) {
      final u = (i + .5) / 12;
      final x = 256 + 284 * u;
      final y = 22 + 40 * u * (1 - u);
      at(x, y, .06 * math.sin(t * 1.6 + i), () {
        fill(_poly('flag$i', [-8, 0, 8, 0, 0, 15]), colours[i % 4], 1.5);
      });
    }
    seg(
      const Offset(344, 46),
      const Offset(340, 32),
      ink.withValues(alpha: .5),
      1,
    );
    seg(
      const Offset(494, 46),
      const Offset(498, 32),
      ink.withValues(alpha: .5),
      1,
    );
    card(_box('banner', 330, 44, 178, 42), cream, _kraftEdge, 3);
    _banner.paint(
      c,
      Offset(419 - _banner.width / 2, 44 + (42 - _banner.height) / 2),
    );
  }

  /// Priya's luncheon status board, in close-up. A marker keeps circling
  /// the item she would most like someone else to fix.
  void _whiteboard() {
    c.drawRect(
      const Rect.fromLTWH(0, 0, 600, 293),
      _fill..color = const Color(0xFFB9C5CC),
    );
    fill(_box('wb-frame', 20, 14, 560, 248), const Color(0xFFB4BAB6), 4);
    c.drawRect(
      const Rect.fromLTWH(28, 22, 544, 228),
      _fill..color = const Color(0xFFFBFBF6),
    );
    _heading.paint(c, const Offset(52, 36));
    line(
      Path()
        ..moveTo(52, 66)
        ..quadraticBezierTo(
          52 + _heading.width / 2,
          72,
          52 + _heading.width,
          64,
        ),
      _forest,
      2.4,
    );
    for (var i = 0; i < _items.length; i++) {
      final y = 94.0 + i * 46;
      _items[i].paint(c, Offset(60, y));
      final x = 60 + _items[i].width + 16;
      seg(Offset(x, y + 2), Offset(x + 18, y + 20), rust, 3.2);
      seg(Offset(x + 18, y + 2), Offset(x, y + 20), rust, 3.2);
    }
    _rsvps.paint(c, const Offset(404, 96));
    at(478, 190, -.1, () {
      fill(_box('wb-sticky', -32, -24, 64, 52), const Color(0xFFF2B8A0), 2);
      _help.paint(c, Offset(-_help.width / 2, -14));
    });
    dot(const Offset(478, 168), 4.5, rust);

    // Marker tray, with the markers that still work.
    fill(_box('wb-tray', 20, 252, 560, 10), const Color(0xFF9DA39F), 2);
    fill(_round('mk1', 90, 244, 42, 8, 3), _forest, 1);
    fill(_round('mk2', 150, 245, 42, 8, 3), ink, 1);

    // The circle, being drawn, again.
    final item = _items[1];
    final ring = _cut(
      'wb-ring',
      () => Path()..addOval(Rect.fromLTWH(46, 128, item.width + 70, 40)),
      amp: 1.4,
    );
    final p = t % 5.2;
    final drawn = _ease(.2, 2.4, p);
    if (p < 4.6 && drawn > 0) {
      final metric = ring.computeMetrics().first;
      line(metric.extractPath(0, metric.length * drawn), rust, 2.6);
      final tip = metric.getTangentForOffset(metric.length * drawn)!;
      // Held from outside the ring, so the item itself stays readable.
      final out = tip.position - ring.getBounds().center;
      final lean = math.atan2(out.dy * 3, out.dx) + math.pi / 2;
      at(tip.position.dx, tip.position.dy, lean, () {
        fill(_round('mk-live', -4, -34, 8, 30, 3), rust, 2);
        fill(_box('mk-tip', -2, -6, 4, 6), ink, 0);
        fill(_oval('mk-hand', 0, -30, 11, 10), const Color(0xFFC99067), 2);
      });
    }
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
  bool shouldRepaint(_RoomPainter old) =>
      old.scene != scene || old.sign != sign;
}

// ----------------------------------------------------------------- desks

class _DeskPainter extends _Cutout {
  _DeskPainter(super.clock, this.scene);

  final String scene;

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
  late final TextPainter _plate = label(
    'PRIYA · STRATEGY (ACTING)',
    size: 5.6,
    spacing: .5,
  );
  late final TextPainter _caller = label(
    'Keith · Strategy',
    size: 6.5,
    color: cream,
    weight: FontWeight.w700,
    spacing: .3,
  );
  late final TextPainter _cameraOff = label(
    'Keith · camera off',
    size: 6.5,
    color: cream,
    weight: FontWeight.w700,
    spacing: .3,
  );

  double get t => clock.t + _offset(_host(scene));

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(size.width / 600, size.height / 293);
    switch (scene) {
      case 'it':
        _itDesk();
      case 'accounting':
        _ledgerDesk();
      case 'strategy':
        _strategyDesk();
      case 'conference' || 'conference_call':
        _conferenceTable(scene == 'conference_call');
      case 'whiteboard':
        break;
      default:
        _reception();
    }
    c.restore();
  }

  /// Priya's desk, and the laminator, which is always warm.
  void _strategyDesk() {
    _desk(const Color(0xFFC2A070));
    card(_box('laminator', 64, 206, 108, 34), _charcoal, _charcoalEdge, 3);
    seg(
      const Offset(78, 222),
      const Offset(158, 222),
      const Color(0xFF1B2420),
      3,
    );
    dot(
      const Offset(162, 212),
      2.4,
      (t * 1.5).floor().isEven
          ? const Color(0xFF9ED68F)
          : const Color(0xFF46564F),
    );
    // A sheet comes out, slowly, glossy and permanent.
    final p = t % 6.2;
    final out = 34 * _ease(.4, 5, p);
    if (p < 5.6 && out > 1) {
      c.drawRect(
        Rect.fromLTWH(84, 223, 68, out),
        _fill..color = const Color(0xFFF7F4EA),
      );
      c.drawRect(
        Rect.fromLTWH(90, 225, 4, math.max(0, out - 4)),
        _fill..color = Colors.white,
      );
    }
    for (var k = 0; k < 6; k++) {
      fill(
        _box('lam$k', 438.0 + (k * 5 % 4), 232.0 - k * 3, 58, 12),
        const Color(0xFFF4F1E6),
        1.2,
      );
    }
    card(_box('p-plate', 248, 224, 96, 16), cream, _kraftEdge, 2);
    _plate.paint(c, Offset(296 - _plate.width / 2, 228));
  }

  /// The conference table, laid for lunch. Everyone signed up for napkins.
  void _conferenceTable(bool cameraOn) {
    fill(
      _poly('ct-top', [244, 196, 604, 192, 604, 208, 238, 212]),
      const Color(0xFFD9C29A),
      3,
    );
    card(
      _cut(
        'ct-front',
        () => Path()
          ..moveTo(240, 209)
          ..lineTo(604, 205)
          ..lineTo(604, 297)
          ..lineTo(252, 297)
          ..close(),
      ),
      _kraft,
      _kraftEdge,
      5,
    );
    for (var j = 0; j < 24; j++) {
      c.drawRect(
        Rect.fromLTWH(262.0 + j * 83 % 330, 222.0 + j * 7 % 60, 4, 1.4),
        _fill..color = _shade(_kraft, .08),
      );
    }
    // The napkin tower.
    at(416, 198, .02 * math.sin(t * .8), () {
      for (var k = 0; k < 13; k++) {
        fill(
          _box('nap$k', -13.0 + (k * 3 % 5) - 2, -(k + 1) * 4.2, 26, 4.2),
          k.isEven ? const Color(0xFFFFFDF4) : const Color(0xFFF1EAD8),
          1,
        );
      }
    });
    // A covered tray, contents unknown.
    fill(_box('tray', 464, 194, 72, 5), const Color(0xFF9DA39F), 2);
    fill(
      _cut(
        'dome',
        () => Path()
          ..moveTo(470, 196)
          ..quadraticBezierTo(472, 166, 500, 165)
          ..quadraticBezierTo(528, 166, 530, 196)
          ..close(),
      ),
      const Color(0xFFC9CDC6),
      3,
    );
    dot(const Offset(500, 163), 3.6, _charcoal);
    // The conference phone, and two cups.
    fill(
      _poly('spider', [312, 200, 352, 199, 342, 189, 322, 189]),
      _charcoal,
      2,
    );
    dot(const Offset(332, 195), 2, const Color(0xFF9ED68F));
    for (final x in [350.0, 566.0]) {
      fill(
        _poly('cup$x', [x - 7, 184, x + 7, 184, x + 5, 198, x - 5, 198]),
        cream,
        1.5,
      );
    }

    // The call's own labels, over the projected picture.
    final name = cameraOn ? _caller : _cameraOff;
    c.drawRect(
      Rect.fromLTWH(40, 145, name.width + 10, 10),
      _fill..color = const Color(0xFF1B2420),
    );
    name.paint(c, const Offset(45, 145.5));
    if (cameraOn) {
      // One bar of signal, on a good day.
      for (var b = 0; b < 3; b++) {
        c.drawRect(
          Rect.fromLTWH(206.0 + b * 5, 56.0 - b * 3, 3, 4.0 + b * 3),
          _fill..color = b == 0 ? _mustard : const Color(0x991B2420),
        );
      }
    }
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
  bool shouldRepaint(_DeskPainter old) => old.scene != scene;
}

// ---------------------------------------------------------------- puppet

class _PuppetPainter extends _Cutout {
  _PuppetPainter(
    super.clock,
    this.npc,
    this.expression, {
    this.portraitOnly = false,
    this.day = 1,
    this.place,
  });

  final String npc;
  final EmployeeExpression expression;
  final bool portraitOnly;
  final int day;

  /// Where this puppet stands in the scene; only a portrait has none.
  final _Place? place;

  late final TextPainter _no = label('NO.', size: 9, spacing: .4);

  /// A laggy video call moves only every so often, in jumps.
  double get t {
    final now = clock.t + _offset(npc);
    return place?.laggy == true ? (now / 1.7).floor() * 1.7 : now;
  }

  Color get skin => switch (npc) {
    'marlene' => const Color(0xFFAE7656),
    'judy' => const Color(0xFFDDB094),
    'priya' => const Color(0xFFC99067),
    'keith' => const Color(0xFFEBC0A4),
    _ => const Color(0xFFE0B596),
  };
  Color get hair => switch (npc) {
    'marlene' => const Color(0xFF2E2622),
    'judy' => const Color(0xFFDAD7CB),
    'priya' => const Color(0xFF231B18),
    'keith' => const Color(0xFFC79A58),
    _ => const Color(0xFF5B4A3A),
  };
  Color get brow => switch (npc) {
    'judy' => const Color(0xFF8F8A7D),
    'keith' => _shade(hair, .35),
    _ => hair,
  };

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
      final p = place!;
      if (p.clip != null) c.clipRect(p.clip!);
      c.translate(p.at.dx, p.at.dy);
      c.scale(p.scale);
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
    final hop = switch (e) {
      EmployeeExpression.amused => -9 * pop,
      // Sinks, a little.
      EmployeeExpression.dismayed => 3 + 2 * pop,
      _ => -2 * pop,
    };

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
      case EmployeeExpression.dismayed:
        tilt -= .02 + .03 * pop;
      case EmployeeExpression.neutral:
        break;
    }
    if (npc == 'gary') tilt -= .07 * _sip();
    if (npc == 'judy') tilt += .05 * _stamp(t).down;
    return tilt;
  }

  double _sip() {
    // He lowers his mug very slowly. He looks at you. He knows.
    if (expression == EmployeeExpression.dismayed) return 0;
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
      case 'priya':
        // A high bun, with a pencil through it for emergencies.
        fill(_oval('p-bun', 6, 38, 25, 21), hair, 3);
        seg(const Offset(-22, 30), const Offset(34, 48), _mustard, 4);
        seg(const Offset(34, 48), const Offset(40, 50), _shade(skin, .3), 3);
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
      case 'gary':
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
      case 'priya':
        fill(
          _poly('p-shell', [-26, 157, 26, 157, 18, 230, -18, 230]),
          cream,
          1.5,
        );
        fill(_box('neck-front', -13, 124, 26, 40), _shade(skin, .14), 0);
        for (final side in [-1.0, 1.0]) {
          fill(
            _poly('p-lapel$side', [
              side * 30,
              156,
              side * 8,
              160,
              side * 16,
              226,
              side * 36,
              196,
            ]),
            _shade(shirt, .14),
            1.5,
          );
        }
        // A lanyard of laminated credentials.
        seg(const Offset(-14, 160), const Offset(-3, 226), _forest, 3);
        seg(const Offset(14, 160), const Offset(3, 226), _forest, 3);
        fill(_box('p-badge', -14, 222, 28, 34), const Color(0xFFF7F4EA), 2);
        c.drawRect(const Rect.fromLTWH(-14, 222, 28, 7), _fill..color = rust);
        seg(
          const Offset(-8, 236),
          const Offset(8, 236),
          ink.withValues(alpha: .5),
          1.2,
        );
        seg(
          const Offset(-8, 242),
          const Offset(4, 242),
          ink.withValues(alpha: .5),
          1.2,
        );
      case 'keith':
        // A quarter-zip, at all times, in all weathers.
        fill(_box('neck-front', -13, 124, 26, 34), _shade(skin, .14), 0);
        fill(
          _poly('k-collar', [-27, 148, 27, 148, 24, 166, 0, 174, -24, 166]),
          _shade(shirt, .14),
          1.5,
        );
        seg(
          const Offset(0, 170),
          const Offset(0, 214),
          const Color(0xFFBFC3BD),
          2.2,
        );
        fill(_box('k-pull', -2.5, 196, 5, 9), const Color(0xFFBFC3BD), 1);
        fill(_box('k-logo', 30, 194, 14, 8), Color.lerp(shirt, cream, .5)!, 0);
    }
  }

  // ------------------------------------------------------------- head

  void _head() {
    final e = expression;
    fill(_oval('ear-l', -40, 108, 8, 13), skin, 2);
    fill(_oval('ear-r', 41, 108, 8, 13), skin, 2);
    fill(
      _round('head-$npc', -39, 54, 80, 100, switch (npc) {
        'gary' => 26,
        'keith' => 30,
        _ => 34,
      }),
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
        : e == EmployeeExpression.dismayed
        ? Offset.zero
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
      } else if (blink && e != EmployeeExpression.dismayed) {
        seg(eye - const Offset(7, 0), eye + const Offset(7, 0), ink, 2.4);
      } else {
        // Dismay: wide eyes, small pupils, no blinking.
        final wide = e == EmployeeExpression.dismayed;
        c.drawOval(
          Rect.fromCenter(center: eye, width: 16, height: wide ? 15 : 12),
          _fill..color = cream,
        );
        dot(eye + gaze, wide ? 2.6 : 3.3, ink);
      }
    }

    // Brows: strips of paper, angled by mood.
    final (lY, lA, rY, rA) = switch (e) {
      EmployeeExpression.amused => (83.0, -.14, 83.0, .14),
      EmployeeExpression.skeptical => (79.0, -.22, 91.0, .16),
      EmployeeExpression.neutral => (88.0, .05, 88.0, -.05),
      // Inner ends up: worry.
      EmployeeExpression.dismayed => (85.0, -.3, 85.0, .3),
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
      case 'priya':
        dot(const Offset(-44, 120), 2.6, _pinGold);
        dot(const Offset(45, 120), 2.6, _pinGold);
      case 'keith':
        // One earbud. He can hear you. He may not be listening.
        dot(const Offset(44, 112), 4, const Color(0xFFF7F4EA));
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
      case EmployeeExpression.dismayed:
        line(
          Path()
            ..moveTo(-8, 137)
            ..quadraticBezierTo(2, 129, 12, 137),
          _mouth,
          3.4,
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
      case 'priya':
        fill(
          _cut(
            'p-hair',
            () => Path()
              ..moveTo(-42, 100)
              ..quadraticBezierTo(-46, 44, 0, 43)
              ..quadraticBezierTo(46, 44, 42, 100)
              ..quadraticBezierTo(38, 66, 3, 61)
              ..quadraticBezierTo(-34, 64, -42, 100)
              ..close(),
          ),
          hair,
          2,
        );
      case 'keith':
        fill(
          _cut(
            'k-hair',
            () => Path()
              ..moveTo(-41, 94)
              ..quadraticBezierTo(-46, 48, -4, 43)
              ..quadraticBezierTo(40, 38, 46, 74)
              ..quadraticBezierTo(30, 56, 10, 63)
              ..quadraticBezierTo(-24, 58, -41, 94)
              ..close(),
          ),
          hair,
          2,
        );
        fill(_poly('k-side-r', [42, 98, 41, 76, 33, 72, 35, 94]), hair, 1.5);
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
      case 'priya':
        // The agenda, laminated, held like a hymnal.
        const holding = Offset(28, 210);
        arm(right, const Offset(78, 222), holding, () {
          at(holding.dx, holding.dy, -.12, () {
            fill(
              _box('p-agenda', -22, -34, 44, 56),
              const Color(0xFFF7F4EA),
              2,
            );
            c.drawRect(
              const Rect.fromLTWH(-22, -34, 44, 9),
              _fill..color = rust,
            );
            for (var l = 0; l < 4; l++) {
              seg(
                Offset(-16, -16.0 + l * 8),
                Offset(l == 3 ? 2 : 16, -16.0 + l * 8),
                ink.withValues(alpha: .45),
                1.2,
              );
            }
          });
        });
        // And, every so often, a point at something on the wall.
        final p = t % 6.4;
        final g = _ease(.3, .9, p) * (1 - _ease(2.6, 3.2, p));
        final elbow = Offset.lerp(
          const Offset(-72, 228),
          const Offset(-88, 202),
          g,
        )!;
        // Up at the flip chart, from below, so the question stays legible.
        final hand = Offset.lerp(
          const Offset(-38, 236),
          const Offset(-110, 176),
          g,
        )!;
        arm(left, elbow, hand, () {
          if (g > .6) {
            final d = hand - elbow;
            at(hand.dx, hand.dy, math.atan2(d.dy, d.dx), () {
              fill(_round('p-finger', 4, -3, 18, 6, 3), skin, 1);
            });
          }
        }, true);
      case 'keith':
        arm(left, const Offset(-70, 232), const Offset(-36, 238));
        arm(right, const Offset(72, 232), const Offset(38, 238));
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
      old.day != day ||
      old.place != place;
}
