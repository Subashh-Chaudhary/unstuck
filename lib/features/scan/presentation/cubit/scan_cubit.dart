import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../models/reading_entry.dart';
import '../../../../models/scan_context.dart';
import '../../domain/repositories/scan_context_repository.dart';
import '../../domain/usecases/scan_context_usecases.dart';
import 'scan_state.dart';

class ScanCubit extends Cubit<ScanState> {
  ScanCubit({
    required ScanContextRepository scanContextRepository,
    LoadSavedScanContextUseCase? loadSavedContext,
    SaveScanContextUseCase? saveContext,
  })  : _loadSavedContext = loadSavedContext ?? LoadSavedScanContextUseCase(scanContextRepository),
        _saveContext = saveContext ?? SaveScanContextUseCase(scanContextRepository),
        super(const ScanInitial());

  final LoadSavedScanContextUseCase _loadSavedContext;
  final SaveScanContextUseCase _saveContext;

  Future<void> initContext() async {
    try {
      final context = await _loadSavedContext();
      if (context != null) {
        emit(ScanContextReady(context));
      } else {
        emit(const ScanContextReady(QuickScanContext()));
      }
    } catch (_) {
      emit(const ScanContextReady(QuickScanContext()));
    }
  }

  Future<void> updateContext(ScanContext context) async {
    emit(ScanContextReady(context));
    try {
      await _saveContext(context);
    } catch (_) {}
  }

  void startProcessing() {
    emit(const ScanProcessing());
  }

  void completeScan(ReadingEntry entry) {
    emit(ScanSuccess(entry));
  }

  void failScan(String error) {
    emit(ScanError(error));
  }
}
