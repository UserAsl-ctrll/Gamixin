import 'package:material_ui/material_ui.dart';

import 'dibujos.dart';
import 'juego.dart';
import 'modelo.dart';
import 'narrativa.dart';
import 'partida.dart';
import 'sonido.dart';
import 'tema.dart';

/// Casos resueltos de un capítulo que abren el siguiente.
const paraAbrir = 4;

class Inicio extends StatefulWidget {
  const Inicio(this.casos, this.memoria, {super.key});
  final Casos casos;
  final Memoria memoria;
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  /// ¿Se ve la lista del modo asesino?
  late bool golpe = widget.memoria.golpe;
  List<Caso> get _casos => golpe ? widget.casos.golpes : widget.casos.historia;
  Map<int, Capitulo> get _capitulos => golpe ? golpes : capitulos;
  String get _prefijo => golpe ? 'g' : '';
  bool get _golpeAbierto => [for (var i = 0; i < widget.casos.historia.length; i++) if (widget.casos.historia[i].capitulo == 1) i].where((i) => widget.memoria.partida('$i', widget.casos.historia[i]).estrellas > 0).length >= paraAbrir;

  Partida _de(int i) => widget.memoria.partida('$_prefijo$i', _casos[i]);
  bool _hecho(int i) => _de(i).estrellas > 0;
  Iterable<int> _casosDe(int cap) => [for (var i = 0; i < _casos.length; i++) if (_casos[i].capitulo == cap) i];
  bool _abierto(int cap) => cap == 11 ? _golpeAbierto : cap == 1 || _casosDe(cap - 1).where(_hecho).length >= paraAbrir;

  Future<void> _ve(Widget w) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    if (mounted) setState(() {});
  }

  void _historia(int i) => _ve(Juego(historia: _casos, indice: i, memoria: widget.memoria, prefijo: _prefijo, abierto: _abierto));

  @override
  Widget build(BuildContext context) {
    final hoy = diaDe(DateTime.now()), diario = widget.casos.diarios[hoy % widget.casos.diarios.length];
    final hoyHecho = widget.memoria.partida('d$hoy', diario).estrellas > 0, racha = widget.memoria.racha(hoy);
    final siguiente = [for (var i = 0; i < _casos.length; i++) if (!_hecho(i) && _abierto(_casos[i].capitulo)) i].firstOrNull;
    final estrellas = [for (var i = 0; i < _casos.length; i++) _de(i).estrellas].fold(0, (a, b) => a + b);
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 20, 18, 28), children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text('Antes de\nMedianoche', style: titulo(40))),
            IconButton(
              tooltip: Sonido.activo ? 'Quitar sonido' : 'Poner sonido',
              onPressed: () => setState(() => widget.memoria.silencio = !(Sonido.activo = !Sonido.activo)),
              icon: Icon(Sonido.activo ? Icons.volume_up : Icons.volume_off, color: tenue),
            ),
            IconButton(tooltip: 'Cómo se juega', onPressed: () => muestraReglas(context, golpe: golpe), icon: const Icon(Icons.help_outline, color: tenue)),
          ]),
          const SizedBox(height: 8),
          Text(golpe ? 'Dibuja la noche. Envenena. Que cargue otro con la culpa.' : 'Dibuja la noche. Descubre el crimen. Cámbialo.', style: const TextStyle(fontSize: 17, color: tenue, height: 1.4)),
          const SizedBox(height: 18),
          SizedBox(height: 132, child: CustomPaint(painter: _Hilos(), child: const SizedBox.expand())),
          const SizedBox(height: 18),
          if (siguiente != null)
            FilledButton(
              onPressed: () => _historia(siguiente),
              child: Text(siguiente == 0 ? (golpe ? 'Dar el primer golpe' : 'Jugar') : 'Seguir: ${golpe ? 'golpe' : 'caso'} ${siguiente + 1}'),
            ),
          if (!golpe && _abierto(3)) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52), side: const BorderSide(color: borde), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () => _ve(Juego(historia: [diario], indice: 0, memoria: widget.memoria, dia: hoy)),
              child: Text('${hoyHecho ? 'Caso de hoy resuelto' : 'Caso de hoy'}${racha > 0 ? '. Racha: $racha ${racha == 1 ? 'día' : 'días'}' : ''}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ],
          const SizedBox(height: 26),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(minimumSize: const Size(0, 50), foregroundColor: tenue, selectedForegroundColor: noche, selectedBackgroundColor: golpe ? alerta : luna, side: const BorderSide(color: borde), textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'Figtree')),
            segments: const [
              ButtonSegment(value: false, icon: Icon(Icons.search), label: Text('Detective')),
              ButtonSegment(value: true, icon: Icon(Icons.science), label: Text('Asesino')),
            ],
            selected: {golpe},
            onSelectionChanged: (s) => setState(() => widget.memoria.golpe = golpe = s.single),
          ),
          for (final MapEntry(key: n, value: c) in _capitulos.entries) ...[
            const SizedBox(height: 28),
            Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.end, spacing: 12, children: [
              Text(c.titulo, style: titulo(22, _abierto(n) ? claro : tenue)),
              if (n == _capitulos.keys.first) Text('$estrellas de ${_casos.length * 3} estrellas', style: const TextStyle(color: tenue)),
            ]),
            const SizedBox(height: 3),
            Text(_abierto(n) ? c.novedad : 'Se abre al resolver $paraAbrir casos de «${(_capitulos[n - 1] ?? capitulos[1]!).titulo}».', style: const TextStyle(color: tenue, height: 1.35)),
            if (_abierto(n)) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final i in _casosDe(n)) _boton(i, i == siguiente)]),
            ],
          ],
        ]),
      ),
    );
  }

  Widget _boton(int i, bool toca) => Material(
        color: _hecho(i) ? panel : tinta,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: toca ? luna : borde)),
        child: InkWell(
          key: ValueKey('caso$i'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => _historia(i),
          child: SizedBox(
            width: 62,
            height: 58,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(mainAxisSize: MainAxisSize.min, children: [Text('${i + 1}', style: titulo(20, claro)), Estrellas(_de(i).estrellas, lado: 14)]),
            ),
          ),
        ),
      );
}

/// Dibujo de portada: los cinco hilos se cruzan camino de la medianoche.
class _Hilos extends CustomPainter {
  @override
  void paint(Canvas c, Size z) {
    const y = [[.1, .6, .3], [.35, .1, .3], [.6, .35, .85], [.85, .85, .1], [.98, .6, .62]];
    for (final brillo in [true, false]) {
      for (var p = 0; p < 5; p++) {
        Offset o(int i) => Offset(24 + i * (z.width - 48) / 2, 20 + y[p][i] * (z.height - 40));
        final t = Path()..moveTo(o(0).dx, o(0).dy);
        for (var i = 0; i < 2; i++) {
          final x = (o(i).dx + o(i + 1).dx) / 2;
          t.cubicTo(x, o(i).dy, x, o(i + 1).dy, o(i + 1).dx, o(i + 1).dy);
        }
        final q = Paint()
          ..color = colorHilo[p].withValues(alpha: brillo ? .35 : 1)
          ..strokeWidth = brillo ? 13 : 4.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        if (brillo) q.maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
        c.drawPath(t, q);
        if (brillo) continue;
        const r = 21.0;
        final k = o(const [0, 1, 2, 0, 1][p]);
        c
          ..drawCircle(k, r + 3, Paint()..color = colorHilo[p])
          ..save()
          ..clipPath(Path()..addOval(Rect.fromCircle(center: k, radius: r)))
          ..translate(k.dx - r, k.dy - r);
        PintaCara(p).paint(c, const Size.square(r * 2));
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_Hilos o) => false;
}

Future<void> muestraReglas(BuildContext context, {bool golpe = false}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: tinta,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Cómo se juega', style: titulo(28)),
          for (final (t, d) in golpe ? const [
            ('Dibuja la noche', 'Tu hilo ya está puesto. Averigua por dónde pasaron los demás. Nadie repite sala, y nadie se queda a solas con tu víctima.'),
            ('Descubre quién sospecha', 'Una persona te miente porque sospecha de ti. Tu víctima no sabe nada y dice la verdad. Las pruebas siempre son ciertas.'),
            ('Da el golpe', 'Usa tus cartas para quedarte a solas con tu víctima. A otra hora, antes o después, debe quedarse a solas con ella quien sospecha de ti. Tu veneno hace efecto a las doce y le echarán la culpa.'),
          ] : const [
            ('Dibuja la noche', 'Cada persona es un hilo que pasa por una sala cada hora. Nadie repite sala. Pasa el dedo por el tablero, o toca una casilla. Tócala otra vez para tacharla.'),
            ('Descubre el crimen', 'Solo una vez en toda la noche quedan dos personas a solas: una envenena a la otra. Solo miente quien asesina, y las pruebas siempre son ciertas.'),
            ('Cambia el destino', 'Suelta tus cartas sobre los hilos. El asesino atacará en cuanto pille a su víctima a solas y, si no lo consigue, irá a por ella a última hora. Haz que entonces haya testigos.'),
          ]) ...[
            const SizedBox(height: 18),
            Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(d, style: const TextStyle(fontSize: 16, color: tenue, height: 1.4)),
          ],
          const SizedBox(height: 22),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido')),
        ]),
      ),
    );
