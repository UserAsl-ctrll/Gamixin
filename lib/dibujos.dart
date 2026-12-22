/// Personajes y casa. Todo se dibuja con código: no hay imágenes que mantener.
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
          child: ClipOval(child: CustomPaint(painter: _Cara(persona))),
        ),
      );
}

class _Cara extends CustomPainter {
  const _Cara(this.p);
  final int p;
  static const _fondo = [Color(0xFFFFD9C7), Color(0xFFCDE7F5), Color(0xFFE5D4F7), Color(0xFFD8EBC4)];
  static const _piel = [Color(0xFFF3C09A), Color(0xFFE2A577), Color(0xFFB97A50), Color(0xFFF0B78E)];
  static const _pelo = [Color(0xFFC4412E), Color(0xFF3A2A22), Color(0xFF241A2E), Color(0xFFD08A2E)];
  static const _ropa = [Color(0xFF2F7D6B), Color(0xFF33456F), Color(0xFFB03A5B), Color(0xFF7A4FB0)];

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
          l(p == 0 ? const Color(0xFFA5303A) : noche, 2.8));
    }
  }

  @override
  bool shouldRepaint(_Cara o) => o.p != p;
}

/// Plano 2x2. `sitios[persona]` es su sala, o null si aún no se sabe.
class Casa extends StatelessWidget {
  const Casa({super.key, required this.sitios, this.marcas = const {}, this.alTocar, this.alSoltar, this.descartes, this.alDescartar, this.cerrada});
  final List<int?> sitios;
  final Map<int, Color> marcas;
  final void Function(int sala)? alTocar;
  final void Function(int persona, int sala)? alSoltar;

  /// Descartes (✗) de la persona elegida, por sala.
  final List<bool>? descartes;
  final void Function(int sala)? alDescartar;
  final int? cerrada;

  static const _muro = 6.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        final w = (k.maxWidth - _muro * 3) / 2, h = (k.maxHeight - _muro * 3) / 2;
        final cara = (h * .46).clamp(30.0, (w - 12) / 4 + 4);
        Offset origen(int s) => Offset(_muro + (s % 2) * (w + _muro), _muro + (s ~/ 2) * (h + _muro));
        return Container(
          decoration: BoxDecoration(color: const Color(0xFF0C0A1A), borderRadius: BorderRadius.circular(16)),
          child: Stack(children: [
            for (var s = 0; s < 4; s++)
              Positioned(left: origen(s).dx, top: origen(s).dy, width: w, height: h, child: _sala(s)),
            for (var p = 0; p < 4; p++)
              if (sitios[p] case final s?)
                AnimatedPositioned(
                  key: ValueKey(p),
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.easeInOutCubic,
                  left: origen(s).dx + 6 + _hueco(p, s) * ((w - 12 - cara) / 3),
                  top: origen(s).dy + h - cara - 6,
                  child: IgnorePointer(child: Cara(p, lado: cara, marca: marcas[p])),
                ),
          ]),
        );
      });

  int _hueco(int p, int s) => [for (var q = 0; q < p; q++) if (sitios[q] == s) q].length;

  Widget _sala(int s) => DragTarget<int>(
        onWillAcceptWithDetails: (_) => alSoltar != null,
        onAcceptWithDetails: (d) => alSoltar?.call(d.data, s),
        builder: (context, encima, _) {
          final tachada = descartes?[s] ?? false;
          return Semantics(
            button: alTocar != null,
            label: salas[s],
            child: Material(
              color: Color.lerp(colorSala[s], encima.isNotEmpty ? Colors.white : noche, encima.isNotEmpty ? .35 : (tachada ? .5 : 0)),
              borderRadius: BorderRadius.circular(11),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: alTocar == null ? null : () => alTocar!(s),
                child: Stack(children: [
                  Positioned(right: -6, bottom: -10, child: Icon(iconoSala[s], size: 84, color: noche.withValues(alpha: .13))),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 0, 0),
                    child: ExcludeSemantics(child: Text(salas[s], maxLines: 1, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2), style: titulo(16, noche))),
                  ),
                  if (cerrada == s) const Positioned(right: 8, top: 8, child: Icon(Icons.lock, color: noche, size: 24)),
                  if (alDescartar != null)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: IconButton(
                        key: ValueKey('x$s'),
                        tooltip: tachada ? 'Quitar descarte' : 'Descartar sala',
                        onPressed: () => alDescartar!(s),
                        icon: Icon(tachada ? Icons.cancel : Icons.close, color: tachada ? alerta : noche.withValues(alpha: .6), size: 22),
                      ),
                    ),
                ]),
              ),
            ),
          );
        },
      );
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
