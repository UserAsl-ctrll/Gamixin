# Antes de Medianoche

Juego de deducción para Android e iOS (Flutter). Sin servidor, sin cuentas y sin conexión.

## Dónde está cada cosa
| Archivo | Qué hace |
|---|---|
| `lib/modelo.dart` | Reglas y simulación de la noche. Sin interfaz |
| `lib/progreso.dart` | Guardado en el móvil |
| `lib/inicio.dart`, `juego.dart`, `final_noche.dart` | Las tres pantallas |
| `lib/dibujos.dart`, `tema.dart` | Personajes, casa y colores |
| `assets/casos.json` | Los 100 casos |
| `herramientas/generador.py` | Crea casos (necesita numpy): `python3 generador.py 25 7` |
| `herramientas/verifica.py` | Comprueba que cada caso de `casos.json` tenga una sola solución |

## Comandos
```
flutter test
flutter build apk --release --target-platform android-arm64
flutter build ipa            # solo en un Mac con Xcode y cuenta de Apple
```

## Añadir casos
Añade los nuevos **al final** de `assets/casos.json`: el progreso se guarda por posición.

## Antes de publicar
- Firma: ahora el APK usa la clave de pruebas. Google Play exige una clave propia, y cambiarla obliga a reinstalar.
- Identificador: `app.medianoche.antes_de_medianoche`. No se puede cambiar una vez publicado.
- Letras: Young Serif y Figtree, licencia OFL (incluida en `assets/fuentes`).
