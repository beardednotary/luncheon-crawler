import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Office supplies for the interface, cut from the same card and paper as
/// the scenes: one hard shadow, square cuts, nothing glossy.

/// The kraft-card desk everything sits on, with corrugation flecks.
class DeskSurface extends StatelessWidget {
  const DeskSurface({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: CustomPaint(painter: _DeskPainter())),
      ),
      child,
    ],
  );
}

class _DeskPainter extends CustomPainter {
  const _DeskPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = kraft);
    final fleck = Paint()..color = kraftDeep.withValues(alpha: .55);
    final light = Paint()..color = const Color(0x33FFF4DC);
    // A 240-unit tile of flecks, repeated: cheap and never visibly regular.
    for (var ty = 0.0; ty < size.height; ty += 240) {
      for (var tx = 0.0; tx < size.width; tx += 240) {
        for (var j = 0; j < 26; j++) {
          final x = tx + (j * 97 % 240), y = ty + (j * 53 % 240);
          canvas.drawRect(
            Rect.fromLTWH(x, y, 6 + j % 4 * 2, 1.4),
            j % 3 == 0 ? light : fleck,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_DeskPainter old) => false;
}

/// A strip of masking tape with torn ends.
class Tape extends StatelessWidget {
  const Tape({super.key, this.width = 64, this.angle = 0});
  final double width;
  final double angle;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.rotate(
      angle: angle,
      child: ClipPath(
        clipper: const _TornEnds(),
        child: Container(
          width: width,
          height: 18,
          color: const Color(0xD9EDE2C2),
        ),
      ),
    ),
  );
}

class _TornEnds extends CustomClipper<Path> {
  const _TornEnds();
  @override
  Path getClip(Size s) {
    final p = Path()..moveTo(0, 0);
    p.lineTo(s.width, 0);
    for (var i = 1; i <= 6; i++) {
      p.lineTo(s.width - (i.isOdd ? 3 : 0), s.height * i / 6);
    }
    p.lineTo(0, s.height);
    for (var i = 5; i >= 0; i--) {
      p.lineTo(i.isOdd ? 3 : 0, s.height * i / 6);
    }
    return p..close();
  }

  @override
  bool shouldReclip(_TornEnds old) => false;
}

/// [child] held to the page with two pieces of tape at the top corners.
class Taped extends StatelessWidget {
  const Taped({super.key, required this.child, this.tilt = 0});
  final Widget child;
  final double tilt;
  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: tilt,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        const Positioned(left: -14, top: -6, child: Tape(angle: -.6)),
        const Positioned(right: -14, top: -6, child: Tape(angle: .55)),
      ],
    ),
  );
}

/// A sticky note: what the office remembers about what you did.
class StickyNote extends StatelessWidget {
  const StickyNote({
    super.key,
    required this.child,
    this.tilt = 0,
    this.color = sticky,
  });
  final Widget child;
  final double tilt;
  final Color color;
  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: tilt,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, boxShadow: paperShadow),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The adhesive strip, a shade darker.
          Container(height: 10, color: Color.lerp(color, kraftDeep, .18)),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: child,
          ),
        ],
      ),
    ),
  );
}

/// An index card. Tapping presses it into the desk: the shadow goes and the
/// card moves down onto where its shadow was.
class IndexCard extends StatefulWidget {
  const IndexCard({
    super.key,
    required this.child,
    this.onTap,
    this.tilt = 0,
    this.enabled = true,
  });
  final Widget child;
  final VoidCallback? onTap;
  final double tilt;

  /// A card that can't be played sits on duller stock, without lines.
  final bool enabled;

  @override
  State<IndexCard> createState() => _IndexCardState();
}

class _IndexCardState extends State<IndexCard> {
  bool pressed = false;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final down = pressed && widget.onTap != null;
    return Transform.rotate(
      angle: widget.tilt,
      child: AnimatedContainer(
        duration: still ? Duration.zero : const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(down ? 1.6 : 0, down ? 3.4 : 0, 0),
        decoration: BoxDecoration(
          color: widget.enabled ? cream : const Color(0xFFEDE6D6),
          boxShadow: down ? const [] : paperShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (value) => setState(() => pressed = value),
            splashFactory: NoSplash.splashFactory,
            hoverColor: const Color(0x0F1F2B26),
            child: CustomPaint(
              painter: widget.enabled ? const _CardRules() : null,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class _CardRules extends CustomPainter {
  const _CardRules();
  @override
  void paint(Canvas canvas, Size size) {
    final red = Paint()
      ..color = cardRed
      ..strokeWidth = 1.4;
    final blue = Paint()
      ..color = cardBlue.withValues(alpha: .7)
      ..strokeWidth = 1;
    canvas.drawLine(const Offset(0, 9), Offset(size.width, 9), red);
    for (var y = 36.0; y < size.height - 6; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), blue);
    }
  }

  @override
  bool shouldRepaint(_CardRules old) => false;
}

/// Embossed label-maker tape, for the few headings that need to shout.
class LabelTape extends StatelessWidget {
  const LabelTape(this.text, {super.key, this.color = ink, this.tilt = -.012});
  final String text;
  final Color color;
  final double tilt;
  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: tilt,
    child: DecoratedBox(
      decoration: const BoxDecoration(boxShadow: paperShadow),
      child: ClipPath(
        clipper: const _Notched(),
        child: Container(
          color: color,
          padding: const EdgeInsets.fromLTRB(14, 5, 14, 5),
          child: Text(
            text.toUpperCase(),
            style: const TextStyle(
              fontFamily: typed,
              fontSize: 13,
              height: 1.3,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
              color: cream,
              shadows: [Shadow(color: Color(0x66000000), offset: Offset(0, 1))],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Notched extends CustomClipper<Path> {
  const _Notched();
  @override
  Path getClip(Size s) => Path()
    ..moveTo(0, 0)
    ..lineTo(s.width, 0)
    ..lineTo(s.width - 5, s.height / 2)
    ..lineTo(s.width, s.height)
    ..lineTo(0, s.height)
    ..lineTo(5, s.height / 2)
    ..close();
  @override
  bool shouldReclip(_Notched old) => false;
}

/// A typed line with dot leaders: "Wits ........ 3".
class LeaderRow extends StatelessWidget {
  const LeaderRow(
    this.label,
    this.value, {
    super.key,
    this.leading,
    this.valueColor = ink,
  });
  final String label;
  final String value;
  final Widget? leading;
  final Color valueColor;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      if (leading != null) ...[leading!, const SizedBox(width: 8)],
      Flexible(
        flex: 3,
        child: Text(
          label,
          style: const TextStyle(fontFamily: typed, fontSize: 14),
        ),
      ),
      const Expanded(
        child: Padding(
          padding: EdgeInsets.fromLTRB(4, 0, 4, 5),
          child: ExcludeSemantics(
            child: CustomPaint(painter: _Dots(), child: SizedBox(height: 2)),
          ),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          fontFamily: typed,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: valueColor,
        ),
      ),
    ],
  );
}

class _Dots extends CustomPainter {
  const _Dots();
  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = muted;
    for (var x = 2.0; x < size.width; x += 6) {
      canvas.drawCircle(Offset(x, 1), .9, dot);
    }
  }

  @override
  bool shouldRepaint(_Dots old) => false;
}

/// Energy as a punch card: one square per point, punched out as you spend.
class PunchCard extends StatelessWidget {
  const PunchCard({super.key, required this.value, this.maximum = 10});
  final int value;
  final int maximum;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Energy $value out of $maximum',
    child: ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < maximum; i++)
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: Padding(
                  padding: const EdgeInsets.all(1.6),
                  child: i < value
                      ? const DecoratedBox(
                          decoration: BoxDecoration(color: forest),
                        )
                      : CustomPaint(painter: _Punched(value == 0)),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Punched extends CustomPainter {
  const _Punched(this.empty);
  final bool empty;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * .36;
    canvas.drawCircle(c, r, Paint()..color = kraftDeep);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = empty ? rust : muted,
    );
  }

  @override
  bool shouldRepaint(_Punched old) => old.empty != empty;
}

/// Reputation as a desk ruler, 0 to 100, with a red paper pointer.
class RulerMeter extends StatelessWidget {
  const RulerMeter({super.key, required this.value, this.maximum = 100});
  final int value;
  final int maximum;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Reputation $value out of $maximum',
    child: ExcludeSemantics(
      child: SizedBox(
        height: 30,
        child: CustomPaint(
          painter: _Ruler(value / maximum),
          size: Size.infinite,
        ),
      ),
    ),
  );
}

class _Ruler extends CustomPainter {
  const _Ruler(this.at);
  final double at;
  @override
  void paint(Canvas canvas, Size size) {
    const top = 8.0;
    final body = Rect.fromLTWH(0, top, size.width, size.height - top);
    canvas.drawRect(
      body.shift(const Offset(1.2, 2.4)),
      Paint()..color = const Color(0x4D1B140C),
    );
    canvas.drawRect(body, Paint()..color = mustard);
    final tick = Paint()
      ..color = ink
      ..strokeWidth = 1;
    for (var i = 0; i <= 20; i++) {
      final x = 4 + (size.width - 8) * i / 20;
      final h = i % 10 == 0 ? 11.0 : (i.isEven ? 7.0 : 4.5);
      canvas.drawLine(Offset(x, top), Offset(x, top + h), tick);
    }
    final x = 4 + (size.width - 8) * at.clamp(0, 1);
    final pointer = Path()
      ..moveTo(x - 6, 0)
      ..lineTo(x + 6, 0)
      ..lineTo(x, top + 8)
      ..close();
    canvas.drawPath(
      pointer.shift(const Offset(.8, 1.6)),
      Paint()..color = const Color(0x4D1B140C),
    );
    canvas.drawPath(pointer, Paint()..color = rust);
  }

  @override
  bool shouldRepaint(_Ruler old) => old.at != at;
}

/// The header block of a typed memo: FROM, RE, and a double rule.
class MemoHeader extends StatelessWidget {
  const MemoHeader({super.key, required this.fields});
  final List<(String, String)> fields;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'MEMO',
        style: TextStyle(fontFamily: display, fontSize: 22, letterSpacing: 3),
      ),
      const SizedBox(height: 8),
      for (final (key, value) in fields)
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${key.toUpperCase()}:'.padRight(7),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: value),
              ],
            ),
            style: const TextStyle(
              fontFamily: typed,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ),
      const SizedBox(height: 10),
      Container(height: 1.2, color: ink),
      const SizedBox(height: 2),
      Container(height: 1.2, color: ink),
    ],
  );
}

/// A wrapper that gives a [FilledButton] the paper shadow, so primary
/// actions read as a piece of card you can press.
class CardButton extends StatelessWidget {
  const CardButton({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(boxShadow: paperShadow),
    child: child,
  );
}

/// A small, deterministic tilt for the [i]th item in a pile, so stacks of
/// cards and notes look placed by hand rather than aligned by a grid.
double handTilt(int i, [double by = .006]) =>
    by * math.sin(i * 2.4 + .7).sign * (.6 + .4 * math.cos(i * 1.7).abs());
