import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/dashed_box.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/labeled_field.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/saves_in_place.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_rules.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/screens/meetings/room_writes.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// For a live meeting without a link: the call is made by hand and its link pasted here.
class CallLinkBox extends StatefulWidget {
  final LiveQuery<MeetingRoom> query;
  final VoidCallback onChanged;

  const CallLinkBox({super.key, required this.query, required this.onChanged});

  @override
  State<CallLinkBox> createState() => _CallLinkBoxState();
}

class _CallLinkBoxState extends State<CallLinkBox> with SavesInPlace {
  static const _label = 'Video call link for the note-taker';

  final _link = TextEditingController();
  bool _touched = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _touched = true);
    if (isSaving || !isCallLink(_link.text)) return;
    final id = widget.query.data!.meeting.id;
    final worked = await save(
      () => widget.query.show(
        api.post('/meetings/$id/note-taker', {'videoLink': _link.text.trim()}),
      ),
    );
    if (!worked) return;
    showToast(kNoteTakerSent);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final isEmpty = _link.text.trim().isEmpty;
    return DashedBox(
      color: context.colors.border,
      width: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            const FieldLabel(_label),
            const MutedText(
              'SAHAYAK makes no Google Meet or Zoom call here by itself. '
              'Start the call in Google Meet or Zoom, paste its link, then '
              'admit “$kNoteTakerName” when it asks to join.',
              style: kTextXs,
            ),
            Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onFocusChange: (hasFocus) {
                if (!hasFocus) setState(() => _touched = true);
              },
              child: AppTextInput(
                controller: _link,
                label: _label,
                hint: 'https://meet.google.com/abc-defg-hij',
                keyboardType: TextInputType.url,
                onChanged: (_) => setState(() {}),
                onSubmitted: _send,
              ),
            ),
            AppButton(
              'Start note-taker',
              icon: LucideIcons.bot,
              busy: isSaving,
              onPressed: isEmpty ? null : _send,
            ),
            if (_touched && _link.text.isNotEmpty && !isCallLink(_link.text))
              const ErrorLine(kCallLinkHint, style: kTextXs),
            if (saveError != null) ErrorLine(saveError!, style: kTextXs),
          ],
        ),
      ),
    );
  }
}
