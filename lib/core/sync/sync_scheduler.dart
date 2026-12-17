import 'dart:async';
import 'dart:math';

import '../constants/app_constants.dart';
import '../network/connectivity_service.dart';

/// Runs a sync job and returns how many items are still unsynced.
typedef SyncTask = Future<int> Function();

/// Decides *when* to sync. It doesn't know what is being synced.
///
/// Triggers:
///  * [start] (app launch)
///  * a visit is saved or edited ([runNow])
///  * network comes back ([ConnectivityService.onStatusChange] → true)
///  * [runNow] (pull-to-refresh, "Sync now", app resumed)
///  * automatic retry with exponential backoff while anything is unsynced
class SyncScheduler {
  SyncScheduler({
    required SyncTask task,
    required ConnectivityService connectivity,
    this.baseDelay = AppConstants.retryBaseDelay,
    this.maxDelay = AppConstants.retryMaxDelay,
    this.autoRetry = true,
  })  : _task = task,
        _connectivity = connectivity;

  final SyncTask _task;
  final ConnectivityService _connectivity;
  final Duration baseDelay;
  final Duration maxDelay;
  final bool autoRetry;

  StreamSubscription<bool>? _connectivitySub;
  Timer? _retryTimer;
  int _retryRound = 0;
  bool _running = false;
  bool _disposed = false;

  bool get isRunning => _running;
  bool get hasPendingRetry => _retryTimer?.isActive ?? false;

  void start() {
    _connectivitySub ??= _connectivity.onStatusChange.listen((online) {
      if (online) {
        _retryRound = 0; // fresh network: retry quickly again
        runNow();
      }
    });
    runNow();
  }

  /// Syncs now. Ignored if a sync is already running.
  Future<void> runNow() async {
    if (_running || _disposed) return;
    _running = true;
    _retryTimer?.cancel();
    try {
      final remaining = await _task();
      _scheduleRetry(remaining);
    } catch (_) {
      _scheduleRetry(1);
    } finally {
      _running = false;
    }
  }

  /// Delay before retry number [round] (1-based): base × 2^(round-1), capped.
  Duration delayFor(int round) {
    final factor = 1 << min(max(round - 1, 0), 16);
    final ms = baseDelay.inMilliseconds * factor;
    return Duration(milliseconds: min(ms, maxDelay.inMilliseconds));
  }

  void _scheduleRetry(int remaining) {
    if (remaining <= 0) {
      _retryRound = 0;
      return;
    }
    if (!autoRetry || _disposed) return;
    _retryRound++;
    _retryTimer = Timer(delayFor(_retryRound), () {
      runNow();
    });
  }

  Future<void> dispose() async {
    _disposed = true;
    _retryTimer?.cancel();
    await _connectivitySub?.cancel();
  }
}
