import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

/// Whether the device has a network. A network does not prove the server is reachable: screens still treat a failed
/// request as offline when the failure is a network one.
class ConnectivityService extends GetxService {
  ConnectivityService({this.changes, this.check, bool initial = true})
    : online = initial.obs;

  /// Test hooks: network changes and the current state, instead of the platform.
  final Stream<bool>? changes;
  final Future<bool> Function()? check;
  StreamSubscription<bool>? _subscription;

  final RxBool online;

  @override
  void onInit() {
    super.onInit();
    final source =
        changes ??
        Connectivity().onConnectivityChanged.map(_hasNetwork).distinct();
    _subscription = source.listen((value) => online.value = value);
    unawaited(refreshNow());
  }

  /// Asks the platform now, for example before the first request.
  Future<bool> refreshNow() async {
    try {
      final value =
          await (check?.call() ??
              Connectivity().checkConnectivity().then(_hasNetwork));
      online.value = value;
    } on Object {
      // The platform could not answer; keep the last known value.
    }
    return online.value;
  }

  static bool _hasNetwork(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
