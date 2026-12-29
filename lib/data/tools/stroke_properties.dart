import 'package:perfect_freehand/perfect_freehand.dart';

extension StrokeOptionsExtension on StrokeOptions {
  static void setDefaults() {
    StrokeOptions.defaultSize = 5;
    StrokeOptions.defaultThinning = 0.45;
    StrokeOptions.defaultSmoothing = 0.15;
    StrokeOptions.defaultStreamline = 0.18;
    StrokeEndOptions.defaultTaperEnabled = false;
    StrokeEndOptions.defaultCap = true;
    StrokeOptions.defaultSimulatePressure = true;
  }
}
