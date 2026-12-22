/// Guarda en el móvil el estado de cada caso. No hay servidor ni cuentas.
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum Estado { abierto, ganado, perdido }

/// Marcas del cuaderno: 0 = sin marcar, 1 = descartada, 2 = colocada.
class Partida {
  Partida();
  Partida.deJson(Map<String, dynamic> j)
      : fallos = j['f'] as int,
        pistas = j['p'] as int,
        estado = Estado.values[j['e'] as int],
        estrellas = j['s'] as int,
        plan = j['c'] as String?,
        tachadas = {...(j['t'] as List).cast<int>()},
        marcas = (j['m'] as List).cast<int>();

  static const intentos = 3, maxPistas = 2;

  int fallos = 0, pistas = 0, estrellas = 0;
  Estado estado = Estado.abierto;

  /// Plan ganador del jugador, en JSON, para volver a ver la noche.
  String? plan;
  Set<int> tachadas = {};
  List<int> marcas = List.filled(48, 0);

  static int _i(int p, int h, int s) => p * 12 + h * 4 + s;
  int marca(int p, int h, int s) => marcas[_i(p, h, s)];

  int? colocada(int p, int h) {
    for (var s = 0; s < 4; s++) {
      if (marca(p, h, s) == 2) return s;
    }
    return null;
  }

  void coloca(int p, int h, int s) {
    final quitar = marca(p, h, s) == 2;
    for (var x = 0; x < 4; x++) {
      if (marca(p, h, x) == 2) marcas[_i(p, h, x)] = 0;
    }
    if (!quitar) marcas[_i(p, h, s)] = 2;
  }

  void descarta(int p, int h, int s) => marcas[_i(p, h, s)] = marca(p, h, s) == 1 ? 0 : 1;

  /// Nadie repite sala: avisa si la misma persona está dos veces en ella.
  bool repetida(int p, int h) {
    final s = colocada(p, h);
    return s != null && [0, 1, 2].any((x) => x != h && colocada(p, x) == s);
  }

  int get premio => (intentos - fallos - pistas).clamp(1, 3);

  String aJson() => jsonEncode({
        'f': fallos, 'p': pistas, 'e': estado.index, 's': estrellas, 'c': plan, //
        't': [...tachadas], 'm': marcas,
      });
}

class Progreso {
  Progreso(this._p);
  final SharedPreferences _p;
  final _cache = <int, Partida>{};

  Partida partida(int i) => _cache[i] ??= _lee(i);

  Partida _lee(int i) {
    final t = _p.getString('caso$i');
    if (t == null) return Partida();
    try {
      return Partida.deJson(jsonDecode(t) as Map<String, dynamic>);
    } catch (_) {
      return Partida(); // dato dañado: se empieza el caso de nuevo
    }
  }

  void guarda(int i) => _p.setString('caso$i', partida(i).aJson());

  bool get reglasVistas => _p.getBool('reglas') ?? false;
  set reglasVistas(bool v) => _p.setBool('reglas', v);
}
