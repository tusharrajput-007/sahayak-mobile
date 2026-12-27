import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/task_detail.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// The comments of a task, oldest first, and the box to add one.
class TaskComments extends StatelessWidget {
  final List<TaskComment> comments;

  /// Null = read only.
  final Future<void> Function(String text)? onAdd;

  const TaskComments({super.key, required this.comments, required this.onAdd});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      if (comments.isEmpty) const MutedText('No comments yet.', style: kTextXs),
      for (final comment in comments) _Comment(comment),
      if (onAdd != null) _CommentBox(onAdd!),
    ],
  );
}

class _Comment extends StatelessWidget {
  final TaskComment comment;

  const _Comment(this.comment);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: comment.byOwner
            ? c.primary.withValues(alpha: 0.05)
            : c.muted.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(kRadiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text.rich(
            TextSpan(
              style: kTextXs.colored(c.mutedForeground),
              children: [
                TextSpan(
                  text: comment.author,
                  style: kTextXs.medium.colored(c.foreground),
                ),
                TextSpan(
                  text:
                      '${comment.byOwner ? ' (owner)' : ''} · ${formatDateTime(comment.at)}',
                ),
              ],
            ),
          ),
          Text(comment.text, style: kTextSm),
        ],
      ),
    );
  }
}

class _CommentBox extends StatefulWidget {
  final Future<void> Function(String text) onAdd;

  const _CommentBox(this.onAdd);

  @override
  State<_CommentBox> createState() => _CommentBoxState();
}

class _CommentBoxState extends State<_CommentBox> {
  final _text = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await widget.onAdd(_text.text.trim());
    } catch (e) {
      error = errorDetail(e);
    }
    if (!mounted) return;
    if (error == null) _text.clear();
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 8,
    children: [
      AppTextInput(
        controller: _text,
        label: 'Write a comment',
        hint: 'Write a comment…',
        lines: 2,
        maxLength: kTaskNoteMax,
        enabled: !_busy,
        capitalization: TextCapitalization.sentences,
        onChanged: (_) => setState(() {}),
      ),
      if (_error != null)
        SizedBox(
          width: double.infinity,
          child: Text(
            _error!,
            style: kTextSm.colored(context.colors.destructive),
          ),
        ),
      AppButton(
        'Add comment',
        icon: LucideIcons.send,
        size: ButtonSize.small,
        busy: _busy,
        onPressed: _text.text.trim().isEmpty ? null : _add,
      ),
    ],
  );
}
