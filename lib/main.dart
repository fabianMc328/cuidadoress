import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // ¡Añadir esto!
import 'pantallas/pantalla_carga.dart';

void main() {
  // 1. VITAL: Asegura que los servicios nativos (como SQLite)
  // estén listos antes de que Flutter intente dibujar algo.
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const Aplicacion());
}

class Aplicacion extends StatelessWidget {
  const Aplicacion({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Insul App',

      // 2. SOPORTE DE IDIOMA: Para que tus DatePickers salgan en español
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'ES'), // Español
        Locale('en', 'US'), // Inglés (por si acaso)
      ],
      locale: const Locale('es', 'ES'),

      theme: ThemeData(
        // Color principal azul que ya elegiste
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF074E9E)),
        useMaterial3: true,
        // 3. FUENTE GLOBAL: Si tienes fuentes en assets, declárala aquí
        // fontFamily: 'Montserrat',
      ),
      home: const PantallaCarga(),
    );
  }
}