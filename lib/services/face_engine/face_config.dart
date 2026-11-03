/// Configuration for face authentication engine.
/// All values are immutable after construction.
class FaceConfig {
  const FaceConfig({
    this.recognitionThreshold = 1.05,
    this.minFaceSize = 40,
    this.maxRollAngle = 45.0,
  });

  /// Recognition threshold for L2-normalized embeddings.
  /// Lower values are more strict. Default: 1.05
  final double recognitionThreshold;

  /// Minimum face size (width/height) in pixels. Default: 40
  final int minFaceSize;

  /// Maximum allowed head roll angle in degrees. Default: 45.0
  final double maxRollAngle;

  /// Default configuration
  static const FaceConfig defaultConfig = FaceConfig();

  @override
  String toString() {
    return 'FaceConfig(threshold: $recognitionThreshold, minSize: $minFaceSize, maxRoll: $maxRollAngle)';
  }
}
