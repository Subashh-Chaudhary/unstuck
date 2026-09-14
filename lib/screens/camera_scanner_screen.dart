import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';
import '../models/reading_entry.dart';
import '../models/scan_context.dart';
import '../models/scanned_passage.dart';
import '../services/ocr_service.dart';
import 'passage_selection_screen.dart';

class CameraScannerScreen extends StatefulWidget {
  final Function(ReadingEntry entry) onScanCompleted;
  final VoidCallback onOpenSavedHistory;
  /// Optional scan context (book title, author, chapter, IDs).
  /// Null means the sheet will open before the camera on first scan.
  final ScanContext? scanContext;

  const CameraScannerScreen({
    super.key,
    required this.onScanCompleted,
    required this.onOpenSavedHistory,
    this.scanContext,
  });

  @override
  State<CameraScannerScreen> createState() => _CameraScannerScreenState();
}

class _CameraScannerScreenState extends State<CameraScannerScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isFlashOn = false;
  bool _isScanning = false;
  bool _showContextTip = true;
  double _zoomLevel = 1.0;
  int _selectedCameraIndex = 0;
  double _apertureHeight = 210.0;
  List<ParsedTextLine>? _activeScannedLines;

  late AnimationController _scanAnimationController;
  late Animation<double> _scanLineAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _scanAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _scanLineAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _scanAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    _checkPermissionAndInitCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? controller = _cameraController;

    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      controller.dispose();
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scanAnimationController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _checkPermissionAndInitCamera() async {
    final status = await Permission.camera.status;

    if (status.isGranted) {
      await _initCamera();
    } else if (status.isPermanentlyDenied) {
      await openAppSettings();
    } else {
      final requested = await Permission.camera.request();
      if (requested.isGranted) {
        await _initCamera();
      }
    }
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _isCameraInitialized = false;
          });
        }
        return;
      }

      if (_selectedCameraIndex >= _cameras.length) {
        _selectedCameraIndex = 0;
      }

      final camera = _cameras[_selectedCameraIndex];
      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      _cameraController = controller;

      await controller.initialize();

      if (!mounted) return;

      setState(() {
        _isCameraInitialized = true;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
        });
      }
    }
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      setState(() {
        _isFlashOn = !_isFlashOn;
      });
      return;
    }

    try {
      final newMode = _isFlashOn ? FlashMode.off : FlashMode.torch;
      await _cameraController!.setFlashMode(newMode);
      setState(() {
        _isFlashOn = !_isFlashOn;
      });
    } catch (_) {
      setState(() {
        _isFlashOn = !_isFlashOn;
      });
    }
  }

  Future<void> _toggleZoom() async {
    double nextZoom = 1.0;
    if (_zoomLevel == 1.0) {
      nextZoom = 2.0;
    } else if (_zoomLevel == 2.0) {
      nextZoom = 3.0;
    } else {
      nextZoom = 1.0;
    }

    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final maxZoom = await _cameraController!.getMaxZoomLevel();
        final minZoom = await _cameraController!.getMinZoomLevel();
        final targetZoom = nextZoom.clamp(minZoom, maxZoom);
        await _cameraController!.setZoomLevel(targetZoom);
      } catch (_) {}
    }

    setState(() {
      _zoomLevel = nextZoom;
    });
  }

  Future<void> _switchCamera() async {
    if (_cameras.length <= 1) return;
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _cameraController?.dispose();
    setState(() {
      _isCameraInitialized = false;
    });
    await _initCamera();
  }

  void _triggerScan() async {
    if (_isScanning) return;
    setState(() {
      _isScanning = true;
      _activeScannedLines = null;
    });

    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 900;
    final paddingTop = MediaQuery.of(context).padding.top;
    final paddingBottom = MediaQuery.of(context).padding.bottom;
    final topHeaderHeight = paddingTop + 60.0;
    final bottomPanelHeight = isDesktop ? 160.0 : (paddingBottom + 190.0);
    final availableHeight = size.height - topHeaderHeight - bottomPanelHeight;
    final topOffset =
        (topHeaderHeight + (availableHeight - _apertureHeight) / 2).clamp(
          topHeaderHeight + 8.0,
          size.height - bottomPanelHeight - _apertureHeight,
        );

    final frameWidth = isDesktop ? 680.0 : size.width * 0.90;
    final frameLeft = (size.width - frameWidth) / 2;
    final leftRatio = (frameLeft / size.width).clamp(0.0, 1.0);
    final rightRatio = ((frameLeft + frameWidth) / size.width).clamp(0.0, 1.0);

    final topRatio = (topOffset / size.height).clamp(0.0, 1.0);
    final bottomRatio = ((topOffset + _apertureHeight) / size.height).clamp(
      0.0,
      1.0,
    );
    final cropNormalizedRect = Rect.fromLTRB(
      leftRatio,
      topRatio,
      rightRatio,
      bottomRatio,
    );

    _scanAnimationController.repeat(reverse: true);
    final startTime = DateTime.now();

    String capturedImagePath = '';
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final xFile = await _cameraController!.takePicture();
        capturedImagePath = xFile.path;
      } catch (_) {}
    }

    final ocrService = OcrService();

    // Read the real sensor orientation from the camera controller so that
    // OcrService doesn't have to guess via the brute-force 4-rotation loop.
    final deviceOrientation = _cameraController?.value.deviceOrientation;
    final sensorRotation = _deviceOrientationToDegrees(deviceOrientation);

    final passageSelection = await ocrService.processImage(
      capturedImagePath,
      cropNormalizedRect: cropNormalizedRect,
      screenSize: size,
      sensorOrientation: sensorRotation,
    );

    if (mounted) {
      setState(() {
        _activeScannedLines = passageSelection.allParagraphs.expand((p) => p.lines).toList();
      });
    }

    final elapsedMs = DateTime.now().difference(startTime).inMilliseconds;
    if (elapsedMs < 250) {
      await Future.delayed(Duration(milliseconds: 250 - elapsedMs));
    }

    if (!mounted) return;
    _scanAnimationController.stop();
    setState(() {
      _isScanning = false;
    });

    if (passageSelection.isEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.center_focus_weak_rounded,
                color: AppColors.accentGold,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Didn't scan any text. Point the camera frame directly at the page and try again.",
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xF21E1E22),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 110),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: AppColors.accentGold.withValues(alpha: 0.5),
              width: 1,
            ),
          ),
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    final ctx = widget.scanContext;
    String bookTitle = QuickScanContext.fallbackTitle;
    String author = QuickScanContext.fallbackAuthor;
    String? chapter;

    if (ctx is BookScanContext) {
      bookTitle = ctx.bookTitle;
      author = ctx.author;
      chapter = ctx.chapter;
    }

    final newEntry = await Navigator.of(context).push<ReadingEntry>(
      MaterialPageRoute(
        builder: (context) => PassageSelectionScreen(
          initialSelection: passageSelection,
          bookTitle: bookTitle,
          author: author,
          chapter: chapter,
          scanContext: ctx,
        ),
      ),
    );

    if (newEntry != null && mounted) {
      widget.onScanCompleted(newEntry);
      Navigator.of(context).pop(newEntry);
    }
  }

  /// Converts a Flutter [DeviceOrientation] to its equivalent rotation in
  /// degrees (0, 90, 180, 270). Returns null when orientation is unknown so
  /// [OcrService] falls back to heuristic rotation detection.
  int? _deviceOrientationToDegrees(DeviceOrientation? orientation) {
    if (orientation == null) return null;
    switch (orientation) {
      case DeviceOrientation.portraitUp:
        return 0;
      case DeviceOrientation.landscapeLeft:
        return 90;
      case DeviceOrientation.portraitDown:
        return 180;
      case DeviceOrientation.landscapeRight:
        return 270;
    }
  }

  String _getScanHudMessage(double progress) {
    if (progress < 0.25) {
      return '🔍 GOOGLE LENS OCR • SEARCHING TEXT...';
    } else if (progress < 0.60) {
      return '⚡ DETECTING WORD PILLS & LINE NODES...';
    } else if (progress < 0.85) {
      return '🧠 NEURAL MESH • CLUSTERING PARAGRAPHS...';
    } else {
      return '✨ PROCESSING SCANNED PASSAGE...';
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 900;
    final paddingTop = MediaQuery.of(context).padding.top;
    final paddingBottom = MediaQuery.of(context).padding.bottom;

    // Focused narrow viewfinder aperture height for scanning specific paragraph excerpts
    final frameWidth = isDesktop ? 680.0 : size.width * 0.90;
    final frameHeight = _apertureHeight;
    final topHeaderHeight = paddingTop + 60.0;
    final bottomPanelHeight = isDesktop ? 160.0 : (paddingBottom + 190.0);
    final availableHeight = size.height - topHeaderHeight - bottomPanelHeight;
    final topOffset = (topHeaderHeight + (availableHeight - frameHeight) / 2)
        .clamp(
          topHeaderHeight + 8.0,
          size.height - bottomPanelHeight - frameHeight,
        );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Live Camera Preview Layer (Full screen background)
          Positioned.fill(child: _buildLiveCameraBackground(size)),

          // 2. Viewfinder Aperture Mask & Sleek Corner Brackets
          Positioned.fill(
            child: CustomPaint(
              painter: ViewfinderOverlayPainter(
                overlayColor: Colors.black.withValues(alpha: 0.48),
                bracketColor: _isScanning
                    ? AppColors.accentGold
                    : AppColors.primary,
                isScanning: _isScanning,
                topOffset: topOffset,
                frameWidth: frameWidth,
                frameHeight: frameHeight,
              ),
            ),
          ),

          // 3. Simulator / Demo Mode Center Visual Guide
          if (!_isCameraInitialized)
            Positioned(
              top: topOffset,
              left: (size.width - frameWidth) / 2,
              width: frameWidth,
              height: frameHeight,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  margin: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.center_focus_strong,
                        size: 38,
                        color: AppColors.primary.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'ALIGN PARAGRAPH OR STUCK PHRASE WITHIN SCANNER',
                        style: AppTypography.labelCaps.copyWith(
                          color: AppColors.primary.withValues(alpha: 0.85),
                          letterSpacing: 1.5,
                          fontSize: 11.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Demo Mode • Camera simulator ready',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.onSurfaceVariant.withValues(
                            alpha: 0.7,
                          ),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 4. Animated Line & Word Active Scanning Layer
          if (_isScanning)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _scanLineAnimation,
                builder: (context, child) {
                  return CustomPaint(
                    painter: WordLineScanOverlayPainter(
                      scanProgress: _scanLineAnimation.value,
                      topOffset: topOffset,
                      frameWidth: frameWidth,
                      frameHeight: frameHeight,
                      isScanning: _isScanning,
                      detectedLines: _activeScannedLines,
                    ),
                  );
                },
              ),
            ),

          // 5. Floating Context Guidance Tip Popup (Fixed statically below top header app bar)
          if (_showContextTip && !_isScanning)
            Positioned(
              top: paddingTop + 62.0,
              left: (size.width - frameWidth) / 2 + 16,
              width: frameWidth - 32,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xF21A1A1E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.accentGold.withValues(alpha: 0.6),
                    width: 1,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black87,
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.accentGold.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.tips_and_updates_outlined,
                        color: AppColors.accentGold,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'For better AI context, include surrounding paragraphs before & after the phrase.',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.primary,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _showContextTip = false;
                        });
                      },
                      child: Icon(
                        Icons.close,
                        size: 16,
                        color: AppColors.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 6. Dynamic Scanning HUD Status Banner (Fixed statically below top header app bar)
          if (_isScanning)
            Positioned(
              top: paddingTop + 62.0,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _scanLineAnimation,
                builder: (context, child) {
                  final message = _getScanHudMessage(_scanLineAnimation.value);
                  return Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer.withValues(
                          alpha: 0.94,
                        ),
                        borderRadius: AppSpacing.borderRadiusFull,
                        border: Border.all(
                          color: AppColors.accentGold,
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black87,
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.accentGold,
                            ),
                          ),
                          const SizedBox(width: 10),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              message,
                              key: ValueKey<String>(message),
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.primary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

          // 6. Top Bar Header Controls
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(16, paddingTop + 6, 16, 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.90),
                    Colors.black.withValues(alpha: 0.0),
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: _toggleFlash,
                      icon: Icon(
                        _isFlashOn ? Icons.flash_on : Icons.flash_off,
                        color: _isFlashOn
                            ? AppColors.accentGold
                            : AppColors.primary,
                        size: 20,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHighest.withValues(
                          alpha: 0.75,
                        ),
                        borderRadius: AppSpacing.borderRadiusFull,
                        border: Border.all(
                          color: AppColors.cardBorder.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isCameraInitialized
                                ? Icons.videocam
                                : Icons.camera_alt_outlined,
                            size: 13,
                            color: _isCameraInitialized
                                ? Colors.greenAccent
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _isCameraInitialized
                                  ? 'LIVE CAMERA ACTIVE'
                                  : 'CAMERA SCANNER',
                              style: AppTypography.labelCaps.copyWith(
                                fontSize: 10.5,
                                letterSpacing: 1.2,
                                color: AppColors.primary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_cameras.length > 1)
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            onPressed: _switchCamera,
                            icon: const Icon(
                              Icons.cameraswitch_outlined,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                        ),
                      GestureDetector(
                        onTap: _toggleZoom,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.cardBorder.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                          child: Text(
                            '${_zoomLevel.toStringAsFixed(0)}x',
                            style: AppTypography.labelCaps.copyWith(
                              color: AppColors.primary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 7. Integrated Action Panel (Anchored cleanly above bottom navigation tab bar)
          Positioned(
            bottom: isDesktop ? 24.0 : (paddingBottom + 96.0),
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Aperture height mode selector
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.cardBorder.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildApertureSegmentPill('NARROW', 140.0),
                      _buildApertureSegmentPill('STANDARD', 210.0),
                      _buildApertureSegmentPill('WIDE', 280.0),
                    ],
                  ),
                ),
                Text(
                  _isScanning
                      ? 'SCANNING TARGET APERTURE...'
                      : 'ALIGN STUCK PARAGRAPH & TAP TO SCAN',
                  style: AppTypography.labelCaps.copyWith(
                    color: _isScanning
                        ? AppColors.accentGold
                        : AppColors.onSurfaceVariant,
                    letterSpacing: 1.4,
                    fontSize: 10.5,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _triggerScan,
                  child: Container(
                    width: 68,
                    height: 68,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _isScanning
                            ? AppColors.accentGold
                            : AppColors.primary,
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (_isScanning
                                      ? AppColors.accentGold
                                      : AppColors.primaryContainer)
                                  .withValues(alpha: 0.4),
                          blurRadius: 24,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _isScanning
                            ? AppColors.accentGold
                            : AppColors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.auto_awesome,
                        size: 30,
                        color: _isScanning
                            ? Colors.black
                            : AppColors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveCameraBackground(Size size) {
    if (_isCameraInitialized && _cameraController != null) {
      final previewSize = _cameraController!.value.previewSize;
      double width = size.width;
      double height = size.height;

      if (previewSize != null) {
        final double sensorAspectRatio = previewSize.height / previewSize.width;
        width = size.width;
        height = size.width / sensorAspectRatio;

        if (height < size.height) {
          height = size.height;
          width = size.height * sensorAspectRatio;
        }
      }

      return ClipRect(
        child: OverflowBox(
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          child: SizedBox(
            width: width,
            height: height,
            child: CameraPreview(_cameraController!),
          ),
        ),
      );
    }

    return Container(color: const Color(0xFF0C0C0E));
  }

  Widget _buildApertureSegmentPill(String label, double heightVal) {
    final isSelected = (_apertureHeight - heightVal).abs() < 1.0;

    return GestureDetector(
      onTap: () {
        setState(() {
          _apertureHeight = heightVal;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentGold : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: AppTypography.labelCaps.copyWith(
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
            color: isSelected
                ? Colors.black
                : AppColors.primary.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }
}

/// Custom painter to draw semi-transparent vignette mask with a clear rounded cutout frame and gold corner brackets
class ViewfinderOverlayPainter extends CustomPainter {
  final Color overlayColor;
  final Color bracketColor;
  final bool isScanning;
  final double topOffset;
  final double frameWidth;
  final double frameHeight;

  ViewfinderOverlayPainter({
    required this.overlayColor,
    required this.bracketColor,
    required this.isScanning,
    required this.topOffset,
    required this.frameWidth,
    required this.frameHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      (size.width - frameWidth) / 2,
      topOffset,
      frameWidth,
      frameHeight,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(16));

    // Dark semi-transparent background overlay with transparent cutout hole
    final backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final cutoutPath = Path()..addRRect(rrect);
    final overlayPath = Path.combine(
      PathOperation.difference,
      backgroundPath,
      cutoutPath,
    );

    final paint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(overlayPath, paint);

    // Frame outer subtle stroke
    final borderPaint = Paint()
      ..color = bracketColor.withValues(alpha: isScanning ? 0.65 : 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(rrect, borderPaint);

    // Corner brackets (L-shapes at all 4 corners of the cutout)
    final bracketPaint = Paint()
      ..color = bracketColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    const cornerLength = 28.0;
    final left = rect.left;
    final top = rect.top;
    final right = rect.right;
    final bottom = rect.bottom;
    const rad = 16.0;

    // Top-Left corner bracket
    canvas.drawPath(
      Path()
        ..moveTo(left, top + rad + cornerLength)
        ..lineTo(left, top + rad)
        ..arcToPoint(
          Offset(left + rad, top),
          radius: const Radius.circular(rad),
        )
        ..lineTo(left + rad + cornerLength, top),
      bracketPaint,
    );

    // Top-Right corner bracket
    canvas.drawPath(
      Path()
        ..moveTo(right - rad - cornerLength, top)
        ..lineTo(right - rad, top)
        ..arcToPoint(
          Offset(right, top + rad),
          radius: const Radius.circular(rad),
        )
        ..lineTo(right, top + rad + cornerLength),
      bracketPaint,
    );

    // Bottom-Left corner bracket
    canvas.drawPath(
      Path()
        ..moveTo(left, bottom - rad - cornerLength)
        ..lineTo(left, bottom - rad)
        ..arcToPoint(
          Offset(left + rad, bottom),
          radius: const Radius.circular(rad),
        )
        ..lineTo(left + rad + cornerLength, bottom),
      bracketPaint,
    );

    // Bottom-Right corner bracket
    canvas.drawPath(
      Path()
        ..moveTo(right - rad - cornerLength, bottom)
        ..lineTo(right - rad, bottom)
        ..arcToPoint(
          Offset(right, bottom - rad),
          radius: const Radius.circular(rad),
        )
        ..lineTo(right, bottom - rad - cornerLength),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant ViewfinderOverlayPainter oldDelegate) {
    return oldDelegate.overlayColor != overlayColor ||
        oldDelegate.bracketColor != bracketColor ||
        oldDelegate.isScanning != isScanning ||
        oldDelegate.topOffset != topOffset ||
        oldDelegate.frameWidth != frameWidth ||
        oldDelegate.frameHeight != frameHeight;
  }
}

/// Custom painter for Google Lens-grade text scanning animation featuring real OCR bounding box mapping,
/// dynamic organic word morphing, 3D radial radar waves, AI neural constellation mesh, and sparkle particles.
class WordLineScanOverlayPainter extends CustomPainter {
  final double scanProgress;
  final double topOffset;
  final double frameWidth;
  final double frameHeight;
  final bool isScanning;
  final List<ParsedTextLine>? detectedLines;

  WordLineScanOverlayPainter({
    required this.scanProgress,
    required this.topOffset,
    required this.frameWidth,
    required this.frameHeight,
    required this.isScanning,
    this.detectedLines,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!isScanning) return;

    final frameLeft = (size.width - frameWidth) / 2;
    final frameRect = Rect.fromLTWH(frameLeft, topOffset, frameWidth, frameHeight);
    final frameRRect = RRect.fromRectAndRadius(frameRect, const Radius.circular(16.0));

    // STRICT APERTURE FRAME CLIPPING: ABSOLUTELY NOTHING PAINTS OUTSIDE THE APERTURE FRAME BORDER
    canvas.save();
    canvas.clipRRect(frameRRect);

    const marginVertical = 14.0;
    final availableHeight = frameHeight - (marginVertical * 2);
    final laserY = (topOffset + marginVertical + (scanProgress * availableHeight))
        .clamp(topOffset + 4.0, topOffset + frameHeight - 4.0);

    final centerX = frameLeft + frameWidth / 2;
    final centerY = topOffset + frameHeight / 2;

    // ==========================================
    // 1. RADIAL RADAR WAVE RIPPLES (Google Lens 3D Depth Radar)
    // ==========================================
    final maxRadius =
        math.sqrt(frameWidth * frameWidth + frameHeight * frameHeight) / 1.8;
    for (int r = 0; r < 3; r++) {
      final ringProgress = ((scanProgress + (r * 0.33)) % 1.0);
      final radius = ringProgress * maxRadius;
      final ringAlpha = (1.0 - ringProgress).clamp(0.0, 0.45);

      final radarPaint = Paint()
        ..color = AppColors.accentGold.withValues(alpha: ringAlpha * 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawCircle(Offset(centerX, centerY), radius, radarPaint);
    }

    // ==========================================
    // 2. SWEEPING LIGHT CURTAIN (Laser Trail)
    // ==========================================
    const trailHeight = 44.0;
    final trailRect = Rect.fromLTRB(
      frameLeft + 8,
      (laserY - trailHeight).clamp(topOffset + 4, topOffset + frameHeight - 4),
      frameLeft + frameWidth - 8,
      laserY.clamp(topOffset + 4, topOffset + frameHeight - 4),
    );
    final trailPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.accentGold.withValues(alpha: 0.0),
          AppColors.accentGold.withValues(alpha: 0.28),
        ],
      ).createShader(trailRect);
    canvas.drawRect(trailRect, trailPaint);

    final wordCentersPerLine = <List<Offset>>[];

    if (detectedLines != null && detectedLines!.isNotEmpty) {
      // ==========================================
      // USE REAL OCR BOUNDING BOXES FOR WORD PILLS!
      // ==========================================
      final lines = detectedLines!;
      final minTop = lines.map<double>((l) => l.boundingBox.top).reduce(math.min);
      final maxBottom = lines.map<double>((l) => l.boundingBox.bottom).reduce(math.max);
      final totalOcrHeight = (maxBottom - minTop).clamp(1.0, 10000.0);

      for (int i = 0; i < lines.length; i++) {
        final line = lines[i];
        final normLineTop = (line.boundingBox.top - minTop) / totalOcrHeight;
        final lineY =
            topOffset +
            marginVertical +
            (normLineTop * availableHeight).clamp(0.0, availableHeight);
        final lineTop = lineY - 10;
        final lineBottom = lineY + 10;

        final isBeamTouching =
            (laserY >= lineTop - 14 && laserY <= lineBottom + 14);
        final isScannedPast = laserY > lineBottom + 14;

        final lineCenters = <Offset>[];
        final words = line.words;

        if (words.isNotEmpty) {
          final minLeft = words.map<double>((w) => w.boundingBox.left).reduce(math.min);
          final maxRight = words.map<double>((w) => w.boundingBox.right).reduce(math.max);
          final totalOcrWidth = (maxRight - minLeft).clamp(1.0, 10000.0);

          for (int wIdx = 0; wIdx < words.length; wIdx++) {
            final word = words[wIdx];
            final normLeft = (word.boundingBox.left - minLeft) / totalOcrWidth;
            final normWidth = word.boundingBox.width / totalOcrWidth;

            final wLeft = frameLeft + 20 + normLeft * (frameWidth - 40);
            final wWidth = (normWidth * (frameWidth - 40)).clamp(28.0, 200.0);

            _drawSingleWordPill(
              canvas: canvas,
              wordRect: Rect.fromLTWH(wLeft, lineTop, wWidth, 20),
              isBeamTouching: isBeamTouching,
              isScannedPast: isScannedPast,
              scanProgress: scanProgress,
              lineIndex: i,
              wordIndex: wIdx,
              totalWordsOnLine: words.length,
              laserY: laserY,
              lineTop: lineTop,
              lineCenters: lineCenters,
            );
          }
        }
        wordCentersPerLine.add(lineCenters);
      }
    } else {
      // ==========================================
      // ORGANIC FLUID SCANNING WORD PILLS (DYNAMIC MORPHING)
      // ==========================================
      const double lineStep = 32.0;
      final lineCount = (availableHeight / lineStep).floor().clamp(3, 7);
      final actualSpacing = availableHeight / lineCount;

      for (int i = 0; i < lineCount; i++) {
        // Dynamic organic vertical float
        final lineFloat =
            math.sin(scanProgress * math.pi * 3.0 + i * 1.2) * 3.0;
        final lineY =
            topOffset +
            marginVertical +
            (i + 0.5) * actualSpacing +
            lineFloat;
        final lineTop = lineY - 10;
        final lineBottom = lineY + 10;

        final isBeamTouching =
            (laserY >= lineTop - 14 && laserY <= lineBottom + 14);
        final isScannedPast = laserY > lineBottom + 14;

        final wordWidths = _getWordWidthsForLine(i);
        double currentX = frameLeft + 20;
        final lineCenters = <Offset>[];

        for (int wIdx = 0; wIdx < wordWidths.length; wIdx++) {
          // Dynamic organic width pulse
          final widthPulse =
              math.sin(scanProgress * math.pi * 4.0 + wIdx * 1.5 + i) * 5.0;
          final wWidth = (wordWidths[wIdx] + widthPulse).clamp(25.0, 180.0);
          if (currentX + wWidth > frameLeft + frameWidth - 20) break;

          _drawSingleWordPill(
            canvas: canvas,
            wordRect: Rect.fromLTWH(currentX, lineTop, wWidth, 20),
            isBeamTouching: isBeamTouching,
            isScannedPast: isScannedPast,
            scanProgress: scanProgress,
            lineIndex: i,
            wordIndex: wIdx,
            totalWordsOnLine: wordWidths.length,
            laserY: laserY,
            lineTop: lineTop,
            lineCenters: lineCenters,
          );

          currentX += wWidth + 9;
        }
        wordCentersPerLine.add(lineCenters);
      }
    }

    // ==========================================
    // 4. AI NEURAL NETWORK CONSTELLATION MESH
    // ==========================================
    final meshPaint = Paint()
      ..color = AppColors.accentGold.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final dotPaint = Paint()
      ..color = AppColors.accentGold
      ..style = PaintingStyle.fill;

    for (int l = 0; l < wordCentersPerLine.length - 1; l++) {
      final lineA = wordCentersPerLine[l];
      final lineB = wordCentersPerLine[l + 1];

      for (int a = 0; a < lineA.length; a++) {
        for (int b = 0; b < lineB.length; b++) {
          final dist = (lineA[a] - lineB[b]).distance;
          if (dist < 75.0) {
            canvas.drawLine(lineA[a], lineB[b], meshPaint);
            final midPoint = Offset(
              (lineA[a].dx + lineB[b].dx) / 2,
              (lineA[a].dy + lineB[b].dy) / 2,
            );
            canvas.drawCircle(midPoint, 1.6, dotPaint);
          }
        }
      }
    }

    // ==========================================
    // 5. DYNAMIC FLOATING SPARKLES CONSTELLATION
    // ==========================================
    for (int p = 0; p < 8; p++) {
      final sparkX =
          frameLeft +
          24 +
          ((p * 73 + (scanProgress * 150)) % (frameWidth - 48));
      final sparkY =
          topOffset +
          10 +
          (((scanProgress * 220 + p * 45) % availableHeight));
      final sparkAlpha = (math.sin(scanProgress * math.pi * 6 + p) * 0.5 + 0.5)
          .clamp(0.2, 0.9);

      canvas.drawCircle(
        Offset(sparkX, sparkY),
        1.8,
        Paint()..color = Colors.white.withValues(alpha: sparkAlpha),
      );
    }

    // ==========================================
    // 6. MAIN DUAL-LAYER LASER BEAM
    // ==========================================
    final laserLinePaint = Paint()
      ..color = AppColors.accentGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(frameLeft + 12, laserY),
      Offset(frameLeft + frameWidth - 12, laserY),
      laserLinePaint,
    );

    final corePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(frameLeft + 20, laserY),
      Offset(frameLeft + frameWidth - 20, laserY),
      corePaint,
    );

    canvas.restore();
  }

  void _drawSingleWordPill({
    required Canvas canvas,
    required Rect wordRect,
    required bool isBeamTouching,
    required bool isScannedPast,
    required double scanProgress,
    required int lineIndex,
    required int wordIndex,
    required int totalWordsOnLine,
    required double laserY,
    required double lineTop,
    required List<Offset> lineCenters,
  }) {
    // Dynamic scale pulse on beam touch
    double scale = 1.0;
    if (isBeamTouching) {
      scale = 1.0 + (math.sin(scanProgress * math.pi * 6 + wordIndex) * 0.08);
    }

    final center = wordRect.center;
    final scaledRect = Rect.fromCenter(
      center: center,
      width: wordRect.width * scale,
      height: wordRect.height * scale,
    );
    final rrect = RRect.fromRectAndRadius(scaledRect, const Radius.circular(7));
    lineCenters.add(center);

    if (isBeamTouching) {
      final beamProgressOnLine = ((laserY - (lineTop - 14)) / 36.0).clamp(
        0.0,
        1.0,
      );
      final wordActivationThreshold = (wordIndex + 1) / totalWordsOnLine;
      final isWordActive =
          beamProgressOnLine >= (wordActivationThreshold - 0.45);

      if (isWordActive) {
        // Active glowing word pill
        final pillGlowPaint = Paint()
          ..color = AppColors.accentGold.withValues(alpha: 0.75)
          ..style = PaintingStyle.fill;
        canvas.drawRRect(rrect, pillGlowPaint);

        final borderPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8;
        canvas.drawRRect(rrect, borderPaint);

        final textBar = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            scaledRect.left + 5,
            scaledRect.top + 7,
            scaledRect.width - 10,
            6,
          ),
          const Radius.circular(3),
        );
        canvas.drawRRect(textBar, Paint()..color = Colors.white);

        // Particle spark rising from active pill
        final sparkY =
            scaledRect.top - 4 - ((scanProgress * 20 + wordIndex * 3) % 8);
        canvas.drawCircle(
          Offset(scaledRect.right - 4, sparkY),
          2.2,
          Paint()..color = Colors.white,
        );
      } else {
        final prepPaint = Paint()
          ..color = AppColors.accentGold.withValues(alpha: 0.20)
          ..style = PaintingStyle.fill;
        canvas.drawRRect(rrect, prepPaint);
      }
    } else if (isScannedPast) {
      final scannedPillPaint = Paint()
        ..color = AppColors.accentGold.withValues(alpha: 0.22)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(rrect, scannedPillPaint);

      final scannedBorderPaint = Paint()
        ..color = AppColors.accentGold.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawRRect(rrect, scannedBorderPaint);

      final textLinePaint = Paint()
        ..color = AppColors.accentGold
        ..style = PaintingStyle.fill;
      final innerBar = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          scaledRect.left + 5,
          scaledRect.top + 8,
          scaledRect.width - 10,
          4,
        ),
        const Radius.circular(2),
      );
      canvas.drawRRect(innerBar, textLinePaint);

      _drawPillCornerTicks(canvas, scaledRect, AppColors.accentGold);
    } else {
      final inactivePillPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.06)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(rrect, inactivePillPaint);

      final pendingBorderPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9;
      canvas.drawRRect(rrect, pendingBorderPaint);

      final pendingBar = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          scaledRect.left + 5,
          scaledRect.top + 8,
          scaledRect.width - 10,
          4,
        ),
        const Radius.circular(2),
      );
      canvas.drawRRect(
        pendingBar,
        Paint()..color = Colors.white.withValues(alpha: 0.12),
      );
    }
  }

  void _drawPillCornerTicks(Canvas canvas, Rect rect, Color color) {
    final tickPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const t = 4.0;
    canvas.drawLine(
      Offset(rect.left, rect.top + t),
      Offset(rect.left, rect.top),
      tickPaint,
    );
    canvas.drawLine(
      Offset(rect.left, rect.top),
      Offset(rect.left + t, rect.top),
      tickPaint,
    );

    canvas.drawLine(
      Offset(rect.right - t, rect.top),
      Offset(rect.right, rect.top),
      tickPaint,
    );
    canvas.drawLine(
      Offset(rect.right, rect.top),
      Offset(rect.right, rect.top + t),
      tickPaint,
    );

    canvas.drawLine(
      Offset(rect.left, rect.bottom - t),
      Offset(rect.left, rect.bottom),
      tickPaint,
    );
    canvas.drawLine(
      Offset(rect.left, rect.bottom),
      Offset(rect.left + t, rect.bottom),
      tickPaint,
    );

    canvas.drawLine(
      Offset(rect.right - t, rect.bottom),
      Offset(rect.right, rect.bottom),
      tickPaint,
    );
    canvas.drawLine(
      Offset(rect.right, rect.bottom),
      Offset(rect.right, rect.bottom - t),
      tickPaint,
    );
  }

  List<double> _getWordWidthsForLine(int lineIndex) {
    final patterns = [
      [58.0, 92.0, 44.0, 102.0, 72.0, 55.0],
      [82.0, 46.0, 118.0, 54.0, 88.0],
      [48.0, 96.0, 64.0, 76.0, 108.0, 44.0],
      [92.0, 54.0, 70.0, 122.0, 60.0],
      [64.0, 112.0, 48.0, 86.0, 74.0, 46.0],
      [98.0, 54.0, 80.0, 64.0, 102.0],
    ];
    return patterns[lineIndex % patterns.length];
  }

  @override
  bool shouldRepaint(covariant WordLineScanOverlayPainter oldDelegate) {
    return oldDelegate.scanProgress != scanProgress ||
        oldDelegate.isScanning != isScanning ||
        oldDelegate.topOffset != topOffset ||
        oldDelegate.frameWidth != frameWidth ||
        oldDelegate.frameHeight != frameHeight ||
        oldDelegate.detectedLines != detectedLines;
  }
}
