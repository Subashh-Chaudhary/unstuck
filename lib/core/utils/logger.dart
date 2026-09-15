import 'package:flutter/foundation.dart';

class AppLogger {
  static void debug(String message) {
    if (kDebugMode) {
      debugPrint('[Unstuck] $message');
    }
  }

  static void error(Object error, [StackTrace? stackTrace]) {
    if (kDebugMode) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Unstuck',
          context: ErrorDescription('Unexpected app error'),
        ),
      );
    }
  }
}
