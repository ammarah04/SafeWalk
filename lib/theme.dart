import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Colours that stay the same in light and dark mode
class AppColors {
  static const primary = Color(0xFF2FA597); // main teal
  static const yellow = Color(0xFFFFE94A); // highlighter yellow
  static const coral = Color(0xFFF58A8A); // pink tags
  static const safe = Color(0xFF22A06B); // green "ok" colour
  static const sos = Color(0xFFEE4B5E); // only for SOS and danger

  // Old names, so the screens that are not restyled yet still work
  static const violet = primary;
  static const teal = primary;
  static const sosSoft = Color(0x26EE4B5E);
  static const midnight = Color(0xFF1F1B4D);
  static const background = Color(0xFFF3F4FA);
  static const text = Color(0xFF1B1B1F);
  static const muted = Color(0xFF626780);
  static const border = Color(0xFF1B1B1F);
}

// Colours that change in dark mode. Use them like: context.card
extension AppPalette on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get bg => isDark ? const Color(0xFF14121F) : const Color(0xFFF3F4FA);
  Color get card => isDark ? const Color(0xFF1F1C2E) : Colors.white;
  Color get ink => isDark ? const Color(0xFFEDEBFF) : const Color(0xFF1B1B1F);
  Color get shadow => isDark ? Colors.black : const Color(0xFF1B1B1F);
  Color get line => isDark ? const Color(0xFF3A3658) : const Color(0xFFD9DBE8);
  Color get muted => isDark ? const Color(0xFFA9A6C9) : const Color(0xFF626780);
  Color get mint => isDark ? const Color(0xFF173A36) : const Color(0xFFDDF3EF);
  Color get pink => isDark ? const Color(0xFF3F2229) : const Color(0xFFFBDADB);
}

// Light or dark. Every screen listens to this
final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.light);

// Reads the saved choice when the app starts
Future<void> loadThemeMode() async {
  final prefs = await SharedPreferences.getInstance();
  final dark = prefs.getBool('dark') ?? false;
  themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
}

// Switches between light and dark and saves the choice
Future<void> toggleTheme() async {
  final dark = themeMode.value != ThemeMode.dark;
  themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('dark', dark);
}

// The look of the whole app: font, outlines, buttons, text boxes
ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final background = dark ? const Color(0xFF14121F) : const Color(0xFFF3F4FA);
  final card = dark ? const Color(0xFF1F1C2E) : Colors.white;
  final ink = dark ? const Color(0xFFEDEBFF) : const Color(0xFF1B1B1F);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: background,
    // Poppins for all normal text
    textTheme: ThemeData(brightness: brightness).textTheme
        .apply(fontFamily: GoogleFonts.poppins().fontFamily),
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      primary: AppColors.primary,
      surface: card,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: GoogleFonts.poppins(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: ink, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(88, 52),
        side: BorderSide(color: ink, width: 2),
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size(88, 52),
        side: BorderSide(color: ink, width: 2),
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: ink, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: ink, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 2.5),
      ),
    ),
  );
}

// The app icon: a shield with a person inside
class ShieldLogo extends StatelessWidget {
  final double size;

  const ShieldLogo({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: context.ink, width: 2),
      ),
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ShaderMask(
            shaderCallback: (rect) => const LinearGradient(
              colors: [Color(0xFF3B82F6), Color(0xFF14B8A6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(rect),
            child: Icon(Icons.shield, size: size * 0.62, color: Colors.white),
          ),
          Icon(Icons.person, size: size * 0.26, color: Colors.white),
        ],
      ),
    );
  }
}
