import 'package:flutter/material.dart';
import 'screens/configuracoes_estetica_screen.dart';
import 'screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DadosEstetica.carregar();
  runApp(const EsteticaApp());
}

class EsteticaApp extends StatelessWidget {
  const EsteticaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const Color pretoFundo = Color(0xFF0E0E10);
    const Color pretoSuperficie = Color(0xFF1A1A1E);
    const Color brancoTexto = Color(0xFFFFFFFF);

    return ValueListenableBuilder<Color>(
      valueListenable: DadosEstetica.corDestaqueNotifier,
      builder: (context, corDestaque, _) {
        final colorScheme = ColorScheme.dark(
          primary: corDestaque,
          onPrimary: pretoFundo,
          secondary: corDestaque,
          onSecondary: pretoFundo,
          surface: pretoSuperficie,
          onSurface: brancoTexto,
          error: const Color(0xFFFF5252),
          onError: brancoTexto,
        );

        return MaterialApp(
          title: 'parqzlab',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: colorScheme,
            scaffoldBackgroundColor: pretoFundo,
            appBarTheme: const AppBarTheme(
              backgroundColor: pretoFundo,
              foregroundColor: brancoTexto,
              elevation: 0,
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: pretoSuperficie,
              labelStyle: const TextStyle(color: Colors.white70),
              prefixIconColor: corDestaque,
              suffixIconColor: Colors.white70,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white24),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white24),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: corDestaque, width: 2),
              ),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: corDestaque,
                foregroundColor: pretoFundo,
                textStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: brancoTexto,
                side: BorderSide(color: corDestaque, width: 1.5),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: corDestaque,
              ),
            ),
          ),
          home: const LoginScreen(),
        );
      },
    );
  }
}