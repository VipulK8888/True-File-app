import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:smart_fir_ui/services/face_engine/alignment/face_alignment_helper.dart';
import 'package:smart_fir_ui/services/face_engine/detection/face_detector_provider.dart';
import 'package:smart_fir_ui/services/face_engine/face_config.dart';
import 'package:smart_fir_ui/services/face_engine/image/face_image_provider.dart';
import 'package:smart_fir_ui/services/face_engine/recognition/face_recognizer.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// Main facade for face authentication engine.
/// Provides face detection, alignment, embedding extraction,
/// enrollment, and recognition capabilities.
///
/// This class is stateless regarding face data - all persistence
/// is delegated to the consuming application.

class FaceAuthEngine {
  FaceAuthEngine({
    required this.faceDetector,
    required this.imageProvider,
    FaceConfig? config,
  }) : config = config ?? FaceConfig.defaultConfig {
    _recognizer = FaceRecognizer();
  }
  final FaceConfig config;
  // Model sourced from third-party repository. See LICENSE section in README.
  final String _modelPath =
      'assets/models/mobilefacenet.tflite';

  Interpreter? _interpreter;
  final FaceDetectorProvider faceDetector;
  final FaceImageProvider imageProvider;
  late FaceRecognizer _recognizer;


  /// Load the TensorFlow Lite model.
  Future<void> _loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset(_modelPath);
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      developer.log('MobileFaceNet model loaded successfully');
      developer.log('Input shape: $inputShape');
      developer.log('Output shape: $outputShape');
    } catch (e) {
      developer.log('Error loading model: $e');
      rethrow;
    }
  }

  /// Extract face embedding from an image file.
  ///
  /// Steps:
  /// 1. Detect face and landmarks
  /// 2. Validate face quality
  /// 3. Align face to canonical pose
  /// 4. Normalize pixel values
  /// 5. Run through MobileFaceNet
  /// 6. L2-normalize output embedding
  ///
  /// Throws if:
  /// - No face detected
  /// - Multiple faces detected
  /// - Face quality too low
  /// - Model not initialized
  Future<Float32List> _extractEmbedding(File imageFile) async {
    // Ensure model is loaded
    if (_interpreter == null) {
      developer.log('Waiting for model to load...');
      await _loadModel();
    }

    // Read and decode image using provider
    final originalImage = await imageProvider.loadImage(imageFile);

    // Step 1: Detect face and extract landmarks
    final faceResult = await faceDetector.detectFace(imageFile);

    // Step 2: Validate face quality
    if (!_isFaceQualityAcceptable(faceResult)) {
      throw Exception('Face quality too low. Please face the camera.');
    }

    // Step 3: Align face using detected landmarks
    developer.log('Aligning face using detected landmarks...');
    final alignedFace = FaceAlignmentHelper.alignFace(
      originalImage,
      faceResult.landmarks,
    );

    // Step 4: Normalize pixel values to [-1, 1] for MobileFaceNet
    final inputTensor = _preprocessImage(alignedFace);

    // Step 5: Run through model
    final embedding = _runModel(inputTensor);

    // Step 6: L2-normalize embedding
    final normalizedEmbedding = _l2Normalize(embedding);

    developer.log(
      'Generated embedding, first 5 values: '
      '${normalizedEmbedding.sublist(0, 5)}',
    );

    return normalizedEmbedding;
  }

  /// Extract embedding from an image file path.
  Future<List<double>> convertToEmbedded(String imagePath) async {
    final file = File(imagePath);
    final embedding = await _extractEmbedding(file);
    return embedding.toList();
  }

  /// Extract embeddings from a list of image file paths.
  /// Returns a list of embeddings (List\<double\>) for each valid image.
  Future<List<List<double>>> convertFromListToEmbedded(
    List<String> imagePaths,
  ) async {
    final embeddings = <List<double>>[];
    for (final path in imagePaths) {
      final embedding = await convertToEmbedded(path);
      embeddings.add(embedding);
    }
    return embeddings;
  }

  /// Check if the person in the image at [imagePath]
  /// matches the [knownEmbedding].
  Future<bool> isThePersonTheSame(
    String imagePath,
    List<double> knownEmbedding,
  ) async {
    final newEmbeddingList = await convertToEmbedded(imagePath);
    final newEmbedding = Float32List.fromList(newEmbeddingList);
    final known = Float32List.fromList(knownEmbedding);

    return _recognizer.verify(newEmbedding, known, config.recognitionThreshold);
  }

  /// Check if the person in the image at [imagePath]
  /// matches any of the [knownEmbeddings].
  /// Returns true if any of the known embeddings match the new image.
  Future<bool> matchFaceAgainstList(
    String imagePath,
    List<List<double>> knownEmbeddings,
  ) async {
    final newEmbeddingList = await convertToEmbedded(imagePath);
    final newEmbedding = Float32List.fromList(newEmbeddingList);

    for (final knownList in knownEmbeddings) {
      final known = Float32List.fromList(knownList);
      if (_recognizer.verify(
        newEmbedding,
        known,
        config.recognitionThreshold,
      )) {
        return true;
      }
    }
    return false;
  }

  /// Compare two faces directly from their image paths.
  /// Returns true if they belong to the same person.
  Future<bool> compareFaces(String imagePath1, String imagePath2) async {
    final embedding1List = await convertToEmbedded(imagePath1);
    final embedding2List = await convertToEmbedded(imagePath2);

    final embedding1 = Float32List.fromList(embedding1List);
    final embedding2 = Float32List.fromList(embedding2List);

    return _recognizer.verify(
      embedding1,
      embedding2,
      config.recognitionThreshold,
    );
  }

  /// Dispose resources.
  void dispose() {
    _interpreter?.close();
  }

  /// Preprocess aligned face image for MobileFaceNet.
  /// Normalizes pixel values to [-1, 1].
  Float32List _preprocessImage(FaceImageBuffer alignedFace) {
    final inputImage = Float32List(112 * 112 * 3);
    var pixelIndex = 0;

    for (var y = 0; y < 112; y++) {
      for (var x = 0; x < 112; x++) {
        // Normalize to [-1, 1]: (pixel - 127.5) / 128.0
        inputImage[pixelIndex++] = (alignedFace.getR(x, y) - 127.5) / 128.0;
        inputImage[pixelIndex++] = (alignedFace.getG(x, y) - 127.5) / 128.0;
        inputImage[pixelIndex++] = (alignedFace.getB(x, y) - 127.5) / 128.0;
      }
    }

    return inputImage;
  }

  /// Run MobileFaceNet model on preprocessed input.
  Float32List _runModel(Float32List inputImage) {
    if (_interpreter == null) {
      throw Exception('Model not initialized');
    }

    // Reshape for TFLite: [1, 112, 112, 3]
    final input = inputImage.reshape<List<double>>([1, 112, 112, 3]);

    // Prepare output: [1, 192]
    final output = List.filled(1 * 192, 0).reshape<List<double>>([1, 192]);

    // Run inference
    _interpreter!.run(input, output);

    // Flatten output
    final outputList = Float32List.fromList(
      output.expand<double>((e) => e as Iterable<double>).toList(),
    );

    return outputList;
  }

  /// L2-normalize an embedding vector.
  Float32List _l2Normalize(Float32List embedding) {
    final norm = math.sqrt(embedding.fold(0.0, (sum, val) => sum + val * val));
    return Float32List.fromList(embedding.map((val) => val / norm).toList());
  }

  /// Check if detected face meets quality requirements.
  bool _isFaceQualityAcceptable(FaceDetectionResult faceResult) {
    final boundingBox = faceResult.boundingBox;
    final landmarks = faceResult.landmarks;

    // Minimum size check (must be at least 30x30 pixels)
    if (boundingBox.width < 30 || boundingBox.height < 30) {
      developer.log(
        'Face too small: x',
      );
      return false;
    }

    // Require landmarks for similarity transform alignment
    if (landmarks.length < 5) {
      developer.log('Insufficient landmarks: ');
      return false;
    }

    // FaceAlignmentHelper.alignFace handles affine rotation & scaling automatically
    return true;
  }
}
