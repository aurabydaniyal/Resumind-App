import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/app_icons.dart';
import '../config/theme.dart';
import '../models/cover_letter_model.dart';
import '../models/resume_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/cover_letter_pdf_service.dart';
import '../services/document_parser_service.dart';
import '../widgets/color_picker_modal.dart';
import '../widgets/cover_letter_a4_preview.dart';
import '../widgets/glass_panel.dart';
import '../widgets/navbar_drawer.dart';
import '../widgets/resumind_bottom_nav.dart';
import '../widgets/weekly_limit_modal.dart';

class CoverLetterScreen extends StatefulWidget {
  final String? initialJobId;
  final String? initialTargetRole;
  final String? initialCompanyName;
  final String? initialJobDescription;

  const CoverLetterScreen({
    super.key,
    this.initialJobId,
    this.initialTargetRole,
    this.initialCompanyName,
    this.initialJobDescription,
  });

  @override
  State<CoverLetterScreen> createState() => _CoverLetterScreenState();
}

class _CoverLetterScreenState extends State<CoverLetterScreen> {
  int _activeTab = 0; // 0 = Generate & Edit, 1 = Live A4 Preview, 2 = Saved
  CoverLetterModel _letter = CoverLetterModel.empty();

  List<ResumeModel> _resumes = [];
  List<CoverLetterModel> _savedLetters = [];
  String? _selectedResumeId;
  String _uploadedResumeText = '';
  String? _uploadedFileName;

  bool _generating = false;
  bool _saving = false;
  bool _exporting = false;
  bool _loadingSaved = false;

  late final TextEditingController _targetRoleCtrl;
  late final TextEditingController _companyCtrl;
  late final TextEditingController _hiringManagerCtrl;
  late final TextEditingController _jobDescCtrl;

  // Editable cover letter fields
  late final TextEditingController _titleCtrl;
  late final TextEditingController _senderNameCtrl;
  late final TextEditingController _senderTitleCtrl;
  late final TextEditingController _senderEmailCtrl;
  late final TextEditingController _senderPhoneCtrl;
  late final TextEditingController _senderLocCtrl;
  late final TextEditingController _subjectCtrl;
  late final TextEditingController _salutationCtrl;
  late final TextEditingController _openingCtrl;
  late final TextEditingController _bodyCtrl;
  late final TextEditingController _highlightsCtrl;
  late final TextEditingController _closingCtrl;
  late final TextEditingController _signOffCtrl;

  static const _tones = [
    ('professional', 'Professional'),
    ('executive', 'Executive'),
    ('creative', 'Creative'),
    ('concise', 'Concise'),
  ];

  static const _templates = [
    ('modern', 'Modern'),
    ('executive', 'Executive'),
    ('classic', 'Classic'),
  ];

  @override
  void initState() {
    super.initState();
    _letter = _letter.copyWith(
      jobId: widget.initialJobId,
      targetRole: widget.initialTargetRole ?? '',
      companyName: widget.initialCompanyName ?? '',
      date: DateFormat('MMMM d, yyyy').format(DateTime.now()),
    );

    _targetRoleCtrl = TextEditingController(text: _letter.targetRole);
    _companyCtrl = TextEditingController(text: _letter.companyName);
    _hiringManagerCtrl = TextEditingController(text: _letter.hiringManager);
    _jobDescCtrl =
        TextEditingController(text: widget.initialJobDescription ?? '');

    _titleCtrl = TextEditingController(text: _letter.title);
    _senderNameCtrl = TextEditingController(text: _letter.senderInfo.fullName);
    _senderTitleCtrl = TextEditingController(text: _letter.senderInfo.title);
    _senderEmailCtrl = TextEditingController(text: _letter.senderInfo.email);
    _senderPhoneCtrl = TextEditingController(text: _letter.senderInfo.phone);
    _senderLocCtrl = TextEditingController(text: _letter.senderInfo.location);
    _subjectCtrl = TextEditingController(text: _letter.subjectLine);
    _salutationCtrl = TextEditingController(text: _letter.salutation);
    _openingCtrl = TextEditingController(text: _letter.openingParagraph);
    _bodyCtrl = TextEditingController();
    _highlightsCtrl = TextEditingController();
    _closingCtrl = TextEditingController(text: _letter.closingParagraph);
    _signOffCtrl = TextEditingController(text: _letter.signOff);

    WidgetsBinding.instance.addPostFrameCallback((_) => _initData());
  }

  @override
  void dispose() {
    _targetRoleCtrl.dispose();
    _companyCtrl.dispose();
    _hiringManagerCtrl.dispose();
    _jobDescCtrl.dispose();
    _titleCtrl.dispose();
    _senderNameCtrl.dispose();
    _senderTitleCtrl.dispose();
    _senderEmailCtrl.dispose();
    _senderPhoneCtrl.dispose();
    _senderLocCtrl.dispose();
    _subjectCtrl.dispose();
    _salutationCtrl.dispose();
    _openingCtrl.dispose();
    _bodyCtrl.dispose();
    _highlightsCtrl.dispose();
    _closingCtrl.dispose();
    _signOffCtrl.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) return;
    final user = auth.user;
    if (user != null && _senderNameCtrl.text.trim().isEmpty) {
      _senderNameCtrl.text = user.name;
      _senderEmailCtrl.text = user.email;
      _syncLetterFromControllers();
    }
    await Future.wait([_loadResumes(), _loadSavedLetters()]);
  }

  Future<void> _loadResumes() async {
    try {
      final list = await context.read<AuthProvider>().apiService.getResumes();
      if (!mounted) return;
      setState(() {
        _resumes = list;
        if (_selectedResumeId == null && list.isNotEmpty) {
          _selectedResumeId = list.first.id;
        }
      });
    } catch (_) {}
  }

  Future<void> _loadSavedLetters() async {
    setState(() => _loadingSaved = true);
    try {
      final list =
          await context.read<AuthProvider>().apiService.getCoverLetters();
      if (!mounted) return;
      setState(() => _savedLetters = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingSaved = false);
    }
  }

  void _populateControllersFromLetter(CoverLetterModel m) {
    _letter = m;
    _targetRoleCtrl.text = m.targetRole;
    _companyCtrl.text = m.companyName;
    _hiringManagerCtrl.text = m.hiringManager;
    _titleCtrl.text = m.title;
    _senderNameCtrl.text = m.senderInfo.fullName;
    _senderTitleCtrl.text = m.senderInfo.title;
    _senderEmailCtrl.text = m.senderInfo.email;
    _senderPhoneCtrl.text = m.senderInfo.phone;
    _senderLocCtrl.text = m.senderInfo.location;
    _subjectCtrl.text = m.subjectLine;
    _salutationCtrl.text = m.salutation;
    _openingCtrl.text = m.openingParagraph;
    _bodyCtrl.text = m.bodyParagraphs.join('\n\n');
    _highlightsCtrl.text = m.keyHighlights.join('\n');
    _closingCtrl.text = m.closingParagraph;
    _signOffCtrl.text = m.signOff;
  }

  CoverLetterModel _syncLetterFromControllers() {
    final bodies = _bodyCtrl.text
        .split(RegExp(r'\n\s*\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final highlights = _highlightsCtrl.text
        .split('\n')
        .map((e) => e.replaceFirst(RegExp(r'^[•\-*]\s*'), '').trim())
        .where((e) => e.isNotEmpty)
        .toList();

    _letter = _letter.copyWith(
      title: _titleCtrl.text.trim().isEmpty
          ? '${_companyCtrl.text.trim().isEmpty ? 'Tailored' : _companyCtrl.text.trim()} Cover Letter'
          : _titleCtrl.text.trim(),
      targetRole: _targetRoleCtrl.text.trim(),
      companyName: _companyCtrl.text.trim(),
      hiringManager: _hiringManagerCtrl.text.trim().isEmpty
          ? 'Hiring Manager'
          : _hiringManagerCtrl.text.trim(),
      sourceResumeId: _selectedResumeId,
      senderInfo: _letter.senderInfo.copyWith(
        fullName: _senderNameCtrl.text.trim(),
        title: _senderTitleCtrl.text.trim(),
        email: _senderEmailCtrl.text.trim(),
        phone: _senderPhoneCtrl.text.trim(),
        location: _senderLocCtrl.text.trim(),
      ),
      recipientInfo: _letter.recipientInfo.copyWith(
        name: _hiringManagerCtrl.text.trim(),
        company: _companyCtrl.text.trim(),
      ),
      subjectLine: _subjectCtrl.text.trim(),
      salutation: _salutationCtrl.text.trim(),
      openingParagraph: _openingCtrl.text.trim(),
      bodyParagraphs: bodies,
      keyHighlights: highlights,
      closingParagraph: _closingCtrl.text.trim(),
      signOff: _signOffCtrl.text.trim(),
    );
    return _letter;
  }

  Future<void> _pickResumeFile() async {
    try {
      final parsed = await DocumentParserService().pickAndExtractResume();
      if (parsed == null || !mounted) return;
      setState(() {
        _uploadedResumeText = parsed.extractedText;
        _uploadedFileName = parsed.fileName;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Extracted text from ${parsed.fileName}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _generateLetter() async {
    final role = _targetRoleCtrl.text.trim();
    final company = _companyCtrl.text.trim();
    if (role.isEmpty || company.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter both Target Role and Company Name.'),
        ),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    if (auth.weeklyQuota.isCoverLetterLimitReached) {
      showWeeklyLimitModal(
        context: context,
        limitType: 'coverLetter',
        quota: auth.weeklyQuota,
      );
      return;
    }

    setState(() => _generating = true);
    try {
      final res = await auth.apiService.generateCoverLetter(
        resumeText: _uploadedResumeText.isNotEmpty ? _uploadedResumeText : null,
        resumeId: _uploadedResumeText.isEmpty ? _selectedResumeId : null,
        targetRole: role,
        companyName: company,
        hiringManager: _hiringManagerCtrl.text,
        jobDescription: _jobDescCtrl.text,
        tone: _letter.tone,
        selectedTemplate: _letter.selectedTemplate,
        accentColor: _letter.accentColor,
        jobId: _letter.jobId ?? widget.initialJobId,
      );
      if (res.quota != null) auth.updateQuota(res.quota);
      if (!mounted) return;
      setState(() {
        _populateControllersFromLetter(res.coverLetter);
        _activeTab = 1;
      });
      _loadSavedLetters();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI cover letter generated!')),
      );
    } on ApiException catch (e) {
      if (e.quota != null) auth.updateQuota(e.quota);
      if (!mounted) return;
      if (e.isWeeklyLimitReached) {
        showWeeklyLimitModal(
          context: context,
          limitType: e.limitType ?? 'coverLetter',
          quota: e.quota ?? auth.weeklyQuota,
        );
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _saveLetter() async {
    final current = _syncLetterFromControllers();
    setState(() => _saving = true);
    try {
      final api = context.read<AuthProvider>().apiService;
      final saved = current.id != null && current.id!.isNotEmpty
          ? await api.updateCoverLetter(current.id!, current)
          : await api.createCoverLetter(current);
      if (!mounted) return;
      setState(() => _populateControllersFromLetter(saved));
      _loadSavedLetters();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cover letter saved!')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _exportPdf() async {
    final current = _syncLetterFromControllers();
    setState(() => _exporting = true);
    try {
      await CoverLetterPdfService.generateAndSharePdf(current);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _copyPlainText() async {
    final text = _syncLetterFromControllers().toPlainText();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cover letter copied as plain text.')),
    );
  }

  Future<void> _deleteLetter(CoverLetterModel letter) async {
    if (letter.id == null) return;
    try {
      await context.read<AuthProvider>().apiService.deleteCoverLetter(letter.id!);
      if (!mounted) return;
      setState(() => _savedLetters.removeWhere((l) => l.id == letter.id));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final quota = context.watch<AuthProvider>().weeklyQuota;

    return Scaffold(
      backgroundColor: AppColors.space950,
      appBar: const ResumindAppBar(
        currentRoute: '/cover-letter',
        showBackButton: true,
      ),
      endDrawer: const ResumindDrawer(currentRoute: '/cover-letter'),
      bottomNavigationBar:
          const ResumindBottomNav(currentRoute: '/cover-letter'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        children: [
          // Header Card
          GlassPanel(
            fillColor: AppColors.space850,
            padding: const EdgeInsets.all(16),
            borderRadius: 20,
            glowColor: AppColors.electric600,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.electric600.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: AppColors.electric400.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Icon(
                        LucideIcons.feather,
                        size: 20,
                        color: AppColors.electric400,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'AI Cover Letter Studio',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${quota.coverLettersRemaining}/${quota.coverLettersLimit} generations left this week',
                            style: TextStyle(
                              color: quota.isCoverLetterLimitReached
                                  ? AppColors.amber400
                                  : AppColors.slate400,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ColorPickerTriggerButton(
                      currentHex: _letter.accentColor,
                      height: 36,
                      onColorSelected: (hex) => setState(
                        () => _letter = _letter.copyWith(accentColor: hex),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _StudioTabBtn(
                        label: 'Generate & Edit',
                        active: _activeTab == 0,
                        onTap: () => setState(() => _activeTab = 0),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _StudioTabBtn(
                        label: 'Live A4 Preview',
                        active: _activeTab == 1,
                        onTap: () {
                          _syncLetterFromControllers();
                          setState(() => _activeTab = 1);
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _StudioTabBtn(
                        label: 'Saved (${_savedLetters.length})',
                        active: _activeTab == 2,
                        onTap: () {
                          setState(() => _activeTab = 2);
                          _loadSavedLetters();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (_activeTab == 0) _buildEditorTab(),
          if (_activeTab == 1) _buildPreviewTab(),
          if (_activeTab == 2) _buildSavedTab(),
        ],
      ),
    );
  }

  Widget _buildEditorTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Source & AI Target Inputs
        GlassPanel(
          fillColor: AppColors.space850,
          padding: const EdgeInsets.all(16),
          borderRadius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '1. Source Resume & Target Opportunity',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              if (_resumes.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: _selectedResumeId,
                  dropdownColor: AppColors.space900,
                  isExpanded: true,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'Use Saved Resume',
                  ),
                  items: _resumes
                      .where((r) => r.id != null)
                      .map(
                        (r) => DropdownMenuItem(
                          value: r.id,
                          child: Text(r.title, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() {
                    _selectedResumeId = v;
                    _uploadedResumeText = '';
                    _uploadedFileName = null;
                  }),
                ),
                const SizedBox(height: 10),
              ],
              SecondaryGlassBtn(
                icon: LucideIcons.uploadCloud,
                label: _uploadedFileName == null
                    ? 'Or Pick PDF / DOCX / TXT File'
                    : 'Loaded: $_uploadedFileName',
                height: 44,
                fullWidth: true,
                onPressed: _pickResumeFile,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _targetRoleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Target Role *',
                        hintText: 'Senior Flutter Engineer',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _companyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Company Name *',
                        hintText: 'Stripe',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _hiringManagerCtrl,
                decoration: const InputDecoration(
                  labelText: 'Hiring Manager',
                  hintText: 'Hiring Manager',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _jobDescCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Job Description (optional)',
                  hintText:
                      'Paste key responsibilities or requirements to tailor highlights...',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Tone',
                style: TextStyle(
                  color: AppColors.slate300,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _tones.map((t) {
                  final active = _letter.tone == t.$1;
                  return ChoiceChip(
                    label: Text(t.$2),
                    selected: active,
                    onSelected: (_) => setState(
                      () => _letter = _letter.copyWith(tone: t.$1),
                    ),
                    selectedColor: AppColors.electric600,
                    backgroundColor: AppColors.space900,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : AppColors.slate300,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              const Text(
                'A4 Letter Template',
                style: TextStyle(
                  color: AppColors.slate300,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _templates.map((tpl) {
                  final active = _letter.selectedTemplate == tpl.$1;
                  return ChoiceChip(
                    label: Text(tpl.$2),
                    selected: active,
                    onSelected: (_) => setState(
                      () =>
                          _letter = _letter.copyWith(selectedTemplate: tpl.$1),
                    ),
                    selectedColor: AppColors.electric600,
                    backgroundColor: AppColors.space900,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : AppColors.slate300,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Btn3D(
                fullWidth: true,
                height: 48,
                isLoading: _generating,
                onPressed: _generateLetter,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(LucideIcons.sparkles, size: 17),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Generate AI Cover Letter',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Editable Letter Content
        GlassPanel(
          fillColor: AppColors.space850,
          padding: const EdgeInsets.all(16),
          borderRadius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '2. Letter Content Editor',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Document Title'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _senderNameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Your Full Name'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _senderTitleCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Your Headline'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _senderEmailCtrl,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _senderPhoneCtrl,
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _senderLocCtrl,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _subjectCtrl,
                decoration: const InputDecoration(labelText: 'Subject Line'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _salutationCtrl,
                decoration: const InputDecoration(labelText: 'Salutation'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _openingCtrl,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Opening Paragraph'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bodyCtrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Body Paragraphs (blank line separates paragraphs)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _highlightsCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Key Highlights (one per line)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _closingCtrl,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Closing Paragraph'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _signOffCtrl,
                decoration: const InputDecoration(labelText: 'Sign-off'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppCardActionButton(
                      icon: LucideIcons.save,
                      label: 'Save Letter',
                      primary: true,
                      isLoading: _saving,
                      onPressed: _saveLetter,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppCardActionButton(
                      icon: LucideIcons.download,
                      label: 'Export PDF',
                      isLoading: _exporting,
                      onPressed: _exportPdf,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewTab() {
    final current = _syncLetterFromControllers();
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: AppCardActionButton(
                icon: LucideIcons.save,
                label: 'Save',
                primary: true,
                isLoading: _saving,
                onPressed: _saveLetter,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AppCardActionButton(
                icon: LucideIcons.download,
                label: 'Export PDF',
                isLoading: _exporting,
                onPressed: _exportPdf,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AppCardActionButton(
                icon: LucideIcons.copy,
                label: 'Copy Text',
                onPressed: _copyPlainText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        CoverLetterA4Preview(letter: current),
      ],
    );
  }

  Widget _buildSavedTab() {
    if (_loadingSaved) {
      return const Padding(
        padding: EdgeInsets.all(36),
        child: Center(
          child: ResumindLoader(size: 52, label: 'Loading saved letters...'),
        ),
      );
    }
    if (_savedLetters.isEmpty) {
      return AppEmptyStateCard(
        icon: LucideIcons.feather,
        title: 'No Saved Cover Letters Yet',
        subtitle:
            'Generate a tailored cover letter from your resume and save it here.',
        actionLabel: 'Create Cover Letter',
        onAction: () => setState(() => _activeTab = 0),
      );
    }
    return Column(
      children: _savedLetters.map((l) {
        final accent = parseHexColor(l.accentColor);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassPanel(
            fillColor: AppColors.space850,
            padding: const EdgeInsets.all(15),
            borderRadius: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 38,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${l.targetRole} • ${l.companyName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.slate300,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppCardActionButton(
                        icon: LucideIcons.pencil,
                        label: 'Open & Edit',
                        primary: true,
                        onPressed: () {
                          setState(() {
                            _populateControllersFromLetter(l);
                            _activeTab = 1;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppCardActionButton(
                        icon: LucideIcons.download,
                        label: 'PDF',
                        onPressed: () =>
                            CoverLetterPdfService.generateAndSharePdf(l),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AppSquareIconButton(
                      icon: LucideIcons.trash2,
                      color: AppColors.rose400,
                      onPressed: () => _deleteLetter(l),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _StudioTabBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _StudioTabBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 38,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [AppColors.electric500, AppColors.electric600],
                )
              : null,
          color: active ? null : AppColors.space900,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? Colors.white.withValues(alpha: 0.25)
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active ? Colors.white : AppColors.slate300,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
