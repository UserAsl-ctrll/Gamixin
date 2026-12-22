/// Personajes. Todo se dibuja con código: no hay imágenes que mantener.
library;

import 'package:material_ui/material_ui.dart';

import 'modelo.dart';
import 'tema.dart';

class Cara extends StatelessWidget {
  const Cara(this.persona, {super.key, this.lado = 44, this.elegida = false, this.marca});
  final int persona;
  final double lado;
  final bool elegida;

  /// Aro de color (error, asesino, víctima...).
  final Color? marca;

  @override
  Widget build(BuildContext context) => Semantics(
        label: personas[persona],
        child: Container(
          width: lado,
          height: lado,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: marca ?? (elegida ? luna : noche), width: elegida || marca != null ? 3 : 2),
          ),
          child: ClipOval(child: CustomPaint(painter: PintaCara(persona))),
        ),
      );
}

class PintaCara extends CustomPainter {
  const PintaCara(this.p);
  final int p;
  static const _fondo = [Color(0xFFFFD9C7), Color(0xFFCDE7F5), Color(0xFFE5D4F7), Color(0xFFD8EBC4), Color(0xFFFFEFC2)];
  static const _piel = [Color(0xFFF3C09A), Color(0xFFE2A577), Color(0xFFB97A50), Color(0xFFF0B78E), Color(0xFFEFC3A4)];
  static const _pelo = [Color(0xFFC4412E), Color(0xFF3A2A22), Color(0xFF241A2E), Color(0xFFD08A2E), Color(0xFFD9D5E3)];
  static const _ropa = [Color(0xFF2F7D6B), Color(0xFF33456F), Color(0xFFB03A5B), Color(0xFF7A4FB0), Color(0xFF1F8A8C)];

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 100);
    Paint f(Color k) => Paint()..color = k;
    Paint l(Color k, double w) => Paint()
      ..color = k
      ..strokeWidth = w
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final pelo = f(_pelo[p]), piel = f(_piel[p]), tintaP = f(noche);
    void o(double x, double y, double w, double h, Paint q) =>
        c.drawOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h), q);

    c.drawRect(const Rect.fromLTWH(0, 0, 100, 100), f(_fondo[p]));
    if (p == 0) c.drawRRect(RRect.fromLTRBR(20, 18, 80, 76, const Radius.circular(28)), pelo); // melena
    if (p == 2) o(50, 14, 28, 24, pelo); // moño
    if (p == 4) c.drawRRect(RRect.fromLTRBR(22, 30, 78, 86, const Radius.circular(18)), pelo); // melena gris
    o(50, 104, 78, 50, f(_ropa[p]));
    c.drawRect(const Rect.fromLTWH(42, 66, 16, 18), piel);
    if (p == 2) o(50, 44, 58, 58, pelo);
    if (p == 3) o(50, 62, 52, 46, pelo); // barba
    o(50, 50, 46, 52, piel);
    switch (p) {
      case 0: // flequillo
        c.drawPath(Path()..moveTo(25, 46)..quadraticBezierTo(30, 18, 54, 20)..quadraticBezierTo(76, 22, 75, 46)..quadraticBezierTo(60, 40, 52, 30)..quadraticBezierTo(42, 42, 25, 46), pelo);
      case 1: // bombín y bigote
        c.drawArc(const Rect.fromLTWH(26, 6, 48, 52), 3.14, 3.14, true, pelo);
        c.drawRRect(RRect.fromLTRBR(16, 29, 84, 36, const Radius.circular(4)), pelo);
        c.drawPath(Path()..moveTo(50, 60)..quadraticBezierTo(36, 56, 30, 66)..quadraticBezierTo(42, 70, 50, 64)..quadraticBezierTo(58, 70, 70, 66)..quadraticBezierTo(64, 56, 50, 60), pelo);
      case 2: // raya al medio
        c.drawPath(Path()..moveTo(50, 22)..quadraticBezierTo(28, 24, 26, 50)..quadraticBezierTo(38, 40, 50, 24)..quadraticBezierTo(62, 40, 74, 50)..quadraticBezierTo(72, 24, 50, 22), pelo);
      case 3: // boina y barba
        c.drawPath(Path()..moveTo(27, 54)..quadraticBezierTo(38, 64, 50, 60)..quadraticBezierTo(62, 64, 73, 54)..quadraticBezierTo(74, 84, 50, 86)..quadraticBezierTo(26, 84, 27, 54), pelo);
        o(46, 27, 60, 24, f(const Color(0xFF3B3560)));
        c.drawLine(const Offset(44, 15), const Offset(46, 10), l(const Color(0xFF3B3560), 4));
      case 4: // turbante con joya y pendientes
        o(50, 26, 58, 34, f(const Color(0xFF1F8A8C)));
        c.drawArc(const Rect.fromLTWH(24, 14, 52, 30), .5, 2.1, false, l(const Color(0xFF14696B), 3));
        o(50, 34, 10, 12, f(const Color(0xFFFF6B8B)));
        o(27, 64, 6, 9, f(luna));
        o(73, 64, 6, 9, f(luna));
    }
    o(41, 49, 5.5, 7, tintaP);
    o(59, 49, 5.5, 7, tintaP);
    if (p == 2) {
      c.drawCircle(const Offset(40, 49), 8.5, l(luna, 2.6));
      c.drawCircle(const Offset(60, 49), 8.5, l(luna, 2.6));
      c.drawLine(const Offset(48.5, 49), const Offset(51.5, 49), l(luna, 2.6));
    }
    final boca = p == 3 ? 67.0 : 62.0;
    if (p != 1) {
      c.drawArc(Rect.fromCenter(center: Offset(50, boca), width: 14, height: 9), .3, 2.5, false,
          l(p == 0 || p == 4 ? const Color(0xFFA5303A) : noche, 2.8));
    }
  }

  @override
  bool shouldRepaint(PintaCara o) => o.p != p;
}

class Estrellas extends StatelessWidget {
  const Estrellas(this.n, {super.key, this.lado = 16});
  final int n;
  final double lado;
  @override
  Widget build(BuildContext context) => Semantics(
        label: '$n de 3 estrellas',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Icon(i < n ? Icons.star_rounded : Icons.star_outline_rounded, size: lado, color: i < n ? luna : borde),
        ]),
      );
}
