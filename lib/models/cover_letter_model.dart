class CoverLetterSenderInfo {
  final String fullName;
  final String title;
  final String email;
  final String phone;
  final String location;
  final String linkedin;
  final String website;

  const CoverLetterSenderInfo({
    this.fullName = '',
    this.title = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.linkedin = '',
    this.website = '',
  });

  CoverLetterSenderInfo copyWith({
    String? fullName,
    String? title,
    String? email,
    String? phone,
    String? location,
    String? linkedin,
    String? website,
  }) {
    return CoverLetterSenderInfo(
      fullName: fullName ?? this.fullName,
      title: title ?? this.title,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      linkedin: linkedin ?? this.linkedin,
      website: website ?? this.website,
    );
  }

  factory CoverLetterSenderInfo.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CoverLetterSenderInfo();
    return CoverLetterSenderInfo(
      fullName: (json['fullName'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      linkedin: (json['linkedin'] ?? '').toString(),
      website: (json['website'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'title': title,
        'email': email,
        'phone': phone,
        'location': location,
        'linkedin': linkedin,
        'website': website,
      };
}

class CoverLetterRecipientInfo {
  final String name;
  final String title;
  final String company;
  final String location;

  const CoverLetterRecipientInfo({
    this.name = '',
    this.title = '',
    this.company = '',
    this.location = '',
  });

  CoverLetterRecipientInfo copyWith({
    String? name,
    String? title,
    String? company,
    String? location,
  }) {
    return CoverLetterRecipientInfo(
      name: name ?? this.name,
      title: title ?? this.title,
      company: company ?? this.company,
      location: location ?? this.location,
    );
  }

  factory CoverLetterRecipientInfo.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CoverLetterRecipientInfo();
    return CoverLetterRecipientInfo(
      name: (json['name'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      company: (json['company'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'title': title,
        'company': company,
        'location': location,
      };
}

class CoverLetterModel {
  final String? id;
  final String title;
  final String targetRole;
  final String companyName;
  final String hiringManager;
  final String selectedTemplate; // 'modern' | 'executive' | 'classic'
  final String accentColor;
  final String tone; // 'executive' | 'professional' | 'creative' | 'concise'
  final String? sourceResumeId;
  final String? jobId;
  final CoverLetterSenderInfo senderInfo;
  final String date;
  final CoverLetterRecipientInfo recipientInfo;
  final String subjectLine;
  final String salutation;
  final String openingParagraph;
  final List<String> bodyParagraphs;
  final List<String> keyHighlights;
  final String closingParagraph;
  final String signOff;
  final String? createdAt;
  final String? updatedAt;

  const CoverLetterModel({
    this.id,
    this.title = 'Tailored Cover Letter',
    this.targetRole = '',
    this.companyName = '',
    this.hiringManager = 'Hiring Manager',
    this.selectedTemplate = 'modern',
    this.accentColor = '#2563eb',
    this.tone = 'professional',
    this.sourceResumeId,
    this.jobId,
    this.senderInfo = const CoverLetterSenderInfo(),
    this.date = '',
    this.recipientInfo = const CoverLetterRecipientInfo(),
    this.subjectLine = '',
    this.salutation = 'Dear Hiring Manager,',
    this.openingParagraph = '',
    this.bodyParagraphs = const [],
    this.keyHighlights = const [],
    this.closingParagraph = '',
    this.signOff = 'Sincerely,',
    this.createdAt,
    this.updatedAt,
  });

  factory CoverLetterModel.empty() => const CoverLetterModel();

  CoverLetterModel copyWith({
    String? id,
    bool clearId = false,
    String? title,
    String? targetRole,
    String? companyName,
    String? hiringManager,
    String? selectedTemplate,
    String? accentColor,
    String? tone,
    String? sourceResumeId,
    String? jobId,
    CoverLetterSenderInfo? senderInfo,
    String? date,
    CoverLetterRecipientInfo? recipientInfo,
    String? subjectLine,
    String? salutation,
    String? openingParagraph,
    List<String>? bodyParagraphs,
    List<String>? keyHighlights,
    String? closingParagraph,
    String? signOff,
    String? createdAt,
    String? updatedAt,
  }) {
    return CoverLetterModel(
      id: clearId ? null : (id ?? this.id),
      title: title ?? this.title,
      targetRole: targetRole ?? this.targetRole,
      companyName: companyName ?? this.companyName,
      hiringManager: hiringManager ?? this.hiringManager,
      selectedTemplate: selectedTemplate ?? this.selectedTemplate,
      accentColor: accentColor ?? this.accentColor,
      tone: tone ?? this.tone,
      sourceResumeId: sourceResumeId ?? this.sourceResumeId,
      jobId: jobId ?? this.jobId,
      senderInfo: senderInfo ?? this.senderInfo,
      date: date ?? this.date,
      recipientInfo: recipientInfo ?? this.recipientInfo,
      subjectLine: subjectLine ?? this.subjectLine,
      salutation: salutation ?? this.salutation,
      openingParagraph: openingParagraph ?? this.openingParagraph,
      bodyParagraphs: bodyParagraphs ?? this.bodyParagraphs,
      keyHighlights: keyHighlights ?? this.keyHighlights,
      closingParagraph: closingParagraph ?? this.closingParagraph,
      signOff: signOff ?? this.signOff,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory CoverLetterModel.fromJson(Map<String, dynamic> json) {
    final tplRaw = (json['selectedTemplate'] ?? 'modern').toString().toLowerCase();
    final safeTemplate = const ['modern', 'executive', 'classic'].contains(tplRaw)
        ? tplRaw
        : 'modern';
    final toneRaw = (json['tone'] ?? 'professional').toString().toLowerCase();
    final safeTone = const ['executive', 'professional', 'creative', 'concise']
            .contains(toneRaw)
        ? toneRaw
        : 'professional';

    final bodyRaw = json['bodyParagraphs'];
    final highlightsRaw = json['keyHighlights'];

    return CoverLetterModel(
      id: (json['_id'] ?? json['id'])?.toString(),
      title: (json['title'] ?? 'Tailored Cover Letter').toString(),
      targetRole: (json['targetRole'] ?? '').toString(),
      companyName: (json['companyName'] ?? '').toString(),
      hiringManager: (json['hiringManager'] ?? 'Hiring Manager').toString(),
      selectedTemplate: safeTemplate,
      accentColor: (json['accentColor'] ?? '#2563eb').toString(),
      tone: safeTone,
      sourceResumeId: json['sourceResumeId']?.toString(),
      jobId: json['jobId']?.toString(),
      senderInfo: json['senderInfo'] is Map<String, dynamic>
          ? CoverLetterSenderInfo.fromJson(
              json['senderInfo'] as Map<String, dynamic>,
            )
          : const CoverLetterSenderInfo(),
      date: (json['date'] ?? '').toString(),
      recipientInfo: json['recipientInfo'] is Map<String, dynamic>
          ? CoverLetterRecipientInfo.fromJson(
              json['recipientInfo'] as Map<String, dynamic>,
            )
          : const CoverLetterRecipientInfo(),
      subjectLine: (json['subjectLine'] ?? '').toString(),
      salutation: (json['salutation'] ?? 'Dear Hiring Manager,').toString(),
      openingParagraph: (json['openingParagraph'] ?? '').toString(),
      bodyParagraphs: bodyRaw is List
          ? bodyRaw
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
          : const [],
      keyHighlights: highlightsRaw is List
          ? highlightsRaw
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
          : const [],
      closingParagraph: (json['closingParagraph'] ?? '').toString(),
      signOff: (json['signOff'] ?? 'Sincerely,').toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'targetRole': targetRole,
        'companyName': companyName,
        'hiringManager': hiringManager,
        'selectedTemplate': selectedTemplate,
        'accentColor': accentColor,
        'tone': tone,
        if (sourceResumeId != null && sourceResumeId!.isNotEmpty)
          'sourceResumeId': sourceResumeId,
        if (jobId != null && jobId!.isNotEmpty) 'jobId': jobId,
        'senderInfo': senderInfo.toJson(),
        'date': date,
        'recipientInfo': recipientInfo.toJson(),
        'subjectLine': subjectLine,
        'salutation': salutation,
        'openingParagraph': openingParagraph,
        'bodyParagraphs': bodyParagraphs,
        'keyHighlights': keyHighlights,
        'closingParagraph': closingParagraph,
        'signOff': signOff,
      };

  String toPlainText() {
    final buf = StringBuffer();
    if (senderInfo.fullName.trim().isNotEmpty) {
      buf.writeln(senderInfo.fullName.trim());
    }
    final contacts = [
      senderInfo.email.trim(),
      senderInfo.phone.trim(),
      senderInfo.location.trim(),
    ].where((s) => s.isNotEmpty).join(' | ');
    if (contacts.isNotEmpty) buf.writeln(contacts);
    if (date.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln(date.trim());
    }
    if (recipientInfo.name.trim().isNotEmpty ||
        recipientInfo.company.trim().isNotEmpty) {
      buf.writeln();
      if (recipientInfo.name.trim().isNotEmpty) {
        buf.writeln(recipientInfo.name.trim());
      }
      if (recipientInfo.company.trim().isNotEmpty) {
        buf.writeln(recipientInfo.company.trim());
      }
    }
    if (subjectLine.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln('Subject: ${subjectLine.trim()}');
    }
    if (salutation.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln(salutation.trim());
    }
    if (openingParagraph.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln(openingParagraph.trim());
    }
    for (final p in bodyParagraphs) {
      if (p.trim().isNotEmpty) {
        buf.writeln();
        buf.writeln(p.trim());
      }
    }
    if (keyHighlights.isNotEmpty) {
      buf.writeln();
      for (final h in keyHighlights) {
        if (h.trim().isNotEmpty) buf.writeln('• ${h.trim()}');
      }
    }
    if (closingParagraph.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln(closingParagraph.trim());
    }
    buf.writeln();
    buf.writeln(signOff.trim().isEmpty ? 'Sincerely,' : signOff.trim());
    if (senderInfo.fullName.trim().isNotEmpty) {
      buf.writeln(senderInfo.fullName.trim());
    }
    return buf.toString().trim();
  }
}
