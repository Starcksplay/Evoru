import 'package:flutter_quill/flutter_quill.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/editable_shapes.dart';
import 'package:saber/components/canvas/image/editor_image.dart';
import 'package:saber/data/editor/page.dart';
import 'package:sbn/canvas_background_pattern.dart';
import 'package:sbn/change.dart';

class EditorHistory {
  static const maxHistoryLength = 100;

  /// A stack of the changes that have been made in the editor.
  /// The last element is used when undoing.
  ///
  /// See also: [_future]
  final List<Historic> _past = [];

  /// A stack of the changes that have been undone in the editor.
  /// The last element is used when redoing.
  ///
  /// See also: [_past]
  final List<Historic> _future = [];

  /// The last saved state in the history.
  /// This is used to determine whether an autosave is needed.
  Historic? _lastSaved;

  /// True if redo is possible.
  /// We don't directly clear [_future] because we sometimes need to
  /// reject strokes (i.e. accidental strokes when zooming).
  var _isRedoPossible = false;

  /// True if redo was possible right before the most recent single-stroke
  /// [HistoricAdd] (so [removeAccidentalStroke] can restore redo without
  /// resurrecting a stale dead branch after real edits).
  var _redoPreservedForAccidentalStroke = false;

  /// Removes an element from the [_past] stack,
  /// adds it to the [_future] stack, and returns it.
  ///
  /// Please check [canUndo] first: this method will
  /// throw an exception if there is nothing to undo.
  Historic undo() {
    if (_past.isEmpty) throw Exception('Nothing to undo');
    final item = _past.removeLast();
    _future.add(item);
    if (_future.length > maxHistoryLength) _future.removeAt(0);
    _redoPreservedForAccidentalStroke = false;
    return item;
  }

  /// Removes an element from the [_future] stack,
  /// adds it to the [_past] stack, and returns it.
  ///
  /// Please check [canRedo] first: this method will
  /// throw an exception if there is nothing to redo.
  Historic redo() {
    if (_future.isEmpty) throw Exception('Nothing to redo');
    final item = _future.removeLast();
    _past.add(item);
    _redoPreservedForAccidentalStroke = false;
    return item;
  }

  /// Allows you to see the last item in the [_past] stack
  /// without removing it.
  ///
  /// Please check [canUndo] first: this method will
  /// throw an exception if there is nothing to undo.
  Historic peekUndo() {
    if (_past.isEmpty) throw Exception('Nothing to undo');
    return _past.last;
  }

  /// Allows you to see the last item in the [_future] stack
  /// without removing it.
  ///
  /// Please check [canRedo] first: this method will
  /// throw an exception if there is nothing to redo.
  Historic peekRedo() {
    if (_future.isEmpty) throw Exception('Nothing to redo');
    return _future.last;
  }

  /// Adds an item to the [_past] stack.
  void recordChange(Historic item) {
    assert(
      item is! HistoricQuillReverseChange,
      'HistoricQuillReverseChange is just a hack to make undoing quill changes easier. It should just be recorded as a quill change.',
    );

    final isSingleStrokeAdd =
        item is HistoricAdd &&
        item.strokes.length == 1 &&
        item.images.isEmpty &&
        item.shapes.isEmpty;
    if (_isRedoPossible && isSingleStrokeAdd) {
      // Keep _future only for one immediate accidental-stroke rejection.
      _redoPreservedForAccidentalStroke = true;
    } else {
      _future.clear();
      _redoPreservedForAccidentalStroke = false;
    }

    _past.add(item);
    if (_past.length > maxHistoryLength) _past.removeAt(0);
    _isRedoPossible = false;
  }

  /// Returns the most recent history item (used to snapshot the exact state
  /// written during an async save).
  Historic? get lastChange => _past.lastOrNull;

  static const _unspecifiedSavedSnapshot = Object();

  /// Marks the last change as saved to disk.
  /// When [item] is provided (including explicit `null` when saving an empty
  /// history state), marks that exact snapshot as saved so a newer edit
  /// arriving during an async disk write is never falsely marked saved.
  void markLastChangeAsSaved([Object? item = _unspecifiedSavedSnapshot]) {
    if (identical(item, _unspecifiedSavedSnapshot)) {
      _lastSaved = _past.lastOrNull;
    } else {
      _lastSaved = item as Historic?;
    }
  }

  /// Whether the current state is saved to disk.
  ///
  /// Note that this explicitly checks the last change in the history,
  /// not whether _past is empty. This is because _past items can be discarded
  /// if the history exceeds [maxHistoryLength].
  bool get isCurrentStateSaved {
    return _past.lastOrNull == _lastSaved;
  }

  /// Removes the last history item due to a rejected stroke.
  /// This does essentially the opposite of [recordChange].
  Historic? removeAccidentalStroke() {
    if (_past.isEmpty) return null;
    final last = _past.last;
    if (last is! HistoricAdd ||
        last.strokes.length != 1 ||
        last.images.isNotEmpty ||
        last.shapes.isNotEmpty) {
      return null;
    }
    if (_redoPreservedForAccidentalStroke) {
      _isRedoPossible = true;
      _redoPreservedForAccidentalStroke = false;
    }
    return _past.removeLast();
  }

  /// Returns true if there is something to undo.
  bool get canUndo {
    return _past.isNotEmpty;
  }

  /// Returns true if there is something to redo.
  bool get canRedo {
    return _isRedoPossible && _future.isNotEmpty;
  }

  set canRedo(bool isRedoPossible) {
    _isRedoPossible = isRedoPossible;
  }

  void clearRedo() {
    _future.clear();
  }
}

/// A history item representing a change in the editor state.
sealed class Historic {
  @protected
  const new();

  /// The reverse of this change,
  /// e.g. switching between [HistoricAdd] and [HistoricDelete].
  Historic reverse();
}

/// A stroke or image was drawn/added.
class const HistoricAdd({
  required final List<Stroke> strokes,
  required final List<EditorImage> images,
  final List<EditableShape> shapes = const [],
  final int? shapesPageIndex,
}) extends Historic {
  @override
  HistoricDelete reverse() => .new(
    strokes: strokes,
    images: images,
    shapes: shapes,
    shapesPageIndex: shapesPageIndex,
  );
}

/// A stroke or image was erased/deleted.
class const HistoricDelete({
  required final List<Stroke> strokes,
  required final List<EditorImage> images,
  final List<EditableShape> shapes = const [],
  final int? shapesPageIndex,
}) extends Historic {
  @override
  HistoricAdd reverse() => .new(
    strokes: strokes,
    images: images,
    shapes: shapes,
    shapesPageIndex: shapesPageIndex,
  );
}

/// A stroke or image was moved.
///
/// If [pageIndex] does not equal [prevPageIndex],
/// they were moved across pages.
class const HistoricMove({
  required final int pageIndex,
  required final int prevPageIndex,
  required final List<Stroke> strokes,
  required final List<EditorImage> images,
  required final Rect offset,
  final List<EditableShape> shapes = const [],
}) extends Historic {
  @override
  HistoricMove reverse() => .new(
    pageIndex: prevPageIndex,
    prevPageIndex: pageIndex,
    strokes: strokes,
    images: images,
    shapes: shapes,
    offset: .fromLTRB(-offset.left, -offset.top, -offset.right, -offset.bottom),
  );
}

/// A [page] was inserted at [pageIndex].
class const HistoricPageInsert({
  required final int pageIndex,
  required final EditorPage page,
}) extends Historic {
  @override
  HistoricPageDelete reverse() => .new(pageIndex: pageIndex, page: page);
}

/// The [page] at [pageIndex] was deleted.
class const HistoricPageDelete({
  required final int pageIndex,
  required final EditorPage page,
}) extends Historic {
  @override
  HistoricPageInsert reverse() => .new(pageIndex: pageIndex, page: page);
}

/// Multiple [pages] were inserted starting at [pageIndex].
class const HistoricMultiplePageInsert({
  required final int pageIndex,
  required final List<EditorPage> pages,
}) extends Historic {
  @override
  HistoricMultiplePageDelete reverse() =>
      .new(pageIndex: pageIndex, pages: pages);
}

/// Multiple [pages] were deleted starting at [pageIndex].
class const HistoricMultiplePageDelete({
  required final int pageIndex,
  required final List<EditorPage> pages,
}) extends Historic {
  @override
  HistoricMultiplePageInsert reverse() =>
      .new(pageIndex: pageIndex, pages: pages);
}

/// A change in the Quill text editor.
class const HistoricQuillChange({
  required final int pageIndex,
  required final DocChange quillChange,
}) extends Historic {
  @override
  HistoricQuillReverseChange reverse() =>
      .new(pageIndex: pageIndex, quillChange: quillChange);
}

/// A reversed change in the Quill text editor.
///
/// The [quillChange] is equivalent to the non-reversed class' [quillChange].
/// This class is just a hack to make interfacing with Quill easier.
class const HistoricQuillReverseChange({
  required final int pageIndex,
  required final DocChange quillChange,
}) extends Historic {
  @override
  HistoricQuillChange reverse() =>
      .new(pageIndex: pageIndex, quillChange: quillChange);
}

/// Some strokes' and/or editable shapes' colors were changed.
class const HistoricColorChange({
  required final int pageIndex,
  required final Map<Stroke, Change<Color>> colorChanges,
  final Map<EditableShape, Change<Color>> shapeColorChanges = const {},
}) extends Historic {
  @override
  HistoricColorChange reverse() => .new(
    pageIndex: pageIndex,
    colorChanges: colorChanges.map(
      (key, value) => MapEntry(key, value.reverse()),
    ),
    shapeColorChanges: shapeColorChanges.map(
      (key, value) => MapEntry(key, value.reverse()),
    ),
  );
}

/// A page's background pattern was changed.
class const HistoricBackgroundPatternChange({
  required final int pageIndex,
  required final Change<CanvasBackgroundPattern> change,
}) extends Historic {
  @override
  HistoricBackgroundPatternChange reverse() =>
      .new(pageIndex: pageIndex, change: change.reverse());
}

/// A straight line's endpoints were stretched/moved.
class const HistoricLineStretch({
  required final Stroke stroke,
  required final Offset oldStart,
  required final Offset oldEnd,
  required final Offset newStart,
  required final Offset newEnd,
}) extends Historic {
  @override
  HistoricLineStretch reverse() => .new(
    stroke: stroke,
    oldStart: newStart,
    oldEnd: newEnd,
    newStart: oldStart,
    newEnd: oldEnd,
  );
}

/// Selected strokes (and optionally editable shapes) were resized from [oldBounds] to [newBounds].
class const HistoricResizeStrokes({
  required final List<Stroke> strokes,
  required final Rect oldBounds,
  required final Rect newBounds,
  final int? shapesPageIndex,
  final List<Map<String, dynamic>> beforeShapeJsons = const [],
  final List<Map<String, dynamic>> afterShapeJsons = const [],
}) extends Historic {
  @override
  HistoricResizeStrokes reverse() => .new(
    strokes: strokes,
    oldBounds: newBounds,
    newBounds: oldBounds,
    shapesPageIndex: shapesPageIndex,
    beforeShapeJsons: afterShapeJsons,
    afterShapeJsons: beforeShapeJsons,
  );
}

/// Converts a hand-drawn [rawStroke] into a parametric [shape] (Hold-to-Snap).
class const HistoricShapeConvert({
  required final int pageIndex,
  required final Stroke rawStroke,
  required final EditableShape shape,
  final bool reversed = false,
}) extends Historic {
  @override
  HistoricShapeConvert reverse() => .new(
    pageIndex: pageIndex,
    rawStroke: rawStroke,
    shape: shape,
    reversed: !reversed,
  );
}

/// One or more [EditableShape]s were added.
class const HistoricShapeAdd({
  required final int pageIndex,
  required final List<EditableShape> shapes,
  /// Existing shapes mutated atomically alongside this addition (e.g.
  /// auto-extended table rows/columns), stored as `(beforeJson, afterJson)`.
  final List<(Map<String, dynamic>, Map<String, dynamic>)> sideEffects =
      const [],
}) extends Historic {
  @override
  HistoricShapeDelete reverse() => .new(
    pageIndex: pageIndex,
    shapes: shapes,
    sideEffects: sideEffects,
  );
}

/// One or more [EditableShape]s were deleted/erased.
class const HistoricShapeDelete({
  required final int pageIndex,
  required final List<EditableShape> shapes,
  final List<(Map<String, dynamic>, Map<String, dynamic>)> sideEffects =
      const [],
}) extends Historic {
  @override
  HistoricShapeAdd reverse() => .new(
    pageIndex: pageIndex,
    shapes: shapes,
    sideEffects: sideEffects,
  );
}

/// One or more [removed] strokes were replaced by [added] fragments (precise eraser).
class const HistoricReplaceStrokes({
  required final List<Stroke> removed,
  required final List<Stroke> added,
}) extends Historic {
  @override
  HistoricReplaceStrokes reverse() => .new(removed: added, added: removed);
}

/// An [EditableShape] was moved or resized via handles.
class const HistoricShapeEdit({
  required final int pageIndex,
  required final Map<String, dynamic> beforeJson,
  required final Map<String, dynamic> afterJson,

  /// Other shapes changed by the same gesture (table group), as
  /// (beforeJson, afterJson) pairs restored in the same Undo.
  final List<(Map<String, dynamic>, Map<String, dynamic>)> extraEdits =
      const [],
}) extends Historic {
  @override
  HistoricShapeEdit reverse() => .new(
    pageIndex: pageIndex,
    beforeJson: afterJson,
    afterJson: beforeJson,
    extraEdits: [
      for (final (before, after) in extraEdits) (after, before),
    ],
  );
}

/// The whole A4 whiteboard was cleared in one action: every stroke,
/// image, editable shape, background image and Quill text across all
/// pages, so a single Undo restores everything (and Redo clears again).
///
/// [reversed] is false for the recorded clear (undoing it restores the
/// content) and true for its reverse (redoing clears again), mirroring
/// [HistoricShapeConvert]. Quill text is stored as delta JSON per page
/// because excess pages may be disposed while cleared.
class const HistoricClearBoard({
  required final List<Stroke> strokes,
  required final List<EditorImage> images,
  final Map<int, List<EditableShape>> shapesByPage = const {},
  final Map<int, EditorImage> backgroundImagesByPage = const {},
  final Map<int, List<dynamic>> quillDeltasByPage = const {},
  final bool reversed = false,
}) extends Historic {
  @override
  HistoricClearBoard reverse() => .new(
    strokes: strokes,
    images: images,
    shapesByPage: shapesByPage,
    backgroundImagesByPage: backgroundImagesByPage,
    quillDeltasByPage: quillDeltasByPage,
    reversed: !reversed,
  );
}

/// A lasso selection was rotated around [pivot] by [angleRad].
class const HistoricRotateSelection({
  required final int pageIndex,
  required final Offset pivot,
  required final double angleRad,
  required final List<Stroke> strokes,
  required final List<EditorImage> images,
  final List<EditableShape> shapes = const [],
}) extends Historic {
  @override
  HistoricRotateSelection reverse() => .new(
    pageIndex: pageIndex,
    pivot: pivot,
    angleRad: -angleRad,
    strokes: strokes,
    images: images,
    shapes: shapes,
  );
}
