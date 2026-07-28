import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';
import '../models/reading_entry.dart';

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
  double _zoomLevel = 1.0;
  int _selectedCameraIndex = 0;

  late AnimationController _scanAnimationController;
  late Animation<double> _scanLineAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _scanAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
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
        ResolutionPreset.medium,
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

    _scanAnimationController.repeat(reverse: true);

    // Try capturing a photo frame if camera is live
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        await _cameraController!.takePicture();
      } catch (_) {}
    }

    // AI scanning processing delay
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;
    _scanAnimationController.stop();
    setState(() {
      _isScanning = false;
    });

    // Create newly scanned entry from camera capture / dummy content
    final newEntry = ReadingEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: 'JUST NOW · LIVE SCAN',
      bookTitle: 'Meditations',
      author: 'Marcus Aurelius',
      chapter: 'Book V • Stoic Principles',
      content:
          '"The soul becomes dyed with the color of its thoughts. Habituate your mind to noble reflections."',
      analysis:
          'Marcus Aurelius argues that persistent internal monologue directly sculpts emotional resilience and character integrity.',
      plainEnglishMeaning:
          'Your thoughts dictate your character. Repeated positive and disciplined thinking builds an unshakeable mind.',
      tags: ['Stoicism', 'Mindset', 'Camera Scan'],
      type: EntryType.quote,
      isBookmarked: true,
    );

    widget.onScanCompleted(newEntry);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 1. Live Camera Feed Background (or dark background fallback)
          Positioned.fill(
            child: _buildLiveCameraBackground(size),
          ),

          // 2. Dark Overlay & Static Book Page Card Container
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.35),
              child: Stack(
                children: [
                  // Book Page Background Pattern / Dummy Content Card
                  Center(
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: isDesktop ? 600 : size.width * 0.85,
                        maxHeight: size.height * 0.65,
                      ),
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: const Color(0xE618181B), // 90% opacity dark surface
                        borderRadius: AppSpacing.borderRadiusLg,
                        border: Border.all(
                          color: _isScanning
                              ? AppColors.accentGold
                              : AppColors.cardBorder,
                          width: _isScanning ? 1.5 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _isScanning
                                ? AppColors.accentGold.withValues(alpha: 0.25)
                                : Colors.black54,
                            blurRadius: 24,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _isScanning
                                      ? AppColors.accentGold
                                      : (_isCameraInitialized
                                          ? Colors.greenAccent
                                          : AppColors.outlineVariant),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isCameraInitialized
                                    ? 'LIVE CAMERA ACTIVE · PAGE DETECTED'
                                    : 'BOOK PAGE TEXT DETECTED',
                                style: AppTypography.labelCaps.copyWith(
                                  color: _isScanning
                                      ? AppColors.accentGold
                                      : AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            '"The soul becomes dyed with the color of its thoughts. Habituate your mind to noble reflections."',
                            style: AppTypography.excerptItalic.copyWith(
                              fontSize: isDesktop ? 24 : 19,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '— Marcus Aurelius, Meditations Book V',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.onSurfaceVariant,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Animated Scanning Line Effect
                  if (_isScanning)
                    AnimatedBuilder(
                      animation: _scanLineAnimation,
                      builder: (context, child) {
                        return Positioned(
                          top: size.height * 0.2 +
                              (_scanLineAnimation.value * (size.height * 0.45)),
                          left: 20,
                          right: 20,
                          child: Container(
                            height: 2,
                            decoration: BoxDecoration(
                              color: AppColors.accentGold,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.accentGold,
                                  blurRadius: 12,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                  // Focus Frame Brackets
                  Center(
                    child: Container(
                      width: isDesktop ? 640 : size.width * 0.88,
                      height: size.height * 0.68,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Top App Bar Controls
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.of(context).padding.top + 8,
                16,
                12,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background.withValues(alpha: 0.95),
                    AppColors.background.withValues(alpha: 0.0),
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: _toggleFlash,
                    icon: Icon(
                      _isFlashOn ? Icons.flash_on : Icons.flash_off,
                      color: _isFlashOn
                          ? AppColors.accentGold
                          : AppColors.primary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHighest
                          .withValues(alpha: 0.8),
                      borderRadius: AppSpacing.borderRadiusFull,
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isCameraInitialized
                              ? Icons.videocam
                              : Icons.menu_book,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isCameraInitialized
                              ? 'Reading: Meditations (Live Camera)'
                              : 'Reading: Meditations',
                          style: AppTypography.headlineSmall.copyWith(
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_cameras.length > 1)
                        IconButton(
                          onPressed: _switchCamera,
                          icon: const Icon(
                            Icons.cameraswitch_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                      IconButton(
                        onPressed: _toggleZoom,
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceContainerHighest,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${_zoomLevel.toStringAsFixed(0)}x',
                            style: AppTypography.labelCaps.copyWith(
                              color: AppColors.primary,
                              fontSize: 10,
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

          // 4. Scanning Overlay Status Banner
          if (_isScanning)
            Positioned(
              top: MediaQuery.of(context).padding.top + 70,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer.withValues(alpha: 0.95),
                    borderRadius: AppSpacing.borderRadiusFull,
                    border: Border.all(color: AppColors.accentGold),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black45,
                        blurRadius: 16,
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
                          strokeWidth: 2,
                          color: AppColors.accentGold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Analyzing excerpt with Gemini AI...',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.primary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 5. Bottom Controls & Shutter Button
          Positioned(
            bottom: isDesktop ? 40 : 100,
            left: 0,
            right: 0,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _isScanning ? 'SCANNING PAGE...' : 'TAP TO SCAN & EXPLAIN',
                    style: AppTypography.labelCaps.copyWith(
                      color: _isScanning
                          ? AppColors.accentGold
                          : AppColors.primaryFixedDim,
                      letterSpacing: 2.0,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: _triggerScan,
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryContainer
                                .withValues(alpha: 0.4),
                            blurRadius: 28,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.auto_awesome,
                        size: 34,
                        color: AppColors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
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
      color: AppColors.surfaceContainerLowest,
    );
  }
}
