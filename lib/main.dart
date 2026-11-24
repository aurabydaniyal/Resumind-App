import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'providers/auth_provider.dart';
import 'screens/account_screen.dart';
import 'screens/analyzer_screen.dart';
import 'screens/builder_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/saved_analyses_screen.dart';
import 'screens/saved_resumes_screen.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.space950,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const ResumindApp());
}

class ResumindApp extends StatelessWidget {
  const ResumindApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(),
      child: MaterialApp(
        title: 'ResuMind',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        initialRoute: '/splash',
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/splash':
              return MaterialPageRoute(builder: (_) => const SplashScreen());
            case '/':
              return MaterialPageRoute(builder: (_) => const LandingScreen());
            case '/login':
              return MaterialPageRoute(builder: (_) => const LoginScreen());
            case '/register':
              return MaterialPageRoute(builder: (_) => const RegisterScreen());
            case '/dashboard':
              return _protectedRoute(const DashboardScreen());
            case '/builder':
              final resumeId = settings.arguments is String
                  ? settings.arguments as String
                  : null;
              return _protectedRoute(BuilderScreen(resumeId: resumeId));
            case '/analyzer':
              return _protectedRoute(const AnalyzerScreen());
            case '/resumes':
              return _protectedRoute(const SavedResumesScreen());
            case '/analyses':
              return _protectedRoute(const SavedAnalysesScreen());
            case '/account':
              return _protectedRoute(const AccountScreen());
            default:
              return MaterialPageRoute(builder: (_) => const LandingScreen());
          }
        },
      ),
    );
  }

  MaterialPageRoute<dynamic> _protectedRoute(Widget screen) {
    return MaterialPageRoute(
      builder: (context) {
        final isAuth = context.watch<AuthProvider>().isAuthenticated;
        if (!isAuth) {
          return const LoginScreen();
        }
        return screen;
      },
    );
  }
}
