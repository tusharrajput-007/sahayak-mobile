import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';

void main() {
  testWidgets('polls, and stops when disposed', (tester) async {
    var loads = 0;
    final query = LiveQuery(
      () async => ++loads,
      interval: () => const Duration(seconds: 10),
    );
    await tester.pump();
    expect(query.data, 1);
    await tester.pump(const Duration(seconds: 10));
    expect(query.data, 2);
    query.dispose();
    await tester.pump(const Duration(seconds: 30));
    expect(loads, 2);
  });

  testWidgets('fetches after a real pause, not after a loss of focus', (
    tester,
  ) async {
    var loads = 0;
    final query = LiveQuery(
      () async => ++loads,
      interval: () => const Duration(minutes: 1),
    );
    void change(List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    change([AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pump();
    expect(loads, 1);
    change([
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    await tester.pump(const Duration(minutes: 5));
    expect(loads, 1);
    change([
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await tester.pump();
    expect(loads, 2);
    query.dispose();
  });

  testWidgets('a late answer does not replace a newer one', (tester) async {
    final answers = [Completer<String>(), Completer<String>()];
    var call = 0;
    final query = LiveQuery(() => answers[call++].future);
    query.refresh();
    answers[1].complete('new');
    await tester.pump();
    answers[0].complete('old');
    await tester.pump();
    expect(query.data, 'new');
    query.dispose();
  });

  testWidgets('tries a server fault again, but not a refusal', (tester) async {
    var status = 500;
    var loads = 0;
    final query = LiveQuery(() async {
      loads++;
      throw ApiException(status, 'CODE', 'message');
    });
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    expect((loads, query.error != null), (3, true));

    status = 403;
    query.refresh();
    await tester.pump();
    expect(loads, 4);
    query.dispose();
  });
}
