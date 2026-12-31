///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsHe extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsHe({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.he,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver);

	/// Metadata for the translations of <he>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final TranslationsHe _root = this; // ignore: unused_field

	@override 
	TranslationsHe $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsHe(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$common$he common = _Translations$common$he._(_root);
	@override late final _Translations$home$he home = _Translations$home$he._(_root);
	@override late final _Translations$sentry$he sentry = _Translations$sentry$he._(_root);
	@override late final _Translations$settings$he settings = _Translations$settings$he._(_root);
	@override late final _Translations$logs$he logs = _Translations$logs$he._(_root);
	@override late final _Translations$login$he login = _Translations$login$he._(_root);
	@override late final _Translations$profile$he profile = _Translations$profile$he._(_root);
	@override late final _Translations$appInfo$he appInfo = _Translations$appInfo$he._(_root);
	@override late final _Translations$update$he update = _Translations$update$he._(_root);
	@override late final _Translations$editor$he editor = _Translations$editor$he._(_root);
	@override late final _Translations$evoru$he evoru = _Translations$evoru$he._(_root);
}

// Path: common
class _Translations$common$he extends Translations$common$en {
	_Translations$common$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get done => 'סיום';
	@override String get continueBtn => 'המשך';
	@override String get cancel => 'ביטול';
}

// Path: home
class _Translations$home$he extends Translations$home$en {
	_Translations$home$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override late final _Translations$home$tabs$he tabs = _Translations$home$tabs$he._(_root);
	@override late final _Translations$home$titles$he titles = _Translations$home$titles$he._(_root);
	@override late final _Translations$home$tooltips$he tooltips = _Translations$home$tooltips$he._(_root);
	@override late final _Translations$home$create$he create = _Translations$home$create$he._(_root);
	@override String get welcome => 'ברוך בואך אל Evoru';
	@override String get invalidFormat => 'הקובץ שבחרת אינו נתמך. נא לבחור בקובץ sbn,‏ sbn2,‏ sba, או pdf.';
	@override String get noFiles => 'לא נמצאו קבצים';
	@override String get noPreviewAvailable => 'אין תצוגה מקדימה זמינה';
	@override String get createNewNote => 'יש להקיש על הכפתור „+” בשביל ליצור פתק חדש';
	@override String get backFolder => 'חזרה לתיקייה הקודמת';
	@override late final _Translations$home$newFolder$he newFolder = _Translations$home$newFolder$he._(_root);
	@override late final _Translations$home$renameNote$he renameNote = _Translations$home$renameNote$he._(_root);
	@override late final _Translations$home$moveNote$he moveNote = _Translations$home$moveNote$he._(_root);
	@override String get deleteNote => 'מחיקת פתק';
	@override late final _Translations$home$deleteNoteDialog$he deleteNoteDialog = _Translations$home$deleteNoteDialog$he._(_root);
	@override late final _Translations$home$renameFolder$he renameFolder = _Translations$home$renameFolder$he._(_root);
	@override late final _Translations$home$deleteFolder$he deleteFolder = _Translations$home$deleteFolder$he._(_root);
	@override late final _Translations$home$sort$he sort = _Translations$home$sort$he._(_root);
	@override late final _Translations$home$layout$he layout = _Translations$home$layout$he._(_root);
}

// Path: sentry
class _Translations$sentry$he extends Translations$sentry$en {
	_Translations$sentry$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override late final _Translations$sentry$consent$he consent = _Translations$sentry$consent$he._(_root);
}

// Path: settings
class _Translations$settings$he extends Translations$settings$en {
	_Translations$settings$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override late final _Translations$settings$prefCategories$he prefCategories = _Translations$settings$prefCategories$he._(_root);
	@override late final _Translations$settings$prefLabels$he prefLabels = _Translations$settings$prefLabels$he._(_root);
	@override late final _Translations$settings$prefDescriptions$he prefDescriptions = _Translations$settings$prefDescriptions$he._(_root);
	@override late final _Translations$settings$themeModes$he themeModes = _Translations$settings$themeModes$he._(_root);
	@override late final _Translations$settings$layoutSizes$he layoutSizes = _Translations$settings$layoutSizes$he._(_root);
	@override late final _Translations$settings$accentColorPicker$he accentColorPicker = _Translations$settings$accentColorPicker$he._(_root);
	@override String get systemLanguage => 'ברירת מחדל';
	@override List<String> get axisDirections => [
		'למעלה',
		'ימין',
		'למטה',
		'שמאל',
	];
	@override late final _Translations$settings$reset$he reset = _Translations$settings$reset$he._(_root);
	@override String get resyncEverything => 'סנכרון מחדש של הכול';
	@override String get openDataDir => 'פתיחת תיקיית Evoru';
	@override late final _Translations$settings$customDataDir$he customDataDir = _Translations$settings$customDataDir$he._(_root);
	@override String get autosaveDisabled => 'אף פעם';
	@override String get shapeRecognitionDisabled => 'אף פעם';
}

// Path: logs
class _Translations$logs$he extends Translations$logs$en {
	_Translations$logs$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get logs => 'יומן';
	@override String get viewLogs => 'הצגת היומן';
	@override String get debuggingInfo => 'היומן מכיל מידע שימושי לניפוי שגיאות ולפיתוח';
	@override String get noLogs => 'אין כאן פלט יומן!';
	@override String get useTheApp => 'פלט היומן יופיע כאן ככל שייעשה ביישום יותר שימוש';
}

// Path: login
class _Translations$login$he extends Translations$login$en {
	_Translations$login$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'התחבר';
	@override late final _Translations$login$form$he form = _Translations$login$form$he._(_root);
	@override TextSpan signup({required InlineSpanBuilder linkToSignup}) => TextSpan(children: [
		const TextSpan(text: 'אין לך עוד משתמש '),
		linkToSignup('הירשם עכשיו'),
		const TextSpan(text: '!'),
	]);
	@override TextSpan notYou({required InlineSpanBuilder undoLogin}) => TextSpan(children: [
		const TextSpan(text: 'זה לא חשבונך? אפשר '),
		undoLogin('לבחור חשבון אחר'),
		const TextSpan(text: '.'),
	]);
	@override late final _Translations$login$status$he status = _Translations$login$status$he._(_root);
	@override late final _Translations$login$ncLoginStep$he ncLoginStep = _Translations$login$ncLoginStep$he._(_root);
	@override late final _Translations$login$encLoginStep$he encLoginStep = _Translations$login$encLoginStep$he._(_root);
}

// Path: profile
class _Translations$profile$he extends Translations$profile$en {
	_Translations$profile$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'הפרופיל שלי';
	@override String get logout => 'התנתק';
	@override String quotaUsage({required Object used, required Object total, required Object percent}) => 'נעשה שימוש ב־${used} מתוך ${total} (‏${percent}‏%)';
	@override String quotaUsageUncapped({required Object used}) => 'נעשה שימוש ב־${used}';
	@override String get connectedTo => 'התחברת אל';
	@override late final _Translations$profile$quickLinks$he quickLinks = _Translations$profile$quickLinks$he._(_root);
	@override String get faqTitle => 'שאלות ותשובות';
	@override List<dynamic> get faq => [
		_Translations$profile$faq$0$he._(_root),
		_Translations$profile$faq$1$he._(_root),
		_Translations$profile$faq$2$he._(_root),
		_Translations$profile$faq$3$he._(_root),
	];
}

// Path: appInfo
class _Translations$appInfo$he extends Translations$appInfo$en {
	_Translations$appInfo$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String licenseNotice({required Object buildYear}) => 'Evoru — מבוסס על Saber (GPLv3) • כל הזכויות שמורות © 2022-${buildYear}  עַאדִל האני\nתוכנית זו מגיעה ללא כל אחריות. זוהי תוכנה חופשית ואפשר להפיץ אותה מחדש בתנאים מסוימים.';
	@override String get debug => 'דִּיבָּג';
	@override String get sponsorButton => 'אפשר להקיש כאן כדי לתת לי חסות או לקנות שטח אחסון נוסף';
	@override String get licenseButton => 'אפשר להקיש כאן כדי להציג פרטי רישיון נוספים';
	@override String get privacyPolicyButton => 'אפשר להקיש כאן כדי להציג את מדיניות הפרטיות';
}

// Path: update
class _Translations$update$he extends Translations$update$en {
	_Translations$update$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get updateAvailable => 'עדכון זמין';
	@override String get updateAvailableDescription => 'גרסה חדשה של היישום זמינה עם שינויים אלה:';
	@override String get update => 'עדכן';
	@override String get downloadNotAvailableYet => 'ההורדה עדיין אינה זמינה לפלטפורמה שלך. נא לבדוק שוב בעוד זמן קצר.';
}

// Path: editor
class _Translations$editor$he extends Translations$editor$en {
	_Translations$editor$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override late final _Translations$editor$toolbar$he toolbar = _Translations$editor$toolbar$he._(_root);
	@override late final _Translations$editor$pens$he pens = _Translations$editor$pens$he._(_root);
	@override late final _Translations$editor$penOptions$he penOptions = _Translations$editor$penOptions$he._(_root);
	@override late final _Translations$editor$colors$he colors = _Translations$editor$colors$he._(_root);
	@override late final _Translations$editor$imageOptions$he imageOptions = _Translations$editor$imageOptions$he._(_root);
	@override late final _Translations$editor$selectionBar$he selectionBar = _Translations$editor$selectionBar$he._(_root);
	@override late final _Translations$editor$menu$he menu = _Translations$editor$menu$he._(_root);
	@override late final _Translations$editor$photoPdfError$he photoPdfError = _Translations$editor$photoPdfError$he._(_root);
	@override late final _Translations$editor$readOnlyBanner$he readOnlyBanner = _Translations$editor$readOnlyBanner$he._(_root);
	@override late final _Translations$editor$versionTooNew$he versionTooNew = _Translations$editor$versionTooNew$he._(_root);
	@override late final _Translations$editor$quill$he quill = _Translations$editor$quill$he._(_root);
	@override late final _Translations$editor$hud$he hud = _Translations$editor$hud$he._(_root);
	@override String get pages => 'עמודים';
	@override String get untitled => 'חסר כותרת';
	@override String get needsToSaveBeforeExiting => 'השינויים נשמרים… אפשר לצאת בבטחה מהעורך בעת סיום השמירה';
}

// Path: evoru
class _Translations$evoru$he extends Translations$evoru$en {
	_Translations$evoru$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get basedOnSaber => 'מבוסס על Saber (GPLv3)';
	@override late final _Translations$evoru$tutorial$he tutorial = _Translations$evoru$tutorial$he._(_root);
	@override late final _Translations$evoru$notebook$he notebook = _Translations$evoru$notebook$he._(_root);
	@override late final _Translations$evoru$trash$he trash = _Translations$evoru$trash$he._(_root);
	@override late final _Translations$evoru$drive$he drive = _Translations$evoru$drive$he._(_root);
	@override late final _Translations$evoru$settings$he settings = _Translations$evoru$settings$he._(_root);
	@override late final _Translations$evoru$patterns$he patterns = _Translations$evoru$patterns$he._(_root);
	@override late final _Translations$evoru$shapes$he shapes = _Translations$evoru$shapes$he._(_root);
	@override late final _Translations$evoru$editor$he editor = _Translations$evoru$editor$he._(_root);
	@override late final _Translations$evoru$whiteboard$he whiteboard = _Translations$evoru$whiteboard$he._(_root);
	@override late final _Translations$evoru$exportPdf$he exportPdf = _Translations$evoru$exportPdf$he._(_root);
	@override late final _Translations$evoru$cover$he cover = _Translations$evoru$cover$he._(_root);
	@override late final _Translations$evoru$penTuning$he penTuning = _Translations$evoru$penTuning$he._(_root);
}

// Path: home.tabs
class _Translations$home$tabs$he extends Translations$home$tabs$en {
	_Translations$home$tabs$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get home => 'בית';
	@override String get browse => 'תיקיות';
	@override String get whiteboard => 'לוח מחיק';
	@override String get trash => 'אשפה';
	@override String get settings => 'הגדרות';
}

// Path: home.titles
class _Translations$home$titles$he extends Translations$home$titles$en {
	_Translations$home$titles$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get home => 'פתקים אחרונים';
	@override String get browse => 'תיקיות';
	@override String get whiteboard => 'לוח מחיק';
	@override String get settings => 'הגדרות';
}

// Path: home.tooltips
class _Translations$home$tooltips$he extends Translations$home$tooltips$en {
	_Translations$home$tooltips$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'פתק חדש';
	@override String get showUpdateDialog => 'הצגת חלונית עדכון';
	@override String get exportNote => 'ייצוא פתק';
}

// Path: home.create
class _Translations$home$create$he extends Translations$home$create$en {
	_Translations$home$create$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'פתק חדש';
	@override String get importNote => 'ייבוא פתק';
}

// Path: home.newFolder
class _Translations$home$newFolder$he extends Translations$home$newFolder$en {
	_Translations$home$newFolder$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get newFolder => 'תיקייה חדשה';
	@override String get folderName => 'שם התיקייה';
	@override String get create => 'יצירה';
	@override String get folderNameEmpty => 'שם התיקייה אינו יכול להיות ריק';
	@override String get folderNameContainsSlash => 'שם התיקייה אינו יכול להכיל קו נטוי';
	@override String get folderNameExists => 'התיקייה כבר קיימת';
}

// Path: home.renameNote
class _Translations$home$renameNote$he extends Translations$home$renameNote$en {
	_Translations$home$renameNote$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get renameNote => 'שינוי שם הפתק';
	@override String get noteName => 'שם הפתק';
	@override String get rename => 'שינוי שם';
	@override String get noteNameEmpty => 'שם הפתק אינו יכול להיות ריק';
	@override String get noteNameExists => 'כבר קיים פתק בשם זה';
	@override String get noteNameForbiddenCharacters => 'שם הפתק מכיל תווים אסורים';
	@override String get noteNameReserved => 'שם הפתק שמור';
}

// Path: home.moveNote
class _Translations$home$moveNote$he extends Translations$home$moveNote$en {
	_Translations$home$moveNote$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get moveNote => 'העברת פתק';
	@override String moveNotes({required Object n}) => 'העברת ${n} פתקים';
	@override String moveName({required Object f}) => 'העברת ${f}';
	@override String get move => 'העברה';
	@override String renamedTo({required Object newName}) => 'שם הפתק ישתנה לשם ${newName}';
	@override String get multipleRenamedTo => 'ישתנה שמם של הפתקים הבאים:';
	@override String numberRenamedTo({required Object n}) => 'ישתנה שמם של ${n} פתקים בשביל להימנע מהתנגשויות';
}

// Path: home.deleteNoteDialog
class _Translations$home$deleteNoteDialog$he extends Translations$home$deleteNoteDialog$en {
	_Translations$home$deleteNoteDialog$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String deleteNotes({required Object n}) => 'מחיקת ${n} פתקים';
	@override String deleteName({required Object f}) => 'מחיקת ${f}';
	@override String confirmDelete({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('he'))(n,
		one: 'למחוק את הפתק שנבחר לצמיתות?',
		other: 'למחוק את הפתקים שנבחרו לצמיתות?',
	);
	@override String get delete => 'מחיקה';
}

// Path: home.renameFolder
class _Translations$home$renameFolder$he extends Translations$home$renameFolder$en {
	_Translations$home$renameFolder$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get renameFolder => 'שינוי שם התיקייה';
	@override String get folderName => 'שם התיקייה';
	@override String get rename => 'שינוי שם';
	@override String get folderNameEmpty => 'שם התיקייה אינו יכול להיות ריק';
	@override String get folderNameContainsSlash => 'שם התיקייה אינו יכול להכיל קו נטוי';
	@override String get folderNameExists => 'כבר קיימת תיקייה בשם זה';
}

// Path: home.deleteFolder
class _Translations$home$deleteFolder$he extends Translations$home$deleteFolder$en {
	_Translations$home$deleteFolder$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get deleteFolder => 'מחיקת תיקייה';
	@override String deleteName({required Object f}) => 'מחיקת ${f}';
	@override String get delete => 'מחיקה';
	@override String get alsoDeleteContents => 'מחיקה גם של כל הפתקים בתיקייה זו';
}

// Path: home.sort
class _Translations$home$sort$he extends Translations$home$sort$en {
	_Translations$home$sort$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get sortBy => 'מיון לפי';
	@override String get nameAToZ => 'שם (א-ת)';
	@override String get nameZToA => 'שם (ת-א)';
	@override String get lastModifiedNewToOld => 'עריכה אחרונה (הזמן הקרוב ביותר תחילה)';
	@override String get lastModifiedOldToNew => 'עריכה אחרונה (הזמן הרחוק ביותר תחילה)';
}

// Path: home.layout
class _Translations$home$layout$he extends Translations$home$layout$en {
	_Translations$home$layout$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get layout => 'פריסה';
	@override String get masonryGrid => 'רשת בנייה';
	@override String get simpleGrid => 'רשת פשוטה';
}

// Path: sentry.consent
class _Translations$sentry$consent$he extends Translations$sentry$consent$en {
	_Translations$sentry$consent$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'האם לעזור בשיפור Evoru?';
	@override late final _Translations$sentry$consent$description$he description = _Translations$sentry$consent$description$he._(_root);
	@override late final _Translations$sentry$consent$answers$he answers = _Translations$sentry$consent$answers$he._(_root);
}

// Path: settings.prefCategories
class _Translations$settings$prefCategories$he extends Translations$settings$prefCategories$en {
	_Translations$settings$prefCategories$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get general => 'הגדרות כלליות';
	@override String get writing => 'כתיבה';
	@override String get editor => 'מצב עריכה';
	@override String get performance => 'ביצועים';
	@override String get advanced => 'הגדרות מתקדמות';
}

// Path: settings.prefLabels
class _Translations$settings$prefLabels$he extends Translations$settings$prefLabels$en {
	_Translations$settings$prefLabels$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get locale => 'שפת התוכנה';
	@override String get appTheme => 'ערכת הנושא של האפליקציה';
	@override String get platform => 'סוג ערכת הנושא';
	@override String get layoutSize => 'סוג פריסה';
	@override String get customAccentColor => 'צבע הדגשה מותאם אישית';
	@override String get hyperlegibleFont => 'גופן Atkinson Hyperreadible';
	@override String get shouldCheckForUpdates => 'לבדוק אם יש עדכונים ל־Evoru';
	@override String get shouldAlwaysAlertForUpdates => 'עדכונים מהירים יותר';
	@override String get allowInsecureConnections => 'לאפשר חיבורים לא מאובטחים';
	@override String get editorToolbarAlignment => 'מיקום סרגל הכלים';
	@override String get editorToolbarShowInFullscreen => 'הצגת סרגל הכלים במצב מסך מלא';
	@override String get editorAutoInvert => 'היפוך צבעי הפתקים במצב כהה';
	@override String get preferGreyscale => 'העדפת גוונים אפורים';
	@override String get maxImageSize => 'גודל תמונה מרבי';
	@override String get autoClearWhiteboardOnExit => 'נקה אוטומטית את הלוח הלבן';
	@override String get disableEraserAfterUse => 'השבת אוטומטית את המחק';
	@override String get hideFingerDrawingToggle => 'הסתרת מתג הציור עם האצבע';
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'השבתה אוטומטית של הציור עם האצבע';
	@override String get editorPromptRename => 'חלונית לבקשת שינוי שם לפתקים חדשים';
	@override String get recentColorsDontSavePresets => 'לא לשמור צבעי מערך בצבעים אחרונים';
	@override String get recentColorsLength => 'כמה צבעים אחרונים לשמור';
	@override String get printPageIndicators => 'הדפסת מספורי עמודים';
	@override String get autosave => 'שמירה אוטומטית';
	@override String get shapeRecognitionDelay => 'השהיה לפני זיהוי צורות';
	@override String get autoStraightenLines => 'יישור קווים אוטומטי';
	@override String get customDataDir => 'תיקייה מותאמת אישית ל־Evoru';
	@override String get sentry => 'דיווח על שגיאות';
}

// Path: settings.prefDescriptions
class _Translations$settings$prefDescriptions$he extends Translations$settings$prefDescriptions$en {
	_Translations$settings$prefDescriptions$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get hyperlegibleFont => 'מגביר את הקריאות למשתמשים עם ראייה לקויה';
	@override String get allowInsecureConnections => '(לא מומלץ) לאפשר ל־Evoru להתחבר לשרתים עם חתימה עצמית או תעודות שאינן מהימנות';
	@override String get preferGreyscale => 'עבור תצוגות דיו אלקטרוני';
	@override String get autoClearWhiteboardOnExit => 'מנקה את לוח הציור לאחר היציאה מהאפליקציה';
	@override String get disableEraserAfterUse => 'מעבר אוטומטי חזרה לעט לאחר שימוש במחק';
	@override String get maxImageSize => 'תמונות גדולות יותר יידחסו';
	@override late final _Translations$settings$prefDescriptions$hideFingerDrawing$he hideFingerDrawing = _Translations$settings$prefDescriptions$hideFingerDrawing$he._(_root);
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'כיבוי הציור עם האצבע כאשר מזוהה חיבור של עט';
	@override String get editorPromptRename => 'תמיד תוכל לשנות את שם הפתקים מאוחר יותר';
	@override String get printPageIndicators => 'הצגת מספורי עמודים בקבצים מיוצאים';
	@override String get autosave => 'שמירה אוטומטית לאחר פרק זמן קצר, או אף פעם';
	@override String get shapeRecognitionDelay => 'כל כמה זמן לעדכן את התצוגה המקדימה של הצורות';
	@override String get autoStraightenLines => 'מיישר קווים ארוכים ללא צורך להשתמש בעט הצורות';
	@override String get shouldAlwaysAlertForUpdates => 'ספר לי על עדכונים ברגע שהם יהיו זמינים';
	@override late final _Translations$settings$prefDescriptions$sentry$he sentry = _Translations$settings$prefDescriptions$sentry$he._(_root);
}

// Path: settings.themeModes
class _Translations$settings$themeModes$he extends Translations$settings$themeModes$en {
	_Translations$settings$themeModes$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get system => 'מערכת';
	@override String get light => 'בהיר';
	@override String get dark => 'כהה';
}

// Path: settings.layoutSizes
class _Translations$settings$layoutSizes$he extends Translations$settings$layoutSizes$en {
	_Translations$settings$layoutSizes$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get auto => 'אוטומטי';
	@override String get phone => 'טלפון';
	@override String get tablet => 'טאבלט';
}

// Path: settings.accentColorPicker
class _Translations$settings$accentColorPicker$he extends Translations$settings$accentColorPicker$en {
	_Translations$settings$accentColorPicker$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get pickAColor => 'בחר צבע';
}

// Path: settings.reset
class _Translations$settings$reset$he extends Translations$settings$reset$en {
	_Translations$settings$reset$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'אפס הגדרה זו?';
	@override String get button => 'אפס';
}

// Path: settings.customDataDir
class _Translations$settings$customDataDir$he extends Translations$settings$customDataDir$en {
	_Translations$settings$customDataDir$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get cancel => 'ביטול';
	@override String get select => 'בחירה';
	@override String get mustBeEmpty => 'על התיקייה שנבחרה להיות ריקה';
	@override String get mustBeDoneSyncing => 'יש לוודא שהסנכרון הושלם לפני שמשנים את התיקייה';
	@override String get unsupported => 'תכונה זו מיועדת כרגע רק למפתחים. השימוש בה יגרום ככל הנראה אובדן נתונים.';
}

// Path: login.form
class _Translations$login$form$he extends Translations$login$form$en {
	_Translations$login$form$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override TextSpan agreeToPrivacyPolicy({required InlineSpanBuilder linkToPrivacyPolicy}) => TextSpan(children: [
		const TextSpan(text: 'ההתחברות מבטאת את הסכמתך ל'),
		linkToPrivacyPolicy('מדיניות הפרטיות'),
		const TextSpan(text: '.'),
	]);
}

// Path: login.status
class _Translations$login$status$he extends Translations$login$status$en {
	_Translations$login$status$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get loggedOut => 'מנותק';
	@override String get tapToLogin => 'יש ללחוץ כדי להיכנס עם Nextcloud';
	@override String hi({required Object u}) => 'אהלן, ${u}!';
	@override String get almostDone => 'הסנכרון כמעט מוכן, יש ללחוץ בשביל להשלים את ההתחברות';
	@override String get loggedIn => 'נכנסת עם Nextcloud';
}

// Path: login.ncLoginStep
class _Translations$login$ncLoginStep$he extends Translations$login$ncLoginStep$en {
	_Translations$login$ncLoginStep$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get whereToStoreData => 'נא לבחור היכן ברצונך לאחסן את הנתונים:';
	@override String get saberNcServer => 'שרת ה־Nextcloud של Saber';
	@override String get otherNcServer => 'שרת Nextcloud אחר';
	@override String get serverUrl => 'כתובת שרת';
	@override String get loginWithSaber => 'התחברות עם Saber';
	@override String get loginWithNextcloud => 'התחברות עם Nextcloud';
	@override late final _Translations$login$ncLoginStep$loginFlow$he loginFlow = _Translations$login$ncLoginStep$loginFlow$he._(_root);
}

// Path: login.encLoginStep
class _Translations$login$encLoginStep$he extends Translations$login$encLoginStep$en {
	_Translations$login$encLoginStep$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get enterEncPassword => 'לצורך הגנה על הנתונים שלך, נא להקליד את סיסמת ההצפנה שלך:';
	@override String get newToSaber => 'פעם ראשונה ב־Saber? אפשר פשוט להקליד סיסמת הצפנה חדשה.';
	@override String get encPassword => 'סיסמת הצפנה';
	@override String get encFaqTitle => 'שאלות ותשובות';
	@override String get wrongEncPassword => 'פענוח ההצפנה עם הסיסמה שסופקה נכשל. נא לנסות להקליד אותה שוב.';
	@override String get connectionFailed => 'משהו השתבש בעת ההתחברות לשרת. נא לנסות שוב מאוחר יותר.';
	@override List<dynamic> get encFaq => [
		_Translations$login$encLoginStep$encFaq$0$he._(_root),
		_Translations$login$encLoginStep$encFaq$1$he._(_root),
		_Translations$login$encLoginStep$encFaq$2$he._(_root),
	];
}

// Path: profile.quickLinks
class _Translations$profile$quickLinks$he extends Translations$profile$quickLinks$en {
	_Translations$profile$quickLinks$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get serverHomepage => 'עמוד הבית של השרת';
	@override String get deleteAccount => 'מחק משתמש';
}

// Path: profile.faq.0
class _Translations$profile$faq$0$he extends Translations$profile$faq$0$en {
	_Translations$profile$faq$0$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get q => 'אני אאבד את הפתקים שלי אם אני אתנתק?';
	@override String get a => 'לא. ההערות שלך יישארו גם במכשיר וגם בשרת. הם לא יסונכרנו עם השרת עד שתתחבר חזרה. ודא שהסנכרון הושלם לפני היציאה כדי שלא תאבד נתונים (ראה את התקדמות הסנכרון במסך הבית).';
}

// Path: profile.faq.1
class _Translations$profile$faq$1$he extends Translations$profile$faq$1$en {
	_Translations$profile$faq$1$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get q => 'איך לשנות את הסיסמה שלי ל־Nextcloud?';
	@override String get a => 'עבור לאתר השרת שלך והתחבר. לאחר מכן עבור אל הגדרות > אבטחה > שנה סיסמה. תצטרך להתנתק ולהיכנס שוב ל-Saber לאחר שינוי הסיסמה שלך.';
}

// Path: profile.faq.2
class _Translations$profile$faq$2$he extends Translations$profile$faq$2$en {
	_Translations$profile$faq$2$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get q => 'איך אני משנה את הסיסמא המוצפנת שלי?';
	@override String get a => '0. לוודא שהסנכרון הושלם (ניתן לראות את התקדמות הסנכרון במסך הבית).\n1. להתנתק מ־Saber.\n2. לעבור לאתר האינטרנט של השרת ולמחוק את תיקיית ‚Saber’ שלך. פעולה זו תמחק את כל הפתקים שלך מהשרת.\n3. להתחבר שוב אל Saber. אפשר לבחור סיסמת הצפנה חדשה בעת הכניסה.\n4. לא לשכוח להתנתק ולהתחבר שוב אל Saber גם במכשירים האחרים שלך.';
}

// Path: profile.faq.3
class _Translations$profile$faq$3$he extends Translations$profile$faq$3$en {
	_Translations$profile$faq$3$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get q => 'איך אני יכול למחוק את החשבון שלי?';
	@override String get a => 'יש להקיש על הכפתור „${_root.profile.quickLinks.deleteAccount}” ולהתחבר במידת הצורך.\nאם משתמשים בשרת הרשמי של Saber, החשבון שיוצרים יימחק לאחר תקופת חסד של שבוע. אפשר ליצור איתי קשר בכתובת adilhanney@disroot.org במהלך תקופה זו כדי לבטל את המחיקה.\nאם משתמשים בשרת צד שלישי, ייתכן שאין אפשרות למחוק את החשבון: יש לעיין במדיניות הפרטיות של השרת למידע נוסף.';
}

// Path: editor.toolbar
class _Translations$editor$toolbar$he extends Translations$editor$toolbar$en {
	_Translations$editor$toolbar$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get toggleColors => 'החלפת מצב צבע (Ctrl C)';
	@override String get select => 'בחר';
	@override String get toggleEraser => 'הפעלת/כיבוי מחק (Ctrl E)';
	@override String get photo => 'תמונות';
	@override String get text => 'טקסט';
	@override String get toggleFingerDrawing => 'הפעלת/כיבוי ציור עם האצבע (Ctrl F)';
	@override String get undo => 'ביטול פעולה';
	@override String get redo => 'ביצוע מחדש';
	@override String get export => 'יצא (Ctrl Shift S)';
	@override String get exportAs => 'יצא כ:';
	@override String get fullscreen => 'הפעלת/כיבוי מצב מסך מלא (F11)';
}

// Path: editor.pens
class _Translations$editor$pens$he extends Translations$editor$pens$en {
	_Translations$editor$pens$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get fountainPen => 'עט נובע';
	@override String get ballpointPen => 'עט כדורי';
	@override String get highlighter => 'מדגוש';
	@override String get pencil => 'עיפרון';
	@override String get shapePen => 'עט צורות';
	@override String get laserPointer => 'סמן לייזר';
}

// Path: editor.penOptions
class _Translations$editor$penOptions$he extends Translations$editor$penOptions$en {
	_Translations$editor$penOptions$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get size => 'גודל';
}

// Path: editor.colors
class _Translations$editor$colors$he extends Translations$editor$colors$en {
	_Translations$editor$colors$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get colorPicker => 'בורר צבעים';
	@override String customBrightnessHue({required Object b, required Object h}) => 'בהתאמה אישית ${b} ${h}';
	@override String customHue({required Object h}) => 'בהתאמה אישית ${h}';
	@override String get dark => 'כהה';
	@override String get light => 'בהיר';
	@override String get black => 'שחור';
	@override String get darkGrey => 'עפור ככה';
	@override String get grey => 'עפור';
	@override String get lightGrey => 'עפור בהיר';
	@override String get white => 'לבן';
	@override String get red => 'אדום';
	@override String get green => 'ירוק';
	@override String get cyan => 'ציאן';
	@override String get blue => 'כחול';
	@override String get yellow => 'צהוב';
	@override String get purple => 'סגול';
	@override String get pink => 'ורוד';
	@override String get orange => 'כתום';
	@override String get pastelRed => 'אדום פסטל';
	@override String get pastelOrange => 'כתום פסטל';
	@override String get pastelYellow => 'צהוב פסטל';
	@override String get pastelGreen => 'ירוק פסטל';
	@override String get pastelCyan => 'תכלת פסטל';
	@override String get pastelBlue => 'כחול פסטל';
	@override String get pastelPurple => 'סגול פסטל';
	@override String get pastelPink => 'ורוד פסטל';
}

// Path: editor.imageOptions
class _Translations$editor$imageOptions$he extends Translations$editor$imageOptions$en {
	_Translations$editor$imageOptions$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'אפשרויות תמונה';
	@override String get invertible => 'הפיך';
	@override String get download => 'הורד';
	@override String get setAsBackground => 'הגדר כרקע';
	@override String get removeAsBackground => 'הסר כרקע';
	@override String get delete => 'מחק';
}

// Path: editor.selectionBar
class _Translations$editor$selectionBar$he extends Translations$editor$selectionBar$en {
	_Translations$editor$selectionBar$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get delete => 'מחיקה';
	@override String get duplicate => 'שכפול';
}

// Path: editor.menu
class _Translations$editor$menu$he extends Translations$editor$menu$en {
	_Translations$editor$menu$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String clearPage({required Object page, required Object totalPages}) => 'ניקוי העמוד ${page}/${totalPages}';
	@override String get clearAllPages => 'ניקוי כל העמודים';
	@override String get insertPage => 'הוספת עמוד למטה';
	@override String get duplicatePage => 'שכפול עמוד';
	@override String get deletePage => 'מחיקת עמוד';
	@override String get lineHeight => 'גובה הקו';
	@override String get lineHeightDescription => 'משפיע גם על גודל הטקסט בפתקים שבהם הוקלד מלל';
	@override String get lineThickness => 'עובי קו';
	@override String get lineThicknessDescription => 'עובי קו רקע';
	@override String get backgroundImageFit => 'התאמת תמונת רקע';
	@override String get backgroundPattern => 'תבנית רקע';
	@override String get import => 'יבוא';
	@override String get watchServer => 'מעקב אחר עדכונים בשרת';
	@override String get watchServerReadOnly => 'העריכה מושתת בעת מעקב אחר השרת';
	@override late final _Translations$editor$menu$boxFits$he boxFits = _Translations$editor$menu$boxFits$he._(_root);
	@override late final _Translations$editor$menu$bgPatterns$he bgPatterns = _Translations$editor$menu$bgPatterns$he._(_root);
}

// Path: editor.photoPdfError
class _Translations$editor$photoPdfError$he extends Translations$editor$photoPdfError$en {
	_Translations$editor$photoPdfError$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'שגיאה';
	@override String get message => 'לא ניתן לייצא קובצי PDF כתמונות. במקום זאת, יש להשתמש בתכונה „‎${_root.editor.menu.import} > PDF”.';
}

// Path: editor.readOnlyBanner
class _Translations$editor$readOnlyBanner$he extends Translations$editor$readOnlyBanner$en {
	_Translations$editor$readOnlyBanner$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'מצב צפייה בלבד';
	@override String get watchingServer => 'כרגע מתבצע מעקב אחר עדכונים בשרת. העריכה מושבתת במצב זה.';
	@override String get corrupted => 'טעינת הפתק נכשלה. ייתכן שהוא פגום או שהורדתו עדיין לא הסתיימה.';
}

// Path: editor.versionTooNew
class _Translations$editor$versionTooNew$he extends Translations$editor$versionTooNew$en {
	_Translations$editor$versionTooNew$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'הערה זו נערכה באמצעות גרסה חדשה יותר של Evoru';
	@override String get subtitle => 'עריכת פתק זה עלולה לגרום לאיבוד מידע מסוים. להתעלם ולערוך בכל זאת?';
	@override String get allowEditing => 'אפשר עריכה';
}

// Path: editor.quill
class _Translations$editor$quill$he extends Translations$editor$quill$en {
	_Translations$editor$quill$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get typeSomething => 'אפשר להקליד כאן משהו…';
}

// Path: editor.hud
class _Translations$editor$hud$he extends Translations$editor$hud$en {
	_Translations$editor$hud$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get unlockZoom => 'בטל נעילת זום';
	@override String get lockZoom => 'נעיל זום';
	@override String get unlockSingleFingerPan => 'הפיכת גלילה רציפה באצבע אחת לזמינה';
	@override String get lockSingleFingerPan => 'הפיכת גלילה רציפה באצבע אחת ללא זמינה';
	@override String get unlockAxisAlignedPan => 'ביטול נעילה של גלילה רציפה לאופקית או אנכית';
	@override String get lockAxisAlignedPan => 'נעילת גלילה רציפה לאופקית או אנכית';
}

// Path: evoru.tutorial
class _Translations$evoru$tutorial$he extends Translations$evoru$tutorial$en {
	_Translations$evoru$tutorial$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get skip => 'דלג';
	@override String get back => 'חזרה';
	@override String get next => 'הבא';
	@override String get viewTutorial => 'צפה במדריך';
	@override String get signIn => 'התחבר';
	@override String get optional => 'אופציונלי';
	@override String get step1Title => 'מחוות מהירות';
	@override String get step1Item1Title => 'גע והחלק';
	@override String get step1Item1Body => 'גע והחלק עם האצבע כדי לבחור בלי להחליף כלי.';
	@override String get step1Item2Title => 'שרבט כדי למחוק';
	@override String get step1Item2Body => 'שרבט מעל כל קו כדי למחוק אותו מיד.';
	@override String get step2Title => 'צורות חכמות';
	@override String get step2Item1Title => 'החזק במקום';
	@override String get step2Item1Body => 'הישאר ללא תנועה לרגע בסוף הקו כדי להפוך אותו לצורה מושלמת.';
	@override String get step2Item2Title => 'או השתמש בכפתור הצורות האוטומטיות';
	@override String get step2Item2Body => 'הפעל את כפתור הנצנצים בסרגל כדי שהצורות יתוקנו אוטומטית כשמרימים את העט.';
	@override String get step3Title => 'התאם אישית בדרך שלך';
	@override String get step3Body => 'ל-Evoru יש הרבה הגדרות התאמה אישית (מחוות, כלים, ערכת נושא, ממשק ועוד) כדי להתאים אותו בדיוק לאופן הכתיבה שלך.';
	@override String get step4Title => 'סנכרן את ההערות שלך';
	@override String get step4Body => 'התחברות עם Google מסנכרנת ומגבה את ההערות שלך בין מכשירים. זה לגמרי אופציונלי.';
}

// Path: evoru.notebook
class _Translations$evoru$notebook$he extends Translations$evoru$notebook$en {
	_Translations$evoru$notebook$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get addNotebook => '+ מחברת';
	@override String get addFolder => '+ תיקייה';
	@override String get newNotebookTitle => 'מחברת חדשה';
	@override String get newNotebookHint => 'שם המחברת (למשל: פיזיקה)';
	@override String get create => 'צור';
}

// Path: evoru.trash
class _Translations$evoru$trash$he extends Translations$evoru$trash$en {
	_Translations$evoru$trash$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'אשפה';
	@override String titleWithCount({required Object n}) => 'אשפה (${n})';
	@override String get emptyAction => 'רוקן אשפה';
	@override String get emptyTitle => 'האשפה ריקה';
	@override String get emptySubtitle => 'פתקים שנמחקו נשמרים כאן למשך 30 יום לפני מחיקה אוטומטית.';
	@override String get emptyConfirmTitle => 'ריקון אשפה';
	@override String get emptyConfirmBody => 'כל הפתקים באשפה המקומית יימחקו לצמיתות. לא ניתן לבטל פעולה זו.';
	@override String get emptyConfirmButton => 'רוקן';
	@override String get emptiedSnack => 'האשפה רוקנה';
	@override String get deleteForeverTitle => 'מחיקה לצמיתות';
	@override String deleteForeverBody({required Object name}) => 'למחוק את "${name}" לצמיתות? לא ניתן לבטל פעולה זו.';
	@override String get deleteForeverButton => 'מחק';
	@override String deletedForeverSnack({required Object name}) => '"${name}" נמחק לצמיתות';
	@override String get restoreTooltip => 'שחזור';
	@override String get deleteForeverTooltip => 'מחיקה לצמיתות';
	@override String restoredSnack({required Object name}) => '"${name}" שוחזר';
	@override String folderPrefix({required Object folder}) => 'תיקייה: ${folder}';
	@override String get rootFolderName => 'בית';
	@override String get expiresToday => 'פג תוקף היום';
	@override String get daysLeftOne => 'נותר יום אחד';
	@override String daysLeftMany({required Object n}) => 'נותרו ${n} ימים';
	@override String get moveConfirmOne => 'הפתק יועבר לאשפה ותוכל לשחזר אותו במשך 30 יום.';
	@override String moveConfirmMany({required Object n}) => '${n} הפתקים יועברו לאשפה ותוכל לשחזר אותם במשך 30 יום.';
	@override String movedOneSnack({required Object name}) => '"${name}" הועבר לאשפה';
	@override String movedManySnack({required Object n}) => '${n} פתקים הועברו לאשפה';
	@override String get undo => 'בטל';
}

// Path: evoru.drive
class _Translations$evoru$drive$he extends Translations$evoru$drive$en {
	_Translations$evoru$drive$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'גיבוי ב-Google Drive';
	@override String get subtitle => 'תיקיית Evoru_Backup • גיבוי הדרגתי (MD5)';
	@override String get sessionExpiredBanner => 'החיבור ל-Google פג תוקף. לחץ על "התחבר מחדש" כדי להמשיך לגבות.';
	@override String get statusExpired => 'פג תוקף';
	@override String get statusConnected => 'מחובר';
	@override String get signOutTooltip => 'התנתק';
	@override String get reconnectButton => 'התחבר מחדש ל-Google';
	@override String get backupNowButton => 'סנכרן עכשיו';
	@override String get restoreButton => 'שחזר מ-Drive';
	@override String get signInDescription => 'התחבר עם חשבון ה-Google שלך כדי לגבות את המחברות שלך אוטומטית וללא כפילויות.';
	@override String get signInButton => 'התחבר עם Google';
	@override String get wifiOnlySwitch => 'גבה רק ב-Wi-Fi';
	@override String get trashOnDeleteSwitch => 'שלח גם לאשפה ב-Drive בעת מחיקה';
	@override String get lastBackupNever => 'גיבוי אחרון: אף פעם';
	@override String lastBackupAt({required Object date}) => 'גיבוי אחרון: ${date}';
	@override String get msgMobileOnly => 'גיבוי ב-Google Drive זמין רק ב-Android/iOS.';
	@override String get msgSigningIn => 'מתחבר ל-Google...';
	@override String get msgConnectedFallback => 'מחובר ל-Google Drive';
	@override String msgConnectedAs({required Object email}) => 'מחובר בתור ${email}';
	@override String msgSignInError({required Object error}) => 'שגיאה בהתחברות: ${error}';
	@override String get msgSigningOut => 'מתנתק...';
	@override String get msgSignedOut => 'התנתקת בהצלחה';
	@override String get msgBackupInProgress => 'גיבוי כבר מתבצע כעת.';
	@override String get msgOperationInProgress => 'פעולה כבר מתבצעת כעת.';
	@override String get msgWaitingWifi => 'ממתין לחיבור Wi-Fi.';
	@override String get msgNoInternet => 'אין חיבור לאינטרנט.';
	@override String get msgWifiOnlyEnabled => 'מצב "Wi-Fi בלבד" פעיל. התחבר לרשת Wi-Fi.';
	@override String get msgPreparingBackup => 'מסנכרן...';
	@override String get msgSessionExpiredRetry => 'החיבור ל-Google פג תוקף. אנא התחבר מחדש.';
	@override String get msgSignInFirst => 'אנא התחבר ל-Google תחילה.';
	@override String msgCheckingProgress({required Object current, required Object total}) => 'בודק ${current}/${total}...';
	@override String msgBackupSummary({required Object uploaded, required Object skipped}) => 'הועלו ${uploaded}, ללא שינוי ${skipped}';
	@override String msgBackupSummaryErrors({required Object uploaded, required Object skipped, required Object failed}) => 'הועלו ${uploaded}, ללא שינוי ${skipped} (${failed} שגיאות)';
	@override String get msgBackupConnectionError => 'שגיאת חיבור בעת הגיבוי ל-Drive.';
	@override String get msgSearchingBackup => 'מחפש גיבוי ב-Drive...';
	@override String msgRestoringProgress({required Object current, required Object total}) => 'משחזר ${current}/${total}...';
	@override String msgRestoreSummary({required Object downloaded, required Object skipped}) => 'שוחזרו ${downloaded}, כבר מעודכנים ${skipped}';
	@override String msgRestoreSummaryErrors({required Object downloaded, required Object skipped, required Object failed}) => 'שוחזרו ${downloaded}, כבר מעודכנים ${skipped} (${failed} שגיאות)';
	@override String get msgRestoreConnectionError => 'שגיאת חיבור בעת השחזור מ-Drive.';
}

// Path: evoru.settings
class _Translations$evoru$settings$he extends Translations$evoru$settings$en {
	_Translations$evoru$settings$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get pureDarkTitle => 'מצב כהה טהור (AMOLED)';
	@override String get pureDarkSubtitle => 'השתמש ברקע שחור מוחלט (#000000) במצב כהה';
	@override String get accentBlue => 'כחול Evoru';
	@override String get accentCyan => 'תכלת';
	@override String get accentGold => 'זהב';
	@override String get toolsSection => 'כלי Evoru';
	@override String get shapeAssistantTitle => 'זיהוי צורות חכם';
	@override String get shapeAssistantSubtitle => 'הפוך קווים מוחזקים לצורות הניתנות לעריכה';
	@override String get microGesturesTitle => 'מחוות מהירות';
	@override String get microGesturesSubtitle => 'קשקוש מעל קווים למחיקה מיידית';
	@override String get scribbleSensitivityTitle => 'רגישות מחיקה בקשקוש';
	@override String get scribbleSensitivitySensitive => 'רגיש';
	@override String get scribbleSensitivityNormal => 'רגיל';
	@override String get scribbleSensitivityStrict => 'קפדני';
	@override String get stylusOnlyTitle => 'מצב עט בלבד בפתיחה';
	@override String get stylusOnlySubtitle => 'השבת ציור באצבע בעת פתיחת פתק (דחיית כף יד)';
	@override String get rememberLastPageTitle => 'זכור עמוד אחרון';
	@override String get rememberLastPageSubtitle => 'חזור אוטומטית לעמוד ולמיקום שבו עצרת בכל מחברת';
	@override String get openLastNoteTitle => 'פתח מחברת אחרונה בהפעלה';
	@override String get openLastNoteSubtitle => 'חזור אוטומטית למקום שבו הפסקת בפעם הקודמת';
	@override String get showTopSyncButtonTitle => 'כפתור סנכרון עליון';
	@override String get showTopSyncButtonSubtitle => 'הצג את כפתור הסנכרון המהיר של Google Drive בסרגל העליון';
	@override String get experimentalSection => 'ניסיוני';
	@override String get experimentalPenTuningTitle => 'כוונון קו (ניסיוני)';
	@override String get experimentalPenTuningSubtitle => 'הפעל ייצוב אדפטיבי, רגישות ללחץ וקצוות מחודדים בתפריט העט';
	@override String get defaultTemplateTitle => 'תבנית ברירת מחדל';
	@override String get defaultTemplateSubtitle => 'תבנית דף אוטומטית למחברות חדשות';
	@override String get patternNone => 'חלק';
	@override String get patternLined => 'שורות';
	@override String get patternGrid => 'משבצות';
	@override String get patternDots => 'נקודות';
	@override String get lineSpacingTitle => 'מרווח שורות';
	@override String get lineSpacingSubtitle => 'מרווח ברירת מחדל למחברות חדשות';
	@override String get customizeToolbarTitle => 'התאמת סרגל הכלים';
	@override String get customizeToolbarSubtitle => 'הצג או הסתר כלים משניים (עט, מרקר, מחק, לאסו וביטול/חזרה נשארים תמיד פעילים)';
	@override String get toolPencil => 'עיפרון';
	@override String get toolLaser => 'סמן לייזר';
	@override String get toolPhoto => 'הוספת תמונה';
	@override String get toolText => 'טקסט';
	@override String get toolFullscreen => 'מסך מלא';
	@override String get paperColorTitle => 'צבע דף ברירת מחדל';
	@override String get paperColorSubtitle => 'גוון רקע למחברות חדשות';
	@override String get paperColorWhite => 'לבן';
	@override String get paperColorCream => 'שמנת';
	@override String get paperColorWarmYellow => 'צהוב פנקס';
	@override String get paperColorSoftGray => 'אפור רך';
	@override String get paperColorIceBlue => 'כחול קרח';
	@override String get patternIntensityTitle => 'ניגודיות קווי תבנית';
	@override String get patternIntensitySubtitle => 'בהירות הקווים והנקודות ברקע';
	@override String get intensitySoft => 'עדין';
	@override String get intensityNormal => 'רגיל';
	@override String get intensityBold => 'מודגש';
	@override String get lineThicknessTitle => 'עובי קו ברירת מחדל';
	@override String get receiveBetaUpdatesTitle => 'קבלת גרסאות בטא (מפתחים)';
	@override String get receiveBetaUpdatesSubtitle => 'מאפשר הורדת גרסאות בדיקה מוקדמות לפני השחרור היציב';
	@override String get checkForUpdatesTitle => 'בדיקת עדכונים';
	@override String checkForUpdatesSubtitle({required Object version, required Object channel}) => 'גרסה v${version} • ערוץ: ${channel}';
	@override String get updateChannelStable => 'יציב';
	@override String get updateChannelBeta => 'בטא';
	@override String get checkingForUpdates => 'בודק עדכונים...';
	@override String upToDate({required Object version}) => 'כבר מותקנת אצלך הגרסה העדכנית ביותר (v${version})';
	@override String get updateCheckError => 'לא ניתן לבדוק עדכונים. בדוק את החיבור לאינטרנט.';
	@override String get updateAvailableTitle => 'עדכון זמין';
	@override String updateSizeLabel({required Object size}) => 'גודל: ${size} מ"ב';
	@override String get updateDownloadAndInstall => 'הורדה והתקנה';
	@override String get updateDownloading => 'מוריד עדכון...';
	@override String updateDownloadProgress({required Object downloaded, required Object total, required Object percent}) => '${downloaded} / ${total} מ"ב (${percent}%)';
	@override String get updateDownloadCancelled => 'ההורדה בוטלה';
	@override String updateDownloadError({required Object error}) => 'ההורדה נכשלה: ${error}';
	@override String get updatePermissionNeeded => 'אפשר \'התר ממקור זה\' בהגדרות אנדרואיד והקש שוב על התקן.';
	@override String get updateOpenSettings => 'פתיחת הגדרות';
	@override String get updateInstallNow => 'התקן';
	@override String get updateCancel => 'ביטול';
	@override String get updateClose => 'סגירה';
	@override String get updateLater => 'מאוחר יותר';
	@override String get notifyUpdatesTitle => 'התראה על עדכונים חדשים';
	@override String get notifyUpdatesSubtitle => 'בדיקה תקופתית ברקע והתראה כאשר גרסה חדשה זמינה';
	@override String get updateMissingBetaApkWarning => 'אזהרה: גרסה זו אינה כוללת קובץ APK של בטא. התקנת הגרסה היציבה תסיר את האזור הניסיוני עד להתקנה מחדש של גרסת בטא.';
	@override String get lenovoStylusButtonTitle => 'כפתור Lenovo Tab Pen Plus';
	@override String get lenovoStylusButtonSubtitle => 'לחיצה ארוכה למחק זמני, לחיצה כפולה ללאסו';
	@override String get fingerTapDragLassoTitle => 'מחוות לאסו באצבע: הקשה + גרירה';
	@override String get fingerTapDragLassoSubtitle => 'הקש פעם אחת, ואז הקש וגרור באצבע אחת ללאסו מיידי';
	@override String get mirrorShapeHandlesTitle => 'הזזת ידיות במראה (חצים ופרבולות)';
	@override String get mirrorShapeHandlesSubtitle => 'גרירת קצה אחד של החץ או צד אחד של הפרבולה מזיזה גם את הצד השני. כבוי: כל ידית זזה לבד';
	@override String get canonicalArrowMoldTitle => 'תבנית אוטומטית לחצים';
	@override String get canonicalArrowMoldSubtitle => 'בחיבור קו וראש חץ, מחליף את הראש לחץ סימטרי אחיד. כבוי: שומר על הגודל והזווית המקוריים של ה-"<" שציירת';
	@override String get squareLineCapsTitle => 'קצוות מרובעים בקווים וצורות';
	@override String get squareLineCapsSubtitle => 'שימוש בקצוות ופינות חדות של 90° בקווים, צורות וטבלאות חדשים';
	@override String get laserFadeTitle => 'זמן הלייזר';
	@override String get laserFadeSubtitle => 'כמה זמן קו הלייזר נשאר לפני שהוא מתחיל להיעלם';
	@override String get recolorPenAutoOpenColorBarTitle => 'פתיחה אוטומטית של צבעים במברשת שינוי צבע';
	@override String get recolorPenAutoOpenColorBarSubtitle => 'כשכבוי, מפעיל את המברשת ללא פתיחת הפלטה לבחירת צבע מכפתור הצבעים';
	@override String get whiteboardScreenConstantInkTitle => 'עובי דיו מותאם בלוח אינסופי';
	@override String get whiteboardScreenConstantInkSubtitle => 'שומר על עובי חזותי קבוע של קווים חדשים במסך ללא תלות ברמת הזום';
}

// Path: evoru.patterns
class _Translations$evoru$patterns$he extends Translations$evoru$patterns$en {
	_Translations$evoru$patterns$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get graph => 'משבצות הנדסה';
	@override String get isometric => 'איזומטרי';
	@override String get twoColumns => 'שתי עמודות';
	@override String get checklist => 'רשימת מטלות';
	@override String get planner => 'מתכנן שבועי';
}

// Path: evoru.shapes
class _Translations$evoru$shapes$he extends Translations$evoru$shapes$en {
	_Translations$evoru$shapes$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get line => 'קו';
	@override String get arrow => 'חץ';
	@override String get rectangle => 'מלבן';
	@override String get circle => 'עיגול';
	@override String get triangle => 'משולש';
	@override String get rhombus => 'מעוין';
}

// Path: evoru.editor
class _Translations$evoru$editor$he extends Translations$evoru$editor$en {
	_Translations$evoru$editor$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get loadingNote => 'טוען פתק...';
	@override String get tableChip => 'טבלה';
	@override String get insertTableTitle => 'הוספת טבלה';
	@override String get rowsLabel => 'שורות:';
	@override String get columnsLabel => 'עמודות:';
	@override String get insertButton => 'הוסף';
	@override String get eraserStroke => 'קו';
	@override String get eraserPrecise => 'מדויק';
	@override String get resizeTooltip => 'שינוי גודל';
	@override String get hideToolbarTooltip => 'הסתר סרגל';
	@override String get showToolbarLabel => 'כלים';
	@override String get autoShapeOnLiftTooltip => 'צורות אוטומטיות בהרמת עט';
	@override String get recolorPenTooltip => 'שינוי צבע דיו';
	@override String get recolorPenSize => 'גודל קצה';
	@override String get selectModeLasso => 'לאסו חופשי';
	@override String get selectModeRectangle => 'בחירה מלבנית';
}

// Path: evoru.whiteboard
class _Translations$evoru$whiteboard$he extends Translations$evoru$whiteboard$en {
	_Translations$evoru$whiteboard$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get modeInfinite => 'אינסופי';
	@override String get modeA4 => 'דף A4';
	@override String get resetCenterTooltip => 'חזרה למרכז';
	@override String get clearBoardTitle => 'ניקוי לוח';
	@override String get clearBoardConfirm => 'האם למחוק את כל הקווים מהלוח האינסופי?';
	@override String get clearBoardConfirmA4 => 'האם למחוק את כל התוכן מדף ה-A4?';
	@override String get clearBoardAction => 'ניקוי';
	@override String get saveAsNoteTitle => 'שמירה כפתק';
	@override String get nothingToSave => 'אין מה לשמור';
	@override String get noteNameLabel => 'שם הפתק';
	@override String get clearAfterSave => 'ניקוי הלוח לאחר השמירה';
	@override String get saveAction => 'שמירה';
	@override String savedAsSnack({required Object name}) => 'נשמר בשם "${name}"';
	@override String get defaultNotePrefix => 'לוח';
}

// Path: evoru.exportPdf
class _Translations$evoru$exportPdf$he extends Translations$evoru$exportPdf$en {
	_Translations$evoru$exportPdf$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'ייצוא ל-PDF';
	@override String get titleImages => 'ייצוא כתמונות';
	@override String pageCount({required Object n}) => 'למסמך זה יש ${n} עמודים.';
	@override String get mergeAllInOnePdf => 'מיזוג כל העמודים לקובץ PDF אחד';
	@override String get mergeSelectedInOnePdf => 'מיזוג העמודים שנבחרו לקובץ PDF אחד';
	@override String get fileNameLabel => 'שם הקובץ';
	@override String get selectPagesHint => 'הקש על העמודים שברצונך לייצא:';
	@override String get pagesHint => 'עמודים (למשל: 1, 3, 5-8)';
	@override String currentPageOnly({required Object n}) => 'עמוד ${n} בלבד';
	@override String get exportButton => 'ייצא';
}

// Path: evoru.cover
class _Translations$evoru$cover$he extends Translations$evoru$cover$en {
	_Translations$evoru$cover$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'התאמת כריכה';
	@override String get colorLabel => 'צבע כריכה:';
	@override String get pickPhoto => 'בחר תמונה';
	@override String get removePhoto => 'הסר תמונה';
	@override String get closeButton => 'סגור';
	@override String get notebookBadge => 'מחברת';
}

// Path: evoru.penTuning
class _Translations$evoru$penTuning$he extends Translations$evoru$penTuning$en {
	_Translations$evoru$penTuning$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get title => 'הגדרות קו';
	@override String get stabilization => 'ייצוב';
	@override String get pressureSensitivity => 'רגישות ללחץ';
	@override String get taper => 'קצוות מחודדים';
	@override String get reset => 'איפוס';
}

// Path: sentry.consent.description
class _Translations$sentry$consent$description$he extends Translations$sentry$consent$description$en {
	_Translations$sentry$consent$description$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get question => 'האם ברצונך לדווח אוטומטית על שגיאות לא צפויות? זה יעזור לי לזהות ולתקן בעיות יותר מהר.';
	@override String get scope => 'הדיווחים עשויים להכיל מידע על השגיאה ועל מכשירך. עשיתי כל מאמץ על מנת לסנן החוצה נתונים אישיים, אבל ייתכן כי חלק יישארו בדיווח.';
	@override String get currentlyOff => 'אם הסכמתך תוענק, הדיווח על השגיאות יופעל בעת פתיחת היישום מחדש.';
	@override String get currentlyOn => 'אם הסכמתך תישלל, נא לפתוח מחדש את היישום בשביל להשבית את הדיווח על השגיאות.';
	@override TextSpan learnMoreInPrivacyPolicy({required InlineSpanBuilder link}) => TextSpan(children: [
		const TextSpan(text: 'מידע נוסף ניתן למצוא ב'),
		link('מדיניות הפרטיות'),
		const TextSpan(text: '.'),
	]);
}

// Path: sentry.consent.answers
class _Translations$sentry$consent$answers$he extends Translations$sentry$consent$answers$en {
	_Translations$sentry$consent$answers$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get yes => 'כן';
	@override String get no => 'לא';
	@override String get later => 'ברצוני להישאל מאוחר יותר';
}

// Path: settings.prefDescriptions.hideFingerDrawing
class _Translations$settings$prefDescriptions$hideFingerDrawing$he extends Translations$settings$prefDescriptions$hideFingerDrawing$en {
	_Translations$settings$prefDescriptions$hideFingerDrawing$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get shown => 'מונע החלפת מצב בשוגג';
	@override String get fixedOn => 'הציור עם האצבע זמין באופן קבוע';
	@override String get fixedOff => 'הציור עם האצבע מושבת באופן קבוע';
}

// Path: settings.prefDescriptions.sentry
class _Translations$settings$prefDescriptions$sentry$he extends Translations$settings$prefDescriptions$sentry$en {
	_Translations$settings$prefDescriptions$sentry$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get active => 'פעיל';
	@override String get inactive => 'לא פעיל';
	@override String get activeUntilRestart => 'פעיל עד לפתיחת היישום מחדש';
	@override String get inactiveUntilRestart => 'לא פעיל עד לפתיחת היישום מחדש';
}

// Path: login.ncLoginStep.loginFlow
class _Translations$login$ncLoginStep$loginFlow$he extends Translations$login$ncLoginStep$loginFlow$en {
	_Translations$login$ncLoginStep$loginFlow$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get pleaseAuthorize => 'נא לתת ל־Saber הרשאה לגשת לחשבון Nextcloud שלך';
	@override String get followPrompts => 'נא לעקוב אחר ההוראות הבאות בממשק של Nextcloud';
	@override String get browserDidntOpen => 'עמוד ההתחברות לא נפתח? נא ללחוץ כאן';
}

// Path: login.encLoginStep.encFaq.0
class _Translations$login$encLoginStep$encFaq$0$he extends Translations$login$encLoginStep$encFaq$0$en {
	_Translations$login$encLoginStep$encFaq$0$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get q => 'מהי סיסמת הצפנה? מדוע להשתמש בשתי סיסמאות?';
	@override String get a => 'הסיסמה ל־Nextcloud משמשת לגישה לענן. סיסמת ההצפנה „מבלגנת” את הנתונים שלך ביישום לפני שהם מגיעים לענן.\nאפילו אם מישהו משיג גישה לחשבון ה־Nextcloud שלך, הפתקים שלך יישארו בטוחים ומוצפנים עם סיסמה נפרדת. דבר זה מעניק לך שכבת אבטחה שנייה להגנה על הנתונים שלך.\nללא סיסמת ההצפנה שלך, לאף אחד לא תהיה גישה לפתקים שלך בשרת, אך זה גם אומר שאם סיסמת ההצפנה שלך תישכח, לא תהיה לך יותר גישה לנתונים.';
}

// Path: login.encLoginStep.encFaq.1
class _Translations$login$encLoginStep$encFaq$1$he extends Translations$login$encLoginStep$encFaq$1$en {
	_Translations$login$encLoginStep$encFaq$1$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get q => 'עדיין לא הגדרתי סיסמת הצפנה? היכן מקבלים אחת?';
	@override String get a => 'נא לבחור סיסמת הצפנה חדשה ולהקליד אותה למעלה.\n‏Saber ייצור את מפתחות ההצפנה שלך באופן אוטומטי מסיסמה זו.';
}

// Path: login.encLoginStep.encFaq.2
class _Translations$login$encLoginStep$encFaq$2$he extends Translations$login$encLoginStep$encFaq$2$en {
	_Translations$login$encLoginStep$encFaq$2$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get q => 'האם אפשר להשתמש באותה סיסמה כמו לחשבון Nextcloud שלי?';
	@override String get a => 'כן, אך יש לקחת בחשבון שיהיה יותר קל למנהלי השרת או לאנשים אחרים לגשת לפתקים שלך אם הם משיגים גישה לחשבונך ב־Nextcloud.';
}

// Path: editor.menu.boxFits
class _Translations$editor$menu$boxFits$he extends Translations$editor$menu$boxFits$en {
	_Translations$editor$menu$boxFits$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get fill => 'מתיחה';
	@override String get cover => 'כיסוי';
	@override String get contain => 'מכיל';
}

// Path: editor.menu.bgPatterns
class _Translations$editor$menu$bgPatterns$he extends Translations$editor$menu$bgPatterns$en {
	_Translations$editor$menu$bgPatterns$he._(TranslationsHe root) : this._root = root, super.internal(root);

	final TranslationsHe _root; // ignore: unused_field

	// Translations
	@override String get none => 'ריק';
	@override String get college => 'שורות עם קו בצד שמאל';
	@override String get collegeRtl => 'שורות עם קו בצד ימין';
	@override String get lined => 'שורות';
	@override String get grid => 'משבצות';
	@override String get dots => 'נקודות';
	@override String get staffs => 'תווים';
	@override String get tablature => 'טבלטורה (מספורי תווים מוזיקליים)';
	@override String get cornell => 'קורנל';
}
