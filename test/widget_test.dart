import 'dart:io';

import 'package:antes_de_medianoche/inicio.dart';
import 'package:antes_de_medianoche/main.dart';
import 'package:antes_de_medianoche/modelo.dart';
import 'package:antes_de_medianoche/progreso.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final casos = Caso.lista(File('assets/casos.json').readAsStringSync());

Future<Progreso> _arranca(WidgetTester t, {Size tam = const Size(390, 844), double letra = 1}) async {
  t.view.physicalSize = tam;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  final pr = Progreso(await SharedPreferences.getInstance());
  await t.pumpWidget(App(casos, pr));
  return pr;
}

Future<void> _entra(WidgetTester t) async {
  await t.ensureVisible(find.text('Jugar el primer caso'));
  await t.pumpAndSettle();
  await t.tap(find.text('Jugar el primer caso'));
  await t.pumpAndSettle();
  await t.ensureVisible(find.text('Entendido'));
  await t.pumpAndSettle();
  await t.tap(find.text('Entendido'));
  await t.pumpAndSettle();
}

Future<void> _plan(WidgetTester t, List<Jugada> plan) async {
  await t.tap(find.text('Cartas'));
  await t.pumpAndSettle();
  for (final (i, c) in plan.indexed) {
    for (final k in ['c${i}o${c.objetivo}', 'c${i}h${c.hora - c.tipo.primeraHora}']) {
      await t.scrollUntilVisible(find.byKey(ValueKey(k)), 60, scrollable: find.byType(Scrollable).last);
      await t.pumpAndSettle();
      await t.tap(find.byKey(ValueKey(k)));
      await t.pumpAndSettle();
    }
  }
}

Future<void> _vive(WidgetTester t) async {
  await t.scrollUntilVisible(find.byKey(const ValueKey('vivir')), 60, scrollable: find.byType(Scrollable).last);
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('vivir')));
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Los planes ganadores en Dart son exactamente los del generador, en los 100 casos', () {
    expect(casos.length, 100);
    for (final c in casos) {
      List<Jugada> todas(TipoCarta t) => [
            for (var o = 0; o < 4; o++)
              for (var h = t.primeraHora; h < 3; h++) Jugada(t, o, h)
          ];
      final ganan = [
        for (final a in todas(c.mano[0]))
          for (final b in todas(c.mano[1]))
            if (c.resultado([a, b]) == Final.salvada) [a, b]
      ];
      expect(ganan, c.buenos);
      expect(c.resultado([]), Final.crimen);
    }
  });

  test('El caso del día avanza de uno en uno y da la vuelta', () {
    expect(casoDelDia(DateTime(2026, 1, 1, 23), 100), 0);
    expect(casoDelDia(DateTime(2026, 1, 2, 1), 100), 1);
    expect(casoDelDia(DateTime(2026, 4, 11), 100), 0);
  });

  testWidgets('Se gana el primer caso y queda guardado', (t) async {
    final pr = await _arranca(t);
    await _entra(t);
    await _plan(t, casos[0].buenos.first);
    await _vive(t);
    expect(find.text('Noche salvada'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 2));
    final otra = Progreso(await SharedPreferences.getInstance()).partida(0);
    expect((otra.estado, otra.estrellas), (Estado.ganado, 3));
    expect(pr.partida(1).estado, Estado.abierto);
  });

  testWidgets('Tres fallos pierden el caso y muestran la solución', (t) async {
    await _arranca(t);
    await _entra(t);
    await _plan(t, [Jugada(casos[0].mano[0], 3, 2), Jugada(casos[0].mano[1], 0, 1)]);
    for (var i = 0; i < 3; i++) {
      await _vive(t);
      if (i < 2) {
        await t.tap(find.text('Volver a pensar'));
        await t.pumpAndSettle();
      }
    }
    expect(find.text('Han dado las doce'), findsOneWidget);
    expect(find.text('Cómo salvarla'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Colocar, descartar, arrastrar y pedir pista', (t) async {
    final pr = await _arranca(t);
    await _entra(t);
    final p = pr.partida(0);
    await t.tap(find.byKey(const ValueKey('x1')));
    await t.pumpAndSettle();
    expect(p.marca(0, 0, 1), 1);
    await t.tap(find.text('Jardín'));
    await t.pumpAndSettle();
    expect(p.colocada(0, 0), 2);
    await t.drag(find.byKey(const ValueKey('ficha3')), t.getCenter(find.text('Salón')) - t.getCenter(find.byKey(const ValueKey('ficha3'))));
    await t.pumpAndSettle();
    expect(p.colocada(3, 0), 1);
    await t.tap(find.byTooltip('Pista'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('siPista')));
    await t.pumpAndSettle();
    expect((p.pistas, p.colocada(3, 0)), (1, casos[0].ruta[3][0]));
  });

  for (final (tam, letra) in [(const Size(320, 568), 1.0), (const Size(360, 740), 1.5), (const Size(820, 1180), 1.0)]) {
    testWidgets('Sin desbordes a $tam con letra x$letra', (t) async {
      await _arranca(t, tam: tam, letra: letra);
      await _entra(t);
      for (final x in ['Cuaderno', 'Cartas', 'Pistas']) {
        await t.tap(find.text(x));
        await t.pumpAndSettle();
      }
      await _plan(t, casos[0].buenos.first);
      await _vive(t);
      expect(find.text('Noche salvada'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  }
}
