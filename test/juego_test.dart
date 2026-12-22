import 'dart:io';

import 'package:antes_de_medianoche/main.dart';
import 'package:antes_de_medianoche/modelo.dart';
import 'package:antes_de_medianoche/narrativa.dart';
import 'package:antes_de_medianoche/partida.dart';
import 'package:antes_de_medianoche/sonido.dart';
import 'package:antes_de_medianoche/tablero.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final casos = leeCasos(File('assets/casos.json').readAsStringSync());
final todos = [...casos.historia, ...casos.diarios, ...casos.golpes];

Future<Memoria> _arranca(WidgetTester t, {Size tam = const Size(390, 844), double letra = 1, int resueltos = 0}) async {
  t.view.physicalSize = tam;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  final m = Memoria(await SharedPreferences.getInstance());
  for (var i = 0; i < resueltos; i++) {
    m.partida('$i', casos.historia[i]).estrellas = 1;
  }
  await t.pumpWidget(App(casos, m));
  return m;
}

Future<void> _abre(WidgetTester t, int i) async {
  final b = find.byKey(ValueKey('caso$i'));
  await t.scrollUntilVisible(b, 120, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
  await t.tap(b);
  await t.pumpAndSettle();
}

Offset _en(WidgetTester t, Caso c, int h, int s) {
  final r = t.getRect(find.byType(Tablero)), an = (r.width - 66 - 16) / c.horas, al = (r.height - 28) / c.nSalas;
  return r.topLeft + Offset(66 + (h + .5) * an, 28 + (s + .5) * al);
}

Future<void> _dibuja(WidgetTester t, Caso c, int p, List<int> ruta) async {
  await t.tap(find.byKey(ValueKey('ficha$p')));
  await t.pumpAndSettle();
  // Se empieza en la esquina de la casilla para no coger el hilo de otra persona.
  final g = await t.startGesture(_en(t, c, 0, ruta[0]) + const Offset(0, -31));
  for (var h = 0; h < c.horas; h++) {
    await g.moveTo(_en(t, c, h, ruta[h]) + const Offset(0, -31));
    await t.pump();
  }
  await g.up();
  await t.pumpAndSettle();
}

/// Suelta las cartas del plan con el dedo, buscando a cada persona donde esté en ese momento.
Future<void> _rescata(WidgetTester t, Caso c, Partida p) async {
  for (final (i, j) in c.plan.indexed) {
    final n = c.esGolpe ? p.golpe.noche : p.desenlace.noche, s = j.tipo.sobrePersona ? n[j.objetivo][j.hora] : (j.tipo == TipoCarta.apagon ? 0 : j.objetivo);
    var destino = _en(t, c, j.hora, s);
    if (j.tipo.sobrePersona) {
      final estado = t.state(find.byType(Tablero)) as dynamic;
      // ignore: avoid_dynamic_calls
      destino = t.getTopLeft(find.byType(Tablero)) + (estado.centro(j.objetivo, j.hora) as Offset);
    }
    await t.ensureVisible(find.byKey(ValueKey('carta$i')));
    await t.pumpAndSettle();
    final g = await t.startGesture(t.getCenter(find.byKey(ValueKey('carta$i'))));
    await g.moveBy(const Offset(0, -30));
    await t.pump();
    await g.moveTo(destino);
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
  }
  await t.ensureVisible(find.byKey(const ValueKey('doce')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('doce')));
  await t.pumpAndSettle();
}

void main() {
  Sonido.activo = false;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Las pistas del juego llevan a la solución en todos los casos', () {
    for (final c in todos) {
      final p = Partida(c);
      while (p.acto == Acto.dibujo) {
        final paso = p.siguientePaso;
        if (paso == null) break;
        p.apunta(paso);
      }
      expect(p.noche, c.noche);
      expect(c.dados == c.gente || p.revisa()!.encaja, isTrue);
    }
  });

  test('El plan consigue el objetivo; sin cartas o quitando una, no', () {
    for (final c in todos) {
      expect(c.logra([]), isFalse);
      expect(c.logra(c.plan), isTrue);
      for (final j in c.plan) {
        expect(c.logra([for (final x in c.plan) if (x != j) x]), isFalse);
      }
    }
  });

  test('Hay móvil para cada pareja y todas las frases se pueden leer', () {
    for (final c in todos) {
      expect((c.esGolpe ? agravios : moviles)[c.asesino][c.victima], isNotEmpty);
      if (!c.esGolpe) expect(c.crimen.quienes, containsAll([c.asesino, c.victima]));
      for (final d in c.dichos) {
        expect(d.dicho(c.horas), isNotEmpty);
      }
      for (final e in c.pruebas) {
        expect(e.prueba(c.horas), isNotEmpty);
      }
    }
  });

  test('La partida se guarda y se recupera igual', () {
    final c = casos.historia[25], p = Partida(c)
      ..coloca(0, 1, 2)
      ..toca(1, 0, 1)
      ..toca(1, 0, 1)
      ..pistas = 1;
    p.jugadas[0] = c.plan[0];
    final q = Partida.deJson(c, p.aJson().map((k, v) => MapEntry(k, v)));
    expect('${q.aJson()}', '${p.aJson()}');
    expect(q.cruz(1, 0, 1), isTrue);
  });

  test('Nadie puede quedar dos veces en la misma sala', () {
    final p = Partida(casos.historia[25])
      ..coloca(0, 0, 2)
      ..coloca(0, 1, 2);
    expect(p.sitios[0], [null, 2, null]);
  });

  test('La racha crece un día cada vez y se rompe al faltar', () async {
    final m = Memoria(await SharedPreferences.getInstance());
    m.anotaDia(10);
    m.anotaDia(10);
    m.anotaDia(11);
    expect((m.racha(11), m.racha(12), m.racha(13)), (2, 2, 0));
  });

  testWidgets('Primeros tres casos seguidos, con gestos', (t) async {
    final m = await _arranca(t);
    await t.tap(find.text('Jugar'));
    await t.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      final c = casos.historia[i], p = m.partida('$i', c);
      for (var x = c.dados; x < c.gente; x++) {
        await _dibuja(t, c, x, c.noche[x]);
      }
      if (c.dados < c.gente) {
        expect(find.text('La noche encaja'), findsOneWidget);
        await t.ensureVisible(find.text('Cambiar la noche'));
        await t.tap(find.text('Cambiar la noche'));
        await t.pumpAndSettle();
      }
      await _rescata(t, c, p);
      expect(find.text('${personas[c.victima]} vive'), findsOneWidget);
      expect(p.estrellas, 3);
      await t.ensureVisible(find.text('Siguiente caso'));
      await t.pumpAndSettle();
      await t.tap(find.text('Siguiente caso'));
      await t.pumpAndSettle();
    }
    expect(find.text('Caso 4'), findsOneWidget);
  });

  test('En el modo asesino tu hilo no se toca y nadie cuadra si la víctima queda a solas', () {
    for (final c in casos.golpes) {
      final p = Partida(c);
      expect(p.sitios[c.asesino], c.noche[c.asesino]);
      p
        ..borra(c.asesino)
        ..toca(c.asesino, 0, 0);
      expect(p.sitios[c.asesino], c.noche[c.asesino]);
      expect({c.asesino, c.victima, c.mentiroso}.length, 3);
      expect(encuentros(c.noche).where((e) => e.quienes.contains(c.victima)), isEmpty);
    }
  });

  testWidgets('El modo asesino se abre tras cuatro casos', (t) async {
    await _arranca(t, resueltos: 3);
    await t.tap(find.text('Asesino'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('caso0')), findsNothing);
  });

  testWidgets('Primeros tres golpes seguidos, con gestos', (t) async {
    final m = await _arranca(t, resueltos: 4);
    await t.tap(find.text('Asesino'));
    await t.pumpAndSettle();
    await t.tap(find.text('Dar el primer golpe'));
    await t.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      final c = casos.golpes[i], p = m.partida('g$i', c);
      if (c.dados < c.gente) {
        for (var x = 0; x < c.gente; x++) {
          if (!p.fijo(x)) await _dibuja(t, c, x, c.noche[x]);
        }
        expect(find.text('${personas[c.mentiroso]} sospecha de ti'), findsOneWidget);
        await t.ensureVisible(find.text('Dar el golpe'));
        await t.tap(find.text('Dar el golpe'));
        await t.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('doce')), findsNothing);
      await _rescata(t, c, p);
      expect(find.text('El golpe perfecto'), findsOneWidget);
      expect(p.estrellas, 3);
      await t.ensureVisible(find.text('Siguiente golpe'));
      await t.pumpAndSettle();
      await t.tap(find.text('Siguiente golpe'));
      await t.pumpAndSettle();
    }
    expect(find.text('Golpe 4'), findsOneWidget);
    expect(m.partida('1', casos.historia[1]).pistas, 0);
  });

  testWidgets('Pedir pista marca el tablero y cuesta una estrella', (t) async {
    final m = await _arranca(t, resueltos: 60);
    await _abre(t, 20);
    final p = m.partida('20', casos.historia[20]);
    await t.tap(find.byTooltip('Pista'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('siPista')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('deduce')));
    await t.pumpAndSettle();
    expect(p.pistas, 1);
    expect(p.vistos, isNotEmpty);
  });

  for (final (tam, letra) in [(const Size(320, 568), 1.0), (const Size(360, 740), 1.5), (const Size(820, 1180), 1.0)]) {
    for (final (i, golpe) in [(8, false), (34, false), (46, false), (18, true), (33, true)]) {
      testWidgets('${golpe ? 'Golpe' : 'Caso'} ${i + 1} completo a $tam, letra x$letra', (t) async {
        final m = await _arranca(t, tam: tam, letra: letra, resueltos: 60);
        final c = (golpe ? casos.golpes : casos.historia)[i], p = m.partida('${golpe ? 'g' : ''}$i', c);
        if (golpe) {
          for (var x = 0; x < i; x++) {
            m.partida('g$x', casos.golpes[x]).estrellas = 1;
          }
          await t.ensureVisible(find.text('Asesino'));
          await t.tap(find.text('Asesino'));
          await t.pumpAndSettle();
        }
        for (var x = 0; x < c.gente; x++) {
          for (var h = 0; h < c.horas; h++) {
            p.coloca(x, h, c.noche[x][h]);
          }
        }
        p.acto = Acto.rescate;
        await _abre(t, i);
        await t.tap(find.byTooltip('Cómo se juega'));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('Entendido'));
        await t.pumpAndSettle();
        await t.tap(find.text('Entendido'));
        await t.pumpAndSettle();
        await _rescata(t, c, p);
        expect(p.acto, Acto.ganado);
      });
    }
  }
}
