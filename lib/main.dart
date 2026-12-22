import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'inicio.dart';
import 'modelo.dart';
import 'partida.dart';
import 'sonido.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final casos = leeCasos(await rootBundle.loadString('assets/casos.json'));
  final memoria = Memoria(await SharedPreferences.getInstance());
  Sonido.activo = !memoria.silencio;
  runApp(App(casos, memoria));
}

class App extends StatelessWidget {
  const App(this.casos, this.memoria, {super.key});
  final Casos casos;
  final Memoria memoria;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Antes de Medianoche',
        debugShowCheckedModeBanner: false,
        theme: tema(),
        home: Inicio(casos, memoria),
      );
}
