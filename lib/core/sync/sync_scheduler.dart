import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/connectivity_service.dart';
import 'sync_engine.dart';

class SyncScheduler {
  SyncScheduler({
    required SyncEngine engine,
    required ConnectivityService connectivity,
    this.interval = const Duration(minutes: 5),
  }) : _engine = engine,
       _connectivity = connectivity;

  final SyncEngine _engine;
  final ConnectivityService _connectivity;
  final Duration interval;

  Timer? _timer;
  StreamSubscription<ConnectivityState>? _connectivitySubscription;
  bool _started = false;

  void start() {
    if (_started) {
      return;
    }
    _started = true;
    _timer = Timer.periodic(interval, (_) {
      unawaited(_engine.syncNow(trigger: 'schedule'));
    });
    _connectivitySubscription = _connectivity.watch().listen((state) {
      if (state.isOnline) {
        unawaited(_engine.syncNow(trigger: 'connectivity'));
      }
    });
  }

  Future<void> triggerNow() {
    return _engine.syncNow(trigger: 'manual');
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    _started = false;
  }
}

final syncSchedulerProvider = Provider<SyncScheduler>((ref) {
  final scheduler = SyncScheduler(
    engine: ref.watch(syncEngineProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
  ref.onDispose(() {
    unawaited(scheduler.stop());
  });
  return scheduler;
});
