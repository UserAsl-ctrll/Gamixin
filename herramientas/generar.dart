/// Crea casos y demuestra que cada uno se resuelve razonando, sin adivinar.
/// Uso: dart run herramientas/generar.dart CAPITULO CUANTOS SEMILLA SALIDA.json
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:antes_de_medianoche/modelo.dart';

typedef Molde = ({int gente, int salas, int horas, int cartas, List<TipoCarta> mazo, int maxPruebas, int maxPlanes});
const _c = TipoCarta.values;
final moldes = <int, Molde>{
  1: (gente: 3, salas: 3, horas: 2, cartas: 1, mazo: [_c[0], _c[2]], maxPruebas: 3, maxPlanes: 3),
  2: (gente: 4, salas: 4, horas: 2, cartas: 2, mazo: [_c[0], _c[2]], maxPruebas: 4, maxPlanes: 4),
  3: (gente: 4, salas: 4, horas: 3, cartas: 2, mazo: [_c[0], _c[1], _c[2]], maxPruebas: 5, maxPlanes: 5),
  4: (gente: 4, salas: 4, horas: 4, cartas: 2, mazo: _c, maxPruebas: 5, maxPlanes: 20),
  5: (gente: 5, salas: 4, horas: 3, cartas: 3, mazo: _c, maxPruebas: 6, maxPlanes: 24),
};

/// Conjunto de estados (noche posible + quién de los dos es el asesino) como bits.
class Bits {
  Bits(int n) : w = Uint32List((n + 31) >> 5);
  Bits.de(Bits o) : w = Uint32List.fromList(o.w);
  final Uint32List w;
  void pon(int i) => w[i >> 5] |= 1 << (i & 31);
  bool tiene(int i) => w[i >> 5] >> (i & 31) & 1 == 1;
  void y(Bits o) {
    for (var i = 0; i < w.length; i++) {
      w[i] &= o.w[i];
    }
  }

  void menos(Bits o) {
    for (var i = 0; i < w.length; i++) {
      w[i] &= ~o.w[i];
    }
  }

  bool toca(Bits o) {
    for (var i = 0; i < w.length; i++) {
      if (w[i] & o.w[i] != 0) return true;
    }
    return false;
  }

  static int _uno(int x) {
    x -= (x >> 1) & 0x55555555;
    x = (x & 0x33333333) + ((x >> 2) & 0x33333333);
    return (((x + (x >> 4)) & 0x0f0f0f0f) * 0x01010101 & 0xffffffff) >> 24;
  }

  int con(Bits o) {
    var t = 0;
    for (var i = 0; i < w.length; i++) {
      final v = w[i] & o.w[i];
      if (v != 0) t += _uno(v);
    }
    return t;
  }

  int get total => con(this);
}

class Mundo {
  Mundo(this.m) {
    List<List<int>> rutas(List<int> r) => r.length == m.horas ? [r] : [for (var s = 0; s < m.salas; s++) if (!r.contains(s)) ...rutas([...r, s])];
    final todas = rutas([]);
    void anade(Noche n) {
      if (n.length < m.gente) {
        for (final r in todas) {
          anade([...n, r]);
        }
        return;
      }
      List<int>? par;
      for (var h = 0; h < m.horas; h++) {
        for (var s = 0; s < m.salas; s++) {
          var c = 0;
          for (var p = 0; p < m.gente; p++) {
            if (n[p][h] == s) c++;
          }
          if (c != 2) continue;
          if (par != null) return;
          par = [for (var p = 0; p < m.gente; p++) if (n[p][h] == s) p];
        }
      }
      if (par == null) return;
      for (final k in par) {
        noches.add(n);
        asesinos.add(k);
      }
    }

    anade([]);
    todo = Bits(noches.length);
    esta = [for (var p = 0; p < m.gente; p++) [for (var h = 0; h < m.horas; h++) [for (var s = 0; s < m.salas; s++) Bits(noches.length)]]];
    mata = [for (var p = 0; p < m.gente; p++) Bits(noches.length)];
    for (var i = 0; i < noches.length; i++) {
      todo.pon(i);
      mata[asesinos[i]].pon(i);
      for (var p = 0; p < m.gente; p++) {
        for (var h = 0; h < m.horas; h++) {
          esta[p][h][noches[i][p][h]].pon(i);
        }
      }
    }
  }

  final Molde m;
  final noches = <Noche>[];
  final asesinos = <int>[];
  late final Bits todo;
  late final List<List<List<Bits>>> esta;
  late final List<Bits> mata;
  final _cache = <String, Bits>{};

  Bits verdad(Pista p) => _cache.putIfAbsent('${p.aJson()}', () {
        final b = Bits(noches.length);
        for (var i = 0; i < noches.length; i++) {
          if (p.cumple(noches[i])) b.pon(i);
        }
        return b;
      });

  /// Lo dicho es cierto salvo que quien habla sea el asesino.
  Bits dicho(int quien, Pista p) => _cache.putIfAbsent('$quien ${p.aJson()}', () {
        final v = verdad(p), b = Bits(noches.length);
        for (var i = 0; i < b.w.length; i++) {
          b.w[i] = v.w[i] ^ mata[quien].w[i];
        }
        return b;
      });

  bool informa(Pista p) {
    final t = verdad(p).total;
    return t > 0 && t < noches.length;
  }

  late final List<List<Pista>> dichos = [
    for (var p = 0; p < m.gente; p++)
      [
        for (var h = 0; h < m.horas; h++) ...[
          Pista(TipoPista.solo, p, h),
          for (var s = 0; s < m.salas; s++) Pista(TipoPista.en, p, h, s),
          for (var q = 0; q < m.gente; q++) if (q != p) ...[Pista(TipoPista.con, p, q, h), Pista(TipoPista.sin, p, q, h)],
        ],
        for (var s = 0; s < m.salas; s++) ...[Pista(TipoPista.pasa, p, s), Pista(TipoPista.nunca, p, s)],
      ].where(informa).toList()
  ];

  late final List<Pista> pruebas = [
    for (var h = 0; h < m.horas; h++)
      for (var s = 0; s < m.salas; s++) for (var k = 0; k <= m.gente; k++) if (k != 2) Pista(TipoPista.cuantos, h, s, k),
    for (var p = 0; p < m.gente; p++) ...[
      for (var h = 0; h < m.horas; h++) ...[
        for (var s = 0; s < m.salas; s++) Pista(TipoPista.noen, p, h, s),
        for (var q = p + 1; q < m.gente; q++) Pista(TipoPista.sin, p, q, h),
      ],
      for (var s = 0; s < m.salas; s++) ...[Pista(TipoPista.pasa, p, s), Pista(TipoPista.nunca, p, s)],
    ],
  ].where(informa).toList();

  /// Razona como una persona: mira 1, 2 o 3 pistas a la vez y apunta lo que descarta.
  /// Devuelve null si en algún momento haría falta probar a ciegas.
  (List<Paso>, int)? razona(List<Bits> pistas, int maxJuntas) {
    final k = Bits.de(todo);
    final pasos = <Paso>[];
    var coste = 0;
    while (k.total > 1) {
      Paso? mejor;
      for (var tam = 1; tam <= maxJuntas && mejor == null; tam++) {
        for (final sub in _grupos(pistas.length, tam)) {
          final a = Bits.de(k);
          for (final i in sub) {
            a.y(pistas[i]);
          }
          final d = [
            for (var p = 0; p < m.gente; p++)
              for (var h = 0; h < m.horas; h++) for (var s = 0; s < m.salas; s++) if (!a.toca(esta[p][h][s]) && k.toca(esta[p][h][s])) [p, h, s]
          ];
          final i = [for (var p = 0; p < m.gente; p++) if (!a.toca(mata[p]) && k.toca(mata[p])) p];
          if (d.length + i.length > (mejor == null ? 0 : mejor.descartes.length + mejor.inocentes.length)) mejor = Paso(sub, d, i);
        }
        if (mejor != null) coste += const [0, 1, 3, 7][tam];
      }
      if (mejor == null) return null;
      for (final d in mejor.descartes) {
        k.menos(esta[d[0]][d[1]][d[2]]);
      }
      for (final p in mejor.inocentes) {
        k.menos(mata[p]);
      }
      pasos.add(mejor);
    }
    return (pasos, coste);
  }

  static List<List<int>> _grupos(int n, int t, [int desde = 0]) => t == 0
      ? [[]]
      : [for (var i = desde; i < n; i++) for (final r in _grupos(n, t - 1, i + 1)) [i, ...r]];
}

bool gana(Noche n, int k, int v, List<Jugada> plan) => vive(n, k, v, plan).crimen == null;

/// Planes ganadores que necesitan todas las cartas, o null si el rescate es demasiado fácil.
List<List<Jugada>>? rescates(Molde m, Noche n, int k, int v, List<TipoCarta> mano) {
  final op = [for (final t in mano) opciones(t, m.gente, m.salas, m.horas)];
  final buenos = <List<Jugada>>[];
  bool prueba(int i, List<Jugada> plan) {
    if (i == op.length) {
      if (plan.isNotEmpty && gana(n, k, v, plan)) {
        if (plan.length < mano.length) return false;
        buenos.add(plan);
        if (buenos.length > m.maxPlanes) return false;
      }
      return true;
    }
    if (!prueba(i + 1, plan)) return false;
    return op[i].every((j) => prueba(i + 1, [...plan, j]));
  }

  return prueba(0, []) && buenos.isNotEmpty ? buenos : null;
}

Caso genera(Mundo w, int capitulo, Random azar) {
  final m = w.m;
  while (true) {
    final i = azar.nextInt(w.noches.length), n = w.noches[i], k = w.asesinos[i];
    final v = encuentros(n).single.quienes.firstWhere((p) => p != k);
    final mano = ([...m.mazo]..shuffle(azar)).take(m.cartas).toList()..sort((a, b) => a.index - b.index);
    final planes = rescates(m, n, k, v, mano);
    if (planes == null) continue;
    for (var intento = 0; intento < 6; intento++) {
      final dichos = [
        for (var p = 0; p < m.gente; p++) () {
          final o = w.dichos[p].where((d) => w.dicho(p, d).tiene(i)).toList();
          return o[azar.nextInt(o.length)];
        }()
      ];
      final a = Bits.de(w.todo);
      for (var p = 0; p < m.gente; p++) {
        a.y(w.dicho(p, dichos[p]));
      }
      var pruebas = <Pista>[];
      while (pruebas.length < m.maxPruebas + 2 && a.total > 1) {
        final o = [for (var x = 0; x < 24; x++) w.pruebas[azar.nextInt(w.pruebas.length)]].where((p) => w.verdad(p).tiene(i)).toList();
        if (o.isEmpty) continue;
        final cuenta = {for (final p in o) p: a.con(w.verdad(p))};
        o.sort((x, y) => cuenta[x]! - cuenta[y]!);
        pruebas.add(o.first);
        a.y(w.verdad(o.first));
      }
      if (a.total != 1) continue;
      List<Bits> todas(List<Pista> e) => [for (var p = 0; p < m.gente; p++) w.dicho(p, dichos[p]), for (final x in e) w.verdad(x)];
      for (final p in [...pruebas]) {
        final sin = pruebas.where((x) => x != p).toList(), b = Bits.de(w.todo);
        for (final x in todas(sin)) {
          b.y(x);
        }
        if (b.total == 1) pruebas = sin;
      }
      if (pruebas.isEmpty || pruebas.length > m.maxPruebas) continue;
      final r = w.razona(todas(pruebas), capitulo <= 2 ? 2 : 3);
      if (r == null) continue;
      return Caso(capitulo: capitulo, noche: n, asesino: k, victima: v, dichos: dichos, pruebas: pruebas, mano: mano, plan: planes[azar.nextInt(planes.length)], pasos: r.$1, dificultad: r.$2, nSalas: m.salas);
    }
  }
}

void main(List<String> a) {
  final cap = int.parse(a[0]), reloj = Stopwatch()..start();
  final w = Mundo(moldes[cap]!), azar = Random(int.parse(a[2]));
  stdout.writeln('cap $cap: ${w.noches.length} estados en ${reloj.elapsedMilliseconds} ms');
  final casos = <String, Caso>{};
  while (casos.length < int.parse(a[1])) {
    final c = genera(w, cap, azar);
    casos['${c.noche}${c.asesino}'] = c;
  }
  final l = casos.values.toList()..sort((x, y) => x.dificultad - y.dificultad);
  File(a[3]).writeAsStringSync(jsonEncode([for (final c in l) c.aJson()]));
  stdout.writeln('cap $cap: ${l.length} casos en ${reloj.elapsed.inSeconds} s, dificultad ${l.first.dificultad}-${l.last.dificultad}');
}
