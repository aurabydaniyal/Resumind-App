import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:resumind_ai/config/theme.dart';
import 'package:resumind_ai/models/analysis_model.dart';
import 'package:resumind_ai/models/cover_letter_model.dart';
import 'package:resumind_ai/models/demo_resume_data.dart';
import 'package:resumind_ai/models/job_model.dart';
import 'package:resumind_ai/models/resume_model.dart';
import 'package:resumind_ai/models/resume_version_model.dart';
import 'package:resumind_ai/models/saas_models.dart';
import 'package:resumind_ai/models/user_model.dart';
import 'package:resumind_ai/providers/auth_provider.dart';
import 'package:resumind_ai/screens/account_screen.dart';
import 'package:resumind_ai/screens/admin_screen.dart';
import 'package:resumind_ai/screens/analysis_results_screen.dart';
import 'package:resumind_ai/screens/analyzer_screen.dart';
import 'package:resumind_ai/screens/builder_screen.dart';
import 'package:resumind_ai/screens/cover_letter_screen.dart';
import 'package:resumind_ai/screens/dashboard_screen.dart';
import 'package:resumind_ai/screens/jobs_screen.dart';
import 'package:resumind_ai/screens/landing_screen.dart';
import 'package:resumind_ai/screens/legal_screens.dart';
import 'package:resumind_ai/screens/login_screen.dart';
import 'package:resumind_ai/screens/pricing_screen.dart';
import 'package:resumind_ai/screens/register_screen.dart';
import 'package:resumind_ai/screens/saved_analyses_screen.dart';
import 'package:resumind_ai/screens/saved_resumes_screen.dart';
import 'package:resumind_ai/screens/splash_screen.dart';
import 'package:resumind_ai/services/api_service.dart';
import 'package:resumind_ai/services/cover_letter_pdf_service.dart';
import 'package:resumind_ai/services/pdf_generator_service.dart';
import 'package:resumind_ai/widgets/a4_resume_viewport.dart';
import 'package:resumind_ai/widgets/color_picker_modal.dart';
import 'package:resumind_ai/widgets/cover_letter_a4_preview.dart';
import 'package:resumind_ai/widgets/glass_panel.dart';
import 'package:resumind_ai/widgets/weekly_limit_modal.dart';

void main() {
  test('ApiService.normalizeBaseUrl strips trailing slashes and enforces /api/v1', () {
    expect(
      ApiService.normalizeBaseUrl('https://resumind-iota-eight.vercel.app/api/v1/'),
      'https://resumind-iota-eight.vercel.app/api/v1',
    );
    expect(
      ApiService.normalizeBaseUrl('https://resumind-iota-eight.vercel.app'),
      'https://resumind-iota-eight.vercel.app/api/v1',
    );
  });

  test('getThemePalette generates primary, dark, darker, lightBg, and borderLight', () {
    final palette = getThemePalette('#2563eb');
    expect(palette.primary, const Color(0xFF2563EB));
    expect(palette.hex, '#2563eb');
    expect(palette.darker.r, lessThan(palette.primary.r));
    expect(palette.lightBg.r, greaterThan(palette.primary.r));
  });

  test('WeeklyQuota detects all 4 v2.0 weekly limits accurately', () {
    final active = WeeklyQuota.fromJson({
      'resumesLimit': 10,
      'resumesUsed': 2,
      'resumesRemaining': 8,
      'analysesLimit': 10,
      'analysesUsed': 1,
      'analysesRemaining': 9,
      'coverLettersLimit': 10,
      'coverLettersUsed': 0,
      'coverLettersRemaining': 10,
      'jobSearchesLimit': 50,
      'jobSearchesUsed': 3,
      'jobSearchesRemaining': 47,
      'resetAt': DateTime.now().add(const Duration(days: 5)).toIso8601String(),
    });
    expect(active.isAnyLimitReached, isFalse);

    final depletedCover = WeeklyQuota.fromJson({
      'coverLettersLimit': 30,
      'coverLettersUsed': 30,
      'coverLettersRemaining': 0,
      'resetAt': DateTime.now().add(const Duration(days: 6)).toIso8601String(),
    });
    expect(depletedCover.isCoverLetterLimitReached, isTrue);
    expect(depletedCover.isAnyLimitReached, isTrue);
  });

  test('toPlainText strips raw and double-escaped HTML safely', () {
    const raw = '&lt;p&gt;Senior &amp; Lead &lt;strong&gt;Flutter&lt;/strong&gt; Dev&lt;/p&gt;'
        '<ul><li>Shipped mobile&nbsp;apps</li></ul>';
    final clean = toPlainText(raw);
    expect(clean.contains('<'), isFalse);
    expect(clean.contains('>'), isFalse);
    expect(clean, contains('Senior & Lead Flutter Dev'));
    expect(clean, contains('Shipped mobile apps'));
  });

  test('JobModel, CoverLetterModel, ResumeVersionModel & PlanModel parse safely', () {
    final job = JobModel.fromJson({
      '_id': 'job-1',
      'provider': 'himalayas',
      'title': '<b>Staff Flutter Engineer</b>',
      'company': 'Stripe',
      'workplaceType': 'remote',
      'isRemote': true,
      'requiredSkills': ['Flutter', 'Dart'],
      'salaryMin': 140000,
      'salaryMax': 180000,
      'salaryCurrency': 'USD',
      'salaryInterval': 'yr',
      'descriptionText': '<p>Build mobile experiences.</p>',
    });
    expect(job.title, 'Staff Flutter Engineer');
    expect(job.descriptionText, 'Build mobile experiences.');
    expect(job.formattedSalary, 'USD 140k–180k/yr');

    final cl = CoverLetterModel.fromJson({
      '_id': 'cl-1',
      'title': 'Stripe Letter',
      'targetRole': 'Staff Flutter Engineer',
      'companyName': 'Stripe',
      'selectedTemplate': 'executive',
      'tone': 'executive',
      'bodyParagraphs': ['Paragraph one.', 'Paragraph two.'],
      'keyHighlights': ['Reduced latency 40%'],
    });
    expect(cl.selectedTemplate, 'executive');
    expect(cl.bodyParagraphs.length, 2);

    final version = ResumeVersionModel.fromJson({
      '_id': 'ver-1',
      'resumeId': 'res-1',
      'title': 'Tailored Stripe',
      'approvalStatus': 'draft',
      'changeSummary': ['Aligned mobile summary'],
      'validationWarnings': ['Verify team size'],
      'tailoredData': kDemoResumeData.toJson(),
    });
    expect(version.isApproved, isFalse);
    expect(version.validationWarnings.length, 1);

    // Ensures removed modules never leak through backend plan features
    final plan = PlanModel.fromJson({
      'slug': 'pro',
      'name': 'Pro',
      'features': [
        '30 Resume Builds / week',
        'Application Pipeline & Recruiter CRM',
        'AI Recruiter Email Drafts',
        'AI Cover Letter Studio',
      ],
    });
    expect(plan.features, ['30 Resume Builds / week', 'AI Cover Letter Studio']);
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

  testWidgets('All 3 Cover Letter A4 templates render cleanly', (tester) async {
    for (final tpl in ['modern', 'executive', 'classic']) {
      final letter = CoverLetterModel(
        title: 'Flutter Lead Letter',
        targetRole: 'Senior Flutter Engineer',
        companyName: 'Acme Labs',
        selectedTemplate: tpl,
        accentColor: '#2563eb',
        senderInfo: const CoverLetterSenderInfo(
          fullName: 'Daniyal Ahmed',
          email: 'daniyal@example.com',
        ),
        subjectLine: 'Application for Senior Flutter Engineer',
        openingParagraph: 'Excited to apply for your mobile team.',
        bodyParagraphs: const ['Led architecture for 500k+ MAU apps.'],
        keyHighlights: const ['Cut build time by 35%'],
        closingParagraph: 'Thank you for your consideration.',
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: CoverLetterA4Preview(letter: letter),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Cover letter $tpl');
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
    expect(find.text('Forgot Password?'), findsOneWidget);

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

  testWidgets('All v2.0 screens mount cleanly on 360dp compact viewport without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final screens = <(String, Widget)>[
      ('JobsScreen', const JobsScreen()),
      ('CoverLetterScreen', const CoverLetterScreen()),
      ('PricingScreen', const PricingScreen()),
      ('PrivacyPolicyScreen', const PrivacyPolicyScreen()),
      ('TermsOfServiceScreen', const TermsOfServiceScreen()),
      ('AdminScreen', const AdminScreen()),
      ('BuilderScreen', const BuilderScreen()),
      ('AnalyzerScreen', const AnalyzerScreen()),
      ('SavedResumesScreen', const SavedResumesScreen()),
      ('SavedAnalysesScreen', const SavedAnalysesScreen()),
      ('AccountScreen', const AccountScreen()),
      ('DashboardScreen', const DashboardScreen()),
    ];

    final errors = <String>[];
    for (final entry in screens) {
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          key: ValueKey('compact-provider-${entry.$1}'),
          create: (_) => AuthProvider(),
          child: MaterialApp(
            key: ValueKey('compact-app-${entry.$1}'),
            theme: AppTheme.darkTheme,
            routes: {'/login': (_) => const LoginScreen()},
            home: entry.$2,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      final ex = tester.takeException();
      if (ex != null) {
        errors.add('${entry.$1}: $ex');
      }
    }
    expect(errors, isEmpty);
  });

  test('Vector PDF generators build valid PDF bytes for Resume and Cover Letter templates', () async {
    for (final template in ['modern', 'classic', 'minimal', 'executive', 'creative']) {
      final bytes = await ResumePdfGenerator.buildPdfBytes(
        kDemoResumeData.copyWith(selectedTemplate: template, accentColor: '#2563eb'),
      );
      expect(bytes.length, greaterThan(500), reason: 'Resume PDF for $template');
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    }

    for (final template in ['modern', 'executive', 'classic']) {
      final letter = CoverLetterModel(
        title: 'Test Cover Letter',
        targetRole: 'Software Engineer',
        companyName: 'Acme',
        selectedTemplate: template,
        senderInfo: const CoverLetterSenderInfo(fullName: 'Daniyal Ahmed'),
        openingParagraph: 'Hello team.',
        bodyParagraphs: const ['Built scalable apps.'],
        closingParagraph: 'Sincerely yours.',
      );
      final bytes = await CoverLetterPdfService.buildPdfBytes(letter);
      expect(bytes.length, greaterThan(500), reason: 'Cover Letter PDF for $template');
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    }
  });

  testWidgets('Full UI stress test with AppTheme.darkTheme across forms, templates, and color wheel', (tester) async {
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
    expect(tester.takeException(), isNull);

    for (final label in ['Classic', 'Minimal', 'Executive', 'Creative', 'Modern']) {
      final finder = find.text(label);
      if (finder.evaluate().isNotEmpty) {
        await tester.ensureVisible(finder.first);
        await tester.tap(finder.first);
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }
    }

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
    expect(tester.takeException(), isNull);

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
    expect(tester.takeException(), isNull);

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
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.text('Preview'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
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
    await tester.pump(const Duration(milliseconds: 1600));
    expect(tester.takeException(), isNull);
  });
}
