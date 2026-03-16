import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login_page.dart';
import 'register_page.dart';
import 'home_page.dart';
import 'success_page.dart';

void main() {
  runApp(CivicIssueReportingApp());
}

class CivicIssueReportingApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CityZen — Report. Track. Resolve.',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        textTheme: GoogleFonts.interTextTheme(),
        scaffoldBackgroundColor: const Color(0xFFF7F8FA),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      initialRoute: '/login',
      onGenerateRoute: (RouteSettings settings) {
        switch (settings.name) {
          case '/login':
            return _buildRoute(const Duration(milliseconds: 350), (_) => LoginPage());
          case '/register':
            return _buildRoute(const Duration(milliseconds: 350), (_) => RegisterPage(), slideFromRight: true);
          case '/home':
            final args = settings.arguments as Map<String, dynamic>?;
            if (args != null && args.containsKey('token')) {
              return _buildRoute(
                const Duration(milliseconds: 400),
                (_) => HomePage(token: args['token']),
                fade: true,
              );
            }
            // If token not passed, redirect to login or handle error
            return _buildRoute(const Duration(milliseconds: 300), (_) => LoginPage());
          case '/success':
            final args = settings.arguments as Map<String, dynamic>?;
            return _buildRoute(
              const Duration(milliseconds: 300),
              (_) => SuccessPage(token: args?['token'] as String?),
              fade: true,
            );
          default:
            return null;
        }
      },
    );
  }
}

PageRouteBuilder _buildRoute(Duration duration, WidgetBuilder builder, {bool slideFromRight = false, bool fade = false}) {
  return PageRouteBuilder(
    transitionDuration: duration,
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeInOut);
      Widget result = child;
      if (fade) {
        result = FadeTransition(opacity: curved, child: result);
      }
      if (slideFromRight) {
        result = SlideTransition(
          position: Tween<Offset>(begin: const Offset(0.1, 0), end: Offset.zero).animate(curved),
          child: result,
        );
      }
      return result;
    },
  );
}
