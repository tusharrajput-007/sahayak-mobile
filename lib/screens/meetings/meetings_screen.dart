import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';

// Placeholder: the Meetings page replaces this file.
class MeetingsScreen extends StatelessWidget {
  /// The meeting to open; null opens the first one.
  final String? meetingId;

  const MeetingsScreen({super.key, this.meetingId});

  @override
  Widget build(BuildContext context) => const AppPage(
    children: [
      PageHeader(
        title: 'Meetings',
        description:
            'Emergency calls with a live transcript; the AI drafts the minutes '
            'and the editor approves them.',
      ),
    ],
  );
}
