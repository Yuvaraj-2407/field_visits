import 'package:field_visits/core/sync/sync_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeConnectivityService connectivity;

  setUp(() => connectivity = FakeConnectivityService());

  test('backoff doubles each round and is capped', () {
    final scheduler = SyncScheduler(task: () async => 0, connectivity: connectivity);

    expect(scheduler.delayFor(1), const Duration(seconds: 2));
    expect(scheduler.delayFor(2), const Duration(seconds: 4));
    expect(scheduler.delayFor(3), const Duration(seconds: 8));
    expect(scheduler.delayFor(30), const Duration(seconds: 60));
  });

  test('retries automatically until nothing is left', () async {
    final results = [2, 1, 0]; // unsynced count after each run
    var runs = 0;
    final scheduler = SyncScheduler(
      task: () async => results[runs++],
      connectivity: connectivity,
      baseDelay: const Duration(milliseconds: 5),
    );

    await scheduler.runNow();
    expect(scheduler.hasPendingRetry, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(runs, 3);
    expect(scheduler.hasPendingRetry, isFalse);
    await scheduler.dispose();
  });

  test('syncs as soon as the network comes back', () async {
    var runs = 0;
    final scheduler = SyncScheduler(
      task: () async {
        runs++;
        return 0;
      },
      connectivity: connectivity,
      autoRetry: false,
    )..start();
    await Future<void>.delayed(Duration.zero);
    expect(runs, 1, reason: 'start() syncs once');

    connectivity.emit(false);
    await Future<void>.delayed(Duration.zero);
    expect(runs, 1, reason: 'going offline does not sync');

    connectivity.emit(true);
    await Future<void>.delayed(Duration.zero);
    expect(runs, 2);
    await scheduler.dispose();
  });

  test('a run that throws still schedules a retry', () async {
    final scheduler = SyncScheduler(
      task: () async => throw Exception('boom'),
      connectivity: connectivity,
      baseDelay: const Duration(seconds: 1),
    );

    await scheduler.runNow();

    expect(scheduler.hasPendingRetry, isTrue);
    await scheduler.dispose();
  });
}
