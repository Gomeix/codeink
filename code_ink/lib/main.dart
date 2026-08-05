import 'package:flutter/material.dart';
import 'screens/booking_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/portfolio_screen.dart';
import 'screens/register_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/tattooer_dashboard_screen.dart';
import 'themes/app_theme.dart';

void main() => runApp(const CodeInkApp());

class CodeInkApp extends StatelessWidget {
  const CodeInkApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'CodeInk',
    theme: AppTheme.dark,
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
  );
}
