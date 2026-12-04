class WeeklyQuota {
  final int resumesLimit;
  final int resumesUsed;
  final int resumesRemaining;
  final int analysesLimit;
  final int analysesUsed;
  final int analysesRemaining;
  final int coverLettersLimit;
  final int coverLettersUsed;
  final int coverLettersRemaining;
  final int jobSearchesLimit;
  final int jobSearchesUsed;
  final int jobSearchesRemaining;
  final String? windowStart;
  final String? resetAt;

  const WeeklyQuota({
    this.resumesLimit = 10,
    this.resumesUsed = 0,
    this.resumesRemaining = 10,
    this.analysesLimit = 10,
    this.analysesUsed = 0,
    this.analysesRemaining = 10,
    this.coverLettersLimit = 10,
    this.coverLettersUsed = 0,
    this.coverLettersRemaining = 10,
    this.jobSearchesLimit = 50,
    this.jobSearchesUsed = 0,
    this.jobSearchesRemaining = 50,
    this.windowStart,
    this.resetAt,
  });

  bool get isResumeLimitReached => resumesRemaining <= 0;
  bool get isAnalysisLimitReached => analysesRemaining <= 0;
  bool get isCoverLetterLimitReached => coverLettersRemaining <= 0;
  bool get isJobSearchLimitReached => jobSearchesRemaining <= 0;
  bool get isAnyLimitReached =>
      isResumeLimitReached ||
      isAnalysisLimitReached ||
      isCoverLetterLimitReached ||
      isJobSearchLimitReached;

  DateTime? get resetDateTime {
    if (resetAt == null || resetAt!.isEmpty) return null;
    return DateTime.tryParse(resetAt!);
  }

  WeeklyQuota copyWith({
    int? resumesLimit,
    int? resumesUsed,
    int? resumesRemaining,
    int? analysesLimit,
    int? analysesUsed,
    int? analysesRemaining,
    int? coverLettersLimit,
    int? coverLettersUsed,
    int? coverLettersRemaining,
    int? jobSearchesLimit,
    int? jobSearchesUsed,
    int? jobSearchesRemaining,
    String? windowStart,
    String? resetAt,
  }) {
    return WeeklyQuota(
      resumesLimit: resumesLimit ?? this.resumesLimit,
      resumesUsed: resumesUsed ?? this.resumesUsed,
      resumesRemaining: resumesRemaining ?? this.resumesRemaining,
      analysesLimit: analysesLimit ?? this.analysesLimit,
      analysesUsed: analysesUsed ?? this.analysesUsed,
      analysesRemaining: analysesRemaining ?? this.analysesRemaining,
      coverLettersLimit: coverLettersLimit ?? this.coverLettersLimit,
      coverLettersUsed: coverLettersUsed ?? this.coverLettersUsed,
      coverLettersRemaining:
          coverLettersRemaining ?? this.coverLettersRemaining,
      jobSearchesLimit: jobSearchesLimit ?? this.jobSearchesLimit,
      jobSearchesUsed: jobSearchesUsed ?? this.jobSearchesUsed,
      jobSearchesRemaining: jobSearchesRemaining ?? this.jobSearchesRemaining,
      windowStart: windowStart ?? this.windowStart,
      resetAt: resetAt ?? this.resetAt,
    );
  }

  factory WeeklyQuota.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const WeeklyQuota();
    final rLimit = _toInt(json['resumesLimit'], 10);
    final rUsed = _toInt(json['resumesUsed'], 0);
    final rRem = json['resumesRemaining'] != null
        ? _toInt(json['resumesRemaining'], (rLimit - rUsed).clamp(0, rLimit))
        : (rLimit - rUsed).clamp(0, rLimit);

    final aLimit = _toInt(json['analysesLimit'], 10);
    final aUsed = _toInt(json['analysesUsed'], 0);
    final aRem = json['analysesRemaining'] != null
        ? _toInt(json['analysesRemaining'], (aLimit - aUsed).clamp(0, aLimit))
        : (aLimit - aUsed).clamp(0, aLimit);

    final cLimit = _toInt(json['coverLettersLimit'], 10);
    final cUsed = _toInt(json['coverLettersUsed'], 0);
    final cRem = json['coverLettersRemaining'] != null
        ? _toInt(
            json['coverLettersRemaining'],
            (cLimit - cUsed).clamp(0, cLimit),
          )
        : (cLimit - cUsed).clamp(0, cLimit);

    final jLimit = _toInt(json['jobSearchesLimit'], 50);
    final jUsed = _toInt(json['jobSearchesUsed'], 0);
    final jRem = json['jobSearchesRemaining'] != null
        ? _toInt(
            json['jobSearchesRemaining'],
            (jLimit - jUsed).clamp(0, jLimit),
          )
        : (jLimit - jUsed).clamp(0, jLimit);

    return WeeklyQuota(
      resumesLimit: rLimit,
      resumesUsed: rUsed,
      resumesRemaining: rRem,
      analysesLimit: aLimit,
      analysesUsed: aUsed,
      analysesRemaining: aRem,
      coverLettersLimit: cLimit,
      coverLettersUsed: cUsed,
      coverLettersRemaining: cRem,
      jobSearchesLimit: jLimit,
      jobSearchesUsed: jUsed,
      jobSearchesRemaining: jRem,
      windowStart: json['windowStart']?.toString(),
      resetAt: json['resetAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'resumesLimit': resumesLimit,
        'resumesUsed': resumesUsed,
        'resumesRemaining': resumesRemaining,
        'analysesLimit': analysesLimit,
        'analysesUsed': analysesUsed,
        'analysesRemaining': analysesRemaining,
        'coverLettersLimit': coverLettersLimit,
        'coverLettersUsed': coverLettersUsed,
        'coverLettersRemaining': coverLettersRemaining,
        'jobSearchesLimit': jobSearchesLimit,
        'jobSearchesUsed': jobSearchesUsed,
        'jobSearchesRemaining': jobSearchesRemaining,
        'windowStart': windowStart,
        'resetAt': resetAt,
      };

  static int _toInt(dynamic val, int fallback) {
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val) ?? fallback;
    return fallback;
  }
}

class UserProfile {
  final String headline;
  final String location;
  final String bio;
  final String linkedin;
  final String github;
  final String website;

  const UserProfile({
    this.headline = '',
    this.location = '',
    this.bio = '',
    this.linkedin = '',
    this.github = '',
    this.website = '',
  });

  UserProfile copyWith({
    String? headline,
    String? location,
    String? bio,
    String? linkedin,
    String? github,
    String? website,
  }) {
    return UserProfile(
      headline: headline ?? this.headline,
      location: location ?? this.location,
      bio: bio ?? this.bio,
      linkedin: linkedin ?? this.linkedin,
      github: github ?? this.github,
      website: website ?? this.website,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UserProfile();
    return UserProfile(
      headline: (json['headline'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      bio: (json['bio'] ?? '').toString(),
      linkedin: (json['linkedin'] ?? '').toString(),
      github: (json['github'] ?? '').toString(),
      website: (json['website'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'headline': headline,
        'location': location,
        'bio': bio,
        'linkedin': linkedin,
        'github': github,
        'website': website,
      };
}

class JobPreferences {
  final List<String> targetRoles;
  final List<String> workplaceTypes;
  final List<String> locations;
  final num? minSalary;
  final String currency;
  final bool onboardingCompleted;

  const JobPreferences({
    this.targetRoles = const [],
    this.workplaceTypes = const [],
    this.locations = const [],
    this.minSalary,
    this.currency = 'USD',
    this.onboardingCompleted = false,
  });

  JobPreferences copyWith({
    List<String>? targetRoles,
    List<String>? workplaceTypes,
    List<String>? locations,
    num? minSalary,
    bool clearMinSalary = false,
    String? currency,
    bool? onboardingCompleted,
  }) {
    return JobPreferences(
      targetRoles: targetRoles ?? this.targetRoles,
      workplaceTypes: workplaceTypes ?? this.workplaceTypes,
      locations: locations ?? this.locations,
      minSalary: clearMinSalary ? null : (minSalary ?? this.minSalary),
      currency: currency ?? this.currency,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  factory JobPreferences.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const JobPreferences();
    return JobPreferences(
      targetRoles: _toStringList(json['targetRoles']),
      workplaceTypes: _toStringList(json['workplaceTypes']),
      locations: _toStringList(json['locations']),
      minSalary: json['minSalary'] is num
          ? json['minSalary'] as num
          : num.tryParse(json['minSalary']?.toString() ?? ''),
      currency: (json['currency'] ?? 'USD').toString().isEmpty
          ? 'USD'
          : (json['currency'] ?? 'USD').toString(),
      onboardingCompleted: json['onboardingCompleted'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'targetRoles': targetRoles,
        'workplaceTypes': workplaceTypes,
        'locations': locations,
        if (minSalary != null) 'minSalary': minSalary,
        'currency': currency,
        'onboardingCompleted': onboardingCompleted,
      };

  static List<String> _toStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}

class UserModel {
  final String id;
  final String name;
  final String email;
  final String role;
  final String accountStatus;
  final String planSlug;
  final bool emailVerified;
  final String? createdAt;
  final UserProfile profile;
  final JobPreferences preferences;
  final WeeklyQuota weeklyQuota;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.role = 'user',
    this.accountStatus = 'active',
    this.planSlug = 'free',
    this.emailVerified = false,
    this.createdAt,
    this.profile = const UserProfile(),
    this.preferences = const JobPreferences(),
    this.weeklyQuota = const WeeklyQuota(),
  });

  bool get isAdmin => role.trim().toLowerCase() == 'admin';

  String get planLabel {
    switch (planSlug.trim().toLowerCase()) {
      case 'pro':
        return 'Pro';
      case 'premium':
        return 'Premium';
      default:
        return 'Free';
    }
  }

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    String? accountStatus,
    String? planSlug,
    bool? emailVerified,
    String? createdAt,
    UserProfile? profile,
    JobPreferences? preferences,
    WeeklyQuota? weeklyQuota,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      accountStatus: accountStatus ?? this.accountStatus,
      planSlug: planSlug ?? this.planSlug,
      emailVerified: emailVerified ?? this.emailVerified,
      createdAt: createdAt ?? this.createdAt,
      profile: profile ?? this.profile,
      preferences: preferences ?? this.preferences,
      weeklyQuota: weeklyQuota ?? this.weeklyQuota,
    );
  }

  factory UserModel.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? quotaOverride,
  }) {
    final rawQuota = quotaOverride ??
        (json['weeklyQuota'] is Map<String, dynamic>
            ? json['weeklyQuota'] as Map<String, dynamic>
            : null);
    final rawProfile = json['profile'] is Map<String, dynamic>
        ? json['profile'] as Map<String, dynamic>
        : null;
    final rawPrefs = (json['preferences'] ?? json['jobPreferences'])
            is Map<String, dynamic>
        ? (json['preferences'] ?? json['jobPreferences']) as Map<String, dynamic>
        : null;

    return UserModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'user').toString(),
      accountStatus: (json['accountStatus'] ?? 'active').toString(),
      planSlug: (json['planSlug'] ?? 'free').toString(),
      emailVerified: json['emailVerified'] == true,
      createdAt: json['createdAt']?.toString(),
      profile: UserProfile.fromJson(rawProfile),
      preferences: JobPreferences.fromJson(rawPrefs),
      weeklyQuota: WeeklyQuota.fromJson(rawQuota),
    );
  }
}
