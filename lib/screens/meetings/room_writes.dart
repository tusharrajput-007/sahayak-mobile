import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/services/live_query.dart';

extension RoomWrites on LiveQuery<MeetingRoom> {
  /// Shows the whole new room that the server answers to a change.
  Future<MeetingRoom> show(Future<dynamic> answer) async {
    final room = MeetingRoom.fromJson(await answer);
    setData(room);
    return room;
  }
}
