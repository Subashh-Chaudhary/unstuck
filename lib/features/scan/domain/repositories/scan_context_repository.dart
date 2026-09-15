import '../../../../models/scan_context.dart';

abstract class ScanContextRepository {
  Future<ScanContext?> loadSavedContext();
  Future<void> saveContext(ScanContext context);
}
