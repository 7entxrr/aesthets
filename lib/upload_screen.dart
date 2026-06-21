import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:aesthets/core/ai/onnx_service.dart';
import 'package:aesthets/core/utils/image_utils.dart';
import 'package:aesthets/subscription_screen.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  File? _originalImage;
  Uint8List? _processedImageBytes;
  bool _isProcessing = false;
  String _statusText = '';
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _originalImage = File(pickedFile.path);
        _processedImageBytes = null;
      });
      _processImage(_originalImage!);
    }
  }

  Future<void> _useSampleImage() async {
    try {
      final byteData = await rootBundle.load('assets/images/pose.png');
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/sample_image.png');
      await file.writeAsBytes(byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes));
      
      setState(() {
        _originalImage = file;
        _processedImageBytes = null;
      });
      _processImage(file);
    } catch (e) {
      _showError('Failed to load sample image: $e');
    }
  }

  Future<void> _processImage(File imageFile) async {
    print("[UploadScreen] Starting image processing for: ${imageFile.path}");
    setState(() {
      _isProcessing = true;
      _statusText = 'Initializing Offline AI...';
    });

    try {
      print("[UploadScreen] Preloading MODNet bytes on main isolate...");
      final modnetBytes = await OnnxService.getOrLoadModnetBytes();
      print("[UploadScreen] MODNet bytes loaded, size: ${modnetBytes.length} bytes");

      // Run the heavy image processing and ONNX inference in a separate isolate
      // to keep the UI smooth (60fps).
      print("[UploadScreen] Spawning background isolate...");
      final resultBytes = await compute(
        runBackgroundRemovalPipeline,
        BackgroundRemovalInput(
          imagePath: imageFile.path,
          modnetModelBytes: modnetBytes,
        ),
      );

      print("[UploadScreen] Background isolate finished successfully. Output size: ${resultBytes.length} bytes");
      setState(() {
        _processedImageBytes = resultBytes;
        _isProcessing = false;
      });
    } catch (e, stack) {
      print("[UploadScreen] Error during image processing: $e\n$stack");
      _showError('Processing failed: $e');
    }
  }

  void _showError(String message) {
    print("[UploadScreen] _showError called with message: $message");
    setState(() {
      _isProcessing = false;
      _statusText = '';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Magic Background Removal',
          style: GoogleFonts.lexend(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 28),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SubscriptionScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Premium Promotional Banner
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SubscriptionScreen()),
                );
              },
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF5500), Color(0xFFFF8800)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF5500).withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Unlock Premium Filters & Poses',
                            style: GoogleFonts.lexend(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'Match every pose. Add stunning filters.',
                            style: GoogleFonts.lexend(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 24),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: _buildImagePreview(),
              ),
            ),
            _buildBottomControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    if (_isProcessing) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Color(0xFFFF5500)),
          const SizedBox(height: 20),
          Text(
            _statusText,
            style: GoogleFonts.lexend(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Text(
            'Running locally on your device...',
            style: GoogleFonts.lexend(color: Colors.white38, fontSize: 12),
          ),
        ],
      );
    }

    if (_processedImageBytes != null) {
      return Stack(
        alignment: Alignment.center,
        children: [
          // Dark pattern to show transparency
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
          ),
          Image.memory(_processedImageBytes!, fit: BoxFit.contain),
        ],
      );
    }

    if (_originalImage != null) {
      return Image.file(_originalImage!, fit: BoxFit.contain);
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.cloud_upload_outlined, color: Colors.white38, size: 64),
        const SizedBox(height: 16),
        Text(
          'No image selected',
          style: GoogleFonts.lexend(color: Colors.white54, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF121212),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5500),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _isProcessing ? null : _pickImage,
                  icon: const Icon(Icons.photo_library),
                  label: Text(
                    'Upload Gallery Image',
                    style: GoogleFonts.lexend(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _isProcessing ? null : _useSampleImage,
                  icon: const Icon(Icons.image),
                  label: Text(
                    'Use Sample Asset',
                    style: GoogleFonts.lexend(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class BackgroundRemovalInput {
  final String imagePath;
  final Uint8List modnetModelBytes;

  BackgroundRemovalInput({
    required this.imagePath,
    required this.modnetModelBytes,
  });
}

/// Runs entirely in a background isolate
Future<Uint8List> runBackgroundRemovalPipeline(BackgroundRemovalInput input) async {
  print("[Isolate] Background removal pipeline started for image: ${input.imagePath}");
  // 1. Load image
  final bytes = await File(input.imagePath).readAsBytes();
  print("[Isolate] Image file read from disk. Decoding image...");
  final originalImage = img.decodeImage(bytes);
  if (originalImage == null) {
    throw Exception("Failed to decode the image. Please make sure the image format is valid.");
  }
  print("[Isolate] Image decoded successfully. Dimensions: ${originalImage.width}x${originalImage.height}");

  // Wait for ONNX initialization in this isolate
  print("[Isolate] Initializing ONNX Service...");
  await OnnxService.init();
  print("[Isolate] Loading ONNX MODNet model session...");
  await OnnxService.loadModels(modnetBytes: input.modnetModelBytes);

  // 3. Prepare Tensor for MODNet (512x512)
  final targetSize = 512;
  print("[Isolate] Preprocessing image to Float32 tensor (${targetSize}x${targetSize})...");
  final tensor = ImageUtils.imageToFloat32Tensor(
    originalImage, 
    targetWidth: targetSize, 
    targetHeight: targetSize,
    mean: [0.5, 0.5, 0.5], // text normalization
    std: [0.5, 0.5, 0.5]
  );

  // 4. Run Segmentation Inference
  print("[Isolate] Running MODNet segmentation inference...");
  final maskTensor = await OnnxService.runSegmentation(tensor, targetSize, targetSize);
  print("[Isolate] Segmentation completed. Mask size: ${maskTensor.length} values");

  // 5. Apply Alpha Mask
  print("[Isolate] Applying alpha mask to original image...");
  final segmentedImage = ImageUtils.applyMask(originalImage, maskTensor, targetSize, targetSize);
  print("[Isolate] Alpha mask applied. Encoding output to transparent PNG...");

  // 6. Encode to Transparent PNG
  final pngBytes = img.encodePng(segmentedImage);
  print("[Isolate] PNG encoding complete. Output size: ${pngBytes.length} bytes");
  return pngBytes;
}
