import 'package:material_ui/material_ui.dart';

import 'dibujos.dart';
import 'juego.dart';
import 'modelo.dart';
import 'progreso.dart';
import 'tema.dart';

/// El caso del día depende solo de la fecha: todos juegan el mismo sin servidor.
int casoDelDia(DateTime hoy, int total) =>
    DateTime.utc(hoy.year, hoy.month, hoy.day).difference(DateTime.utc(2026)).inDays % total;

class Inicio extends StatefulWidget {
  const Inicio(this.casos, this.progreso, {super.key});
  final List<Caso> casos;
  final Progreso progreso;
  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> {
  Future<void> _abre(int i) async {
    if (!widget.progreso.reglasVistas) {
      await muestraReglas(context);
      widget.progreso.reglasVistas = true;
      if (!mounted) return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => Juego(widget.casos, widget.progreso, i)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.casos.length, hoy = casoDelDia(DateTime.now(), total);
    final partidas = [for (var i = 0; i < total; i++) widget.progreso.partida(i)];
    final ganados = partidas.where((p) => p.estado == Estado.ganado).length;
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
            sliver: SliverList.list(children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text('Antes de\nMedianoche', style: titulo(40))),
                IconButton(
                  tooltip: 'Cómo se juega',
                  onPressed: () => muestraReglas(context),
                  icon: const Icon(Icons.help_outline, color: tenue, size: 28),
                ),
              ]),
              const SizedBox(height: 10),
              const Text('Alguien caerá envenenado a las doce. Descubre quién, y cambia la noche.',
                  style: TextStyle(fontSize: 17, color: tenue, height: 1.4)),
              const SizedBox(height: 22),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var p = 0; p < 4; p++) Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Cara(p, lado: 68)))]),
              const SizedBox(height: 22),
              FilledButton(onPressed: () => _abre(ganados == 0 ? 0 : hoy), child: Text(ganados == 0 ? 'Jugar el primer caso' : 'Caso del día: n.º ${hoy + 1}')),
              const SizedBox(height: 28),
              Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.end, spacing: 12, children: [
                Text('Todos los casos', style: titulo(21, claro)),
                Text('$ganados de $total resueltos', style: const TextStyle(color: tenue)),
              ]),
            ]),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 84, mainAxisSpacing: 8, crossAxisSpacing: 8, mainAxisExtent: 66 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.6)),
              itemCount: total,
              itemBuilder: (context, i) => Material(
                color: partidas[i].estado == Estado.ganado ? panel : tinta,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: i == hoy ? luna : borde)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _abre(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('${i + 1}', style: titulo(20, claro)),
                    if (partidas[i].estado == Estado.perdido)
                      const Icon(Icons.visibility, size: 16, color: tenue)
                    else
                      Estrellas(partidas[i].estrellas, lado: 15),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

Future<void> muestraReglas(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: tinta,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Cómo se juega', style: titulo(28)),
          for (final (t, d) in const [
            ('Descubre la noche', 'Cuatro personas pasan por la casa a las 21h, 22h y 23h. Nadie repite sala.'),
            ('Busca el crimen', 'Solo una vez en toda la noche quedan dos personas a solas en una sala. Una envenena a la otra, que caerá a medianoche.'),
            ('Pilla la mentira', 'Solo miente quien asesina. Las demás declaraciones y todas las pruebas son ciertas.'),
            ('Cambia la noche', 'Usa tus dos cartas para que asesino y víctima nunca queden a solas y, además, coincidan en una sala con algún testigo.'),
          ]) ...[
            const SizedBox(height: 18),
            Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(d, style: const TextStyle(fontSize: 16, color: tenue, height: 1.4)),
          ],
          const SizedBox(height: 18),
          const Text('Tienes 3 intentos. Cada fallo y cada pista te quita una estrella.', style: TextStyle(fontSize: 16, color: luna)),
          const SizedBox(height: 22),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido')),
        ]),
      ),
    );
