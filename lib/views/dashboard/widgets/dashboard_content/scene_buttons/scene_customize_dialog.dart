import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../../models/scene_customization.dart';
import '../../../../../shared/design/design.dart';
import '../../../../../utils/scene_customization_helper.dart';

class SceneCustomizeDialog extends StatefulWidget {
  final String sceneName;

  const SceneCustomizeDialog({super.key, required this.sceneName});

  @override
  State<SceneCustomizeDialog> createState() => _SceneCustomizeDialogState();
}

class _SceneCustomizeDialogState extends State<SceneCustomizeDialog> {
  late TextEditingController _aliasController;
  int? _selectedColor;
  String? _selectedIcon;

  @override
  void initState() {
    super.initState();
    final current = SceneCustomizationHelper.getCustomization(widget.sceneName);
    _aliasController = TextEditingController(text: current?.customAlias ?? '');
    _selectedColor = current?.colorValue;
    _selectedIcon = current?.iconName;
  }

  @override
  void dispose() {
    _aliasController.dispose();
    super.dispose();
  }

  void _save() {
    final customization = SceneCustomization(
      sceneName: widget.sceneName,
      customAlias: _aliasController.text.trim().isEmpty
          ? null
          : _aliasController.text.trim(),
      colorValue: _selectedColor,
      iconName: _selectedIcon,
    );

    SceneCustomizationHelper.saveCustomization(customization);
    Navigator.of(context).pop(true);
  }

  void _reset() {
    SceneCustomizationHelper.deleteCustomization(widget.sceneName);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColors = theme.extension<AppTextColors>()!;

    return Dialog(
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.0)),
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 20.0,
        vertical: 24.0,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customize Scene',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.sceneName,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: textColors.textTertiary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 22,
                    ),
                    color: textColors.textTertiary,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Scrollable content
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Display Alias
                      Text(
                        'Display Label (Alias)',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      CupertinoTextField(
                        controller: _aliasController,
                        placeholder: widget.sceneName,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        style: theme.textTheme.bodyMedium,
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(10.0),
                          border: Border.all(
                            color: theme.dividerColor.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Accent Color
                      Text(
                        'Color Accent / Tag',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          // Clear color option
                          GestureDetector(
                            onTap: () => setState(() => _selectedColor = null),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: theme.cardColor,
                                border: Border.all(
                                  color: _selectedColor == null
                                      ? theme.primaryColor
                                      : theme.dividerColor,
                                  width: _selectedColor == null ? 2.5 : 1.0,
                                ),
                              ),
                              child: Icon(
                                CupertinoIcons.slash_circle,
                                size: 18,
                                color: textColors.textTertiary,
                              ),
                            ),
                          ),
                          ...kSceneColorPalette.map((colorOption) {
                            final isSelected =
                                _selectedColor == colorOption.colorValue;
                            return GestureDetector(
                              onTap: () => setState(
                                () => _selectedColor = colorOption.colorValue,
                              ),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: colorOption.color,
                                  border: Border.all(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.transparent,
                                    width: 2.5,
                                  ),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: colorOption.color.withValues(
                                              alpha: 0.6,
                                            ),
                                            blurRadius: 8,
                                            spreadRadius: 1,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: isSelected
                                    ? const Icon(
                                        Icons.check,
                                        size: 20,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Icon Selector
                      Text(
                        'Scene Icon',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          // Clear icon option
                          GestureDetector(
                            onTap: () => setState(() => _selectedIcon = null),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: theme.cardColor,
                                border: Border.all(
                                  color: _selectedIcon == null
                                      ? theme.primaryColor
                                      : theme.dividerColor,
                                  width: _selectedIcon == null ? 2.0 : 1.0,
                                ),
                              ),
                              child: Icon(
                                CupertinoIcons.slash_circle,
                                size: 20,
                                color: textColors.textTertiary,
                              ),
                            ),
                          ),
                          ...kSceneIconList.map((iconOption) {
                            final isSelected = _selectedIcon == iconOption.key;
                            return GestureDetector(
                              onTap: () => setState(
                                () => _selectedIcon = iconOption.key,
                              ),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: isSelected
                                      ? theme.primaryColor.withValues(
                                          alpha: 0.2,
                                        )
                                      : theme.cardColor,
                                  border: Border.all(
                                    color: isSelected
                                        ? theme.primaryColor
                                        : theme.dividerColor.withValues(
                                            alpha: 0.4,
                                          ),
                                    width: isSelected ? 2.0 : 1.0,
                                  ),
                                ),
                                child: Icon(
                                  iconOption.icon,
                                  size: 22,
                                  color: isSelected
                                      ? theme.primaryColor
                                      : textColors.textPrimary,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _reset,
                    child: Text(
                      'Reset',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: Text(
                          'Cancel',
                          style: TextStyle(color: textColors.textSecondary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _save,
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
