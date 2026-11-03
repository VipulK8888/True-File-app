import 'dart:convert';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_fir_ui/services/face_biometric_service.dart';
import 'package:smart_fir_ui/services/face_engine/alignment/face_alignment_helper.dart';
import 'package:smart_fir_ui/services/face_engine/detection/face_detector_provider.dart';

void main() {
  group('MultiPoseFaceTemplate & Biometric Matching Tests', () {
    test('Roundtrip serialization and deserialization', () {
      final frontal = List.generate(192, (i) => i * 0.005);
      final left = List.generate(192, (i) => i * 0.006);
      final right = List.generate(192, (i) => i * 0.007);
      final spatial = List.generate(481, (i) => (i % 10) * 0.1);

      final template = MultiPoseFaceTemplate(
        frontal192: frontal,
        left192: left,
        right192: right,
        frontalSpatial481: spatial,
      );

      final encoded = FaceBiometricService.encodeTemplate(template);
      expect(encoded.isNotEmpty, isTrue);

      final decoded = FaceBiometricService.decodeTemplate(encoded);
      expect(decoded, isNotNull);
      expect(decoded!.frontal192!.length, 192);
      expect(decoded.left192!.length, 192);
      expect(decoded.right192!.length, 192);
      expect(decoded.frontalSpatial481!.length, 481);
      expect(decoded.all192Embeddings.length, 3);
    });

    test('Backward compatibility with legacy flat List JSON string', () {
      final legacyList = List.generate(192, (i) => 0.05);
      final legacyJson = jsonEncode(legacyList);

      final decoded = FaceBiometricService.decodeTemplate(legacyJson);
      expect(decoded, isNotNull);
      expect(decoded!.all192Embeddings.length, 1);
      expect(decoded.frontal192!.length, 192);
    });

    test('Verification matches when scanned face matches left pose', () {
      final frontal = List.generate(192, (i) => 0.05);
      final left = List.generate(192, (i) => 0.10);
      final right = List.generate(192, (i) => 0.15);

      final template = MultiPoseFaceTemplate(
        frontal192: frontal,
        left192: left,
        right192: right,
      );

      // Scanned face is slightly noisy version of left pose
      final scannedLeft = List.generate(192, (i) => 0.10 + 0.01);
      final dual = DualFaceDescriptor(
        success: true,
        embedding192: scannedLeft,
      );

      final result = FaceBiometricService.verifyDualMatch(dual, template);
      expect(result.isMatch, isTrue);
      expect(result.method, 'mobilefacenet');
      expect(result.score, lessThan(1.10));
    });

    test('Verification rejects completely different face', () {
      final frontal = List.generate(192, (i) => 0.05);
      final template = MultiPoseFaceTemplate(frontal192: frontal);

      // Impostor with completely opposite values
      final impostor = List.generate(192, (i) => -0.80);
      final dual = DualFaceDescriptor(
        success: true,
        embedding192: impostor,
      );

      final result = FaceBiometricService.verifyDualMatch(dual, template);
      expect(result.isMatch, isFalse);
      expect(result.score, greaterThan(1.20));
    });

    test('Landmark auto-orientation prevents face collapse on unmirrored photos', () {
      // In unmirrored camera: subject leftEye has larger X (700), rightEye has smaller X (300)
      final rawLandmarks = [
        FaceLandmark(const Point(700, 500)), // subject leftEye
        FaceLandmark(const Point(300, 500)), // subject rightEye
        FaceLandmark(const Point(500, 650)), // noseBase
        FaceLandmark(const Point(650, 800)), // subject leftMouth
        FaceLandmark(const Point(350, 800)), // subject rightMouth
      ];

      final ordered = FaceAlignmentHelper.extractOrderedLandmarks(rawLandmarks);
      // Landmark 0 MUST be image left eye (x=300)
      expect(ordered[0][0], 300);
      // Landmark 1 MUST be image right eye (x=700)
      expect(ordered[1][0], 700);
      // Landmark 3 MUST be image left mouth (x=350)
      expect(ordered[3][0], 350);
      // Landmark 4 MUST be image right mouth (x=650)
      expect(ordered[4][0], 650);
    });
  });
}
