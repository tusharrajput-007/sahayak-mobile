import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_events.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';

/// The data of the War Room and of its map page.
class WarRoomQuery extends LiveQuery<WarRoom> {
  /// Asked again before each fetch; an empty incident means "my newest open one".
  WarRoomQuery(({String? incidentId, String? districtId}) Function() filter)
    : super(
        () async {
          final (:incidentId, :districtId) = filter();
          return WarRoom.fromJson(
            await api.get(
              '/war-room',
              query: {'incidentId': incidentId, 'districtId': districtId},
            ),
          );
        },
        interval: () => kWarRoomPoll,
        refreshOn: changesWarRoom,
      );

  /// The user is not part of this operation center.
  bool get isRefused => switch (error) {
    ApiException(:final status) => status == 403 || status == 404,
    _ => false,
  };

  /// "Try again" of the error state.
  Future<void> retry() => data == null ? reload() : refresh();
}
