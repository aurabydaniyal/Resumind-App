class PersonalInfo {
  final String fullName;
  final String email;
  final String phone;
  final String location;
  final String linkedin;
  final String website;
  final String github;

  const PersonalInfo({
    this.fullName = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.linkedin = '',
    this.website = '',
    this.github = '',
  });

  PersonalInfo copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? location,
    String? linkedin,
    String? website,
    String? github,
  }) {
    return PersonalInfo(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      linkedin: linkedin ?? this.linkedin,
      website: website ?? this.website,
      github: github ?? this.github,
    );
  }

  factory PersonalInfo.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PersonalInfo();
    return PersonalInfo(
      fullName: (json['fullName'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      linkedin: (json['linkedin'] ?? '').toString(),
      website: (json['website'] ?? '').toString(),
      github: (json['github'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'location': location,
        'linkedin': linkedin,
        'website': website,
        'github': github,
      };
}

class SkillGroup {
  final String category;
  final List<String> items;

  const SkillGroup({
    this.category = 'Technical Skills',
    this.items = const [],
  });

  SkillGroup copyWith({
    String? category,
    List<String>? items,
  }) {
    return SkillGroup(
      category: category ?? this.category,
      items: items ?? this.items,
    );
  }

  factory SkillGroup.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final list = <String>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        final str = item.toString().trim();
        if (str.isNotEmpty) list.add(str);
      }
    }
    return SkillGroup(
      category: (json['category'] ?? 'Technical Skills').toString(),
      items: list,
    );
  }

  Map<String, dynamic> toJson() => {
        'category': category,
        'items': items,
      };
}

class ExperienceItem {
  final String id;
  final String company;
  final String role;
  final String location;
  final String startDate;
  final String endDate;
  final bool current;
  final List<String> bullets;

  const ExperienceItem({
    required this.id,
    this.company = '',
    this.role = '',
    this.location = '',
    this.startDate = '',
    this.endDate = '',
    this.current = false,
    this.bullets = const [''],
  });

  ExperienceItem copyWith({
    String? id,
    String? company,
    String? role,
    String? location,
    String? startDate,
    String? endDate,
    bool? current,
    List<String>? bullets,
  }) {
    return ExperienceItem(
      id: id ?? this.id,
      company: company ?? this.company,
      role: role ?? this.role,
      location: location ?? this.location,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      current: current ?? this.current,
      bullets: bullets ?? this.bullets,
    );
  }

  factory ExperienceItem.fromJson(Map<String, dynamic> json) {
    final rawBullets = json['bullets'];
    final list = <String>[];
    if (rawBullets is List) {
      for (final b in rawBullets) {
        list.add(b.toString());
      }
    }
    return ExperienceItem(
      id: (json['id'] ?? json['_id'] ?? DateTime.now().microsecondsSinceEpoch.toString()).toString(),
      company: (json['company'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      startDate: (json['startDate'] ?? '').toString(),
      endDate: (json['endDate'] ?? '').toString(),
      current: json['current'] == true,
      bullets: list.isEmpty ? [''] : list,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'company': company,
        'role': role,
        'location': location,
        'startDate': startDate,
        'endDate': current ? 'Present' : endDate,
        'current': current,
        'bullets': bullets.where((b) => b.trim().isNotEmpty).toList(),
      };
}

class EducationItem {
  final String id;
  final String institution;
  final String degree;
  final String fieldOfStudy;
  final String startDate;
  final String endDate;
  final String gpa;
  final List<String> bullets;

  const EducationItem({
    required this.id,
    this.institution = '',
    this.degree = '',
    this.fieldOfStudy = '',
    this.startDate = '',
    this.endDate = '',
    this.gpa = '',
    this.bullets = const [],
  });

  EducationItem copyWith({
    String? id,
    String? institution,
    String? degree,
    String? fieldOfStudy,
    String? startDate,
    String? endDate,
    String? gpa,
    List<String>? bullets,
  }) {
    return EducationItem(
      id: id ?? this.id,
      institution: institution ?? this.institution,
      degree: degree ?? this.degree,
      fieldOfStudy: fieldOfStudy ?? this.fieldOfStudy,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      gpa: gpa ?? this.gpa,
      bullets: bullets ?? this.bullets,
    );
  }

  factory EducationItem.fromJson(Map<String, dynamic> json) {
    final rawBullets = json['bullets'];
    final list = <String>[];
    if (rawBullets is List) {
      for (final b in rawBullets) {
        if (b.toString().trim().isNotEmpty) list.add(b.toString());
      }
    }
    return EducationItem(
      id: (json['id'] ?? json['_id'] ?? DateTime.now().microsecondsSinceEpoch.toString()).toString(),
      institution: (json['institution'] ?? '').toString(),
      degree: (json['degree'] ?? '').toString(),
      fieldOfStudy: (json['fieldOfStudy'] ?? '').toString(),
      startDate: (json['startDate'] ?? '').toString(),
      endDate: (json['endDate'] ?? '').toString(),
      gpa: (json['gpa'] ?? '').toString(),
      bullets: list,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'institution': institution,
        'degree': degree,
        'fieldOfStudy': fieldOfStudy,
        'startDate': startDate,
        'endDate': endDate,
        'gpa': gpa,
        'bullets': bullets,
      };
}

class ProjectItem {
  final String id;
  final String name;
  final String description;
  final List<String> technologies;
  final String link;
  final List<String> bullets;

  const ProjectItem({
    required this.id,
    this.name = '',
    this.description = '',
    this.technologies = const [],
    this.link = '',
    this.bullets = const [],
  });

  ProjectItem copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? technologies,
    String? link,
    List<String>? bullets,
  }) {
    return ProjectItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      technologies: technologies ?? this.technologies,
      link: link ?? this.link,
      bullets: bullets ?? this.bullets,
    );
  }

  factory ProjectItem.fromJson(Map<String, dynamic> json) {
    final rawTech = json['technologies'];
    final techList = <String>[];
    if (rawTech is List) {
      for (final t in rawTech) {
        final s = t.toString().trim();
        if (s.isNotEmpty) techList.add(s);
      }
    }
    final rawBullets = json['bullets'];
    final bulletList = <String>[];
    if (rawBullets is List) {
      for (final b in rawBullets) {
        final s = b.toString().trim();
        if (s.isNotEmpty) bulletList.add(s);
      }
    }
    return ProjectItem(
      id: (json['id'] ?? json['_id'] ?? DateTime.now().microsecondsSinceEpoch.toString()).toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      technologies: techList,
      link: (json['link'] ?? '').toString(),
      bullets: bulletList,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'technologies': technologies,
        'link': link,
        'bullets': bullets,
      };
}

class CertificationItem {
  final String id;
  final String name;
  final String issuer;
  final String date;
  final String link;

  const CertificationItem({
    required this.id,
    this.name = '',
    this.issuer = '',
    this.date = '',
    this.link = '',
  });

  CertificationItem copyWith({
    String? id,
    String? name,
    String? issuer,
    String? date,
    String? link,
  }) {
    return CertificationItem(
      id: id ?? this.id,
      name: name ?? this.name,
      issuer: issuer ?? this.issuer,
      date: date ?? this.date,
      link: link ?? this.link,
    );
  }

  factory CertificationItem.fromJson(Map<String, dynamic> json) {
    return CertificationItem(
      id: (json['id'] ?? json['_id'] ?? DateTime.now().microsecondsSinceEpoch.toString()).toString(),
      name: (json['name'] ?? '').toString(),
      issuer: (json['issuer'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      link: (json['link'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'issuer': issuer,
        'date': date,
        'link': link,
      };
}

class ResumeModel {
  final String? id;
  final String title;
  final String targetRole;
  final String selectedTemplate;
  final String accentColor;
  final PersonalInfo personalInfo;
  final String summary;
  final List<SkillGroup> skills;
  final List<ExperienceItem> experience;
  final List<EducationItem> education;
  final List<ProjectItem> projects;
  final List<CertificationItem> certifications;
  final String targetJobDescription;
  final String? createdAt;
  final String? updatedAt;

  const ResumeModel({
    this.id,
    this.title = 'Untitled Resume',
    this.targetRole = '',
    this.selectedTemplate = 'modern',
    this.accentColor = '#2563eb',
    this.personalInfo = const PersonalInfo(),
    this.summary = '',
    this.skills = const [],
    this.experience = const [],
    this.education = const [],
    this.projects = const [],
    this.certifications = const [],
    this.targetJobDescription = '',
    this.createdAt,
    this.updatedAt,
  });

  factory ResumeModel.empty() {
    return ResumeModel(
      title: 'My Professional Resume',
      targetRole: '',
      selectedTemplate: 'modern',
      accentColor: '#2563eb',
      personalInfo: const PersonalInfo(),
      summary: '',
      skills: const [SkillGroup(category: 'Technical Skills', items: [])],
      experience: [
        ExperienceItem(
          id: 'exp-1',
          bullets: const [''],
        ),
      ],
      education: [
        EducationItem(id: 'edu-1'),
      ],
      projects: const [],
      certifications: const [],
      targetJobDescription: '',
    );
  }

  ResumeModel copyWith({
    String? id,
    String? title,
    String? targetRole,
    String? selectedTemplate,
    String? accentColor,
    PersonalInfo? personalInfo,
    String? summary,
    List<SkillGroup>? skills,
    List<ExperienceItem>? experience,
    List<EducationItem>? education,
    List<ProjectItem>? projects,
    List<CertificationItem>? certifications,
    String? targetJobDescription,
    String? createdAt,
    String? updatedAt,
  }) {
    return ResumeModel(
      id: id ?? this.id,
      title: title ?? this.title,
      targetRole: targetRole ?? this.targetRole,
      selectedTemplate: selectedTemplate ?? this.selectedTemplate,
      accentColor: accentColor ?? this.accentColor,
      personalInfo: personalInfo ?? this.personalInfo,
      summary: summary ?? this.summary,
      skills: skills ?? this.skills,
      experience: experience ?? this.experience,
      education: education ?? this.education,
      projects: projects ?? this.projects,
      certifications: certifications ?? this.certifications,
      targetJobDescription: targetJobDescription ?? this.targetJobDescription,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ResumeModel.fromJson(Map<String, dynamic> json) {
    final skillsRaw = json['skills'];
    final expRaw = json['experience'];
    final eduRaw = json['education'];
    final projRaw = json['projects'];
    final certRaw = json['certifications'];

    return ResumeModel(
      id: (json['_id'] ?? json['id'])?.toString(),
      title: (json['title'] ?? 'Untitled Resume').toString(),
      targetRole: (json['targetRole'] ?? '').toString(),
      selectedTemplate: (json['selectedTemplate'] ?? 'modern').toString(),
      accentColor: (json['accentColor'] ?? '#2563eb').toString(),
      personalInfo: json['personalInfo'] is Map<String, dynamic>
          ? PersonalInfo.fromJson(json['personalInfo'] as Map<String, dynamic>)
          : const PersonalInfo(),
      summary: (json['summary'] ?? '').toString(),
      skills: skillsRaw is List
          ? skillsRaw.whereType<Map<String, dynamic>>().map(SkillGroup.fromJson).toList()
          : const [],
      experience: expRaw is List
          ? expRaw.whereType<Map<String, dynamic>>().map(ExperienceItem.fromJson).toList()
          : const [],
      education: eduRaw is List
          ? eduRaw.whereType<Map<String, dynamic>>().map(EducationItem.fromJson).toList()
          : const [],
      projects: projRaw is List
          ? projRaw.whereType<Map<String, dynamic>>().map(ProjectItem.fromJson).toList()
          : const [],
      certifications: certRaw is List
          ? certRaw.whereType<Map<String, dynamic>>().map(CertificationItem.fromJson).toList()
          : const [],
      targetJobDescription: (json['targetJobDescription'] ?? '').toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title.trim().isEmpty ? 'My Professional Resume' : title.trim(),
        'targetRole': targetRole.trim(),
        'selectedTemplate': selectedTemplate,
        'accentColor': accentColor,
        'personalInfo': personalInfo.toJson(),
        'summary': summary.trim(),
        'skills': skills.map((s) => s.toJson()).toList(),
        'experience': experience.map((e) => e.toJson()).toList(),
        'education': education.map((e) => e.toJson()).toList(),
        'projects': projects.map((p) => p.toJson()).toList(),
        'certifications': certifications.map((c) => c.toJson()).toList(),
        'targetJobDescription': targetJobDescription.trim(),
      };
}
