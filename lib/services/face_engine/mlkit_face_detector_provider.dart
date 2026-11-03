import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:smart_fir_ui/services/face_engine/face_auth_engine.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart'
    as mlkit;

/// Google ML Kit implementation for FaceDetectorProvider.
class MLKitFaceDetectorProvider implements FaceDetectorProvider {
  MLKitFaceDetectorProvider({
    this.noFaceMessage =
        'No face detected. Please ensure:\n'
        '• Your face is clearly visible\n'
        '• Good lighting conditions\n'
        '• Face is frontal (not side profile)',
    this.multipleFacesMessage,
    this.missingLandmarksMessage =
        'Required face landmarks missing. '
        'Please use a clear frontal face photo.',
  }) {
    final options = mlkit.FaceDetectorOptions(
      enableLandmarks: true,
      performanceMode: mlkit.FaceDetectorMode.accurate,
    );
    _faceDetector = mlkit.FaceDetector(options: options);
  }
  late mlkit.FaceDetector _faceDetector;
  final String noFaceMessage;
  final String Function(int count)? multipleFacesMessage;
  final String missingLandmarksMessage;

  @override
  Future<FaceDetectionResult> detectFace(File imageFile) async {
    final inputImage = mlkit.InputImage.fromFile(imageFile);
    final faces = await _faceDetector.processImage(inputImage);

    if (faces.isEmpty) {
      throw Exception(noFaceMessage);
    }
    if (faces.length > 1) {
      final message =
          multipleFacesMessage?.call(faces.length) ??
          'Multiple faces detected (${faces.length} faces).\n'
              'Please ensure only one person is in the image.';
      throw Exception(message);
    }

    final face = faces.first;
    final box = face.boundingBox;
    final leftEye = face.landmarks[mlkit.FaceLandmarkType.leftEye];
    final rightEye = face.landmarks[mlkit.FaceLandmarkType.rightEye];
    final noseTip = face.landmarks[mlkit.FaceLandmarkType.noseBase];
    final leftMouth = face.landmarks[mlkit.FaceLandmarkType.leftMouth];
    final rightMouth = face.landmarks[mlkit.FaceLandmarkType.rightMouth];

    Point<double> pLeftEye;
    Point<double> pRightEye;
    Point<double> pNose;
    Point<double> pLeftMouth;
    Point<double> pRightMouth;

    if (leftEye != null && rightEye != null) {
      pLeftEye = Point(leftEye.position.x.toDouble(), leftEye.position.y.toDouble());
      pRightEye = Point(rightEye.position.x.toDouble(), rightEye.position.y.toDouble());

      final dx = pRightEye.x - pLeftEye.x;
      final dy = pRightEye.y - pLeftEye.y;
      final eyeDist = sqrt(dx * dx + dy * dy);
      final ux = eyeDist > 0 ? dx / eyeDist : 1.0;
      final uy = eyeDist > 0 ? dy / eyeDist : 0.0;
      final vx = -uy;
      final vy = ux;
      final midEyeX = (pLeftEye.x + pRightEye.x) / 2.0;
      final midEyeY = (pLeftEye.y + pRightEye.y) / 2.0;

      if (noseTip != null) {
        pNose = Point(noseTip.position.x.toDouble(), noseTip.position.y.toDouble());
      } else {
        pNose = Point(midEyeX + vx * eyeDist * 0.60, midEyeY + vy * eyeDist * 0.60);
      }

      final mouthCenterX = midEyeX + vx * eyeDist * 1.10;
      final mouthCenterY = midEyeY + vy * eyeDist * 1.10;

      if (leftMouth != null) {
        pLeftMouth = Point(leftMouth.position.x.toDouble(), leftMouth.position.y.toDouble());
      } else {
        pLeftMouth = Point(mouthCenterX - ux * eyeDist * 0.35, mouthCenterY - uy * eyeDist * 0.35);
      }

      if (rightMouth != null) {
        pRightMouth = Point(rightMouth.position.x.toDouble(), rightMouth.position.y.toDouble());
      } else {
        pRightMouth = Point(mouthCenterX + ux * eyeDist * 0.35, mouthCenterY + uy * eyeDist * 0.35);
      }
    } else {
      // Robust geometric estimation from bounding box if individual eyes are low-contrast
      final double bLeft = box.left.toDouble();
      final double bTop = box.top.toDouble();
      final double bW = box.width.toDouble();
      final double bH = box.height.toDouble();

      pLeftEye = Point(bLeft + bW * 0.32, bTop + bH * 0.38);
      pRightEye = Point(bLeft + bW * 0.68, bTop + bH * 0.38);
      pNose = Point(bLeft + bW * 0.50, bTop + bH * 0.56);
      pLeftMouth = Point(bLeft + bW * 0.35, bTop + bH * 0.76);
      pRightMouth = Point(bLeft + bW * 0.65, bTop + bH * 0.76);
    }

    // Ensure eye and mouth orientation strictly matches MobileFaceNet canonical template:
    // canonicalLandmarks[0] is IMAGE LEFT (smaller X)
    // canonicalLandmarks[1] is IMAGE RIGHT (larger X)
    // canonicalLandmarks[3] is IMAGE LEFT MOUTH
    // canonicalLandmarks[4] is IMAGE RIGHT MOUTH
    Point<double> eyeLeft = pLeftEye;
    Point<double> eyeRight = pRightEye;
    Point<double> mouthLeft = pLeftMouth;
    Point<double> mouthRight = pRightMouth;

    final vx = eyeRight.x - eyeLeft.x;
    final vy = eyeRight.y - eyeLeft.y;
    final midX = (eyeLeft.x + eyeRight.x) / 2.0;
    final midY = (eyeLeft.y + eyeRight.y) / 2.0;
    final dNx = pNose.x - midX;
    final dNy = pNose.y - midY;

    // 2D cross product: vx * dNy - vy * dNx
    // For canonical upright orientation, vx > 0 and dNy > 0 -> cross > 0.
    final cross = vx * dNy - vy * dNx;
    if (cross < 0) {
      eyeLeft = pRightEye;
      eyeRight = pLeftEye;
    }

    final eyeDirX = eyeRight.x - eyeLeft.x;
    final eyeDirY = eyeRight.y - eyeLeft.y;
    final projA = (pLeftMouth.x - midX) * eyeDirX + (pLeftMouth.y - midY) * eyeDirY;
    final projB = (pRightMouth.x - midX) * eyeDirX + (pRightMouth.y - midY) * eyeDirY;

    if (projA < projB) {
      mouthLeft = pLeftMouth;
      mouthRight = pRightMouth;
    } else {
      mouthLeft = pRightMouth;
      mouthRight = pLeftMouth;
    }

    return FaceDetectionResult(
      landmarks: [
        FaceLandmark(Point(eyeLeft.x.round(), eyeLeft.y.round())),
        FaceLandmark(Point(eyeRight.x.round(), eyeRight.y.round())),
        FaceLandmark(Point(pNose.x.round(), pNose.y.round())),
        FaceLandmark(Point(mouthLeft.x.round(), mouthLeft.y.round())),
        FaceLandmark(Point(mouthRight.x.round(), mouthRight.y.round())),
      ],
      boundingBox: face.boundingBox,
      headEulerAngleX: face.headEulerAngleX,
      headEulerAngleY: face.headEulerAngleY,
      headEulerAngleZ: face.headEulerAngleZ,
    );
  }

  /// Non-throwing fast face inspector to check pose angles in real-time
  Future<FaceDetectionResult?> inspectFace(File imageFile) async {
    try {
      final inputImage = mlkit.InputImage.fromFile(imageFile);
      final faces = await _faceDetector.processImage(inputImage);
      if (faces.isEmpty) return null;
      final face = faces.first;
      return FaceDetectionResult(
        landmarks: [],
        boundingBox: face.boundingBox,
        headEulerAngleX: face.headEulerAngleX,
        headEulerAngleY: face.headEulerAngleY,
        headEulerAngleZ: face.headEulerAngleZ,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    unawaited(_faceDetector.close());
  }
}
