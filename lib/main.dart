import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'ui/screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    const ProviderScope(
      child: TickbookApp(),
    ),
  );
}

class TickbookApp extends StatelessWidget {
  const TickbookApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData.dark(useMaterial3: true);
    return MaterialApp(
      title: '021 Trading',
      debugShowCheckedModeBanner: false,
      theme: baseTheme.copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2962FF), // Electric Blue accent
          primary: const Color(0xFF2962FF),
          surface: const Color(0xFF1E222D), // Lighter dark cards
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF121826), // Deep navy / charcoal background
        canvasColor: const Color(0xFF121826),
        cardColor: const Color(0xFF1E222D),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF121826),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF1E222D),
          indicatorColor: const Color(0xFF2962FF).withValues(alpha: 0.2),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.white70),
          ),
        ),
        textTheme: baseTheme.textTheme.apply(
          fontFamily: GoogleFonts.inter().fontFamily,
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
