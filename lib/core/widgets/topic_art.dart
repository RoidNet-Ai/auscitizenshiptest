import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Original vector motifs drawn in code, one per study topic. No bundled images.
enum Motif { sun, ship, map, hands, flag, stars, wattle, ballot, scales, hall, crown, book, people, speech, coin, gavel, sign, heart, shield, pillars }

const Map<String, Motif> topicMotifs = {
  'first': Motif.sun,
  'settle': Motif.ship,
  'nation': Motif.stars,
  'states': Motif.map,
  'traditions': Motif.hands,
  'days': Motif.flag,
  'flags': Motif.flag,
  'symbols': Motif.wattle,
  'beliefs': Motif.pillars,
  'freedoms': Motif.speech,
  'equality': Motif.scales,
  'duties': Motif.book,
  'privileges': Motif.shield,
  'participate': Motif.coin,
  'vote': Motif.ballot,
  'federation': Motif.hall,
  'powers': Motif.pillars,
  'head': Motif.crown,
  'parliament': Motif.hall,
  'levels': Motif.map,
  'parties': Motif.people,
  'laws': Motif.book,
  'enforce': Motif.gavel,
  'crime': Motif.sign,
  'rule': Motif.scales,
  'democracy': Motif.ballot,
  'speech': Motif.speech,
  'religion': Motif.sun,
  'equal': Motif.hands,
  'respect': Motif.heart,
  'community': Motif.people,
  'loyalty': Motif.flag,
};

/// Part colours: deep teal, gold, ochre red, eucalyptus green.
const List<Color> partColors = [Color(0xFF0B5563), Color(0xFF9A6A00), Color(0xFF8E3B2E), Color(0xFF2F6B4F)];

class TopicArt extends StatelessWidget {
  const TopicArt({super.key, required this.motif, required this.part, this.size = 64, this.radius});

  TopicArt.topic({super.key, required String topicId, required this.part, this.size = 64, this.radius})
      : motif = topicMotifs[topicId] ?? Motif.book;

  final Motif motif;
  final int part;
  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final base = partColors[(part - 1).clamp(0, 3)];
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _ArtPainter(motif, base, radius ?? size * 0.28)),
      ),
    );
  }
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.motif, this.base, this.radius);

  final Motif motif;
  final Color base;
  final double radius;

  static const Color _gold = Color(0xFFF2B01E);
  static const Color _cream = Color(0xFFFFF8E7);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(base, Colors.white, 0.18)!, Color.lerp(base, Colors.black, 0.22)!],
        ).createShader(rect),
    );
    canvas.save();
    canvas.clipRRect(rr);
    canvas.scale(size.width / 100, size.height / 100);
    _draw(canvas);
    canvas.restore();
  }

  Paint get _c => Paint()..color = _cream;
  Paint get _g => Paint()..color = _gold;
  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _star(Canvas c, Offset o, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.42;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = o + Offset(math.cos(a), math.sin(a)) * rad;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    c.drawPath(path..close(), p);
  }

  void _ground(Canvas c) => c.drawRect(const Rect.fromLTWH(0, 78, 100, 22), Paint()..color = Colors.black.withValues(alpha: 0.18));

  void _draw(Canvas c) {
    switch (motif) {
      case Motif.sun:
        c.drawCircle(const Offset(50, 56), 24, _g);
        for (var i = 0; i < 9; i++) {
          final a = math.pi + i * math.pi / 8;
          c.drawLine(Offset(50 + math.cos(a) * 30, 56 + math.sin(a) * 30), Offset(50 + math.cos(a) * 40, 56 + math.sin(a) * 40), _line(_gold, 4));
        }
        c.drawRect(const Rect.fromLTWH(0, 56, 100, 44), Paint()..color = const Color(0xFFB5502D));
        for (var i = 0; i < 5; i++) {
          c.drawCircle(Offset(22 + i * 14.0, 76 + (i.isEven ? 0 : 8)), 3, _c);
        }
      case Motif.ship:
        _ground(c);
        c.drawPath(Path()..moveTo(22, 62)..lineTo(78, 62)..lineTo(68, 78)..lineTo(32, 78)..close(), _c);
        c.drawLine(const Offset(50, 24), const Offset(50, 62), _line(_cream, 3));
        c.drawPath(Path()..moveTo(52, 26)..lineTo(52, 56)..lineTo(76, 56)..close(), _g);
        c.drawPath(Path()..moveTo(48, 32)..lineTo(48, 56)..lineTo(30, 56)..close(), _c);
      case Motif.map:
        final p = Path()
          ..moveTo(18, 54)..lineTo(28, 40)..lineTo(46, 38)..lineTo(52, 26)..lineTo(62, 34)..lineTo(66, 24)
          ..lineTo(76, 44)..lineTo(84, 56)..lineTo(76, 72)..lineTo(58, 70)..lineTo(44, 78)..lineTo(30, 70)..close();
        c.drawPath(p, _c);
        c.drawCircle(const Offset(70, 52), 5, _g);
        c.drawCircle(const Offset(40, 56), 4, _g);
      case Motif.hands:
        c.drawArc(const Rect.fromLTWH(14, 34, 46, 46), math.pi * 0.9, math.pi * 1.1, false, _line(_cream, 8));
        c.drawArc(const Rect.fromLTWH(40, 34, 46, 46), math.pi * 1.9, math.pi * 1.1, false, _line(_gold, 8));
        c.drawCircle(const Offset(50, 30), 6, _c);
      case Motif.flag:
        c.drawLine(const Offset(30, 20), const Offset(30, 84), _line(_cream, 4));
        c.drawPath(Path()..moveTo(32, 24)..quadraticBezierTo(48, 14, 62, 24)..quadraticBezierTo(76, 34, 84, 26)..lineTo(84, 56)..quadraticBezierTo(76, 64, 62, 56)..quadraticBezierTo(48, 48, 32, 56)..close(), _c);
        _star(c, const Offset(50, 42), 7, _g);
        _star(c, const Offset(70, 38), 4.5, _g);
      case Motif.stars:
        _star(c, const Offset(50, 26), 9, _c);
        _star(c, const Offset(50, 72), 9, _c);
        _star(c, const Offset(28, 50), 8, _c);
        _star(c, const Offset(74, 46), 8, _c);
        _star(c, const Offset(62, 58), 4.5, _g);
      case Motif.wattle:
        c.drawPath(Path()..moveTo(26, 82)..quadraticBezierTo(46, 50, 76, 30), _line(_cream, 3.5));
        for (final o in const [Offset(40, 52), Offset(52, 44), Offset(64, 36), Offset(70, 50), Offset(56, 58), Offset(46, 66)]) {
          c.drawCircle(o, 6.5, _g);
        }
        c.drawPath(Path()..moveTo(30, 74)..quadraticBezierTo(24, 58, 36, 50), _line(_cream, 3));
      case Motif.ballot:
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 44, 56, 38), const Radius.circular(5)), _c);
        c.drawLine(const Offset(36, 44), const Offset(64, 44), _line(Colors.black.withValues(alpha: 0.45), 4));
        c.save();
        c.translate(50, 34);
        c.rotate(-0.12);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-17, -22, 34, 36), const Radius.circular(3)), _g);
        c.drawLine(const Offset(-8, -4), const Offset(-2, 3), _line(const Color(0xFF3A2800), 3.5));
        c.drawLine(const Offset(-2, 3), const Offset(9, -11), _line(const Color(0xFF3A2800), 3.5));
        c.restore();
      case Motif.scales:
        c.drawLine(const Offset(50, 22), const Offset(50, 76), _line(_cream, 4));
        c.drawLine(const Offset(24, 34), const Offset(76, 34), _line(_cream, 4));
        c.drawLine(const Offset(30, 76), const Offset(70, 76), _line(_cream, 5));
        for (final x in [24.0, 76.0]) {
          c.drawLine(Offset(x, 34), Offset(x - 10, 58), _line(_cream, 2));
          c.drawLine(Offset(x, 34), Offset(x + 10, 58), _line(_cream, 2));
          c.drawArc(Rect.fromCenter(center: Offset(x, 58), width: 24, height: 16), 0, math.pi, true, _g);
        }
      case Motif.hall:
        _ground(c);
        c.drawPath(Path()..moveTo(14, 46)..lineTo(50, 24)..lineTo(86, 46)..close(), _c);
        for (var i = 0; i < 4; i++) {
          c.drawRect(Rect.fromLTWH(22 + i * 15.0, 50, 8, 26), _c);
        }
        c.drawRect(const Rect.fromLTWH(14, 76, 72, 6), _c);
        c.drawLine(const Offset(50, 24), const Offset(50, 10), _line(_gold, 3));
      case Motif.crown:
        c.drawPath(Path()..moveTo(20, 70)..lineTo(20, 38)..lineTo(36, 54)..lineTo(50, 30)..lineTo(64, 54)..lineTo(80, 38)..lineTo(80, 70)..close(), _g);
        c.drawRect(const Rect.fromLTWH(20, 72, 60, 8), _c);
        for (final x in [20.0, 50.0, 80.0]) {
          c.drawCircle(Offset(x, x == 50 ? 28 : 36), 4.5, _c);
        }
      case Motif.book:
        c.drawPath(Path()..moveTo(50, 32)..quadraticBezierTo(34, 24, 16, 30)..lineTo(16, 74)..quadraticBezierTo(34, 68, 50, 78)..close(), _c);
        c.drawPath(Path()..moveTo(50, 32)..quadraticBezierTo(66, 24, 84, 30)..lineTo(84, 74)..quadraticBezierTo(66, 68, 50, 78)..close(), Paint()..color = _cream.withValues(alpha: 0.82));
        for (var i = 0; i < 3; i++) {
          c.drawLine(Offset(24, 42 + i * 8.0), Offset(42, 44 + i * 8.0), _line(Colors.black.withValues(alpha: 0.25), 2.5));
        }
        c.drawCircle(const Offset(68, 48), 6, _g);
      case Motif.people:
        for (final (x, y, r, g) in const [(32.0, 58.0, 10.0, false), (68.0, 58.0, 10.0, false), (50.0, 46.0, 12.0, true)]) {
          c.drawCircle(Offset(x, y - 12), r * 0.8, g ? _g : _c);
          c.drawArc(Rect.fromCenter(center: Offset(x, y + 22), width: r * 3.4, height: r * 3.4), math.pi, math.pi, true, g ? _g : _c);
        }
      case Motif.speech:
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(16, 26, 68, 42), const Radius.circular(12)), _c);
        c.drawPath(Path()..moveTo(34, 66)..lineTo(30, 84)..lineTo(52, 68)..close(), _c);
        for (var i = 0; i < 3; i++) {
          c.drawCircle(Offset(36 + i * 14.0, 47), 4.5, i == 1 ? _g : Paint()..color = base);
        }
      case Motif.coin:
        c.drawCircle(const Offset(50, 52), 28, _g);
        c.drawCircle(const Offset(50, 52), 21, _line(const Color(0xFF8A5E00), 3));
        c.drawLine(const Offset(50, 40), const Offset(50, 64), _line(const Color(0xFF6B4700), 5));
        c.drawLine(const Offset(42, 46), const Offset(58, 46), _line(const Color(0xFF6B4700), 4));
        c.drawLine(const Offset(42, 58), const Offset(58, 58), _line(const Color(0xFF6B4700), 4));
      case Motif.gavel:
        _ground(c);
        c.save();
        c.translate(50, 44);
        c.rotate(-0.6);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-22, -12, 44, 22), const Radius.circular(5)), _c);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4, 8, 8, 38), const Radius.circular(3)), _g);
        c.restore();
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(24, 70, 52, 9), const Radius.circular(3)), _c);
      case Motif.sign:
        c.drawLine(const Offset(50, 46), const Offset(50, 86), _line(_cream, 5));
        c.drawPath(Path()..moveTo(50, 14)..lineTo(78, 42)..lineTo(50, 70)..lineTo(22, 42)..close(), _g);
        c.drawLine(const Offset(38, 42), const Offset(62, 42), _line(const Color(0xFF3A2800), 5));
      case Motif.heart:
        c.drawPath(Path()..moveTo(50, 78)..cubicTo(10, 54, 22, 20, 50, 40)..cubicTo(78, 20, 90, 54, 50, 78)..close(), _c);
        c.drawCircle(const Offset(38, 42), 5, _g);
      case Motif.shield:
        c.drawPath(Path()..moveTo(50, 16)..lineTo(80, 28)..lineTo(78, 56)..quadraticBezierTo(70, 74, 50, 84)..quadraticBezierTo(30, 74, 22, 56)..lineTo(20, 28)..close(), _c);
        _star(c, const Offset(50, 50), 15, _g);
      case Motif.pillars:
        _ground(c);
        for (var i = 0; i < 3; i++) {
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(22 + i * 22.0, 28, 12, 48), const Radius.circular(3)), i == 1 ? _g : _c);
        }
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 18, 72, 8), const Radius.circular(3)), _c);
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.motif != motif || old.base != base || old.radius != radius;
}
