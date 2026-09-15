import 'package:equatable/equatable.dart';
import '../../../../models/reading_entry.dart';
import '../../../../models/scan_context.dart';

sealed class ScanState extends Equatable {
  const ScanState();

  @override
  List<Object?> get props => [];
}

final class ScanInitial extends ScanState {
  const ScanInitial();
}

final class ScanContextReady extends ScanState {
  const ScanContextReady(this.context);

  final ScanContext context;

  @override
  List<Object?> get props => [context];
}

final class ScanProcessing extends ScanState {
  const ScanProcessing();
}

final class ScanSuccess extends ScanState {
  const ScanSuccess(this.entry);

  final ReadingEntry entry;

  @override
  List<Object?> get props => [entry];
}

final class ScanError extends ScanState {
  const ScanError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
