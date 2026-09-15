import '../../../../models/scan_context.dart';
import '../repositories/scan_context_repository.dart';

class LoadSavedScanContextUseCase {
  const LoadSavedScanContextUseCase(this._repository);

  final ScanContextRepository _repository;

  Future<ScanContext?> call() => _repository.loadSavedContext();
}

class SaveScanContextUseCase {
  const SaveScanContextUseCase(this._repository);

  final ScanContextRepository _repository;

  Future<void> call(ScanContext context) => _repository.saveContext(context);
}
