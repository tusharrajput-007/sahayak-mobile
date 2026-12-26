import 'package:flutter/widgets.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/models/incident.dart';

// Placeholder: the Meetings page fills this in. The War Room calls it too, so its parameters
// stay as they are.

/// Opens the meeting form and returns the id of the saved meeting, or null.
/// With [meetingId] it edits that meeting; [incident] and [startNow] prefill a new one.
Future<String?> openMeetingForm(
  BuildContext context, {
  String? meetingId,
  Incident? incident,
  bool startNow = false,
}) => showAppSheet(
  context,
  (_) => const AppSheet(title: 'Meeting', children: []),
);
