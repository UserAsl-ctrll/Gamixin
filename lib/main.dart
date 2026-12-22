import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'inicio.dart';
import 'modelo.dart';
import 'progreso.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final casos = Caso.lista(await rootBundle.loadString('assets/casos.json'));
  runApp(App(casos, Progreso(await SharedPreferences.getInstance())));
}

class App extends StatelessWidget {
  const App(this.casos, this.progreso, {super.key});
  final List<Caso> casos;
  final Progreso progreso;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Antes de Medianoche',
        debugShowCheckedModeBanner: false,
        theme: tema(),
        home: Inicio(casos, progreso),
      );
}
