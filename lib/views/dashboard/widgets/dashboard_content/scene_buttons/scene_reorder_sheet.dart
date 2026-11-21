import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../../models/scene_customization.dart';
import '../../../../../shared/design/design.dart';
import '../../../../../utils/scene_customization_helper.dart';

class SceneReorderSheet extends StatefulWidget {
  final List<String> scenes;

  const SceneReorderSheet({super.key, required this.scenes});

  @override
  State<SceneReorderSheet> createState() => _SceneReorderSheetState();
}

class _SceneReorderSheetState extends State<SceneReorderSheet> {
  late List<String> _orderedScenes;
  late Map<String, SceneCustomization> _customizations;

  @override
  void initState() {
    super.initState();
    _orderedScenes = List.from(widget.scenes);
    _customizations = SceneCustomizationHelper.getCustomizations();
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }
      final item = _orderedScenes.removeAt(oldIndex);
      _orderedScenes.insert(newIndex, item);
    });
  }

  void _save() {
    SceneCustomizationHelper.saveCustomOrder(_orderedScenes);
    Navigator.of(context).pop(true);
  }

  void _reset() {
    SceneCustomizationHelper.clearCustomOrder();
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColors = theme.extension<AppTextColors>()!;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.75,
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle pill
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: theme.dividerColor.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Title row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reorder Scenes',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Drag and drop items to reorder buttons',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: textColors.textTertiary,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(CupertinoIcons.xmark_circle_fill, size: 22),
                color: textColors.textTertiary,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
          const Divider(height: 24),

          // Reorderable list
          Expanded(
            child: ReorderableListView.builder(
              itemCount: _orderedScenes.length,
              onReorder: _onReorder,
              itemBuilder: (context, index) {
                final sceneName = _orderedScenes[index];
                final customization = _customizations[sceneName];
                final color = customization?.color;
                final icon = customization?.icon ?? CupertinoIcons.layers;
                final alias = customization?.customAlias;

                return Container(
                  key: ValueKey(sceneName),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: color != null
                          ? color.withValues(alpha: 0.6)
                          : theme.dividerColor.withValues(alpha: 0.2),
                      width: color != null ? 1.5 : 1.0,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color != null
                            ? color.withValues(alpha: 0.18)
                            : theme.scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        icon,
                        size: 20,
                        color: color ?? textColors.textPrimary,
                      ),
                    ),
                    title: Text(
                      alias ?? sceneName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: alias != null
                        ? Text(
                            sceneName,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: textColors.textTertiary,
                              fontSize: 11,
                            ),
                          )
                        : null,
                    trailing: const Icon(
                      Icons.drag_handle_rounded,
                      color: Colors.grey,
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 12),
          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _reset,
                child: Text(
                  'Reset Default',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _save,
                child: const Text('Save Order'),
              ),
            ],
          ),
          SizedBox(height: max(MediaQuery.paddingOf(context).bottom, 16.0)),
        ],
      ),
    );
  }
}
