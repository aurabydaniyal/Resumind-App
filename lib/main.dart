import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'providers/auth_provider.dart';
import 'screens/account_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/analyzer_screen.dart';
import 'screens/builder_screen.dart';
import 'screens/cover_letter_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/jobs_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/legal_screens.dart';
import 'screens/login_screen.dart';
import 'screens/pricing_screen.dart';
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
        title: 'Resumind AI',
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
            case '/pricing':
              return MaterialPageRoute(builder: (_) => const PricingScreen());
            case '/privacy':
              return MaterialPageRoute(
                builder: (_) => const PrivacyPolicyScreen(),
              );
            case '/terms':
              return MaterialPageRoute(
                builder: (_) => const TermsOfServiceScreen(),
              );
            case '/dashboard':
              return _protectedRoute(const DashboardScreen());
            case '/jobs':
              return _protectedRoute(const JobsScreen());
            case '/cover-letter':
              final args = settings.arguments is Map<String, dynamic>
                  ? settings.arguments as Map<String, dynamic>
                  : null;
              return _protectedRoute(
                CoverLetterScreen(
                  initialJobId: args?['jobId']?.toString(),
                  initialTargetRole: args?['targetRole']?.toString(),
                  initialCompanyName: args?['companyName']?.toString(),
                  initialJobDescription: args?['jobDescription']?.toString(),
                ),
              );
            case '/builder':
              final resumeId = settings.arguments is String
                  ? settings.arguments as String
                  : null;
              return _protectedRoute(BuilderScreen(resumeId: resumeId));
            case '/analyzer':
              return _protectedRoute(const AnalyzerScreen());
            case '/resumes':
              final initialTab =
                  settings.arguments is int ? settings.arguments as int : 0;
              return _protectedRoute(
                SavedResumesScreen(initialTab: initialTab),
              );
            case '/analyses':
              return _protectedRoute(const SavedAnalysesScreen());
            case '/account':
              return _protectedRoute(const AccountScreen());
            case '/admin':
              return _adminRoute(const AdminScreen());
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

  MaterialPageRoute<dynamic> _adminRoute(Widget screen) {
    return MaterialPageRoute(
      builder: (context) {
        final auth = context.watch<AuthProvider>();
        if (!auth.isAuthenticated) {
          return const LoginScreen();
        }
        if (!auth.isAdmin) {
          return const DashboardScreen();
        }
        return screen;
      },
    );
  }
}
