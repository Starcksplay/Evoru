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
class TranslationsHu extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsHu({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.hu,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver);

	/// Metadata for the translations of <hu>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final TranslationsHu _root = this; // ignore: unused_field

	@override 
	TranslationsHu $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsHu(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$common$hu common = _Translations$common$hu._(_root);
	@override late final _Translations$home$hu home = _Translations$home$hu._(_root);
	@override late final _Translations$sentry$hu sentry = _Translations$sentry$hu._(_root);
	@override late final _Translations$settings$hu settings = _Translations$settings$hu._(_root);
	@override late final _Translations$logs$hu logs = _Translations$logs$hu._(_root);
	@override late final _Translations$login$hu login = _Translations$login$hu._(_root);
	@override late final _Translations$profile$hu profile = _Translations$profile$hu._(_root);
	@override late final _Translations$appInfo$hu appInfo = _Translations$appInfo$hu._(_root);
	@override late final _Translations$update$hu update = _Translations$update$hu._(_root);
	@override late final _Translations$editor$hu editor = _Translations$editor$hu._(_root);
	@override late final _Translations$evoru$hu evoru = _Translations$evoru$hu._(_root);
}

// Path: common
class _Translations$common$hu extends Translations$common$en {
	_Translations$common$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get done => 'Kész';
	@override String get continueBtn => 'Folytatás';
	@override String get cancel => 'Mégse';
}

// Path: home
class _Translations$home$hu extends Translations$home$en {
	_Translations$home$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override late final _Translations$home$tabs$hu tabs = _Translations$home$tabs$hu._(_root);
	@override late final _Translations$home$titles$hu titles = _Translations$home$titles$hu._(_root);
	@override late final _Translations$home$tooltips$hu tooltips = _Translations$home$tooltips$hu._(_root);
	@override late final _Translations$home$create$hu create = _Translations$home$create$hu._(_root);
	@override String get welcome => 'Üdvözli a Evoru';
	@override String get invalidFormat => 'A kiválasztott fájl nem támogatott. Kérjük, válasszon egy sbn, sbn2, sba vagy pdf fájlt.';
	@override String get noFiles => 'Nem található fájl';
	@override String get noPreviewAvailable => 'Nincs elérhető előnézet';
	@override String get createNewNote => 'Kattintson a + gombra egy új jegyzet létrehozásához';
	@override String get backFolder => 'Vissza az előző mappához';
	@override late final _Translations$home$newFolder$hu newFolder = _Translations$home$newFolder$hu._(_root);
	@override late final _Translations$home$renameNote$hu renameNote = _Translations$home$renameNote$hu._(_root);
	@override late final _Translations$home$moveNote$hu moveNote = _Translations$home$moveNote$hu._(_root);
	@override String get deleteNote => 'Jegyzet törlése';
	@override late final _Translations$home$deleteNoteDialog$hu deleteNoteDialog = _Translations$home$deleteNoteDialog$hu._(_root);
	@override late final _Translations$home$renameFolder$hu renameFolder = _Translations$home$renameFolder$hu._(_root);
	@override late final _Translations$home$deleteFolder$hu deleteFolder = _Translations$home$deleteFolder$hu._(_root);
	@override late final _Translations$home$sort$hu sort = _Translations$home$sort$hu._(_root);
	@override late final _Translations$home$layout$hu layout = _Translations$home$layout$hu._(_root);
}

// Path: sentry
class _Translations$sentry$hu extends Translations$sentry$en {
	_Translations$sentry$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override late final _Translations$sentry$consent$hu consent = _Translations$sentry$consent$hu._(_root);
}

// Path: settings
class _Translations$settings$hu extends Translations$settings$en {
	_Translations$settings$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override late final _Translations$settings$prefCategories$hu prefCategories = _Translations$settings$prefCategories$hu._(_root);
	@override late final _Translations$settings$prefLabels$hu prefLabels = _Translations$settings$prefLabels$hu._(_root);
	@override late final _Translations$settings$prefDescriptions$hu prefDescriptions = _Translations$settings$prefDescriptions$hu._(_root);
	@override late final _Translations$settings$themeModes$hu themeModes = _Translations$settings$themeModes$hu._(_root);
	@override late final _Translations$settings$layoutSizes$hu layoutSizes = _Translations$settings$layoutSizes$hu._(_root);
	@override late final _Translations$settings$accentColorPicker$hu accentColorPicker = _Translations$settings$accentColorPicker$hu._(_root);
	@override String get systemLanguage => 'Automatikus';
	@override List<String> get axisDirections => [
		'Fel',
		'Jobbra',
		'Le',
		'Balra',
	];
	@override late final _Translations$settings$reset$hu reset = _Translations$settings$reset$hu._(_root);
	@override String get resyncEverything => 'Minden újraszinkronizálása';
	@override String get openDataDir => 'Evoru mappa megnyitása';
	@override late final _Translations$settings$customDataDir$hu customDataDir = _Translations$settings$customDataDir$hu._(_root);
	@override String get autosaveDisabled => 'Soha';
	@override String get shapeRecognitionDisabled => 'Soha';
}

// Path: logs
class _Translations$logs$hu extends Translations$logs$en {
	_Translations$logs$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get logs => 'Naplók';
	@override String get viewLogs => 'Naplók megtekintése';
	@override String get debuggingInfo => 'A naplók hibakereséshez és fejlesztéshez hasznos információkat tartalmaznak';
	@override String get noLogs => 'Itt nincsenek naplók!';
	@override String get useTheApp => 'A naplók itt jelennek meg az alkalmazás használata során';
}

// Path: login
class _Translations$login$hu extends Translations$login$en {
	_Translations$login$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Bejelentkezés';
	@override late final _Translations$login$form$hu form = _Translations$login$form$hu._(_root);
	@override TextSpan signup({required InlineSpanBuilder linkToSignup}) => TextSpan(children: [
		const TextSpan(text: 'Még nincsen fiókja? '),
		linkToSignup('Regisztrálás'),
		const TextSpan(text: '!'),
	]);
	@override TextSpan notYou({required InlineSpanBuilder undoLogin}) => TextSpan(children: [
		const TextSpan(text: 'Nem Ön az? '),
		undoLogin('Fiókváltás'),
		const TextSpan(text: '.'),
	]);
	@override late final _Translations$login$status$hu status = _Translations$login$status$hu._(_root);
	@override late final _Translations$login$ncLoginStep$hu ncLoginStep = _Translations$login$ncLoginStep$hu._(_root);
	@override late final _Translations$login$encLoginStep$hu encLoginStep = _Translations$login$encLoginStep$hu._(_root);
}

// Path: profile
class _Translations$profile$hu extends Translations$profile$en {
	_Translations$profile$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Profilom';
	@override String get logout => 'Kijelentkezés';
	@override String quotaUsage({required Object used, required Object total, required Object percent}) => 'Felhasználva: ${used} / ${total} (${percent}%)';
	@override String get connectedTo => 'Csatlakozva:';
	@override late final _Translations$profile$quickLinks$hu quickLinks = _Translations$profile$quickLinks$hu._(_root);
	@override String get faqTitle => 'Gyakran ismételt kérdések';
	@override List<dynamic> get faq => [
		_Translations$profile$faq$0$hu._(_root),
		_Translations$profile$faq$1$hu._(_root),
		_Translations$profile$faq$2$hu._(_root),
		_Translations$profile$faq$3$hu._(_root),
	];
	@override String quotaUsageUncapped({required Object used}) => 'Használod a ${used}-t';
}

// Path: appInfo
class _Translations$appInfo$hu extends Translations$appInfo$en {
	_Translations$appInfo$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String licenseNotice({required Object buildYear}) => 'Saber Copyright © 2022-${buildYear} Adil Hanney\nEz a program nem tartalmaz semmilyen garanciát. Ez egy szabad szoftver, és bizonyos feltételek mellett szabadon terjeszthető.';
	@override String get debug => 'DEBUG';
	@override String get sponsorButton => 'Ide kattintva támogathat engem vagy vásárolhat több tárhelyet';
	@override String get licenseButton => 'További licencinformációk megtekintéséhez kattintson ide';
	@override String get privacyPolicyButton => 'Kattintson ide az adatvédelmi nyilatkozat megtekintéséhez';
}

// Path: update
class _Translations$update$hu extends Translations$update$en {
	_Translations$update$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get updateAvailable => 'Frissítés elérhető';
	@override String get updateAvailableDescription => 'Az alkalmazás új verziója elérhető:';
	@override String get update => 'Frissítés';
	@override String get downloadNotAvailableYet => 'A letöltés még nem érhető el a platformján. Kérjük, próbálja meg később.';
}

// Path: editor
class _Translations$editor$hu extends Translations$editor$en {
	_Translations$editor$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override late final _Translations$editor$toolbar$hu toolbar = _Translations$editor$toolbar$hu._(_root);
	@override late final _Translations$editor$pens$hu pens = _Translations$editor$pens$hu._(_root);
	@override late final _Translations$editor$penOptions$hu penOptions = _Translations$editor$penOptions$hu._(_root);
	@override late final _Translations$editor$colors$hu colors = _Translations$editor$colors$hu._(_root);
	@override late final _Translations$editor$imageOptions$hu imageOptions = _Translations$editor$imageOptions$hu._(_root);
	@override late final _Translations$editor$selectionBar$hu selectionBar = _Translations$editor$selectionBar$hu._(_root);
	@override late final _Translations$editor$menu$hu menu = _Translations$editor$menu$hu._(_root);
	@override late final _Translations$editor$photoPdfError$hu photoPdfError = _Translations$editor$photoPdfError$hu._(_root);
	@override late final _Translations$editor$readOnlyBanner$hu readOnlyBanner = _Translations$editor$readOnlyBanner$hu._(_root);
	@override late final _Translations$editor$versionTooNew$hu versionTooNew = _Translations$editor$versionTooNew$hu._(_root);
	@override late final _Translations$editor$quill$hu quill = _Translations$editor$quill$hu._(_root);
	@override late final _Translations$editor$hud$hu hud = _Translations$editor$hud$hu._(_root);
	@override String get pages => 'Oldalak';
	@override String get untitled => 'Névtelen';
	@override String get needsToSaveBeforeExiting => 'A módosítások mentése folyamatban… A szerkesztőt biztonságosan bezárhatja, ha elkészült';
}

// Path: evoru
class _Translations$evoru$hu extends Translations$evoru$en {
	_Translations$evoru$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get basedOnSaber => 'A Saber alapjain (GPLv3)';
	@override late final _Translations$evoru$tutorial$hu tutorial = _Translations$evoru$tutorial$hu._(_root);
	@override late final _Translations$evoru$notebook$hu notebook = _Translations$evoru$notebook$hu._(_root);
	@override late final _Translations$evoru$trash$hu trash = _Translations$evoru$trash$hu._(_root);
	@override late final _Translations$evoru$drive$hu drive = _Translations$evoru$drive$hu._(_root);
	@override late final _Translations$evoru$settings$hu settings = _Translations$evoru$settings$hu._(_root);
	@override late final _Translations$evoru$patterns$hu patterns = _Translations$evoru$patterns$hu._(_root);
	@override late final _Translations$evoru$shapes$hu shapes = _Translations$evoru$shapes$hu._(_root);
	@override late final _Translations$evoru$editor$hu editor = _Translations$evoru$editor$hu._(_root);
	@override late final _Translations$evoru$whiteboard$hu whiteboard = _Translations$evoru$whiteboard$hu._(_root);
	@override late final _Translations$evoru$exportPdf$hu exportPdf = _Translations$evoru$exportPdf$hu._(_root);
	@override late final _Translations$evoru$cover$hu cover = _Translations$evoru$cover$hu._(_root);
	@override late final _Translations$evoru$penTuning$hu penTuning = _Translations$evoru$penTuning$hu._(_root);
}

// Path: home.tabs
class _Translations$home$tabs$hu extends Translations$home$tabs$en {
	_Translations$home$tabs$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get home => 'Kezdőlap';
	@override String get browse => 'Böngészés';
	@override String get whiteboard => 'Tábla';
	@override String get trash => 'Kuka';
	@override String get settings => 'Beállítások';
}

// Path: home.titles
class _Translations$home$titles$hu extends Translations$home$titles$en {
	_Translations$home$titles$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get home => 'Legutóbbi jegyzetek';
	@override String get browse => 'Böngészés';
	@override String get whiteboard => 'Tábla';
	@override String get settings => 'Beállítások';
}

// Path: home.tooltips
class _Translations$home$tooltips$hu extends Translations$home$tooltips$en {
	_Translations$home$tooltips$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'Új jegyzet';
	@override String get showUpdateDialog => 'Frissítési párbeszédablak megjelenítése';
	@override String get exportNote => 'Jegyzet exportálása';
}

// Path: home.create
class _Translations$home$create$hu extends Translations$home$create$en {
	_Translations$home$create$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'Új jegyzet';
	@override String get importNote => 'Jegyzet importálása';
}

// Path: home.newFolder
class _Translations$home$newFolder$hu extends Translations$home$newFolder$en {
	_Translations$home$newFolder$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get newFolder => 'Új mappa';
	@override String get folderName => 'Mappa neve';
	@override String get create => 'Létrehozás';
	@override String get folderNameEmpty => 'Mappa neve nem lehet üres';
	@override String get folderNameContainsSlash => 'Mappa neve nem tartalmazhat perjelet';
	@override String get folderNameExists => 'Mappa már létezik';
}

// Path: home.renameNote
class _Translations$home$renameNote$hu extends Translations$home$renameNote$en {
	_Translations$home$renameNote$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get renameNote => 'Jegyzet átnevezése';
	@override String get noteName => 'Jegyzet neve';
	@override String get rename => 'Átnevezés';
	@override String get noteNameEmpty => 'Jegyzet neve nem lehet üres';
	@override String get noteNameExists => 'Már létezik egy jegyzet ezen a néven';
	@override String get noteNameForbiddenCharacters => 'Jegyzet neve tiltott karaktereket tartalmaz';
	@override String get noteNameReserved => 'A jegyzet neve foglalt';
}

// Path: home.moveNote
class _Translations$home$moveNote$hu extends Translations$home$moveNote$en {
	_Translations$home$moveNote$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get moveNote => 'Jegyzet áthelyezése';
	@override String moveNotes({required Object n}) => '${n} jegyzet áthelyezése';
	@override String moveName({required Object f}) => '${f} áthelyezése';
	@override String get move => 'Áthelyezés';
	@override String renamedTo({required Object newName}) => 'A jegyzet át lesz nevezve erre: ${newName}';
	@override String get multipleRenamedTo => 'A következő jegyzetek át lesznek nevezve:';
	@override String numberRenamedTo({required Object n}) => '${n} jegyzet át lesz nevezve az ütközések elkerülése érdekében';
}

// Path: home.deleteNoteDialog
class _Translations$home$deleteNoteDialog$hu extends Translations$home$deleteNoteDialog$en {
	_Translations$home$deleteNoteDialog$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String deleteNotes({required Object n}) => '${n} jegyzet törlése';
	@override String deleteName({required Object f}) => '${f} törlése';
	@override String confirmDelete({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('hu'))(n,
		one: 'Véglegesen törli a kiválasztott jegyzetet?',
		other: 'Véglegesen törli a kiválasztott jegyzeteket?',
	);
	@override String get delete => 'Törlés';
}

// Path: home.renameFolder
class _Translations$home$renameFolder$hu extends Translations$home$renameFolder$en {
	_Translations$home$renameFolder$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get renameFolder => 'Mappa átnevezése';
	@override String get folderName => 'Mappa neve';
	@override String get rename => 'Átnevezés';
	@override String get folderNameEmpty => 'Mappa neve nem lehet üres';
	@override String get folderNameContainsSlash => 'Mappa neve nem tartalmazhat perjelet';
	@override String get folderNameExists => 'Már létezik egy mappa ezzel a névvel';
}

// Path: home.deleteFolder
class _Translations$home$deleteFolder$hu extends Translations$home$deleteFolder$en {
	_Translations$home$deleteFolder$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get deleteFolder => 'Mappa törlése';
	@override String deleteName({required Object f}) => '${f} törlése';
	@override String get delete => 'Törlés';
	@override String get alsoDeleteContents => 'A mappában lévő összes jegyzet is törlődjön';
}

// Path: home.sort
class _Translations$home$sort$hu extends Translations$home$sort$en {
	_Translations$home$sort$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get sortBy => 'Rendezés szerint';
	@override String get nameAToZ => 'Név (A-Z)';
	@override String get nameZToA => 'Név (A-Z)';
	@override String get lastModifiedNewToOld => 'Szerkesztett (Legújabb előre)';
	@override String get lastModifiedOldToNew => 'Szerkesztett (Időrendben: legidősebb először)';
}

// Path: home.layout
class _Translations$home$layout$hu extends Translations$home$layout$en {
	_Translations$home$layout$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get layout => 'Elrendezés';
	@override String get masonryGrid => 'Murvai rács';
	@override String get simpleGrid => 'Egyszerű rács';
}

// Path: sentry.consent
class _Translations$sentry$consent$hu extends Translations$sentry$consent$en {
	_Translations$sentry$consent$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Segít a Saber fejlesztésében?';
	@override late final _Translations$sentry$consent$description$hu description = _Translations$sentry$consent$description$hu._(_root);
	@override late final _Translations$sentry$consent$answers$hu answers = _Translations$sentry$consent$answers$hu._(_root);
}

// Path: settings.prefCategories
class _Translations$settings$prefCategories$hu extends Translations$settings$prefCategories$en {
	_Translations$settings$prefCategories$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get general => 'Általános';
	@override String get writing => 'Írás';
	@override String get editor => 'Szerkesztés';
	@override String get performance => 'Teljesítmény';
	@override String get advanced => 'Speciális';
}

// Path: settings.prefLabels
class _Translations$settings$prefLabels$hu extends Translations$settings$prefLabels$en {
	_Translations$settings$prefLabels$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get locale => 'Alkalmazás nyelve';
	@override String get appTheme => 'Alkalmazás témája';
	@override String get platform => 'Téma típusa';
	@override String get layoutSize => 'Elrendezési mód';
	@override String get customAccentColor => 'Egyéni hangsúlyszín';
	@override String get hyperlegibleFont => 'Atkinson Hyperlegible betűtípus';
	@override String get shouldCheckForUpdates => 'Automatikusan ellenőrzi a Evoru frissítéseket';
	@override String get shouldAlwaysAlertForUpdates => 'Gyorsabb értesítések a frissítésekről';
	@override String get allowInsecureConnections => 'Nem biztonságos kapcsolatok engedélyezése';
	@override String get editorToolbarAlignment => 'A szerkesztő eszköztár igazítása';
	@override String get editorToolbarShowInFullscreen => 'A szerkesztő eszköztár megjelenítése teljes képernyős módban';
	@override String get editorAutoInvert => 'Jegyzetek színének felcserélése sötét módban';
	@override String get preferGreyscale => 'Szürkeárnyalatos színek előnyben részesítése';
	@override String get maxImageSize => 'Maximális képméret';
	@override String get autoClearWhiteboardOnExit => 'A tábla törlése az alkalmazásból való kilépés után';
	@override String get disableEraserAfterUse => 'Radír automatikus kikapcsolása';
	@override String get hideFingerDrawingToggle => 'Az ujjal rajzolás kapcsoló elrejtése';
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'Az ujjal történő rajzolás automatikus kikapcsolása';
	@override String get editorPromptRename => 'Új jegyzetek átnevezésére való felszólítás';
	@override String get recentColorsDontSavePresets => 'Ne mentse az előre beállított színeket a legutóbbi színek között';
	@override String get recentColorsLength => 'Hány legutóbbi színt tároljon';
	@override String get printPageIndicators => 'Oldalszámok nyomtatása';
	@override String get autosave => 'Automatikus mentés';
	@override String get shapeRecognitionDelay => 'Alakfelismerés késleltetése';
	@override String get autoStraightenLines => 'Vonalak automatikus kiegyenesítése';
	@override String get customDataDir => 'Egyéni Evoru mappa';
	@override String get sentry => 'Hibajelentés';
}

// Path: settings.prefDescriptions
class _Translations$settings$prefDescriptions$hu extends Translations$settings$prefDescriptions$en {
	_Translations$settings$prefDescriptions$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get hyperlegibleFont => 'Az Atkinson Hyperlegible növeli az olvashatóságot a gyengén látók számára';
	@override String get allowInsecureConnections => '(Nem ajánlott) Engedélyezi, hogy a Saber ön-aláírt vagy nem megbízható tanúsítványokat használó szerverekhez csatlakozzon';
	@override String get preferGreyscale => 'E-tinta kijelzőkhöz';
	@override String get autoClearWhiteboardOnExit => 'A tábla törlésre kerül, amikor kilép az alkalmazásból';
	@override String get disableEraserAfterUse => 'Automatikusan visszavált a tollra, miután a radírt használta';
	@override String get maxImageSize => 'Az ennél nagyobb képek tömörítve lesznek';
	@override late final _Translations$settings$prefDescriptions$hideFingerDrawing$hu hideFingerDrawing = _Translations$settings$prefDescriptions$hideFingerDrawing$hu._(_root);
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'Kapcsolja ki az ujjal történő rajzolást, ha ceruza van érzékelve';
	@override String get editorPromptRename => 'A jegyzeteket később bármikor átnevezheti';
	@override String get printPageIndicators => 'Oldalszámok megjelenítése az exportokban';
	@override String get autosave => 'Automatikus mentés rövid idő után, vagy soha';
	@override String get shapeRecognitionDelay => 'Milyen gyakran frissüljön az alakzat előnézete';
	@override String get autoStraightenLines => 'Automatikusan kiegyenesíti a hosszú vonalakat anélkül, hogy az alakzat tollat kellene használni';
	@override String get shouldAlwaysAlertForUpdates => 'Értesítsen a frissítésekről, amint elérhetővé válnak';
	@override late final _Translations$settings$prefDescriptions$sentry$hu sentry = _Translations$settings$prefDescriptions$sentry$hu._(_root);
}

// Path: settings.themeModes
class _Translations$settings$themeModes$hu extends Translations$settings$themeModes$en {
	_Translations$settings$themeModes$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get system => 'Rendszer';
	@override String get light => 'Világos';
	@override String get dark => 'Sötét';
}

// Path: settings.layoutSizes
class _Translations$settings$layoutSizes$hu extends Translations$settings$layoutSizes$en {
	_Translations$settings$layoutSizes$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get auto => 'Automatikus';
	@override String get phone => 'Telefon';
	@override String get tablet => 'Tablet';
}

// Path: settings.accentColorPicker
class _Translations$settings$accentColorPicker$hu extends Translations$settings$accentColorPicker$en {
	_Translations$settings$accentColorPicker$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get pickAColor => 'Szín kiválasztása';
}

// Path: settings.reset
class _Translations$settings$reset$hu extends Translations$settings$reset$en {
	_Translations$settings$reset$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Visszaállítsa ezt a beállítást?';
	@override String get button => 'Visszaállítás';
}

// Path: settings.customDataDir
class _Translations$settings$customDataDir$hu extends Translations$settings$customDataDir$en {
	_Translations$settings$customDataDir$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get cancel => 'Mégse';
	@override String get select => 'Kiválasztás';
	@override String get mustBeEmpty => 'A kiválasztott mappának üresnek kell lennie';
	@override String get mustBeDoneSyncing => 'Győződjön meg arról, hogy a szinkronizálás befejeződött, mielőtt módosítja a mappát';
	@override String get unsupported => 'Ez a funkció jelenleg csak fejlesztőknek való. Használata adatvesztést okozhat.';
}

// Path: login.form
class _Translations$login$form$hu extends Translations$login$form$en {
	_Translations$login$form$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override TextSpan agreeToPrivacyPolicy({required InlineSpanBuilder linkToPrivacyPolicy}) => TextSpan(children: [
		const TextSpan(text: 'A bejelentkezéssel elfogadja a '),
		linkToPrivacyPolicy('Adatvédelmi irányelvek'),
		const TextSpan(text: '.'),
	]);
}

// Path: login.status
class _Translations$login$status$hu extends Translations$login$status$en {
	_Translations$login$status$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get loggedOut => 'Kijelentkezve';
	@override String get tapToLogin => 'Kattintson a Nextclouddal való bejelentkezéshez';
	@override String hi({required Object u}) => 'Üdv, ${u}!';
	@override String get almostDone => 'Majdnem készen áll a szinkronizálásra, koppintson a bejelentkezés befejezéséhez';
	@override String get loggedIn => 'Bejelentkezve a Nextclouddal';
}

// Path: login.ncLoginStep
class _Translations$login$ncLoginStep$hu extends Translations$login$ncLoginStep$en {
	_Translations$login$ncLoginStep$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get whereToStoreData => 'Válassza ki, hol szeretné tárolni az adatait:';
	@override String get saberNcServer => 'A Saber Nextcloud szervere';
	@override String get otherNcServer => 'Másik Nextcloud szerver';
	@override String get serverUrl => 'Szerver URL';
	@override String get loginWithSaber => 'Bejelentkezés Saber-rel';
	@override String get loginWithNextcloud => 'Bejelentkezés Nextcloud-dal';
	@override late final _Translations$login$ncLoginStep$loginFlow$hu loginFlow = _Translations$login$ncLoginStep$loginFlow$hu._(_root);
}

// Path: login.encLoginStep
class _Translations$login$encLoginStep$hu extends Translations$login$encLoginStep$en {
	_Translations$login$encLoginStep$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get enterEncPassword => 'Az adatai védelme érdekében kérjük, adja meg a titkosítási jelszavát:';
	@override String get newToSaber => 'Először használja a Saber-t? Adjon meg egy új titkosítási jelszót.';
	@override String get encPassword => 'Titkosítási jelszó';
	@override String get encFaqTitle => 'Gyakran ismételt kérdések';
	@override String get wrongEncPassword => 'A megadott jelszóval a visszafejtés nem sikerült. Kérjük, próbálja meg újra megadni.';
	@override String get connectionFailed => 'Hiba történt a szerverhez való csatlakozás során. Kérjük, próbálja újra később.';
	@override List<dynamic> get encFaq => [
		_Translations$login$encLoginStep$encFaq$0$hu._(_root),
		_Translations$login$encLoginStep$encFaq$1$hu._(_root),
		_Translations$login$encLoginStep$encFaq$2$hu._(_root),
	];
}

// Path: profile.quickLinks
class _Translations$profile$quickLinks$hu extends Translations$profile$quickLinks$en {
	_Translations$profile$quickLinks$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get serverHomepage => 'Szerver kezdőlapja';
	@override String get deleteAccount => 'Fiók törlése';
}

// Path: profile.faq.0
class _Translations$profile$faq$0$hu extends Translations$profile$faq$0$en {
	_Translations$profile$faq$0$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get q => 'Elveszítem a jegyzeteimet, ha kijelentkezem?';
	@override String get a => 'Nem. A jegyzetei mind az eszközén, mind a szerveren megmaradnak. A szerverrel csak akkor lesznek szinkronizálva, ha újra bejelentkezik. Mielőtt kijelentkezik, győződjön meg arról, hogy a szinkronizálás befejeződött, különben adatvesztés történhet (a kezdőképernyőn látható a szinkronizálás állapota).';
}

// Path: profile.faq.1
class _Translations$profile$faq$1$hu extends Translations$profile$faq$1$en {
	_Translations$profile$faq$1$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get q => 'Hogyan változtatom meg a Nextcloud jelszavamat?';
	@override String get a => 'Nyissa meg a szerver weboldalát, és jelentkezzen be. Ezután menjen a Beállítások > Biztonság > Jelszó módosítása menüpontra. A jelszó módosítása után ki kell jelentkeznie a Saberből, majd újra be kell jelentkeznie.';
}

// Path: profile.faq.2
class _Translations$profile$faq$2$hu extends Translations$profile$faq$2$en {
	_Translations$profile$faq$2$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get q => 'Hogyan változtatom meg a titkosítási jelszavamat?';
	@override String get a => '0. Győződjön meg arról, hogy a szinkronizálás befejeződött (a szinkronizálás állapotát a kezdőképernyőn láthatja).\n1. Jelentkezzen ki a Saberből.\n2. Nyissa meg a szerver weboldalát, és törölje a „Saber” mappát. Ez minden jegyzetét törli a szerverről.\n3. Jelentkezzen be újra a Saberbe. Bejelentkezéskor új titkosítási jelszót választhat.\n4. Ne felejtkezzen el kijelentkezni, majd újra bejelentkezni a Saberbe a többi eszközén is.';
}

// Path: profile.faq.3
class _Translations$profile$faq$3$hu extends Translations$profile$faq$3$en {
	_Translations$profile$faq$3$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get q => 'Hogyan törölhetem a fiókomat?';
	@override String get a => 'Koppintson a fenti „${_root.profile.quickLinks.deleteAccount}” gombra, és szükség esetén jelentkezzen be.\nHa a hivatalos Saber szervert használja, a fiókja 1 hetes türelmi idő után törlésre kerül. Ebben az időszakban a törlés visszavonásához vegye fel a kapcsolatot a következő e-mail címen: adilhanney@disroot.org.\nHa harmadik féltől származó szervert használ, előfordulhat, hogy nincs lehetőség a fiók törlésére: további információért tekintse meg a szerver adatvédelmi szabályzatát.';
}

// Path: editor.toolbar
class _Translations$editor$toolbar$hu extends Translations$editor$toolbar$en {
	_Translations$editor$toolbar$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get toggleColors => 'Színek váltása (Ctrl+C)';
	@override String get select => 'Kiválasztás';
	@override String get toggleEraser => 'Radír ki-be kapcsolása (Ctrl+E)';
	@override String get photo => 'Képek';
	@override String get text => 'Szöveg';
	@override String get toggleFingerDrawing => 'Ujjal való rajzolásra váltása (Ctrl+F)';
	@override String get undo => 'Visszavonás';
	@override String get redo => 'Mégis';
	@override String get export => 'Exportálás (Ctrl+Shift+S)';
	@override String get exportAs => 'Exportálás mint:';
	@override String get fullscreen => 'Teljes képernyő bekapcsolása (F11)';
}

// Path: editor.pens
class _Translations$editor$pens$hu extends Translations$editor$pens$en {
	_Translations$editor$pens$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get fountainPen => 'Töltőtoll';
	@override String get ballpointPen => 'Golyóstoll';
	@override String get highlighter => 'Kiemelő';
	@override String get pencil => 'Ceruza';
	@override String get shapePen => 'Alakzat toll';
	@override String get laserPointer => 'Lézermutató';
}

// Path: editor.penOptions
class _Translations$editor$penOptions$hu extends Translations$editor$penOptions$en {
	_Translations$editor$penOptions$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get size => 'Méret';
}

// Path: editor.colors
class _Translations$editor$colors$hu extends Translations$editor$colors$en {
	_Translations$editor$colors$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get colorPicker => 'Színválasztó';
	@override String customBrightnessHue({required Object b, required Object h}) => 'Egyéni ${b} ${h}';
	@override String customHue({required Object h}) => 'Egyéni ${h}';
	@override String get dark => 'sötét';
	@override String get light => 'világos';
	@override String get black => 'Fekete';
	@override String get darkGrey => 'Sötétszürke';
	@override String get grey => 'Szürke';
	@override String get lightGrey => 'Világosszürke';
	@override String get white => 'Fehér';
	@override String get red => 'Piros';
	@override String get green => 'Zöld';
	@override String get cyan => 'Cián';
	@override String get blue => 'Kék';
	@override String get yellow => 'Sárga';
	@override String get purple => 'Lila';
	@override String get pink => 'Rózsaszín';
	@override String get orange => 'Narancs';
	@override String get pastelRed => 'Pasztell piros';
	@override String get pastelOrange => 'Pasztell narancs';
	@override String get pastelYellow => 'Pasztell sárga';
	@override String get pastelGreen => 'Pasztell zöld';
	@override String get pastelCyan => 'Pasztell cián';
	@override String get pastelBlue => 'Pasztell kék';
	@override String get pastelPurple => 'Pasztell lila';
	@override String get pastelPink => 'Pasztell rózsaszín';
}

// Path: editor.imageOptions
class _Translations$editor$imageOptions$hu extends Translations$editor$imageOptions$en {
	_Translations$editor$imageOptions$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Kép opciók';
	@override String get invertible => 'Megfordítható';
	@override String get download => 'Letöltés';
	@override String get setAsBackground => 'Beállítás háttérképként';
	@override String get removeAsBackground => 'Eltávolítás háttérként';
	@override String get delete => 'Törlés';
}

// Path: editor.selectionBar
class _Translations$editor$selectionBar$hu extends Translations$editor$selectionBar$en {
	_Translations$editor$selectionBar$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get delete => 'Törlés';
	@override String get duplicate => 'Duplikálás';
}

// Path: editor.menu
class _Translations$editor$menu$hu extends Translations$editor$menu$en {
	_Translations$editor$menu$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String clearPage({required Object page, required Object totalPages}) => 'Oldal törlése: ${page}/${totalPages}';
	@override String get clearAllPages => 'Összes oldal törlése';
	@override String get insertPage => 'Oldal beszúrása alá';
	@override String get duplicatePage => 'Oldal duplikálása';
	@override String get deletePage => 'Oldal törlése';
	@override String get lineHeight => 'Vonalmagasság';
	@override String get lineHeightDescription => 'A begépelt jegyzetek szövegméretét is szabályozza';
	@override String get lineThickness => 'Vonalvastagság';
	@override String get lineThicknessDescription => 'Háttérvonalak vastagsága';
	@override String get backgroundImageFit => 'Háttérkép illesztése';
	@override String get backgroundPattern => 'Háttérminta';
	@override String get import => 'Importálás';
	@override String get watchServer => 'Frissítések figyelése a szerveren';
	@override String get watchServerReadOnly => 'A szerver figyelése közben a szerkesztés le van tiltva';
	@override late final _Translations$editor$menu$boxFits$hu boxFits = _Translations$editor$menu$boxFits$hu._(_root);
	@override late final _Translations$editor$menu$bgPatterns$hu bgPatterns = _Translations$editor$menu$bgPatterns$hu._(_root);
}

// Path: editor.photoPdfError
class _Translations$editor$photoPdfError$hu extends Translations$editor$photoPdfError$en {
	_Translations$editor$photoPdfError$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Hiba';
	@override String get message => 'A PDF fájlokat nem lehet képként hozzáadni. Ehhez használja az "${_root.editor.menu.import} > PDF"-t.';
}

// Path: editor.readOnlyBanner
class _Translations$editor$readOnlyBanner$hu extends Translations$editor$readOnlyBanner$en {
	_Translations$editor$readOnlyBanner$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Csak olvasható mód';
	@override String get watchingServer => 'Jelenleg a szerver frissítéseit figyeli. Ebben a módban a szerkesztés le van tiltva.';
	@override String get corrupted => 'Nem sikerült betölteni a jegyzetet. Lehet, hogy sérült, vagy még letöltés alatt áll.';
}

// Path: editor.versionTooNew
class _Translations$editor$versionTooNew$hu extends Translations$editor$versionTooNew$en {
	_Translations$editor$versionTooNew$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ez a jegyzet a Evoru egy újabb verziójával lett szerkesztve';
	@override String get subtitle => 'A jegyzet szerkesztése bizonyos információk elvesztését eredményezheti. Szeretné ezt figyelmen kívül hagyni, és mégis szerkeszteni?';
	@override String get allowEditing => 'Szerkesztés engedélyezése';
}

// Path: editor.quill
class _Translations$editor$quill$hu extends Translations$editor$quill$en {
	_Translations$editor$quill$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get typeSomething => 'Gépeljen ide valamit…';
}

// Path: editor.hud
class _Translations$editor$hud$hu extends Translations$editor$hud$en {
	_Translations$editor$hud$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get unlockZoom => 'Nagyítás feloldása';
	@override String get lockZoom => 'Nagyítás rögzítése';
	@override String get unlockSingleFingerPan => 'Egyujjas lapozás engedélyezése';
	@override String get lockSingleFingerPan => 'Egyujjas lapozás letiltása';
	@override String get unlockAxisAlignedPan => 'Pásztázás feloldása vízszintes vagy függőleges irányban';
	@override String get lockAxisAlignedPan => 'Pásztázás rögzítése vízszintes vagy függőleges irányban';
}

// Path: evoru.tutorial
class _Translations$evoru$tutorial$hu extends Translations$evoru$tutorial$en {
	_Translations$evoru$tutorial$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get skip => 'Kihagyás';
	@override String get back => 'Vissza';
	@override String get next => 'Tovább';
	@override String get viewTutorial => 'Útmutató megtekintése';
	@override String get signIn => 'Bejelentkezés';
	@override String get optional => 'Opcionális';
	@override String get step1Title => 'Gyors mozdulatok';
	@override String get step1Item1Title => 'Érintés és csúsztatás';
	@override String get step1Item1Body => 'Érintsd meg és csúsztasd az ujjadat a kijelöléshez eszközváltás nélkül.';
	@override String get step1Item2Title => 'Áthúzás a törléshez';
	@override String get step1Item2Body => 'Húzz át bármely vonalat, hogy azonnal töröld.';
	@override String get step2Title => 'Okos alakzatok';
	@override String get step2Item1Title => 'Tartsd mozdulatlanul';
	@override String get step2Item1Body => 'Maradj mozdulatlan egy pillanatra a vonal végén, hogy tökéletes alakzattá váljon.';
	@override String get step2Item2Title => 'Vagy használd az Automatikus alakzatok gombot';
	@override String get step2Item2Body => 'Kapcsold be a csillogó gombot a sávban, hogy az alakzatok automatikusan javuljanak a toll felemelésekor.';
	@override String get step3Title => 'Szabd magadra';
	@override String get step3Body => 'Az Evoru sok testreszabási beállítással rendelkezik (mozdulatok, eszközök, téma, felület és más), hogy pontosan az írásmódodhoz igazodjon.';
	@override String get step4Title => 'Szinkronizáld a jegyzeteidet';
	@override String get step4Body => 'A Google-bejelentkezés szinkronizálja és biztonsági másolatot készít a jegyzeteidről az eszközök között. Teljesen opcionális.';
}

// Path: evoru.notebook
class _Translations$evoru$notebook$hu extends Translations$evoru$notebook$en {
	_Translations$evoru$notebook$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get addNotebook => '+ Jegyzetfüzet';
	@override String get addFolder => '+ Mappa';
	@override String get newNotebookTitle => 'Új jegyzetfüzet';
	@override String get newNotebookHint => 'Jegyzetfüzet neve (pl. Fizika)';
	@override String get create => 'Létrehozás';
}

// Path: evoru.trash
class _Translations$evoru$trash$hu extends Translations$evoru$trash$en {
	_Translations$evoru$trash$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Kuka';
	@override String titleWithCount({required Object n}) => 'Kuka (${n})';
	@override String get emptyAction => 'Kuka ürítése';
	@override String get emptyTitle => 'A Kuka üres';
	@override String get emptySubtitle => 'A törölt jegyzetek 30 napig maradnak meg, mielőtt véglegesen törlődnek.';
	@override String get emptyConfirmTitle => 'Kuka ürítése';
	@override String get emptyConfirmBody => 'A helyi Kukában lévő összes jegyzet véglegesen törlődik. Ez a művelet nem vonható vissza.';
	@override String get emptyConfirmButton => 'Ürítés';
	@override String get emptiedSnack => 'Kuka kiürítve';
	@override String get deleteForeverTitle => 'Végleges törlés';
	@override String deleteForeverBody({required Object name}) => 'Véglegesen törli a(z) "${name}" elemet? Ez a művelet nem vonható vissza.';
	@override String get deleteForeverButton => 'Törlés';
	@override String deletedForeverSnack({required Object name}) => '"${name}" véglegesen törölve';
	@override String get restoreTooltip => 'Visszaállítás';
	@override String get deleteForeverTooltip => 'Végleges törlés';
	@override String restoredSnack({required Object name}) => '"${name}" visszaállítva';
	@override String folderPrefix({required Object folder}) => 'Mappa: ${folder}';
	@override String get rootFolderName => 'Kezdőlap';
	@override String get expiresToday => 'Ma lejár';
	@override String get daysLeftOne => '1 nap van hátra';
	@override String daysLeftMany({required Object n}) => '${n} nap van hátra';
	@override String get moveConfirmOne => 'A jegyzet a Kukába kerül, és 30 napig visszaállítható.';
	@override String moveConfirmMany({required Object n}) => 'A(z) ${n} jegyzet a Kukába kerül, és 30 napig visszaállítható.';
	@override String movedOneSnack({required Object name}) => '"${name}" áthelyezve a Kukába';
	@override String movedManySnack({required Object n}) => '${n} jegyzet áthelyezve a Kukába';
	@override String get undo => 'Visszavonás';
}

// Path: evoru.drive
class _Translations$evoru$drive$hu extends Translations$evoru$drive$en {
	_Translations$evoru$drive$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Google Drive biztonsági mentés';
	@override String get subtitle => 'Evoru_Backup mappa • Növekményes MD5';
	@override String get sessionExpiredBanner => 'A Google-munkamenet lejárt. Koppintson az "Újracsatlakozás" gombra a biztonsági mentés folytatásához.';
	@override String get statusExpired => 'Lejárt';
	@override String get statusConnected => 'Csatlakoztatva';
	@override String get signOutTooltip => 'Kijelentkezés';
	@override String get reconnectButton => 'Újracsatlakozás Google-lal';
	@override String get backupNowButton => 'Szinkronizálás most';
	@override String get restoreButton => 'Visszaállítás a Drive-ról';
	@override String get signInDescription => 'Jelentkezzen be Google-fiókjával a jegyzetfüzetek automatikus, duplikációmentes mentéséhez.';
	@override String get signInButton => 'Bejelentkezés Google-lal';
	@override String get wifiOnlySwitch => 'Biztonsági mentés csak Wi-Fi-n';
	@override String get trashOnDeleteSwitch => 'Törléskor a Drive kukájába is kerüljön';
	@override String get lastBackupNever => 'Utolsó mentés: soha';
	@override String lastBackupAt({required Object date}) => 'Utolsó mentés: ${date}';
	@override String get msgMobileOnly => 'A Google Drive biztonsági mentés csak Android/iOS rendszeren érhető el.';
	@override String get msgSigningIn => 'Bejelentkezés Google-lal...';
	@override String get msgConnectedFallback => 'Google Drive csatlakoztatva';
	@override String msgConnectedAs({required Object email}) => 'Csatlakoztatva mint ${email}';
	@override String msgSignInError({required Object error}) => 'Bejelentkezési hiba: ${error}';
	@override String get msgSigningOut => 'Kijelentkezés...';
	@override String get msgSignedOut => 'Kijelentkezve';
	@override String get msgBackupInProgress => 'Már folyamatban van egy biztonsági mentés.';
	@override String get msgOperationInProgress => 'Már folyamatban van egy művelet.';
	@override String get msgWaitingWifi => 'Várakozás Wi-Fi-kapcsolatra.';
	@override String get msgNoInternet => 'Nincs internetkapcsolat.';
	@override String get msgWifiOnlyEnabled => 'A "Csak Wi-Fi" mód engedélyezve van. Csatlakozzon Wi-Fi-hez.';
	@override String get msgPreparingBackup => 'Szinkronizálás...';
	@override String get msgSessionExpiredRetry => 'A Google-munkamenet lejárt. Kérjük, jelentkezzen be újra.';
	@override String get msgSignInFirst => 'Kérjük, először jelentkezzen be Google-lal.';
	@override String msgCheckingProgress({required Object current, required Object total}) => 'Ellenőrzés ${current}/${total}...';
	@override String msgBackupSummary({required Object uploaded, required Object skipped}) => '${uploaded} feltöltve, ${skipped} változatlan';
	@override String msgBackupSummaryErrors({required Object uploaded, required Object skipped, required Object failed}) => '${uploaded} feltöltve, ${skipped} változatlan (${failed} sikertelen)';
	@override String get msgBackupConnectionError => 'Kapcsolódási hiba a Drive-ra történő mentés közben.';
	@override String get msgSearchingBackup => 'Biztonsági mentés keresése a Drive-on...';
	@override String msgRestoringProgress({required Object current, required Object total}) => 'Visszaállítás ${current}/${total}...';
	@override String msgRestoreSummary({required Object downloaded, required Object skipped}) => '${downloaded} visszaállítva, ${skipped} naprakész';
	@override String msgRestoreSummaryErrors({required Object downloaded, required Object skipped, required Object failed}) => '${downloaded} visszaállítva, ${skipped} naprakész (${failed} sikertelen)';
	@override String get msgRestoreConnectionError => 'Kapcsolódási hiba a Drive-ról történő visszaállítás közben.';
}

// Path: evoru.settings
class _Translations$evoru$settings$hu extends Translations$evoru$settings$en {
	_Translations$evoru$settings$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get pureDarkTitle => 'Tiszta sötét mód (AMOLED)';
	@override String get pureDarkSubtitle => 'Tiszta fekete (#000000) háttér használata sötét módban';
	@override String get accentBlue => 'Evoru Kék';
	@override String get accentCyan => 'Cián';
	@override String get accentGold => 'Arany';
	@override String get toolsSection => 'Evoru Eszközök';
	@override String get shapeAssistantTitle => 'Alakzatsegéd';
	@override String get shapeAssistantSubtitle => 'A megtartott vonások átalakítása szerkeszthető alakzatokká';
	@override String get microGesturesTitle => 'Gyors gesztusok';
	@override String get microGesturesSubtitle => 'Firkáljon vagy satírozzon át vonásokat az azonnali törléshez';
	@override String get scribbleSensitivityTitle => 'Firkálás érzékenysége';
	@override String get scribbleSensitivitySensitive => 'Érzékeny';
	@override String get scribbleSensitivityNormal => 'Normál';
	@override String get scribbleSensitivityStrict => 'Szigorú';
	@override String get stylusOnlyTitle => 'Csak toll mód megnyitáskor';
	@override String get stylusOnlySubtitle => 'Ujjal való rajzolás letiltása jegyzet megnyitásakor (tenyérvédelem)';
	@override String get rememberLastPageTitle => 'Utolsó oldal megjegyzése';
	@override String get rememberLastPageSubtitle => 'Automatikus visszatérés az utolsó oldalra és görgetési pozícióra minden jegyzetfüzetben';
	@override String get openLastNoteTitle => 'Utolsó jegyzetfüzet megnyitása indításkor';
	@override String get openLastNoteSubtitle => 'Folytatás automatikusan onnan, ahol abbahagyta';
	@override String get showTopSyncButtonTitle => 'Felső szinkronizálás gomb';
	@override String get showTopSyncButtonSubtitle => 'A Google Drive gyors szinkronizálás gombjának megjelenítése a felső sávban';
	@override String get experimentalSection => 'Kísérleti';
	@override String get experimentalPenTuningTitle => 'Vonásfinomítás (Kísérleti)';
	@override String get experimentalPenTuningSubtitle => 'Adaptív stabilizálás, nyomásérzékenység és elvékonyodó végek engedélyezése a toll menüjében';
	@override String get defaultTemplateTitle => 'Alapértelmezett sablon';
	@override String get defaultTemplateSubtitle => 'Automatikus papírminta új jegyzetfüzetekhez';
	@override String get patternNone => 'Üres';
	@override String get patternLined => 'Vonalas';
	@override String get patternGrid => 'Kockás';
	@override String get patternDots => 'Pontozott';
	@override String get lineSpacingTitle => 'Sortávolság';
	@override String get lineSpacingSubtitle => 'Alapértelmezett távolság új jegyzetfüzetekhez';
	@override String get customizeToolbarTitle => 'Eszköztár testreszabása';
	@override String get customizeToolbarSubtitle => 'Másodlagos eszközök megjelenítése vagy elrejtése (toll, kiemelő, radír, lasszó, visszavonás/ismét mindig aktív marad)';
	@override String get toolPencil => 'Grafitceruza';
	@override String get toolLaser => 'Lézermutató';
	@override String get toolPhoto => 'Kép beszúrása';
	@override String get toolText => 'Szöveg';
	@override String get toolFullscreen => 'Teljes képernyő';
	@override String get paperColorTitle => 'Alapértelmezett papírszín';
	@override String get paperColorSubtitle => 'Háttérárnyalat új jegyzetfüzetekhez';
	@override String get paperColorWhite => 'Fehér';
	@override String get paperColorCream => 'Krém';
	@override String get paperColorWarmYellow => 'Jegyzet tömb sárga';
	@override String get paperColorSoftGray => 'Lágy szürke';
	@override String get paperColorIceBlue => 'Jégkék';
	@override String get patternIntensityTitle => 'Mintavonalak kontrasztja';
	@override String get patternIntensitySubtitle => 'A háttérvonalak és -pontok láthatósága';
	@override String get intensitySoft => 'Lágy';
	@override String get intensityNormal => 'Normál';
	@override String get intensityBold => 'Erős';
	@override String get lineThicknessTitle => 'Alapértelmezett vonalvastagság';
	@override String get receiveBetaUpdatesTitle => 'Béta verziók fogadása (Fejlesztőknek)';
	@override String get receiveBetaUpdatesSubtitle => 'Lehetővé teszi az előzetes tesztverziók letöltését a stabil kiadás előtt';
	@override String get checkForUpdatesTitle => 'Frissítések keresése';
	@override String checkForUpdatesSubtitle({required Object version, required Object channel}) => 'Verzió: v${version} • Csatorna: ${channel}';
	@override String get updateChannelStable => 'Stabil';
	@override String get updateChannelBeta => 'Béta';
	@override String get checkingForUpdates => 'Frissítések keresése...';
	@override String upToDate({required Object version}) => 'Már a legújabb verziót használod (v${version})';
	@override String get updateCheckError => 'Nem sikerült ellenőrizni a frissítéseket. Ellenőrizd az internetkapcsolatot.';
	@override String get updateAvailableTitle => 'Frissítés érhető el';
	@override String updateSizeLabel({required Object size}) => 'Méret: ${size} MB';
	@override String get updateDownloadAndInstall => 'Letöltés és telepítés';
	@override String get updateDownloading => 'Frissítés letöltése...';
	@override String updateDownloadProgress({required Object downloaded, required Object total, required Object percent}) => '${downloaded} / ${total} MB (${percent}%)';
	@override String get updateDownloadCancelled => 'Letöltés megszakítva';
	@override String updateDownloadError({required Object error}) => 'Sikertelen letöltés: ${error}';
	@override String get updatePermissionNeeded => 'Engedélyezd az „Engedélyezés ebből a forrásból” opciót az Android beállításokban, majd koppints újra a Telepítésre.';
	@override String get updateOpenSettings => 'Beállítások megnyitása';
	@override String get updateInstallNow => 'Telepítés';
	@override String get updateCancel => 'Mégse';
	@override String get updateClose => 'Bezárás';
	@override String get updateLater => 'Később';
	@override String get notifyUpdatesTitle => 'Értesítés új frissítésekről';
	@override String get notifyUpdatesSubtitle => 'Rendszeres ellenőrzés a háttérben és értesítés, ha új verzió érhető el';
	@override String get updateMissingBetaApkWarning => 'Figyelem: ez a kiadás nem tartalmaz Béta APK-t. A Stabil verzió telepítése eltávolítja a Kísérleti részt, amíg újra nem telepítesz egy Béta verziót.';
	@override String get lenovoStylusButtonTitle => 'Lenovo Tab Pen Plus gomb';
	@override String get lenovoStylusButtonSubtitle => 'Tartsd nyomva az ideiglenes radírhoz, dupla kattintás a lasszóhoz';
	@override String get fingerTapDragLassoTitle => 'Ujj-lasszó gesztus: koppintás + húzás';
	@override String get fingerTapDragLassoSubtitle => 'Koppints egyszer, majd koppints és húzd egy ujjal az azonnali lasszóhoz';
	@override String get canonicalArrowMoldTitle => 'Automatikus nyílsablon';
	@override String get canonicalArrowMoldSubtitle => 'A szár és a hegy összekapcsolásakor a fejet szabványos szimmetrikus nyílhegyre cseréli. Kikapcsolva: megőrzi a rajzolt „<” pontos méretét és szögét';
	@override String get squareLineCapsTitle => 'Szögletes végek vonalakon és alakzatokon';
	@override String get squareLineCapsSubtitle => 'Éles, 90°-os szögletes végek és sarkok használata új vonalaknál, alakzatoknál és táblázatoknál';
	@override String get laserFadeTitle => 'Lézer megjelenítési ideje';
	@override String get laserFadeSubtitle => 'Mennyi ideig marad a lézervonal, mielőtt eltűnni kezdene';
	@override String get recolorPenAutoOpenColorBarTitle => 'Színek automatikus megnyitása az átszínező ecsetnél';
	@override String get recolorPenAutoOpenColorBarSubtitle => 'Kikapcsolva a paletta megnyitása nélkül aktiválja az ecsetet, a színt pedig a színgombbal választhatod ki';
	@override String get whiteboardScreenConstantInkTitle => 'Adaptív tintaméret a végtelen táblán';
	@override String get whiteboardScreenConstantInkSubtitle => 'Az új vonások látható vastagságát állandóan tartja a képernyőn a nagyítástól függetlenül';
}

// Path: evoru.patterns
class _Translations$evoru$patterns$hu extends Translations$evoru$patterns$en {
	_Translations$evoru$patterns$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get graph => 'Mérnöki rács';
	@override String get isometric => 'Izometrikus';
	@override String get twoColumns => 'Két oszlop';
	@override String get checklist => 'Ellenőrzőlista';
	@override String get planner => 'Heti tervező';
}

// Path: evoru.shapes
class _Translations$evoru$shapes$hu extends Translations$evoru$shapes$en {
	_Translations$evoru$shapes$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get line => 'Vonal';
	@override String get arrow => 'Nyíl';
	@override String get rectangle => 'Téglalap';
	@override String get circle => 'Kör';
	@override String get triangle => 'Háromszög';
	@override String get rhombus => 'Rombusz';
}

// Path: evoru.editor
class _Translations$evoru$editor$hu extends Translations$evoru$editor$en {
	_Translations$evoru$editor$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get loadingNote => 'Jegyzet betöltése...';
	@override String get tableChip => 'Táblázat';
	@override String get insertTableTitle => 'Táblázat beszúrása';
	@override String get rowsLabel => 'Sorok:';
	@override String get columnsLabel => 'Oszlopok:';
	@override String get insertButton => 'Beszúrás';
	@override String get eraserStroke => 'Vonás';
	@override String get eraserPrecise => 'Pontos';
	@override String get resizeTooltip => 'Átméretezés';
	@override String get hideToolbarTooltip => 'Eszköztár elrejtése';
	@override String get showToolbarLabel => 'Eszközök';
	@override String get autoShapeOnLiftTooltip => 'Automatikus alakzatok felemeléskor';
	@override String get recolorPenTooltip => 'Tinta átszínezése';
	@override String get recolorPenSize => 'Hegyméret';
	@override String get selectModeLasso => 'Szabad lasszó';
	@override String get selectModeRectangle => 'Téglalap kijelölés';
}

// Path: evoru.whiteboard
class _Translations$evoru$whiteboard$hu extends Translations$evoru$whiteboard$en {
	_Translations$evoru$whiteboard$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get modeInfinite => 'Végtelen';
	@override String get modeA4 => 'A4-es lap';
	@override String get resetCenterTooltip => 'Vissza a középpontba';
	@override String get clearBoardTitle => 'Tábla törlése';
	@override String get clearBoardConfirm => 'Biztosan törölni szeretnéd az összes vonást a végtelen tábláról?';
	@override String get clearBoardConfirmA4 => 'Biztosan törölni szeretnéd az A4-es lap teljes tartalmát?';
	@override String get clearBoardAction => 'Törlés';
	@override String get saveAsNoteTitle => 'Mentés jegyzetként';
	@override String get nothingToSave => 'Nincs mit menteni';
	@override String get noteNameLabel => 'Jegyzet neve';
	@override String get clearAfterSave => 'Tábla törlése mentés után';
	@override String get saveAction => 'Mentés';
	@override String savedAsSnack({required Object name}) => 'Mentve mint "${name}"';
	@override String get defaultNotePrefix => 'Tábla';
}

// Path: evoru.exportPdf
class _Translations$evoru$exportPdf$hu extends Translations$evoru$exportPdf$en {
	_Translations$evoru$exportPdf$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Exportálás PDF-be';
	@override String get titleImages => 'Exportálás képekként';
	@override String pageCount({required Object n}) => 'Ez a dokumentum ${n} oldalas.';
	@override String get mergeAllInOnePdf => 'Összes oldal egyesítése egy PDF-be';
	@override String get mergeSelectedInOnePdf => 'Kijelölt oldalak egyesítése egy PDF-be';
	@override String get fileNameLabel => 'Fájlnév';
	@override String get selectPagesHint => 'Koppints az exportálni kívánt oldalakra:';
	@override String get pagesHint => 'Oldalak (pl. 1, 3, 5-8)';
	@override String currentPageOnly({required Object n}) => 'Csak a(z) ${n}. oldal';
	@override String get exportButton => 'Exportálás';
}

// Path: evoru.cover
class _Translations$evoru$cover$hu extends Translations$evoru$cover$en {
	_Translations$evoru$cover$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Borító testreszabása';
	@override String get colorLabel => 'Borító színe:';
	@override String get pickPhoto => 'Fotó választása';
	@override String get removePhoto => 'Fotó eltávolítása';
	@override String get closeButton => 'Bezárás';
	@override String get notebookBadge => 'FÜZET';
}

// Path: evoru.penTuning
class _Translations$evoru$penTuning$hu extends Translations$evoru$penTuning$en {
	_Translations$evoru$penTuning$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get title => 'Vonásbeállítások';
	@override String get stabilization => 'Stabilizálás';
	@override String get pressureSensitivity => 'Nyomásérzékenység';
	@override String get taper => 'Elvékonyodó végek';
	@override String get reset => 'Visszaállítás';
}

// Path: sentry.consent.description
class _Translations$sentry$consent$description$hu extends Translations$sentry$consent$description$en {
	_Translations$sentry$consent$description$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get question => 'Szeretné automatikusan jelenteni a váratlan hibákat? Ez segít a problémák gyorsabb azonosításában és javításában.';
	@override String get scope => 'A jelentések tartalmazhatnak információkat a hibáról és az eszközéről. Minden tőlem telhetőt megtettem a személyes adatok kiszűrésére, de előfordulhat, hogy néhány mégis megmarad.';
	@override String get currentlyOff => 'Ha hozzájárul, a hibajelentés az alkalmazás újraindítása után engedélyezve lesz.';
	@override String get currentlyOn => 'Ha visszavonja a hozzájárulást, kérjük, indítsa újra az alkalmazást a hibajelentés kikapcsolásához.';
	@override TextSpan learnMoreInPrivacyPolicy({required InlineSpanBuilder link}) => TextSpan(children: [
		const TextSpan(text: 'További részletek az '),
		link('adatvédelmi szabályzatban'),
		const TextSpan(text: ' (angolul).'),
	]);
}

// Path: sentry.consent.answers
class _Translations$sentry$consent$answers$hu extends Translations$sentry$consent$answers$en {
	_Translations$sentry$consent$answers$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get yes => 'Igen';
	@override String get no => 'Nem';
	@override String get later => 'Kérdezz meg később';
}

// Path: settings.prefDescriptions.hideFingerDrawing
class _Translations$settings$prefDescriptions$hideFingerDrawing$hu extends Translations$settings$prefDescriptions$hideFingerDrawing$en {
	_Translations$settings$prefDescriptions$hideFingerDrawing$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get shown => 'Elkerüli a véletlen átkapcsolást';
	@override String get fixedOn => 'Az ujjal rajzolás mindig engedélyezett';
	@override String get fixedOff => 'Az ujjal rajzolás soha nem engedélyezett';
}

// Path: settings.prefDescriptions.sentry
class _Translations$settings$prefDescriptions$sentry$hu extends Translations$settings$prefDescriptions$sentry$en {
	_Translations$settings$prefDescriptions$sentry$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get active => 'Aktív';
	@override String get inactive => 'Inaktív';
	@override String get activeUntilRestart => 'Aktív az alkalmazás újraindításáig';
	@override String get inactiveUntilRestart => 'Inaktív az alkalmazás újraindításáig';
}

// Path: login.ncLoginStep.loginFlow
class _Translations$login$ncLoginStep$loginFlow$hu extends Translations$login$ncLoginStep$loginFlow$en {
	_Translations$login$ncLoginStep$loginFlow$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get pleaseAuthorize => 'Kérjük, engedélyezze a Saber számára a Nextcloud-fiókjához való hozzáférést';
	@override String get followPrompts => 'Kérjük, kövesse a Nextcloud felületén megjelenő utasításokat';
	@override String get browserDidntOpen => 'Nem nyílt meg a bejelentkezési oldal? Kattintson ide';
}

// Path: login.encLoginStep.encFaq.0
class _Translations$login$encLoginStep$encFaq$0$hu extends Translations$login$encLoginStep$encFaq$0$en {
	_Translations$login$encLoginStep$encFaq$0$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get q => 'Mi az a titkosítási jelszó? Miért van szükség két jelszóra?';
	@override String get a => 'A Nextcloud jelszó a felhőhöz való hozzáféréshez szükséges. A titkosítási jelszó már azelőtt „összekeveri” az adatait, hogy azok a felhőbe kerülnének.\nMég ha valaki hozzá is fér a Nextcloud-fiókjához, a jegyzetei továbbra is biztonságban maradnak, mivel külön titkosítási jelszó védi őket. Ez egy második védelmi réteget biztosít az adatai számára.\nA szerveren senki sem férhet hozzá a jegyzeteihez a titkosítási jelszó nélkül, de ez azt is jelenti, hogy ha elfelejti a titkosítási jelszavát, elveszíti a hozzáférést az adataihoz.';
}

// Path: login.encLoginStep.encFaq.1
class _Translations$login$encLoginStep$encFaq$1$hu extends Translations$login$encLoginStep$encFaq$1$en {
	_Translations$login$encLoginStep$encFaq$1$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get q => 'Még nem állítottam be titkosítási jelszót. Hol szerezhetem meg?';
	@override String get a => 'Válasszon egy új titkosítási jelszót, és adja meg fent.\nA Saber automatikusan létrehozza a titkosítási kulcsokat ebből a jelszóból.';
}

// Path: login.encLoginStep.encFaq.2
class _Translations$login$encLoginStep$encFaq$2$hu extends Translations$login$encLoginStep$encFaq$2$en {
	_Translations$login$encLoginStep$encFaq$2$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get q => 'Használhatom ugyanazt a jelszót, mint a Nextcloud-fiókomhoz?';
	@override String get a => 'Igen, de fontos figyelembe venni, hogy így a szerver adminisztrátora vagy más személy könnyebben hozzáférhet a jegyzeteihez, ha hozzájut a Nextcloud-fiókjához.';
}

// Path: editor.menu.boxFits
class _Translations$editor$menu$boxFits$hu extends Translations$editor$menu$boxFits$en {
	_Translations$editor$menu$boxFits$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get fill => 'Nyújtás';
	@override String get cover => 'Kitöltés';
	@override String get contain => 'Igazítás';
}

// Path: editor.menu.bgPatterns
class _Translations$editor$menu$bgPatterns$hu extends Translations$editor$menu$bgPatterns$en {
	_Translations$editor$menu$bgPatterns$hu._(TranslationsHu root) : this._root = root, super.internal(root);

	final TranslationsHu _root; // ignore: unused_field

	// Translations
	@override String get none => 'Üres';
	@override String get college => 'Margós vonalazás';
	@override String get collegeRtl => 'Margós vonalazás (fordított)';
	@override String get lined => 'Vonalas';
	@override String get grid => 'Kockás';
	@override String get dots => 'Pontozott';
	@override String get staffs => 'Ötvonalas kottavonal';
	@override String get tablature => 'Tabulatúra';
	@override String get cornell => 'Cornell';
}
