import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connectivity_service.dart';

class OnlineRequiredException implements Exception {
  const OnlineRequiredException(this.module);

  final String module;

  @override
  String toString() {
    return 'Connection required: $module is online-only in this release. '
        'Reconnect to the clinic server to load data or save changes.';
  }
}

Future<void> requireOnline(Ref ref, {required String module}) async {
  final connectivity = await ref.read(connectivityServiceProvider).current();
  if (!connectivity.isOnline) {
    throw OnlineRequiredException(module);
  }
}
