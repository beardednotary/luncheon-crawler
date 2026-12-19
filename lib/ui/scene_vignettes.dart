part of 'office_scene.dart';

// ------------------------------------------------------------- vignettes

/// Small pictures of the building, passed between encounters. Nobody is in
/// them: the room tells the story, so the type is large enough to read in
/// a snapshot on a phone.
class _VignettePainter extends _Cutout {
  _VignettePainter(super.clock, this.scene);

  final String scene;

  double get t => clock.t;

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    frameScene(canvas, size);
    switch (scene) {
      case 'copier':
        _copier();
      case 'break_room':
        _breakRoom();
      case 'employee_of_month':
        _employeeOfTheMonth();
      case 'org_chart':
        _orgChart();
    }
    c.restore();
  }

  /// A plain corridor wall and floor, for things hung in corridors.
  void _corridor(Color wall, {double floorAt = 262}) {
    rect(_wide, wall);
    rect(
      Rect.fromLTWH(0, floorAt, 600, 293 - floorAt),
      const Color(0xFF6E7D69),
    );
    fill(
      _box('v-base-$floorAt', -4, floorAt - 6, 608, 8),
      _shade(wall, .35),
      2,
    );
  }

  // ------------------------------------------------------------- copier

  /// The second-floor copier, and its sign, which several people have
  /// helpfully corrected.
  void _copier() {
    _corridor(const Color(0xFFC9C3B2), floorAt: 258);
    // The machine.
    card(_box('copier', 150, 104, 300, 158), const Color(0xFFE2DED2), cream, 5);
    fill(_box('copier-lid', 144, 92, 312, 18), const Color(0xFFCFCABB), 3);
    for (var d = 0; d < 2; d++) {
      fill(
        _box('copier-drawer$d', 162, 214.0 + d * 22, 276, 18),
        const Color(0xFFD3CEC0),
        1.5,
      );
      fill(_box('copier-pull$d', 280, 220.0 + d * 22, 40, 5), _charcoal, 1);
    }
    // The panel, and the light that means it knows.
    fill(_box('copier-panel', 372, 112, 70, 34), _charcoal, 2);
    rect(const Rect.fromLTWH(378, 118, 38, 16), const Color(0xFF5F806E));
    write(
      label(
        'E-04',
        size: 9,
        color: const Color(0xFFE4EFD9),
        family: typed,
        weight: FontWeight.w700,
        spacing: .4,
      ),
      397,
      126,
    );
    dot(
      const Offset(430, 126),
      3.4,
      (t * 1.4).floor().isEven
          ? const Color(0xFFE38A63)
          : const Color(0xFF6E4A3A),
    );

    // The sign.
    at(262, 160, -.025, () {
      fill(_box('ooo', -96, -48, 192, 98), cream, 3);
      write(label('OUT OF', size: 22, spacing: 1.2, family: _sans), -38, -22);
      final order = label('ORDER', size: 22, spacing: 1.2, family: _sans);
      write(order, 46, -22);
      // Struck out, firmly.
      seg(
        Offset(46 - order.width / 2 - 2, -21),
        Offset(46 + order.width / 2 + 2, -23),
        ink,
        2.6,
      );
      // Then, by hand, three times, each crossing out the last.
      final toner = label(
        'TONER',
        size: 17,
        color: const Color(0xFF2B3A55),
        family: prose,
        style: FontStyle.italic,
        weight: FontWeight.w400,
        spacing: .4,
      );
      write(toner, 44, 4);
      seg(
        Offset(44 - toner.width / 2, 5),
        Offset(44 + toner.width / 2, 3),
        const Color(0xFF2B3A55),
        1.6,
      );
      at(-34, 6, -.05, () {
        final paper = label(
          'PAPER',
          size: 17,
          color: rust,
          family: display,
          weight: FontWeight.w400,
          spacing: .6,
        );
        write(paper, 0, 0);
        seg(Offset(-paper.width / 2, 1), Offset(paper.width / 2, -1), rust, 2);
      });
      at(10, 32, .03, () {
        write(
          label(
            'OPTIONS',
            size: 19,
            color: _forest,
            family: prose,
            style: FontStyle.italic,
            weight: FontWeight.w700,
            spacing: .8,
          ),
          0,
          0,
        );
      });
    });
    tape(186, 112, -.2);
    tape(338, 110, .15);
    // A sticky note from IT, which has been told.
    at(196, 236, .06, () {
      fill(_box('v-sticky', -30, -22, 60, 44), _mustard, 2);
      write(
        label(
          'ticket\nraised\n—G',
          size: 11,
          family: prose,
          style: FontStyle.italic,
          weight: FontWeight.w400,
          spacing: 0,
          height: 1.15,
        ),
        0,
        0,
      );
    });
  }

  // --------------------------------------------------------- break room

  /// The break room counter. Somebody's birthday was on Friday.
  void _breakRoom() {
    rect(_wide, const Color(0xFFD9D4C2));
    // Backsplash tiles.
    for (var x = 0.0; x < 600; x += 22) {
      for (var y = 120.0; y < 204; y += 22) {
        rect(Rect.fromLTWH(x + 1, y + 1, 20, 20), const Color(0xFFE9E5D6));
      }
    }
    // A cupboard above, with a note on it.
    card(
      _box('cupboard', 84, 36, 300, 74),
      const Color(0xFF9DB0A6),
      _tint(const Color(0xFF9DB0A6)),
      3,
    );
    seg(
      const Offset(234, 40),
      const Offset(234, 106),
      _shade(const Color(0xFF9DB0A6), .2),
      2,
    );
    at(300, 72, .05, () {
      fill(_box('dishes', -36, -16, 72, 30), cream, 1.5);
      write(
        label(
          'PLEASE LABEL\nYOUR FOOD',
          size: 7.4,
          family: _sans,
          spacing: .4,
          height: 1.15,
        ),
        0,
        -1,
      );
    });
    // The counter.
    fill(_box('counter-top', -4, 200, 608, 12), const Color(0xFFCFC4A6), 3);
    card(
      _box('counter', -4, 210, 608, 90),
      const Color(0xFF8E6E4F),
      const Color(0xFFB08A66),
      3,
    );

    // The cake, in its clamshell, lid up.
    fill(
      _poly('cake-lid', [140, 196, 360, 196, 350, 128, 150, 128]),
      const Color(0x55EDF4F2),
      0,
    );
    seg(
      const Offset(150, 128),
      const Offset(350, 128),
      const Color(0x88EDF4F2),
      1.4,
    );
    fill(_box('cake-board', 124, 196, 250, 8), const Color(0xFFC8CCC6), 2);
    // A slice gone from the corner, cut neatly, by someone with standards.
    fill(
      _poly('cake', [
        134,
        196,
        364,
        196,
        364,
        156,
        166,
        156,
        166,
        172,
        134,
        172,
      ]),
      const Color(0xFFFBF6EA),
      2,
    );
    rect(const Rect.fromLTWH(134, 168, 32, 28), const Color(0xFFE4C9A0));
    for (var i = 0; i < 16; i++) {
      dot(Offset(172.0 + i * 12, 158), 3, rust);
    }
    for (var i = 0; i < 18; i++) {
      dot(Offset(140.0 + i * 12.6, 194), 2.6, _forest);
    }
    write(
      label(
        'HAPPY BIRTHDAY',
        size: 13,
        color: _forest,
        family: display,
        weight: FontWeight.w400,
        spacing: .6,
      ),
      262,
      170,
    );
    write(
      label(
        'KEITH!',
        size: 15,
        color: rust,
        family: display,
        weight: FontWeight.w400,
        spacing: 1.4,
      ),
      262,
      185,
    );
    // The knife.
    at(116, 194, -.12, () {
      fill(_round('knife', -36, -2, 40, 5, 2), const Color(0xFFC8CCC6), 1);
      fill(_round('knife-h', 2, -3, 22, 7, 3), _charcoal, 1);
    });

    // His slice, saved, wrapped, waiting.
    fill(_oval('plate', 432, 196, 46, 8), cream, 2);
    fill(
      _poly('slice', [404, 194, 456, 194, 456, 172, 404, 172]),
      const Color(0xFFFBF6EA),
      1.5,
    );
    rect(const Rect.fromLTWH(404, 180, 52, 14), const Color(0xFFE4C9A0));
    c.drawPath(
      _poly('film', [398, 196, 464, 196, 460, 166, 402, 166]),
      _fill..color = const Color(0x40EDF4F2),
    );
    at(432, 146, -.04, () {
      fill(_box('saved', -36, -18, 72, 36), _mustard, 2);
      write(
        label(
          'SAVED FOR\nKEITH :)',
          size: 11,
          family: prose,
          style: FontStyle.italic,
          weight: FontWeight.w400,
          spacing: 0,
          height: 1.15,
        ),
        0,
        0,
      );
    });
    // The card the team signed, standing, a little open.
    fill(
      _poly('bcard-back', [480, 198, 518, 198, 514, 140, 486, 144]),
      const Color(0xFFDDE6E4),
      1.5,
    );
    fill(_poly('bcard', [470, 198, 504, 198, 506, 146, 472, 142]), cream, 2);
    write(
      label(
        'We\nmissed\nyou!',
        size: 9,
        color: rust,
        family: display,
        weight: FontWeight.w400,
        spacing: 0,
        height: 1.1,
      ),
      488,
      170,
    );
  }

  // -------------------------------------------------- employee of month

  /// A corridor board in Accounts, put up in 1998 for a programme that
  /// ran for one month.
  void _employeeOfTheMonth() {
    _corridor(const Color(0xFFDCCBA3), floorAt: 276);
    for (var y = 22.0; y < 276; y += 22) {
      for (var x = (y / 22).round().isEven ? 6.0 : 17.0; x < 600; x += 22) {
        dot(Offset(x, y), 1.4, const Color(0xFFC7B285));
      }
    }
    card(
      _box('eotm', 112, 18, 376, 250),
      const Color(0xFF6B4A33),
      const Color(0xFF9C7553),
      5,
    );
    rect(const Rect.fromLTWH(122, 28, 356, 230), const Color(0xFF7E5B3E));
    fill(_box('eotm-title', 170, 32, 260, 30), _pinGold, 2);
    write(
      label(
        'EMPLOYEE OF THE MONTH',
        size: 13,
        color: const Color(0xFF3A2A1E),
        family: display,
        weight: FontWeight.w400,
        spacing: 1.2,
      ),
      300,
      42,
    );
    write(
      label(
        '1998',
        size: 8,
        color: const Color(0xFF3A2A1E),
        family: typed,
        weight: FontWeight.w700,
        spacing: 2,
      ),
      300,
      55,
    );
    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', //
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
    ];
    for (var i = 0; i < 12; i++) {
      final x = 132.0 + (i % 4) * 86;
      final y = 70.0 + (i ~/ 4) * 62;
      fill(_box('eotm-frame$i', x, y, 76, 46), const Color(0xFF3A2A1E), 1.5);
      if (i == 2) {
        _martin(Rect.fromLTWH(x + 3, y + 3, 70, 40));
      } else {
        rect(Rect.fromLTWH(x + 3, y + 3, 70, 40), const Color(0xFFEDE4CC));
      }
      fill(_box('eotm-tag$i', x + 14, y + 48, 48, 10), _pinGold, 1);
      write(
        label(
          i == 2 ? 'M. HENDERSON' : months[i],
          size: i == 2 ? 5.4 : 6.4,
          color: const Color(0xFF3A2A1E),
          family: typed,
          weight: FontWeight.w700,
          spacing: i == 2 ? 0 : 1,
        ),
        x + 38,
        y + 53,
      );
    }
  }

  /// Martin Henderson, Accounts, in March 1998: wide tie, large glasses,
  /// a moustache, and a calculator, held up as if it were the award.
  void _martin(Rect photo) {
    c.save();
    c.clipRect(photo);
    rect(photo, const Color(0xFF7D93A8));
    dot(photo.center + const Offset(14, -6), 16, const Color(0xFF8DA2B6));
    at(photo.center.dx - 4, photo.top + 4, 0, () {
      c.scale(.19);
      // Shoulders, shirt and the tie.
      fill(
        _poly('mh-suit', [
          -80,
          210,
          -70,
          150,
          -24,
          132,
          24,
          132,
          70,
          150,
          80,
          210,
        ]),
        const Color(0xFF5B4E44),
        0,
      );
      fill(_poly('mh-shirt', [-22, 132, 22, 132, 0, 186]), cream, 0);
      fill(
        _poly('mh-tie', [-9, 136, 9, 136, 16, 200, 0, 214, -16, 200]),
        rust,
        0,
      );
      for (var d = 0; d < 4; d++) {
        dot(Offset(0, 154.0 + d * 14), 3.4, _mustard);
      }
      // Head, side parting, moustache, glasses.
      fill(_box('mh-neck', -12, 104, 24, 32), const Color(0xFFD6A988), 0);
      fill(_round('mh-head', -34, 26, 68, 86, 30), const Color(0xFFE0B596), 0);
      fill(
        _poly('mh-hair', [
          -36,
          60,
          -34,
          30,
          -6,
          18,
          30,
          24,
          38,
          56,
          30,
          40,
          -8,
          34,
        ]),
        const Color(0xFF6B4E36),
        0,
      );
      fill(_round('mh-tache', -16, 82, 32, 9, 4), const Color(0xFF6B4E36), 0);
      for (final x in [-15.0, 15.0]) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, 64), width: 26, height: 24),
            const Radius.circular(8),
          ),
          _stroke
            ..color = const Color(0xFF3A2A1E)
            ..strokeWidth = 3,
        );
        dot(Offset(x, 64), 3, ink);
      }
      seg(
        const Offset(-2, 64),
        const Offset(2, 64),
        const Color(0xFF3A2A1E),
        3,
      );
      // The calculator.
      fill(_round('mh-calc', 26, 140, 44, 60, 4), _charcoal, 0);
      rect(const Rect.fromLTWH(32, 146, 32, 12), const Color(0xFFB9C9A8));
      fill(_oval('mh-hand', 30, 196, 14, 11), const Color(0xFFE0B596), 0);
    });
    c.restore();
  }

  // ---------------------------------------------------------- org chart

  /// The fourth-floor organisation chart, revised in 2019, which has only
  /// one name in Strategy.
  void _orgChart() {
    rect(_wide, const Color(0xFFC7D2D8));
    // Corkboard.
    card(
      _box('cork-frame', 96, 2, 408, 290),
      const Color(0xFF8C6A45),
      const Color(0xFFB08A66),
      4,
    );
    rect(const Rect.fromLTWH(104, 10, 392, 274), const Color(0xFFC49A6C));
    for (var j = 0; j < 140; j++) {
      rect(
        Rect.fromLTWH(106.0 + j * 89 % 388, 12.0 + j * 37 % 270, 2, 2),
        j.isEven ? const Color(0xFFB38959) : const Color(0xFFD2AC7E),
      );
    }
    at(300, 148, .006, () {
      fill(_box('chart-sheet', -186, -128, 372, 258), cream, 2);
      write(
        label(
          'STRATEGY & SUPPORT · REV. 2019',
          size: 8,
          color: muted,
          family: typed,
          weight: FontWeight.w700,
          spacing: .6,
        ),
        0,
        -114,
      );

      void box(
        String key,
        Rect r,
        String name,
        String title, {
        Color edge = ink,
      }) {
        fill(_box('ob-$key', r.left, r.top, r.width, r.height), _glossy, 1);
        c.drawRect(
          r,
          _stroke
            ..color = edge
            ..strokeWidth = 1.4,
        );
        write(
          label(
            name,
            size: 12.5,
            family: display,
            weight: FontWeight.w400,
            spacing: .6,
          ),
          r.center.dx,
          r.top + 12,
        );
        write(
          label(
            title,
            size: 9,
            color: muted,
            family: prose,
            style: FontStyle.italic,
            weight: FontWeight.w400,
            spacing: 0,
            width: r.width - 8,
            height: 1.15,
          ),
          r.center.dx,
          r.top + 29,
        );
      }

      // Keith, three times, each reporting to the one above.
      const k1 = Rect.fromLTWH(-48, -98, 132, 44);
      const k2 = Rect.fromLTWH(-48, -34, 132, 44);
      const k3 = Rect.fromLTWH(-48, 30, 132, 44);
      seg(
        Offset(k1.center.dx, k1.bottom),
        Offset(k2.center.dx, k2.top),
        ink,
        1.4,
      );
      seg(
        Offset(k2.center.dx, k2.bottom),
        Offset(k3.center.dx, k3.top),
        ink,
        1.4,
      );
      box('k1', k1, 'KEITH', 'Head of Strategy');
      box('k2', k2, 'KEITH', 'Strategy Lead (Interim)');
      box('k3', k3, 'KEITH', 'Luncheon Committee Chair');

      // Accounts, off to one side, as it has always been.
      const acc = Rect.fromLTWH(-176, -34, 112, 64);
      seg(Offset(acc.center.dx, acc.top), const Offset(-120, -76), ink, 1.4);
      seg(const Offset(-120, -76), Offset(k1.left, -76), ink, 1.4);
      fill(
        _box('ob-acc', acc.left, acc.top, acc.width, acc.height),
        _glossy,
        1,
      );
      c.drawRect(
        acc,
        _stroke
          ..color = ink
          ..strokeWidth = 1.4,
      );
      write(
        label(
          'ACCOUNTS',
          size: 10.5,
          family: display,
          weight: FontWeight.w400,
          spacing: .8,
        ),
        acc.center.dx,
        acc.top + 11,
      );
      writeAt(
        label(
          'Judy (Acting Mgr)\nM. Henderson',
          size: 9,
          color: muted,
          family: prose,
          style: FontStyle.italic,
          weight: FontWeight.w400,
          spacing: 0,
          align: TextAlign.left,
          height: 1.35,
        ),
        acc.left + 8,
        acc.top + 24,
      );

      // Priya, on a dotted line to all three of him.
      const p = Rect.fromLTWH(30, 88, 146, 36);
      for (final k in [k1, k2, k3]) {
        _dotted(Offset(k.right, k.center.dy), Offset(150, k.center.dy));
      }
      _dotted(const Offset(150, -76), const Offset(150, 88));
      fill(_box('ob-p', p.left, p.top, p.width, p.height), _glossy, 1);
      c.drawRect(
        p,
        _stroke
          ..color = rust
          ..strokeWidth = 1.4,
      );
      write(
        label(
          'PRIYA',
          size: 11,
          family: display,
          weight: FontWeight.w400,
          spacing: .6,
        ),
        p.center.dx,
        p.top + 10,
      );
      write(
        label(
          'Chief of Staff (Acting)',
          size: 8.6,
          color: muted,
          family: prose,
          style: FontStyle.italic,
          weight: FontWeight.w400,
          spacing: 0,
        ),
        p.center.dx,
        p.top + 25,
      );
    });
    // Pushpins.
    for (final (x, y) in [
      (120.0, 26.0),
      (480.0, 24.0),
      (124.0, 270.0),
      (478.0, 272.0),
    ]) {
      dot(Offset(x + .6, y + 1.4), 4.4, _shadow);
      dot(Offset(x, y), 4.4, x < 300 ? rust : _forest);
      dot(Offset(x - 1.4, y - 1.4), 1.4, _tint(x < 300 ? rust : _forest, .5));
    }
  }

  void _dotted(Offset a, Offset b) {
    final d = b - a;
    final n = (d.distance / 6).floor();
    for (var i = 0; i < n; i += 2) {
      seg(a + d * (i / n), a + d * ((i + 1) / n), rust, 1.4);
    }
  }

  @override
  bool shouldRepaint(_VignettePainter old) => old.scene != scene;
}
