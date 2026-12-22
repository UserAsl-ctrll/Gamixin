/// Lógica pura del juego: sin Flutter, para poder probarla sola.
library;

import 'dart:convert';

const personas = ['Ana', 'Bruno', 'Clara', 'Darío'];
const salas = ['Cocina', 'Salón', 'Jardín', 'Biblioteca'];
const enSala = ['en la Cocina', 'en el Salón', 'en el Jardín', 'en la Biblioteca'];
const horas = ['21h', '22h', '23h'];

enum TipoCarta {
  llamada('Llamada', 'A esa hora, la persona va a la Cocina a coger el teléfono. Después sigue con su plan.'),
  cerrojo('Cerrojo', 'La sala se cierra a esa hora. Quien iba a entrar se queda donde estaba.'),
  retraso('Retraso', 'A esa hora, la persona no se mueve. El resto de su plan se retrasa una hora.');

  const TipoCarta(this.titulo, this.ayuda);
  final String titulo, ayuda;

  bool get eligeSala => this == cerrojo;
  List<String> get objetivos => eligeSala ? salas : personas;

  /// Cerrojo y retraso necesitan una hora anterior, así que no valen a las 21h.
  int get primeraHora => this == llamada ? 0 : 1;
}

class Jugada {
  const Jugada(this.tipo, this.objetivo, this.hora);
  factory Jugada.deJson(List<dynamic> j) =>
      Jugada(TipoCarta.values.byName(j[0] as String), j[1] as int, j[2] as int);

  final TipoCarta tipo;
  final int objetivo, hora;

  String get texto => switch (tipo) {
        TipoCarta.llamada => 'Llama a ${personas[objetivo]} a las ${horas[hora]}',
        TipoCarta.cerrojo => 'Cierra ${const ['la Cocina', 'el Salón', 'el Jardín', 'la Biblioteca'][objetivo]} a las ${horas[hora]}',
        TipoCarta.retraso => 'Retrasa a ${personas[objetivo]} a las ${horas[hora]}',
      };

  @override
  bool operator ==(Object other) =>
      other is Jugada && other.tipo == tipo && other.objetivo == objetivo && other.hora == hora;
  @override
  int get hashCode => Object.hash(tipo, objetivo, hora);
}

enum Final { salvada, crimen, sinTestigos }

/// Una noche es noche[persona][hora] = sala.
typedef Noche = List<List<int>>;

class Caso {
  Caso.deJson(Map<String, dynamic> j)
      : ruta = [for (final r in j['ruta'] as List) (r as List).cast<int>()],
        asesino = j['asesino'] as int,
        victima = j['victima'] as int,
        hora = j['hora'] as int,
        sala = j['sala'] as int,
        dichos = (j['dichos'] as List).cast<String>(),
        pruebas = (j['pruebas'] as List).cast<String>(),
        mano = [for (final m in j['mano'] as List) TipoCarta.values.byName(m as String)],
        buenos = [
          for (final p in j['buenos'] as List) [for (final c in p as List) Jugada.deJson(c as List)]
        ];

  final Noche ruta;
  final int asesino, victima, hora, sala;
  final List<String> dichos, pruebas;
  final List<TipoCarta> mano;
  final List<List<Jugada>> buenos;

  static List<Caso> lista(String json) =>
      [for (final c in jsonDecode(json) as List) Caso.deJson(c as Map<String, dynamic>)];

  /// Reproduce la noche con las cartas. A igual hora actúa antes la primera del plan.
  Noche simula(List<Jugada> plan) {
    final n = [for (final r in ruta) [...r]];
    for (var h = 0; h < horas.length; h++) {
      for (final c in plan.where((c) => c.hora == h)) {
        switch (c.tipo) {
          case TipoCarta.llamada:
            n[c.objetivo][h] = 0;
          case TipoCarta.cerrojo:
            for (final r in n) {
              if (r[h] == c.objetivo) r[h] = r[h - 1];
            }
          case TipoCarta.retraso:
            n[c.objetivo]
              ..insert(h, n[c.objetivo][h - 1])
              ..removeLast();
        }
      }
    }
    return n;
  }

  Final resultado(List<Jugada> plan) {
    final n = simula(plan);
    var conTestigos = false;
    for (var h = 0; h < horas.length; h++) {
      if (n[asesino][h] != n[victima][h]) continue;
      if (n.where((r) => r[h] == n[asesino][h]).length == 2) return Final.crimen;
      conTestigos = true;
    }
    return conTestigos ? Final.salvada : Final.sinTestigos;
  }

  String get resumen =>
      '${personas[asesino]} envenenó a ${personas[victima]} ${enSala[sala]} a las ${horas[hora]}.';
}
