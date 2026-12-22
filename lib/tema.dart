import 'package:material_ui/material_ui.dart';

const noche = Color(0xFF17142B);
const tinta = Color(0xFF211C3D);
const panel = Color(0xFF2B2550);
const borde = Color(0xFF463D78);
const luna = Color(0xFFFFE9B0);
const claro = Color(0xFFF4F0FF);
const tenue = Color(0xFFB9B0DC);
const veneno = Color(0xFF8BE36B);
const alerta = Color(0xFFFF7A6B);

const colorSala = [Color(0xFFF2B441), Color(0xFFE8709A), Color(0xFF56BD8B), Color(0xFF6FA8EE)];
const iconoSala = [Icons.soup_kitchen, Icons.weekend, Icons.park, Icons.menu_book];

TextStyle titulo(double t, [Color c = luna]) =>
    TextStyle(fontFamily: 'YoungSerif', fontSize: t, color: c, height: 1.15);

ThemeData tema() {
  const esquema = ColorScheme.dark(
    primary: luna, onPrimary: noche, secondary: veneno, onSecondary: noche, //
    surface: noche, onSurface: claro, error: alerta, outline: borde,
  );
  return ThemeData(
    colorScheme: esquema,
    scaffoldBackgroundColor: noche,
    fontFamily: 'Figtree',
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: const TextStyle(fontFamily: 'Figtree', fontSize: 17, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    appBarTheme: const AppBarThemeData(backgroundColor: noche, surfaceTintColor: Colors.transparent, scrolledUnderElevation: 0),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: luna,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(fontFamily: 'Figtree', color: noche, fontSize: 15, fontWeight: FontWeight.w600),
    ),
  );
}
