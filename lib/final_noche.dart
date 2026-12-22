import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'dibujos.dart';
import 'modelo.dart';
import 'progreso.dart';
import 'tema.dart';

/// Reproduce la noche hora a hora y explica qué pasó.
class FinalNoche extends StatefulWidget {
  const FinalNoche({super.key, required this.caso, required this.partida, required this.numero, this.alSiguiente});
  final Caso caso;
  final Partida partida;
  final int numero;
  final VoidCallback? alSiguiente;
  @override
  State<FinalNoche> createState() => _FinalNocheState();
}

class _FinalNocheState extends State<FinalNoche> {
  late final bool gano = widget.partida.estado == Estado.ganado;
  late final List<Jugada> plan = gano
      ? [for (final c in jsonDecode(widget.partida.plan!) as List) Jugada.deJson(c as List)]
      : widget.caso.buenos.first;
  late bool cambiada = gano;
  int hora = 0;
  Timer? reloj;

  Caso get caso => widget.caso;

  @override
  void initState() {
    super.initState();
    _reproduce();
  }

  void _reproduce() {
    reloj?.cancel();
    hora = 0;
    reloj = Timer.periodic(const Duration(milliseconds: 1700), (t) {
      if (hora == 2) return t.cancel();
      setState(() => hora++);
    });
  }

  @override
  void dispose() {
    reloj?.cancel();
    super.dispose();
  }

  String _pie(Noche n) {
    final a = caso.asesino, v = caso.victima;
    if (n[a][hora] != n[v][hora]) return '${personas[a]} y ${personas[v]} están en salas distintas.';
    final testigos = [for (var p = 0; p < 4; p++) if (p != a && p != v && n[p][hora] == n[a][hora]) personas[p]];
    if (testigos.isEmpty) return '${personas[a]} y ${personas[v]} se quedan a solas. Aquí ocurre el crimen.';
    return '${personas[a]} y ${personas[v]} coinciden, pero ${testigos.join(' y ')} ${testigos.length == 1 ? 'está' : 'están'} delante.';
  }

  void _copia() {
    final e = widget.partida.estrellas;
    Clipboard.setData(ClipboardData(text: 'Antes de Medianoche, caso ${widget.numero}\n${'⭐' * e}${'▪️' * (3 - e)}\n${gano ? 'He salvado la noche.' : 'Se me ha escapado.'}'));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Resultado copiado, sin destripar nada')));
  }

  @override
  Widget build(BuildContext context) {
    final n = cambiada ? caso.simula(plan) : caso.ruta;
    final cierre = cambiada ? plan.where((c) => c.tipo == TipoCarta.cerrojo && c.hora == hora).firstOrNull : null;
    return Scaffold(
      appBar: AppBar(backgroundColor: noche, titleSpacing: 0, title: Text('Caso ${widget.numero}', style: titulo(22))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 24), children: [
          Text(gano ? 'Noche salvada' : 'Han dado las doce', style: titulo(34)),
          const SizedBox(height: 8),
          Row(children: [
            if (gano) ...[Estrellas(widget.partida.estrellas, lado: 28), const Spacer()] else const Expanded(child: Text('Se acabaron los intentos. Esto fue lo que pasó.', style: TextStyle(color: tenue, fontSize: 16))),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            for (final (v, t) in [(true, gano ? 'Tu noche' : 'Cómo salvarla'), (false, 'La original')])
              Expanded(
                child: TextButton(
                  onPressed: () => setState(() {
                    cambiada = v;
                    _reproduce();
                  }),
                  child: Text(t, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: cambiada == v ? luna : tenue, decoration: cambiada == v ? TextDecoration.underline : null, decorationColor: luna)),
                ),
              ),
          ]),
          SizedBox(
            height: 270,
            child: Casa(sitios: [for (final r in n) r[hora]], marcas: {caso.asesino: alerta, caso.victima: veneno}, cerrada: cierre?.objetivo),
          ),
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(horas[hora], style: titulo(24)),
            const SizedBox(width: 14),
            Expanded(child: SizedBox(height: 66, child: Text(_pie(n), style: const TextStyle(fontSize: 16, height: 1.35)))),
            IconButton(tooltip: 'Ver otra vez', onPressed: () => setState(_reproduce), icon: const Icon(Icons.replay, color: luna)),
          ]),
          const Divider(color: borde, height: 24),
          Text(caso.resumen, style: titulo(19, claro)),
          const SizedBox(height: 8),
          Text('Mentía al decir: «${caso.dichos[caso.asesino]}»', style: const TextStyle(fontSize: 16, color: tenue, height: 1.4)),
          const SizedBox(height: 8),
          Text('${gano ? 'Tu plan' : 'Un plan que funciona'}: ${plan.map((c) => c.texto).join('. ')}.', style: const TextStyle(fontSize: 16, color: tenue, height: 1.4)),
          const SizedBox(height: 22),
          if (widget.alSiguiente != null) FilledButton(onPressed: widget.alSiguiente, child: const Text('Siguiente caso')),
          const SizedBox(height: 6),
          TextButton.icon(onPressed: _copia, icon: const Icon(Icons.copy), label: const Text('Copiar resultado')),
        ]),
      ),
    );
  }
}
