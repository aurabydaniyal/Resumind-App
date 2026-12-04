/// Client-side safeguard decoding HTML entities and stripping markup tags
/// so job cards and detail sheets always display crisp plain text.
String toPlainText(String raw) {
  if (raw.isEmpty) return '';

  String decodeEntities(String input) {
    var s = input
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&#160;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&rsquo;', "'")
        .replaceAll('&lsquo;', "'")
        .replaceAll('&rdquo;', '"')
        .replaceAll('&ldquo;', '"')
        .replaceAll('&mdash;', '—')
        .replaceAll('&ndash;', '–')
        .replaceAll('&bull;', '•')
        .replaceAll('&hellip;', '...');

    // Numeric decimal entities &#123;
    s = s.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final code = int.tryParse(m.group(1) ?? '');
      if (code == null || code <= 0 || code > 0x10FFFF) return '';
      return String.fromCharCode(code);
    });

    // Numeric hex entities &#x1F;
    s = s.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
      final code = int.tryParse(m.group(1) ?? '', radix: 16);
      if (code == null || code <= 0 || code > 0x10FFFF) return '';
      return String.fromCharCode(code);
    });

    return s;
  }

  String stripTags(String input) {
    return input
        .replaceAll(
          RegExp(r'<\s*(script|style)[^>]*>[\s\S]*?<\s*/\s*\1\s*>',
              caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'<\s*br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(
          RegExp(r'</\s*(p|div|section|article|h[1-6]|tr)\s*>',
              caseSensitive: false),
          '\n\n',
        )
        .replaceAll(RegExp(r'<\s*li[^>]*>', caseSensitive: false), '\n• ')
        .replaceAll(RegExp(r'</\s*li\s*>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<[^>]*>'), '');
  }

  // Decode twice + strip twice to catch double-escaped HTML like &lt;p&gt;...
  var text = decodeEntities(raw);
  text = stripTags(text);
  text = decodeEntities(text);
  text = stripTags(text);

  text = text
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n[ \t]+'), '\n')
      .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
  return text;
}

class MatchCategoryScore {
  final String key;
  final String label;
  final int weight;
  final num score;
  final num ratio;
  final String status; // Supported | Partially Supported | Not Evidenced | Not Applicable
  final String explanation;

  const MatchCategoryScore({
    required this.key,
    required this.label,
    required this.weight,
    required this.score,
    required this.ratio,
    required this.status,
    required this.explanation,
  });

  factory MatchCategoryScore.fromJson(
    String key,
    String label,
    Map<String, dynamic>? json, {
    int defaultWeight = 0,
  }) {
    if (json == null) {
      return MatchCategoryScore(
        key: key,
        label: label,
        weight: defaultWeight,
        score: 0,
        ratio: 0,
        status: 'Not Evidenced',
        explanation: '',
      );
    }
    final weight = _toInt(json['weight'], defaultWeight);
    final score = _toNum(json['score'], 0);
    final ratio = json['ratio'] != null
        ? _toNum(json['ratio'], 0)
        : (weight > 0 ? (score / weight).clamp(0.0, 1.0) : 0);
    return MatchCategoryScore(
      key: key,
      label: label,
      weight: weight,
      score: score,
      ratio: ratio,
      status: (json['status'] ?? 'Not Evidenced').toString(),
      explanation: toPlainText((json['explanation'] ?? '').toString()),
    );
  }

  static int _toInt(dynamic v, int fallback) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? fallback;
  }

  static num _toNum(dynamic v, num fallback) {
    if (v is num) return v;
    return num.tryParse(v?.toString() ?? '') ?? fallback;
  }
}

class JobMatchResult {
  final int overallMatchScore;
  final List<MatchCategoryScore> breakdown;
  final List<String> matchedSkills;
  final List<String> missingSkills;
  final List<String> strengths;
  final List<String> gaps;
  final List<String> recommendations;
  final String summary;

  const JobMatchResult({
    this.overallMatchScore = 0,
    this.breakdown = const [],
    this.matchedSkills = const [],
    this.missingSkills = const [],
    this.strengths = const [],
    this.gaps = const [],
    this.recommendations = const [],
    this.summary = '',
  });

  factory JobMatchResult.fromJson(Map<String, dynamic> json) {
    final bd = (json['breakdown'] as Map<String, dynamic>?) ?? {};
    final defs = [
      ('requiredSkills', 'Required Skills', 35),
      ('experienceResponsibilities', 'Experience & Responsibilities', 25),
      ('jobTitleAlignment', 'Job Title Alignment', 15),
      ('educationCertifications', 'Education & Certifications', 10),
      ('preferredSkills', 'Preferred Skills', 10),
      ('locationWorkMode', 'Location & Work Mode', 5),
    ];

    final items = defs.map((d) {
      final raw = bd[d.$1] is Map<String, dynamic>
          ? bd[d.$1] as Map<String, dynamic>
          : null;
      return MatchCategoryScore.fromJson(
        d.$1,
        d.$2,
        raw,
        defaultWeight: d.$3,
      );
    }).toList();

    final scoreRaw = json['overallMatchScore'] ?? json['score'] ?? 0;
    final score = scoreRaw is num
        ? scoreRaw.round().clamp(0, 100)
        : (int.tryParse(scoreRaw.toString()) ?? 0).clamp(0, 100);

    return JobMatchResult(
      overallMatchScore: score,
      breakdown: items,
      matchedSkills: _toStringList(json['matchedSkills']),
      missingSkills: _toStringList(json['missingSkills']),
      strengths: _toStringList(json['strengths']),
      gaps: _toStringList(json['gaps']),
      recommendations: _toStringList(json['recommendations']),
      summary: toPlainText((json['summary'] ?? '').toString()),
    );
  }

  static List<String> _toStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((e) {
          if (e is Map) {
            return toPlainText(
              (e['title'] ?? e['label'] ?? e['text'] ?? e['name'] ?? '')
                  .toString(),
            );
          }
          return toPlainText(e.toString());
        })
        .where((s) => s.isNotEmpty)
        .toList();
  }
}

class JobModel {
  final String id;
  final String provider;
  final String sourceJobId;
  final String title;
  final String company;
  final String location;
  final String country;
  final bool isRemote;
  final String workplaceType;
  final String employmentType;
  final String seniority;
  final String descriptionText;
  final List<String> requiredSkills;
  final List<String> preferredSkills;
  final num? salaryMin;
  final num? salaryMax;
  final String salaryCurrency;
  final String salaryInterval;
  final String applicationUrl;
  final String sourceListingUrl;
  final String? postedAt;
  final String attributionText;
  final bool isSaved;
  final JobMatchResult? matchResult;

  const JobModel({
    required this.id,
    this.provider = '',
    this.sourceJobId = '',
    required this.title,
    required this.company,
    this.location = '',
    this.country = '',
    this.isRemote = false,
    this.workplaceType = 'onsite',
    this.employmentType = '',
    this.seniority = '',
    this.descriptionText = '',
    this.requiredSkills = const [],
    this.preferredSkills = const [],
    this.salaryMin,
    this.salaryMax,
    this.salaryCurrency = 'USD',
    this.salaryInterval = '',
    this.applicationUrl = '',
    this.sourceListingUrl = '',
    this.postedAt,
    this.attributionText = '',
    this.isSaved = false,
    this.matchResult,
  });

  String get workplaceLabel {
    switch (workplaceType.toLowerCase()) {
      case 'remote':
        return 'Remote';
      case 'hybrid':
        return 'Hybrid';
      case 'onsite':
        return isRemote ? 'Remote' : 'On-site';
      default:
        return isRemote ? 'Remote' : 'On-site';
    }
  }

  String get providerLabel {
    if (attributionText.trim().isNotEmpty) return attributionText.trim();
    if (provider.trim().isEmpty) return 'Live Feed';
    return provider[0].toUpperCase() + provider.substring(1);
  }

  String? get formattedSalary {
    if (salaryMin == null && salaryMax == null) return null;
    String fmt(num n) {
      if (n >= 1000) {
        final k = n / 1000;
        return k == k.roundToDouble() ? '${k.round()}k' : '${k.toStringAsFixed(1)}k';
      }
      return '$n';
    }

    final curr = salaryCurrency.isEmpty ? 'USD' : salaryCurrency;
    final range = (salaryMin != null && salaryMax != null)
        ? '${fmt(salaryMin!)}–${fmt(salaryMax!)}'
        : fmt((salaryMin ?? salaryMax)!);
    final interval = salaryInterval.isNotEmpty ? '/$salaryInterval' : '';
    return '$curr $range$interval';
  }

  JobModel copyWith({
    bool? isSaved,
    JobMatchResult? matchResult,
  }) {
    return JobModel(
      id: id,
      provider: provider,
      sourceJobId: sourceJobId,
      title: title,
      company: company,
      location: location,
      country: country,
      isRemote: isRemote,
      workplaceType: workplaceType,
      employmentType: employmentType,
      seniority: seniority,
      descriptionText: descriptionText,
      requiredSkills: requiredSkills,
      preferredSkills: preferredSkills,
      salaryMin: salaryMin,
      salaryMax: salaryMax,
      salaryCurrency: salaryCurrency,
      salaryInterval: salaryInterval,
      applicationUrl: applicationUrl,
      sourceListingUrl: sourceListingUrl,
      postedAt: postedAt,
      attributionText: attributionText,
      isSaved: isSaved ?? this.isSaved,
      matchResult: matchResult ?? this.matchResult,
    );
  }

  factory JobModel.fromJson(Map<String, dynamic> json) {
    final rawDesc = (json['descriptionText'] ??
            json['description'] ??
            json['summary'] ??
            '')
        .toString();

    return JobModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      provider: (json['provider'] ?? '').toString(),
      sourceJobId: (json['sourceJobId'] ?? '').toString(),
      title: toPlainText((json['title'] ?? 'Untitled Role').toString()),
      company: toPlainText((json['company'] ?? 'Unknown Company').toString()),
      location: toPlainText((json['location'] ?? '').toString()),
      country: (json['country'] ?? '').toString(),
      isRemote: json['isRemote'] == true,
      workplaceType: (json['workplaceType'] ?? (json['isRemote'] == true ? 'remote' : 'onsite')).toString(),
      employmentType: (json['employmentType'] ?? '').toString(),
      seniority: (json['seniority'] ?? '').toString(),
      descriptionText: toPlainText(rawDesc),
      requiredSkills: _toStringList(json['requiredSkills']),
      preferredSkills: _toStringList(json['preferredSkills']),
      salaryMin: _toNum(json['salaryMin']),
      salaryMax: _toNum(json['salaryMax']),
      salaryCurrency: (json['salaryCurrency'] ?? 'USD').toString(),
      salaryInterval: (json['salaryInterval'] ?? '').toString(),
      applicationUrl: (json['applicationUrl'] ?? json['url'] ?? '').toString(),
      sourceListingUrl: (json['sourceListingUrl'] ?? '').toString(),
      postedAt: json['postedAt']?.toString(),
      attributionText: toPlainText((json['attributionText'] ?? '').toString()),
      isSaved: json['isSaved'] == true,
      matchResult: json['matchResult'] is Map<String, dynamic>
          ? JobMatchResult.fromJson(json['matchResult'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'provider': provider,
        'sourceJobId': sourceJobId,
        'title': title,
        'company': company,
        'location': location,
        'country': country,
        'isRemote': isRemote,
        'workplaceType': workplaceType,
        'employmentType': employmentType,
        'seniority': seniority,
        'descriptionText': descriptionText,
        'requiredSkills': requiredSkills,
        'preferredSkills': preferredSkills,
        if (salaryMin != null) 'salaryMin': salaryMin,
        if (salaryMax != null) 'salaryMax': salaryMax,
        'salaryCurrency': salaryCurrency,
        'salaryInterval': salaryInterval,
        'applicationUrl': applicationUrl,
        'sourceListingUrl': sourceListingUrl,
        'postedAt': postedAt,
      };

  static List<String> _toStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((e) => toPlainText(e.toString()))
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static num? _toNum(dynamic v) {
    if (v == null) return null;
    if (v is num) return v;
    return num.tryParse(v.toString());
  }
}

class ProviderStatus {
  final String provider;
  final String label;
  final bool enabled;
  final bool healthy;
  final int count;
  final String message;

  const ProviderStatus({
    required this.provider,
    required this.label,
    this.enabled = true,
    this.healthy = true,
    this.count = 0,
    this.message = '',
  });

  factory ProviderStatus.fromJson(Map<String, dynamic> json) {
    final p = (json['provider'] ?? json['slug'] ?? '').toString();
    final lbl = (json['label'] ?? json['name'] ?? p).toString();
    return ProviderStatus(
      provider: p,
      label: lbl.isEmpty ? 'Provider' : lbl,
      enabled: json['enabled'] != false,
      healthy: json['healthy'] != false && json['ok'] != false,
      count: json['count'] is num ? (json['count'] as num).toInt() : 0,
      message: (json['message'] ?? json['status'] ?? '').toString(),
    );
  }
}

class JobBoardModel {
  final String id;
  final String companyName;
  final String provider; // greenhouse | lever | ashby
  final String boardIdentifier;
  final String careersPageUrl;
  final String region;
  final bool enabled;
  final String? createdAt;

  const JobBoardModel({
    required this.id,
    required this.companyName,
    required this.provider,
    required this.boardIdentifier,
    this.careersPageUrl = '',
    this.region = '',
    this.enabled = true,
    this.createdAt,
  });

  factory JobBoardModel.fromJson(Map<String, dynamic> json) {
    return JobBoardModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      companyName: (json['companyName'] ?? '').toString(),
      provider: (json['provider'] ?? 'greenhouse').toString(),
      boardIdentifier: (json['boardIdentifier'] ?? '').toString(),
      careersPageUrl: (json['careersPageUrl'] ?? '').toString(),
      region: (json['region'] ?? '').toString(),
      enabled: json['enabled'] != false,
      createdAt: json['createdAt']?.toString(),
    );
  }
}
