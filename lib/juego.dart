import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'dibujos.dart';
import 'inicio.dart';
import 'modelo.dart';
import 'narrativa.dart';
import 'partida.dart';
import 'sonido.dart';
import 'tablero.dart';
import 'tema.dart';

class Juego extends StatefulWidget {
  const Juego({super.key, required this.historia, required this.indice, required this.memoria, this.dia, this.abierto, this.prefijo = ''});

  /// Distingue el guardado del modo asesino.
  final String prefijo;
  final List<Caso> historia;
  final int indice;
  final Memoria memoria;

  /// Día del caso diario, o null si es un caso de la historia.
  final int? dia;
  final bool Function(int capitulo)? abierto;
  @override
  State<Juego> createState() => _JuegoState();
}

class _JuegoState extends State<Juego> with SingleTickerProviderStateMixin {
  late final Caso caso = widget.historia[widget.indice];
  late final String _id = widget.dia == null ? '${widget.prefijo}${widget.indice}' : 'd${widget.dia}';
  late final Partida partida = widget.memoria.partida(_id, caso);
  late final AnimationController _reloj = AnimationController(vsync: this, duration: Duration(milliseconds: 750 * caso.horas));
  late int persona = _primera;
  late final Map<int, String> _consejos = caso.esGolpe ? consejosGolpe : consejos;
  String get _v => personas[caso.victima];
  String get _z => personas[caso.mentiroso];
  int get _primera => [for (var p = 0; p < caso.gente; p++) p].firstWhere((p) => !partida.fijo(p), orElse: () => 0);
  int? carta;
  Set<int> foco = {};
  int _horaOida = -1;
  late bool _novedad = widget.dia == null && (_consejos.containsKey(widget.indice) || (widget.indice > 0 && widget.historia[widget.indice - 1].capitulo != caso.capitulo));

  @override
  void initState() {
    super.initState();
    _reloj
      ..addListener(_oye)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _final();
      });
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  void _cambia(VoidCallback f) {
    setState(f);
    widget.memoria.guarda(_id);
  }

  void _avisa(String t) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 3)));

  Future<void> _reinicia() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: tinta,
        title: Text('¿Empezar de nuevo?', style: titulo(24)),
        content: const Text('Se borrará lo que has dibujado. Tus estrellas se conservan.', style: TextStyle(fontSize: 16, height: 1.4)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Empezar de nuevo')),
        ],
      ),
    );
    if (ok != true) return;
    _reloj.reset();
    _cambia(() {
      partida.reinicia();
      persona = _primera;
      foco = {};
      carta = null;
    });
  }

  // --- Acto 1: dibujar la noche ---

  void _pon(int p, Casilla c, {required bool toque}) {
    if (partida.fijo(p)) return _avisa('El hilo de ${personas[p]} ya es seguro');
    if (!toque && partida.sitios[p][c.hora] == c.sala) return setState(() => persona = p);
    HapticFeedback.selectionClick();
    _cambia(() {
      persona = p;
      foco = {};
      toque ? partida.toca(p, c.hora, c.sala) : partida.coloca(p, c.hora, c.sala);
    });
    if (partida.sitios[p][c.hora] == c.sala) Sonido.toca('nota$p');
    if (partida.revisa()?.encaja ?? false) {
      HapticFeedback.heavyImpact();
      Sonido.toca('encaja');
      _cambia(() => partida.acto = Acto.revelado);
    }
  }

  Future<void> _pista() async {
    if (partida.acto == Acto.rescate) return _pistaRescate();
    final errada = partida.errada, paso = errada == null ? partida.siguientePaso : null;
    if (errada == null && paso == null) return _avisa('Ya lo tienes casi todo: completa los hilos');
    if (!await _pregunta()) return;
    if (errada != null) {
      _cambia(() {
        partida
          ..pistas += 1
          ..borra(errada);
        persona = errada;
      });
      return _avisa('El hilo de ${personas[errada]} no era así. Lo he borrado');
    }
    final p = caso.pasos[paso!];
    _cambia(() {
      partida.pistas++;
      foco = {...p.pistas};
    });
    if (!mounted) return;
    final di = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: panel,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(p.pistas.length == 1 ? 'Fíjate en esto' : 'Míralas juntas', style: titulo(24)),
            for (final i in p.pistas) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_textoPista(i), style: const TextStyle(fontSize: 16, height: 1.35))),
            if (caso.esGolpe) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Y recuerda: $_v no miente y nunca está a solas con nadie.', style: const TextStyle(fontSize: 16, height: 1.35, color: veneno))),
            const SizedBox(height: 18),
            FilledButton(onPressed: () => Navigator.pop(context, false), child: const Text('Déjame pensar')),
            TextButton(key: const ValueKey('deduce'), onPressed: () => Navigator.pop(context, true), child: const Text('Apúntalo en el tablero')),
          ]),
        ),
      ),
    );
    if (di != true || !mounted) return;
    _cambia(() => partida.apunta(paso));
    _avisa([
      for (final i in p.inocentes) '${personas[i]} dice la verdad.',
      if (p.descartes.isNotEmpty) 'He tachado lo que ya no puede ser.',
    ].join(' '));
    if (partida.revisa()?.encaja ?? false) _cambia(() => partida.acto = Acto.revelado);
  }

  Future<bool> _pregunta() async =>
      partida.pistas > 0 ||
      (await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: tinta,
              title: Text('¿Una pista?', style: titulo(24)),
              content: const Text('Perderás la estrella de resolverlo sin ayuda. Después puedes pedir todas las que quieras.', style: TextStyle(fontSize: 16, height: 1.4)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
                TextButton(key: const ValueKey('siPista'), onPressed: () => Navigator.pop(context, true), child: const Text('Dame la pista')),
              ],
            ),
          ) ??
          false);

  String _textoPista(int i) => i < caso.gente ? '${personas[i]}: «${caso.dichos[i].dicho(caso.horas)}»' : caso.pruebas[i - caso.gente].prueba(caso.horas);

  // --- Acto 2: cambiar la noche ---

  void _suelta(int i, Casilla c, int? p) {
    final t = caso.mano[i];
    if (c.hora < t.primeraHora) return _avisa('A primera hora todos están entrando. Prueba más tarde');
    if (t.sobrePersona && p == null) return _avisa('${t.titulo}: suéltala sobre una persona');
    _juega(i, Jugada(t, t == TipoCarta.apagon ? 0 : (t.sobrePersona ? p! : c.sala), c.hora));
  }

  void _juega(int i, Jugada j) {
    HapticFeedback.mediumImpact();
    _cambia(() {
      partida
        ..jugadas[i] = j
        ..movimientos += 1;
      carta = null;
    });
    Sonido.toca(partida.logrado ? 'encaja' : 'carta');
  }

  Future<void> _pistaRescate() async {
    final i = [for (var x = 0; x < caso.mano.length; x++) if (partida.jugadas[x]?.texto(caso.horas) != caso.plan[x].texto(caso.horas)) x].firstOrNull;
    if (i == null || !await _pregunta()) return;
    partida.pistas++;
    _juega(i, caso.plan[i]);
    _avisa('${caso.plan[i].texto(caso.horas)}. Ese paso es bueno');
  }

  void _medianoche() {
    _horaOida = -1;
    _reloj.forward(from: 0);
    setState(() {});
  }

  void _oye() {
    final h = (_reloj.value * caso.horas).floor();
    if (h == _horaOida || h >= caso.horas) return;
    _horaOida = h;
    Sonido.toca('nota${h % 5}');
    HapticFeedback.selectionClick();
  }

  void _final() {
    Sonido.toca('campana');
    Sonido.toca('salvada');
    HapticFeedback.heavyImpact();
    _cambia(partida.gana);
    if (widget.dia != null) widget.memoria.anotaDia(widget.dia!);
  }

  void _comparte() {
    final nombre = widget.dia == null ? '${caso.esGolpe ? 'golpe' : 'caso'} ${widget.indice + 1}' : 'caso del día ${widget.dia! + 1}';
    Clipboard.setData(ClipboardData(text: 'Antes de Medianoche, $nombre\n${'⭐' * _premio}${'▪️' * (3 - _premio)}\nHe cambiado la noche en ${partida.movimientos} ${partida.movimientos == 1 ? 'movimiento' : 'movimientos'}.'));
    _avisa('Resultado copiado, sin destripar nada');
  }

  int get _premio => 1 + (partida.pistas == 0 ? 1 : 0) + (partida.rescateLimpio ? 1 : 0);

  // --- Pantalla ---

  @override
  Widget build(BuildContext context) {
    final a = partida.acto, dibujo = a == Acto.dibujo;
    final fin = dibujo || caso.esGolpe ? null : partida.desenlace, golpe = dibujo || !caso.esGolpe ? null : partida.golpe;
    final original = a == Acto.dibujo || a == Acto.revelado ? null : caso.noche;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(widget.dia == null ? '${caso.esGolpe ? 'Golpe' : 'Caso'} ${widget.indice + 1}' : 'Caso de hoy', style: titulo(22))),
        actions: [
          if (dibujo || a == Acto.rescate) IconButton(tooltip: 'Pista', onPressed: _pista, icon: const Icon(Icons.lightbulb_outline)),
          IconButton(tooltip: 'Empezar de nuevo', onPressed: _reinicia, icon: const Icon(Icons.restart_alt)),
          IconButton(tooltip: 'Cómo se juega', onPressed: () => muestraReglas(context, golpe: caso.esGolpe), icon: const Icon(Icons.help_outline)),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, k) => Column(children: [
            Center(
              child: SizedBox(
                width: k.maxWidth.clamp(0, 640),
                height: (28 + caso.nSalas * 82.0).clamp(0, k.maxHeight * .54),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Tablero(
                    sitios: fin?.noche ?? golpe?.noche ?? partida.sitios,
                    nSalas: caso.nSalas,
                    original: original,
                    elegida: dibujo ? persona : null,
                    cruces: dibujo ? {for (var h = 0; h < caso.horas; h++) for (var s = 0; s < caso.nSalas; s++) if (partida.cruz(persona, h, s)) (hora: h, sala: s)} : const {},
                    resaltes: golpe == null ? _resaltes(fin) : _resaltesGolpe(golpe),
                    aros: dibujo ? const {} : {caso.asesino: alerta, caso.victima: veneno, if (caso.esGolpe) caso.mentiroso: luna},
                    candados: {for (final j in partida.jugadas) if (j?.tipo == TipoCarta.cerrojo) (hora: j!.hora, sala: j.objetivo)},
                    apagadas: {for (final j in partida.jugadas) if (j?.tipo == TipoCarta.apagon) j!.hora},
                    encendido: a == Acto.revelado || a == Acto.ganado,
                    barrido: _reloj,
                    alTocar: dibujo
                        ? (c, _) => _pon(persona, c, toque: true)
                        : a == Acto.rescate && carta != null
                            ? (c, p) => _suelta(carta!, c, p)
                            : null,
                    alTrazar: dibujo ? (p, c) => _pon(p, c, toque: false) : null,
                    alSoltar: a == Acto.rescate && !_reloj.isAnimating ? _suelta : null,
                  ),
                ),
              ),
            ),
            if (dibujo) Padding(padding: const EdgeInsets.fromLTRB(10, 8, 10, 6), child: Row(children: [for (var p = 0; p < caso.gente; p++) Expanded(child: _ficha(p))])) else const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(color: tinta, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: KeyedSubtree(
                    key: ValueKey(a),
                    child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 20), children: switch (a) {
                      Acto.dibujo => _panelPistas(),
                      Acto.revelado => caso.esGolpe ? _panelSospecha() : _panelRevelado(),
                      Acto.rescate => _panelCartas(fin, golpe),
                      Acto.ganado => _panelFinal(fin),
                    }),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Map<Casilla, Color> _resaltes(Desenlace? fin) {
    if (fin == null) {
      // Solo se marcan las horas en las que ya se ha colocado a todos.
      return {
        for (var h = 0; h < caso.horas; h++)
          if (partida.sitios.every((r) => r[h] != null))
            for (var s = 0; s < caso.nSalas; s++) if (partida.sitios.where((r) => r[h] == s).length == 2 && (!caso.esGolpe || partida.sitios[caso.victima][h] == s)) (hora: h, sala: s): alerta
      };
    }
    if (fin.crimen case final h?) return {(hora: h, sala: fin.noche[caso.victima][h]): alerta};
    return {(hora: caso.horas - 1, sala: fin.noche[caso.victima].last): luna};
  }

  Map<Casilla, Color> _resaltesGolpe(Golpe g) => {
        if (g.suya case final h?) (hora: h, sala: g.noche[caso.victima][h]): luna,
        if (g.tuya case final h?) (hora: h, sala: g.noche[caso.victima][h]): alerta,
      };

  Widget _ficha(int p) {
    final si = p == persona;
    return Semantics(
      selected: si,
      button: true,
      child: GestureDetector(
        key: ValueKey('ficha$p'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => persona = p),
        child: Column(children: [
          AnimatedScale(scale: si ? 1.1 : .92, duration: const Duration(milliseconds: 150), child: Cara(p, lado: 46, marca: si ? Colors.white : colorHilo[p])),
          const SizedBox(height: 4),
          ExcludeSemantics(
            child: FittedBox(fit: BoxFit.scaleDown, child: Text('${personas[p]}${caso.esGolpe && p == caso.asesino ? ' (tú)' : partida.completo(p) ? ' ✓' : ''}', maxLines: 1, textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2), style: TextStyle(fontWeight: FontWeight.w700, color: si ? colorHilo[p] : tenue))),
          ),
        ]),
      ),
    );
  }

  Widget _aviso(String t, {Color color = luna}) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(12)),
        child: Text(t, style: TextStyle(fontSize: 16, height: 1.35, color: Color.lerp(color, claro, .35))),
      );

  Widget _consejo() => !_novedad
      ? const SizedBox.shrink()
      : GestureDetector(onTap: () => setState(() => _novedad = false), child: _aviso(_consejos[widget.indice] ?? (capitulos[caso.capitulo] ?? golpes[caso.capitulo])!.novedad));

  List<Widget> _panelPistas() {
    final r = partida.revisa(), mienten = r?.dichos.where((d) => !d).length ?? 0;
    return [
      _consejo(),
      if (r != null && !r.encaja)
        _aviso(
          [
            if (r.pruebas.contains(false)) 'Hay pruebas que no se cumplen.',
            if (mienten != 1) mienten == 0 ? 'Nadie miente, y alguien tiene que mentir.' : 'Mienten $mienten personas, y solo puede mentir una.',
            if (caso.esGolpe && r.encuentros > 0) '$_v se queda a solas con alguien, y eso no pasó.',
            if (!caso.esGolpe && r.encuentros != 1) r.encuentros == 0 ? 'Nadie se queda a solas con otra persona.' : 'Hay ${r.encuentros} encuentros a solas, y solo puede haber uno.',
            if (caso.esGolpe && mienten == 1 && !r.dichos[caso.victima]) '$_v no puede mentir: no sospecha nada.',
            if (!caso.esGolpe && !r.pruebas.contains(false) && mienten == 1 && r.encuentros == 1) 'Quien miente no está en la sala del crimen.',
          ].join(' '),
          color: alerta,
        ),
      if (caso.esGolpe)
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
          child: Row(children: [
            Cara(caso.victima, lado: 34, marca: veneno),
            const SizedBox(width: 12),
            Expanded(child: Text('Tu víctima es $_v. No miente y nunca está a solas con nadie.', style: const TextStyle(fontSize: 16, height: 1.3, color: veneno, fontWeight: FontWeight.w700))),
          ]),
        ),
      for (var p = 0; p < caso.gente; p++) if (!caso.esGolpe || p != caso.asesino) _linea(p, Cara(p, lado: 34, marca: colorHilo[p]), '«${caso.dichos[p].dicho(caso.horas)}»', r?.dichos[p]),
      const Padding(padding: EdgeInsets.fromLTRB(6, 10, 6, 2), child: Text('Pruebas, siempre ciertas', style: TextStyle(color: luna, fontWeight: FontWeight.w700))),
      for (final (i, x) in caso.pruebas.indexed) _linea(caso.gente + i, const SizedBox(width: 34, child: Icon(Icons.search, color: luna, size: 22)), x.prueba(caso.horas), r?.pruebas[i]),
    ];
  }

  Widget _linea(int i, Widget icono, String t, bool? cumple) {
    final tachada = partida.tachadas.contains(i);
    return Material(
      color: foco.contains(i) ? luna.withValues(alpha: .18) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _cambia(() => tachada ? partida.tachadas.remove(i) : partida.tachadas.add(i)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: Row(children: [
              icono,
              const SizedBox(width: 12),
              Expanded(child: Text(t, style: TextStyle(fontSize: 16, height: 1.3, color: tachada ? tenue.withValues(alpha: .6) : claro, decoration: tachada ? TextDecoration.lineThrough : null))),
              if (cumple != null) Icon(cumple ? Icons.check_circle : Icons.cancel, color: cumple ? veneno : alerta, size: 22, semanticLabel: cumple ? 'Se cumple' : 'No se cumple'),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _pareja() {
    final e = caso.crimen;
    return Row(children: [
      Cara(caso.asesino, lado: 60, marca: alerta),
      const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward, color: alerta)),
      Cara(caso.victima, lado: 60, marca: veneno),
      const SizedBox(width: 14),
      Expanded(child: Text('${personas[caso.asesino]} envenena a ${personas[caso.victima]} ${const ['en la Cocina', 'en el Salón', 'en el Jardín', 'en la Biblioteca'][e.sala]} a las ${textoHora(e.hora, caso.horas)}', style: titulo(18, claro))),
    ]);
  }

  List<Widget> _panelRevelado() => [
        Text('La noche encaja', style: titulo(30)),
        const SizedBox(height: 14),
        _pareja(),
        const SizedBox(height: 14),
        Text('Mentía: «${caso.dichos[caso.asesino].dicho(caso.horas)}».', style: const TextStyle(fontSize: 16, color: tenue, height: 1.4)),
        const SizedBox(height: 6),
        Text(moviles[caso.asesino][caso.victima], style: const TextStyle(fontSize: 16, height: 1.4)),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => _cambia(() => partida.acto = Acto.rescate), child: const Text('Cambiar la noche')),
      ];

  List<Widget> _panelSospecha() => [
        Text('$_z sospecha de ti', style: titulo(30)),
        const SizedBox(height: 14),
        Row(children: [
          Cara(caso.mentiroso, lado: 60, marca: luna),
          const SizedBox(width: 14),
          Expanded(child: Text('Te ha mentido: «${caso.dichos[caso.mentiroso].dicho(caso.horas)}».', style: const TextStyle(fontSize: 16, height: 1.4))),
        ]),
        const SizedBox(height: 14),
        Text(agravios[caso.asesino][caso.victima], style: const TextStyle(fontSize: 16, color: tenue, height: 1.4)),
        const SizedBox(height: 6),
        Text('Esta noche te vengas de $_v, y $_z cargará con la culpa.', style: const TextStyle(fontSize: 16, height: 1.4)),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => _cambia(() => partida.acto = Acto.rescate), child: const Text('Dar el golpe')),
      ];

  Widget _meta(String quien, int? hora, Color color, int p) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Cara(p, lado: 34, marca: color),
          const SizedBox(width: 12),
          Expanded(child: Text(hora == null ? '$quien aún no se queda a solas con $_v' : '$quien, a solas con $_v a las ${textoHora(hora, caso.horas)}', style: TextStyle(fontSize: 16, height: 1.3, color: hora == null ? tenue : claro))),
          Icon(hora == null ? Icons.radio_button_unchecked : Icons.check_circle, color: hora == null ? tenue : veneno, size: 24),
        ]),
      );

  List<Widget> _panelCartas(Desenlace? fin, Golpe? golpe) {
    final k = personas[caso.asesino], v = personas[caso.victima];
    final faltan = partida.jugadas.where((j) => j == null).length;
    return [
      _consejo(),
      if (golpe != null) ...[_meta('$k (tú)', golpe.tuya, alerta, caso.asesino), _meta(_z, golpe.suya, luna, caso.mentiroso)],
      if (fin != null) _aviso(
        fin.crimen == null
            ? '$k irá a por $v a última hora, pero no estarán a solas.'
            : fin.acecho && fin.crimen == caso.horas - 1
                ? '$k no ha podido antes y va a por $v a última hora. Nadie lo ve.'
                : '$k pilla a $v a solas a las ${textoHora(fin.crimen!, caso.horas)}.',
        color: fin.crimen == null ? veneno : alerta,
      ),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < caso.mano.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: _carta(i))],
      ]),
      const SizedBox(height: 10),
      if (partida.logrado)
        FilledButton(key: const ValueKey('doce'), onPressed: _reloj.isAnimating ? null : _medianoche, child: const Text('Que den las doce'))
      else
        Text(carta != null ? caso.mano[carta!].ayuda : (faltan > 0 ? 'Arrastra una carta al tablero, o tócala para leer qué hace.' : caso.esGolpe ? 'Mueve las cartas hasta cumplir los dos encuentros.' : 'Mueve las cartas hasta que haya testigos.'), style: const TextStyle(fontSize: 15, color: tenue, height: 1.4)),
    ];
  }

  Widget _carta(int i) {
    final t = caso.mano[i], j = partida.jugadas[i], si = carta == i;
    final cuerpo = Container(
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(color: si ? luna : (j == null ? panel : tinta), borderRadius: BorderRadius.circular(14), border: Border.all(width: 2, color: si || j != null ? luna : borde)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(iconoCarta[t], color: si ? noche : luna, size: 28),
        const SizedBox(height: 4),
        FittedBox(child: Text(t.titulo, style: titulo(17, si ? noche : claro))),
        if (j != null)
          Text('${t == TipoCarta.apagon ? '' : '${t.sobrePersona ? personas[j.objetivo] : salas[j.objetivo]}, '}${textoHora(j.hora, caso.horas)}', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: si ? noche : tenue)),
      ]),
    );
    return Draggable<int>(
      key: ValueKey('carta$i'),
      data: i,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Transform.translate(
        offset: const Offset(-26, -74),
        child: Container(width: 52, height: 52, decoration: const BoxDecoration(color: luna, shape: BoxShape.circle), child: Icon(iconoCarta[t], color: noche, size: 28)),
      ),
      onDragStarted: () => setState(() => carta = i),
      onDraggableCanceled: (_, _) => setState(() => carta = null),
      child: Semantics(button: true, selected: si, child: GestureDetector(onTap: () => setState(() => carta = si ? null : i), child: cuerpo)),
    );
  }

  List<Widget> _panelFinal(Desenlace? fin) {
    final t = fin == null ? const <String>[] : [for (var p = 0; p < caso.gente; p++) if (p != caso.asesino && p != caso.victima && fin.noche[p].last == fin.noche[caso.victima].last) personas[p]];
    final sig = widget.indice + 1, hay = widget.dia == null && sig < widget.historia.length && (widget.abierto?.call(widget.historia[sig].capitulo) ?? true);
    return [
      Text(fin == null ? 'El golpe perfecto' : '$_v vive', style: titulo(32)),
      const SizedBox(height: 6),
      Text(fin == null ? 'Dan las doce y $_v cae sobre el postre. Todos recuerdan haber visto a $_z a solas con $_v. De ti no se acuerda nadie.' : '${personas[caso.asesino]} llegó con el veneno en la mano. ${testigos(t)}', style: const TextStyle(fontSize: 17, height: 1.4)),
      const SizedBox(height: 14),
      for (final (ok, x) in [(true, fin == null ? 'Sin sospechas' : 'Noche salvada'), (partida.pistas == 0, 'Sin pedir pistas'), (partida.rescateLimpio, '${fin == null ? 'Golpe' : 'Rescate'} limpio: ${caso.mano.length + 2} movimientos o menos (${partida.movimientos})')])
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            Icon(ok ? Icons.star_rounded : Icons.star_outline_rounded, color: ok ? luna : borde, size: 28),
            const SizedBox(width: 10),
            Expanded(child: Text(x, style: TextStyle(fontSize: 16, color: ok ? claro : tenue))),
          ]),
        ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => hay
            ? Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => Juego(historia: widget.historia, indice: sig, memoria: widget.memoria, prefijo: widget.prefijo, abierto: widget.abierto)))
            : Navigator.of(context).pop(),
        child: Text(hay ? (caso.esGolpe ? 'Siguiente golpe' : 'Siguiente caso') : 'Volver al inicio'),
      ),
      TextButton.icon(onPressed: _comparte, icon: const Icon(Icons.copy), label: const Text('Copiar resultado')),
    ];
  }
}
