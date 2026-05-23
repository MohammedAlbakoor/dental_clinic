import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ConnectivityState {
  const ConnectivityState(this.results);

  final List<ConnectivityResult> results;

  bool get isOnline => !results.contains(ConnectivityResult.none);
}

class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<ConnectivityState> current() async {
    try {
      return ConnectivityState(await _connectivity.checkConnectivity());
    } catch (_) {
      return const ConnectivityState([ConnectivityResult.none]);
    }
  }

  Stream<ConnectivityState> watch() {
    return _connectivity.onConnectivityChanged
        .map(ConnectivityState.new)
        .handleError((_) {});
  }
}

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityService();
});

final connectivityStatusProvider = StreamProvider<ConnectivityState>((ref) {
  final connectivity = ref.watch(connectivityServiceProvider);
  return (() async* {
    yield await connectivity.current();
    yield* connectivity.watch();
  })();
});
