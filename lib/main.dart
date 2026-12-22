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
  runApp(App(casos.historia, casos.diarios, memoria));
}

class App extends StatelessWidget {
  const App(this.historia, this.diarios, this.memoria, {super.key});
  final List<Caso> historia, diarios;
  final Memoria memoria;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Antes de Medianoche',
        debugShowCheckedModeBanner: false,
        theme: tema(),
        home: Inicio(historia, diarios, memoria),
      );
}
