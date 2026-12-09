import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    const ProviderScope(
      child: TickbookApp(),
    ),
  );
}

class TickbookApp extends StatelessWidget {
  final bool showSplash;

  const TickbookApp({super.key, this.showSplash = true});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData.light(useMaterial3: true);
    const ink = Color(0xFF0F172A);
    const muted = Color(0xFF64748B);
    const accent = Color(0xFF2563EB);
    const hairline = Color(0xFFECEEF2);

    return MaterialApp(
      title: 'Tickbook',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [appRouteObserver],
      theme: baseTheme.copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          primary: accent,
          surface: Colors.white,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: Colors.white,
        canvasColor: Colors.white,
        cardColor: const Color(0xFFF8FAFC),
        dividerColor: hairline,
        dividerTheme: const DividerThemeData(
          color: hairline,
          thickness: 1,
          space: 1,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleSpacing: 20,
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 64,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: accent.withValues(alpha: 0.1),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: accent, size: 22);
            }
            return const IconThemeData(color: muted, size: 22);
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 11,
                color: accent,
                letterSpacing: 0.1,
              );
            }
            return GoogleFonts.inter(
              fontWeight: FontWeight.w500,
              fontSize: 11,
              color: muted,
              letterSpacing: 0.1,
            );
          }),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: hairline),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: ink,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        textTheme: baseTheme.textTheme.apply(
          fontFamily: GoogleFonts.inter().fontFamily,
          bodyColor: ink,
          displayColor: ink,
        ),
      ),
      home: showSplash ? const SplashScreen() : const HomeScreen(),
    );
  }
}
