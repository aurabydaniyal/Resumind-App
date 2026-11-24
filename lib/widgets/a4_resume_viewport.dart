import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../models/resume_model.dart';
import 'templates/classic_template.dart';
import 'templates/creative_template.dart';
import 'templates/executive_template.dart';
import 'templates/minimal_template.dart';
import 'templates/modern_template.dart';

class ResumeTemplateOption {
  final String id;
  final String label;
  final bool isNew;

  const ResumeTemplateOption({
    required this.id,
    required this.label,
    this.isNew = false,
  });
}

const List<ResumeTemplateOption> kResumeTemplates = [
  ResumeTemplateOption(id: 'modern', label: 'Modern'),
  ResumeTemplateOption(id: 'classic', label: 'Classic'),
  ResumeTemplateOption(id: 'minimal', label: 'Minimal'),
  ResumeTemplateOption(id: 'executive', label: 'Executive', isNew: true),
  ResumeTemplateOption(id: 'creative', label: 'Creative', isNew: true),
];

class ResumeTemplateRenderer extends StatelessWidget {
  final ResumeModel data;

  const ResumeTemplateRenderer({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final palette = getThemePalette(data.accentColor);
    switch (data.selectedTemplate) {
      case 'classic':
        return ClassicResumeTemplate(data: data, palette: palette);
      case 'minimal':
        return MinimalResumeTemplate(data: data, palette: palette);
      case 'executive':
        return ExecutiveResumeTemplate(data: data, palette: palette);
      case 'creative':
        return CreativeResumeTemplate(data: data, palette: palette);
      case 'modern':
      default:
        return ModernResumeTemplate(data: data, palette: palette);
    }
  }
}

/// True proportional A4 Paper Viewport (794px x 1123px) scaled cleanly to mobile screen width.
class A4ResumeViewport extends StatelessWidget {
  final ResumeModel data;

  const A4ResumeViewport({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: constraints.maxWidth,
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.topCenter,
            child: Container(
              width: 794,
              constraints: const BoxConstraints(minHeight: 1123),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.electric600.withValues(alpha: 0.18),
                    blurRadius: 40,
                    spreadRadius: 2,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.6),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: ResumeTemplateRenderer(data: data),
              ),
            ),
          ),
        );
      },
    );
  }
}

class TemplateSelectorRow extends StatelessWidget {
  final String selectedTemplate;
  final ValueChanged<String> onSelected;
  final bool showNewBadges;

  const TemplateSelectorRow({
    super.key,
    required this.selectedTemplate,
    required this.onSelected,
    this.showNewBadges = true,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: kResumeTemplates.map((tpl) {
          final active = selectedTemplate == tpl.id;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: InkWell(
              onTap: () => onSelected(tpl.id),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7.5),
                decoration: BoxDecoration(
                  gradient: active
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [AppColors.electric500, AppColors.electric600],
                        )
                      : null,
                  color: active ? null : AppColors.space950,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: active
                        ? Colors.white.withValues(alpha: 0.22)
                        : Colors.white.withValues(alpha: 0.14),
                  ),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: AppColors.electric600.withValues(alpha: 0.36),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tpl.label,
                      style: TextStyle(
                        color: active ? Colors.white : AppColors.slate200,
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    if (showNewBadges && tpl.isNew) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: active
                              ? Colors.white.withValues(alpha: 0.22)
                              : AppColors.electric600.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'New',
                          style: TextStyle(
                            color: active ? Colors.white : AppColors.electric400,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
