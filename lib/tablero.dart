/// El tablero: filas = salas, columnas = horas, y un hilo por persona.
library;

import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'dibujos.dart';
import 'modelo.dart';
import 'tema.dart';

typedef Casilla = ({int hora, int sala});

class Tablero extends StatefulWidget {
  const Tablero({super.key, required this.sitios, required this.nSalas, this.original, this.elegida, this.cruces = const {}, this.resaltes = const {}, this.aros = const {}, this.candados = const {}, this.apagadas = const {}, this.encendido = false, this.barrido, this.alTocar, this.alTrazar, this.alSoltar});

  /// sitios[persona][hora] = sala, o null si no se sabe.
  final List<List<int?>> sitios;
  final int nSalas;

  /// La noche sin cartas, dibujada como un hilo tenue.
  final Noche? original;
  final int? elegida;
  final Set<Casilla> cruces, candados;
  final Map<Casilla, Color> resaltes;
  final Set<int> apagadas;

  /// Color del aro de asesino y víctima, cuando ya se conocen.
  final Map<int, Color> aros;
  final bool encendido;
  final Animation<double>? barrido;

  final void Function(Casilla, int? persona)? alTocar;

  /// Dedo arrastrado: persona que se dibuja y casilla por la que pasa.
  final void Function(int persona, Casilla)? alTrazar;

  /// Carta soltada: índice, casilla y persona más cercana.
  final void Function(int carta, Casilla, int? persona)? alSoltar;

  @override
  State<Tablero> createState() => _TableroState();
}

class _Medidas {
  _Medidas(this.t, this.total, int salas)
      : ancho = (total.width - izq - der) / t.first.length,
        alto = (total.height - cab) / salas;
  static const izq = 66.0, der = 16.0, cab = 28.0;
  final List<List<int?>> t;
  final double ancho, alto;
  final Size total;

  Rect celda(int h, int s) => Rect.fromLTWH(izq + h * ancho, cab + s * alto, ancho, alto);

  static const _huecos = [
    <Offset>[],
    [Offset.zero],
    [Offset(-1, 0), Offset(1, 0)],
    [Offset(-1, -.95), Offset(1, -.95), Offset(0, .95)],
    [Offset(-1, -1), Offset(1, -1), Offset(-1, 1), Offset(1, 1)],
    [Offset(-1.35, -1.1), Offset(1.35, -1.1), Offset.zero, Offset(-1.35, 1.1), Offset(1.35, 1.1)],
  ];

  double radio(int n) => min(const [0.0, 20.0, 18.0, 16.0, 15.0, 11.5][n], min(alto, ancho) * const [0, .4, .23, .23, .22, .17][n]);

  ({Offset c, double r}) nodo(int p, int h) {
    final s = t[p][h]!, aqui = [for (var q = 0; q < t.length; q++) if (t[q][h] == s) q], r = radio(aqui.length);
    return (c: celda(h, s).center + _huecos[aqui.length][aqui.indexOf(p)] * (r + 1.5), r: r);
  }
}

class _TableroState extends State<Tablero> with SingleTickerProviderStateMixin {
  late final AnimationController _mov = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), value: 1);
  final _caja = GlobalKey();
  Map<int, ({Offset c, double r})> _desde = {}, _hasta = {};
  Size _tam = Size.zero;
  Casilla? _ultima, _encima;
  int? _trazando;

  _Medidas get _m => _Medidas(widget.sitios, _tam, widget.nSalas);

  static ({Offset c, double r}) mezcla(({Offset c, double r})? a, ({Offset c, double r}) b, double t) =>
      a == null ? (c: b.c, r: b.r * t.clamp(0, 1)) : (c: Offset.lerp(a.c, b.c, t)!, r: a.r + (b.r - a.r) * t);

  Map<int, ({Offset c, double r})> _nodos() {
    final m = _m;
    return {for (var p = 0; p < widget.sitios.length; p++) for (var h = 0; h < widget.sitios[p].length; h++) if (widget.sitios[p][h] != null) p * 10 + h: m.nodo(p, h)};
  }

  @override
  void didUpdateWidget(Tablero viejo) {
    super.didUpdateWidget(viejo);
    if (_tam == Size.zero) return;
    final n = _nodos();
    if (n.length == _hasta.length && n.entries.every((e) => _hasta[e.key] == e.value)) return;
    final t = Curves.easeOutBack.transform(_mov.value);
    _desde = {for (final e in _hasta.entries) e.key: mezcla(_desde[e.key], e.value, t)};
    _hasta = n;
    _mov.forward(from: 0);
  }

  @override
  void dispose() {
    _mov.dispose();
    super.dispose();
  }

  Casilla? _casilla(Offset o) {
    final m = _m, h = ((o.dx - _Medidas.izq) / m.ancho).floor(), s = ((o.dy - _Medidas.cab) / m.alto).floor();
    return h < 0 || h >= widget.sitios.first.length || s < 0 || s >= widget.nSalas ? null : (hora: h, sala: s);
  }

  int? _cerca(Offset o, Casilla c, [double max = double.infinity]) {
    int? mejor;
    for (var p = 0; p < widget.sitios.length; p++) {
      if (widget.sitios[p][c.hora] != c.sala) continue;
      final d = (_m.nodo(p, c.hora).c - o).distance;
      if (d < max) {
        max = d;
        mejor = p;
      }
    }
    return mejor;
  }

  /// Centro de una cara, para las pruebas.
  Offset centro(int p, int h) => _m.nodo(p, h).c;

  void _traza(Offset o) {
    final c = _casilla(o);
    if (c == null || c == _ultima || _trazando == null) return;
    _ultima = c;
    widget.alTrazar!(_trazando!, c);
  }

  Offset _local(Offset global) => (_caja.currentContext!.findRenderObject()! as RenderBox).globalToLocal(global);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        if (k.biggest != _tam) {
          _tam = k.biggest;
          _desde = _hasta = _nodos();
        }
        final horas = widget.sitios.first.length, m = _m;
        return DragTarget<int>(
          key: _caja,
          onWillAcceptWithDetails: (_) => widget.alSoltar != null,
          onMove: (d) {
            final c = _casilla(_local(d.offset));
            if (c != _encima) setState(() => _encima = c);
          },
          onLeave: (_) => setState(() => _encima = null),
          onAcceptWithDetails: (d) {
            final o = _local(d.offset), c = _casilla(o);
            setState(() => _encima = null);
            if (c != null) widget.alSoltar!(d.data, c, _cerca(o, c));
          },
          builder: (context, _, _) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTapUp: widget.alTocar == null
                ? null
                : (d) {
                    final c = _casilla(d.localPosition);
                    if (c != null) widget.alTocar!(c, _cerca(d.localPosition, c));
                  },
            onPanStart: widget.alTrazar == null
                ? null
                : (d) {
                    final c = _casilla(d.localPosition);
                    _ultima = null;
                    // Si el dedo empieza sobre una cara, se coge ese hilo; si no, el de la persona elegida.
                    _trazando = (c == null ? null : _cerca(d.localPosition, c, 24)) ?? widget.elegida;
                    _traza(d.localPosition);
                  },
            onPanUpdate: widget.alTrazar == null ? null : (d) => _traza(d.localPosition),
            child: Stack(children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _Pinta(widget, m, _desde, _hasta, _mov, _encima),
                ),
              ),
              for (var h = 0; h < horas; h++)
                for (var s = 0; s < widget.nSalas; s++)
                  Positioned.fromRect(
                    rect: m.celda(h, s),
                    child: Semantics(
                      button: widget.alTocar != null,
                      label: '${salas[s]}, ${textoHora(h, horas)}: ${[for (var p = 0; p < widget.sitios.length; p++) if (widget.sitios[p][h] == s) personas[p]].join(', ')}',
                      onTap: widget.alTocar == null ? null : () => widget.alTocar!((hora: h, sala: s), null),
                      child: const SizedBox.expand(),
                    ),
                  ),
            ]),
          ),
        );
      });
}

class _Pinta extends CustomPainter {
  _Pinta(this.w, this.m, this.desde, this.hasta, this.mov, this.encima) : super(repaint: Listenable.merge([mov, w.barrido]));
  final Tablero w;
  final _Medidas m;
  final Map<int, ({Offset c, double r})> desde, hasta;
  final Animation<double> mov;
  final Casilla? encima;

  void _texto(Canvas c, String t, TextStyle e, Offset centro) {
    final p = TextPainter(text: TextSpan(text: t, style: e), textDirection: TextDirection.ltr)..layout();
    p.paint(c, centro - Offset(p.width / 2, p.height / 2));
  }

  void _icono(Canvas c, IconData i, double t, Color k, Offset centro) =>
      _texto(c, String.fromCharCode(i.codePoint), TextStyle(fontFamily: i.fontFamily, package: i.fontPackage, fontSize: t, color: k, height: 1), centro);

  static Path _curva(Offset a, Offset b) {
    final x = (a.dx + b.dx) / 2;
    return Path()
      ..moveTo(a.dx, a.dy)
      ..cubicTo(x, a.dy, x, b.dy, b.dx, b.dy);
  }

  static void _discontinua(Canvas c, Path p, Paint q) {
    for (final t in p.computeMetrics()) {
      for (var d = 0.0; d < t.length; d += 11) {
        c.drawPath(t.extractPath(d, d + 5), q);
      }
    }
  }

  @override
  void paint(Canvas c, Size z) {
    final gente = w.sitios.length, horas = w.sitios.first.length;
    Paint l(Color k, double g) => Paint()
      ..color = k
      ..strokeWidth = g
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var h = 0; h < horas; h++) {
      _texto(c, textoHora(h, horas), titulo(16, w.apagadas.contains(h) ? tenue : claro), Offset(m.celda(h, 0).center.dx, 12));
    }
    for (var s = 0; s < w.nSalas; s++) {
      final fila = Rect.fromLTRB(0, m.celda(0, s).top + 2, z.width, m.celda(0, s).bottom - 2);
      c.drawRRect(RRect.fromRectAndRadius(fila, const Radius.circular(12)), Paint()..color = Color.lerp(noche, colorSala[s], .2)!);
      c.drawRRect(RRect.fromRectAndCorners(Rect.fromLTRB(0, fila.top, _Medidas.izq - 4, fila.bottom), topLeft: const Radius.circular(12), bottomLeft: const Radius.circular(12)), Paint()..color = colorSala[s]);
      _icono(c, iconoSala[s], min(26, m.alto * .4), noche, Offset(31, fila.center.dy - 8));
      _texto(c, salas[s], const TextStyle(fontFamily: 'Figtree', fontSize: 11.5, fontWeight: FontWeight.w700, color: noche), Offset(31, fila.center.dy + min(15, m.alto * .22)));
    }
    for (var h = 0; h < horas; h++) {
      if (h > 0) c.drawLine(Offset(m.celda(h, 0).left, _Medidas.cab + 6), Offset(m.celda(h, 0).left, z.height - 6), l(noche.withValues(alpha: .7), 2));
      if (w.apagadas.contains(h)) c.drawRect(Rect.fromLTRB(m.celda(h, 0).left, _Medidas.cab, m.celda(h, 0).right, z.height), Paint()..color = Colors.black.withValues(alpha: .45));
    }
    void marco(Casilla k, Color color, double relleno) {
      final r = RRect.fromRectAndRadius(m.celda(k.hora, k.sala).deflate(3), const Radius.circular(11));
      c.drawRRect(r, Paint()..color = color.withValues(alpha: relleno));
      c.drawRRect(r, l(color, 2.5));
    }

    w.resaltes.forEach((k, color) => marco(k, color, .3));
    if (encima case final k?) marco(k, luna, .2);
    for (final k in w.cruces) {
      final o = m.celda(k.hora, k.sala).center, p = l(tenue.withValues(alpha: .75), 3);
      c.drawLine(o + const Offset(-7, -7), o + const Offset(7, 7), p);
      c.drawLine(o + const Offset(7, -7), o + const Offset(-7, 7), p);
    }
    for (final k in w.candados) {
      _icono(c, Icons.lock, 18, luna, m.celda(k.hora, k.sala).topRight + const Offset(-14, 14));
    }

    if (w.original case final o?) {
      final g = _Medidas(o, m.total, w.nSalas);
      for (var p = 0; p < gente; p++) {
        for (var h = 0; h < horas - 1; h++) {
          if (o[p][h] != w.sitios[p][h] || o[p][h + 1] != w.sitios[p][h + 1]) _discontinua(c, _curva(g.nodo(p, h).c, g.nodo(p, h + 1).c), l(colorHilo[p].withValues(alpha: .4), 2));
        }
      }
    }

    final t = Curves.easeOutBack.transform(mov.value);
    final n = {for (final e in hasta.entries) e.key: _TableroState.mezcla(desde[e.key], e.value, t)};
    final orden = [for (var p = 0; p < gente; p++) if (p != w.elegida) p, ?w.elegida];
    for (final p in orden) {
      final vistos = [for (var h = 0; h < horas; h++) if (n.containsKey(p * 10 + h)) h];
      final entero = vistos.length == horas, fuerte = p == w.elegida;
      final hilo = Path(), roto = Path();
      for (var i = 0; i + 1 < vistos.length; i++) {
        (vistos[i + 1] == vistos[i] + 1 ? hilo : roto).addPath(_curva(n[p * 10 + vistos[i]]!.c, n[p * 10 + vistos[i + 1]]!.c), Offset.zero);
      }
      if (entero) {
        final f = n[p * 10 + horas - 1]!.c;
        hilo.addPath(_curva(f, Offset(z.width - 3, f.dy)), Offset.zero);
      }
      if (entero || w.encendido) {
        c.drawPath(hilo, l(colorHilo[p].withValues(alpha: w.encendido ? .6 : .3), w.encendido ? 13 : 10)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      }
      c.drawPath(hilo, l(noche.withValues(alpha: .8), fuerte ? 9 : 7));
      c.drawPath(hilo, l(colorHilo[p], fuerte ? 6 : 4.5));
      _discontinua(c, roto, l(colorHilo[p].withValues(alpha: .7), 3));
    }
    for (final p in orden) {
      for (var h = 0; h < horas; h++) {
        final k = n[p * 10 + h];
        if (k == null || k.r < 1) continue;
        final aro = w.aros[p];
        if (aro != null) c.drawCircle(k.c, k.r + 4, Paint()..color = noche);
        c.drawCircle(k.c, k.r + (aro == null ? 2.5 : 3), Paint()..color = aro ?? (p == w.elegida ? Colors.white : colorHilo[p]));
        c
          ..save()
          ..clipPath(Path()..addOval(Rect.fromCircle(center: k.c, radius: k.r)))
          ..translate(k.c.dx - k.r, k.c.dy - k.r);
        PintaCara(p).paint(c, Size.square(k.r * 2));
        c.restore();
      }
    }
    if (w.barrido case final b? when b.value > 0 && b.value < 1) {
      final x = _Medidas.izq + b.value * (z.width - _Medidas.izq);
      c.drawRect(Rect.fromLTRB(x - 50, _Medidas.cab, x, z.height), Paint()..shader = const LinearGradient(colors: [Color(0x00FFE3A0), Color(0x77FFE3A0)]).createShader(Rect.fromLTRB(x - 50, 0, x, 1)));
      c.drawLine(Offset(x, _Medidas.cab), Offset(x, z.height), l(luna, 3));
    }
  }

  @override
  bool shouldRepaint(_Pinta o) => true;
}
