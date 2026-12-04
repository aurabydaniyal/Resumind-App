import 'package:flutter/material.dart';
import '../config/app_icons.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/document_parser_service.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';
import '../widgets/resumind_bottom_nav.dart';
import '../widgets/weekly_limit_modal.dart';
import 'analysis_results_screen.dart';

class AnalyzerScreen extends StatefulWidget {
  const AnalyzerScreen({super.key});

  @override
  State<AnalyzerScreen> createState() => _AnalyzerScreenState();
}

class _AnalyzerScreenState extends State<AnalyzerScreen> {
  final _parser = DocumentParserService();
  final _titleCtrl = TextEditingController();
  final _roleCtrl = TextEditingController();
  final _resumeTextCtrl = TextEditingController();
  final _jdCtrl = TextEditingController();

  bool _extracting = false;
  bool _analyzing = false;
  String? _uploadedFileName;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _roleCtrl.dispose();
    _resumeTextCtrl.dispose();
    _jdCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() {
      _extracting = true;
      _error = null;
    });

    try {
      final parsed = await _parser.pickAndExtractResume();
      if (parsed == null) return;
      if (!mounted) return;
      setState(() {
        _uploadedFileName = parsed.fileName;
        _resumeTextCtrl.text = parsed.extractedText;
        if (_titleCtrl.text.trim().isEmpty) {
          _titleCtrl.text = parsed.fileName.replaceAll(RegExp(r'\.(pdf|docx|txt)$', caseSensitive: false), '');
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Extracted text from ${parsed.fileName}')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _extracting = false);
    }
  }

  Future<void> _submitAnalysis() async {
    final auth = context.read<AuthProvider>();
    if (auth.weeklyQuota.isAnalysisLimitReached) {
      showWeeklyLimitModal(
        context: context,
        limitType: 'analysis',
        quota: auth.weeklyQuota,
      );
      return;
    }

    final text = _resumeTextCtrl.text.trim();
    final role = _roleCtrl.text.trim();
    if (text.length < 50) {
      setState(() => _error = 'Please upload or paste at least 50 characters of resume content.');
      return;
    }
    if (role.isEmpty) {
      setState(() => _error = 'Please enter a Target Job Title / Role for accurate ATS scoring.');
      return;
    }

    setState(() {
      _analyzing = true;
      _error = null;
    });

    try {
      final res = await auth.apiService.analyzeResume(
        resumeText: text,
        targetRole: role,
        jobDescription: _jdCtrl.text.trim(),
        resumeTitle: _titleCtrl.text.trim().isEmpty
            ? '$role Resume'
            : _titleCtrl.text.trim(),
      );
      auth.updateQuota(res.quota);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AnalysisResultsScreen(initialResult: res.analysis),
        ),
      );
    } on ApiException catch (e) {
      if (e.quota != null) auth.updateQuota(e.quota);
      if (!mounted) return;
      if (e.isWeeklyLimitReached) {
        showWeeklyLimitModal(
          context: context,
          limitType: e.limitType ?? 'analysis',
          quota: e.quota ?? auth.weeklyQuota,
        );
      } else {
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Analysis could not be completed right now. Please try again.');
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quota = context.watch<AuthProvider>().weeklyQuota;
    final charCount = _resumeTextCtrl.text.length;

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: const ResumindAppBar(currentRoute: '/analyzer', showBackButton: true),
      endDrawer: const ResumindDrawer(currentRoute: '/analyzer'),
      bottomNavigationBar: const ResumindBottomNav(currentRoute: '/analyzer'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero Header Banner + Quota Pill
                GlassPanel(
                  fillColor: AppColors.space850,
                  padding: const EdgeInsets.all(18),
                  borderRadius: 20,
                  glowColor: AppColors.cyan400,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.cyan400.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: AppColors.cyan400.withValues(alpha: 0.36),
                              ),
                            ),
                            child: const Icon(
                              LucideIcons.fileSearch,
                              size: 21,
                              color: AppColors.cyan400,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'AI Resume Analyzer',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'On-device PDF/DOCX/TXT extraction + 100-point ATS breakdown.',
                                  style: TextStyle(
                                    color: AppColors.slate400,
                                    fontSize: 12.5,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: quota.isAnalysisLimitReached
                              ? AppColors.amber500.withValues(alpha: 0.14)
                              : AppColors.electric600.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: quota.isAnalysisLimitReached
                                ? AppColors.amber400.withValues(alpha: 0.42)
                                : AppColors.electric400.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              quota.isAnalysisLimitReached
                                  ? LucideIcons.alertTriangle
                                  : LucideIcons.sparkles,
                              size: 14,
                              color: quota.isAnalysisLimitReached
                                  ? AppColors.amber400
                                  : AppColors.electric400,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${quota.analysesRemaining} of ${quota.analysesLimit} weekly AI scans remaining',
                                style: TextStyle(
                                  color: quota.isAnalysisLimitReached
                                      ? AppColors.amber400
                                      : AppColors.slate200,
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                if (_error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.rose500.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.rose500.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.alertCircle, size: 17, color: AppColors.rose400),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(color: AppColors.rose400, fontSize: 12.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Step 1: Upload or Paste
                GlassPanel(
                  fillColor: AppColors.space850,
                  glowColor: AppColors.electric500,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.electric600.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: AppColors.electric400.withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Text(
                              '01',
                              style: TextStyle(
                                color: AppColors.electric400,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          const Expanded(
                            child: Text(
                              'UPLOAD FILE OR PASTE RESUME',
                              style: TextStyle(
                                color: AppColors.electric400,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Upload Zone
                      InkWell(
                        onTap: _extracting ? null : _pickFile,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.inputFill,
                                AppColors.space900,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _uploadedFileName != null
                                  ? AppColors.emerald400.withValues(alpha: 0.55)
                                  : AppColors.electric500.withValues(alpha: 0.42),
                              width: 1.25,
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: (_uploadedFileName != null
                                          ? AppColors.emerald500
                                          : AppColors.electric600)
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: (_uploadedFileName != null
                                            ? AppColors.emerald400
                                            : AppColors.electric400)
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: _extracting
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: AppColors.electric400,
                                        ),
                                      )
                                    : Icon(
                                        _uploadedFileName != null
                                            ? LucideIcons.checkCircle2
                                            : LucideIcons.uploadCloud,
                                        size: 24,
                                        color: _uploadedFileName != null
                                            ? AppColors.emerald400
                                            : AppColors.electric400,
                                      ),
                              ),
                              const SizedBox(height: 11),
                              Text(
                                _uploadedFileName != null
                                    ? 'Loaded: $_uploadedFileName'
                                    : 'Tap to Select PDF, DOCX, or TXT (Max 10 MB)',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.8,
                                ),
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'Parsed locally on your device — original files are never stored on servers.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.slate400,
                                  fontSize: 11.8,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      const Text(
                        'Resume Title',
                        style: TextStyle(
                          color: AppColors.slate200,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _titleCtrl,
                        style: const TextStyle(color: Colors.white, fontSize: 13.8),
                        decoration: const InputDecoration(
                          hintText: 'e.g., Daniyal — Full Stack Resume',
                        ),
                      ),
                      const SizedBox(height: 15),

                      const Text(
                        'Target Job Title / Role *',
                        style: TextStyle(
                          color: AppColors.slate200,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _roleCtrl,
                        style: const TextStyle(color: Colors.white, fontSize: 13.8),
                        decoration: const InputDecoration(
                          hintText: 'e.g., Lead Full Stack Engineer',
                        ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Extracted Resume Content *',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.slate200,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: (charCount < 50
                                      ? AppColors.amber500
                                      : AppColors.emerald500)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: (charCount < 50
                                        ? AppColors.amber400
                                        : AppColors.emerald400)
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              '$charCount / 40,000',
                              style: TextStyle(
                                color: charCount < 50
                                    ? AppColors.amber400
                                    : AppColors.emerald400,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _resumeTextCtrl,
                        minLines: 7,
                        maxLines: 12,
                        maxLength: 40000,
                        textAlignVertical: TextAlignVertical.top,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.8,
                          height: 1.52,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText:
                              'Paste your plain resume text here or upload a PDF/DOCX above...',
                          alignLabelWithHint: true,
                          contentPadding: EdgeInsets.all(15),
                          counterText: '',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Step 2: Optional Target JD
                GlassPanel(
                  fillColor: AppColors.space850,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.electric600.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: AppColors.electric400.withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Text(
                              '02',
                              style: TextStyle(
                                color: AppColors.electric400,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          const Expanded(
                            child: Text(
                              'TARGET JOB DESCRIPTION (OPTIONAL)',
                              style: TextStyle(
                                color: AppColors.electric400,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Paste a job posting to unlock exact keyword gap matching & alignment recommendations.',
                        style: TextStyle(
                          color: AppColors.slate400,
                          fontSize: 12.2,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _jdCtrl,
                        minLines: 5,
                        maxLines: 9,
                        textAlignVertical: TextAlignVertical.top,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.8,
                          height: 1.52,
                        ),
                        decoration: const InputDecoration(
                          hintText:
                              'Paste responsibilities, required stack, and qualifications...',
                          alignLabelWithHint: true,
                          contentPadding: EdgeInsets.all(15),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                Btn3D(
                  fullWidth: true,
                  height: 48,
                  isLoading: _analyzing,
                  onPressed: _submitAnalysis,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.sparkles, size: 17),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Generate ATS Analysis',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
