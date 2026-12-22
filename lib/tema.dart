import 'package:material_ui/material_ui.dart';

import 'modelo.dart';

const noche = Color(0xFF14122A);
const tinta = Color(0xFF1F1B3C);
const panel = Color(0xFF2B2552);
const borde = Color(0xFF4A4180);
const luna = Color(0xFFFFE3A0);
const claro = Color(0xFFF4F0FF);
const tenue = Color(0xFFB9B0DC);
const veneno = Color(0xFF8BE36B);
const alerta = Color(0xFFFF4B4B);

const colorSala = [Color(0xFFF2B441), Color(0xFFE8709A), Color(0xFF56BD8B), Color(0xFF6FA8EE)];
const iconoSala = [Icons.soup_kitchen, Icons.weekend, Icons.park, Icons.menu_book];
const colorHilo = [Color(0xFFFF8A66), Color(0xFF58CBFF), Color(0xFFC99BFF), Color(0xFFB9E85C), Color(0xFFFFD04F)];
const iconoCarta = {TipoCarta.llamada: Icons.call, TipoCarta.cerrojo: Icons.lock, TipoCarta.retraso: Icons.hourglass_bottom, TipoCarta.apagon: Icons.flash_off};

TextStyle titulo(double t, [Color c = luna]) => TextStyle(fontFamily: 'YoungSerif', fontSize: t, color: c, height: 1.15);

ThemeData tema() => ThemeData(
      colorScheme: const ColorScheme.dark(primary: luna, onPrimary: noche, secondary: veneno, onSecondary: noche, surface: noche, onSurface: claro, error: alerta, outline: borde),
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
