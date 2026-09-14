import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/services/connectivity_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ConnectivityService Tests', () {
    late ConnectivityService service;

    setUp(() {
      service = ConnectivityService();
    });

    test('ConnectivityService is a singleton', () {
      final instance1 = ConnectivityService();
      final instance2 = ConnectivityService();
      expect(identical(instance1, instance2), isTrue);
    });

    test('reachabilityChecker mock can simulate online and offline states', () async {
      // Mock reachability to return true
      service.reachabilityChecker = () async => true;
      final onlineResult = await service.checkConnection();
      expect(onlineResult, isTrue);
      expect(service.isConnected, isTrue);

      // Mock reachability to return false
      service.reachabilityChecker = () async => false;
      final offlineResult = await service.checkConnection();
      expect(offlineResult, isFalse);
      expect(service.isConnected, isFalse);
    });

    test('onConnectivityChanged stream emits status changes', () async {
      service.reachabilityChecker = () async => true;
      await service.checkConnection();

      final states = <bool>[];
      final sub = service.onConnectivityChanged.listen(states.add);

      service.reachabilityChecker = () async => false;
      await service.checkConnection();

      service.reachabilityChecker = () async => true;
      await service.checkConnection();

      await Future.delayed(const Duration(milliseconds: 50));
      expect(states, [false, true]);

      await sub.cancel();
    });
  });
}
