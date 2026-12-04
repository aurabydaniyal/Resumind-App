class PlanEntitlements {
  final int resumesPerWeek;
  final int analysesPerWeek;
  final int coverLettersPerWeek;
  final int jobSearchesPerWeek;

  const PlanEntitlements({
    this.resumesPerWeek = 10,
    this.analysesPerWeek = 10,
    this.coverLettersPerWeek = 10,
    this.jobSearchesPerWeek = 50,
  });

  factory PlanEntitlements.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PlanEntitlements();
    int toInt(dynamic v, int fb) =>
        v is num ? v.toInt() : (int.tryParse(v?.toString() ?? '') ?? fb);
    return PlanEntitlements(
      resumesPerWeek: toInt(json['resumesPerWeek'], 10),
      analysesPerWeek: toInt(json['analysesPerWeek'], 10),
      coverLettersPerWeek: toInt(json['coverLettersPerWeek'], 10),
      jobSearchesPerWeek: toInt(json['jobSearchesPerWeek'], 50),
    );
  }
}

class PlanModel {
  final String id;
  final String slug;
  final String name;
  final String tagline;
  final num priceMonthly;
  final num priceYearly;
  final String currency;
  final List<String> features;
  final PlanEntitlements entitlements;
  final bool highlighted;
  final bool active;

  const PlanModel({
    required this.id,
    required this.slug,
    required this.name,
    this.tagline = '',
    this.priceMonthly = 0,
    this.priceYearly = 0,
    this.currency = 'USD',
    this.features = const [],
    this.entitlements = const PlanEntitlements(),
    this.highlighted = false,
    this.active = true,
  });

  static bool _isAllowedFeature(String feature) {
    final lower = feature.toLowerCase();
    return !lower.contains('recruiter') &&
        !lower.contains('email draft') &&
        !lower.contains('email assistant') &&
        !lower.contains('pipeline');
  }

  factory PlanModel.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    final parsedFeatures = rawFeatures is List
        ? rawFeatures
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty && _isAllowedFeature(e))
            .toList()
        : const <String>[];

    num toNum(dynamic v, num fb) =>
        v is num ? v : (num.tryParse(v?.toString() ?? '') ?? fb);

    return PlanModel(
      id: (json['_id'] ?? json['id'] ?? json['slug'] ?? '').toString(),
      slug: (json['slug'] ?? 'free').toString(),
      name: (json['name'] ?? 'Plan').toString(),
      tagline: (json['tagline'] ?? '').toString(),
      priceMonthly: toNum(json['priceMonthly'], 0),
      priceYearly: toNum(json['priceYearly'], 0),
      currency: (json['currency'] ?? 'USD').toString(),
      features: parsedFeatures,
      entitlements: PlanEntitlements.fromJson(
        json['entitlements'] is Map<String, dynamic>
            ? json['entitlements'] as Map<String, dynamic>
            : null,
      ),
      highlighted: json['highlighted'] == true,
      active: json['active'] != false,
    );
  }
}

class SubscriptionInfo {
  final String planSlug;
  final String status;
  final bool billingEnabled;
  final String? currentPeriodEnd;

  const SubscriptionInfo({
    this.planSlug = 'free',
    this.status = 'active',
    this.billingEnabled = false,
    this.currentPeriodEnd,
  });

  factory SubscriptionInfo.fromJson(Map<String, dynamic> json) {
    final sub = json['subscription'] is Map<String, dynamic>
        ? json['subscription'] as Map<String, dynamic>
        : json;
    return SubscriptionInfo(
      planSlug: (sub['planSlug'] ?? json['planSlug'] ?? 'free').toString(),
      status: (sub['status'] ?? 'active').toString(),
      billingEnabled: json['billingEnabled'] == true,
      currentPeriodEnd: sub['currentPeriodEnd']?.toString(),
    );
  }
}

class AdminOverview {
  final int totalUsers;
  final int activeUsers;
  final int totalResumes;
  final int totalAnalyses;
  final int totalCoverLetters;
  final int totalSavedJobs;
  final int activeProviders;

  const AdminOverview({
    this.totalUsers = 0,
    this.activeUsers = 0,
    this.totalResumes = 0,
    this.totalAnalyses = 0,
    this.totalCoverLetters = 0,
    this.totalSavedJobs = 0,
    this.activeProviders = 0,
  });

  factory AdminOverview.fromJson(Map<String, dynamic> json) {
    final metrics = json['totals'] is Map<String, dynamic>
        ? json['totals'] as Map<String, dynamic>
        : (json['metrics'] is Map<String, dynamic>
            ? json['metrics'] as Map<String, dynamic>
            : json);
    int pick(List<String> keys) {
      for (final k in keys) {
        final val = metrics[k] ?? json[k];
        if (val is num) return val.toInt();
        final parsed = int.tryParse(val?.toString() ?? '');
        if (parsed != null) return parsed;
      }
      return 0;
    }

    return AdminOverview(
      totalUsers: pick(['totalUsers', 'users']),
      activeUsers: pick(['activeUsers']),
      totalResumes: pick(['totalResumes', 'resumes']),
      totalAnalyses: pick(['totalAnalyses', 'analyses']),
      totalCoverLetters: pick(['totalCoverLetters', 'coverLetters']),
      totalSavedJobs: pick(['totalSavedJobs', 'savedJobs', 'jobs']),
      activeProviders: pick(['activeProviders', 'providers']),
    );
  }
}

class AdminUserItem {
  final String id;
  final String name;
  final String email;
  final String role;
  final String accountStatus;
  final String planSlug;
  final String? createdAt;

  const AdminUserItem({
    required this.id,
    required this.name,
    required this.email,
    this.role = 'user',
    this.accountStatus = 'active',
    this.planSlug = 'free',
    this.createdAt,
  });

  AdminUserItem copyWith({
    String? role,
    String? accountStatus,
    String? planSlug,
  }) {
    return AdminUserItem(
      id: id,
      name: name,
      email: email,
      role: role ?? this.role,
      accountStatus: accountStatus ?? this.accountStatus,
      planSlug: planSlug ?? this.planSlug,
      createdAt: createdAt,
    );
  }

  factory AdminUserItem.fromJson(Map<String, dynamic> json) {
    return AdminUserItem(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'user').toString(),
      accountStatus: (json['accountStatus'] ?? 'active').toString(),
      planSlug: (json['planSlug'] ?? 'free').toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class AdminProviderItem {
  final String id;
  final String provider;
  final String name;
  final bool enabled;
  final String status;

  const AdminProviderItem({
    required this.id,
    required this.provider,
    required this.name,
    this.enabled = true,
    this.status = 'healthy',
  });

  AdminProviderItem copyWith({bool? enabled}) {
    return AdminProviderItem(
      id: id,
      provider: provider,
      name: name,
      enabled: enabled ?? this.enabled,
      status: status,
    );
  }

  factory AdminProviderItem.fromJson(Map<String, dynamic> json) {
    final p = (json['provider'] ?? json['slug'] ?? '').toString();
    return AdminProviderItem(
      id: (json['_id'] ?? json['id'] ?? p).toString(),
      provider: p,
      name: (json['name'] ?? json['label'] ?? p).toString(),
      enabled: json['enabled'] != false,
      status: (json['status'] ?? json['healthStatus'] ?? 'healthy').toString(),
    );
  }
}

class AdminAuditEvent {
  final String id;
  final String action;
  final String actorEmail;
  final String target;
  final String details;
  final String? createdAt;

  const AdminAuditEvent({
    required this.id,
    required this.action,
    this.actorEmail = '',
    this.target = '',
    this.details = '',
    this.createdAt,
  });

  factory AdminAuditEvent.fromJson(Map<String, dynamic> json) {
    return AdminAuditEvent(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      action: (json['action'] ?? json['event'] ?? 'SYSTEM_EVENT').toString(),
      actorEmail: (json['actorEmail'] ?? json['actor']?['email'] ?? '').toString(),
      target: (json['target'] ?? json['targetType'] ?? '').toString(),
      details: (json['details'] ?? json['message'] ?? '').toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }
}
