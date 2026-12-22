/// Crea casos y demuestra que cada uno se resuelve razonando, sin adivinar.
/// Capítulos 1-5: historia. 11-14: modo asesino.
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
  11: (gente: 3, salas: 3, horas: 3, cartas: 2, mazo: [_c[0], _c[1], _c[2]], maxPruebas: 4, maxPlanes: 4),
  12: (gente: 4, salas: 4, horas: 3, cartas: 2, mazo: [_c[0], _c[1], _c[2]], maxPruebas: 5, maxPlanes: 4),
  13: (gente: 4, salas: 4, horas: 4, cartas: 2, mazo: _c, maxPruebas: 5, maxPlanes: 8),
  14: (gente: 5, salas: 4, horas: 3, cartas: 3, mazo: _c, maxPruebas: 6, maxPlanes: 8),
};

/// Conjunto de estados (noche posible + quién miente) como bits.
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
  /// Historia: las noches con un solo encuentro a solas. Miente uno de los dos.
  Mundo(Molde m)
    : this._(m, List.filled(m.gente, rutas(m)), (n) {
        final e = _encuentroUnico(n, m);
        return e ?? const [];
      });

  /// Modo asesino: conoces tu ruta, la víctima no queda a solas con nadie y miente uno de los demás.
  Mundo.golpe(Molde m, Noche real, int asesino, int victima)
    : this._(
        m,
        [
          for (var p = 0; p < m.gente; p++) p == asesino ? [real[p]] : rutas(m),
        ],
        (n) => protegida(n, victima)
            ? [
                for (var p = 0; p < m.gente; p++)
                  if (p != asesino && p != victima) p,
              ]
            : const [],
      );

  static List<List<int>> rutas(Molde m, [List<int> r = const []]) => r.length == m.horas
      ? [r]
      : [
          for (var s = 0; s < m.salas; s++)
            if (!r.contains(s)) ...rutas(m, [...r, s]),
        ];

  static bool protegida(Noche n, int v) {
    for (var p = 0; p < n.length; p++) {
      if (p != v && aSolas(n, p, v) != null) return false;
    }
    return true;
  }

  static List<int>? _encuentroUnico(Noche n, Molde m) {
    List<int>? par;
    for (var h = 0; h < m.horas; h++) {
      for (var s = 0; s < m.salas; s++) {
        var c = 0;
        for (var p = 0; p < m.gente; p++) {
          if (n[p][h] == s) c++;
        }
        if (c != 2) continue;
        if (par != null) return null;
        par = [
          for (var p = 0; p < m.gente; p++)
            if (n[p][h] == s) p,
        ];
      }
    }
    return par;
  }

  Mundo._(this.m, List<List<List<int>>> porPersona, List<int> Function(Noche) mienten) {
    void anade(Noche n) {
      if (n.length < m.gente) {
        for (final r in porPersona[n.length]) {
          anade([...n, r]);
        }
        return;
      }
      for (final k in mienten(n)) {
        noches.add(n);
        mentirosos.add(k);
      }
    }

    anade([]);
    todo = Bits(noches.length);
    esta = [
      for (var p = 0; p < m.gente; p++)
        [
          for (var h = 0; h < m.horas; h++) [for (var s = 0; s < m.salas; s++) Bits(noches.length)],
        ],
    ];
    miente = [for (var p = 0; p < m.gente; p++) Bits(noches.length)];
    for (var i = 0; i < noches.length; i++) {
      todo.pon(i);
      miente[mentirosos[i]].pon(i);
      for (var p = 0; p < m.gente; p++) {
        for (var h = 0; h < m.horas; h++) {
          esta[p][h][noches[i][p][h]].pon(i);
        }
      }
    }
  }

  final Molde m;
  final noches = <Noche>[];
  final mentirosos = <int>[];
  late final Bits todo;
  late final List<List<List<Bits>>> esta;
  late final List<Bits> miente;
  final _cache = <String, Bits>{};

  Bits verdad(Pista p) => _cache.putIfAbsent('${p.aJson()}', () {
    final b = Bits(noches.length);
    for (var i = 0; i < noches.length; i++) {
      if (p.cumple(noches[i])) b.pon(i);
    }
    return b;
  });

  /// Lo dicho es cierto salvo que quien habla sea quien miente.
  Bits dicho(int quien, Pista p) => _cache.putIfAbsent('$quien ${p.aJson()}', () {
    final v = verdad(p), b = Bits(noches.length);
    for (var i = 0; i < b.w.length; i++) {
      b.w[i] = v.w[i] ^ miente[quien].w[i];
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
          for (var q = 0; q < m.gente; q++)
            if (q != p) ...[Pista(TipoPista.con, p, q, h), Pista(TipoPista.sin, p, q, h)],
        ],
        for (var s = 0; s < m.salas; s++) ...[Pista(TipoPista.pasa, p, s), Pista(TipoPista.nunca, p, s)],
      ].where(informa).toList(),
  ];

  late final List<Pista> pruebas = [
    for (var h = 0; h < m.horas; h++)
      for (var s = 0; s < m.salas; s++)
        for (var k = 0; k <= m.gente; k++)
          if (k != 2) Pista(TipoPista.cuantos, h, s, k),
    for (var p = 0; p < m.gente; p++) ...[
      for (var h = 0; h < m.horas; h++) ...[for (var s = 0; s < m.salas; s++) Pista(TipoPista.noen, p, h, s), for (var q = p + 1; q < m.gente; q++) Pista(TipoPista.sin, p, q, h)],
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
              for (var h = 0; h < m.horas; h++)
                for (var s = 0; s < m.salas; s++)
                  if (!a.toca(esta[p][h][s]) && k.toca(esta[p][h][s])) [p, h, s],
          ];
          final i = [
            for (var p = 0; p < m.gente; p++)
              if (!a.toca(miente[p]) && k.toca(miente[p])) p,
          ];
          if (d.length + i.length > (mejor == null ? 0 : mejor.descartes.length + mejor.inocentes.length)) mejor = Paso(sub, d, i);
        }
        if (mejor != null) coste += const [0, 1, 3, 7][tam];
      }
      if (mejor == null) return null;
      for (final d in mejor.descartes) {
        k.menos(esta[d[0]][d[1]][d[2]]);
      }
      for (final p in mejor.inocentes) {
        k.menos(miente[p]);
      }
      pasos.add(mejor);
    }
    return (pasos, coste);
  }

  static List<List<int>> _grupos(int n, int t, [int desde = 0]) => t == 0
      ? [[]]
      : [
          for (var i = desde; i < n; i++)
            for (final r in _grupos(n, t - 1, i + 1)) [i, ...r],
        ];
}

/// Planes que logran el objetivo y necesitan todas las cartas, o null si el rescate es demasiado fácil.
List<List<Jugada>>? rescates(Molde m, bool Function(List<Jugada>) gana, List<TipoCarta> mano) {
  final op = [for (final t in mano) opciones(t, m.gente, m.salas, m.horas)];
  final buenos = <List<Jugada>>[];
  bool prueba(int i, List<Jugada> plan) {
    if (i == op.length) {
      if (plan.isNotEmpty && gana(plan)) {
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
    final i = azar.nextInt(w.noches.length), n = w.noches[i], k = w.mentirosos[i];
    final v = encuentros(n).single.quienes.firstWhere((p) => p != k);
    final mano = ([...m.mazo]..shuffle(azar)).take(m.cartas).toList()..sort((a, b) => a.index - b.index);
    final planes = rescates(m, (p) => vive(n, k, v, p).crimen == null, mano);
    if (planes == null) continue;
    final c = viste(w, i, capitulo, k, v, mano, planes, azar);
    if (c != null) return c;
  }
}

Caso generaGolpe(Molde m, int capitulo, Random azar) {
  final rutas = Mundo.rutas(m);
  while (true) {
    final n = [for (var p = 0; p < m.gente; p++) rutas[azar.nextInt(rutas.length)]];
    final quienes = [for (var p = 0; p < m.gente; p++) p]..shuffle(azar);
    final [k, v, z, ...] = quienes;
    if (!Mundo.protegida(n, v)) continue;
    final mano = ([...m.mazo]..shuffle(azar)).take(m.cartas).toList()..sort((a, b) => a.index - b.index);
    final planes = rescates(m, (p) {
      final g = golpea(n, k, v, z, p);
      return g.tuya != null && g.suya != null;
    }, mano);
    if (planes == null) continue;
    final w = Mundo.golpe(m, n, k, v);
    final i = [
      for (var x = 0; x < w.noches.length; x++)
        if (w.mentirosos[x] == z && '${w.noches[x]}' == '$n') x,
    ].single;
    final c = viste(w, i, capitulo, k, v, mano, planes, azar);
    if (c != null) return c;
  }
}

/// Elige declaraciones y pruebas para el estado `i`, o null si no sale un caso razonable.
Caso? viste(Mundo w, int i, int capitulo, int k, int v, List<TipoCarta> mano, List<List<Jugada>> planes, Random azar) {
  final m = w.m, n = w.noches[i];
  for (var intento = 0; intento < 6; intento++) {
    final dichos = [
      for (var p = 0; p < m.gente; p++)
        () {
          // En el modo asesino tú no declaras: ya conoces tu ruta.
          if (p == k && w.mentirosos[i] != k) return Pista(TipoPista.en, k, 0, n[k][0]);
          final o = w.dichos[p].where((d) => w.dicho(p, d).tiene(i)).toList();
          return o[azar.nextInt(o.length)];
        }(),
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
    final r = w.razona(todas(pruebas), capitulo % 10 <= 2 ? 2 : 3);
    if (r == null) continue;
    return Caso(
      capitulo: capitulo,
      noche: n,
      asesino: k,
      victima: v,
      dichos: dichos,
      pruebas: pruebas,
      mano: mano,
      plan: planes[azar.nextInt(planes.length)],
      pasos: r.$1,
      dificultad: r.$2,
      nSalas: m.salas,
      mentiroso: w.mentirosos[i],
    );
  }
  return null;
}

void main(List<String> a) {
  final cap = int.parse(a[0]), reloj = Stopwatch()..start();
  final azar = Random(int.parse(a[2])), w = cap > 10 ? null : Mundo(moldes[cap]!);
  final casos = <String, Caso>{};
  while (casos.length < int.parse(a[1])) {
    final c = w == null ? generaGolpe(moldes[cap]!, cap, azar) : genera(w, cap, azar);
    casos['${c.noche}${c.asesino}'] = c;
  }
  final l = casos.values.toList()..sort((x, y) => x.dificultad - y.dificultad);
  File(a[3]).writeAsStringSync(jsonEncode([for (final c in l) c.aJson()]));
  stdout.writeln('cap $cap: ${l.length} casos en ${reloj.elapsed.inSeconds} s, dificultad ${l.first.dificultad}-${l.last.dificultad}');
}
