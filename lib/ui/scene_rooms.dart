part of 'office_scene.dart';

// ------------------------------------------------------------------ room

/// The room behind whoever is in it. Every department is its own place:
/// its own wall, floor and light, its own way of putting up a sign, and the
/// clutter that says who works there before anyone speaks.
class _RoomPainter extends _Cutout {
  _RoomPainter(super.clock, this.scene, this.sign);

  final String scene;
  final String sign;

  double get t => clock.t + _offset(_host(scene));

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    frameScene(canvas, size);
    switch (scene) {
      case 'whiteboard':
        _whiteboard();
      case 'conference' || 'conference_call':
        _conference(scene == 'conference_call');
      case 'it':
        _it();
      case 'accounting':
        _accounting();
      case 'strategy':
        _strategy();
      default:
        _reception();
    }
    c.restore();
  }

  // ------------------------------------------------------------ shared

  /// A drop ceiling, and a light panel that is mostly on.
  void _ceiling({bool flicker = false, double lampX = 250}) {
    const ceiling = Color(0xFFEDE9D8);
    fill(_box('ceiling', -4, -4, 608, 25), ceiling, 3);
    for (var x = 75.0; x < 600; x += 75) {
      seg(Offset(x, 0), Offset(x, 19), _shade(ceiling, .12), 1.2);
    }
    final k = t % 7.3;
    final off = flicker && ((k > 6.5 && k < 6.65) || (k > 6.8 && k < 6.9));
    fill(
      _box('lamp$lampX', lampX, 4, 130, 11),
      off ? const Color(0xFFCAC6B2) : const Color(0xFFFFFBE6),
      2,
    );
  }

  void _baseboard(Color floor, Color fleck, Color board) {
    rect(const Rect.fromLTWH(0, 250, 600, 43), floor);
    for (var j = 0; j < 48; j++) {
      rect(Rect.fromLTWH(7.0 + j * 97 % 590, 256.0 + j * 13 % 34, 3, 2), fleck);
    }
    fill(_box('baseboard', -4, 244, 608, 9), board, 2);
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

  // --------------------------------------------------------- reception

  /// The lobby: the one room with a window, a clock that says 11:58, and a
  /// plastic plant in better health than the real one.
  void _reception() {
    const wall = Color(0xFFBDCDB6);
    final stripe = Color.lerp(wall, cream, .16)!;
    rect(_wide, wall);
    for (var x = 8.0; x < 600; x += 46) {
      rect(Rect.fromLTWH(x, 20, 20, 154), stripe);
    }
    rect(const Rect.fromLTWH(0, 174, 600, 76), _shade(wall, .1));
    fill(_box('rail', -4, 168, 608, 7), Color.lerp(wall, cream, .45)!, 2);
    _ceiling();
    // Lobby tile, not carpet: visitors walk on this.
    rect(const Rect.fromLTWH(0, 250, 600, 43), const Color(0xFF8E8C7C));
    for (var x = 0.0; x < 600; x += 24) {
      for (var y = 250.0; y < 293; y += 24) {
        if (((x + y) / 24).round().isEven) {
          rect(Rect.fromLTWH(x, y, 24, 24), const Color(0xFF9C9A88));
        }
      }
    }
    fill(_box('baseboard', -4, 244, 608, 9), const Color(0xFF56644F), 2);

    _ficus();
    _notice();
    _lanyards();
    _clockFace(292, 60, .82);
    _awards();
    _window();
    _fern();
  }

  /// The company notice, framed in brass, which makes it official.
  void _notice() {
    fill(_box('notice-frame', 90, 34, 174, 108), const Color(0xFFB8964A), 4);
    rect(const Rect.fromLTWH(96, 40, 162, 96), cream);
    rect(const Rect.fromLTWH(96, 40, 162, 9), _forest);
    write(label('NOTICE', size: 6, color: cream, spacing: 2.4), 177, 44.5);
    write(
      label(sign, size: 12.5, spacing: 1.4, width: 148, height: 1.25),
      177,
      93,
    );
    for (final x in [100.0, 254.0]) {
      dot(Offset(x, 132), 1.6, _pinDark);
    }
  }

  /// Visitor lanyards on hooks. One hook is always empty.
  void _lanyards() {
    fill(_box('hook-bar', 98, 152, 104, 7), const Color(0xFF8C6A45), 2);
    for (var i = 0; i < 4; i++) {
      final x = 110.0 + i * 26;
      dot(Offset(x, 158), 2, _charcoal);
      if (i == 2) continue;
      final sway = .03 * math.sin(t * 1.1 + i);
      at(x, 158, sway, () {
        line(
          Path()
            ..moveTo(-1, 0)
            ..lineTo(-7, 28)
            ..moveTo(1, 0)
            ..lineTo(7, 28),
          i.isEven ? rust : _forest,
          2,
        );
        fill(_box('visitor$i', -9, 27, 18, 22), cream, 1.6);
        rect(const Rect.fromLTWH(-9, 27, 18, 5), rust);
        write(label('VISITOR', size: 3.2, color: ink, spacing: .2), 0, 38);
      });
    }
  }

  /// A certificate, and a trophy, for a year the company did well.
  void _awards() {
    at(446, 76, .02, () {
      fill(_box('cert', -24, -26, 48, 56), const Color(0xFF6B4A33), 3);
      rect(const Rect.fromLTWH(-20, -22, 40, 48), cream);
      write(
        label(
          'REGIONAL\nWORKPLACE\nOF THE YEAR',
          size: 3.6,
          family: display,
          weight: FontWeight.w400,
          spacing: .2,
          height: 1.15,
        ),
        0,
        -10,
      );
      write(
        label('FINALIST · 2004', size: 2.6, color: muted, spacing: .2),
        0,
        6,
      );
      dot(const Offset(0, 17), 4.4, _pinGold);
      dot(const Offset(0, 17), 2.4, _pinDark);
    });
    fill(_box('award-shelf', 418, 148, 56, 5), const Color(0xFF8C6A45), 2);
    // The cup, slightly tarnished.
    fill(_box('trophy-base', 434, 136, 24, 12), _charcoal, 2);
    fill(_box('trophy-stem', 443, 126, 6, 11), _pinGold, 1);
    fill(
      _cut(
        'trophy-cup',
        () => Path()
          ..moveTo(432, 106)
          ..lineTo(460, 106)
          ..quadraticBezierTo(460, 126, 446, 127)
          ..quadraticBezierTo(432, 126, 432, 106)
          ..close(),
      ),
      _pinGold,
      2,
    );
    ring(const Offset(431, 113), 4, _pinDark, 1.6);
    ring(const Offset(461, 113), 4, _pinDark, 1.6);
    rect(const Rect.fromLTWH(438, 140, 16, 4), _pinGold);
  }

  /// The lobby window, with blinds: the only blinds in the building that
  /// anyone opens.
  void _window() {
    fill(_box('window', 478, 32, 116, 152), cream, 4);
    c.save();
    const glass = Rect.fromLTWH(486, 41, 100, 134);
    c.clipRect(glass);
    rect(glass, const Color(0xFFCFE1DF));
    // The building across the street, which also has meetings.
    fill(_box('tower1', 488, 108, 30, 70), const Color(0xFFA6C0C0), 0);
    fill(_box('tower2', 522, 84, 34, 94), const Color(0xFF97B2B3), 0);
    fill(_box('tower3', 560, 122, 34, 56), const Color(0xFFB2C9C8), 0);
    for (var r = 0; r < 6; r++) {
      for (var q = 0; q < 3; q++) {
        rect(
          Rect.fromLTWH(526.0 + q * 10, 92.0 + r * 13, 5, 6),
          const Color(0xFFD6E5E2),
        );
      }
    }
    final drift = (t * 4) % 170;
    at(466 + drift, 70, 0, () {
      fill(_oval('cloud1', 0, 0, 20, 8), cream, 1.5);
      fill(_oval('cloud2', 14, -5, 12, 8), cream, 0);
    });
    c.restore();
    fill(_box('mullion', 533, 41, 6, 134), cream, 2);
    for (var i = 0; i < 7; i++) {
      fill(
        _box('slat$i', 482, 43.0 + i * 8, 108, 6),
        const Color(0xFFF2ECDB),
        1.6,
      );
    }
    final sway = 1.4 * math.sin(t * 1.3);
    seg(
      const Offset(581, 47),
      Offset(581 + sway, 128),
      const Color(0xFF9C9480),
      1.2,
    );
    dot(Offset(581 + sway, 131), 3.5, rust);
  }

  /// The Henderson fern: real, fourteen years old, browning at the tips.
  void _fern() {
    for (var i = 0; i < 7; i++) {
      final a = -1.0 + i * .33 + .03 * math.sin(t * 1.1 + i);
      final len = .78 + (i * 37 % 5) / 12;
      at(246, 214, a, () {
        c.scale(len);
        line(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(4, -30, 0, -60),
          _leafDark,
          1.6,
        );
        for (var k = 0; k < 7; k++) {
          final y = -10.0 - k * 7;
          final w = 9.0 - k * .9;
          // Brown at the edges; the heart is still green.
          final col = k >= 5 && i.isEven
              ? const Color(0xFFA0814E)
              : k.isEven
              ? _leafLight
              : _leafDark;
          for (final side in [-1.0, 1.0]) {
            at(side * .6, y, side * 1.0, () {
              fill(_oval('pinna$k', 0, -w / 2, 2.6, w / 2), col, .8);
            });
          }
        }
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

  /// The plastic ficus: every leaf the same green, every leaf perfect, and
  /// the price tag still on.
  void _ficus() {
    const trunk = Color(0xFF7A5A3A);
    seg(const Offset(40, 212), const Offset(38, 118), trunk, 4);
    seg(const Offset(39, 166), const Offset(62, 112), trunk, 3);
    seg(const Offset(39, 180), const Offset(14, 128), trunk, 3);
    // Three even tiers of identical leaves, all facing the room.
    const green = Color(0xFF4C8E58);
    const sheen = Color(0xFF7DB487);
    for (final (cx, cy, r, n) in [
      (38.0, 92.0, 30.0, 11),
      (16.0, 128.0, 22.0, 8),
      (62.0, 120.0, 24.0, 9),
    ]) {
      for (var i = 0; i < n; i++) {
        final a = i * 2 * math.pi / n;
        at(
          cx + r * .55 * math.cos(a),
          cy + r * .5 * math.sin(a),
          a + math.pi / 2,
          () {
            c.scale(.4);
            fill(_leaf(), green, 2);
            seg(const Offset(0, -8), const Offset(0, -46), sheen, 2.4);
          },
        );
      }
      fill(_oval('ficus-heart$cx', cx, cy, r * .4, r * .36), green, 1.5);
    }
    // The tag, which nobody has taken off.
    seg(const Offset(58, 140), const Offset(64, 156), ink, .6);
    at(66, 160, .3, () {
      fill(_box('price', -7, -3.5, 14, 8), cream, .8);
      write(label(r'$39', size: 3.8, spacing: 0), 0, .5);
    });
    card(
      _poly('ficus-pot', [16, 206, 62, 206, 58, 250, 20, 250]),
      const Color(0xFFE8E2D2),
      cream,
      3,
    );
    fill(_box('ficus-rim', 12, 202, 54, 7), const Color(0xFFD8D1BF), 2);
  }

  // ---------------------------------------------------------------- IT

  /// IT is in the middle of the building, so it has no window. It is lit by
  /// the panel overhead when the panel feels like it, and by the monitors.
  void _it() {
    const block = Color(0xFF7A8A86);
    final mortar = _tint(block, .14);
    rect(_wide, block);
    for (var row = 0; row < 15; row++) {
      final y = 18.0 + row * 16;
      seg(Offset(0, y), Offset(600, y), mortar, 1.4);
      final shift = row.isEven ? 0.0 : 22.0;
      for (var x = shift; x < 600; x += 44) {
        seg(Offset(x, y), Offset(x, y + 16), mortar, 1.4);
      }
    }
    _ceiling(flicker: true, lampX: 320);
    // A ceiling tile that came out to let a cable in, and never went back.
    rect(const Rect.fromLTWH(150, 0, 75, 19), const Color(0xFF26302C));
    line(
      Path()
        ..moveTo(170, 12)
        ..cubicTo(166, 40, 192, 44, 186, 64)
        ..moveTo(196, 14)
        ..cubicTo(204, 30, 180, 46, 196, 62),
      const Color(0xFF2B3A55),
      2.4,
    );
    _baseboard(
      const Color(0xFF7D827B),
      const Color(0xFF8C918A),
      const Color(0xFF4E5650),
    );
    // Where the monitors' light falls on the wall. The only warm thing here.
    c.drawPath(
      _poly('glow', [20, 248, 50, 92, 160, 70, 238, 248]),
      _fill..color = const Color(0x339ED68F),
    );
    _patchPanel();
    _junkShelf();
    _rack();
  }

  /// A patch panel, and what nineteen years of patching looks like.
  void _patchPanel() {
    fill(_box('patch', 228, 30, 92, 26), _charcoal, 3);
    for (var i = 0; i < 8; i++) {
      rect(Rect.fromLTWH(234.0 + i * 10.6, 38, 6, 5), const Color(0xFF1B2420));
    }
    const colours = [
      Color(0xFF3D6680),
      Color(0xFFE4BC55),
      Color(0xFFBFC3BD),
      Color(0xFFA9492B),
      Color(0xFF5D8360),
      Color(0xFF3D6680),
      Color(0xFFBFC3BD),
    ];
    for (var i = 0; i < colours.length; i++) {
      final x = 237.0 + i * 10.6;
      final sag = 40.0 + (i * 23 % 5) * 9;
      final end = 214.0 + (i * 37 % 7) * 13;
      line(
        Path()
          ..moveTo(x, 42)
          ..cubicTo(
            x - 30 + i * 4,
            42 + sag,
            end + 12,
            30 + sag * 1.6,
            end,
            132,
          )
          ..lineTo(end - 2, 160),
        colours[i],
        2,
      );
    }
    // And one that goes all the way across to the rack.
    line(
      Path()
        ..moveTo(302, 42)
        ..cubicTo(340, 120, 430, 110, 468, 70),
      const Color(0xFFE4BC55),
      2,
    );
  }

  /// A shelf of things IT is keeping, just in case: a fax machine, a clock
  /// nobody set after a power cut, and the box.
  void _junkShelf() {
    fill(_box('it-shelf', 196, 142, 116, 6), const Color(0xFF6C746E), 2);
    seg(const Offset(204, 148), const Offset(204, 160), _charcoal, 2);
    seg(const Offset(304, 148), const Offset(304, 160), _charcoal, 2);
    // Fax.
    fill(_box('fax', 200, 120, 40, 22), const Color(0xFFD9CFB4), 2);
    fill(_box('fax-tray', 206, 114, 28, 7), const Color(0xFFC4B999), 1);
    rect(const Rect.fromLTWH(222, 126, 12, 6), _charcoal);
    // The clock, flashing 12:00 since the power cut.
    fill(_box('led', 204, 98, 32, 14), const Color(0xFF1B2420), 2);
    if ((t * 1.6).floor().isEven) {
      write(
        label(
          '12:00',
          size: 8,
          color: const Color(0xFFE38A63),
          family: typed,
          weight: FontWeight.w700,
          spacing: .4,
        ),
        220,
        105,
      );
    }
    // The box.
    card(
      _box('dispose-box', 244, 98, 62, 44),
      const Color(0xFFC09B6B),
      _kraftEdge,
      3,
    );
    rect(const Rect.fromLTWH(244, 108, 62, 3), const Color(0xFFA9844F));
    at(275, 124, -.03, () {
      write(
        label(
          'HARDWARE DISPOSAL',
          size: 4.6,
          family: typed,
          weight: FontWeight.w700,
          spacing: 0,
        ),
        0,
        -4,
      );
      write(
        label(
          'DO NOT DISPOSE',
          size: 6,
          color: rust,
          family: typed,
          weight: FontWeight.w700,
          spacing: 0,
        ),
        0,
        4,
      );
    });
  }

  /// The server rack, with the sign printed on greenbar paper and taped to
  /// its door, because that is where people look.
  void _rack() {
    card(_box('rack', 452, 30, 140, 222), _charcoal, _charcoalEdge, 4);
    rect(const Rect.fromLTWH(460, 38, 124, 206), const Color(0xFF26332E));
    for (var r = 0; r < 6; r++) {
      final y = 170.0 + r * 12;
      fill(_box('unit$r', 464, y, 116, 9), const Color(0xFF3B4A44), 1);
      for (var i = 0; i < 3; i++) {
        final off = ((t * 3).floor() + i * 7 + r * 3) % 5 == 0;
        dot(
          Offset(472.0 + i * 7, y + 4.5),
          1.8,
          off
              ? const Color(0xFF46564F)
              : (i + r) % 4 == 0
              ? const Color(0xFFE38A63)
              : const Color(0xFF9ED68F),
        );
      }
      seg(
        Offset(500, y + 4.5),
        Offset(574, y + 4.5),
        const Color(0xFF26332E),
        2,
      );
    }
    // Continuous-feed paper, torn off at the perforation.
    at(522, 50, .025, () {
      fill(_box('greenbar', -58, 0, 116, 104), const Color(0xFFF4F1E3), 2);
      for (var b = 0; b < 6; b++) {
        rect(Rect.fromLTWH(-50, 6.0 + b * 16, 100, 8), const Color(0xFFDCE9D3));
      }
      for (var h = 0; h < 9; h++) {
        for (final x in [-54.0, 54.0]) {
          dot(Offset(x, 6.0 + h * 11.5), 1.5, const Color(0xFF26332E));
        }
      }
      write(
        label(
          sign,
          size: 11.5,
          family: typed,
          weight: FontWeight.w700,
          spacing: .2,
          width: 96,
          height: 1.2,
        ),
        0,
        52,
      );
    });
    tape(506, 50, -.1, 18);
    tape(540, 50, .12, 18);
  }

  // -------------------------------------------------------- accounting

  /// Accounting: wallpaper above, panelling below, warm lamplight, and
  /// twenty-seven years of keeping things.
  void _accounting() {
    const paper = Color(0xFFDCCBA3);
    rect(_wide, paper);
    // A small sprig, repeated, as wallpaper is.
    for (var y = 28.0; y < 170; y += 22) {
      for (var x = (y / 22).round().isEven ? 6.0 : 17.0; x < 600; x += 22) {
        dot(Offset(x, y), 1.4, const Color(0xFFC7B285));
        dot(Offset(x + 2.4, y - 2), 1, const Color(0xFFB6A06F));
      }
    }
    // Panelling, and the rail above it.
    const wood = Color(0xFF9C7553);
    rect(const Rect.fromLTWH(0, 166, 600, 84), wood);
    for (var x = 12.0; x < 600; x += 26) {
      seg(Offset(x, 168), Offset(x, 250), _shade(wood, .14), 1.4);
    }
    fill(_box('a-rail', -4, 160, 608, 8), const Color(0xFF7E5B3E), 2);
    _ceiling(lampX: 200);
    _baseboard(
      const Color(0xFF7B5D47),
      const Color(0xFF8A6A52),
      const Color(0xFF5A402E),
    );
    // The desk lamp's light on the wall.
    c.drawPath(
      _oval('lamp-glow', 548, 150, 62, 70),
      _fill..color = const Color(0x2EFFE7A8),
    );
    _sampler();
    _wallPhotos();
    _cabinet();
    _bookcase();
  }

  /// The sign, in cross-stitch, in a frame. Somebody made this.
  void _sampler() {
    fill(_box('sampler-frame', 26, 30, 182, 120), const Color(0xFF7E5B3E), 4);
    rect(const Rect.fromLTWH(33, 37, 168, 106), const Color(0xFFF6EEDA));
    // Aida cloth.
    for (var x = 36.0; x < 200; x += 5) {
      for (var y = 40.0; y < 142; y += 5) {
        rect(Rect.fromLTWH(x, y, .8, .8), const Color(0xFFE4D9BE));
      }
    }
    // A stitched border of little crosses.
    for (var i = 0; i < 31; i++) {
      for (final y in [43.0, 137.0]) {
        final x = 40.0 + i * 5.1;
        final col = i.isEven ? rust : _forest;
        seg(Offset(x - 1.6, y - 1.6), Offset(x + 1.6, y + 1.6), col, 1);
        seg(Offset(x + 1.6, y - 1.6), Offset(x - 1.6, y + 1.6), col, 1);
      }
    }
    write(
      label(
        sign,
        size: 11,
        color: _forest,
        family: typed,
        weight: FontWeight.w700,
        spacing: .4,
        width: 150,
        height: 1.25,
      ),
      117,
      90,
    );
    // And a small heart, because Judy.
    dot(const Offset(114, 127), 2, rust);
    dot(const Offset(118, 127), 2, rust);
    c.drawPath(
      _poly('heart', [112, 128, 120, 128, 116, 132.5]),
      _fill..color = rust,
    );
  }

  /// Some of the seventeen photographs. The rest are on the desk.
  void _wallPhotos() {
    for (final (i, x, y, w, h, a) in [
      (0, 230.0, 30.0, 26.0, 32.0, -.05),
      (1, 262.0, 34.0, 34.0, 26.0, .04),
      (2, 240.0, 70.0, 22.0, 22.0, .08),
    ]) {
      at(x + w / 2, y + h / 2, a, () {
        fill(_box('wph$i', -w / 2, -h / 2, w, h), const Color(0xFF6B4A33), 2);
        rect(
          Rect.fromLTWH(-w / 2 + 3, -h / 2 + 3, w - 6, h - 6),
          const Color(0xFFB9D2D6),
        );
        rect(
          Rect.fromLTWH(-w / 2 + 3, h / 2 - 9, w - 6, 6),
          const Color(0xFF8AA87E),
        );
        for (var p = 0; p < 2 + i % 2; p++) {
          final px = -w / 2 + 8 + p * 7.0;
          dot(Offset(px, h / 2 - 13), 2.4, const Color(0xFFC99067));
          rect(
            Rect.fromLTWH(px - 2.6, h / 2 - 11, 5.2, 5),
            [rust, _forest, _mustard][p],
          );
        }
      });
    }
  }

  /// A filing cabinet with one drawer that will not quite close, and in it,
  /// the file everyone is looking for.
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
    const tags = ['MISC', 'MISC (2)', '1998–2009'];
    for (var d = 0; d < 3; d++) {
      final y = 120.0 + d * 42;
      final ajar = d == 1 ? 3.0 : 0.0;
      if (d == 1) {
        for (var s = 0; s < 3; s++) {
          fill(_box('papers$s', 232.0 + s * 14, y - 6 + s, 12, 10), cream, 1);
        }
        // A folder tab, standing up out of the drawer.
        at(270, y - 4, .06, () {
          fill(_box('tab', -16, -8, 32, 12), manila, 1.4);
          write(
            label(
              'OLD / DO NOT USE',
              size: 2.9,
              family: typed,
              weight: FontWeight.w700,
              spacing: 0,
            ),
            0,
            -2.4,
          );
        });
      }
      fill(
        _box('drawer$d', 228 - ajar, y + ajar, 60, 36),
        _shade(metal, .06),
        2,
      );
      fill(_box('pull$d', 249 - ajar, y + 9 + ajar, 18, 5), ink, 1);
      fill(_box('tag$d', 246 - ajar, y + 18 + ajar, 24, 10), cream, 0);
      write(
        label(
          tags[d],
          size: 3.4,
          family: typed,
          weight: FontWeight.w700,
          spacing: 0,
        ),
        258 - ajar,
        y + 23 + ajar,
      );
    }
  }

  /// Every year in a binder. Some years needed two.
  void _bookcase() {
    card(
      _box('bookcase', 452, 26, 144, 226),
      const Color(0xFF7E5B3E),
      const Color(0xFFB08A66),
      4,
    );
    const spines = [
      rust,
      _forest,
      Color(0xFF3D6680),
      _mustard,
      Color(0xFF6E4A66),
      Color(0xFF8E9B84),
      cream,
    ];
    var year = 1996;
    for (var s = 0; s < 3; s++) {
      final floor = 92.0 + s * 66;
      rect(Rect.fromLTWH(458, floor - 60, 132, 60), const Color(0xFF5E422D));
      var x = 460.0;
      var i = s * 3;
      while (x < 584) {
        final w = 10.0 + (i * 7 % 4) * 1.6;
        final h = 50.0 - (i * 5 % 3) * 4;
        final lean = i % 9 == 4 ? -.12 : 0.0;
        // Overstuffed: the paper shows at the top.
        at(x + w / 2, floor, lean, () {
          rect(Rect.fromLTWH(-w / 2 + 1, -h - 2, w - 2, 4), cream);
          fill(_box('spine$i', -w / 2, -h, w, h), spines[i % spines.length], 1);
          rect(Rect.fromLTWH(-w / 2 + 2, -h + 8, w - 4, 9), cream);
          at(0, -h + 12.5, -math.pi / 2, () {
            write(
              label(
                '$year',
                size: 3.6,
                family: typed,
                weight: FontWeight.w700,
                spacing: 0,
              ),
              0,
              0,
            );
          });
        });
        if (i % 4 != 2) year++;
        x += w + 1;
        i++;
      }
      fill(_box('shelf$s', 456, floor, 136, 5), const Color(0xFF8C6A45), 1.5);
    }
    // On top: the box everything else goes in.
    card(
      _box('misc-box', 478, 2, 64, 26),
      const Color(0xFFC09B6B),
      _kraftEdge,
      2,
    );
  }

  // ---------------------------------------------------------- strategy

  /// Strategy: new carpet, a whiteboard of charts about charts, and the
  /// poster that says so.
  void _strategy() {
    const wall = Color(0xFFC7D2D8);
    rect(_wide, wall);
    rect(const Rect.fromLTWH(0, 190, 600, 60), _shade(wall, .06));
    _ceiling(lampX: 170);
    // Carpet tiles, laid in the pattern a consultant recommended.
    rect(const Rect.fromLTWH(0, 250, 600, 43), const Color(0xFF4F7277));
    for (var x = 0.0; x < 600; x += 30) {
      for (var y = 250.0; y < 293; y += 15) {
        if (((x / 30) + (y / 15)).round().isEven) {
          rect(Rect.fromLTWH(x, y, 30, 15), const Color(0xFF5E8287));
        }
      }
    }
    fill(_box('baseboard', -4, 244, 608, 9), const Color(0xFF6E7F86), 2);
    _motivational();
    _chartBoard();
    _keithsDoor();
    _easel();
  }

  /// A mountain at sunset, a word in capitals, and the sign beneath it.
  void _motivational() {
    fill(_box('moti', 22, 28, 178, 150), const Color(0xFF1E2522), 4);
    c.save();
    const photo = Rect.fromLTWH(32, 38, 158, 70);
    c.clipRect(photo);
    rect(photo, const Color(0xFFE7A86B));
    rect(const Rect.fromLTWH(32, 38, 158, 26), const Color(0xFFD9805A));
    dot(const Offset(146, 76), 13, const Color(0xFFF6D58A));
    fill(
      _poly('mtn1', [20, 110, 92, 52, 168, 110]),
      const Color(0xFF4A3A4E),
      0,
    );
    fill(
      _poly('mtn2', [92, 110, 150, 66, 210, 110]),
      const Color(0xFF34283A),
      0,
    );
    fill(
      _poly('snow', [80, 63, 92, 52, 104, 63, 96, 60, 92, 64, 87, 60]),
      cream,
      0,
    );
    // Somebody at the top, with a flag, who made it.
    seg(const Offset(92, 52), const Offset(92, 42), cream, 1);
    fill(_poly('flag', [92, 42, 100, 45, 92, 48]), rust, 0);
    c.restore();
    write(
      label(
        'SYNERGY',
        size: 13,
        color: cream,
        family: display,
        weight: FontWeight.w400,
        spacing: 4,
      ),
      111,
      122,
    );
    seg(const Offset(70, 133), const Offset(152, 133), _mustard, 1);
    write(
      label(
        sign,
        size: 8.6,
        color: cream,
        family: prose,
        style: FontStyle.italic,
        weight: FontWeight.w400,
        spacing: .3,
        width: 150,
        height: 1.3,
      ),
      111,
      154,
    );
  }

  /// A whiteboard of the kind of chart that is mostly arrows.
  void _chartBoard() {
    fill(_box('wb-small', 208, 26, 254, 84), const Color(0xFFB4BAB6), 3);
    rect(const Rect.fromLTWH(212, 30, 246, 76), const Color(0xFFFBFBF6));
    // Synergy against alignment. Up and to the right is good, apparently.
    seg(const Offset(226, 98), const Offset(226, 38), ink, 1.4);
    seg(const Offset(226, 98), const Offset(314, 98), ink, 1.4);
    seg(
      const Offset(270, 40),
      const Offset(270, 96),
      ink.withValues(alpha: .4),
      1,
    );
    seg(
      const Offset(228, 68),
      const Offset(312, 68),
      ink.withValues(alpha: .4),
      1,
    );
    at(219, 68, -math.pi / 2, () {
      write(label('ALIGNMENT', size: 4.4, spacing: .6), 0, 0);
    });
    write(label('SYNERGY', size: 4.4, spacing: .6), 270, 102.5);
    for (final (x, y) in [(244.0, 86.0), (256.0, 78.0), (284.0, 82.0)]) {
      dot(Offset(x, y), 2, _forest);
    }
    dot(const Offset(298, 48), 2.6, rust);
    ring(const Offset(298, 48), 8, rust, 1.2);
    write(label('US!', size: 5, color: rust, spacing: .4), 299, 62);
    // On the far side, a line that goes up, then an arrow off the board.
    line(
      Path()
        ..moveTo(414, 92)
        ..lineTo(426, 84)
        ..lineTo(434, 88)
        ..lineTo(452, 44),
      _forest,
      1.6,
    );
    line(
      Path()
        ..moveTo(445, 46)
        ..lineTo(452, 44)
        ..lineTo(453, 51),
      _forest,
      1.6,
    );
    write(label('Q5', size: 6, color: _forest, spacing: .4), 444, 36);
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
    write(
      label('KEITH · STRATEGY', size: 6.5, color: cream, spacing: .8),
      526,
      172,
    );
    fill(_round('k-handle', 552, 198, 20, 6, 3), _pinGold, 2);
    at(526, 92, -.08 + .03 * math.sin(t * 1.7), () {
      fill(_box('k-note', -18, -14, 36, 30), _mustard, 2);
      write(label('AT\nOFFSITE', size: 6.5), 0, 1);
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
    write(label('SYN-\nERGY?', size: 9, color: _forest, spacing: 1), 258, 146);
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

  // -------------------------------------------------------- conference

  /// The large conference room: a projector screen, bunting, and a clock
  /// that still says 11:58 although it is now lunch.
  void _conference(bool cameraOn) {
    const wall = Color(0xFFC9C3B2);
    final stripe = Color.lerp(wall, cream, .16)!;
    rect(_wide, wall);
    for (var x = 8.0; x < 600; x += 46) {
      rect(Rect.fromLTWH(x, 20, 20, 154), stripe);
    }
    rect(const Rect.fromLTWH(0, 174, 600, 76), _shade(wall, .1));
    fill(_box('rail', -4, 168, 608, 7), Color.lerp(wall, cream, .45)!, 2);
    _ceiling();
    _baseboard(
      const Color(0xFF6E7D69),
      const Color(0xFF808F7A),
      const Color(0xFF56644F),
    );
    _clockFace(568, 56, .78);

    // The pull-down screen, and what is projected on it.
    fill(_box('scr-case', 22, 24, 220, 9), _charcoal, 3);
    fill(_box('scr', 28, 32, 208, 136), const Color(0xFFF7F4EA), 3);
    fill(_box('scr-bar', 26, 166, 212, 5), _charcoal, 2);
    seg(const Offset(132, 171), const Offset(132, 184), ink, 1);
    dot(const Offset(132, 186), 2.6, rust);
    rect(_projection, const Color(0xFF2E3A36));
    if (cameraOn) {
      // Keith's background, which is the lobby, downstairs.
      c.save();
      c.clipRect(_projection);
      const lobby = Color(0xFFBDCDB6);
      rect(_projection, lobby);
      for (var x = 40.0; x < 226; x += 24) {
        rect(Rect.fromLTWH(x, 44, 10, 74), Color.lerp(lobby, cream, .16)!);
      }
      rect(const Rect.fromLTWH(36, 118, 190, 40), _shade(lobby, .1));
      at(72, 56, -.02, () {
        fill(_box('lobby-sign', -24, 0, 48, 30), cream, 1.5);
        write(
          label(
            'PLEASE SIGN IN.\nPLEASE SIGN OUT.\nPLEASE.',
            size: 4.6,
            spacing: .3,
          ),
          0,
          15,
        );
      });
      for (var i = 0; i < 6; i++) {
        at(206, 150, -.9 + i * .36, () {
          c.scale(.42);
          fill(_leaf(), i.isEven ? _leafLight : _leafDark, 2);
        });
      }
      fill(_box('lobby-pot', 198, 148, 16, 12), const Color(0xFFB9704E), 1);
      c.restore();
    } else {
      fill(_oval('k-tile', 131, 96, 24, 24), _forest, 0);
      write(label('K', size: 24, color: cream, spacing: 0), 131, 96);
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
    write(label(sign, size: 9.5, spacing: 1.2, width: 168), 419, 65);
  }

  // -------------------------------------------------------- whiteboard

  /// Priya's luncheon status board, in close-up. A marker keeps circling
  /// the item she would most like someone else to fix.
  void _whiteboard() {
    rect(_wide, const Color(0xFFB9C5CC));
    fill(_box('wb-frame', 20, 14, 560, 248), const Color(0xFFB4BAB6), 4);
    rect(const Rect.fromLTWH(28, 22, 544, 228), const Color(0xFFFBFBF6));
    final heading = label(sign, size: 20, color: _forest, spacing: 2);
    writeAt(heading, 52, 36);
    line(
      Path()
        ..moveTo(52, 66)
        ..quadraticBezierTo(52 + heading.width / 2, 72, 52 + heading.width, 64),
      _forest,
      2.4,
    );
    final items = [
      for (final item in ['1. FOOD', '2. CALL W/ KEITH', '3. PEOPLE'])
        label(item, size: 15, spacing: 1.2),
    ];
    for (var i = 0; i < items.length; i++) {
      final y = 94.0 + i * 46;
      writeAt(items[i], 60, y);
      final x = 60 + items[i].width + 16;
      seg(Offset(x, y + 2), Offset(x + 18, y + 20), rust, 3.2);
      seg(Offset(x + 18, y + 2), Offset(x, y + 20), rust, 3.2);
    }
    writeAt(
      label('RSVPs:\nME\nKEITH (?)', size: 12, color: rust, spacing: 1),
      404,
      96,
    );
    at(478, 190, -.1, () {
      fill(_box('wb-sticky', -32, -24, 64, 52), _pink, 2);
      write(label('HELP!!\n—P', size: 11, spacing: .6), 0, 0);
    });
    dot(const Offset(478, 168), 4.5, rust);

    // Marker tray, with the markers that still work.
    fill(_box('wb-tray', 20, 252, 560, 10), const Color(0xFF9DA39F), 2);
    fill(_round('mk1', 90, 244, 42, 8, 3), _forest, 1);
    fill(_round('mk2', 150, 245, 42, 8, 3), ink, 1);

    // The circle, being drawn, again.
    final item = items[1];
    final circle = _cut(
      'wb-ring',
      () => Path()..addOval(Rect.fromLTWH(46, 128, item.width + 70, 40)),
      amp: 1.4,
    );
    final p = t % 5.2;
    final drawn = _ease(.2, 2.4, p);
    if (p < 4.6 && drawn > 0) {
      final metric = circle.computeMetrics().first;
      line(metric.extractPath(0, metric.length * drawn), rust, 2.6);
      final tip = metric.getTangentForOffset(metric.length * drawn)!;
      // Held from outside the ring, so the item itself stays readable.
      final out = tip.position - circle.getBounds().center;
      final lean = math.atan2(out.dy * 3, out.dx) + math.pi / 2;
      at(tip.position.dx, tip.position.dy, lean, () {
        fill(_round('mk-live', -4, -34, 8, 30, 3), rust, 2);
        fill(_box('mk-tip', -2, -6, 4, 6), ink, 0);
        fill(_oval('mk-hand', 0, -30, 11, 10), const Color(0xFFC99067), 2);
      });
    }
  }

  @override
  bool shouldRepaint(_RoomPainter old) =>
      old.scene != scene || old.sign != sign;
}
