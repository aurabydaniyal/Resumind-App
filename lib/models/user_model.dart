class WeeklyQuota {
  final int resumesLimit;
  final int resumesUsed;
  final int resumesRemaining;
  final int analysesLimit;
  final int analysesUsed;
  final int analysesRemaining;
  final String? windowStart;
  final String? resetAt;

  const WeeklyQuota({
    this.resumesLimit = 10,
    this.resumesUsed = 0,
    this.resumesRemaining = 10,
    this.analysesLimit = 10,
    this.analysesUsed = 0,
    this.analysesRemaining = 10,
    this.windowStart,
    this.resetAt,
  });

  bool get isResumeLimitReached => resumesRemaining <= 0;
  bool get isAnalysisLimitReached => analysesRemaining <= 0;
  bool get isAnyLimitReached => isResumeLimitReached || isAnalysisLimitReached;

  DateTime? get resetDateTime {
    if (resetAt == null || resetAt!.isEmpty) return null;
    return DateTime.tryParse(resetAt!);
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

    return WeeklyQuota(
      resumesLimit: rLimit,
      resumesUsed: rUsed,
      resumesRemaining: rRem,
      analysesLimit: aLimit,
      analysesUsed: aUsed,
      analysesRemaining: aRem,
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

class UserModel {
  final String id;
  final String name;
  final String email;
  final String? createdAt;
  final WeeklyQuota weeklyQuota;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.createdAt,
    this.weeklyQuota = const WeeklyQuota(),
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? createdAt,
    WeeklyQuota? weeklyQuota,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      createdAt: createdAt ?? this.createdAt,
      weeklyQuota: weeklyQuota ?? this.weeklyQuota,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json, {Map<String, dynamic>? quotaOverride}) {
    final rawQuota = quotaOverride ??
        (json['weeklyQuota'] is Map<String, dynamic>
            ? json['weeklyQuota'] as Map<String, dynamic>
            : null);
    return UserModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      createdAt: json['createdAt']?.toString(),
      weeklyQuota: WeeklyQuota.fromJson(rawQuota),
    );
  }
}
