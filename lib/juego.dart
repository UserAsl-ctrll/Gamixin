import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'dibujos.dart';
import 'final_noche.dart';
import 'inicio.dart';
import 'modelo.dart';
import 'progreso.dart';
import 'tema.dart';

class Juego extends StatefulWidget {
  const Juego(this.casos, this.progreso, this.indice, {super.key});
  final List<Caso> casos;
  final Progreso progreso;
  final int indice;
  @override
  State<Juego> createState() => _JuegoState();
}

class _JuegoState extends State<Juego> {
  late final Caso caso = widget.casos[widget.indice];
  late final Partida partida = widget.progreso.partida(widget.indice);
  int hora = 0, persona = 0, pestana = 0;
  late final List<int?> objetivo = List.filled(caso.mano.length, null);
  late final List<int?> cuando = List.filled(caso.mano.length, null);

  void _cambia(VoidCallback f) {
    HapticFeedback.selectionClick();
    setState(f);
    widget.progreso.guarda(widget.indice);
  }

  bool get _planListo => !objetivo.contains(null) && !cuando.contains(null);

  void _vive() {
    final plan = [for (var i = 0; i < caso.mano.length; i++) Jugada(caso.mano[i], objetivo[i]!, cuando[i]!)];
    final r = caso.resultado(plan);
    if (r == Final.salvada) {
      _cambia(() {
        partida
          ..estado = Estado.ganado
          ..estrellas = partida.premio
          ..plan = jsonEncode([for (final c in plan) [c.tipo.name, c.objetivo, c.hora]]);
      });
      return;
    }
    _cambia(() {
      partida.fallos++;
      if (partida.fallos >= Partida.intentos) partida.estado = Estado.perdido;
    });
    if (partida.estado == Estado.perdido) return;
    final quedan = Partida.intentos - partida.fallos;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: tinta,
        title: Text(r == Final.crimen ? 'Han dado las doce' : 'Se ha escapado', style: titulo(24)),
        content: Text(
          '${r == Final.crimen ? 'Asesino y víctima se quedaron a solas. El veneno hizo el resto.' : 'La víctima vive, pero no coincidió con su asesino delante de testigos. Volverá a intentarlo.'}'
          '\n\n${quedan == 1 ? 'Te queda 1 intento.' : 'Te quedan $quedan intentos.'}',
          style: const TextStyle(fontSize: 16, height: 1.4),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Volver a pensar'))],
      ),
    );
  }

  Future<void> _pista() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: tinta,
        title: Text('¿Pedir una pista?', style: titulo(24)),
        content: Text('Te dirá dónde estaba ${personas[persona]} a las ${horas[hora]}. Cuesta una estrella.', style: const TextStyle(fontSize: 16, height: 1.4)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          TextButton(key: const ValueKey('siPista'), onPressed: () => Navigator.pop(context, true), child: const Text('Pedir pista')),
        ],
      ),
    );
    if (ok != true) return;
    _cambia(() {
      partida.pistas++;
      final s = caso.ruta[persona][hora];
      if (partida.colocada(persona, hora) != s) partida.coloca(persona, hora, s);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (partida.estado != Estado.abierto) {
      return FinalNoche(caso: caso, partida: partida, numero: widget.indice + 1, alSiguiente: widget.indice + 1 < widget.casos.length
          ? () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => Juego(widget.casos, widget.progreso, widget.indice + 1)))
          : null);
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: noche,
        titleSpacing: 0,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(children: [
            Text('Caso ${widget.indice + 1}', style: titulo(22)),
            const SizedBox(width: 10),
            Estrellas(partida.premio, lado: 20),
          ]),
        ),
        actions: [
          IconButton(
            tooltip: 'Pista',
            onPressed: partida.pistas < Partida.maxPistas ? _pista : null,
            icon: const Icon(Icons.lightbulb_outline),
          ),
          IconButton(tooltip: 'Cómo se juega', onPressed: () => muestraReglas(context), icon: const Icon(Icons.help_outline)),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, k) => Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: _Opciones(horas, hora, (i) => setState(() => hora = i!), expandir: true, clave: 'hora'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: SizedBox(
                height: (k.maxHeight * .36).clamp(150.0, 420.0),
                child: Casa(
                  sitios: [for (var p = 0; p < 4; p++) partida.colocada(p, hora)],
                  marcas: {for (var p = 0; p < 4; p++) if (partida.repetida(p, hora)) p: alerta},
                  alTocar: (s) => _cambia(() => partida.coloca(persona, hora, s)),
                  alSoltar: (p, s) => _cambia(() {
                    persona = p;
                    if (partida.colocada(p, hora) != s) partida.coloca(p, hora, s);
                  }),
                  descartes: [for (var s = 0; s < 4; s++) partida.marca(persona, hora, s) == 1],
                  alDescartar: (s) => _cambia(() => partida.descarta(persona, hora, s)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var p = 0; p < 4; p++) Expanded(child: _ficha(p))]),
            ),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(color: tinta, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                child: Column(children: [
                  Row(children: [
                    for (final (i, t) in const ['Pistas', 'Cuaderno', 'Cartas'].indexed)
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => pestana = i),
                          child: Container(
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(border: Border(bottom: BorderSide(width: 3, color: pestana == i ? luna : Colors.transparent))),
                            child: Text(t, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: pestana == i ? luna : tenue)),
                          ),
                        ),
                      ),
                  ]),
                  Expanded(child: [_pistas, _cuaderno, _cartas][pestana]()),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _ficha(int p) {
    final cara = Cara(p, lado: 50, elegida: persona == p);
    return Draggable<int>(
      data: p,
      feedback: Cara(p, lado: 60, elegida: true),
      child: GestureDetector(
        key: ValueKey('ficha$p'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => persona = p),
        child: Column(children: [
            cara,
            const SizedBox(height: 2),
            ExcludeSemantics(child: Text(personas[p], maxLines: 1, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2), style: TextStyle(fontWeight: FontWeight.w700, color: persona == p ? luna : tenue))),
          ]),
      ),
    );
  }

  Widget _pistas() => ListView(padding: const EdgeInsets.fromLTRB(8, 6, 8, 20), children: [
        for (var p = 0; p < 4; p++) _linea(p, Cara(p, lado: 34), '«${caso.dichos[p]}»'),
        const Padding(
          padding: EdgeInsets.fromLTRB(10, 12, 10, 2),
          child: Text('Pruebas, siempre ciertas', style: TextStyle(color: luna, fontWeight: FontWeight.w700)),
        ),
        for (final (i, t) in caso.pruebas.indexed) _linea(4 + i, const SizedBox(width: 34, child: Icon(Icons.search, color: luna, size: 22)), t),
      ]);

  Widget _linea(int i, Widget icono, String t) {
    final tachada = partida.tachadas.contains(i);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _cambia(() => tachada ? partida.tachadas.remove(i) : partida.tachadas.add(i)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(children: [
            icono,
            const SizedBox(width: 12),
            Expanded(
              child: Text(t, style: TextStyle(fontSize: 16, height: 1.3, color: tachada ? tenue.withValues(alpha: .6) : claro, decoration: tachada ? TextDecoration.lineThrough : null)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _cuaderno() => ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 20), children: [
        Row(children: [
          const SizedBox(width: 46),
          for (final h in horas) Expanded(child: Center(child: Text(h, style: const TextStyle(color: tenue, fontWeight: FontWeight.w700)))),
        ]),
        for (var p = 0; p < 4; p++)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              SizedBox(width: 46, child: Align(alignment: Alignment.centerLeft, child: Cara(p, lado: 36))),
              for (var h = 0; h < 3; h++) Expanded(child: Padding(padding: const EdgeInsets.only(left: 6), child: _celda(p, h))),
            ]),
          ),
        const SizedBox(height: 12),
        const Text('Toca una casilla para ir a esa persona y hora. En el plano, toca una sala para colocarla o la ✗ para descartarla.', style: TextStyle(color: tenue, height: 1.4)),
      ]);

  Widget _celda(int p, int h) {
    final s = partida.colocada(p, h);
    final aqui = p == persona && h == hora;
    return Material(
      color: s == null ? panel : colorSala[s],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(width: 2, color: partida.repetida(p, h) ? alerta : (aqui ? luna : Colors.transparent)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() {
          persona = p;
          hora = h;
        }),
        child: SizedBox(
          height: 48,
          child: s != null
              ? Icon(iconoSala[s], color: noche, semanticLabel: salas[s])
              : Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  for (var x = 0; x < 4; x++) Icon(iconoSala[x], size: 16, color: partida.marca(p, h, x) == 1 ? noche : colorSala[x]),
                ]),
        ),
      ),
    );
  }

  Widget _cartas() => ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 20), children: [
        for (final (i, c) in caso.mano.indexed)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: borde)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(iconoCarta[c], color: luna),
                const SizedBox(width: 8),
                Text(c.titulo, style: titulo(20)),
              ]),
              const SizedBox(height: 4),
              Text(c.ayuda, style: const TextStyle(color: tenue, height: 1.35)),
              const SizedBox(height: 10),
              _Opciones(c.objetivos, objetivo[i], (v) => setState(() => objetivo[i] = v), clave: 'c${i}o'),
              const SizedBox(height: 8),
              _Opciones(horas.sublist(c.primeraHora), cuando[i] == null ? null : cuando[i]! - c.primeraHora, (v) => setState(() => cuando[i] = v == null ? null : v + c.primeraHora), clave: 'c${i}h'),
            ]),
          ),
        const Text('Si las dos actúan a la misma hora, va primero la de arriba.', style: TextStyle(color: tenue)),
        const SizedBox(height: 12),
        FilledButton(key: const ValueKey('vivir'), onPressed: _planListo ? _vive : null, child: const Text('Vivir la noche')),
      ]);
}

const iconoCarta = {TipoCarta.llamada: Icons.call, TipoCarta.cerrojo: Icons.lock, TipoCarta.retraso: Icons.hourglass_bottom};

/// Selector de una opción. Con `expandir` ocupa todo el ancho y siempre hay una elegida.
class _Opciones extends StatelessWidget {
  const _Opciones(this.textos, this.elegida, this.alElegir, {this.expandir = false, required this.clave});
  final List<String> textos;
  final int? elegida;
  final void Function(int?) alElegir;
  final bool expandir;
  final String clave;

  Widget _boton(int i) {
    final si = elegida == i;
    return Semantics(
      selected: si,
      button: true,
      child: Material(
        color: si ? luna : tinta,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11), side: BorderSide(color: si ? luna : borde)),
        child: InkWell(
          key: ValueKey('$clave$i'),
          borderRadius: BorderRadius.circular(11),
          onTap: () => alElegir(si && !expandir ? null : i),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 60),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(widthFactor: 1, heightFactor: 1, child: Text(textos[i], style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: si ? noche : claro))),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => expandir
      ? Row(children: [for (var i = 0; i < textos.length; i++) Expanded(child: Padding(padding: EdgeInsets.only(left: i == 0 ? 0 : 8), child: _boton(i)))])
      : Wrap(spacing: 8, runSpacing: 8, children: [for (var i = 0; i < textos.length; i++) _boton(i)]);
}
