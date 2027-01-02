import 'package:saber/i18n/strings.g.dart';

/// Compile-safe localized strings added for Evoru QA fixes without requiring
/// `dart run slang` regeneration.
abstract final class EvoruExtraStrings {
  static bool get _isSpanish =>
      LocaleSettings.currentLocale.languageCode == 'es';

  static String get trashRetentionTitle =>
      _isSpanish ? 'Retención de la papelera' : 'Trash retention';

  static String trashRetentionSubtitle(int days) {
    if (days <= 0) {
      return _isSpanish
          ? 'Los elementos en la papelera nunca se borran automáticamente'
          : 'Items in trash are never automatically deleted';
    }
    return _isSpanish
        ? 'Borrar definitivamente después de $days días'
        : 'Permanently delete after $days days';
  }

  static String trashRetentionOption(int days) {
    if (days <= 0) return _isSpanish ? 'Nunca' : 'Never';
    return '${days}d';
  }

  static String trashBanner(int days) {
    if (days <= 0) {
      return _isSpanish
          ? 'La eliminación automática de la papelera está desactivada.'
          : 'Automatic deletion from trash is disabled.';
    }
    return _isSpanish
        ? 'Las notas y carpetas eliminadas se conservan $days días antes de borrarse automáticamente.'
        : 'Deleted notes and folders are kept for $days days before being permanently removed.';
  }

  static String get trashNeverExpires =>
      _isSpanish ? 'No expira' : 'Never expires';

  static String trashFolderNotesCount(int count) {
    if (count == 0) return _isSpanish ? 'Carpeta vacía' : 'Empty folder';
    if (count == 1) return _isSpanish ? '1 nota' : '1 note';
    return _isSpanish ? '$count notas' : '$count notes';
  }

  static String get exportMenuTitle => _isSpanish ? 'Exportar' : 'Export';

  static String pngExportSaved(int count) {
    if (count <= 1) {
      return _isSpanish
          ? 'PNG guardado en Galería (Evoru)'
          : 'PNG saved to Gallery (Evoru)';
    }
    return _isSpanish
        ? '$count imágenes PNG guardadas en Galería (Evoru)'
        : '$count PNG images saved to Gallery (Evoru)';
  }

  static String pngExportPartial(int saved, int failed) => _isSpanish
      ? '$saved PNG guardados ($failed con error)'
      : '$saved PNGs saved ($failed failed)';

  static String get pngExportFailed => _isSpanish
      ? 'No se pudo exportar la imagen PNG'
      : 'Failed to export PNG image';

  static String get _lang => LocaleSettings.currentLocale.languageCode;

  static String get imageLock => switch (_lang) {
    'es' => 'Bloquear',
    'he' => 'נעילה',
    _ => 'Lock',
  };

  static String get imageUnlock => switch (_lang) {
    'es' => 'Desbloquear',
    'he' => 'ביטול נעילה',
    _ => 'Unlock',
  };

  static String get saveFailedExiting => switch (_lang) {
    'es' => 'No se pudo guardar; saliendo sin bloquear la nota',
    'he' => 'השמירה נכשלה; יוצא מהפתק',
    _ => 'Could not save right now; leaving note safely',
  };
}
