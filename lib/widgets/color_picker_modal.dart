import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart' hide colorToHex;
import '../config/app_icons.dart';

import '../config/theme.dart';
import 'glass_panel.dart';

class ColorPickerTriggerButton extends StatelessWidget {
  final String currentHex;
  final ValueChanged<String> onColorSelected;
  final double height;
  final bool expanded;

  const ColorPickerTriggerButton({
    super.key,
    required this.currentHex,
    required this.onColorSelected,
    this.height = 36,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final currentColor = parseHexColor(currentHex);
    return InkWell(
      onTap: () => showColorPickerModal(
        context: context,
        initialHex: currentHex,
        onSelected: onColorSelected,
      ),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: height,
        padding: EdgeInsets.symmetric(horizontal: expanded ? 4 : 10),
        decoration: BoxDecoration(
          color: AppColors.space900,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: expanded ? 12 : 14,
              height: expanded ? 12 : 14,
              decoration: BoxDecoration(
                color: currentColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.5),
              ),
            ),
            SizedBox(width: expanded ? 4 : 6),
            Flexible(
              child: Text(
                'Color',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: expanded ? 10.5 : 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showColorPickerModal({
  required BuildContext context,
  required String initialHex,
  required ValueChanged<String> onSelected,
}) async {
  Color tempColor = parseHexColor(initialHex);
  bool showCustomWheel = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          final currentHex = colorToHex(tempColor);
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: GlassPanel(
                padding: const EdgeInsets.all(20),
                borderRadius: 22,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: tempColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: tempColor.withValues(alpha: 0.6)),
                            ),
                            child: Icon(LucideIcons.palette, size: 17, color: tempColor),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Resume Accent Color',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Applies instantly to live preview & vector PDF',
                                  style: TextStyle(color: AppColors.slate400, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(LucideIcons.x, size: 18, color: AppColors.slate400),
                            onPressed: () => Navigator.of(ctx).pop(),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'CURATED PROFESSIONAL SWATCHES',
                        style: TextStyle(
                          color: AppColors.slate400,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: kResumePresetColors.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.0,
                        ),
                        itemBuilder: (_, index) {
                          final preset = kResumePresetColors[index];
                          final swatchColor = parseHexColor(preset.hex);
                          final isSelected = currentHex.toLowerCase() == preset.hex.toLowerCase();
                          return InkWell(
                            onTap: () {
                              setModalState(() => tempColor = swatchColor);
                              onSelected(preset.hex);
                              Navigator.of(ctx).pop();
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.space950,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.electric500
                                      : Colors.white.withValues(alpha: 0.12),
                                  width: isSelected ? 1.8 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: swatchColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.65),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: isSelected
                                        ? const Icon(Icons.check, size: 15, color: Colors.white)
                                        : null,
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    preset.name.split(' ').first,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.slate200,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: () => setModalState(() => showCustomWheel = !showCustomWheel),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.space950,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: tempColor,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.white54),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Custom Shade: Pick Any (${currentHex.toUpperCase()})',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Icon(
                                showCustomWheel
                                    ? LucideIcons.chevronUp
                                    : LucideIcons.chevronDown,
                                size: 16,
                                color: AppColors.electric400,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (showCustomWheel) ...[
                        const SizedBox(height: 14),
                        ColorPicker(
                          pickerColor: tempColor,
                          onColorChanged: (c) => setModalState(() => tempColor = c),
                          enableAlpha: false,
                          hexInputBar: true,
                          portraitOnly: true,
                          colorPickerWidth: 260,
                          labelTypes: const [],
                          pickerAreaHeightPercent: 0.65,
                          pickerAreaBorderRadius: BorderRadius.circular(12),
                        ),
                        const SizedBox(height: 12),
                        Btn3D(
                          fullWidth: true,
                          onPressed: () {
                            onSelected(colorToHex(tempColor));
                            Navigator.of(ctx).pop();
                          },
                          child: const Text('Apply Custom Shade'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
