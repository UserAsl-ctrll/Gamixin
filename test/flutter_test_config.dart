import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usa las letras reales de la app para que los desbordes sean los de verdad.
Future<void> testExecutable(FutureOr<void> Function() main) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final f in ['YoungSerif', 'Figtree']) {
    final bytes = File('assets/fuentes/$f.ttf').readAsBytesSync();
    await (FontLoader(f)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
  await main();
}
