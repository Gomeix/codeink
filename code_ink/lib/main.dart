import 'package:flutter/material.dart';
import 'screens/booking_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/portfolio_screen.dart';
import 'screens/register_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/tattooer_dashboard_screen.dart';
import 'themes/app_theme.dart';
import 'widgets/theme_mode_button.dart';

void main() => runApp(const CodeInkApp());

class CodeInkApp extends StatefulWidget {
  const CodeInkApp({super.key});

  @override
  State<CodeInkApp> createState() => _CodeInkAppState();
}

class _CodeInkAppState extends State<CodeInkApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  Widget build(BuildContext context) => ThemeModeController(
    themeMode: _themeMode,
    onChanged: (mode) => setState(() => _themeMode = mode),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CodeInk',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      initialRoute: '/',
      routes: {
        '/': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/home': (_) => const HomeScreen(),
        '/portfolio': (_) => const PortfolioScreen(),
        '/booking': (_) => const BookingScreen(),
        '/admin': (_) => const AdminDashboardScreen(),
        '/tattooer': (_) => const TattooerDashboardScreen(),
      },
    ),
  );
}
