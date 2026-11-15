import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import '../../../../models/macro_action.dart';
import '../../../../models/scene_customization.dart';
import '../../../../shared/design/design.dart';
import '../../../../stores/views/action_deck_store.dart';

class ActionDeckView extends StatelessWidget {
  final bool isLandscape;

  const ActionDeckView({
    super.key,
    this.isLandscape = false,
  });

  @override
  Widget build(BuildContext context) {
    final actionDeckStore = GetIt.instance<ActionDeckStore>();
    final theme = Theme.of(context);
    final textColors = theme.extension<AppTextColors>()!;

    return Observer(
      builder: (context) {
        final actions = actionDeckStore.actions;

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            int columns;
            if (width > 900) {
              columns = 6;
            } else if (width > 600) {
              columns = 4;
            } else if (width > 360) {
              columns = 3;
            } else {
              columns = 2;
            }

            return GridView.builder(
              padding: EdgeInsets.fromLTRB(
                16.0,
                8.0,
                16.0,
                isLandscape ? 64.0 : 80.0,
              ),
              shrinkWrap: !isLandscape,
              physics: isLandscape
                  ? const BouncingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 12.0,
                mainAxisSpacing: 12.0,
                childAspectRatio: 1.0,
              ),
              itemCount: actions.length + 1,
              itemBuilder: (context, index) {
                if (index == actions.length) {
                  // Add new Action button
                  return _buildAddButton(context, actionDeckStore, textColors);
                }

                final action = actions[index];
                return _ActionDeckTile(action: action);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildAddButton(
    BuildContext context,
    ActionDeckStore store,
    AppTextColors textColors,
  ) {
    return GestureDetector(
      onTap: () => _showAddActionDialog(context, store),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: Colors.white.withOpacity(0.15),
            style: BorderStyle.solid,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.plus_circle_fill,
              size: 28,
              color: textColors.accentText.withOpacity(0.8),
            ),
            const SizedBox(height: 6),
            Text(
              'Add Action',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddActionDialog(BuildContext context, ActionDeckStore store) {
    final titleController = TextEditingController();
    MacroType selectedType = MacroType.hotkey;
    String hotkeyName = '';

    showCupertinoDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => CupertinoAlertDialog(
          title: const Text('Add Macro Action'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              CupertinoTextField(
                controller: titleController,
                placeholder: 'Action Title (e.g. Mute Music)',
                style: const TextStyle(fontSize: 13, color: Colors.white),
              ),
              const SizedBox(height: 10),
              CupertinoSegmentedControl<MacroType>(
                children: const {
                  MacroType.hotkey: Text('Hotkey', style: TextStyle(fontSize: 10)),
                  MacroType.screenshot: Text('Snap', style: TextStyle(fontSize: 10)),
                  MacroType.marker: Text('Marker', style: TextStyle(fontSize: 10)),
                  MacroType.studioMode: Text('Studio', style: TextStyle(fontSize: 10)),
                },
                groupValue: selectedType,
                onValueChanged: (val) {
                  setDialogState(() => selectedType = val);
                },
              ),
              if (selectedType == MacroType.hotkey) ...[
                const SizedBox(height: 10),
                CupertinoTextField(
                  placeholder: 'OBS Hotkey Name (e.g. OBSBasic.MuteMic)',
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                  onChanged: (val) => hotkeyName = val,
                ),
              ],
            ],
          ),
          actions: [
            CupertinoDialogAction(
              child: const Text('Cancel'),
              onPressed: () => Navigator.pop(dialogCtx),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              child: const Text('Add'),
              onPressed: () {
                final title = titleController.text.trim();
                if (title.isNotEmpty) {
                  store.addAction(
                    MacroAction(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      title: title,
                      iconKey: selectedType == MacroType.screenshot
                          ? 'camera'
                          : (selectedType == MacroType.marker ? 'bookmark' : 'star'),
                      colorValue: 0xFF1E88E5,
                      type: selectedType,
                      payload: selectedType == MacroType.hotkey
                          ? {'hotkeyName': hotkeyName}
                          : {},
                    ),
                  );
                }
                Navigator.pop(dialogCtx);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionDeckTile extends StatefulWidget {
  final MacroAction action;

  const _ActionDeckTile({required this.action});

  @override
  State<_ActionDeckTile> createState() => _ActionDeckTileState();
}

class _ActionDeckTileState extends State<_ActionDeckTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final action = widget.action;
    final color = Color(action.colorValue);
    final iconData = sceneIconFromName(action.iconKey) ?? CupertinoIcons.bolt_fill;
    final store = GetIt.instance<ActionDeckStore>();

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapCancel: () => setState(() => _isPressed = false),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTap: () => store.triggerAction(action),
      onLongPress: () {
        HapticFeedback.heavyImpact();
        showCupertinoModalPopup(
          context: context,
          builder: (popupCtx) => CupertinoActionSheet(
            title: Text(action.title),
            actions: [
              CupertinoActionSheetAction(
                isDestructiveAction: true,
                child: const Text('Delete Action'),
                onPressed: () {
                  store.removeAction(action.id);
                  Navigator.pop(popupCtx);
                },
              ),
            ],
            cancelButton: CupertinoActionSheetAction(
              child: const Text('Cancel'),
              onPressed: () => Navigator.pop(popupCtx),
            ),
          ),
        );
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.0),
            gradient: RadialGradient(
              center: Alignment.topLeft,
              radius: 1.2,
              colors: [
                color.withOpacity(_isPressed ? 0.50 : 0.28),
                const Color(0xFF1C1C1E),
              ],
            ),
            border: Border.all(
              color: _isPressed ? color : color.withOpacity(0.40),
              width: _isPressed ? 2.0 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(_isPressed ? 0.45 : 0.15),
                blurRadius: _isPressed ? 12.0 : 6.0,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                iconData,
                size: 26,
                color: _isPressed ? Colors.white : color.withOpacity(0.95),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: Text(
                  action.title,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
