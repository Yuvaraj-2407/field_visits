import 'package:field_visits/core/error/exceptions.dart';
import 'package:field_visits/features/visits/data/datasources/visit_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MockVisitRemoteDataSource remote({required bool online}) => MockVisitRemoteDataSource(
        failureRate: 0,
        latency: Duration.zero,
        connectivity: FakeConnectivityService(online: online),
      );

  test('an upload never succeeds without a network', () async {
    await expectLater(
      remote(online: false).uploadVisit(buildVisit()),
      throwsA(isA<ServerException>()),
    );
  });

  test('an upload succeeds with a network', () async {
    await expectLater(remote(online: true).uploadVisit(buildVisit()), completes);
  });
}
