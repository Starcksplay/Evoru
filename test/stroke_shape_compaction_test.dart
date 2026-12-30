import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/data/editor/editor_core_info.dart';
import 'package:sbn/has_size.dart';
import 'package:sbn/tool_id.dart';

List<PointVector> _densePolyline(
  List<Offset> vertices, {
  required int stepsPerSegment,
  double pressure = 0.5,
}) {
  final out = <PointVector>[];
  for (int i = 0; i < vertices.length - 1; i++) {
    final a = vertices[i];
    final b = vertices[i + 1];
    for (int s = 0; s < stepsPerSegment; s++) {
      final t = s / stepsPerSegment;
      out.add(
        PointVector(
          a.dx + (b.dx - a.dx) * t,
          a.dy + (b.dy - a.dy) * t,
          pressure,
        ),
      );
    }
  }
  final last = vertices.last;
  out.add(PointVector(last.dx, last.dy, pressure));
  return out;
}

void main() {
  const page = HasSize(Size(1000, 1400));

  test('compacts dense legacy shapePen triangle preserving exact vertices', () {
    const vertices = [
      Offset(200, 50),
      Offset(400, 350),
      Offset(50, 350),
      Offset(200, 50),
    ];
    final densePoints = _densePolyline(vertices, stepsPerSegment: 60);
    expect(densePoints.length, 181);

    final original = Stroke(
      color: Stroke.defaultColor,
      pressureEnabled: false,
      options: StrokeOptions(size: 5),
      pageIndex: 0,
      page: page,
      toolId: ToolId.shapePen,
    )..points.addAll(densePoints);

    final reloaded = Stroke.fromJson(
      original.toJson(),
      fileVersion: EditorCoreInfo.sbnVersion,
      pageIndex: 0,
      page: page,
    );

    expect(reloaded.points.length, lessThan(densePoints.length));
    final simplified = Stroke.simplifyCollinearPoints(reloaded.points);
    expect(simplified.length, vertices.length);
    for (int i = 0; i < vertices.length; i++) {
      expect(simplified[i].x, moreOrLessEquals(vertices[i].dx, epsilon: 0.01));
      expect(simplified[i].y, moreOrLessEquals(vertices[i].dy, epsilon: 0.01));
    }
  });

  test('compacts dense legacy shapePen arrow preserving tip and wings', () {
    const vertices = [
      Offset(50, 200),
      Offset(350, 200),
      Offset(325, 185),
      Offset(350, 200),
      Offset(325, 215),
    ];
    final densePoints = _densePolyline(vertices, stepsPerSegment: 45);
    expect(densePoints.length, 181);

    final original = Stroke(
      color: Stroke.defaultColor,
      pressureEnabled: false,
      options: StrokeOptions(size: 5),
      pageIndex: 0,
      page: page,
      toolId: ToolId.shapePen,
    )..points.addAll(densePoints);

    final reloaded = Stroke.fromJson(
      original.toJson(),
      fileVersion: EditorCoreInfo.sbnVersion,
      pageIndex: 0,
      page: page,
    );

    expect(reloaded.points.length, lessThan(densePoints.length));
    final simplified = Stroke.simplifyCollinearPoints(reloaded.points);
    expect(simplified.length, vertices.length);
    for (int i = 0; i < vertices.length; i++) {
      expect(simplified[i].x, moreOrLessEquals(vertices[i].dx, epsilon: 0.01));
      expect(simplified[i].y, moreOrLessEquals(vertices[i].dy, epsilon: 0.01));
    }
  });

  test('does not compact dense ballpointPen stroke with 200 points', () {
    final densePoints = _densePolyline(
      const [Offset(50, 100), Offset(650, 100)],
      stepsPerSegment: 199,
    );
    expect(densePoints.length, 200);

    final original = Stroke(
      color: Stroke.defaultColor,
      pressureEnabled: true,
      options: StrokeOptions(size: 5),
      pageIndex: 0,
      page: page,
      toolId: ToolId.ballpointPen,
    )..points.addAll(densePoints);

    final reloaded = Stroke.fromJson(
      original.toJson(),
      fileVersion: EditorCoreInfo.sbnVersion,
      pageIndex: 0,
      page: page,
    );

    expect(reloaded.points.length, 200);
  });
}
