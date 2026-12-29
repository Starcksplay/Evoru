import 'dart:typed_data';
import 'dart:ui';

import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/gesture_eraser.dart';

class ScratchEvalResult {
  final bool isScratch;
  final double confidence;
  final List<int> hitStrokeIndices;
  final List<EditableShape> hitShapes;
  final Float32List features;

  const ScratchEvalResult({
    required this.isScratch,
    required this.confidence,
    required this.hitStrokeIndices,
    required this.hitShapes,
    required this.features,
  });

  static final empty = ScratchEvalResult(
    isScratch: false,
    confidence: 0.0,
    hitStrokeIndices: const [],
    hitShapes: const [],
    features: Float32List(0),
  );
}

/// Wrapper de compatibilidad que delega en [GestureEraser] (geométrico puro, sin IA/MLP).
class MicroGestureAI {
  static double thresholdForSensitivity(int level) {
    switch (level) {
      case 0:
        return 0.40;
      case 2:
        return 0.80;
      case 1:
      default:
        return 0.60;
    }
  }

  static bool isQuickCandidate(List<Offset> rawPoints) => rawPoints.length >= 4;

  static ScratchEvalResult evaluateScratch({
    required List<Offset> scratchRawPoints,
    required List<List<Offset>> existingStrokePolylines,
    required List<Rect> existingStrokeBounds,
    required List<EditableShape> existingShapes,
    double scratchStrokeWidth = 4.0,
    List<double>? existingStrokeWidths,
    int sensitivity = 1,
  }) {
    final r = GestureEraser.evaluate(
      scratchRawPoints: scratchRawPoints,
      existingStrokePolylines: existingStrokePolylines,
      existingStrokeBounds: existingStrokeBounds,
      existingShapes: existingShapes,
      scratchStrokeWidth: scratchStrokeWidth,
      existingStrokeWidths: existingStrokeWidths,
      sensitivity: sensitivity,
    );
    return ScratchEvalResult(
      isScratch: r.isScratch,
      confidence: r.isScratch ? 1.0 : 0.0,
      hitStrokeIndices: r.hitStrokeIndices,
      hitShapes: r.hitShapes,
      features: Float32List(0),
    );
  }
}
