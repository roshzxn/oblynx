import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../shared/design/design.dart';
import '../../../../utils/stream_marker_helper.dart';

class StreamMarkerDialog extends StatefulWidget {
  const StreamMarkerDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const StreamMarkerDialog(),
    );
  }

  @override
  State<StreamMarkerDialog> createState() => _StreamMarkerDialogState();
}

class _StreamMarkerDialogState extends State<StreamMarkerDialog> {
  String _selectedTag = 'Highlight';
  final TextEditingController _noteController = TextEditingController();
  bool _showHistory = false;
  List<StreamMarkerEntry> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    setState(() {
      _history = StreamMarkerHelper.getHistory();
    });
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handleDropMarker() async {
    await StreamMarkerHelper.dropMarker(
      tag: _selectedTag,
      note: _noteController.text,
    );
    if (!mounted) return;
    _noteController.clear();
    _loadHistory();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Marker created: $_selectedTag'),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.black87,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColors = theme.extension<AppTextColors>()!;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 20.0 + bottomInset),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
        border: Border.all(color: Colors.white.withOpacity(0.12), width: 1.0),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 36.0,
                height: 4.0,
                margin: const EdgeInsets.only(bottom: 16.0),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
            ),

            // Title row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      CupertinoIcons.bookmark_fill,
                      color: Colors.amber,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Stream & Chapter Marker',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  onPressed: () => setState(() => _showHistory = !_showHistory),
                  child: Row(
                    children: [
                      Icon(
                        _showHistory
                            ? CupertinoIcons.pencil
                            : CupertinoIcons.clock,
                        size: 16,
                        color: textColors.accentText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _showHistory ? 'Tag' : 'History (${_history.length})',
                        style: TextStyle(
                          fontSize: 12,
                          color: textColors.accentText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (!_showHistory) ...[
              // Tag selection chips
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: StreamMarkerHelper.defaultTags.map((tag) {
                  final isSelected = _selectedTag == tag;
                  IconData icon;
                  Color color;
                  switch (tag) {
                    case 'Highlight':
                      icon = CupertinoIcons.star_fill;
                      color = Colors.amber;
                      break;
                    case 'Funny':
                      icon = CupertinoIcons.smiley_fill;
                      color = Colors.orange;
                      break;
                    case 'Blooper':
                      icon = CupertinoIcons.exclamationmark_triangle_fill;
                      color = Colors.redAccent;
                      break;
                    case 'Edit Out':
                      icon = CupertinoIcons.scissors;
                      color = Colors.purpleAccent;
                      break;
                    case 'Chapter':
                    default:
                      icon = CupertinoIcons.book_fill;
                      color = Colors.blueAccent;
                      break;
                  }

                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() => _selectedTag = tag);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 8.0,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? color.withOpacity(0.25)
                            : Colors.white10,
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(
                          color: isSelected ? color : Colors.white12,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 14,
                            color: isSelected ? color : Colors.white70,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            tag,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isSelected ? Colors.white : Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Note text field
              CupertinoTextField(
                controller: _noteController,
                placeholder: 'Optional note or chapter title...',
                placeholderStyle: const TextStyle(
                  color: Colors.white38,
                  fontSize: 13,
                ),
                style: const TextStyle(color: Colors.white, fontSize: 13),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 12.0,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: Colors.white12),
                ),
              ),
              const SizedBox(height: 16),

              // Drop marker button
              CupertinoButton(
                color: Colors.amber.shade700,
                borderRadius: BorderRadius.circular(12.0),
                padding: const EdgeInsets.symmetric(vertical: 14.0),
                onPressed: _handleDropMarker,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      CupertinoIcons.bookmark_fill,
                      size: 16,
                      color: Colors.white,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Drop Marker Now',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // History view
              if (_history.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24.0),
                  child: Center(
                    child: Text(
                      'No markers recorded yet',
                      style: TextStyle(color: Colors.white38),
                    ),
                  ),
                )
              else ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _history.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: Colors.white10, height: 1),
                    itemBuilder: (context, index) {
                      final item = _history[index];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.tag,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          item.note.isNotEmpty ? item.note : item.sceneName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                        trailing: Text(
                          item.formattedTime,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white54,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: CupertinoButton(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        color: Colors.white12,
                        borderRadius: BorderRadius.circular(8),
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(
                              text: StreamMarkerHelper.exportFormattedHistory(),
                            ),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Markers copied to clipboard!'),
                            ),
                          );
                        },
                        child: const Text(
                          'Copy All',
                          style: TextStyle(fontSize: 12, color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      color: Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      onPressed: () async {
                        await StreamMarkerHelper.clearHistory();
                        _loadHistory();
                      },
                      child: const Text(
                        'Clear',
                        style: TextStyle(fontSize: 12, color: Colors.redAccent),
                      ),
                    ),
                  ],
                ),
              ],
            ],
            SizedBox(height: MediaQuery.paddingOf(context).bottom + 12.0),
          ],
        ),
      ),
    );
  }
}
