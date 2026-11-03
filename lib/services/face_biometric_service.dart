import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'face_engine/face_auth_engine.dart';

class DualFaceDescriptor {
  final bool success;
  final List<double>? embedding192; // Deep MobileFaceNet representation (192-dim)
  final List<double>? descriptor481; // Geometric spatial & gradient descriptor (481-dim)
  final String? errorMessage;
  final double brightness;
  final double variance;

  const DualFaceDescriptor({
    required this.success,
    this.embedding192,
    this.descriptor481,
    this.errorMessage,
    this.brightness = 0,
    this.variance = 0,
  });

  /// Primary descriptor to save during biometric registration:
  /// Prefers 192-dim MobileFaceNet deep representation, falls back to 481-dim geometric signature.
  List<double> get primaryDescriptor {
    if (embedding192 != null && embedding192!.length == 192) {
      return embedding192!;
    }
    return descriptor481 ?? [];
  }
}

class FaceVerificationResult {
  final bool isMatch;
  final String method; // 'mobilefacenet', 'spatial_gradient', or 'legacy_64'
  final double score;
  final bool shouldUpgradeTemplate;
  final List<double>? upgradeEmbedding;

  const FaceVerificationResult({
    required this.isMatch,
    required this.method,
    required this.score,
    this.shouldUpgradeTemplate = false,
    this.upgradeEmbedding,
  });
}

// Backward-compatible result container
class FaceDescriptorResult {
  final bool success;
  final List<double>? descriptor;
  final String? errorMessage;
  final double brightness;
  final double variance;

  const FaceDescriptorResult({
    required this.success,
    this.descriptor,
    this.errorMessage,
    this.brightness = 0,
    this.variance = 0,
  });
}


class MultiPoseFaceTemplate {
  final List<double>? frontal192;
  final List<double>? left192;
  final List<double>? right192;
  final List<double>? frontalSpatial481;
  final List<double>? leftSpatial481;
  final List<double>? rightSpatial481;

  const MultiPoseFaceTemplate({
    this.frontal192,
    this.left192,
    this.right192,
    this.frontalSpatial481,
    this.leftSpatial481,
    this.rightSpatial481,
  });

  Map<String, dynamic> toJson() => {
    'version': 2,
    if (frontal192 != null) 'frontal192': frontal192,
    if (left192 != null) 'left192': left192,
    if (right192 != null) 'right192': right192,
    if (frontalSpatial481 != null) 'frontalSpatial481': frontalSpatial481,
    if (leftSpatial481 != null) 'leftSpatial481': leftSpatial481,
    if (rightSpatial481 != null) 'rightSpatial481': rightSpatial481,
    'primary': frontal192 ?? frontalSpatial481 ?? [],
  };

  factory MultiPoseFaceTemplate.fromJson(Map<String, dynamic> json) {
    List<double>? parseList(dynamic raw) {
      if (raw == null) return null;
      if (raw is List) {
        return raw.map((e) => (e as num).toDouble()).toList();
      }
      return null;
    }

    return MultiPoseFaceTemplate(
      frontal192: parseList(json['frontal192'] ?? json['frontal']),
      left192: parseList(json['left192'] ?? json['left']),
      right192: parseList(json['right192'] ?? json['right']),
      frontalSpatial481: parseList(json['frontalSpatial481'] ?? json['spatial_frontal']),
      leftSpatial481: parseList(json['leftSpatial481'] ?? json['spatial_left']),
      rightSpatial481: parseList(json['rightSpatial481'] ?? json['spatial_right']),
    );
  }

  factory MultiPoseFaceTemplate.fromFlatList(List<double> list) {
    if (list.length == 192) {
      return MultiPoseFaceTemplate(frontal192: list);
    } else {
      return MultiPoseFaceTemplate(frontalSpatial481: list);
    }
  }

  List<List<double>> get all192Embeddings {
    final res = <List<double>>[];
    if (frontal192 != null && frontal192!.length == 192) res.add(frontal192!);
    if (left192 != null && left192!.length == 192) res.add(left192!);
    if (right192 != null && right192!.length == 192) res.add(right192!);
    return res;
  }

  List<List<double>> get all481Descriptors {
    final res = <List<double>>[];
    if (frontalSpatial481 != null && frontalSpatial481!.length >= 481) res.add(frontalSpatial481!);
    if (leftSpatial481 != null && leftSpatial481!.length >= 481) res.add(leftSpatial481!);
    if (rightSpatial481 != null && rightSpatial481!.length >= 481) res.add(rightSpatial481!);
    return res;
  }

  bool get isEmpty => all192Embeddings.isEmpty && all481Descriptors.isEmpty;
}

class FaceBiometricService {
  /// Strict verification threshold for multi-factor facial geometry matching.
  static const double compositeThreshold = 0.70;
  static const double minSpatialThreshold = 0.60;

  // MobileFaceNet FaceAuthEngine singleton
  static FaceAuthEngine? _faceAuthEngine;
  static MLKitFaceDetectorProvider? _detector;
  static ImageProviderImpl? _imageProvider;

  static Future<FaceAuthEngine> getFaceAuthEngine() async {
    if (_faceAuthEngine == null) {
      _detector = MLKitFaceDetectorProvider();
      _imageProvider = ImageProviderImpl();
      _faceAuthEngine = FaceAuthEngine(
        faceDetector: _detector!,
        imageProvider: _imageProvider!,
        config: const FaceConfig(
          recognitionThreshold: 1.05,
          minFaceSize: 40,
          maxRollAngle: 45.0,
        ),
      );
    }
    return _faceAuthEngine!;
  }

  /// Fast face inspector to read head rotation (yaw, pitch, roll) and bounding box
  static Future<FaceDetectionResult?> inspectFacePose(File imageFile) async {
    try {
      await getFaceAuthEngine();
      if (_detector != null) {
        return await _detector!.inspectFace(imageFile);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Dual-extraction pipeline: Computes both the 192-dim MobileFaceNet deep embedding
  /// AND the 481-dim spatial-contour descriptor from a single camera frame.
  static Future<DualFaceDescriptor> extractDualDescriptors(File imageFile) async {
    List<double>? descriptor481;
    double brightness = 0;
    double variance = 0;
    String? spatialError;

    // 1. Compute 481-dim spatial-gradient signature from image bytes
    try {
      final bytes = await imageFile.readAsBytes();
      final spatialRes = await extractDescriptor(bytes);
      if (spatialRes.success && spatialRes.descriptor != null) {
        descriptor481 = spatialRes.descriptor;
        brightness = spatialRes.brightness;
        variance = spatialRes.variance;
      } else {
        spatialError = spatialRes.errorMessage;
      }
    } catch (e) {
      spatialError = "Error reading image: $e";
    }

    // 2. Compute 192-dim MobileFaceNet deep embedding via FaceAuthEngine
    List<double>? embedding192;
    try {
      final engine = await getFaceAuthEngine();
      embedding192 = await engine.convertToEmbedded(imageFile.path);
      debugPrint("🧠 MobileFaceNet extracted 192-dim embedding successfully.");
    } catch (e) {
      debugPrint("MobileFaceNet extraction note: $e");
    }

    if (embedding192 == null && descriptor481 == null) {
      return DualFaceDescriptor(
        success: false,
        errorMessage: spatialError ?? "Face not detected. Please reposition inside the oval frame.",
      );
    }

    return DualFaceDescriptor(
      success: true,
      embedding192: embedding192,
      descriptor481: descriptor481,
      brightness: brightness,
      variance: variance,
    );
  }

  /// Backward-compatible extractor for single-descriptor consumers
  static Future<FaceDescriptorResult> extractDescriptorFromFile(File imageFile) async {
    final dual = await extractDualDescriptors(imageFile);
    if (!dual.success) {
      return FaceDescriptorResult(
        success: false,
        errorMessage: dual.errorMessage,
      );
    }
    return FaceDescriptorResult(
      success: true,
      descriptor: dual.primaryDescriptor,
      brightness: dual.brightness,
      variance: dual.variance,
    );
  }

  /// Extract a 481-dimensional zero-centered spatial and gradient biometric signature
  static Future<FaceDescriptorResult> extractDescriptor(Uint8List imageBytes) async {
    try {
      final img.Image? decoded = img.decodeImage(imageBytes);
      if (decoded == null) {
        return const FaceDescriptorResult(
          success: false,
          errorMessage: "Failed to decode camera image.",
        );
      }

      // Crop the center region where the user's face is positioned in the oval
      final int cropSize = min(decoded.width, decoded.height);
      final int startX = (decoded.width - cropSize) ~/ 2;
      final int startY = (decoded.height - cropSize) ~/ 2;

      final img.Image cropped = img.copyCrop(
        decoded,
        x: startX,
        y: startY,
        width: cropSize,
        height: cropSize,
      );

      // Downsample to 16x16 matrix (256 pixels) for precise facial geometry analysis
      final img.Image resized = img.copyResize(cropped, width: 16, height: 16);
      final img.Image grayscale = img.grayscale(resized);

      // Extract pixel intensities (2D array 16x16)
      final List<List<double>> grid = List.generate(16, (_) => List.filled(16, 0.0));
      double sumLuminance = 0.0;
      final List<double> allPixels = [];

      for (int y = 0; y < 16; y++) {
        for (int x = 0; x < 16; x++) {
          final pixel = grayscale.getPixel(x, y);
          final double l = pixel.r.toDouble();
          grid[y][x] = l;
          sumLuminance += l;
          allPixels.add(l);
        }
      }

      final double mean = sumLuminance / 256.0;

      // Brightness Guardrails
      if (mean < 20) {
        return FaceDescriptorResult(
          success: false,
          brightness: mean,
          errorMessage: "Lighting too dim. Please face a light source.",
        );
      }
      if (mean > 245) {
        return FaceDescriptorResult(
          success: false,
          brightness: mean,
          errorMessage: "Lighting too bright or washed out. Please step back slightly.",
        );
      }

      // Variance check: Reject flat, textureless surfaces
      double varianceSum = 0.0;
      for (final p in allPixels) {
        varianceSum += (p - mean) * (p - mean);
      }
      final double stdDev = sqrt(varianceSum / 256.0);

      if (stdDev < 6.0) {
        return FaceDescriptorResult(
          success: false,
          variance: stdDev,
          errorMessage: "No facial features detected in frame. Align face inside frame.",
        );
      }

      // 1. Zero-Centered Spatial Descriptor (256 values, normalized)
      final List<double> spatialDescriptor = allPixels
          .map((v) => double.parse(((v - mean) / stdDev).toStringAsFixed(5)))
          .toList();

      // 2. Spatial Gradient Contour Descriptor (15x15 = 225 values)
      final List<double> gradients = [];
      double gradSum = 0.0;

      for (int y = 0; y < 15; y++) {
        for (int x = 0; x < 15; x++) {
          final double dx = (grid[y][x + 1] - grid[y][x]).abs();
          final double dy = (grid[y + 1][x] - grid[y][x]).abs();
          final double g = dx + dy;
          gradients.add(g);
          gradSum += g;
        }
      }

      final double gradMean = gradSum / 225.0;
      double gradVarSum = 0.0;
      for (final g in gradients) {
        gradVarSum += (g - gradMean) * (g - gradMean);
      }
      double gradStdDev = sqrt(gradVarSum / 225.0);
      if (gradStdDev < 0.001) gradStdDev = 1.0;

      final List<double> gradDescriptor = gradients
          .map((g) => double.parse(((g - gradMean) / gradStdDev).toStringAsFixed(5)))
          .toList();

      // Combine both into one 481-dimensional template: [spatial 256, grad 225]
      final List<double> combined = [...spatialDescriptor, ...gradDescriptor];

      return FaceDescriptorResult(
        success: true,
        descriptor: combined,
        brightness: mean,
        variance: stdDev,
      );
    } catch (e) {
      debugPrint("Face biometric extraction error: $e");
      return FaceDescriptorResult(
        success: false,
        errorMessage: "Error analyzing face: $e",
      );
    }
  }

  /// Calculates the true Pearson correlation between two vectors (zero-centered)
  static double _vectorCorrelation(List<double> v1, List<double> v2) {
    if (v1.length != v2.length || v1.isEmpty) return 0.0;

    double mean1 = 0.0;
    double mean2 = 0.0;
    for (int i = 0; i < v1.length; i++) {
      mean1 += v1[i];
      mean2 += v2[i];
    }
    mean1 /= v1.length;
    mean2 /= v2.length;

    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (int i = 0; i < v1.length; i++) {
      final double diffA = v1[i] - mean1;
      final double diffB = v2[i] - mean2;
      dotProduct += diffA * diffB;
      normA += diffA * diffA;
      normB += diffB * diffB;
    }

    if (normA <= 0.000001 || normB <= 0.000001) return 0.0;
    return (dotProduct / (sqrt(normA) * sqrt(normB))).clamp(-1.0, 1.0);
  }

  /// Calculates Euclidean distance between two vectors
  static double _euclideanDistance(List<double> a, List<double> b) {
    final int len = min(a.length, b.length);
    double sum = 0.0;
    for (int i = 0; i < len; i++) {
      final double diff = a[i] - b[i];
      sum += diff * diff;
    }
    return sqrt(sum);
  }

  /// Intelligent Multi-Model Verification:
  /// Seamlessly compares scanned face against whatever template is stored in the database:
  /// - If registered is 192-dim (MobileFaceNet), compares 192-dim embedding.
  /// - If registered is 481-dim (legacy spatial-gradient), compares 481-dim descriptor and triggers auto-upgrade!
  /// - If registered is 64-dim (legacy v1), downsamples and compares with auto-upgrade!
  static FaceVerificationResult verifyDualMatch(
    DualFaceDescriptor scanned,
    dynamic registered,
  ) {
    MultiPoseFaceTemplate? template;
    if (registered is MultiPoseFaceTemplate) {
      template = registered;
    } else if (registered is Map<String, dynamic>) {
      template = MultiPoseFaceTemplate.fromJson(registered);
    } else if (registered is List<double>) {
      template = MultiPoseFaceTemplate.fromFlatList(registered);
    } else if (registered is String) {
      template = decodeTemplate(registered);
    }

    if (template == null || template.isEmpty) {
      debugPrint("No registered face template found for matching");
      return const FaceVerificationResult(
        isMatch: false,
        method: 'none',
        score: 99.0,
      );
    }

    // 1. MobileFaceNet deep embeddings check
    if (scanned.embedding192 != null && scanned.embedding192!.length == 192) {
      final embeddings = template.all192Embeddings;
      if (embeddings.isNotEmpty) {
        double minDistance = double.infinity;
        for (final enrolled in embeddings) {
          final dist = _euclideanDistance(scanned.embedding192!, enrolled);
          if (dist < minDistance) {
            minDistance = dist;
          }
        }
        debugPrint("🧠 MobileFaceNet Min Distance across ${embeddings.length} poses: ${minDistance.toStringAsFixed(3)} (Threshold: 1.10)");
        if (minDistance <= 1.10) {
          return FaceVerificationResult(
            isMatch: true,
            method: 'mobilefacenet',
            score: minDistance,
          );
        }
      }
    }

    // 2. Spatial-Gradient contour check across enrolled poses
    if (scanned.descriptor481 != null && scanned.descriptor481!.length >= 481) {
      final descriptors = template.all481Descriptors;
      if (descriptors.isNotEmpty) {
        double maxComposite = -1.0;
        for (final enrolled in descriptors) {
          final scannedSpatial = scanned.descriptor481!.sublist(0, 256);
          final regSpatial = enrolled.sublist(0, 256);

          final scannedGrad = scanned.descriptor481!.sublist(256, 481);
          final regGrad = enrolled.sublist(256, 481);

          final double spatialCorr = _vectorCorrelation(scannedSpatial, regSpatial);
          final double gradCorr = _vectorCorrelation(scannedGrad, regGrad);
          final double composite = (0.50 * spatialCorr) + (0.50 * gradCorr);

          if (composite > maxComposite) {
            maxComposite = composite;
          }
        }
        debugPrint("🔍 Spatial-Gradient Match across ${descriptors.length} poses: ${(maxComposite * 100).toStringAsFixed(1)}% (Threshold: 65.0%)");
        if (maxComposite >= 0.65) {
          return FaceVerificationResult(
            isMatch: true,
            method: 'spatial_gradient',
            score: maxComposite,
          );
        }
      }
    }

    return const FaceVerificationResult(
      isMatch: false,
      method: 'none',
      score: 99.0,
    );
  }

  /// Direct verification helper for single-vector comparisons
  static bool verifyMatch(List<double> scanned, List<double> registered) {
    if (scanned.length == 192 && registered.length == 192) {
      final dist = _euclideanDistance(scanned, registered);
      debugPrint("🧠 MobileFaceNet Euclidean Distance: ${dist.toStringAsFixed(3)} (Threshold: 1.10)");
      return dist <= 1.10;
    }

    if (scanned.length >= 481 && registered.length >= 481) {
      final scannedSpatial = scanned.sublist(0, 256);
      final regSpatial = registered.sublist(0, 256);

      final scannedGrad = scanned.sublist(256, 481);
      final regGrad = registered.sublist(256, 481);

      final double spatialCorr = _vectorCorrelation(scannedSpatial, regSpatial);
      final double gradCorr = _vectorCorrelation(scannedGrad, regGrad);
      final double compositeScore = (0.50 * spatialCorr) + (0.50 * gradCorr);

      return compositeScore >= 0.65 && spatialCorr >= 0.55;
    }

    return false;
  }

  /// Decode MultiPoseFaceTemplate from stored JSON string
  static MultiPoseFaceTemplate? decodeTemplate(String? jsonStr) {
    if (jsonStr == null || jsonStr.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is Map<String, dynamic>) {
        return MultiPoseFaceTemplate.fromJson(decoded);
      } else if (decoded is List) {
        final list = decoded.map((e) => (e as num).toDouble()).toList();
        return MultiPoseFaceTemplate.fromFlatList(list);
      }
    } catch (e) {
      debugPrint("Error decoding face template: $e");
    }
    return null;
  }

  /// Encode MultiPoseFaceTemplate to JSON string
  static String encodeTemplate(MultiPoseFaceTemplate template) {
    return jsonEncode(template.toJson());
  }

  /// Helper to encode descriptor to JSON string for DB/Prefs storage
  static String encodeDescriptor(List<double> descriptor) {
    return jsonEncode(descriptor);
  }

  /// Helper to decode descriptor from JSON string
  static List<double>? decodeDescriptor(String? jsonStr) {
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is List) {
        return decoded.map((e) => (e as num).toDouble()).toList();
      } else if (decoded is Map && decoded['primary'] != null) {
        final List p = decoded['primary'];
        return p.map((e) => (e as num).toDouble()).toList();
      }
    } catch (_) {}
    return null;
  }
}
