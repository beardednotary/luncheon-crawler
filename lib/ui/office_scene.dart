import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/story.dart';
import 'theme.dart';

part 'scene_desks.dart';
part 'scene_puppet.dart';
part 'scene_rooms.dart';
part 'scene_vignettes.dart';

/// Cut-paper office scenes, after the PonyUp trail scene: flat card and
/// paper pieces with slightly hand-cut edges, one hard shadow below and to
/// the right (one light source, no blur), and coworkers built as jointed
/// puppets held together with brass split pins.
///
/// Three layers, so commissioned art can replace any one of them: the room
/// behind ([_RoomPainter]), the coworker ([_PuppetPainter]), and the desk and
/// props in front ([_DeskPainter]). A camera frames all three: the usual mid
/// shot, the whole room, a reaction close-up or a cut to one prop.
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
    this.framing = Framing.standard,
    this.shot,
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

  /// The shape of the picture: a mid shot or the whole room. A cut to a
  /// close-up or a prop keeps this shape, so the page does not jump.
  final Framing framing;

  /// Where the camera has cut to, if anywhere: a close-up or an insert.
  final Shot? shot;

  @override
  Widget build(BuildContext context) {
    final frame = _frame(framing);
    return Semantics(
      label: describeShot(scene, sign, shot),
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: AspectRatio(
          aspectRatio: frame.width / frame.height,
          child: _CutoutStage(
            scene: scene,
            cast: cast,
            sign: sign,
            day: day,
            reactions: reactions,
            view: _viewport(scene, cast, frame, shot),
            expression:
                expression ??
                (reaction == true
                    ? EmployeeExpression.amused
                    : reaction == false
                    ? EmployeeExpression.skeptical
                    : EmployeeExpression.neutral),
          ),
        ),
      ),
    );
  }
}

/// A small picture of the building, seen in passing between encounters:
/// a sign, a cake, a chart. Nobody is in it.
class VignetteScene extends StatelessWidget {
  const VignetteScene({super.key, required this.scene});

  /// One of [vignettes].
  final String scene;

  @override
  Widget build(BuildContext context) {
    final frame = _vignetteFrames[scene] ?? _wide;
    return Semantics(
      label: describeVignette(scene),
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: AspectRatio(
          aspectRatio: frame.width / frame.height,
          child: _CutoutStage(
            scene: scene,
            cast: const [],
            expression: EmployeeExpression.neutral,
            view: frame,
            vignette: true,
          ),
        ),
      ),
    );
  }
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
          view: _wide,
          portraitOnly: true,
        ),
      ),
    ),
  );
}

const _names = npcNames;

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
  'it' =>
    'Gary in IT, a windowless room of painted cinderblock lit mostly by his '
        'three old monitors. One shows ticket 4812, open since 2019; one '
        'runs a screensaver; one says NO SIGNAL. Cables loop down from the '
        'wall, a digital clock blinks 12:00, and on the shelf sits a box '
        'labelled HARDWARE DISPOSAL, DO NOT DISPOSE. A printout taped to the '
        'server rack reads: $sign',
  'accounting' =>
    'Judy behind her desk in Accounting, among framed family photographs, '
        'a bowl of hard candy, paper towers and two trays marked PENDING and '
        'ALSO PENDING. Behind her, a bookcase of binders by year and a filing '
        'cabinet with one drawer ajar. A framed cross-stitch reads: $sign',
  'strategy' =>
    'Priya at her desk in Strategy, beside a laminator and a pyramid of '
        'stress balls. A whiteboard behind her holds a chart of Synergy '
        'against Alignment, with an arrow to Q5. Keith’s office door is '
        'shut, with a sticky note on it: AT OFFSITE. A motivational poster '
        'of a mountain reads: $sign',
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
  _ =>
    'Marlene at reception, resting on one elbow, reading glasses pushed up '
        'into her hair. Beside the desk, a real fern browning at the tips; in '
        'the corner, a plastic one in perfect health. Visitor lanyards hang '
        'on hooks, an award from 2004 stands on a shelf, and a framed notice '
        'reads: $sign',
};

/// [describeScene], or what the camera has cut to.
String describeShot(String scene, String sign, Shot? shot) {
  if (shot == null) return describeScene(scene, sign);
  final subject = shot.subject!;
  if (shot.framing == Framing.close) {
    return 'Close-up of ${_names[subject] ?? subject}.';
  }
  return 'Close-up: ${_propDescriptions[subject] ?? subject}';
}

const _propDescriptions = {
  'visitor_log':
      'the visitor log. Henderson, M., 4:00 PM, host: server room, every '
      'Thursday, page after page. The next entry says next Thursday. In the '
      'margin, someone has drawn a horse.',
  'nameplate':
      'Marlene’s nameplate, and beneath it a smaller plaque: I JUST WORK HERE.',
  'awards':
      'a certificate, Regional Workplace of the Year, Finalist, 2004, and a '
      'small trophy.',
  'monitor': 'Gary’s monitor. TICKET #4812. PRIORITY: LOW. OPEN SINCE 2019.',
  'box': 'a cardboard box: HARDWARE DISPOSAL — DO NOT DISPOSE.',
  'drawers':
      'the filing cabinet’s middle drawer, labelled MISC (2), ajar, with a '
      'folder tab sticking out: OLD / DO NOT USE.',
  'pen_mug': 'Judy’s pen mug. It says ACTING MANAGER 2009.',
  'trays': 'two letter trays, one labelled PENDING, one ALSO PENDING.',
  'photos': 'Judy’s framed photographs: grandchildren, a dog, a cruise.',
  'door_note': 'the sticky note on Keith’s door: AT OFFSITE.',
  'chart':
      'the whiteboard chart: Synergy against Alignment, with a dot circled '
      'in the top corner and an arrow pointing to Q5.',
  'napkins': 'the napkin tower, and one covered tray.',
  'screen':
      'the projector. Behind Keith, a fern and a sign: PLEASE SIGN IN. '
      'PLEASE SIGN OUT. PLEASE. It is the lobby, downstairs.',
};

String describeVignette(String scene) => switch (scene) {
  'copier' =>
    'A copier with a printed sign: OUT OF ORDER. The word ORDER is crossed '
        'out and replaced by hand with TONER, then PAPER, then, in a third '
        'pen, OPTIONS. A sticky note: ticket raised, G.',
  'break_room' =>
    'The break room counter. A sheet cake reading HAPPY BIRTHDAY KEITH!, '
        'one slice gone, the rest drying out. Beside it, a slice on a paper '
        'plate under cling film, labelled SAVED FOR KEITH, and a card signed '
        'by the team.',
  'employee_of_month' =>
    'A wall board: EMPLOYEE OF THE MONTH, 1998. Twelve frames. Only March '
        'has a photograph: Martin Henderson, Accounts, in a wide tie and '
        'large glasses, holding a calculator. The other eleven are empty.',
  'org_chart' =>
    'An organisation chart pinned to a corkboard. Keith appears three '
        'times: Head of Strategy, Strategy Lead (Interim) and Luncheon '
        'Committee Chair, each reporting to the one above. Priya hangs off '
        'all three by a dotted line, as Chief of Staff (Acting). Accounts '
        'lists Judy, Acting Manager, and M. Henderson.',
  _ => 'A corridor at Synergent Solutions.',
};

// ----------------------------------------------------------------- camera

/// The whole 600 × 293 scene, which every painter draws in.
const _wide = Rect.fromLTWH(0, 0, 600, 293);

/// The usual mid shot: the same room with the ceiling and carpet cropped,
/// about a fifth shorter on the page than the whole room.
const _standard = Rect.fromLTWH(0, 26, 600, 235);

Rect _frame(Framing framing) => framing == Framing.wide ? _wide : _standard;

/// What each vignette's photograph takes in.
const _vignetteFrames = {
  'copier': Rect.fromLTWH(118, 56, 364, 222),
  'break_room': Rect.fromLTWH(80, 40, 440, 236),
  'employee_of_month': Rect.fromLTWH(96, 12, 408, 268),
  'org_chart': Rect.fromLTWH(70, 10, 460, 274),
};

/// Where each prop sits in the room, for an insert to cut to.
const _props = {
  'reception': {
    'visitor_log': Rect.fromLTWH(492, 152, 88, 50),
    'nameplate': Rect.fromLTWH(262, 172, 72, 34),
    'awards': Rect.fromLTWH(418, 46, 58, 108),
  },
  'it': {
    'monitor': Rect.fromLTWH(40, 128, 124, 84),
    'box': Rect.fromLTWH(238, 92, 70, 52),
  },
  'accounting': {
    'drawers': Rect.fromLTWH(218, 150, 82, 52),
    'pen_mug': Rect.fromLTWH(436, 194, 42, 44),
    'trays': Rect.fromLTWH(144, 190, 78, 50),
    'photos': Rect.fromLTWH(472, 184, 100, 56),
  },
  'strategy': {
    'door_note': Rect.fromLTWH(496, 70, 60, 44),
    'chart': Rect.fromLTWH(208, 28, 120, 80),
  },
  'conference': {
    'napkins': Rect.fromLTWH(396, 140, 150, 64),
    'screen': _projection,
  },
  'conference_call': {'screen': _projection},
};

/// What the camera takes in, in the 600 × 293 scene, for [shot] in a picture
/// of [framing]'s shape.
@visibleForTesting
Rect cameraView(
  String scene,
  List<String> cast,
  Framing framing, [
  Shot? shot,
]) => _viewport(scene, cast, _frame(framing), shot);

/// Whether the art has drawn [prop] in [scene], so an insert can find it.
@visibleForTesting
bool drawsProp(String scene, String prop) =>
    _props[scene]?[prop] != null && _propDescriptions[prop] != null;

/// What a vignette's photograph takes in, if it has been drawn.
@visibleForTesting
Rect? vignetteFrame(String scene) => _vignetteFrames[scene];

/// The viewport, in scene space, that [shot] takes in, in [frame]'s shape.
Rect _viewport(String scene, List<String> cast, Rect frame, Shot? shot) {
  final aspect = frame.width / frame.height;
  Rect fit(Offset centre, double height) {
    var h = math.min(height, frame.height);
    var w = h * aspect;
    if (w > frame.width) {
      w = frame.width;
      h = w / aspect;
    }
    final left = (centre.dx - w / 2).clamp(0.0, _wide.width - w);
    final top = (centre.dy - h / 2).clamp(0.0, _wide.height - h);
    return Rect.fromLTWH(left, top, w, h);
  }

  switch (shot) {
    case Shot(framing: Framing.close, :final subject?):
      final place = _blocking(scene, cast).where((p) => p.npc == subject);
      if (place.isEmpty) return frame;
      final p = place.first;
      // Head and shoulders: hair to chest, a little room above.
      final face = p.at + const Offset(0, 118) * p.scale;
      return fit(face, 150 * p.scale);
    case Shot(framing: Framing.insert, :final subject?):
      final prop = _props[scene]?[subject];
      if (prop == null) return frame;
      final height = math.max(prop.height, prop.width / aspect) * 1.18;
      return fit(prop.center, height);
    default:
      return frame;
  }
}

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
          // A touch smaller than the room's first draft, so there is more
          // room to see. Scaled about the desk's height: hands stay on it.
          at: Offset(366, cast.first == 'priya' ? 12 : 18),
          scale: .92,
          clip: null,
          laggy: false,
        ),
    ];
  }
  const seats = [372.0, 452.0, 532.0];
  final seated = cast.where((id) => id != 'priya' && id != 'keith').toList();
  return [
    // Keith, on a video call that keeps freezing, too close to his webcam
    // and off to one side of it.
    if (scene == 'conference_call' && cast.contains('keith'))
      (
        npc: 'keith',
        at: const Offset(146, 48),
        scale: .6,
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
/// It also holds the camera, which cuts in on the same steps.
class _SceneClock extends ChangeNotifier {
  _SceneClock(this._to) : _from = _to;

  double raw = 0;
  double t = 0;

  /// When the coworker last reacted, in scene time.
  double reactAt = -100;

  Rect _from;
  Rect _to;
  double _moveAt = -100;

  /// What the camera takes in now: a quick push in or out, then still.
  Rect get view {
    final k = _ease(0, .42, t - _moveAt);
    return k >= 1 ? _to : Rect.lerp(_from, _to, k)!;
  }

  /// Moves the camera to [to]; at once when nothing is animating.
  void aim(Rect to, {required bool animate}) {
    if (to == _to) return;
    _from = animate ? view : to;
    _to = to;
    _moveAt = t;
    notifyListeners();
  }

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
    required this.view,
    this.reactions = const {},
    this.sign = '',
    this.portraitOnly = false,
    this.vignette = false,
    this.day = 1,
  });

  final String scene;
  final List<String> cast;
  final String sign;
  final int day;
  final EmployeeExpression expression;
  final Map<String, EmployeeExpression> reactions;
  final Rect view;
  final bool portraitOnly;
  final bool vignette;

  @override
  State<_CutoutStage> createState() => _CutoutStageState();
}

class _CutoutStageState extends State<_CutoutStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final _clock = _SceneClock(widget.view);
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
    // A new encounter is a new set-up, so the camera cuts there; within
    // one, it pushes in on whatever just happened.
    _clock.aim(
      widget.view,
      animate: _ticker.isActive && old.scene == widget.scene,
    );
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
    if (w.vignette) {
      return RepaintBoundary(
        child: CustomPaint(
          painter: _VignettePainter(_clock, w.scene),
          size: Size.infinite,
        ),
      );
    }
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
const _forest = Color(0xFF3F5E4C);
const _forestEdge = Color(0xFF6F8D78);
const _mustard = Color(0xFFE4BC55);
const _charcoal = Color(0xFF34443D);
const _charcoalEdge = Color(0xFF5E7068);
const _mouth = Color(0xFF5B2B22);
const _leafLight = Color(0xFF5D8360);
const _leafDark = Color(0xFF466A4C);
const _pink = Color(0xFFF2B8A0);
const _paleYellow = Color(0xFFF3E28A);
const _glossy = Color(0xFFF7F4EA);

/// Printed signage. The scenes' own type: the stationery faces are for the
/// interface and for anything typed or handwritten in the room.
const _sans = 'Roboto';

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

/// One leaf, cut once and reused by every plant.
Path _leaf() => _cut(
  'leaf',
  () => Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(13, -26, 0, -58)
    ..quadraticBezierTo(-13, -26, 0, 0)
    ..close(),
);

double _ease(double e0, double e1, double x) {
  final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

Color _shade(Color c, [double by = .16]) =>
    Color.lerp(c, const Color(0xFF1B140F), by)!;

Color _tint(Color c, [double by = .2]) => Color.lerp(c, cream, by)!;

/// Each coworker keeps their own time, so their loops never line up.
double _offset(String npc) => switch (npc) {
  'gary' => 1.7,
  'judy' => 3.1,
  'priya' => 2.3,
  'keith' => .9,
  _ => 0,
};

/// The coworker whose clock a room keeps, so its props stay in step with
/// the people in it.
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

  /// Points the canvas at the camera's view of the 600 × 293 scene.
  void frameScene(Canvas canvas, Size size) {
    final v = clock.view;
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / v.width, size.height / v.height);
    canvas.translate(-v.left, -v.top);
  }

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

  void rect(Rect r, Color col) => c.drawRect(r, _fill..color = col);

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

  void ring(Offset at, double r, Color col, double width) {
    _stroke
      ..color = col
      ..strokeWidth = width;
    c.drawCircle(at, r, _stroke);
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

  /// A strip of masking tape, holding paper to a wall.
  void tape(double x, double y, double a, [double w = 22]) => at(x, y, a, () {
    fill(_box('tape-$w', -w / 2, -4, w, 8), const Color(0xCCEDE3C4), .8);
  });

  final _labels = <String, TextPainter>{};

  TextPainter label(
    String text, {
    double size = 10,
    Color color = ink,
    FontWeight weight = FontWeight.w800,
    double spacing = .8,
    double? width,
    String? family = _sans,
    FontStyle style = FontStyle.normal,
    TextAlign align = TextAlign.center,
    double height = 1.3,
  }) =>
      _labels['$text|$size|$color|$weight|$spacing|$width|$family|$style|'
          '$align|$height'] ??= TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: size,
            height: height,
            fontWeight: weight,
            letterSpacing: spacing,
            fontFamily: family,
            fontStyle: style,
          ),
        ),
        textAlign: align,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: width ?? double.infinity);

  /// Paints [text] centred on (x, y).
  void write(TextPainter text, double x, double y) =>
      text.paint(c, Offset(x - text.width / 2, y - text.height / 2));

  /// Paints [text] from its top-left corner at (x, y).
  void writeAt(TextPainter text, double x, double y) =>
      text.paint(c, Offset(x, y));
}
