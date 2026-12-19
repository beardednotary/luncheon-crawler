part of 'office_scene.dart';

// ---------------------------------------------------------------- puppet

/// How a coworker holds themselves, so nobody is a paper doll facing front:
/// shoulder [width], a three-quarter [turn] of the face (negative: towards
/// the viewer's left), how far they [sink] into the chair, how far they
/// [lean] at the hips, and a head that comes forward when they lean in.
typedef _Posture = ({
  double width,
  double turn,
  double sink,
  double lean,
  double headScale,
  double headDrop,
});

_Posture _posture(String npc) => switch (npc) {
  // Slouched, and turned away towards his monitors; only his eyes come
  // round to you.
  'gary' => (
    width: 1.12,
    turn: -.55,
    sink: 9,
    lean: -.035,
    headScale: 1,
    headDrop: 5,
  ),
  // Leaning in over the desk, looking at you over her glasses.
  'judy' => (
    width: .9,
    turn: .1,
    sink: 4,
    lean: 0,
    headScale: 1.08,
    headDrop: 8,
  ),
  // Resting on one elbow, head tipped into her hand.
  'marlene' => (
    width: 1,
    turn: -.18,
    sink: 0,
    lean: -.05,
    headScale: 1,
    headDrop: 0,
  ),
  // Up on her toes, leaning in, in the middle of a sentence.
  'priya' => (
    width: .9,
    turn: -.22,
    sink: -4,
    lean: .035,
    headScale: 1,
    headDrop: 0,
  ),
  // Turned a little off camera, towards his other screen.
  'keith' => (
    width: 1.06,
    turn: .2,
    sink: 0,
    lean: .02,
    headScale: 1,
    headDrop: 0,
  ),
  _ => (width: 1, turn: 0, sink: 0, lean: 0, headScale: 1, headDrop: 0),
};

class _PuppetPainter extends _Cutout {
  _PuppetPainter(
    super.clock,
    this.npc,
    this.expression, {
    this.portraitOnly = false,
    this.day = 1,
    this.place,
  }) : pose = _posture(npc);

  final String npc;
  final EmployeeExpression expression;
  final bool portraitOnly;
  final int day;
  final _Posture pose;

  /// Where this puppet stands in the scene; only a portrait has none.
  final _Place? place;

  /// How far the face's features shift with the turn of the head.
  double get fx => pose.turn * 12;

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

  /// Keith, when nothing is happening, is looking at his phone.
  bool get onPhone =>
      npc == 'keith' && expression == EmployeeExpression.neutral;

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    if (portraitOnly) {
      c.clipRect(Offset.zero & size);
      c.scale(size.width / 180, size.height / 240);
      c.translate(90, -16);
    } else {
      frameScene(canvas, size);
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
        pose.lean +
        .008 * math.sin(t * .7) +
        (e == EmployeeExpression.skeptical ? -.03 : 0) +
        (e == EmployeeExpression.skeptical ? -.05 : .02) * pop;
    final hop = switch (e) {
      EmployeeExpression.amused => -9 * pop,
      // Sinks, a little.
      EmployeeExpression.dismayed => 3 + 2 * pop,
      _ => -2 * pop,
    };
    // Priya talks with her whole body: a small bounce on every point.
    final bounce = npc == 'priya' ? -2.4 * (.5 + .5 * math.sin(t * 4.4)) : 0.0;

    c.save();
    c.translate(0, hop - 1.4 * breathe + pose.sink + bounce);
    pivot(0, 300, lean, () {
      _backHair();
      _body();
      pivot(0, 152, _headTilt(pop), () {
        c.translate(0, pose.headDrop);
        if (pose.headScale != 1) {
          c.translate(0, 150);
          c.scale(pose.headScale);
          c.translate(0, -150);
        }
        _head();
      });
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
    switch (npc) {
      case 'gary':
        // Chin down, towards the screen; up a little for the sip.
        tilt -= .05 + .07 * _sip();
      case 'judy':
        tilt += .05 * _stamp(t).down;
      case 'marlene':
        // Into her hand.
        tilt -= .09;
      case 'keith' when onPhone:
        tilt += .04;
    }
    return tilt;
  }

  double _sip() {
    // He lowers his mug very slowly. He looks at you. He knows.
    if (expression == EmployeeExpression.dismayed) return 0;
    // Phased so that a still frame catches him between sips.
    final p = (t + 3.4) % 7.4;
    return _ease(0, .6, p) * (1 - _ease(1.6, 2.2, p));
  }

  // ------------------------------------------------------------- body

  void _backHair() {
    c.save();
    c.translate(-fx * .25, 0);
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
    c.restore();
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
    final w = pose.width;
    fill(_box('neck', -13, 124, 26, 46), _shade(skin, .14), 0);
    c.save();
    c.scale(w, 1);
    fill(torso, shirt, 4);
    // The side of the body that the turn brings round into view.
    final turn = pose.turn.abs();
    if (turn > .1) {
      final s = pose.turn < 0 ? 1.0 : -1.0;
      fill(
        _poly('side-$npc', [
          s * 54,
          164,
          s * 72,
          190,
          s * 80,
          302,
          s * (80 - 34 * turn),
          302,
          s * (66 - 30 * turn),
          188,
        ]),
        _shade(shirt, .2),
        0,
      );
    }
    c.restore();

    c.save();
    c.translate(fx * .55, 0);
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
        fill(_box('m-badge', 30, 202, 26, 17), cream, 2);
        rect(const Rect.fromLTWH(30, 202, 26, 5), rust);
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
        // Glasses chain, looping from both temples, slack now that the
        // glasses have slid down.
        for (var d = 0; d < 16; d++) {
          final u = d / 15;
          final x = (1 - u) * (1 - u) * -34 + u * u * 36;
          final y =
              (1 - u) * (1 - u) * 118 + 2 * u * (1 - u) * 262 + u * u * 118;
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
        rect(const Rect.fromLTWH(-7, 213, 14, 12), _shade(sage, .2));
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
        fill(_box('p-badge', -14, 222, 28, 34), _glossy, 2);
        rect(const Rect.fromLTWH(-14, 222, 28, 7), rust);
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
    c.restore();
  }

  // ------------------------------------------------------------- head

  void _head() {
    final e = expression;
    // Turned away, the far ear goes behind the head and the near one comes
    // round towards the face.
    if (fx > -3) fill(_oval('ear-l', -40 + fx * .25, 108, 8, 13), skin, 2);
    if (fx < 3) fill(_oval('ear-r', 41 + fx * .25, 108, 8, 13), skin, 2);
    fill(
      _round('head-$npc', -39, 54, 80, 100, switch (npc) {
        'gary' => 26,
        'keith' => 30,
        _ => 34,
      }),
      skin,
      3,
    );

    c.save();
    c.translate(fx, 0);
    at(fx * .45, 0, 0, () {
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
    });

    if (e == EmployeeExpression.amused) {
      for (final x in [-26.0, 29.0]) {
        c.drawOval(
          Rect.fromCenter(center: Offset(x, 121), width: 14, height: 8),
          _fill..color = Color.lerp(skin, rust, .3)!,
        );
      }
    }

    // Eyes: whites, pupils that wander, and a blink every few seconds.
    // Phased so that a still frame, with motion off, has its eyes open.
    final blink = (t + 1.9) % 3.9 < .13;
    final glance = math.sin(t * .6) > .55;
    final sip = npc == 'gary' ? _sip() : 0.0;
    final gaze = switch (npc) {
      // Over the glasses.
      'judy' when e != EmployeeExpression.dismayed => const Offset(.6, -2.2),
      'keith' when onPhone => const Offset(1.4, 3.2),
      // His face is on the screen; his eyes are on you.
      'gary' when e == EmployeeExpression.neutral => const Offset(3, .2),
      _ =>
        e == EmployeeExpression.skeptical
            ? const Offset(2.6, 0)
            : e == EmployeeExpression.dismayed
            ? Offset.zero
            : glance
            ? const Offset(-2.2, .6)
            : const Offset(0, .4),
    };
    for (final x in [-17.0, 19.0]) {
      final eye = Offset(x, 103);
      // The eye on the far side of a turned face looks narrower.
      final far = (x < 0) == (pose.turn < 0);
      final narrow = far ? 1 - pose.turn.abs() * .3 : 1.0;
      if (e == EmployeeExpression.amused || sip > .8) {
        line(
          Path()
            ..moveTo(x - 7 * narrow, 105)
            ..quadraticBezierTo(x, 97, x + 7 * narrow, 105),
          ink,
          2.6,
        );
      } else if (blink && e != EmployeeExpression.dismayed) {
        seg(eye - Offset(7 * narrow, 0), eye + Offset(7 * narrow, 0), ink, 2.4);
      } else {
        // Dismay: wide eyes, small pupils, no blinking.
        final wide = e == EmployeeExpression.dismayed;
        c.drawOval(
          Rect.fromCenter(
            center: eye,
            width: 16 * narrow,
            height: wide ? 15 : 12,
          ),
          _fill..color = cream,
        );
        dot(eye + gaze * narrow, wide ? 2.6 : 3.3, ink);
        // Looking down at a phone: the lids come halfway.
        if (npc == 'keith' && onPhone) {
          rect(
            Rect.fromCenter(
              center: eye - const Offset(0, 4),
              width: 17 * narrow,
              height: 6,
            ),
            skin,
          );
          seg(
            eye - Offset(8 * narrow, 1),
            eye + Offset(8 * narrow, -1),
            ink,
            1.6,
          );
        }
      }
    }

    // Brows: strips of paper, angled by mood.
    var (lY, lA, rY, rA) = switch (e) {
      EmployeeExpression.amused => (83.0, -.14, 83.0, .14),
      EmployeeExpression.skeptical => (79.0, -.22, 91.0, .16),
      EmployeeExpression.neutral => (88.0, .05, 88.0, -.05),
      // Inner ends up: worry.
      EmployeeExpression.dismayed => (85.0, -.3, 85.0, .3),
    };
    if (npc == 'judy' && e != EmployeeExpression.dismayed) {
      // Raised, to look over the rims.
      lY -= 5;
      rY -= 3;
    }
    if (npc == 'gary' && e == EmployeeExpression.neutral) {
      // Heavy-lidded: nineteen years of this.
      lY += 3;
      rY += 3;
    }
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
          final far = (x < 0) == (pose.turn < 0);
          c.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(x, 103),
                width: far ? 22 : 28,
                height: 20,
              ),
              const Radius.circular(3),
            ),
            _stroke
              ..color = ink
              ..strokeWidth = 2.6,
          );
        }
        seg(const Offset(-5, 101), const Offset(5, 101), ink, 2.4);
      case 'judy':
        // Slid down her nose, so she looks at you over them.
        const frame = Color(0xFF7A4E3A);
        for (final x in [-17.0, 19.0]) {
          c.drawArc(
            Rect.fromCenter(center: Offset(x, 114), width: 25, height: 19),
            -.2,
            math.pi + .4,
            false,
            _stroke
              ..color = frame
              ..strokeWidth = 2.4,
          );
          seg(Offset(x - 12.5, 112), Offset(x + 12.5, 112), frame, 2.4);
        }
        seg(const Offset(-4.5, 113), const Offset(6.5, 113), frame, 2.2);
      case 'priya':
        dot(const Offset(-44, 120), 2.6, _pinGold);
        dot(const Offset(45, 120), 2.6, _pinGold);
      case 'keith':
        // One earbud. He can hear you. He may not be listening.
        dot(Offset(42 - fx * .75, 112), 4, _glossy);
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
        rect(const Rect.fromLTWH(-6, 128, 17, 3), cream);
      case EmployeeExpression.skeptical:
        at(
          7,
          134,
          .2,
          () => fill(_round('smirk', -9, -1.6, 18, 3.4, 1.7), _mouth, 0),
        );
      case EmployeeExpression.neutral:
        // Gary's mouth turns down at one end; it has for years.
        at(
          2,
          133,
          npc == 'gary' ? -.12 : 0,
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
    c.restore();

    c.save();
    c.translate(fx * .45, 0);
    _frontHair();
    c.restore();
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
        // Reading glasses, pushed up into her hair, ready to be lowered.
        const tortoise = Color(0xFFB0784A);
        for (final x in [-15.0, 15.0]) {
          at(x, 58, x < 0 ? .1 : -.1, () {
            fill(_round('m-lens', -11, -5, 22, 11, 5), tortoise, 1);
            fill(_round('m-glass', -8, -2.6, 16, 6.4, 3), _tint(hair, .25), 0);
          });
        }
        seg(const Offset(-4, 58), const Offset(4, 58), tortoise, 2);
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
        ring(const Offset(43, 126), 5, _pinGold, 2);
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

  /// An open hand, palm out, fingers spread: the hand that is explaining.
  void openHand(Offset at, double angle) {
    this.at(at.dx, at.dy, angle, () {
      for (var f = 0; f < 4; f++) {
        final a = -.42 + f * .28;
        this.at(0, -4, a, () {
          fill(
            _round('finger$f', -2.6, -17 + (f - 1.5).abs() * 1.6, 5.2, 15, 2.6),
            skin,
            1,
          );
        });
      }
      this.at(-8, 2, -1.1, () {
        fill(_round('thumb', -2.6, -12, 5.2, 12, 2.6), skin, 1);
      });
    });
  }

  void _arms() {
    final w = pose.width;
    final left = Offset(-56 * w, 178), right = Offset(58 * w, 178);
    switch (npc) {
      case 'marlene':
        // Elbow on the desk, chin in her hand.
        arm(left, const Offset(-72, 204), const Offset(-28, 150));
        // Pen taps on the desk, in bursts.
        final p = t % 4.6;
        final tap = p < 1.4 ? math.max(0.0, math.sin(p * math.pi / .18)) : 0.0;
        const hand = Offset(44, 184);
        arm(right, const Offset(82, 208), hand, () {
          at(hand.dx, hand.dy, 2.15 - .28 * tap, () {
            fill(_box('pen', -4, -2, 34, 4), rust, 1.5);
            rect(const Rect.fromLTWH(-6, -2, 4, 4), cream);
          });
        });
      case 'judy':
        // Forearm flat along the desk: she has leaned in to hear this.
        arm(left, const Offset(-82, 230), const Offset(-16, 238));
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
        // The agenda, laminated, held up beside her like a banner, and
        // waved, gently, for emphasis.
        final wave = .1 * math.sin(t * 2.2);
        const holding = Offset(86, 136);
        arm(right, const Offset(96, 196), holding, () {
          at(holding.dx, holding.dy, -.14 + wave, () {
            fill(_box('p-agenda', -20, -50, 40, 52), _glossy, 2);
            rect(const Rect.fromLTWH(-20, -50, 40, 9), rust);
            for (var l = 0; l < 4; l++) {
              seg(
                Offset(-14, -32.0 + l * 8),
                Offset(l == 3 ? 2 : 14, -32.0 + l * 8),
                ink.withValues(alpha: .45),
                1.2,
              );
            }
          });
        });
        // And with the other hand, she explains: open-handed, then now and
        // then a point at something on the wall.
        final p = t % 6.4;
        final g = _ease(.3, .9, p) * (1 - _ease(2.6, 3.2, p));
        final talk = math.sin(t * 4.4);
        final elbow = Offset.lerp(
          Offset(-86, 214 + 4 * talk),
          const Offset(-90, 214),
          g,
        )!;
        // Up at the flip chart, from below, so the question stays legible.
        final hand = Offset.lerp(
          Offset(-70, 168 + 6 * talk),
          const Offset(-112, 196),
          g,
        )!;
        arm(left, elbow, hand, () {
          if (g > .6) {
            final d = hand - elbow;
            at(hand.dx, hand.dy, math.atan2(d.dy, d.dx), () {
              fill(_round('p-finger', 4, -3, 18, 6, 3), skin, 1);
            });
          } else {
            openHand(hand, -.25 + .1 * talk);
          }
        }, true);
      case 'keith':
        arm(left, const Offset(-70, 232), const Offset(-36, 238));
        if (onPhone) {
          // The phone, held low, lighting his chin.
          const hand = Offset(26, 168);
          arm(right, const Offset(78, 206), hand, () {
            at(hand.dx, hand.dy, -.3, () {
              fill(_round('k-phone', -10, -20, 20, 32, 3), _charcoal, 1.5);
              rect(
                const Rect.fromLTWH(-8, -17, 16, 25),
                const Color(0xFFCFE1DF),
              );
            });
          }, true);
        } else {
          arm(right, const Offset(72, 232), const Offset(38, 238));
        }
      default:
        // On the mouse, towards the screens he is turned to.
        arm(left, Offset(-80 * w, 226), const Offset(-62, 238));
        final s = _sip();
        final hand = Offset.lerp(
          const Offset(46, 214),
          const Offset(16, 150),
          s,
        )!;
        final elbow = Offset.lerp(
          const Offset(78, 228),
          const Offset(72, 196),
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
            write(label('NO.', size: 9, spacing: .4), 0, 0);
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
