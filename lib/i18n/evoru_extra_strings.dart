import 'package:saber/i18n/strings.g.dart';

/// Compile-safe localized strings added for Evoru QA fixes across `es`, `en`,
/// and `he` without requiring `dart run slang` regeneration.
abstract final class EvoruExtraStrings {
  static String get _lang => LocaleSettings.currentLocale.languageCode;

  static String get trashRetentionTitle => switch (_lang) {
    'es' => 'Retención de la papelera',
    'he' => 'שמירת פריטים באשפה',
    _ => 'Trash retention',
  };

  static String trashRetentionSubtitle(int days) {
    if (days <= 0) {
      return switch (_lang) {
        'es' => 'Los elementos en la papelera nunca se borran automáticamente',
        'he' => 'פריטים באשפה לעולם אינם נמחקים אוטומטית',
        _ => 'Items in trash are never automatically deleted',
      };
    }
    return switch (_lang) {
      'es' => 'Borrar definitivamente después de $days días',
      'he' => 'מחיקה לצמיתות לאחר $days ימים',
      _ => 'Permanently delete after $days days',
    };
  }

  static String trashRetentionOption(int days) {
    if (days <= 0) {
      return switch (_lang) {
        'es' => 'Nunca',
        'he' => 'לעולם לא',
        _ => 'Never',
      };
    }
    return switch (_lang) {
      'he' => '$days י׳',
      _ => '${days}d',
    };
  }

  static String trashBanner(int days) {
    if (days <= 0) {
      return switch (_lang) {
        'es' => 'La eliminación automática de la papelera está desactivada.',
        'he' => 'המחיקה האוטומטית מהאשפה מושבתת.',
        _ => 'Automatic deletion from trash is disabled.',
      };
    }
    return switch (_lang) {
      'es' =>
        'Las notas y carpetas eliminadas se conservan $days días antes de borrarse automáticamente.',
      'he' =>
        'פתקים ותיקיות שנמחקו נשמרים למשך $days ימים לפני מחיקה אוטומטית לצמיתות.',
      _ =>
        'Deleted notes and folders are kept for $days days before being permanently removed.',
    };
  }

  static String get trashNeverExpires => switch (_lang) {
    'es' => 'No expira',
    'he' => 'ללא תפוגה',
    _ => 'Never expires',
  };

  static String trashFolderNotesCount(int count) {
    if (count == 0) {
      return switch (_lang) {
        'es' => 'Carpeta vacía',
        'he' => 'תיקייה ריקה',
        _ => 'Empty folder',
      };
    }
    if (count == 1) {
      return switch (_lang) {
        'es' => '1 nota',
        'he' => 'פתק אחד',
        _ => '1 note',
      };
    }
    return switch (_lang) {
      'es' => '$count notas',
      'he' => '$count פתקים',
      _ => '$count notes',
    };
  }

  static String get exportMenuTitle => switch (_lang) {
    'es' => 'Exportar',
    'he' => 'ייצוא',
    _ => 'Export',
  };

  static String get mergeSelectedInOneImage => switch (_lang) {
    'es' => 'Unir páginas en una sola imagen PNG',
    'he' => 'אחד עמודים לתמונת PNG אחת',
    _ => 'Combine pages into one PNG image',
  };

  static String pngExportSaved(int count) {
    if (count <= 1) {
      return switch (_lang) {
        'es' => 'PNG guardado en Galería (Evoru)',
        'he' => 'תמונת PNG נשמרה בגלריה (Evoru)',
        _ => 'PNG saved to Gallery (Evoru)',
      };
    }
    return switch (_lang) {
      'es' => '$count imágenes PNG guardadas en Galería (Evoru)',
      'he' => '$count תמונות PNG נשמרו בגלריה (Evoru)',
      _ => '$count PNG images saved to Gallery (Evoru)',
    };
  }

  static String pngExportPartial(int saved, int failed) => switch (_lang) {
    'es' => '$saved PNG exportados ($failed con error)',
    'he' => '$saved קובצי PNG יוצאו ($failed נכשלו)',
    _ => '$saved PNGs exported ($failed failed)',
  };

  static String get pngExportFailed => switch (_lang) {
    'es' => 'No se pudo exportar la imagen PNG',
    'he' => 'ייצוא תמונת ה-PNG נכשל',
    _ => 'Failed to export PNG image',
  };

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
