import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:onnxruntime_v2/onnxruntime_v2.dart';

class OnnxService {
  static OrtSession? _modnetSession;
  static OrtSession? _yoloSession;
  static bool _isInitialized = false;
  static Uint8List? modnetModelBytes;

  static Future<void> init() async {
    if (_isInitialized) return;
    
    // Initialize ONNX Runtime environment
    OrtEnv.instance.init();
    
    _isInitialized = true;
  }

  static Future<Uint8List> getOrLoadModnetBytes() async {
    if (modnetModelBytes != null) return modnetModelBytes!;
    try {
      final modnetRawAssetFile = await rootBundle.load('assets/models/modnet.onnx');
      modnetModelBytes = modnetRawAssetFile.buffer.asUint8List();
      return modnetModelBytes!;
    } catch (e) {
      throw Exception("MODNet model not found or failed to load from assets. Please make sure assets/models/modnet.onnx exists. Detail: $e");
    }
  }

  static Future<void> loadModels({Uint8List? modnetBytes}) async {
    if (!_isInitialized) await init();

    final sessionOptions = OrtSessionOptions();
    
    // Attempt to load MODNet (must be placed in assets/models/modnet.onnx by user)
    try {
      final bytes = modnetBytes ?? await getOrLoadModnetBytes();
      _modnetSession = OrtSession.fromBuffer(bytes, sessionOptions);
      print("MODNet loaded successfully.");
    } catch (e) {
      print("MODNet not found in assets. User needs to download it: $e");
      throw Exception("MODNet model not found or failed to load. Please make sure assets/models/modnet.onnx exists. Detail: $e");
    }

    // Attempt to load YOLO (must be placed in assets/models/yolov8n.onnx by user)
    if (modnetBytes == null) {
      try {
        final yoloRawAssetFile = await rootBundle.load('assets/models/yolov8n.onnx');
        final yoloBytes = yoloRawAssetFile.buffer.asUint8List();
        _yoloSession = OrtSession.fromBuffer(yoloBytes, sessionOptions);
        print("YOLO loaded successfully.");
      } catch (e) {
        print("YOLO not found in assets. User needs to download it: $e");
      }
    }
  }

  static Future<Float32List> runSegmentation(Float32List inputTensor, int width, int height) async {
    if (_modnetSession == null) {
      throw Exception("MODNet session is not loaded. Please ensure 'assets/models/modnet.onnx' is present.");
    }

    try {
      // MODNet typically takes [1, 3, height, width] and outputs [1, 1, height, width]
      final inputShape = [1, 3, height, width];
      final inputOrt = OrtValueTensor.createTensorWithDataList(inputTensor, inputShape);

      final listInputs = {'input': inputOrt};
      
      // Run inference
      final runOptions = OrtRunOptions();
      final outputs = _modnetSession!.run(runOptions, listInputs);

      // Extract output
      final outputValue = outputs.first;
      final outputData = outputValue?.value as List<dynamic>; // Depending on the ONNX wrapper output type
      
      // Flatten the output to Float32List
      // Since outputs can be multi-dimensional lists, we need to flatten it
      final flattened = _flattenList(outputData);
      
      // Clean up memory
      inputOrt.release();
      for (var element in outputs) {
        element?.release();
      }
      runOptions.release();

      return Float32List.fromList(flattened.cast<double>());
    } catch (e) {
      throw Exception("Error during segmentation: $e");
    }
  }

  static List<dynamic> _flattenList(List<dynamic> list) {
    List<dynamic> result = [];
    for (var element in list) {
      if (element is List) {
        result.addAll(_flattenList(element));
      } else {
        result.add(element);
      }
    }
    return result;
  }

  static void dispose() {
    _modnetSession?.release();
    _yoloSession?.release();
    OrtEnv.instance.release();
  }
}
