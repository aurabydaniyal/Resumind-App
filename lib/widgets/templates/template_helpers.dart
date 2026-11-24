import 'package:flutter/material.dart';

import '../../models/resume_model.dart';

/// Page height of the A4 sheet (px) used by the viewport.
const double kA4Height = 1123;

List<String> extractContactItems(PersonalInfo info) {
  return [
    info.email,
    info.phone,
    info.location,
    info.linkedin,
    info.github,
    info.website,
  ].where((s) => s.trim().isNotEmpty).toList();
}

String formatDateRange(String start, String end, bool current) {
  final s = start.trim();
  final e = current ? 'Present' : end.trim();
  if (s.isEmpty && e.isEmpty) return '';
  if (s.isEmpty) return e;
  if (e.isEmpty) return s;
  return '$s – $e';
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'YN';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}

/// Pre-filtered resume sections shared by every template.
class ResumeSections {
  final String name;
  final String role;
  final String summary;
  final List<String> contacts;
  final List<ExperienceItem> experience;
  final List<SkillGroup> skills;
  final List<ProjectItem> projects;
  final List<EducationItem> education;
  final List<CertificationItem> certs;

  const ResumeSections({
    required this.name,
    required this.role,
    required this.summary,
    required this.contacts,
    required this.experience,
    required this.skills,
    required this.projects,
    required this.education,
    required this.certs,
  });

  factory ResumeSections.from(ResumeModel data) {
    final fullName = data.personalInfo.fullName.trim();
    return ResumeSections(
      name: fullName.isEmpty ? 'Your Full Name' : fullName,
      role: data.targetRole.trim(),
      summary: data.summary.trim(),
      contacts: extractContactItems(data.personalInfo),
      experience: data.experience
          .where((e) => e.company.trim().isNotEmpty || e.role.trim().isNotEmpty)
          .toList(),
      skills: data.skills.where((s) => s.items.isNotEmpty).toList(),
      projects: data.projects.where((p) => p.name.trim().isNotEmpty).toList(),
      education: data.education.where((e) => e.institution.trim().isNotEmpty).toList(),
      certs: data.certifications.where((c) => c.name.trim().isNotEmpty).toList(),
    );
  }

  bool get hasSummary => summary.isNotEmpty;
}

String educationLine(EducationItem edu) {
  return [
    '${edu.degree} ${edu.fieldOfStudy}'.trim(),
    if (edu.gpa.trim().isNotEmpty) 'GPA: ${edu.gpa}',
  ].where((s) => s.isNotEmpty).join('  •  ');
}

String companyLine(ExperienceItem exp) {
  return [exp.company, exp.location].where((s) => s.trim().isNotEmpty).join('  •  ');
}

List<String> cleanBullets(List<String> bullets) {
  return bullets.where((b) => b.trim().isNotEmpty).toList();
}

Widget buildBulletRow(
  String text,
  Color dotColor, {
  TextStyle? textStyle,
  double indent = 0,
}) {
  return Padding(
    padding: EdgeInsets.only(left: indent, bottom: 4.5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6.2, right: 9),
          child: Container(
            width: 4.2,
            height: 4.2,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: textStyle ??
                const TextStyle(
                  fontSize: 12.4,
                  color: Color(0xFF334155),
                  height: 1.5,
                ),
          ),
        ),
      ],
    ),
  );
}
