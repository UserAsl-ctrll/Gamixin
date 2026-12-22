/// Reglas del juego, sin Flutter. Las comparten la app y el generador de casos.
library;

import 'dart:convert';

const personas = ['Ana', 'Bruno', 'Clara', 'Darío', 'Elsa'];
const salas = ['Cocina', 'Salón', 'Jardín', 'Biblioteca'];
const _la = ['la Cocina', 'el Salón', 'el Jardín', 'la Biblioteca'];

/// La noche siempre acaba a las 23h: con 4 horas empieza a las 20h.
String textoHora(int h, int total) => '${24 - total + h}h';

/// noche[persona][hora] = sala
typedef Noche = List<List<int>>;

int cuantos(Noche n, int h, int s) => n.where((r) => r[h] == s).length;

/// Un encuentro a solas: exactamente dos personas en una sala.
typedef Encuentro = ({int hora, int sala, List<int> quienes});

List<Encuentro> encuentros(Noche n) => [
      for (var h = 0; h < n.first.length; h++)
        for (var s = 0; s < salas.length; s++)
          if (cuantos(n, h, s) == 2) (hora: h, sala: s, quienes: [for (var p = 0; p < n.length; p++) if (n[p][h] == s) p])
    ];

enum TipoPista { en, noen, solo, con, sin, pasa, nunca, cuantos }

/// Declaración (la dice `a`) o prueba. El significado de a, b y c depende del tipo.
class Pista {
  const Pista(this.tipo, this.a, [this.b = 0, this.c = 0]);
  factory Pista.deJson(List<dynamic> j) => Pista(TipoPista.values.byName(j[0] as String), j[1] as int, j[2] as int, j[3] as int);
  List<Object> aJson() => [tipo.name, a, b, c];

  final TipoPista tipo;
  final int a, b, c;

  bool cumple(Noche n) => switch (tipo) {
        TipoPista.en => n[a][b] == c,
        TipoPista.noen => n[a][b] != c,
        TipoPista.solo => cuantos(n, b, n[a][b]) == 1,
        TipoPista.con => n[a][c] == n[b][c],
        TipoPista.sin => n[a][c] != n[b][c],
        TipoPista.pasa => n[a].contains(b),
        TipoPista.nunca => !n[a].contains(b),
        TipoPista.cuantos => cuantos(n, a, b) == c,
      };

  String dicho(int horas) {
    String h(int x) => 'A las ${textoHora(x, horas)}';
    return switch (tipo) {
      TipoPista.en => '${h(b)} estaba en ${_la[c]}',
      TipoPista.solo => '${h(b)} no había nadie conmigo',
      TipoPista.con => '${h(c)} estaba con ${personas[b]}',
      TipoPista.sin => '${h(c)} no estaba con ${personas[b]}',
      TipoPista.pasa => 'Pasé por ${_la[b]}',
      TipoPista.nunca => 'No pisé ${_la[b]} en toda la noche',
      _ => throw StateError('$tipo no es una declaración'),
    };
  }

  String prueba(int horas) {
    String h(int x) => 'A las ${textoHora(x, horas)}';
    return switch (tipo) {
      TipoPista.en => '${h(b)}, ${personas[a]} estaba en ${_la[c]}',
      TipoPista.noen => '${h(b)}, ${personas[a]} no estaba en ${_la[c]}',
      TipoPista.sin => '${h(c)}, ${personas[a]} y ${personas[b]} no estaban juntos',
      TipoPista.pasa => '${personas[a]} pasó por ${_la[b]}',
      TipoPista.nunca => '${personas[a]} no pisó ${_la[b]}',
      TipoPista.cuantos => '${h(a)} había ${const ['0 personas', '1 persona', '2 personas', '3 personas', '4 personas', '5 personas'][c]} en ${_la[b]}',
      _ => throw StateError('$tipo no es una prueba'),
    };
  }
}

/// El orden importa: si varias actúan a la misma hora, lo que impide moverse va al final.
enum TipoCarta {
  llamada('Llamada', 'Suéltala sobre alguien: a esa hora irá a la Cocina a coger el teléfono.'),
  retraso('Retraso', 'Suéltala sobre alguien: esa hora no se mueve y todo su plan se retrasa.'),
  cerrojo('Cerrojo', 'Suéltalo en una sala: a esa hora no entra nadie más.'),
  apagon('Apagón', 'Suéltalo en una hora: nadie se mueve de donde estaba.');

  const TipoCarta(this.titulo, this.ayuda);
  final String titulo, ayuda;
  int get primeraHora => this == llamada ? 0 : 1;
  bool get sobrePersona => this == llamada || this == retraso;
}

class Jugada {
  const Jugada(this.tipo, this.objetivo, this.hora);
  factory Jugada.deJson(List<dynamic> j) => Jugada(TipoCarta.values.byName(j[0] as String), j[1] as int, j[2] as int);
  List<Object> aJson() => [tipo.name, objetivo, hora];

  final TipoCarta tipo;

  /// Persona (llamada, retraso), sala (cerrojo) o 0 (apagón).
  final int objetivo;
  final int hora;

  String texto(int horas) {
    final h = 'a las ${textoHora(hora, horas)}';
    return switch (tipo) {
      TipoCarta.llamada => 'Llama a ${personas[objetivo]} $h',
      TipoCarta.retraso => 'Retrasa a ${personas[objetivo]} $h',
      TipoCarta.cerrojo => 'Cierra ${_la[objetivo]} $h',
      TipoCarta.apagon => 'Corta la luz $h',
    };
  }
}

/// Todas las formas de jugar una carta.
List<Jugada> opciones(TipoCarta t, int gente, int nSalas, int horas) => [
      for (var h = t.primeraHora; h < horas; h++)
        for (var o = 0; o < (t == TipoCarta.apagon ? 1 : t.sobrePersona ? gente : nSalas); o++) Jugada(t, o, h)
    ];

/// La noche después de jugar las cartas.
Noche aplica(Noche original, List<Jugada> plan) {
  final n = [for (final r in original) [...r]];
  final orden = [...plan]..sort((x, y) => x.tipo.index - y.tipo.index);
  for (var h = 0; h < n.first.length; h++) {
    for (final c in orden) {
      if (c.hora != h) continue;
      switch (c.tipo) {
        case TipoCarta.llamada:
          n[c.objetivo][h] = 0;
        case TipoCarta.retraso:
          n[c.objetivo]
            ..insert(h, n[c.objetivo][h - 1])
            ..removeLast();
        case TipoCarta.cerrojo:
          for (final r in n) {
            if (r[h] == c.objetivo) r[h] = r[h - 1];
          }
        case TipoCarta.apagon:
          for (final r in n) {
            r[h] = r[h - 1];
          }
      }
    }
  }
  return n;
}

/// Primera hora en la que dos personas están a solas, o null.
int? aSolas(Noche n, int a, int b) {
  for (var h = 0; h < n.first.length; h++) {
    if (n[a][h] == n[b][h] && cuantos(n, h, n[a][h]) == 2) return h;
  }
  return null;
}

/// Cómo acaba la noche. `crimen` es la hora del asesinato, o null si se evita.
typedef Desenlace = ({Noche noche, int? crimen, bool acecho});

/// Si a la última hora aún no ha habido crimen, el asesino va a por su víctima.
Desenlace vive(Noche original, int asesino, int victima, List<Jugada> plan) {
  final n = aplica(original, plan), fin = n.first.length - 1;
  final antes = aSolas(n, asesino, victima);
  if (antes != null && antes < fin) return (noche: n, crimen: antes, acecho: false);
  final acecho = n[asesino][fin] != n[victima][fin];
  n[asesino][fin] = n[victima][fin];
  return (noche: n, crimen: aSolas(n, asesino, victima), acecho: acecho);
}

/// Modo asesino: hora en la que tú quedas a solas con la víctima y hora en la que queda quien cargará con la culpa.
typedef Golpe = ({Noche noche, int? tuya, int? suya});

Golpe golpea(Noche original, int asesino, int victima, int cabeza, List<Jugada> plan) {
  final n = aplica(original, plan);
  return (noche: n, tuya: aSolas(n, asesino, victima), suya: aSolas(n, cabeza, victima));
}

/// Un paso de razonamiento: mirando `pistas` se descartan `descartes` ([persona, hora, sala]) e `inocentes`.
class Paso {
  Paso(this.pistas, this.descartes, this.inocentes);
  Paso.deJson(List<dynamic> j)
      : pistas = (j[0] as List).cast<int>(),
        descartes = [for (final d in j[1] as List) (d as List).cast<int>()],
        inocentes = (j[2] as List).cast<int>();
  List<Object> aJson() => [pistas, descartes, inocentes];

  /// Índices: primero las declaraciones, después las pruebas.
  final List<int> pistas;
  final List<List<int>> descartes;
  final List<int> inocentes;
}

class Caso {
  Caso({required this.capitulo, required this.noche, required this.asesino, required this.victima, required this.dichos, required this.pruebas, required this.mano, required this.plan, required this.pasos, required this.dificultad, required this.nSalas, this.dados = 0, int? mentiroso}) : mentiroso = mentiroso ?? asesino;

  Caso.deJson(Map<String, dynamic> j)
      : capitulo = j['c'] as int,
        nSalas = j['s'] as int,
        noche = [for (final r in j['n'] as List) (r as List).cast<int>()],
        asesino = j['k'] as int,
        victima = j['v'] as int,
        dichos = [for (final p in j['d'] as List) Pista.deJson(p as List)],
        pruebas = [for (final p in j['e'] as List) Pista.deJson(p as List)],
        mano = [for (final m in j['m'] as List) TipoCarta.values.byName(m as String)],
        plan = [for (final p in j['g'] as List) Jugada.deJson(p as List)],
        pasos = [for (final p in j['r'] as List) Paso.deJson(p as List)],
        dificultad = j['x'] as int,
        dados = j['dado'] as int,
        mentiroso = (j['z'] ?? j['k']) as int;

  Map<String, Object> aJson() => {
        'c': capitulo, 's': nSalas, 'n': noche, 'k': asesino, 'v': victima, //
        'd': [for (final p in dichos) p.aJson()], 'e': [for (final p in pruebas) p.aJson()],
        'm': [for (final m in mano) m.name], 'g': [for (final p in plan) p.aJson()],
        'r': [for (final p in pasos) p.aJson()], 'x': dificultad, 'dado': dados,
        if (esGolpe) 'z': mentiroso,
      };

  final int capitulo, nSalas, asesino, victima, dificultad;
  final Noche noche;
  final List<Pista> dichos, pruebas;
  final List<TipoCarta> mano;

  /// Un plan que gana, para las ayudas.
  final List<Jugada> plan;
  final List<Paso> pasos;

  /// Cuántos hilos vienen ya dibujados (solo en los primeros casos).
  final int dados;

  /// Quién miente. En la historia es el asesino; en el modo asesino, quien sospecha de ti.
  final int mentiroso;
  bool get esGolpe => mentiroso != asesino;

  /// ¿Se consigue el objetivo con estas cartas?
  bool logra(List<Jugada> plan) {
    if (!esGolpe) return vive(noche, asesino, victima, plan).crimen == null;
    final g = golpea(noche, asesino, victima, mentiroso, plan);
    return g.tuya != null && g.suya != null;
  }

  int get gente => noche.length;
  int get horas => noche.first.length;
  Encuentro get crimen => encuentros(noche).single;

  static List<Caso> lista(Object json) => [for (final c in json as List) Caso.deJson(c as Map<String, dynamic>)];
}

/// Los bloques de casos del archivo de datos.
typedef Casos = ({List<Caso> historia, List<Caso> diarios, List<Caso> golpes});

Casos leeCasos(String texto) {
  final j = jsonDecode(texto) as Map<String, dynamic>;
  return (historia: Caso.lista(j['historia'] as Object), diarios: Caso.lista(j['diarios'] as Object), golpes: Caso.lista(j['golpes'] as Object));
}
