import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/lookups.dart';

import 'api_test.dart';

void main() {
  testWidgets('a lost dropdown list is tried again, then it is empty', (
    tester,
  ) async {
    final paths = <String>[];
    var losses = 1;
    api.client = MockClient((request) async {
      paths.add(request.url.path);
      if (losses-- > 0) return FakeServer.error(500, 'Lost.');
      return FakeServer.json([
        {'id': 's1', 'label': 'TEST- State'},
      ]);
    });
    addTearDown(clearLookups);

    List<dynamic>? rows;
    Future<void> show(String type) => tester.pumpWidget(
      LookupBuilder(
        type,
        builder: (loaded) {
          rows = loaded;
          return const SizedBox();
        },
      ),
    );

    await show('states');
    await tester.pump();
    await show('states'); // a rebuild meanwhile asks nothing
    expect(rows, null);
    expect(paths, hasLength(1));
    await tester.pump(kRetryDelays.first);
    await tester.pump();
    expect(rows, hasLength(1));
    expect(paths, hasLength(2));

    losses = 3;
    await show('roles');
    expect(rows, null); // not the states
    for (final delay in kRetryDelays) {
      await tester.pump(delay);
      await tester.pump();
    }
    expect(rows, isEmpty);
    expect(paths, hasLength(5));
  });
}
