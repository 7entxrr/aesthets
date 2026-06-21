import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:aesthets/core/ai/onnx_service.dart';
import 'package:aesthets/upload_screen.dart';
import 'package:image/image.dart' as img;
import 'package:aesthets/gallery_screen.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  bool _hasCameraPermission = false;
  bool _checkingPermission = true;
  String _activeZoom = '1x';
  String _activeMode = 'PHOTO';

  // Overlay image settings
  File? _uploadedImage;
  double _overlayOpacity = 0.4; // Default to 40% opacity
  bool _isRemovingBackground = false;
  double _overlayYOffset = 0.0;

  // Flash, Night, and RAW settings
  FlashMode _flashMode = FlashMode.off;
  bool _isNightMode = false;
  bool _isRawMode = false;

  Future<void> _removeBackground() async {
    if (_uploadedImage == null) return;
    setState(() {
      _isRemovingBackground = true;
    });

    try {
      final modnetBytes = await OnnxService.getOrLoadModnetBytes();
      
      final resultBytes = await compute(
        runBackgroundRemovalPipeline,
        BackgroundRemovalInput(
          imagePath: _uploadedImage!.path,
          modnetModelBytes: modnetBytes,
        ),
      );

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/bg_removed_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(resultBytes);

      // Diagnostic check: count transparency ratio
      final decoded = img.decodePng(resultBytes);
      int opaqueCount = 0;
      int transparentCount = 0;
      if (decoded != null) {
        for (final pixel in decoded) {
          if (pixel.a > 127) {
            opaqueCount++;
          } else {
            transparentCount++;
          }
        }
      }
      final totalPixels = opaqueCount + transparentCount;
      final transparencyPercentage = totalPixels > 0 
          ? (transparentCount / totalPixels * 100).toStringAsFixed(1)
          : "0.0";

      if (mounted) {
        setState(() {
          _uploadedImage = file;
          _isRemovingBackground = false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Background removed successfully! ($transparencyPercentage% transparent)',
              style: GoogleFonts.lexend(color: Colors.black, fontWeight: FontWeight.bold),
            ),
            backgroundColor: const Color(0xFFFFD60A),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error removing background: $e');
      if (mounted) {
        setState(() {
          _isRemovingBackground = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to remove background: $e',
              style: GoogleFonts.lexend(color: Colors.white),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _pickOverlayImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null && mounted) {
        setState(() {
          _uploadedImage = File(image.path);
          _overlayYOffset = 0.0;
        });
      }
    } catch (e) {
      debugPrint('Error picking overlay image: $e');
    }
  }

  // Aspect Ratio Settings
  String _activeAspectRatio = 'Full Screen'; // Default to Full Screen
  bool _showRatioSelector = false;

  // Camera fields
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;

  // Captured media
  XFile? _lastCapturedPhoto;

  // Video recording states
  bool _isRecordingVideo = false;
  Timer? _videoTimer;
  int _videoSeconds = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _videoTimer?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermission();
    }
  }

  Future<void> _checkPermission() async {
    final status = await Permission.camera.status;
    if (mounted) {
      setState(() {
        _hasCameraPermission = status.isGranted;
        _checkingPermission = false;
      });
      if (status.isGranted) {
        _initializeCamera();
      }
    }
  }

  Future<void> _initializeCamera() async {
    if (_isCameraInitialized) return;
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        CameraDescription? backCamera;
        for (var camera in _cameras!) {
          if (camera.lensDirection == CameraLensDirection.back) {
            backCamera = camera;
            break;
          }
        }
        final selectedCamera = backCamera ?? _cameras!.first;

        _cameraController = CameraController(
          selectedCamera,
          ResolutionPreset.medium,
          enableAudio: false,
        );

        await _cameraController!.initialize();
        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
          });
        }
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  Future<void> _toggleCameraDirection() async {
    if (_cameras == null || _cameras!.isEmpty || _cameraController == null || _isRecordingVideo) return;
    
    final currentDirection = _cameraController!.description.lensDirection;
    CameraDescription? newCamera;
    
    for (var camera in _cameras!) {
      if (camera.lensDirection != currentDirection) {
        newCamera = camera;
        break;
      }
    }
    
    newCamera ??= _cameras!.first;
    
    setState(() {
      _isCameraInitialized = false;
    });
    
    await _cameraController?.dispose();
    _cameraController = CameraController(
      newCamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    
    try {
      await _cameraController!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Error toggling camera: $e');
    }
  }

  Future<void> _switchCamera(CameraDescription description) async {
    if (_cameraController != null) {
      await _cameraController!.dispose();
    }
    
    _cameraController = CameraController(
      description,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    
    try {
      await _cameraController!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Error switching camera: $e');
    }
  }

  Future<void> _setZoom(String zoomLabel) async {
    if (!_isCameraInitialized || _cameraController == null || _isRecordingVideo || _cameras == null) return;
    
    try {
      final currentDirection = _cameraController!.description.lensDirection;
      
      if (currentDirection == CameraLensDirection.front) {
        // Front camera zoom (no switching)
        final minZoom = await _cameraController!.getMinZoomLevel();
        final maxZoom = await _cameraController!.getMaxZoomLevel();
        
        double zoomValue = 1.0;
        if (zoomLabel == '.5') {
          zoomValue = minZoom;
        } else if (zoomLabel == '1x') {
          zoomValue = minZoom > 1.0 ? minZoom : 1.0;
        } else if (zoomLabel == '2') {
          zoomValue = (minZoom + 1.0).clamp(minZoom, maxZoom);
        }
        
        await _cameraController!.setZoomLevel(zoomValue);
        setState(() {
          _activeZoom = zoomLabel;
        });
        return;
      }
      
      // Back camera zoom
      final backCameras = _cameras!.where((c) => c.lensDirection == CameraLensDirection.back).toList();
      
      if (zoomLabel == '.5') {
        if (backCameras.length > 1) {
          // Switch to the second back camera (typically ultra-wide)
          final currentDesc = _cameraController!.description;
          if (currentDesc != backCameras[1]) {
            setState(() {
              _isCameraInitialized = false;
            });
            await _switchCamera(backCameras[1]);
          }
          final minZoom = await _cameraController!.getMinZoomLevel();
          await _cameraController!.setZoomLevel(minZoom);
        } else {
          final minZoom = await _cameraController!.getMinZoomLevel();
          await _cameraController!.setZoomLevel(minZoom);
        }
      } else {
        // Switch back to the standard main camera (index 0)
        if (backCameras.isNotEmpty) {
          final currentDesc = _cameraController!.description;
          if (currentDesc != backCameras[0]) {
            setState(() {
              _isCameraInitialized = false;
            });
            await _switchCamera(backCameras[0]);
          }
        }
        
        final minZoom = await _cameraController!.getMinZoomLevel();
        final maxZoom = await _cameraController!.getMaxZoomLevel();
        
        double zoomValue = 1.0;
        if (zoomLabel == '1x') {
          zoomValue = minZoom > 1.0 ? minZoom : 1.0;
        } else if (zoomLabel == '2') {
          zoomValue = (minZoom + 1.0).clamp(minZoom, maxZoom);
        }
        
        await _cameraController!.setZoomLevel(zoomValue);
      }
      
      setState(() {
        _activeZoom = zoomLabel;
      });
    } catch (e) {
      debugPrint('Error setting zoom: $e');
    }
  }

  Future<void> _toggleFlashMode() async {
    if (!_isCameraInitialized || _cameraController == null) return;
    
    FlashMode nextMode;
    switch (_flashMode) {
      case FlashMode.off:
        nextMode = FlashMode.always;
        break;
      case FlashMode.always:
        nextMode = FlashMode.auto;
        break;
      case FlashMode.auto:
        nextMode = FlashMode.torch;
        break;
      case FlashMode.torch:
        nextMode = FlashMode.off;
        break;
    }
    
    try {
      await _cameraController!.setFlashMode(nextMode);
      setState(() {
        _flashMode = nextMode;
      });
      
      String modeText = "Off";
      if (nextMode == FlashMode.always) modeText = "On";
      if (nextMode == FlashMode.auto) modeText = "Auto";
      if (nextMode == FlashMode.torch) modeText = "Torch / Flashlight";
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Flash mode: $modeText',
            style: GoogleFonts.lexend(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFFFFD60A),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 800),
        ),
      );
    } catch (e) {
      debugPrint('Error setting flash mode: $e');
    }
  }

  Future<void> _toggleNightMode() async {
    if (!_isCameraInitialized || _cameraController == null) return;
    
    final nextMode = !_isNightMode;
    try {
      if (nextMode) {
        // Brighten exposure in low light
        await _cameraController!.setExposureOffset(1.5);
      } else {
        await _cameraController!.setExposureOffset(0.0);
      }
      setState(() {
        _isNightMode = nextMode;
      });
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextMode ? 'Night Mode: Enabled (+1.5 EV)' : 'Night Mode: Disabled',
            style: GoogleFonts.lexend(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFFFFD60A),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 800),
        ),
      );
    } catch (e) {
      debugPrint('Error toggling night mode: $e');
    }
  }

  void _toggleRawMode() {
    setState(() {
      _isRawMode = !_isRawMode;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isRawMode ? 'RAW capture enabled' : 'RAW capture disabled',
          style: GoogleFonts.lexend(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFFFD60A),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 800),
      ),
    );
  }

  Future<void> _takePicture() async {
    if (!_isCameraInitialized || _cameraController == null || _cameraController!.value.isTakingPicture) return;
    try {
      final XFile file = await _cameraController!.takePicture();
      setState(() {
        _lastCapturedPhoto = file;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Photo captured and saved!',
              style: GoogleFonts.lexend(color: Colors.white),
            ),
            backgroundColor: Colors.green[800],
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error taking picture: $e');
    }
  }

  Future<void> _startVideoRecording() async {
    if (!_isCameraInitialized || _cameraController == null || _cameraController!.value.isRecordingVideo) return;
    try {
      await _cameraController!.startVideoRecording();
      setState(() {
        _isRecordingVideo = true;
        _videoSeconds = 0;
      });
      _videoTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() {
          _videoSeconds++;
        });
      });
    } catch (e) {
      debugPrint('Error starting video: $e');
    }
  }

  Future<void> _stopVideoRecording() async {
    if (!_isCameraInitialized || _cameraController == null || !_cameraController!.value.isRecordingVideo) return;
    try {
      final file = await _cameraController!.stopVideoRecording();
      _videoTimer?.cancel();
      setState(() {
        _isRecordingVideo = false;
        _lastCapturedPhoto = file;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Video recording saved!',
              style: GoogleFonts.lexend(color: Colors.white),
            ),
            backgroundColor: Colors.green[800],
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error stopping video: $e');
    }
  }

  void _onShutterTap() {
    if (!_isCameraInitialized || _cameraController == null) return;
    if (_activeMode == 'PHOTO') {
      _takePicture();
    } else if (_activeMode == 'VIDEO') {
      if (_isRecordingVideo) {
        _stopVideoRecording();
      } else {
        _startVideoRecording();
      }
    } else {
      _takePicture();
    }
  }

  Future<void> _requestPermission() async {
    final status = await Permission.camera.request();
    if (mounted) {
      setState(() {
        _hasCameraPermission = status.isGranted;
      });
      
      if (status.isGranted) {
        _initializeCamera();
      } else {
        if (status.isPermanentlyDenied) {
          _showSettingsDialog();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Camera access is required to take photos.',
                style: GoogleFonts.lexend(color: Colors.white),
              ),
              backgroundColor: Colors.red[800],
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: Text(
          'Settings Required',
          style: GoogleFonts.lexend(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Please enable camera access in the application settings to use the viewfinder.',
          style: GoogleFonts.lexend(color: const Color(0xFF8E8E93)),
        ),
        actions: <Widget>[
          TextButton(
            child: Text(
              'Cancel',
              style: GoogleFonts.lexend(color: Colors.redAccent),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          TextButton(
            child: Text(
              'Open Settings',
              style: GoogleFonts.lexend(color: Colors.blueAccent),
            ),
            onPressed: () {
              openAppSettings();
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }

  double _getAspectRatioValue(BuildContext context) {
    if (_activeAspectRatio == '1:1') return 1.0;
    if (_activeAspectRatio == '9:16') return 9 / 16;
    if (_activeAspectRatio == '4:5') return 4 / 5;
    
    // Fallback/Full Screen: return the layout dimensions ratio
    final size = MediaQuery.of(context).size;
    if (size.height == 0) return 9 / 16;
    return size.width / size.height;
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingPermission) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(
            color: Colors.white,
          ),
        ),
      );
    }

    final isFullScreen = _activeAspectRatio == 'Full Screen';
    final ratioValue = _getAspectRatioValue(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Camera Viewfinder (Full screen or constrained aspect ratio)
          Positioned.fill(
            child: _hasCameraPermission 
              ? _buildCameraViewfinderContainer(ratioValue, isFullScreen)
              : SafeArea(child: _buildPermissionPrompt()),
          ),

          // 2. HUD Top Control Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTopHUDBar(),
                  if (_showRatioSelector) _buildRatioSelectorBar(),
                ],
              ),
            ),
          ),

          // 3. Bottom Controls overlay
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: isFullScreen
                    ? LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.5),
                          Colors.black.withValues(alpha: 0.8),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      )
                    : null,
                color: isFullScreen ? null : Colors.black,
              ),
              padding: const EdgeInsets.only(top: 16.0, bottom: 24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Zoom select (.5, 1x, 2)
                  _buildZoomControls(),
                  const SizedBox(height: 16.0),
                  
                  // Horizontal mode list
                  _buildModeSelector(),
                  const SizedBox(height: 20.0),
                  
                  // Capture shutter elements
                  _buildShutterControls(),
                ],
              ),
            ),
          ),

          // 4. Opacity Slider overlay (visible when image is uploaded)
          if (_uploadedImage != null)
            Positioned(
              bottom: 180, // Positioned right above the bottom controls panel
              left: 24,
              right: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white12, width: 0.5),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.opacity, color: Colors.white70, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: const Color(0xFFFFD60A),
                          inactiveTrackColor: Colors.white24,
                          thumbColor: const Color(0xFFFFD60A),
                          overlayColor: const Color(0xFFFFD60A).withValues(alpha: 0.2),
                          valueIndicatorColor: const Color(0xFFFFD60A),
                          valueIndicatorTextStyle: GoogleFonts.lexend(color: Colors.black),
                        ),
                        child: Slider(
                          value: _overlayOpacity,
                          min: 0.0,
                          max: 1.0,
                          divisions: 20,
                          label: '${(_overlayOpacity * 100).round()}%',
                          onChanged: (value) {
                            setState(() {
                              _overlayOpacity = value;
                            });
                          },
                        ),
                      ),
                    ),
                    Text(
                      '${(_overlayOpacity * 100).round()}%',
                      style: GoogleFonts.lexend(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _uploadedImage = null;
                          _overlayYOffset = 0.0;
                        });
                      },
                      child: const Icon(Icons.cancel, color: Colors.redAccent, size: 20),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCameraViewfinderContainer(double ratio, bool isFull) {
    Widget viewfinder = ClipRRect(
      borderRadius: isFull ? BorderRadius.zero : BorderRadius.circular(16.0),
      child: _buildCameraViewfinder(),
    );

    if (isFull) {
      return SizedBox.expand(child: viewfinder);
    }

    return Center(
      child: AspectRatio(
        aspectRatio: ratio,
        child: viewfinder,
      ),
    );
  }

  Widget _buildCameraViewfinder() {
    if (!_isCameraInitialized || _cameraController == null) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(
            color: Colors.white,
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera live stream Fitting
        ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: _cameraController!.value.previewSize?.height ?? 100,
              height: _cameraController!.value.previewSize?.width ?? 100,
              child: CameraPreview(_cameraController!),
            ),
          ),
        ),
        
        // Centered Overlay Image with Background Removal Tool
        if (_uploadedImage != null)
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Center(
                  child: Transform.translate(
                    offset: Offset(0.0, _overlayYOffset),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragUpdate: (details) {
                        setState(() {
                          _overlayYOffset += details.delta.dy;
                        });
                      },
                      child: SizedBox(
                        width: constraints.maxWidth,
                        child: Stack(
                          alignment: Alignment.topRight,
                          children: [
                            Opacity(
                              opacity: _overlayOpacity,
                              child: Image.file(
                                _uploadedImage!,
                                width: constraints.maxWidth,
                                fit: BoxFit.fitWidth,
                              ),
                            ),
                            Positioned(
                              top: 12,
                              right: 12,
                              child: GestureDetector(
                                onTap: _isRemovingBackground ? null : _removeBackground,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.7),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _isRemovingBackground 
                                          ? const Color(0xFFFFD60A) 
                                          : Colors.white30, 
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.4),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: _isRemovingBackground
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            color: Color(0xFFFFD60A),
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.blur_off_rounded,
                                          color: Color(0xFFFFD60A),
                                          size: 18,
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        
        // Focus Corner Indicators
        _buildCornerMarkers(),
        
        // Video Recording Timer Overlay
        if (_isRecordingVideo)
          Positioned(
            top: 80,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatDuration(Duration(seconds: _videoSeconds)),
                      style: GoogleFonts.lexend(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTopHUDBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left Group: Flash, Night mode, & Upload
          Row(
            children: [
              GestureDetector(
                onTap: _toggleFlashMode,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _flashMode == FlashMode.off
                        ? Icons.flash_off_rounded
                        : _flashMode == FlashMode.always
                            ? Icons.flash_on_rounded
                            : _flashMode == FlashMode.auto
                                ? Icons.flash_auto_rounded
                                : Icons.flashlight_on_rounded,
                    color: _flashMode == FlashMode.off ? Colors.white : const Color(0xFFFFD60A),
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _toggleNightMode,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isNightMode ? Icons.dark_mode_rounded : Icons.dark_mode_outlined,
                    color: _isNightMode ? const Color(0xFFFFD60A) : Colors.white,
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _pickOverlayImage,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.upload_file_rounded, color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
          
          // Center: Chevron arrow dropdown
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white, size: 18),
          ),
          
          // Right Group: Ratio Selector & RAW
          Row(
            children: [
              // Ratio Selector Pill
              GestureDetector(
                onTap: () {
                  setState(() {
                    _showRatioSelector = !_showRatioSelector;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _showRatioSelector 
                      ? const Color(0xFFFFD60A) 
                      : Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _activeAspectRatio == 'Full Screen' ? 'FULL' : _activeAspectRatio,
                    style: GoogleFonts.lexend(
                      color: _showRatioSelector ? Colors.black : Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              
              // RAW Button
              GestureDetector(
                onTap: _toggleRawMode,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _isRawMode 
                        ? const Color(0xFFFFD60A) 
                        : Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _isRawMode ? const Color(0xFFFFD60A) : Colors.white38, 
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    'RAW',
                    style: GoogleFonts.lexend(
                      color: _isRawMode ? Colors.black : Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatioSelectorBar() {
    final options = ['1:1', '9:16', '4:5', 'Full Screen'];
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((option) {
          final isSelected = _activeAspectRatio == option;
          return GestureDetector(
            onTap: () {
              setState(() {
                _activeAspectRatio = option;
                _showRatioSelector = false; // Auto close
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white24 : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                option == 'Full Screen' ? 'FULL' : option,
                style: GoogleFonts.lexend(
                  color: isSelected ? const Color(0xFFFFD60A) : Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildZoomControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildZoomOption('.5', _activeZoom == '.5'),
        const SizedBox(width: 14),
        _buildZoomOption('1x', _activeZoom == '1x'),
        const SizedBox(width: 14),
        _buildZoomOption('2', _activeZoom == '2'),
      ],
    );
  }

  Widget _buildZoomOption(String label, bool active) {
    return GestureDetector(
      onTap: () => _setZoom(label),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          shape: BoxShape.circle,
          border: Border.all(
            color: active ? Colors.transparent : Colors.white10,
            width: 0.5,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.lexend(
              color: active ? const Color(0xFFFFD60A) : Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeSelector() {
    final modes = ['VIDEO', 'PHOTO', 'PORTRAIT'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: modes.map((mode) {
          final isSelected = _activeMode == mode;
          return GestureDetector(
            onTap: () {
              if (_isRecordingVideo) return;
              setState(() {
                _activeMode = mode;
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14.0),
              child: Text(
                mode,
                style: GoogleFonts.lexend(
                  fontSize: 12.0,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: isSelected 
                    ? const Color(0xFFFFD60A) 
                    : Colors.white.withValues(alpha: 0.55),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildShutterControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left: Photo Gallery Thumbnail
          GestureDetector(
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const GalleryScreen()),
              );
              if (result != null && result is File && mounted) {
                setState(() {
                  _uploadedImage = result;
                  _overlayYOffset = 0.0;
                });
              }
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8.0),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24, width: 1.0),
                  color: Colors.black,
                ),
                child: _lastCapturedPhoto != null
                    ? Image.file(
                        File(_lastCapturedPhoto!.path),
                        fit: BoxFit.cover,
                      )
                    : Image.asset(
                        'assets/images/viewfinder_moody_scene.png',
                        fit: BoxFit.cover,
                      ),
              ),
            ),
          ),
          
          // Center: Shutter Button
          GestureDetector(
            onTap: _onShutterTap,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
              ),
              padding: const EdgeInsets.all(3),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  shape: _isRecordingVideo ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: _isRecordingVideo ? BorderRadius.circular(8) : null,
                  color: !_hasCameraPermission
                      ? Colors.white.withValues(alpha: 0.25)
                      : (_activeMode == 'VIDEO' ? Colors.red : Colors.white),
                ),
                margin: EdgeInsets.all(_isRecordingVideo ? 12.0 : 0.0),
              ),
            ),
          ),
          
          // Right: Flip Camera Button
          GestureDetector(
            onTap: _toggleCameraDirection,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white12, width: 0.5),
              ),
              child: const Icon(
                Icons.cached_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCornerMarkers() {
    const double size = 20.0;
    const double thickness = 1.0;
    final color = Colors.white.withValues(alpha: 0.35);

    return Stack(
      children: [
        // Top Left
        Positioned(
          left: 16,
          top: 16,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: color, width: thickness),
                top: BorderSide(color: color, width: thickness),
              ),
            ),
          ),
        ),
        // Top Right
        Positioned(
          right: 16,
          top: 16,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: color, width: thickness),
                top: BorderSide(color: color, width: thickness),
              ),
            ),
          ),
        ),
        // Bottom Left
        Positioned(
          left: 16,
          bottom: 16,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: color, width: thickness),
                bottom: BorderSide(color: color, width: thickness),
              ),
            ),
          ),
        ),
        // Bottom Right
        Positioned(
          right: 16,
          bottom: 16,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: color, width: thickness),
                bottom: BorderSide(color: color, width: thickness),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionPrompt() {
    return Container(
      color: const Color(0xFF0D0D0F),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.videocam_off_rounded,
              color: Colors.redAccent,
              size: 44,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Camera Access Required',
            style: GoogleFonts.lexend(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'We need camera permission to render the live camera viewfinder. Please tap below to enable.',
            textAlign: TextAlign.center,
            style: GoogleFonts.lexend(
              fontSize: 13,
              color: const Color(0xFF8E8E93),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: _requestPermission,
            child: Text(
              'Grant Permission',
              style: GoogleFonts.lexend(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
