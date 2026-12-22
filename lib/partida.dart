/// Estado de una partida y guardado en el móvil. Sin interfaz.
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'modelo.dart';

enum Acto { dibujo, revelado, rescate, ganado }

/// Qué falla en la noche dibujada. `encuentros`: a solas en toda la noche o, en el modo asesino, a solas con tu víctima.
typedef Revision = ({List<bool> dichos, List<bool> pruebas, int encuentros, bool encaja});

class Partida {
  Partida(this.caso) {
    sitios = [for (var p = 0; p < caso.gente; p++) [for (var h = 0; h < caso.horas; h++) fijo(p) ? caso.noche[p][h] : null]];
    jugadas = List.filled(caso.mano.length, null);
    if (caso.dados == caso.gente) acto = Acto.rescate;
  }

  factory Partida.deJson(Caso caso, Map<String, dynamic> j) => Partida(caso)
    ..sitios = [for (final r in j['n'] as List) (r as List).cast<int?>().toList()]
    ..cruces = {...(j['x'] as List).cast<int>()}
    ..tachadas = {...(j['t'] as List).cast<int>()}
    ..vistos = {...(j['v'] as List).cast<int>()}
    ..jugadas = [for (final c in j['c'] as List) c == null ? null : Jugada.deJson(c as List)]
    ..acto = Acto.values[j['a'] as int]
    ..pistas = j['p'] as int
    ..movimientos = j['m'] as int
    ..estrellas = j['e'] as int;

  Map<String, Object> aJson() => {
        'n': sitios, 'x': [...cruces], 't': [...tachadas], 'v': [...vistos], //
        'c': [for (final c in jugadas) c?.aJson()], 'a': acto.index, 'p': pistas, 'm': movimientos, 'e': estrellas,
      };

  final Caso caso;
  late List<List<int?>> sitios;
  late List<Jugada?> jugadas;
  Set<int> cruces = {}, tachadas = {}, vistos = {};
  Acto acto = Acto.dibujo;
  int pistas = 0, movimientos = 0, estrellas = 0;

  static int _i(int p, int h, int s) => p * 100 + h * 10 + s;
  bool cruz(int p, int h, int s) => cruces.contains(_i(p, h, s));
  
  /// Hilos que vienen dibujados: los regalados y, en el modo asesino, el tuyo.
  bool fijo(int p) => p < caso.dados || (caso.esGolpe && p == caso.asesino);

  /// Coloca a alguien. Como nadie repite sala, se borra de esa sala a cualquier otra hora.
  void coloca(int p, int h, int s) {
    if (fijo(p)) return;
    for (var x = 0; x < caso.horas; x++) {
      if (sitios[p][x] == s) sitios[p][x] = null;
    }
    cruces.remove(_i(p, h, s));
    sitios[p][h] = s;
  }

  /// Toque sobre una casilla: vacía → colocado → descartada → vacía.
  void toca(int p, int h, int s) {
    if (fijo(p)) return;
    if (sitios[p][h] == s) {
      sitios[p][h] = null;
      cruces.add(_i(p, h, s));
    } else if (!cruces.remove(_i(p, h, s))) {
      coloca(p, h, s);
    }
  }

  bool completo(int p) => !sitios[p].contains(null);
  bool get todoDibujado => [for (var p = 0; p < caso.gente; p++) p].every(completo);
  Noche get noche => [for (final r in sitios) r.cast<int>()];

  /// Solo se revisa con todos los hilos puestos: así no se puede resolver probando casilla a casilla.
  Revision? revisa() {
    if (!todoDibujado) return null;
    final n = noche, v = caso.victima;
    final e = encuentros(n).where((e) => !caso.esGolpe || e.quienes.contains(v)).toList();
    final d = [for (final p in caso.dichos) p.cumple(n)], pr = [for (final p in caso.pruebas) p.cumple(n)];
    final mienten = [for (var p = 0; p < d.length; p++) if (!d[p]) p];
    final cuadra = mienten.length == 1 && (caso.esGolpe ? e.isEmpty && mienten.single != v : e.length == 1 && e.single.quienes.contains(mienten.single));
    return (dichos: d, pruebas: pr, encuentros: e.length, encaja: !pr.contains(false) && cuadra);
  }

  Desenlace get desenlace => vive(caso.noche, caso.asesino, caso.victima, _plan);
  Golpe get golpe => golpea(caso.noche, caso.asesino, caso.victima, caso.mentiroso, _plan);
  List<Jugada> get _plan => [for (final j in jugadas) ?j];

  /// ¿Bastan las cartas puestas para conseguir el objetivo?
  bool get logrado => caso.logra(_plan);
  bool get rescateLimpio => movimientos <= caso.mano.length + 2;

  void gana() {
    acto = Acto.ganado;
    final e = 1 + (pistas == 0 ? 1 : 0) + (rescateLimpio ? 1 : 0);
    if (e > estrellas) estrellas = e;
  }

  /// Vuelve a empezar conservando las mejores estrellas.
  void reinicia() {
    final n = Partida(caso);
    sitios = n.sitios;
    jugadas = n.jugadas;
    cruces = {};
    tachadas = {};
    vistos = {};
    acto = n.acto;
    pistas = movimientos = 0;
  }

  /// Persona cuyo hilo contradice la verdad, o null.
  int? get errada {
    for (var p = 0; p < caso.gente; p++) {
      for (var h = 0; h < caso.horas; h++) {
        final s = sitios[p][h];
        if ((s != null && s != caso.noche[p][h]) || cruz(p, h, caso.noche[p][h])) return p;
      }
    }
    return null;
  }

  void borra(int p) {
    if (fijo(p)) return;
    sitios[p] = List.filled(caso.horas, null);
    cruces.removeWhere((i) => i ~/ 100 == p);
  }

  bool _sabido(List<int> d) => cruz(d[0], d[1], d[2]) || sitios[d[0]][d[1]] != null || sitios[d[0]].contains(d[2]);

  /// Siguiente razonamiento que al jugador aún le falta.
  int? get siguientePaso {
    for (final (i, p) in caso.pasos.indexed) {
      if (!vistos.contains(i) && (p.descartes.isEmpty || !p.descartes.every(_sabido))) return i;
    }
    return null;
  }

  /// Apunta en el tablero lo que se deduce de un paso (y de los anteriores).
  void apunta(int paso) {
    for (var i = 0; i <= paso; i++) {
      vistos.add(i);
      for (final d in caso.pasos[i].descartes) {
        if (!_sabido(d)) cruces.add(_i(d[0], d[1], d[2]));
      }
    }
    for (var p = 0; p < caso.gente; p++) {
      for (var h = 0; h < caso.horas; h++) {
        final libres = [for (var s = 0; s < caso.nSalas; s++) if (!cruz(p, h, s)) s];
        if (sitios[p][h] == null && libres.length == 1) coloca(p, h, libres.single);
      }
    }
  }
}

/// Memoria del móvil. No hay servidor ni cuentas.
class Memoria {
  Memoria(this._p);
  final SharedPreferences _p;
  final _abiertas = <String, Partida>{};

  Partida partida(String id, Caso caso) => _abiertas[id] ??= _lee(id, caso);

  Partida _lee(String id, Caso caso) {
    final t = _p.getString('v2_$id');
    if (t == null) return Partida(caso);
    try {
      return Partida.deJson(caso, jsonDecode(t) as Map<String, dynamic>);
    } catch (_) {
      return Partida(caso); // dato dañado: se empieza de nuevo
    }
  }

  void guarda(String id) => _p.setString('v2_$id', jsonEncode(_abiertas[id]!.aJson()));

  bool get silencio => _p.getBool('silencio') ?? false;
  set silencio(bool v) => _p.setBool('silencio', v);

  /// Última lista abierta en el inicio: detective o asesino.
  bool get golpe => _p.getBool('golpe') ?? false;
  set golpe(bool v) => _p.setBool('golpe', v);

  /// Días seguidos resolviendo el caso diario.
  int racha(int hoy) => hoy - (_p.getInt('ultimoDia') ?? -9) <= 1 ? _p.getInt('racha') ?? 0 : 0;
  void anotaDia(int hoy) {
    if (_p.getInt('ultimoDia') == hoy) return;
    _p.setInt('racha', racha(hoy) + 1);
    _p.setInt('ultimoDia', hoy);
  }
}

/// Días desde el 1 de enero de 2026: el caso diario es el mismo para todos sin servidor.
int diaDe(DateTime f) => DateTime.utc(f.year, f.month, f.day).difference(DateTime.utc(2026)).inDays;
