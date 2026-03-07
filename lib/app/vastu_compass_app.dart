import 'package:flutter/material.dart';
import 'package:vastucompass/pages/splash_screen.dart';

class VastuCompassApp extends StatelessWidget {
  const VastuCompassApp({super.key});

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFF0D1B2A);
    const cardColor = Color(0xFF1B263B);
    const accentColor = Color(0xFF00B4D8);
    const warmColor = Color(0xFFFFB703);

    final base = ThemeData.dark(useMaterial3: true);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Vastu Compass',
      theme: base.copyWith(
        scaffoldBackgroundColor: bgColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accentColor,
          brightness: Brightness.dark,
          primary: accentColor,
          secondary: warmColor,
          surface: cardColor,
        ),
        textTheme: base.textTheme.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
        cardTheme: const CardThemeData(
          color: cardColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
