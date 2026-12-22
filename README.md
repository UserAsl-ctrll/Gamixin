# Antes de Medianoche

Juego de deducción para Android e iOS (Flutter). Dibujas la noche con hilos, descubres el crimen y lo cambias.
Sin servidor, sin cuentas y sin conexión. 60 casos en 5 capítulos y 75 casos diarios.

## Dónde está cada cosa
| Archivo | Qué hace |
|---|---|
| `lib/modelo.dart` | Reglas, pistas y cartas. Las usan el juego y el generador |
| `lib/partida.dart` | Estado de la partida, ayudas y guardado |
| `lib/tablero.dart` | El tablero de hilos y sus gestos |
| `lib/juego.dart`, `lib/inicio.dart` | Las dos pantallas |
| `lib/narrativa.dart` | Todos los textos de historia, móviles y capítulos |
| `lib/dibujos.dart`, `tema.dart`, `sonido.dart` | Personajes, colores y sonido |
| `assets/casos.json` | Los casos |
| `herramientas/generar.dart` | Crea casos que se resuelven razonando |
| `herramientas/verifica.py` | Comprobación independiente: solución única y rescate justo |
| `herramientas/sonidos.py` | Crea los efectos de sonido |

## Comandos
```
flutter test
python3 herramientas/verifica.py
dart run herramientas/generar.dart 3 20 7 nuevos.json   # capítulo, cuántos, semilla, salida
flutter build apk --release --target-platform android-arm64
flutter build ipa            # solo en un Mac con Xcode y cuenta de Apple
```

## Añadir casos
Añade los nuevos al final de `diarios` en `assets/casos.json`. No reordenes `historia`: el progreso se guarda por posición.

## Antes de publicar
- Firma: ahora el APK usa la clave de pruebas. Google Play exige una clave propia, y cambiarla obliga a reinstalar.
- Identificador: `app.medianoche.antes_de_medianoche`. No se puede cambiar una vez publicado.
- Letras: Young Serif y Figtree, licencia OFL (incluida en `assets/fuentes`).
