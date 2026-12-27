import 'package:flutter/widgets.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';

extension RoomWrites on LiveQuery<MeetingRoom> {
  /// Shows the whole new room that the server answers to a change.
  Future<MeetingRoom> show(Future<dynamic> answer) async {
    final room = MeetingRoom.fromJson(await answer);
    setData(room);
    return room;
  }
}

/// For a dialog or form that shows the error of its own save.
mixin SavesInPlace<T extends StatefulWidget> on State<T> {
  bool isSaving = false;
  String? saveError;

  /// True when [write] worked.
  Future<bool> save(Future<void> Function() write) async {
    setState(() {
      isSaving = true;
      saveError = null;
    });
    try {
      await write();
      return true;
    } catch (e) {
      saveError = errorDetail(e);
      return false;
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  /// Closes the dialog when [write] worked.
  Future<void> saveAndClose(Future<void> Function() write) async {
    final worked = await save(write);
    // After a logout the login page may already be here instead of this dialog
    if (worked && mounted && ModalRoute.of(context)!.isCurrent) {
      Navigator.pop(context);
    }
  }
}
