class ScoreCategory {
  final int score;
  final int max;
  final String explanation;

  const ScoreCategory({
    required this.score,
    required this.max,
    required this.explanation,
  });

  double get ratio => max > 0 ? (score / max).clamp(0.0, 1.0) : 0.0;

  factory ScoreCategory.fromJson(Map<String, dynamic>? json, int defaultMax) {
    if (json == null) {
      return ScoreCategory(score: 0, max: defaultMax, explanation: '');
    }
    return ScoreCategory(
      score: _asInt(json['score'], 0),
      max: _asInt(json['max'], defaultMax),
      explanation: (json['explanation'] ?? '').toString(),
    );
  }
}

class ScoreBreakdown {
  final ScoreCategory contentRelevance;
  final ScoreCategory impactClarity;
  final ScoreCategory skillsAlignment;
  final ScoreCategory structureReadability;
  final ScoreCategory completenessConsistency;
  final ScoreCategory languageGrammar;

  const ScoreBreakdown({
    required this.contentRelevance,
    required this.impactClarity,
    required this.skillsAlignment,
    required this.structureReadability,
    required this.completenessConsistency,
    required this.languageGrammar,
  });

  factory ScoreBreakdown.fromJson(Map<String, dynamic>? json) {
    return ScoreBreakdown(
      contentRelevance: ScoreCategory.fromJson(
        json?['contentRelevance'] as Map<String, dynamic>?,
        25,
      ),
      impactClarity: ScoreCategory.fromJson(
        json?['impactClarity'] as Map<String, dynamic>?,
        20,
      ),
      skillsAlignment: ScoreCategory.fromJson(
        json?['skillsAlignment'] as Map<String, dynamic>?,
        20,
      ),
      structureReadability: ScoreCategory.fromJson(
        json?['structureReadability'] as Map<String, dynamic>?,
        15,
      ),
      completenessConsistency: ScoreCategory.fromJson(
        json?['completenessConsistency'] as Map<String, dynamic>?,
        10,
      ),
      languageGrammar: ScoreCategory.fromJson(
        json?['languageGrammar'] as Map<String, dynamic>?,
        10,
      ),
    );
  }

  List<({String label, ScoreCategory category})> get entries => [
        (label: 'Content & Relevance', category: contentRelevance),
        (label: 'Impact & Clarity', category: impactClarity),
        (label: 'Skills & Job Alignment', category: skillsAlignment),
        (label: 'Structure & Readability', category: structureReadability),
        (label: 'Completeness & Consistency', category: completenessConsistency),
        (label: 'Language & Grammar', category: languageGrammar),
      ];
}

class AnalysisStrength {
  final String title;
  final String evidence;

  const AnalysisStrength({required this.title, required this.evidence});

  factory AnalysisStrength.fromJson(Map<String, dynamic> json) {
    return AnalysisStrength(
      title: (json['title'] ?? '').toString(),
      evidence: (json['evidence'] ?? '').toString(),
    );
  }
}

class AnalysisIssue {
  final String severity; // critical, warning, suggestion / tip
  final String section;
  final String issue;
  final String recommendation;

  const AnalysisIssue({
    required this.severity,
    required this.section,
    required this.issue,
    required this.recommendation,
  });

  String get normalizedSeverity {
    final s = severity.toLowerCase().trim();
    if (s == 'critical' || s == 'high') return 'critical';
    if (s == 'warning' || s == 'medium' || s == 'moderate') return 'warning';
    return 'tip';
  }

  factory AnalysisIssue.fromJson(Map<String, dynamic> json) {
    return AnalysisIssue(
      severity: (json['severity'] ?? 'tip').toString(),
      section: (json['section'] ?? 'General').toString(),
      issue: (json['issue'] ?? '').toString(),
      recommendation: (json['recommendation'] ?? '').toString(),
    );
  }
}

class KeywordGap {
  final String keyword;
  final String context;
  final String recommendation;

  const KeywordGap({
    required this.keyword,
    required this.context,
    required this.recommendation,
  });

  factory KeywordGap.fromJson(Map<String, dynamic> json) {
    return KeywordGap(
      keyword: (json['keyword'] ?? '').toString(),
      context: (json['context'] ?? '').toString(),
      recommendation: (json['recommendation'] ?? '').toString(),
    );
  }
}

class RewriteSuggestion {
  final String section;
  final String original;
  final String suggested;
  final String reason;

  const RewriteSuggestion({
    required this.section,
    required this.original,
    required this.suggested,
    required this.reason,
  });

  factory RewriteSuggestion.fromJson(Map<String, dynamic> json) {
    return RewriteSuggestion(
      section: (json['section'] ?? 'Experience').toString(),
      original: (json['original'] ?? '').toString(),
      suggested: (json['suggested'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
    );
  }
}

class AnalysisResult {
  final String? id;
  final String resumeTitle;
  final String targetRole;
  final int overallScore;
  final ScoreBreakdown scoreBreakdown;
  final List<AnalysisStrength> strengths;
  final List<AnalysisIssue> issues;
  final List<KeywordGap> keywordGaps;
  final List<RewriteSuggestion> rewriteSuggestions;
  final String disclaimer;
  final String? createdAt;

  const AnalysisResult({
    this.id,
    this.resumeTitle = 'Analyzed Resume',
    this.targetRole = '',
    required this.overallScore,
    required this.scoreBreakdown,
    this.strengths = const [],
    this.issues = const [],
    this.keywordGaps = const [],
    this.rewriteSuggestions = const [],
    this.disclaimer = '',
    this.createdAt,
  });

  String get gradeLabel {
    if (overallScore >= 85) return 'A — ATS Ready';
    if (overallScore >= 75) return 'B+ — Strong Candidate';
    if (overallScore >= 60) return 'B — Competitive';
    return 'C — Needs Polish';
  }

  factory AnalysisResult.fromJson(
    Map<String, dynamic> json, {
    String? fallbackId,
    String? fallbackTitle,
    String? fallbackRole,
  }) {
    final nested = json['analysis'] is Map<String, dynamic>
        ? json['analysis'] as Map<String, dynamic>
        : json;

    final rawStrengths = nested['strengths'] ?? json['strengths'];
    final rawIssues = nested['issues'] ?? json['issues'];
    final rawGaps = nested['keywordGaps'] ?? json['keywordGaps'];
    final rawRewrites = nested['rewriteSuggestions'] ?? json['rewriteSuggestions'];
    final rawBreakdown = (nested['scoreBreakdown'] ?? json['scoreBreakdown']) as Map<String, dynamic>?;

    return AnalysisResult(
      id: (json['_id'] ?? json['analysisId'] ?? json['id'] ?? fallbackId)?.toString(),
      resumeTitle: (json['resumeTitle'] ?? fallbackTitle ?? 'Resume Evaluation').toString(),
      targetRole: (json['targetRole'] ?? fallbackRole ?? '').toString(),
      overallScore: _asInt(nested['overallScore'] ?? json['overallScore'], 0),
      scoreBreakdown: ScoreBreakdown.fromJson(rawBreakdown),
      strengths: rawStrengths is List
          ? rawStrengths.whereType<Map<String, dynamic>>().map(AnalysisStrength.fromJson).toList()
          : const [],
      issues: rawIssues is List
          ? rawIssues.whereType<Map<String, dynamic>>().map(AnalysisIssue.fromJson).toList()
          : const [],
      keywordGaps: rawGaps is List
          ? rawGaps.whereType<Map<String, dynamic>>().map(KeywordGap.fromJson).toList()
          : const [],
      rewriteSuggestions: rawRewrites is List
          ? rawRewrites.whereType<Map<String, dynamic>>().map(RewriteSuggestion.fromJson).toList()
          : const [],
      disclaimer: (nested['disclaimer'] ?? json['disclaimer'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? nested['createdAt'])?.toString(),
    );
  }
}

class BulletRewriteProposal {
  final String company;
  final String role;
  final String original;
  final String improved;
  final String metricAddedOrActionVerb;

  const BulletRewriteProposal({
    required this.company,
    required this.role,
    required this.original,
    required this.improved,
    required this.metricAddedOrActionVerb,
  });

  factory BulletRewriteProposal.fromJson(Map<String, dynamic> json) {
    return BulletRewriteProposal(
      company: (json['company'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      original: (json['original'] ?? '').toString(),
      improved: (json['improved'] ?? '').toString(),
      metricAddedOrActionVerb: (json['metricAddedOrActionVerb'] ?? '').toString(),
    );
  }
}

class AiImprovementProposal {
  final String proposedSummary;
  final List<BulletRewriteProposal> proposedBullets;
  final List<String> targetedQuestions;

  const AiImprovementProposal({
    this.proposedSummary = '',
    this.proposedBullets = const [],
    this.targetedQuestions = const [],
  });

  factory AiImprovementProposal.fromJson(Map<String, dynamic> json) {
    final bulletsRaw = json['proposedBullets'];
    final questionsRaw = json['targetedQuestions'];

    return AiImprovementProposal(
      proposedSummary: (json['proposedSummary'] ?? '').toString(),
      proposedBullets: bulletsRaw is List
          ? bulletsRaw.whereType<Map<String, dynamic>>().map(BulletRewriteProposal.fromJson).toList()
          : const [],
      targetedQuestions: questionsRaw is List
          ? questionsRaw.map((e) => e.toString()).where((s) => s.trim().isNotEmpty).toList()
          : const [],
    );
  }
}

int _asInt(dynamic val, int fallback) {
  if (val is int) return val;
  if (val is num) return val.round();
  if (val is String) return int.tryParse(val) ?? fallback;
  return fallback;
}
