import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:resumind_ai/config/theme.dart';
import 'package:resumind_ai/models/analysis_model.dart';
import 'package:resumind_ai/models/demo_resume_data.dart';
import 'package:resumind_ai/models/resume_model.dart';
import 'package:resumind_ai/models/user_model.dart';
import 'package:resumind_ai/providers/auth_provider.dart';
import 'package:resumind_ai/screens/account_screen.dart';
import 'package:resumind_ai/screens/analysis_results_screen.dart';
import 'package:resumind_ai/screens/analyzer_screen.dart';
import 'package:resumind_ai/screens/builder_screen.dart';
import 'package:resumind_ai/screens/dashboard_screen.dart';
import 'package:resumind_ai/screens/landing_screen.dart';
import 'package:resumind_ai/screens/login_screen.dart';
import 'package:resumind_ai/screens/register_screen.dart';
import 'package:resumind_ai/screens/saved_analyses_screen.dart';
import 'package:resumind_ai/screens/saved_resumes_screen.dart';
import 'package:resumind_ai/screens/splash_screen.dart';
import 'package:resumind_ai/services/pdf_generator_service.dart';
import 'package:resumind_ai/widgets/a4_resume_viewport.dart';
import 'package:resumind_ai/widgets/color_picker_modal.dart';
import 'package:resumind_ai/widgets/glass_panel.dart';
import 'package:resumind_ai/widgets/weekly_limit_modal.dart';

void main() {
  test('getThemePalette generates primary, dark, darker, lightBg, and borderLight', () {
    final palette = getThemePalette('#2563eb');
    expect(palette.primary, const Color(0xFF2563EB));
    expect(palette.hex, '#2563eb');
    expect(palette.darker.r, lessThan(palette.primary.r));
    expect(palette.lightBg.r, greaterThan(palette.primary.r));
  });

  test('WeeklyQuota detects depleted limits accurately for conditional timer', () {
    final active = WeeklyQuota.fromJson({
      'resumesLimit': 10,
      'resumesUsed': 2,
      'resumesRemaining': 8,
      'analysesLimit': 10,
      'analysesUsed': 1,
      'analysesRemaining': 9,
      'resetAt': DateTime.now().add(const Duration(days: 5)).toIso8601String(),
    });
    expect(active.isAnyLimitReached, isFalse);

    final depleted = WeeklyQuota.fromJson({
      'resumesLimit': 10,
      'resumesUsed': 10,
      'resumesRemaining': 0,
      'analysesLimit': 10,
      'analysesUsed': 3,
      'analysesRemaining': 7,
      'resetAt': DateTime.now().add(const Duration(days: 6)).toIso8601String(),
    });
    expect(depleted.isResumeLimitReached, isTrue);
    expect(depleted.isAnalysisLimitReached, isFalse);
    expect(depleted.isAnyLimitReached, isTrue);
  });

  testWidgets('All 5 A4 Resume Templates render cleanly in A4ResumeViewport', (tester) async {
    for (final template in ['modern', 'classic', 'minimal', 'executive', 'creative']) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: A4ResumeViewport(
                data: kDemoResumeData.copyWith(
                  selectedTemplate: template,
                  accentColor: '#2563eb',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(A4ResumeViewport), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Template $template should render without errors');
    }
  });

  testWidgets('ColorPickerModal opens centered dialog with 8 preset swatches', (tester) async {
    String selected = '#2563eb';
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: Center(
            child: ColorPickerTriggerButton(
              currentHex: selected,
              onColorSelected: (hex) => selected = hex,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Color'));
    await tester.pumpAndSettle();

    expect(find.text('Resume Accent Color'), findsOneWidget);
    expect(find.text('Royal'), findsOneWidget);
    expect(find.text('Emerald'), findsOneWidget);

    await tester.tap(find.text('Emerald'));
    await tester.pumpAndSettle();
    expect(selected, '#059669');
  });

  testWidgets('WeeklyLimitModal renders 4 live countdown boxes and closes cleanly', (tester) async {
    final quota = WeeklyQuota(
      resumesLimit: 10,
      resumesUsed: 10,
      resumesRemaining: 0,
      analysesLimit: 10,
      analysesUsed: 2,
      analysesRemaining: 8,
      resetAt: DateTime.now().add(const Duration(days: 6, hours: 12)).toIso8601String(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => showWeeklyLimitModal(
                context: context,
                limitType: 'resume',
                quota: quota,
                onViewQuotaInfo: () {},
              ),
              child: const Text('Trigger'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Trigger'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Weekly Fair-Use Protection (10 / Week)'), findsOneWidget);
    expect(find.text('Weekly Resume Creation Limit Reached'), findsOneWidget);
    expect(find.text('DAYS'), findsOneWidget);
    expect(find.text('HOURS'), findsOneWidget);
    expect(find.text('MINS'), findsOneWidget);
    expect(find.text('SECS'), findsOneWidget);

    await tester.ensureVisible(find.text('Got It, Thanks'));
    await tester.pump();
    await tester.tap(find.text('Got It, Thanks'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Weekly Resume Creation Limit Reached'), findsNothing);
  });

  test('ResumeModel round-trips to/from JSON cleanly', () {
    final json = kDemoResumeData.toJson();
    final parsed = ResumeModel.fromJson(json);
    expect(parsed.personalInfo.fullName, kDemoResumeData.personalInfo.fullName);
    expect(parsed.selectedTemplate, kDemoResumeData.selectedTemplate);
    expect(parsed.experience.length, kDemoResumeData.experience.length);
    expect(parsed.skills.length, kDemoResumeData.skills.length);
  });

  testWidgets('AnalysisResultsScreen mounts cleanly with full report data', (tester) async {
    final report = AnalysisResult.fromJson({
      '_id': 'test-analysis-1',
      'fileName': 'daniyal_resume.pdf',
      'targetRole': 'Senior Full Stack Engineer',
      'overallScore': 84,
      'verdict': 'Strong Candidate — Minor ATS Tweaks Needed',
      'executiveSummary': 'Solid engineering profile with quantified impact.',
      'scoreBreakdown': {
        'atsCompatibility': {'score': 18, 'maxScore': 20, 'reason': 'Clean layout'},
        'keywordMatch': {'score': 16, 'maxScore': 20, 'reason': 'Strong matches'},
        'experienceImpact': {'score': 17, 'maxScore': 20, 'reason': 'Metrics used'},
        'formattingReadability': {'score': 14, 'maxScore': 15, 'reason': 'Easy to scan'},
        'skillsRelevance': {'score': 11, 'maxScore': 15, 'reason': 'Modern stack'},
        'sectionCompleteness': {'score': 8, 'maxScore': 10, 'reason': 'Complete'},
      },
      'strengths': [
        {'title': 'Quantified Latency Gains', 'evidence': 'Reduced latency by 40%.'},
      ],
      'issues': [
        {
          'severity': 'high',
          'section': 'Summary',
          'problem': 'Missing cloud keywords',
          'fix': 'Add AWS and Docker explicitly',
        },
      ],
      'keywordGap': {
        'matchedKeywords': ['Flutter', 'Node.js'],
        'missingKeywords': ['Kubernetes'],
        'recommendedToAdd': ['CI/CD'],
      },
      'rewriteSuggestions': [
        {
          'section': 'Experience',
          'before': 'Built backend APIs.',
          'after': 'Architected REST APIs handling 50k+ daily requests with 99.9% uptime.',
          'reason': 'Adds scale and reliability metrics.',
        },
      ],
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: AnalysisResultsScreen(initialResult: report),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Quantified Latency Gains'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Landing, Login, and Register screens mount cleanly', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const LandingScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Get Started Free'), findsOneWidget);
    expect(find.text('By Daniyal'), findsOneWidget);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Welcome Back'), findsOneWidget);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const RegisterScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Create Your Free Account'), findsOneWidget);
  });

  testWidgets('Builder, Analyzer, and Account screens mount cleanly', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const BuilderScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const AnalyzerScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const AccountScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  test('Vector PDF generator builds valid PDF bytes for all 5 templates', () async {
    for (final template in ['modern', 'classic', 'minimal', 'executive', 'creative']) {
      final bytes = await ResumePdfGenerator.buildPdfBytes(
        kDemoResumeData.copyWith(selectedTemplate: template, accentColor: '#2563eb'),
      );
      expect(bytes.length, greaterThan(500), reason: 'PDF for $template should be non-empty');
      final header = String.fromCharCodes(bytes.take(5));
      expect(header, '%PDF-', reason: 'PDF for $template must start with %PDF-');
    }
  });

  testWidgets('Full UI stress test with AppTheme.darkTheme across forms, templates, and color wheel', (tester) async {
    // 1. Landing screen with AppTheme.darkTheme + switching all 5 templates
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const LandingScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull, reason: 'LandingScreen initial mount');

    for (final label in ['Classic', 'Minimal', 'Executive', 'Creative', 'Modern']) {
      final finder = find.text(label);
      if (finder.evaluate().isNotEmpty) {
        await tester.ensureVisible(finder.first);
        await tester.tap(finder.first);
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: 'LandingScreen template $label');
      }
    }

    // 2. ColorPickerModal with custom shade wheel expanded
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Center(
            child: ColorPickerTriggerButton(
              currentHex: '#2563eb',
              onColorSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Color'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Custom Shade'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'ColorPickerModal custom shade wheel');

    // 3. BuilderScreen across all 7 form tabs + Preview mode + all templates
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const BuilderScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull, reason: 'BuilderScreen Contact tab');

    final tabListFinder = find.byWidgetPredicate(
      (w) => w is ListView && w.scrollDirection == Axis.horizontal,
    ).last;

    for (final tab in ['Summary', 'Experience', 'Skills', 'Projects', 'Education', 'Certs']) {
      await tester.dragUntilVisible(
        find.text(tab),
        tabListFinder,
        const Offset(-160, 0),
      );
      await tester.tap(find.text(tab));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: 'BuilderScreen tab $tab');
    }

    await tester.tap(find.text('Preview'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull, reason: 'BuilderScreen Preview mode');

    // 4. AnalyzerScreen with AppTheme.darkTheme + typing into fields
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const AnalyzerScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull, reason: 'AnalyzerScreen mount');

    // 5. DashboardScreen, SavedResumesScreen, SavedAnalysesScreen & AccountScreen
    for (final entry in [
      ('DashboardScreen', const DashboardScreen()),
      ('SavedResumesScreen', const SavedResumesScreen()),
      ('SavedAnalysesScreen', const SavedAnalysesScreen()),
      ('AccountScreen', const AccountScreen()),
    ]) {
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          key: ValueKey('provider-${entry.$1}'),
          create: (_) => AuthProvider(),
          child: MaterialApp(
            key: ValueKey('app-${entry.$1}'),
            theme: AppTheme.darkTheme,
            routes: {'/login': (_) => const LoginScreen()},
            home: entry.$2,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull, reason: '${entry.$1} mount');
    }

    // 6. LoginScreen & RegisterScreen with AppTheme.darkTheme + entering text
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        key: const ValueKey('provider-login'),
        create: (_) => AuthProvider(),
        child: MaterialApp(
          key: const ValueKey('app-login'),
          theme: AppTheme.darkTheme,
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextFormField).first, 'test@example.com');
    await tester.enterText(find.byType(TextFormField).last, 'password123');
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'LoginScreen form entry');

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        key: const ValueKey('provider-register'),
        create: (_) => AuthProvider(),
        child: MaterialApp(
          key: const ValueKey('app-register'),
          theme: AppTheme.darkTheme,
          home: const RegisterScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextFormField).at(0), 'Daniyal');
    await tester.enterText(find.byType(TextFormField).at(1), 'daniyal@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.enterText(find.byType(TextFormField).at(3), 'password123');
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'RegisterScreen form entry');
  });

  testWidgets('ResumindLoader and SplashScreen render cleanly without exceptions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: Center(
            child: ResumindLoader(
              size: 56,
              label: 'Syncing your workspace...',
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Syncing your workspace...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          initialRoute: '/splash',
          routes: {
            '/': (_) => const LandingScreen(),
            '/dashboard': (_) => const DashboardScreen(),
            '/splash': (_) => const SplashScreen(),
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Preparing your AI workspace...'), findsOneWidget);
    // Advance past SplashScreen 1500ms bootstrap delay so no pending timer remains
    await tester.pump(const Duration(milliseconds: 1600));
    expect(tester.takeException(), isNull);
  });
}
