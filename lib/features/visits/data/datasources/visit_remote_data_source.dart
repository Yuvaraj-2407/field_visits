import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/connectivity_service.dart';
import '../models/visit_model.dart';

/// The backend. Swap [MockVisitRemoteDataSource] for an HTTP version
/// (e.g. Dio + FlavorConfig.apiBaseUrl) without touching anything else.
abstract interface class VisitRemoteDataSource {
  /// Throws [ServerException] if the upload fails.
  Future<void> uploadVisit(VisitModel visit);
}

/// Local stub that answers with the JSON responses in `assets/mock_api/`.
/// Always fails without a network, as a real request would, and at
/// [failureRate] with one, to imitate a patchy field network.
class MockVisitRemoteDataSource implements VisitRemoteDataSource {
  MockVisitRemoteDataSource({
    required this.failureRate,
    required this.latency,
    required this._connectivity,
    AssetBundle? bundle,
    Random? random,
  })  : _bundle = bundle ?? rootBundle,
        _random = random ?? Random();

  final double failureRate;
  final Duration latency;
  final ConnectivityService _connectivity;
  final AssetBundle _bundle;
  final Random _random;

  @override
  Future<void> uploadVisit(VisitModel visit) async {
    if (!await _connectivity.isOnline) {
      throw const ServerException('No network', code: 'NETWORK_UNAVAILABLE');
    }
    // Encoding the payload checks it is valid JSON, as a real request would.
    jsonEncode(visit.toApiPayload());
    await Future<void>.delayed(latency);

    final shouldFail = _random.nextDouble() < failureRate;
    final raw = await _bundle.loadString(
      shouldFail
          ? AppConstants.mockUploadFailurePath
          : AppConstants.mockUploadSuccessPath,
    );
    final response = jsonDecode(raw) as Map<String, dynamic>;

    if (response['success'] != true) {
      final error = response['error'] as Map<String, dynamic>?;
      throw ServerException(
        (error?['message'] as String?) ?? 'Upload failed',
        code: error?['code'] as String?,
      );
    }
  }
}
