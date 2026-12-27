import 'package:sahayak_mobile/services/live_events.dart';

/// Live events after which the War Room looks different.
bool changesWarRoom(LiveEvent event) => switch (event['type']) {
  'help-request' || 'help-job' || 'incident' => true,
  'irs' => event['attention'] == true,
  'resource' => (event['parts'] as List?)?.contains('requisitions') ?? false,
  _ => false,
};
