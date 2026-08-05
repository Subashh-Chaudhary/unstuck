import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';
import '../models/reading_entry.dart';
import '../services/ocr_service.dart';
import 'passage_selection_screen.dart';

class CameraScannerScreen extends StatefulWidget {
  final Function(ReadingEntry entry) onScanCompleted;
  final VoidCallback onOpenSavedHistory;

  const CameraScannerScreen({
    super.key,
    required this.onScanCompleted,
    required this.onOpenSavedHistory,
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
    });

    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 900;
    final paddingTop = MediaQuery.of(context).padding.top;
    final paddingBottom = MediaQuery.of(context).padding.bottom;
    final topHeaderHeight = paddingTop + 60.0;
    final bottomPanelHeight = isDesktop ? 160.0 : (paddingBottom + 190.0);
    final availableHeight = size.height - topHeaderHeight - bottomPanelHeight;
    final topOffset = (topHeaderHeight + (availableHeight - _apertureHeight) / 2)
        .clamp(topHeaderHeight + 8.0, size.height - bottomPanelHeight - _apertureHeight);

    final frameWidth = isDesktop ? 680.0 : size.width * 0.90;
    final frameLeft = (size.width - frameWidth) / 2;
    final leftRatio = (frameLeft / size.width).clamp(0.0, 1.0);
    final rightRatio = ((frameLeft + frameWidth) / size.width).clamp(0.0, 1.0);

    final topRatio = (topOffset / size.height).clamp(0.0, 1.0);
    final bottomRatio = ((topOffset + _apertureHeight) / size.height).clamp(0.0, 1.0);
    final cropNormalizedRect = Rect.fromLTRB(leftRatio, topRatio, rightRatio, bottomRatio);

    _scanAnimationController.repeat(reverse: true);

    String capturedImagePath = '';
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final xFile = await _cameraController!.takePicture();
        capturedImagePath = xFile.path;
      } catch (_) {}
    }

    final ocrService = OcrService();
    final passageSelection = await ocrService.processImage(
      capturedImagePath,
      cropNormalizedRect: cropNormalizedRect,
      screenSize: size,
    );

    if (!mounted) return;
    _scanAnimationController.stop();
    setState(() {
      _isScanning = false;
    });

    final newEntry = await Navigator.of(context).push<ReadingEntry>(
      MaterialPageRoute(
        builder: (context) => PassageSelectionScreen(
          initialSelection: passageSelection,
        ),
      ),
    );

    if (newEntry != null && mounted) {
      widget.onScanCompleted(newEntry);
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
        .clamp(topHeaderHeight + 8.0, size.height - bottomPanelHeight - frameHeight);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Live Camera Preview Layer (Full screen background)
          Positioned.fill(
            child: _buildLiveCameraBackground(size),
          ),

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
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
                          color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 4. Animated Laser Scan Line
          if (_isScanning)
            AnimatedBuilder(
              animation: _scanLineAnimation,
              builder: (context, child) {
                final currentY = topOffset + 10 + (_scanLineAnimation.value * (frameHeight - 20));
                final startX = (size.width - frameWidth) / 2;

                return Positioned(
                  top: currentY,
                  left: startX + 16,
                  width: frameWidth - 32,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.accentGold,
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accentGold.withValues(alpha: 0.9),
                          blurRadius: 18,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

          // 5. Floating Context Guidance Tip Popup (Fixed statically below top header app bar)
          if (_showContextTip && !_isScanning)
            Positioned(
              top: paddingTop + 62.0,
              left: (size.width - frameWidth) / 2 + 16,
              width: frameWidth - 32,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                    )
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
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 6. Floating Status Banner (Fixed statically below top header app bar)
          if (_isScanning)
            Positioned(
              top: paddingTop + 62.0,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer.withValues(alpha: 0.94),
                    borderRadius: AppSpacing.borderRadiusFull,
                    border: Border.all(color: AppColors.accentGold, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black87,
                        blurRadius: 16,
                        spreadRadius: 2,
                      )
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
                      Text(
                        'Analyzing page with Gemini AI...',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),



          // 6. Top Bar Header Controls
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                16,
                paddingTop + 6,
                16,
                12,
              ),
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
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHighest
                            .withValues(alpha: 0.75),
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
                              color: AppColors.cardBorder.withValues(alpha: 0.5),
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
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
                          color: (_isScanning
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

    return Container(
      color: const Color(0xFF0C0C0E),
    );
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
            color: isSelected ? Colors.black : AppColors.primary.withValues(alpha: 0.8),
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
    final overlayPath =
        Path.combine(PathOperation.difference, backgroundPath, cutoutPath);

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
        ..arcToPoint(Offset(left + rad, top),
            radius: const Radius.circular(rad))
        ..lineTo(left + rad + cornerLength, top),
      bracketPaint,
    );

    // Top-Right corner bracket
    canvas.drawPath(
      Path()
        ..moveTo(right - rad - cornerLength, top)
        ..lineTo(right - rad, top)
        ..arcToPoint(Offset(right, top + rad),
            radius: const Radius.circular(rad))
        ..lineTo(right, top + rad + cornerLength),
      bracketPaint,
    );

    // Bottom-Left corner bracket
    canvas.drawPath(
      Path()
        ..moveTo(left, bottom - rad - cornerLength)
        ..lineTo(left, bottom - rad)
        ..arcToPoint(Offset(left + rad, bottom),
            radius: const Radius.circular(rad))
        ..lineTo(left + rad + cornerLength, bottom),
      bracketPaint,
    );

    // Bottom-Right corner bracket
    canvas.drawPath(
      Path()
        ..moveTo(right - rad - cornerLength, bottom)
        ..lineTo(right - rad, bottom)
        ..arcToPoint(Offset(right, bottom - rad),
            radius: const Radius.circular(rad))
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
