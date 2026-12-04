import 'resume_model.dart';

class ResumeVersionModel {
  final String id;
  final String resumeId;
  final String? jobId;
  final String title;
  final String targetRole;
  final String companyName;
  final String approvalStatus; // 'draft' | 'approved'
  final ResumeModel tailoredData;
  final String changeSummary;
  final List<String> validationWarnings;
  final String? createdAt;
  final String? updatedAt;

  const ResumeVersionModel({
    required this.id,
    required this.resumeId,
    this.jobId,
    required this.title,
    this.targetRole = '',
    this.companyName = '',
    this.approvalStatus = 'draft',
    required this.tailoredData,
    this.changeSummary = '',
    this.validationWarnings = const [],
    this.createdAt,
    this.updatedAt,
  });

  bool get isApproved => approvalStatus.toLowerCase() == 'approved';

  ResumeVersionModel copyWith({
    String? title,
    String? approvalStatus,
    ResumeModel? tailoredData,
    String? changeSummary,
    List<String>? validationWarnings,
  }) {
    return ResumeVersionModel(
      id: id,
      resumeId: resumeId,
      jobId: jobId,
      title: title ?? this.title,
      targetRole: targetRole,
      companyName: companyName,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      tailoredData: tailoredData ?? this.tailoredData,
      changeSummary: changeSummary ?? this.changeSummary,
      validationWarnings: validationWarnings ?? this.validationWarnings,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory ResumeVersionModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['tailoredData'] is Map<String, dynamic>
        ? json['tailoredData'] as Map<String, dynamic>
        : (json['resumeData'] is Map<String, dynamic>
            ? json['resumeData'] as Map<String, dynamic>
            : <String, dynamic>{});

    final rawSummary = json['changeSummary'];
    String summaryText = '';
    if (rawSummary is String) {
      summaryText = rawSummary.trim();
    } else if (rawSummary is List) {
      summaryText = rawSummary
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .join('\n• ');
      if (summaryText.isNotEmpty) summaryText = '• $summaryText';
    } else if (rawSummary is Map) {
      final highlights = rawSummary['highlights'] ?? rawSummary['changes'];
      if (highlights is List) {
        summaryText = highlights
            .map((e) => '• ${e.toString().trim()}')
            .where((e) => e.length > 2)
            .join('\n');
      } else {
        summaryText = (rawSummary['summary'] ?? rawSummary.toString()).toString();
      }
    }

    final warningsRaw = json['validationWarnings'];
    final warnings = warningsRaw is List
        ? warningsRaw
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];

    final parsedResume = ResumeModel.fromJson(rawData);
    final role = (json['targetRole'] ?? parsedResume.targetRole).toString();

    return ResumeVersionModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      resumeId: (json['resumeId'] ?? '').toString(),
      jobId: json['jobId']?.toString(),
      title: (json['title'] ?? parsedResume.title).toString(),
      targetRole: role,
      companyName: (json['companyName'] ?? '').toString(),
      approvalStatus: (json['approvalStatus'] ?? 'draft').toString(),
      tailoredData: parsedResume,
      changeSummary: summaryText,
      validationWarnings: warnings,
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
