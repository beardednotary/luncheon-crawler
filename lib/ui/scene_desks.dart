part of 'office_scene.dart';

// ----------------------------------------------------------------- desks

/// What sits in front of whoever is in the room. Each department's desk is
/// its own: grey laminate in IT, wood and a blotter in Accounting, white in
/// Strategy, and the long green counter in reception.
class _DeskPainter extends _Cutout {
  _DeskPainter(super.clock, this.scene);

  final String scene;

  double get t => clock.t + _offset(_host(scene));

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    frameScene(canvas, size);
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

  void _desk(String key, Color top, Color face, Color edge, {Color? trim}) {
    fill(_poly('$key-top', [-4, 236, 604, 231, 604, 244, -4, 248]), top, 3);
    card(
      _cut(
        key,
        () => Path()
          ..moveTo(-4, 245)
          ..lineTo(604, 241)
          ..lineTo(604, 297)
          ..lineTo(-4, 297)
          ..close(),
      ),
      face,
      edge,
      4,
    );
    if (trim != null) {
      fill(_poly('$key-trim', [-4, 245, 604, 241, 604, 245, -4, 249]), trim, 0);
    }
    // Corrugation flecks, so it reads as card and not wood.
    for (var j = 0; j < 36; j++) {
      rect(
        Rect.fromLTWH(11.0 + j * 83 % 585, 256.0 + j * 7 % 34, 4, 1.4),
        _shade(face, .08),
      );
    }
  }

  // ---------------------------------------------------------- reception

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
    fill(_box('reception-trim', 270, 262, 334, 6), _shade(_forest, .2), 0);
    card(
      _box('welcome-plate', 318, 222, 132, 32),
      rust,
      const Color(0xFFD88A6E),
      3,
    );
    write(label('WELCOME*', size: 13, color: cream, spacing: 2), 384, 233);
    write(
      label(
        '*CONDITIONS APPLY',
        size: 6,
        color: cream,
        weight: FontWeight.w600,
      ),
      384,
      247,
    );
    pin(const Offset(324, 228));
    pin(const Offset(444, 228));

    // Her nameplate, and the smaller plaque beneath it.
    fill(
      _poly('nameplate', [268, 202, 324, 200, 322, 184, 270, 186]),
      const Color(0xFF5B3E2B),
      2,
    );
    write(label('MARLENE', size: 7, color: _pinGold, spacing: 1.4), 296, 193);
    fill(_box('just-work', 278, 202, 38, 7), _pinGold, 1);
    write(
      label('I JUST WORK HERE', size: 3, color: ink, spacing: .2),
      297,
      205.5,
    );

    // Her phone, face down.
    fill(_round('phone', 422, 193, 28, 7, 2), const Color(0xFF26302C), 1.5);
    rect(const Rect.fromLTWH(426, 194, 5, 3), const Color(0xFF46564F));

    // The bell, which nobody has been brave enough to ring.
    fill(_box('bell-base', 458, 194, 30, 5), ink, 2);
    fill(
      _cut(
        'bell',
        () => Path()
          ..moveTo(460, 195)
          ..quadraticBezierTo(461, 178, 473, 177)
          ..quadraticBezierTo(485, 178, 486, 195)
          ..close(),
      ),
      _pinGold,
      2,
    );
    fill(_box('bell-knob', 471, 172, 4, 6), ink, 1);

    _visitorLog();
  }

  /// The visitor log, open on its stand. Every Thursday at four, the same
  /// name, in the same handwriting.
  void _visitorLog() {
    at(536, 178, .04, () {
      fill(
        _poly('log-stand', [-30, 22, 30, 22, 22, 16, -22, 16]),
        _charcoal,
        2,
      );
      card(_box('log', -40, -24, 80, 42), _forest, _forestEdge, 3);
      fill(_box('log-left', -37, -22, 36, 38), cream, 0);
      fill(_box('log-right', 1, -22, 36, 38), const Color(0xFFFAF5E8), 0);
      seg(const Offset(0, -22), const Offset(0, 16), _shade(cream, .2), 1);
      for (var l = 0; l < 8; l++) {
        final y = -17.0 + l * 4.4;
        seg(Offset(-35, y + 2), Offset(-3, y + 2), cardBlue, .4);
        seg(Offset(3, y + 2), Offset(35, y + 2), cardBlue, .4);
      }
      final hand = label(
        'Henderson, M.\n4:00 · server rm\nHenderson, M.\n4:00 · server rm\n'
        'Henderson, M.\n4:00 · server rm',
        size: 2.9,
        color: const Color(0xFF2B3A55),
        family: prose,
        style: FontStyle.italic,
        weight: FontWeight.w400,
        spacing: 0,
        align: TextAlign.left,
        height: 1.5,
      );
      writeAt(hand, -35, -20.6);
      writeAt(
        label(
          'Henderson, M.\nnext Thursday',
          size: 2.9,
          color: const Color(0xFF2B3A55),
          family: prose,
          style: FontStyle.italic,
          weight: FontWeight.w400,
          spacing: 0,
          align: TextAlign.left,
          height: 1.5,
        ),
        3,
        -20.6,
      );
      // And, in the margin, a horse. It is quite good.
      line(
        _cut(
          'horse',
          () => Path()
            ..moveTo(10, 10)
            ..lineTo(12, 3)
            ..quadraticBezierTo(18, 0, 24, 2)
            ..lineTo(28, -4)
            ..lineTo(31, -3)
            ..lineTo(29, 3)
            ..lineTo(27, 4)
            ..lineTo(26, 10)
            ..moveTo(14, 4)
            ..lineTo(13, 11)
            ..moveTo(23, 5)
            ..lineTo(24, 11)
            ..moveTo(12, 3)
            ..quadraticBezierTo(8, 4, 8, 8),
          amp: .2,
        ),
        const Color(0xFF2B3A55),
        .6,
      );
    });
  }

  // ------------------------------------------------------------------ IT

  void _itDesk() {
    _desk(
      'it-desk',
      const Color(0xFFB9BCB2),
      const Color(0xFF9AA19A),
      const Color(0xFFC6CABF),
      trim: const Color(0xFF6C746E),
    );
    // A cable over the edge, going somewhere important.
    line(
      Path()
        ..moveTo(232, 240)
        ..cubicTo(244, 262, 214, 270, 236, 300),
      const Color(0xFF26302C),
      2.4,
    );
    line(
      Path()
        ..moveTo(246, 240)
        ..cubicTo(258, 268, 268, 262, 262, 300),
      const Color(0xFF3D6680),
      2,
    );
    _crt();
    _screensaver();
    _portrait();
    // Keyboard.
    fill(
      _poly('keyboard', [298, 240, 422, 237, 426, 246, 294, 249]),
      const Color(0xFFE7E1CF),
      2,
    );
    for (var k = 0; k < 9; k++) {
      rect(Rect.fromLTWH(304.0 + k * 13, 241, 9, 2.5), const Color(0xFFB9B3A0));
    }
  }

  /// Monitor one, the beige one, with the ticket that never closes.
  void _crt() {
    const beige = Color(0xFFD9CFB4);
    fill(_poly('crt-stand', [78, 240, 128, 240, 120, 228, 86, 228]), beige, 2);
    card(_round('crt', 30, 118, 144, 112, 8), beige, cream, 4);
    rect(const Rect.fromLTWH(40, 126, 124, 90), const Color(0xFFB4AA8E));
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(46, 130, 112, 80),
        const Radius.circular(6),
      ),
      _fill..color = const Color(0xFF2F4A3E),
    );
    writeAt(
      label(
        'TICKET #4812\nPRIORITY: LOW\nOPEN SINCE 2019',
        size: 9,
        color: const Color(0xFF9ED68F),
        family: typed,
        weight: FontWeight.w700,
        spacing: 0,
        align: TextAlign.left,
      ),
      54,
      140,
    );
    if ((t * 2).floor().isEven) {
      rect(const Rect.fromLTWH(54, 190, 6, 9), const Color(0xFF9ED68F));
    }
    dot(const Offset(156, 222), 2, const Color(0xFF9ED68F));
    // Sticky notes on the bezel, overflowing some time ago.
    const notes = [
      (36.0, 112.0, .1, _mustard),
      (58.0, 108.0, -.12, _pink),
      (160.0, 140.0, .14, _paleYellow),
      (164.0, 166.0, -.06, _mustard),
    ];
    for (var i = 0; i < notes.length; i++) {
      final (x, y, a, col) = notes[i];
      final flutter = i == 3 ? .06 * math.sin(t * 2.6) : 0.0;
      at(x, y, a + flutter, () {
        fill(_box('sticky$i', -11, 0, 22, 20), col, 2);
        for (var l = 0; l < 3; l++) {
          seg(
            Offset(-7, 6.0 + l * 4.5),
            Offset(4.0 - l * 3, 6.0 + l * 4.5),
            ink.withValues(alpha: .6),
            1,
          );
        }
      });
    }
  }

  /// Monitor two, on top of monitor one, running a screensaver for a
  /// company logo since the last time anyone used it.
  void _screensaver() {
    const beige = Color(0xFFCFC5A8);
    card(_round('crt2', 60, 66, 84, 54, 6), beige, cream, 3);
    const screen = Rect.fromLTWH(67, 72, 70, 40);
    rect(screen, const Color(0xFF1B2420));
    // The logo bounces, corner to corner, forever.
    final p = t * 9;
    double bounce(double v, double span) {
      final m = v % (2 * span);
      return m < span ? m : 2 * span - m;
    }

    final logo = label('SYNERGENT', size: 5, color: _mustard, spacing: .4);
    writeAt(
      logo,
      screen.left + 2 + bounce(p, screen.width - logo.width - 4),
      screen.top + 2 + bounce(p * .7, screen.height - logo.height - 4),
    );
  }

  /// Monitor three, turned on its side, showing nothing.
  void _portrait() {
    fill(_box('lcd-stand', 192, 226, 14, 12), _charcoal, 1.5);
    card(_box('lcd', 178, 146, 42, 82), _charcoal, _charcoalEdge, 3);
    rect(const Rect.fromLTWH(182, 150, 34, 72), const Color(0xFF2A3A6A));
    at(199, 186, -math.pi / 2, () {
      write(label('NO SIGNAL', size: 6, color: cream, spacing: .8), 0, 0);
    });
  }

  // ---------------------------------------------------------- accounting

  void _ledgerDesk() {
    _desk(
      'a-desk',
      const Color(0xFFCDA779),
      const Color(0xFFB2875D),
      _kraftEdge,
    );
    // A green leather blotter, worn where the stamp lands.
    fill(
      _poly('blotter', [352, 240, 470, 237, 472, 245, 350, 248]),
      const Color(0xFF4E6A55),
      1.2,
    );
    // Paperwork, in the towers it has chosen for itself.
    for (final (i, x, n) in [(0, 18.0, 9), (1, 62.0, 16), (2, 106.0, 6)]) {
      for (var k = 0; k < n; k++) {
        fill(
          _box('sheet$i-$k', x + (k * 7 % 5) - 2, 234.0 - k * 5, 40, 5),
          k.isEven ? cream : const Color(0xFFEDE4CC),
          1.2,
        );
      }
    }
    at(86, 150, -.1 + .05 * math.sin(t * 2.2), () {
      fill(_box('urgent', -11, -10, 22, 18), _pink, 1.5);
    });
    _trays();
    _candy();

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
    _penMug(s.down > .9);
    _deskPhotos();
    _lamp();
  }

  /// Two wire trays: PENDING, and above it, ALSO PENDING.
  void _trays() {
    for (final (i, y, name) in [
      (0, 222.0, 'PENDING'),
      (1, 202.0, 'ALSO PENDING'),
    ]) {
      for (var k = 0; k < 4 - i; k++) {
        fill(
          _box('tray-paper$i-$k', 152.0 + k % 2, y + 10 - k * 2.2, 62, 3),
          k.isEven ? cream : const Color(0xFFEDE4CC),
          .6,
        );
      }
      final wire = const Color(0xFF59615B);
      line(
        Path()
          ..moveTo(148, y)
          ..lineTo(150, y + 16)
          ..lineTo(216, y + 16)
          ..lineTo(218, y),
        wire,
        1.6,
      );
      for (var w = 0; w < 6; w++) {
        seg(
          Offset(154.0 + w * 11, y + 6),
          Offset(154.0 + w * 11, y + 16),
          wire,
          .8,
        );
      }
      fill(_box('tray-label$i', 162, y + 9, 42, 7), cream, .8);
      write(
        label(
          name,
          size: 4,
          family: typed,
          weight: FontWeight.w700,
          spacing: 0,
        ),
        183,
        y + 12.5,
      );
      if (i == 0) {
        seg(const Offset(152, 218), const Offset(152, 202), wire, 1.4);
        seg(const Offset(214, 218), const Offset(214, 202), wire, 1.4);
      }
    }
  }

  /// A bowl of hard candy, for visitors, and for Judy.
  void _candy() {
    const wraps = [rust, _mustard, cream, _forest, _pink, Color(0xFF3D6680)];
    for (var i = 0; i < 9; i++) {
      final x = 290.0 + (i % 5) * 7 + (i ~/ 5) * 3;
      final y = 222.0 - (i ~/ 5) * 5;
      at(x, y, i * .7, () {
        fill(_oval('candy', 0, 0, 3.6, 2.6), wraps[i % wraps.length], .6);
        seg(
          const Offset(-5, -1),
          const Offset(-3.4, 0),
          wraps[i % wraps.length],
          1,
        );
        seg(
          const Offset(5, 1),
          const Offset(3.4, 0),
          wraps[i % wraps.length],
          1,
        );
      });
    }
    // The bowl, glass, so the candy shows through it.
    c.drawPath(
      _cut(
        'bowl',
        () => Path()
          ..moveTo(282, 218)
          ..lineTo(330, 218)
          ..quadraticBezierTo(328, 238, 306, 238)
          ..quadraticBezierTo(284, 238, 282, 218)
          ..close(),
      ),
      _fill..color = const Color(0x66DDEBEA),
    );
    seg(
      const Offset(281, 218),
      const Offset(331, 218),
      const Color(0xAAEDF4F2),
      1.4,
    );
  }

  /// The pen mug. Judy has held the job it names since 2009.
  void _penMug(bool rattle) {
    final shake = rattle ? .06 : 0.0;
    at(456, 236, shake, () {
      for (final (i, a, col) in [
        (0, -.18, rust),
        (1, .02, ink),
        (2, .2, const Color(0xFF3D6680)),
      ]) {
        at(-4.0 + i * 4, -24, a, () {
          fill(_box('mug-pen$i', -1.4, -14, 2.8, 16), col, .6);
        });
      }
      fill(_box('pen-mug', -12, -28, 24, 28), cream, 2);
      rect(const Rect.fromLTWH(-12, -24, 24, 3), rust);
      write(
        label(
          'ACTING\nMANAGER\n2009',
          size: 3.6,
          family: display,
          weight: FontWeight.w400,
          spacing: .1,
          height: 1.1,
        ),
        0,
        -12,
      );
    });
  }

  /// The rest of the seventeen framed photographs: grandchildren, a dog, a
  /// cruise, and a fish she is holding up.
  void _deskPhotos() {
    for (final (i, x, w, h, a) in [
      (0, 476.0, 20.0, 26.0, -.06),
      (1, 494.0, 26.0, 20.0, .05),
      (2, 518.0, 18.0, 24.0, -.02),
      (3, 534.0, 24.0, 30.0, .07),
      (4, 486.0, 16.0, 16.0, .12),
      (5, 556.0, 18.0, 22.0, -.08),
    ]) {
      at(x + w / 2, 238, a, () {
        fill(
          _box('dph$i', -w / 2, -h, w, h),
          i.isEven ? _pinGold : _charcoal,
          2,
        );
        rect(
          Rect.fromLTWH(-w / 2 + 2.5, -h + 2.5, w - 5, h - 5),
          [
            const Color(0xFFB9D2D6),
            const Color(0xFFE7C9A0),
            const Color(0xFFCFE1DF),
          ][i % 3],
        );
        final heads = 1 + i % 3;
        for (var p = 0; p < heads; p++) {
          final px = -w / 2 + 6 + p * (w - 10) / math.max(1, heads - 1);
          dot(
            Offset(heads == 1 ? 0 : px, -h / 2 - 1),
            2.2,
            const Color(0xFFC99067),
          );
          rect(
            Rect.fromLTWH((heads == 1 ? 0 : px) - 2.4, -h / 2 + 1, 4.8, 5),
            [rust, _forest, _mustard][(p + i) % 3],
          );
        }
      });
    }
  }

  /// A desk lamp, on the far side, that has been on since the morning.
  void _lamp() {
    fill(_oval('lamp-pool', 578, 239, 26, 4), const Color(0xFFE9D9B0), 0);
    fill(_box('lamp-base', 566, 232, 26, 6), _forest, 2);
    seg(const Offset(579, 233), const Offset(566, 196), _forest, 4);
    seg(const Offset(566, 196), const Offset(586, 168), _forest, 4);
    pin(const Offset(566, 196));
    fill(
      _poly('lamp-shade', [574, 160, 600, 172, 596, 186, 568, 170]),
      _forest,
      3,
    );
  }

  // ------------------------------------------------------------ strategy

  /// Priya's desk, white, new, and the laminator, which is always warm.
  void _strategyDesk() {
    _desk(
      's-desk',
      const Color(0xFFF2F0EA),
      const Color(0xFFE1DED4),
      cream,
      trim: _forest,
    );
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
      rect(Rect.fromLTWH(84, 223, 68, out), _glossy);
      rect(Rect.fromLTWH(90, 225, 4, math.max(0, out - 4)), Colors.white);
    }
    // Stress balls with the company logo, stacked as a pyramid, unsqueezed.
    for (final (x, y) in [(194.0, 228.0), (208.0, 228.0), (201.0, 216.0)]) {
      fill(_oval('ball$x-$y', x, y, 7.6, 7.6), const Color(0xFF3D6680), 1.6);
      dot(Offset(x - 2, y - 2), 1.6, _tint(const Color(0xFF3D6680), .5));
    }
    // TEAMWORK, on a mug, for one.
    fill(_box('tw-mug', 418, 212, 22, 24), cream, 2);
    ring(const Offset(442, 224), 5, cream, 2.6);
    write(
      label('TEAM\nWORK', size: 4.4, color: _forest, spacing: .4, height: 1),
      429,
      224,
    );
    for (var k = 0; k < 6; k++) {
      fill(
        _box('lam$k', 460.0 + (k * 5 % 4), 232.0 - k * 3, 58, 12),
        const Color(0xFFF4F1E6),
        1.2,
      );
    }
    card(_box('p-plate', 248, 224, 96, 16), cream, _kraftEdge, 2);
    write(label('PRIYA · STRATEGY (ACTING)', size: 5.6, spacing: .5), 296, 232);
  }

  // ---------------------------------------------------------- conference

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
      rect(
        Rect.fromLTWH(262.0 + j * 83 % 330, 222.0 + j * 7 % 60, 4, 1.4),
        _shade(_kraft, .08),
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
    final name = label(
      cameraOn ? 'Keith · Strategy' : 'Keith · camera off',
      size: 6.5,
      color: cream,
      weight: FontWeight.w700,
      spacing: .3,
    );
    rect(Rect.fromLTWH(40, 145, name.width + 10, 10), const Color(0xFF1B2420));
    writeAt(name, 45, 145.5);
    if (cameraOn) {
      // One bar of signal, on a good day.
      for (var b = 0; b < 3; b++) {
        rect(
          Rect.fromLTWH(206.0 + b * 5, 56.0 - b * 3, 3, 4.0 + b * 3),
          b == 0 ? _mustard : const Color(0x991B2420),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DeskPainter old) => old.scene != scene;
}
