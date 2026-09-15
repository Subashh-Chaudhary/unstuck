import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Singleton service that monitors network connectivity and real internet reachability.
class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;

  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  /// Reactive notifier for current internet connectivity status.
  final ValueNotifier<bool> isConnectedNotifier = ValueNotifier<bool>(true);

  /// Synchronous getter for current connectivity status.
  bool get isConnected => isConnectedNotifier.value;

  /// Broadcast stream of connectivity changes.
  final StreamController<bool> _connectivityStreamController =
      StreamController<bool>.broadcast();
  Stream<bool> get onConnectivityChanged =>
      _connectivityStreamController.stream;

  /// Pluggable reachability checker for unit tests or custom probes.
  @visibleForTesting
  Future<bool> Function()? reachabilityChecker;

  /// Pluggable connectivity interface checker for unit tests.
  @visibleForTesting
  Future<List<ConnectivityResult>> Function()? connectivityChecker;

  bool _isInitialized = false;

  /// Initializes the connectivity listener and performs the initial check.
  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    // Listen to network interface changes
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      _handleConnectivityResult(results);
    });

    // Run initial check
    await checkConnection();
  }

  /// Handles hardware connectivity change events from [connectivity_plus].
  Future<void> _handleConnectivityResult(List<ConnectivityResult> results) async {
    final hasInterface = results.any(
      (result) =>
          result == ConnectivityResult.wifi ||
          result == ConnectivityResult.mobile ||
          result == ConnectivityResult.ethernet ||
          result == ConnectivityResult.vpn,
    );

    if (!hasInterface) {
      _updateStatus(false);
      return;
    }

    // Has an active interface; verify actual internet reachability
    final hasInternet = await _verifyReachability();
    _updateStatus(hasInternet);
  }

  /// Explicitly tests internet connectivity and returns the result.
  Future<bool> checkConnection() async {
    try {
      final results = connectivityChecker != null
          ? await connectivityChecker!()
          : await _connectivity.checkConnectivity();
      final hasInterface = results.any(
        (result) =>
            result == ConnectivityResult.wifi ||
            result == ConnectivityResult.mobile ||
            result == ConnectivityResult.ethernet ||
            result == ConnectivityResult.vpn,
      );

      if (!hasInterface) {
        _updateStatus(false);
        return false;
      }

      final hasInternet = await _verifyReachability();
      _updateStatus(hasInternet);
      return hasInternet;
    } catch (e) {
      debugPrint('ConnectivityService check error: $e');
      final fallbackCheck = await _verifyReachability();
      _updateStatus(fallbackCheck);
      return fallbackCheck;
    }
  }

  /// Probes DNS/network socket to confirm external reachability.
  Future<bool> _verifyReachability() async {
    if (reachabilityChecker != null) {
      return await reachabilityChecker!();
    }

    if (kIsWeb) {
      // In web, browser handles reachability and dart:io is unavailable
      return true;
    }

    try {
      final lookup = await InternetAddress.lookup('google.com')
          .timeout(const Duration(milliseconds: 3500));
      return lookup.isNotEmpty && lookup[0].rawAddress.isNotEmpty;
    } catch (_) {
      try {
        final secondaryLookup = await InternetAddress.lookup('one.one.one.one')
            .timeout(const Duration(milliseconds: 3500));
        return secondaryLookup.isNotEmpty && secondaryLookup[0].rawAddress.isNotEmpty;
      } catch (_) {
        return false;
      }
    }
  }

  void _updateStatus(bool status) {
    if (isConnectedNotifier.value != status) {
      isConnectedNotifier.value = status;
      _connectivityStreamController.add(status);
    }
  }

  /// Disposes the service listener and streams (primarily used in tests or app teardown).
  /// Keep the singleton notifiers alive for the app lifecycle; only release the stream subscription.
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    _isInitialized = false;
    if (!_connectivityStreamController.isClosed) {
      _connectivityStreamController.close();
    }
  }
}
