import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/dependency_injection.dart';
import '../../../../models/reading_entry.dart';
import '../../../../models/scan_context.dart';
import '../../../../screens/camera_scanner_screen.dart';
import '../cubit/scan_cubit.dart';

/// Page entrypoint for Camera Scan following VGV architecture.
/// Wraps [ScanView] with [BlocProvider<ScanCubit>].
class ScanPage extends StatelessWidget {
  const ScanPage({
    super.key,
    this.scanContext,
    this.onScanCompleted,
    this.onOpenSavedHistory,
  });

  final ScanContext? scanContext;
  final ValueChanged<ReadingEntry>? onScanCompleted;
  final VoidCallback? onOpenSavedHistory;

  static Route<ReadingEntry?> route({
    ScanContext? scanContext,
    ValueChanged<ReadingEntry>? onScanCompleted,
    VoidCallback? onOpenSavedHistory,
  }) {
    return MaterialPageRoute<ReadingEntry?>(
      builder: (_) => ScanPage(
        scanContext: scanContext,
        onScanCompleted: onScanCompleted,
        onOpenSavedHistory: onOpenSavedHistory,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ScanCubit(
        scanContextRepository: AppContainer.instance.scanContextRepository,
      )..initContext(),
      child: ScanView(
        scanContext: scanContext,
        onScanCompleted: onScanCompleted,
        onOpenSavedHistory: onOpenSavedHistory,
      ),
    );
  }
}

/// The presentation view for Scan.
class ScanView extends StatelessWidget {
  const ScanView({
    super.key,
    this.scanContext,
    this.onScanCompleted,
    this.onOpenSavedHistory,
  });

  final ScanContext? scanContext;
  final ValueChanged<ReadingEntry>? onScanCompleted;
  final VoidCallback? onOpenSavedHistory;

  @override
  Widget build(BuildContext context) {
    return CameraScannerScreen(
      scanContext: scanContext,
      onScanCompleted: onScanCompleted ?? (_) {},
      onOpenSavedHistory: onOpenSavedHistory ?? () {},
    );
  }
}
