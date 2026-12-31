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
class TranslationsSl extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsSl({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.sl,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver);

	/// Metadata for the translations of <sl>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final TranslationsSl _root = this; // ignore: unused_field

	@override 
	TranslationsSl $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsSl(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$common$sl common = _Translations$common$sl._(_root);
	@override late final _Translations$home$sl home = _Translations$home$sl._(_root);
	@override late final _Translations$sentry$sl sentry = _Translations$sentry$sl._(_root);
	@override late final _Translations$settings$sl settings = _Translations$settings$sl._(_root);
	@override late final _Translations$logs$sl logs = _Translations$logs$sl._(_root);
	@override late final _Translations$login$sl login = _Translations$login$sl._(_root);
	@override late final _Translations$profile$sl profile = _Translations$profile$sl._(_root);
	@override late final _Translations$appInfo$sl appInfo = _Translations$appInfo$sl._(_root);
	@override late final _Translations$update$sl update = _Translations$update$sl._(_root);
	@override late final _Translations$editor$sl editor = _Translations$editor$sl._(_root);
	@override late final _Translations$evoru$sl evoru = _Translations$evoru$sl._(_root);
}

// Path: common
class _Translations$common$sl extends Translations$common$en {
	_Translations$common$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get done => 'Končano';
	@override String get continueBtn => 'Nadaljuj';
	@override String get cancel => 'Prekliči';
}

// Path: home
class _Translations$home$sl extends Translations$home$en {
	_Translations$home$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override late final _Translations$home$tabs$sl tabs = _Translations$home$tabs$sl._(_root);
	@override late final _Translations$home$titles$sl titles = _Translations$home$titles$sl._(_root);
	@override late final _Translations$home$tooltips$sl tooltips = _Translations$home$tooltips$sl._(_root);
	@override late final _Translations$home$create$sl create = _Translations$home$create$sl._(_root);
	@override String get welcome => 'Dobrodošli v Evoru';
	@override String get invalidFormat => 'Izbrana datoteka ni podprta. Prosim, izberi datoteko sbn, sbn2, sba ali pdf.';
	@override String get noFiles => 'Ni najdenih datotek';
	@override String get noPreviewAvailable => 'Predogled ni na voljo';
	@override String get createNewNote => 'Dotakni se gumba + za ustvarjanje novega zapiska';
	@override String get backFolder => 'Pojdi nazaj v prejšnjo mapo';
	@override late final _Translations$home$newFolder$sl newFolder = _Translations$home$newFolder$sl._(_root);
	@override late final _Translations$home$renameNote$sl renameNote = _Translations$home$renameNote$sl._(_root);
	@override late final _Translations$home$moveNote$sl moveNote = _Translations$home$moveNote$sl._(_root);
	@override String get deleteNote => 'Izbriši zapisek';
	@override late final _Translations$home$deleteNoteDialog$sl deleteNoteDialog = _Translations$home$deleteNoteDialog$sl._(_root);
	@override late final _Translations$home$renameFolder$sl renameFolder = _Translations$home$renameFolder$sl._(_root);
	@override late final _Translations$home$deleteFolder$sl deleteFolder = _Translations$home$deleteFolder$sl._(_root);
	@override late final _Translations$home$sort$sl sort = _Translations$home$sort$sl._(_root);
	@override late final _Translations$home$layout$sl layout = _Translations$home$layout$sl._(_root);
}

// Path: sentry
class _Translations$sentry$sl extends Translations$sentry$en {
	_Translations$sentry$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override late final _Translations$sentry$consent$sl consent = _Translations$sentry$consent$sl._(_root);
}

// Path: settings
class _Translations$settings$sl extends Translations$settings$en {
	_Translations$settings$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override late final _Translations$settings$prefCategories$sl prefCategories = _Translations$settings$prefCategories$sl._(_root);
	@override late final _Translations$settings$prefLabels$sl prefLabels = _Translations$settings$prefLabels$sl._(_root);
	@override late final _Translations$settings$prefDescriptions$sl prefDescriptions = _Translations$settings$prefDescriptions$sl._(_root);
	@override late final _Translations$settings$themeModes$sl themeModes = _Translations$settings$themeModes$sl._(_root);
	@override late final _Translations$settings$layoutSizes$sl layoutSizes = _Translations$settings$layoutSizes$sl._(_root);
	@override late final _Translations$settings$accentColorPicker$sl accentColorPicker = _Translations$settings$accentColorPicker$sl._(_root);
	@override String get systemLanguage => 'Samodejno';
	@override List<String> get axisDirections => [
		'Zgoraj',
		'Desno',
		'Spodaj',
		'Levo',
	];
	@override late final _Translations$settings$reset$sl reset = _Translations$settings$reset$sl._(_root);
	@override String get resyncEverything => 'Ponovno sinhroniziraj vse';
	@override String get openDataDir => 'Odpri mapo Evoru';
	@override late final _Translations$settings$customDataDir$sl customDataDir = _Translations$settings$customDataDir$sl._(_root);
	@override String get autosaveDisabled => 'Nikoli';
	@override String get shapeRecognitionDisabled => 'Nikoli';
}

// Path: logs
class _Translations$logs$sl extends Translations$logs$en {
	_Translations$logs$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get logs => 'Dnevniki';
	@override String get viewLogs => 'Prikaži dnevnike';
	@override String get debuggingInfo => 'Dnevniki vsebujejo informacije, uporabne za odpravljanje težav in razvoj';
	@override String get noLogs => 'Tukaj ni dnevnikov!';
	@override String get useTheApp => 'Dnevniki se bodo pojavili tukaj, ko boš uporabljal aplikacijo';
}

// Path: login
class _Translations$login$sl extends Translations$login$en {
	_Translations$login$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Prijava';
	@override late final _Translations$login$form$sl form = _Translations$login$form$sl._(_root);
	@override TextSpan signup({required InlineSpanBuilder linkToSignup}) => TextSpan(children: [
		const TextSpan(text: 'Še nimaš računa? '),
		linkToSignup('Prijavi se zdaj'),
		const TextSpan(text: '!'),
	]);
	@override TextSpan notYou({required InlineSpanBuilder undoLogin}) => TextSpan(children: [
		const TextSpan(text: 'Nisi ti? '),
		undoLogin('Izberi drug račun'),
		const TextSpan(text: '.'),
	]);
	@override late final _Translations$login$status$sl status = _Translations$login$status$sl._(_root);
	@override late final _Translations$login$ncLoginStep$sl ncLoginStep = _Translations$login$ncLoginStep$sl._(_root);
	@override late final _Translations$login$encLoginStep$sl encLoginStep = _Translations$login$encLoginStep$sl._(_root);
}

// Path: profile
class _Translations$profile$sl extends Translations$profile$en {
	_Translations$profile$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Moj profil';
	@override String get logout => 'Odjavi se';
	@override String quotaUsage({required Object used, required Object total, required Object percent}) => 'Uporabljaš ${used} od ${total} (${percent}%)';
	@override String get connectedTo => 'Povezan z';
	@override late final _Translations$profile$quickLinks$sl quickLinks = _Translations$profile$quickLinks$sl._(_root);
	@override String get faqTitle => 'Pogosta vprašanja';
	@override List<dynamic> get faq => [
		_Translations$profile$faq$0$sl._(_root),
		_Translations$profile$faq$1$sl._(_root),
		_Translations$profile$faq$2$sl._(_root),
		_Translations$profile$faq$3$sl._(_root),
	];
	@override String quotaUsageUncapped({required Object used}) => 'Uporabljate ${used}';
}

// Path: appInfo
class _Translations$appInfo$sl extends Translations$appInfo$en {
	_Translations$appInfo$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String licenseNotice({required Object buildYear}) => 'Saber  Avtorske pravice © 2022-${buildYear}  Adil Hanney\nTa program je brez kakršnegakoli jamstva. To je prosta programska oprema in vabljeni ste, da jo razširjate pod določenimi pogoji.';
	@override String get debug => 'RAZROŠČEVANJE';
	@override String get sponsorButton => 'Dotakni se tukaj, da me sponzoriraš ali kupiš več prostora za shranjevanje';
	@override String get licenseButton => 'Dotakni se tukaj za več informacij o licenci';
	@override String get privacyPolicyButton => 'Dotakni se tukaj za ogled politike zasebnosti';
}

// Path: update
class _Translations$update$sl extends Translations$update$en {
	_Translations$update$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get updateAvailable => 'Posodobitev na voljo';
	@override String get updateAvailableDescription => 'Na voljo je nova različica aplikacije:';
	@override String get update => 'Posodobi';
	@override String get downloadNotAvailableYet => 'Prenos za tvojo platformo še ni na voljo. Prosim, preveri kmalu.';
}

// Path: editor
class _Translations$editor$sl extends Translations$editor$en {
	_Translations$editor$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override late final _Translations$editor$toolbar$sl toolbar = _Translations$editor$toolbar$sl._(_root);
	@override late final _Translations$editor$pens$sl pens = _Translations$editor$pens$sl._(_root);
	@override late final _Translations$editor$penOptions$sl penOptions = _Translations$editor$penOptions$sl._(_root);
	@override late final _Translations$editor$colors$sl colors = _Translations$editor$colors$sl._(_root);
	@override late final _Translations$editor$imageOptions$sl imageOptions = _Translations$editor$imageOptions$sl._(_root);
	@override late final _Translations$editor$selectionBar$sl selectionBar = _Translations$editor$selectionBar$sl._(_root);
	@override late final _Translations$editor$menu$sl menu = _Translations$editor$menu$sl._(_root);
	@override late final _Translations$editor$photoPdfError$sl photoPdfError = _Translations$editor$photoPdfError$sl._(_root);
	@override late final _Translations$editor$readOnlyBanner$sl readOnlyBanner = _Translations$editor$readOnlyBanner$sl._(_root);
	@override late final _Translations$editor$versionTooNew$sl versionTooNew = _Translations$editor$versionTooNew$sl._(_root);
	@override late final _Translations$editor$quill$sl quill = _Translations$editor$quill$sl._(_root);
	@override late final _Translations$editor$hud$sl hud = _Translations$editor$hud$sl._(_root);
	@override String get pages => 'Strani';
	@override String get untitled => 'Neimenovano';
	@override String get needsToSaveBeforeExiting => 'Shranjevanje sprememb… Urejevalnik lahko varno zapustiš, ko bo končano';
}

// Path: evoru
class _Translations$evoru$sl extends Translations$evoru$en {
	_Translations$evoru$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get basedOnSaber => 'Temelji na Saber (GPLv3)';
	@override late final _Translations$evoru$tutorial$sl tutorial = _Translations$evoru$tutorial$sl._(_root);
	@override late final _Translations$evoru$notebook$sl notebook = _Translations$evoru$notebook$sl._(_root);
	@override late final _Translations$evoru$trash$sl trash = _Translations$evoru$trash$sl._(_root);
	@override late final _Translations$evoru$drive$sl drive = _Translations$evoru$drive$sl._(_root);
	@override late final _Translations$evoru$settings$sl settings = _Translations$evoru$settings$sl._(_root);
	@override late final _Translations$evoru$patterns$sl patterns = _Translations$evoru$patterns$sl._(_root);
	@override late final _Translations$evoru$shapes$sl shapes = _Translations$evoru$shapes$sl._(_root);
	@override late final _Translations$evoru$editor$sl editor = _Translations$evoru$editor$sl._(_root);
	@override late final _Translations$evoru$whiteboard$sl whiteboard = _Translations$evoru$whiteboard$sl._(_root);
	@override late final _Translations$evoru$exportPdf$sl exportPdf = _Translations$evoru$exportPdf$sl._(_root);
	@override late final _Translations$evoru$cover$sl cover = _Translations$evoru$cover$sl._(_root);
	@override late final _Translations$evoru$penTuning$sl penTuning = _Translations$evoru$penTuning$sl._(_root);
}

// Path: home.tabs
class _Translations$home$tabs$sl extends Translations$home$tabs$en {
	_Translations$home$tabs$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get home => 'Domov';
	@override String get browse => 'Brskaj';
	@override String get whiteboard => 'Tabla';
	@override String get trash => 'Koš';
	@override String get settings => 'Nastavitve';
}

// Path: home.titles
class _Translations$home$titles$sl extends Translations$home$titles$en {
	_Translations$home$titles$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get home => 'Nedavni zapiski';
	@override String get browse => 'Brskaj';
	@override String get whiteboard => 'Tabla';
	@override String get settings => 'Nastavitve';
}

// Path: home.tooltips
class _Translations$home$tooltips$sl extends Translations$home$tooltips$en {
	_Translations$home$tooltips$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'Nov zapisek';
	@override String get showUpdateDialog => 'Prikaži pogovorno okno za posodobitev';
	@override String get exportNote => 'Izvozi zapisek';
}

// Path: home.create
class _Translations$home$create$sl extends Translations$home$create$en {
	_Translations$home$create$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'Nov zapisek';
	@override String get importNote => 'Uvozi zapisek';
}

// Path: home.newFolder
class _Translations$home$newFolder$sl extends Translations$home$newFolder$en {
	_Translations$home$newFolder$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get newFolder => 'Nova mapa';
	@override String get folderName => 'Ime mape';
	@override String get create => 'Ustvari';
	@override String get folderNameEmpty => 'Ime mape ne sme biti prazno';
	@override String get folderNameContainsSlash => 'Ime mape ne sme vsebovati poševnice';
	@override String get folderNameExists => 'Mapa že obstaja';
}

// Path: home.renameNote
class _Translations$home$renameNote$sl extends Translations$home$renameNote$en {
	_Translations$home$renameNote$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get renameNote => 'Preimenuj zapisek';
	@override String get noteName => 'Ime zapiska';
	@override String get rename => 'Preimenuj';
	@override String get noteNameEmpty => 'Ime zapiska ne sme biti prazno';
	@override String get noteNameExists => 'Zapisek s tem imenom že obstaja';
	@override String get noteNameForbiddenCharacters => 'Ime zapiska vsebuje prepovedane znake';
	@override String get noteNameReserved => 'Ime zapiska je rezervirano';
}

// Path: home.moveNote
class _Translations$home$moveNote$sl extends Translations$home$moveNote$en {
	_Translations$home$moveNote$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get moveNote => 'Premakni zapisek';
	@override String moveNotes({required Object n}) => 'Premakni ${n} zapiskov';
	@override String moveName({required Object f}) => 'Premakni ${f}';
	@override String get move => 'Premakni';
	@override String renamedTo({required Object newName}) => 'Zapisek bo preimenovan v ${newName}';
	@override String get multipleRenamedTo => 'Naslednji zapiski bodo preimenovani:';
	@override String numberRenamedTo({required Object n}) => '${n} zapiskov bo preimenovanih, da bi se izognili sporom';
}

// Path: home.deleteNoteDialog
class _Translations$home$deleteNoteDialog$sl extends Translations$home$deleteNoteDialog$en {
	_Translations$home$deleteNoteDialog$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String confirmDelete({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('sl'))(n,
		one: 'Trajeno izbrana opomba trajno izbrišite?',
		other: 'Trajeno se izbrana zapise?',
	);
	@override String deleteNotes({required Object n}) => 'Odstrani ${n} zapise';
	@override String deleteName({required Object f}) => 'Izbriši ${f}';
	@override String get delete => 'Odstrani';
}

// Path: home.renameFolder
class _Translations$home$renameFolder$sl extends Translations$home$renameFolder$en {
	_Translations$home$renameFolder$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get renameFolder => 'Preimenuj mapo';
	@override String get folderName => 'Ime mape';
	@override String get rename => 'Preimenuj';
	@override String get folderNameEmpty => 'Ime mape ne sme biti prazno';
	@override String get folderNameContainsSlash => 'Ime mape ne sme vsebovati poševnice';
	@override String get folderNameExists => 'Mapa s tem imenom že obstaja';
}

// Path: home.deleteFolder
class _Translations$home$deleteFolder$sl extends Translations$home$deleteFolder$en {
	_Translations$home$deleteFolder$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get deleteFolder => 'Izbriši mapo';
	@override String deleteName({required Object f}) => 'Izbriši ${f}';
	@override String get delete => 'Izbriši';
	@override String get alsoDeleteContents => 'Izbriši tudi vse zapiske v tej mapi';
}

// Path: home.sort
class _Translations$home$sort$sl extends Translations$home$sort$en {
	_Translations$home$sort$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get sortBy => 'Razvrsti po';
	@override String get nameAToZ => 'Ime (A-Ž)';
	@override String get nameZToA => 'Ime (od A do Z)';
	@override String get lastModifiedNewToOld => 'Uredite (Najnovejše prvé)';
	@override String get lastModifiedOldToNew => 'Uredite (Najstarejši prvý)';
}

// Path: home.layout
class _Translations$home$layout$sl extends Translations$home$layout$en {
	_Translations$home$layout$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get layout => 'Razpoložba';
	@override String get masonryGrid => 'Mrežni sistem z mozaikom';
	@override String get simpleGrid => 'Preprosta mreža';
}

// Path: sentry.consent
class _Translations$sentry$consent$sl extends Translations$sentry$consent$en {
	_Translations$sentry$consent$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ali želiš pomagati izboljšati Saber?';
	@override late final _Translations$sentry$consent$description$sl description = _Translations$sentry$consent$description$sl._(_root);
	@override late final _Translations$sentry$consent$answers$sl answers = _Translations$sentry$consent$answers$sl._(_root);
}

// Path: settings.prefCategories
class _Translations$settings$prefCategories$sl extends Translations$settings$prefCategories$en {
	_Translations$settings$prefCategories$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get general => 'Splošno';
	@override String get writing => 'Pisanje';
	@override String get editor => 'Urejevalnik';
	@override String get performance => 'Zmogljivost';
	@override String get advanced => 'Napredno';
}

// Path: settings.prefLabels
class _Translations$settings$prefLabels$sl extends Translations$settings$prefLabels$en {
	_Translations$settings$prefLabels$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get locale => 'Jezik';
	@override String get appTheme => 'Tema aplikacije';
	@override String get platform => 'Vrsta teme';
	@override String get layoutSize => 'Vrsta postavitve';
	@override String get customAccentColor => 'Barva poudarka po meri';
	@override String get hyperlegibleFont => 'Pisava Atkinson Hyperlegible';
	@override String get shouldCheckForUpdates => 'Preveri posodobitve za Evoru';
	@override String get shouldAlwaysAlertForUpdates => 'Hitrejše posodobitve';
	@override String get allowInsecureConnections => 'Dovoli nezavarovane povezave';
	@override String get editorToolbarAlignment => 'Položaj orodne vrstice';
	@override String get editorToolbarShowInFullscreen => 'Pokaži orodno vrstico v celozaslonskem načinu';
	@override String get editorAutoInvert => 'Obrni zapiske v temnem načinu';
	@override String get preferGreyscale => 'Raje uporabi sivinske barve';
	@override String get maxImageSize => 'Največja velikost slike';
	@override String get autoClearWhiteboardOnExit => 'Samodejno počisti tablo';
	@override String get disableEraserAfterUse => 'Samodejno onemogoči radirko';
	@override String get hideFingerDrawingToggle => 'Skrij preklop risanja s prstom';
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'Samodejno onemogoči risanje s prstom';
	@override String get editorPromptRename => 'Pozovi za preimenovanje novih zapiskov';
	@override String get recentColorsDontSavePresets => 'Ne shranjuj prednastavljenih barv v nedavne barve';
	@override String get recentColorsLength => 'Koliko nedavnih barv shraniti';
	@override String get printPageIndicators => 'Tiskaj kazalnike strani';
	@override String get autosave => 'Samodejno shranjevanje';
	@override String get shapeRecognitionDelay => 'Zakasnitev prepoznave oblik';
	@override String get autoStraightenLines => 'Samodejno poravnaj črte';
	@override String get customDataDir => 'Mapa Evoru po meri';
	@override String get sentry => 'Poročanje o napakah';
}

// Path: settings.prefDescriptions
class _Translations$settings$prefDescriptions$sl extends Translations$settings$prefDescriptions$en {
	_Translations$settings$prefDescriptions$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get hyperlegibleFont => 'Poveča čitljivost za uporabnike s slabšim vidom';
	@override String get allowInsecureConnections => '(Ni priporočljivo) Dovoli Saberju povezovanje s strežniki s samopodpisanimi/nezaupanja vrednimi potrdili';
	@override String get preferGreyscale => 'Za zaslone e-ink';
	@override String get autoClearWhiteboardOnExit => 'Počisti tablo, ko zapustiš aplikacijo';
	@override String get disableEraserAfterUse => 'Po uporabi radirke samodejno preklopi nazaj na pero';
	@override String get maxImageSize => 'Večje slike bodo stisnjene';
	@override late final _Translations$settings$prefDescriptions$hideFingerDrawing$sl hideFingerDrawing = _Translations$settings$prefDescriptions$hideFingerDrawing$sl._(_root);
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'Izklopi risanje s prstom, ko je zaznano pisalo';
	@override String get editorPromptRename => 'Zapiske lahko vedno preimenuješ pozneje';
	@override String get printPageIndicators => 'Prikaži kazalnike strani pri izvozu';
	@override String get autosave => 'Samodejno shrani po kratkem zamiku ali nikoli';
	@override String get shapeRecognitionDelay => 'Kako pogosto posodobiti predogled oblike';
	@override String get autoStraightenLines => 'Poravna dolge črte brez uporabe pisala za oblike';
	@override String get shouldAlwaysAlertForUpdates => 'Obvesti me o posodobitvah takoj, ko so na voljo';
	@override late final _Translations$settings$prefDescriptions$sentry$sl sentry = _Translations$settings$prefDescriptions$sentry$sl._(_root);
}

// Path: settings.themeModes
class _Translations$settings$themeModes$sl extends Translations$settings$themeModes$en {
	_Translations$settings$themeModes$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get system => 'Sistem';
	@override String get light => 'Svetla';
	@override String get dark => 'Temna';
}

// Path: settings.layoutSizes
class _Translations$settings$layoutSizes$sl extends Translations$settings$layoutSizes$en {
	_Translations$settings$layoutSizes$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get auto => 'Samodejno';
	@override String get phone => 'Telefon';
	@override String get tablet => 'Tablica';
}

// Path: settings.accentColorPicker
class _Translations$settings$accentColorPicker$sl extends Translations$settings$accentColorPicker$en {
	_Translations$settings$accentColorPicker$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get pickAColor => 'Izberi barvo';
}

// Path: settings.reset
class _Translations$settings$reset$sl extends Translations$settings$reset$en {
	_Translations$settings$reset$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ponastavi to nastavitev?';
	@override String get button => 'Ponastavi';
}

// Path: settings.customDataDir
class _Translations$settings$customDataDir$sl extends Translations$settings$customDataDir$en {
	_Translations$settings$customDataDir$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get cancel => 'Prekliči';
	@override String get select => 'Izberi';
	@override String get mustBeEmpty => 'Izbrana mapa mora biti prazna';
	@override String get mustBeDoneSyncing => 'Prepričaj se, da je sinhronizacija končana, preden zamenjaš mapo';
	@override String get unsupported => 'Ta funkcija je trenutno samo za razvijalce. Uporaba lahko povzroči izgubo podatkov.';
}

// Path: login.form
class _Translations$login$form$sl extends Translations$login$form$en {
	_Translations$login$form$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override TextSpan agreeToPrivacyPolicy({required InlineSpanBuilder linkToPrivacyPolicy}) => TextSpan(children: [
		const TextSpan(text: 'S prijavo se strinjaš s '),
		linkToPrivacyPolicy('politiko zasebnosti'),
		const TextSpan(text: '.'),
	]);
}

// Path: login.status
class _Translations$login$status$sl extends Translations$login$status$en {
	_Translations$login$status$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get loggedOut => 'Odjavljen';
	@override String get tapToLogin => 'Dotakni se za prijavo z Nextcloudom';
	@override String hi({required Object u}) => 'Živjo, ${u}!';
	@override String get almostDone => 'Skoraj pripravljeno za sinhronizacijo, dotakni se za dokončanje prijave';
	@override String get loggedIn => 'Prijavljen z Nextcloudom';
}

// Path: login.ncLoginStep
class _Translations$login$ncLoginStep$sl extends Translations$login$ncLoginStep$en {
	_Translations$login$ncLoginStep$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get whereToStoreData => 'Izberi, kje želiš shraniti svoje podatke:';
	@override String get saberNcServer => 'Saberjev Nextcloud strežnik';
	@override String get otherNcServer => 'Drug Nextcloud strežnik';
	@override String get serverUrl => 'URL strežnika';
	@override String get loginWithSaber => 'Prijava v Saber';
	@override String get loginWithNextcloud => 'Prijava v Nextcloud';
	@override late final _Translations$login$ncLoginStep$loginFlow$sl loginFlow = _Translations$login$ncLoginStep$loginFlow$sl._(_root);
}

// Path: login.encLoginStep
class _Translations$login$encLoginStep$sl extends Translations$login$encLoginStep$en {
	_Translations$login$encLoginStep$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get enterEncPassword => 'Za zaščito tvojih podatkov vnesi geslo za šifriranje:';
	@override String get newToSaber => 'Si nov v Saberju? Samo vnesi novo geslo za šifriranje.';
	@override String get encPassword => 'Geslo za šifriranje';
	@override String get encFaqTitle => 'Pogosta vprašanja';
	@override String get wrongEncPassword => 'Dešifriranje s podanim geslom ni uspelo. Prosim, poskusi znova vnesti geslo.';
	@override String get connectionFailed => 'Pri povezovanju s strežnikom je prišlo do napake. Prosim, poskusi znova pozneje.';
	@override List<dynamic> get encFaq => [
		_Translations$login$encLoginStep$encFaq$0$sl._(_root),
		_Translations$login$encLoginStep$encFaq$1$sl._(_root),
		_Translations$login$encLoginStep$encFaq$2$sl._(_root),
	];
}

// Path: profile.quickLinks
class _Translations$profile$quickLinks$sl extends Translations$profile$quickLinks$en {
	_Translations$profile$quickLinks$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get serverHomepage => 'Domača stran strežnika';
	@override String get deleteAccount => 'Izbriši račun';
}

// Path: profile.faq.0
class _Translations$profile$faq$0$sl extends Translations$profile$faq$0$en {
	_Translations$profile$faq$0$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get q => 'Ali bom izgubil zapiske, če se odjavim?';
	@override String get a => 'Ne. Tvoji zapiski bodo ostali tako na tvoji napravi kot na strežniku. S strežnikom se ne bodo sinhronizirali, dokler se znova ne prijaviš. Prepričaj se, da je sinhronizacija končana, preden se odjaviš, da ne izgubiš podatkov (glej napredek sinhronizacije na domačem zaslonu).';
}

// Path: profile.faq.1
class _Translations$profile$faq$1$sl extends Translations$profile$faq$1$en {
	_Translations$profile$faq$1$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get q => 'Kako spremenim geslo za Nextcloud?';
	@override String get a => 'Pojdi na spletno stran tvojega strežnika in se prijavi. Nato pojdi na Nastavitve > Varnost > Spremeni geslo. Po spremembi gesla se boš moral odjaviti in znova prijaviti v Saber.';
}

// Path: profile.faq.2
class _Translations$profile$faq$2$sl extends Translations$profile$faq$2$en {
	_Translations$profile$faq$2$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get q => 'Kako spremenim geslo za šifriranje?';
	@override String get a => '0. Prepričaj se, da je sinhronizacija končana (glej napredek sinhronizacije na domačem zaslonu).\n1. Odjavi se iz Saberja.\n2. Pojdi na spletno stran tvojega strežnika in izbriši mapo \'Saber\'. S tem boš izbrisal vse svoje zapiske s strežnika.\n3. Znova se prijavi v Saber. Pri prijavi lahko izbereš novo geslo za šifriranje.\n4. Ne pozabi se odjaviti in znova prijaviti v Saber tudi na drugih napravah.';
}

// Path: profile.faq.3
class _Translations$profile$faq$3$sl extends Translations$profile$faq$3$en {
	_Translations$profile$faq$3$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get q => 'Kako lahko izbrišem svoj račun?';
	@override String get a => 'Dotakni se gumba "${_root.profile.quickLinks.deleteAccount}" zgoraj in se po potrebi prijavi.\nČe uporabljaš uradni strežnik Saber, bo tvoj račun izbrisan po 1 tednu odloga. V tem času me lahko kontaktiraš na adilhanney@disroot.org, da prekličeš izbris.\nČe uporabljaš strežnik drugega ponudnika, morda ni možnosti za izbris tvojega računa: za več informacij preberi politiko zasebnosti strežnika.';
}

// Path: editor.toolbar
class _Translations$editor$toolbar$sl extends Translations$editor$toolbar$en {
	_Translations$editor$toolbar$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get toggleColors => 'Preklopi barve (Ctrl C)';
	@override String get select => 'Izberi';
	@override String get toggleEraser => 'Preklopi radirko (Ctrl E)';
	@override String get photo => 'Slike';
	@override String get text => 'Besedilo';
	@override String get toggleFingerDrawing => 'Preklopi risanje s prstom (Ctrl F)';
	@override String get undo => 'Razveljavi';
	@override String get redo => 'Uveljavi';
	@override String get export => 'Izvozi (Ctrl Shift S)';
	@override String get exportAs => 'Izvozi kot:';
	@override String get fullscreen => 'Preklopi celozaslonski način (F11)';
}

// Path: editor.pens
class _Translations$editor$pens$sl extends Translations$editor$pens$en {
	_Translations$editor$pens$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get fountainPen => 'Nalivno pero';
	@override String get ballpointPen => 'Kemični svinčnik';
	@override String get highlighter => 'Označevalec';
	@override String get pencil => 'Svinčnik';
	@override String get shapePen => 'Pero za oblike';
	@override String get laserPointer => 'Laserski kazalnik';
}

// Path: editor.penOptions
class _Translations$editor$penOptions$sl extends Translations$editor$penOptions$en {
	_Translations$editor$penOptions$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get size => 'Velikost';
}

// Path: editor.colors
class _Translations$editor$colors$sl extends Translations$editor$colors$en {
	_Translations$editor$colors$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get colorPicker => 'Izbirnik barv';
	@override String customBrightnessHue({required Object b, required Object h}) => 'Po meri ${b} ${h}';
	@override String customHue({required Object h}) => 'Po meri ${h}';
	@override String get dark => 'temna';
	@override String get light => 'svetla';
	@override String get black => 'Črna';
	@override String get darkGrey => 'Temno siva';
	@override String get grey => 'Siva';
	@override String get lightGrey => 'Svetlo siva';
	@override String get white => 'Bela';
	@override String get red => 'Rdeča';
	@override String get green => 'Zelena';
	@override String get cyan => 'Cijan';
	@override String get blue => 'Modra';
	@override String get yellow => 'Rumena';
	@override String get purple => 'Vijolična';
	@override String get pink => 'Roza';
	@override String get orange => 'Oranžna';
	@override String get pastelRed => 'Pastelno rdeča';
	@override String get pastelOrange => 'Pastelno oranžna';
	@override String get pastelYellow => 'Pastelno rumena';
	@override String get pastelGreen => 'Pastelno zelena';
	@override String get pastelCyan => 'Pastelno cijan';
	@override String get pastelBlue => 'Pastelno modra';
	@override String get pastelPurple => 'Pastelno vijolična';
	@override String get pastelPink => 'Pastelno roza';
}

// Path: editor.imageOptions
class _Translations$editor$imageOptions$sl extends Translations$editor$imageOptions$en {
	_Translations$editor$imageOptions$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Možnosti slike';
	@override String get invertible => 'Obrnljivo';
	@override String get download => 'Prenesi';
	@override String get setAsBackground => 'Nastavi za ozadje';
	@override String get removeAsBackground => 'Odstrani kot ozadje';
	@override String get delete => 'Izbriši';
}

// Path: editor.selectionBar
class _Translations$editor$selectionBar$sl extends Translations$editor$selectionBar$en {
	_Translations$editor$selectionBar$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get delete => 'Izbriši';
	@override String get duplicate => 'Podvoji';
}

// Path: editor.menu
class _Translations$editor$menu$sl extends Translations$editor$menu$en {
	_Translations$editor$menu$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String clearPage({required Object page, required Object totalPages}) => 'Počisti stran ${page}/${totalPages}';
	@override String get clearAllPages => 'Počisti vse strani';
	@override String get insertPage => 'Vstavi stran spodaj';
	@override String get duplicatePage => 'Podvoji stran';
	@override String get deletePage => 'Izbriši stran';
	@override String get lineHeight => 'Višina vrstice';
	@override String get lineHeightDescription => 'Prav tako nadzira velikost besedila za tipkane zapiske';
	@override String get lineThickness => 'Debelina črte';
	@override String get lineThicknessDescription => 'Debelina črte ozadja';
	@override String get backgroundImageFit => 'Prilagoditev slike ozadja';
	@override String get backgroundPattern => 'Vzorec ozadja';
	@override String get import => 'Uvozi';
	@override String get watchServer => 'Spremljaj posodobitve na strežniku';
	@override String get watchServerReadOnly => 'Urejanje je onemogočeno med spremljanjem strežnika';
	@override late final _Translations$editor$menu$boxFits$sl boxFits = _Translations$editor$menu$boxFits$sl._(_root);
	@override late final _Translations$editor$menu$bgPatterns$sl bgPatterns = _Translations$editor$menu$bgPatterns$sl._(_root);
}

// Path: editor.photoPdfError
class _Translations$editor$photoPdfError$sl extends Translations$editor$photoPdfError$en {
	_Translations$editor$photoPdfError$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Napaka';
	@override String get message => 'Datovni datoteke se ne more dodati jako obrázek. Použij "${_root.editor.menu.import} > PDF" pro to.';
}

// Path: editor.readOnlyBanner
class _Translations$editor$readOnlyBanner$sl extends Translations$editor$readOnlyBanner$en {
	_Translations$editor$readOnlyBanner$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Način samo za branje';
	@override String get watchingServer => 'Trenutno spremljaš posodobitve na strežniku. Urejanje v tem načinu je onemogočeno.';
	@override String get corrupted => 'Nalaganje zapiska ni uspelo. Morda je poškodovan ali pa se še vedno prenaša.';
}

// Path: editor.versionTooNew
class _Translations$editor$versionTooNew$sl extends Translations$editor$versionTooNew$en {
	_Translations$editor$versionTooNew$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ta zapisek je bil urejen z novejšo različico Saberja';
	@override String get subtitle => 'Urejanje tega zapiska lahko povzroči izgubo nekaterih informacij. Ali želiš to prezreti in vseeno urejati?';
	@override String get allowEditing => 'Dovoli urejanje';
}

// Path: editor.quill
class _Translations$editor$quill$sl extends Translations$editor$quill$en {
	_Translations$editor$quill$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get typeSomething => 'Tukaj nekaj vtipkaj…';
}

// Path: editor.hud
class _Translations$editor$hud$sl extends Translations$editor$hud$en {
	_Translations$editor$hud$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get unlockZoom => 'Odkleni povečavo';
	@override String get lockZoom => 'Zakleni povečavo';
	@override String get unlockSingleFingerPan => 'Omogoči premikanje z enim prstom';
	@override String get lockSingleFingerPan => 'Onemogoči premikanje z enim prstom';
	@override String get unlockAxisAlignedPan => 'Odkleni premikanje na vodoravno ali navpično';
	@override String get lockAxisAlignedPan => 'Zakleni premikanje na vodoravno ali navpično';
}

// Path: evoru.tutorial
class _Translations$evoru$tutorial$sl extends Translations$evoru$tutorial$en {
	_Translations$evoru$tutorial$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get skip => 'Preskoči';
	@override String get back => 'Nazaj';
	@override String get next => 'Naprej';
	@override String get viewTutorial => 'Oglej si vodič';
	@override String get signIn => 'Prijava';
	@override String get optional => 'Neobvezno';
	@override String get step1Title => 'Hitre geste';
	@override String get step1Item1Title => 'Dotik in drsenje';
	@override String get step1Item1Body => 'Dotaknite se in podrsajte s prstom, da izberete brez zamenjave orodja.';
	@override String get step1Item2Title => 'Prečrtaj za brisanje';
	@override String get step1Item2Body => 'Prečrtajte katero koli potezo, da jo takoj izbrišete.';
	@override String get step2Title => 'Pametne oblike';
	@override String get step2Item1Title => 'Zadržite pri miru';
	@override String get step2Item1Body => 'Na koncu poteze se za trenutek ustavite, da jo spremenite v popolno obliko.';
	@override String get step2Item2Title => 'Ali uporabite gumb Samodejne oblike';
	@override String get step2Item2Body => 'Vklopite gumb z bleščicami v vrstici, da se oblike samodejno popravijo, ko spustite pisalo.';
	@override String get step3Title => 'Prilagodite po svoje';
	@override String get step3Body => 'Evoru ima veliko nastavitev za prilagajanje (geste, orodja, tema, vmesnik in več), da ga natančno prilagodite svojemu načinu pisanja.';
	@override String get step4Title => 'Sinhronizirajte zapiske';
	@override String get step4Body => 'Prijava z Googlom sinhronizira zapiske med napravami in naredi varnostno kopijo. Je povsem neobvezna.';
}

// Path: evoru.notebook
class _Translations$evoru$notebook$sl extends Translations$evoru$notebook$en {
	_Translations$evoru$notebook$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get addNotebook => '+ Beležnica';
	@override String get addFolder => '+ Mapa';
	@override String get newNotebookTitle => 'Nova beležnica';
	@override String get newNotebookHint => 'Ime beležnice (npr. Fizika)';
	@override String get create => 'Ustvari';
}

// Path: evoru.trash
class _Translations$evoru$trash$sl extends Translations$evoru$trash$en {
	_Translations$evoru$trash$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Koš';
	@override String titleWithCount({required Object n}) => 'Koš (${n})';
	@override String get emptyAction => 'Izprazni koš';
	@override String get emptyTitle => 'Koš je prazen';
	@override String get emptySubtitle => 'Izbrisani zapiski se hranijo 30 dni, preden so trajno odstranjeni.';
	@override String get emptyConfirmTitle => 'Izprazni koš';
	@override String get emptyConfirmBody => 'Vsi zapiski v lokalnem košu bodo trajno izbrisani. Tega dejanja ni mogoče razveljaviti.';
	@override String get emptyConfirmButton => 'Izprazni';
	@override String get emptiedSnack => 'Koš izpraznjen';
	@override String get deleteForeverTitle => 'Trajno izbriši';
	@override String deleteForeverBody({required Object name}) => 'Trajno izbrišem "${name}"? Tega dejanja ni mogoče razveljaviti.';
	@override String get deleteForeverButton => 'Izbriši';
	@override String deletedForeverSnack({required Object name}) => '"${name}" trajno izbrisan';
	@override String get restoreTooltip => 'Obnovi';
	@override String get deleteForeverTooltip => 'Trajno izbriši';
	@override String restoredSnack({required Object name}) => '"${name}" obnovljen';
	@override String folderPrefix({required Object folder}) => 'Mapa: ${folder}';
	@override String get rootFolderName => 'Domov';
	@override String get expiresToday => 'Poteče danes';
	@override String get daysLeftOne => 'Preostal je 1 dan';
	@override String daysLeftMany({required Object n}) => 'Preostalo dni: ${n}';
	@override String get moveConfirmOne => 'Zapisek bo premaknjen v Koš in ga bo mogoče obnoviti 30 dni.';
	@override String moveConfirmMany({required Object n}) => 'Izbrani zapiski (${n}) bodo premaknjeni v Koš in jih bo mogoče obnoviti 30 dni.';
	@override String movedOneSnack({required Object name}) => '"${name}" premaknjen v Koš';
	@override String movedManySnack({required Object n}) => 'Zapiski (${n}) premaknjeni v Koš';
	@override String get undo => 'Razveljavi';
}

// Path: evoru.drive
class _Translations$evoru$drive$sl extends Translations$evoru$drive$en {
	_Translations$evoru$drive$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Varnostno kopiranje v Google Drive';
	@override String get subtitle => 'Mapa Evoru_Backup • Inkrementalni MD5';
	@override String get sessionExpiredBanner => 'Tvoja Google seja je potekla. Tapni "Znova poveži" za nadaljevanje varnostnega kopiranja.';
	@override String get statusExpired => 'Potekla';
	@override String get statusConnected => 'Povezano';
	@override String get signOutTooltip => 'Odjava';
	@override String get reconnectButton => 'Znova poveži z Googlom';
	@override String get backupNowButton => 'Sinhroniziraj zdaj';
	@override String get restoreButton => 'Obnovi iz Drive';
	@override String get signInDescription => 'Prijavi se z Google računom za samodejno varnostno kopiranje beležnic brez podvojitev.';
	@override String get signInButton => 'Prijava z Googlom';
	@override String get wifiOnlySwitch => 'Varnostno kopiraj samo prek Wi-Fi';
	@override String get trashOnDeleteSwitch => 'Ob brisanju pošlji tudi v koš v Drive';
	@override String get lastBackupNever => 'Zadnja varnostna kopija: nikoli';
	@override String lastBackupAt({required Object date}) => 'Zadnja varnostna kopija: ${date}';
	@override String get msgMobileOnly => 'Varnostno kopiranje v Google Drive je na voljo samo v sistemih Android/iOS.';
	@override String get msgSigningIn => 'Prijava z Googlom...';
	@override String get msgConnectedFallback => 'Google Drive povezan';
	@override String msgConnectedAs({required Object email}) => 'Povezano kot ${email}';
	@override String msgSignInError({required Object error}) => 'Napaka pri prijavi: ${error}';
	@override String get msgSigningOut => 'Odjava...';
	@override String get msgSignedOut => 'Odjavljeno';
	@override String get msgBackupInProgress => 'Varnostno kopiranje že poteka.';
	@override String get msgOperationInProgress => 'Operacija že poteka.';
	@override String get msgWaitingWifi => 'Čakanje na povezavo Wi-Fi.';
	@override String get msgNoInternet => 'Ni internetne povezave.';
	@override String get msgWifiOnlyEnabled => 'Način "Samo Wi-Fi" je omogočen. Poveži se z omrežjem Wi-Fi.';
	@override String get msgPreparingBackup => 'Sinhroniziranje...';
	@override String get msgSessionExpiredRetry => 'Google seja je potekla. Prosim, prijavi se znova.';
	@override String get msgSignInFirst => 'Najprej se prijavi z Googlom.';
	@override String msgCheckingProgress({required Object current, required Object total}) => 'Preverjanje ${current}/${total}...';
	@override String msgBackupSummary({required Object uploaded, required Object skipped}) => 'Naloženo: ${uploaded}, nespremenjeno: ${skipped}';
	@override String msgBackupSummaryErrors({required Object uploaded, required Object skipped, required Object failed}) => 'Naloženo: ${uploaded}, nespremenjeno: ${skipped} (neuspešno: ${failed})';
	@override String get msgBackupConnectionError => 'Napaka povezave med varnostnim kopiranjem v Drive.';
	@override String get msgSearchingBackup => 'Iskanje varnostne kopije v Drive...';
	@override String msgRestoringProgress({required Object current, required Object total}) => 'Obnavljanje ${current}/${total}...';
	@override String msgRestoreSummary({required Object downloaded, required Object skipped}) => 'Obnovljeno: ${downloaded}, posodobljeno: ${skipped}';
	@override String msgRestoreSummaryErrors({required Object downloaded, required Object skipped, required Object failed}) => 'Obnovljeno: ${downloaded}, posodobljeno: ${skipped} (neuspešno: ${failed})';
	@override String get msgRestoreConnectionError => 'Napaka povezave med obnavljanjem iz Drive.';
}

// Path: evoru.settings
class _Translations$evoru$settings$sl extends Translations$evoru$settings$en {
	_Translations$evoru$settings$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get pureDarkTitle => 'Čisti temni način (AMOLED)';
	@override String get pureDarkSubtitle => 'Uporabi čisto črno ozadje (#000000) v temnem načinu';
	@override String get accentBlue => 'Evoru modra';
	@override String get accentCyan => 'Cijan';
	@override String get accentGold => 'Zlata';
	@override String get toolsSection => 'Orodja Evoru';
	@override String get shapeAssistantTitle => 'Pomočnik za oblike';
	@override String get shapeAssistantSubtitle => 'Pretvori zadržane poteze v urejevalne oblike';
	@override String get microGesturesTitle => 'Hitre poteze';
	@override String get microGesturesSubtitle => 'Čečkaj ali prečrtaj čez poteze za takojšnje brisanje';
	@override String get scribbleSensitivityTitle => 'Občutljivost čečkanja';
	@override String get scribbleSensitivitySensitive => 'Občutljiva';
	@override String get scribbleSensitivityNormal => 'Običajna';
	@override String get scribbleSensitivityStrict => 'Stroga';
	@override String get stylusOnlyTitle => 'Način samo pisala ob odprtju';
	@override String get stylusOnlySubtitle => 'Onemogoči risanje s prstom ob odprtju zapiska (zavrnitev dlani)';
	@override String get rememberLastPageTitle => 'Zapomni si zadnjo stran';
	@override String get rememberLastPageSubtitle => 'Samodejno se vrni na zadnjo stran in položaj drsenja v vsaki beležnici';
	@override String get openLastNoteTitle => 'Odpri zadnjo beležnico ob zagonu';
	@override String get openLastNoteSubtitle => 'Samodejno nadaljuj, kjer si končal';
	@override String get showTopSyncButtonTitle => 'Zgornji gumb za sinhronizacijo';
	@override String get showTopSyncButtonSubtitle => 'Prikaži gumb za hitro sinhronizacijo Google Drive v zgornji vrstici';
	@override String get experimentalSection => 'Eksperimentalno';
	@override String get experimentalPenTuningTitle => 'Prilagoditev poteze (Eksperimentalno)';
	@override String get experimentalPenTuningSubtitle => 'Omogoči prilagodljivo stabilizacijo, občutljivost na pritisk in zožene konce v meniju pisala';
	@override String get defaultTemplateTitle => 'Privzeta predloga';
	@override String get defaultTemplateSubtitle => 'Samodejni vzorec papirja za nove beležnice';
	@override String get patternNone => 'Prazno';
	@override String get patternLined => 'Črtasto';
	@override String get patternGrid => 'Kvadratasto';
	@override String get patternDots => 'Pikčasto';
	@override String get lineSpacingTitle => 'Razmik med vrsticami';
	@override String get lineSpacingSubtitle => 'Privzeti razmik za nove beležnice';
	@override String get customizeToolbarTitle => 'Prilagodi orodno vrstico';
	@override String get customizeToolbarSubtitle => 'Prikaži ali skrij pomožna orodja (pisalo, označevalec, radirka, laso, razveljavi/uveljavi ostanejo vedno aktivni)';
	@override String get toolPencil => 'Grafitni svinčnik';
	@override String get toolLaser => 'Laserski kazalnik';
	@override String get toolPhoto => 'Vstavi sliko';
	@override String get toolText => 'Besedilo';
	@override String get toolFullscreen => 'Celoten zaslon';
	@override String get paperColorTitle => 'Privzeta barva papirja';
	@override String get paperColorSubtitle => 'Odtenek ozadja za nove beležnice';
	@override String get paperColorWhite => 'Bela';
	@override String get paperColorCream => 'Kremna';
	@override String get paperColorWarmYellow => 'Rumeni blok';
	@override String get paperColorSoftGray => 'Nežno siva';
	@override String get paperColorIceBlue => 'Ledeno modra';
	@override String get patternIntensityTitle => 'Kontrast črt vzorca';
	@override String get patternIntensitySubtitle => 'Vidnost črt in pik v ozadju';
	@override String get intensitySoft => 'Nežen';
	@override String get intensityNormal => 'Običajen';
	@override String get intensityBold => 'Izrazit';
	@override String get lineThicknessTitle => 'Privzeta debelina črt';
	@override String get receiveBetaUpdatesTitle => 'Prejemaj različice Beta (Razvijalci)';
	@override String get receiveBetaUpdatesSubtitle => 'Omogoča prenos predizdajnih testnih različic pred stabilno izdajo';
	@override String get checkForUpdatesTitle => 'Preveri posodobitve';
	@override String checkForUpdatesSubtitle({required Object version, required Object channel}) => 'Različica v${version} • Kanal: ${channel}';
	@override String get updateChannelStable => 'Stabilni';
	@override String get updateChannelBeta => 'Beta';
	@override String get checkingForUpdates => 'Preverjanje posodobitev...';
	@override String upToDate({required Object version}) => 'Že imate najnovejšo različico (v${version})';
	@override String get updateCheckError => 'Posodobitev ni bilo mogoče preveriti. Preverite internetno povezavo.';
	@override String get updateAvailableTitle => 'Na voljo je posodobitev';
	@override String updateSizeLabel({required Object size}) => 'Velikost: ${size} MB';
	@override String get updateDownloadAndInstall => 'Prenesi in namesti';
	@override String get updateDownloading => 'Prenašanje posodobitve...';
	@override String updateDownloadProgress({required Object downloaded, required Object total, required Object percent}) => '${downloaded} / ${total} MB (${percent}%)';
	@override String get updateDownloadCancelled => 'Prenos preklican';
	@override String updateDownloadError({required Object error}) => 'Prenos ni uspel: ${error}';
	@override String get updatePermissionNeeded => 'V nastavitvah sistema Android omogočite »Dovoli iz tega vira« in znova tapnite Namesti.';
	@override String get updateOpenSettings => 'Odpri nastavitve';
	@override String get updateInstallNow => 'Namesti';
	@override String get updateCancel => 'Prekliči';
	@override String get updateClose => 'Zapri';
	@override String get updateLater => 'Pozneje';
	@override String get notifyUpdatesTitle => 'Obveščaj o novih posodobitvah';
	@override String get notifyUpdatesSubtitle => 'Redno preverjaj v ozadju in opozori, ko je na voljo nova različica';
	@override String get updateMissingBetaApkWarning => 'Opozorilo: ta izdaja ne vključuje datoteke Beta APK. Namestitev stabilne različice bo odstranila razdelek Eksperimentalno, dokler znova ne namestite različice Beta.';
	@override String get lenovoStylusButtonTitle => 'Gumb pisala Lenovo Tab Pen Plus';
	@override String get lenovoStylusButtonSubtitle => 'Držite za začasno radirko, dvokliknite za laso';
	@override String get fingerTapDragLassoTitle => 'Poteza lasa s prstom: tap + vlečenje';
	@override String get fingerTapDragLassoSubtitle => 'Tapnite enkrat, nato tapnite in povlecite z enim prstom za takojšen laso';
	@override String get canonicalArrowMoldTitle => 'Samodejna predloga puščice';
	@override String get canonicalArrowMoldSubtitle => 'Ob povezovanju stebla in konice glavo zamenja s standardno simetrično konico puščice. Izklopljeno: ohrani natančno velikost in kot narisanega »<«';
	@override String get squareLineCapsTitle => 'Kvadratni zaključki črt in oblik';
	@override String get squareLineCapsSubtitle => 'Uporabi ostre 90° kvadratne zaključke in vogale pri novih črtah, oblikah in tabelah';
	@override String get laserFadeTitle => 'Čas laserja';
	@override String get laserFadeSubtitle => 'Kako dolgo ostane laserska črta, preden začne izginjati';
	@override String get recolorPenAutoOpenColorBarTitle => 'Samodejno odpri barve ob uporabi čopiča za prebarvanje';
	@override String get recolorPenAutoOpenColorBarSubtitle => 'Če je izklopljeno, aktivira čopič brez odpiranja palete in barvo izberete prek gumba za barve';
	@override String get whiteboardScreenConstantInkTitle => 'Prilagodljiva debelina črnila na neskončni tabli';
	@override String get whiteboardScreenConstantInkSubtitle => 'Ohranja vidno enakomerno debelino novih potez na zaslonu ne glede na povečavo';
}

// Path: evoru.patterns
class _Translations$evoru$patterns$sl extends Translations$evoru$patterns$en {
	_Translations$evoru$patterns$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get graph => 'Milimetrski papir';
	@override String get isometric => 'Izometrična mreža';
	@override String get twoColumns => 'Dva stolpca';
	@override String get checklist => 'Kontrolni seznam';
	@override String get planner => 'Tedenski načrtovalec';
}

// Path: evoru.shapes
class _Translations$evoru$shapes$sl extends Translations$evoru$shapes$en {
	_Translations$evoru$shapes$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get line => 'Črta';
	@override String get arrow => 'Puščica';
	@override String get rectangle => 'Pravokotnik';
	@override String get circle => 'Krog';
	@override String get triangle => 'Trikotnik';
	@override String get rhombus => 'Romb';
}

// Path: evoru.editor
class _Translations$evoru$editor$sl extends Translations$evoru$editor$en {
	_Translations$evoru$editor$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get loadingNote => 'Nalaganje zapiska...';
	@override String get tableChip => 'Tabela';
	@override String get insertTableTitle => 'Vstavi tabelo';
	@override String get rowsLabel => 'Vrstice:';
	@override String get columnsLabel => 'Stolpci:';
	@override String get insertButton => 'Vstavi';
	@override String get eraserStroke => 'Poteza';
	@override String get eraserPrecise => 'Natančno';
	@override String get resizeTooltip => 'Spremeni velikost';
	@override String get hideToolbarTooltip => 'Skrij orodno vrstico';
	@override String get showToolbarLabel => 'Orodja';
	@override String get autoShapeOnLiftTooltip => 'Samodejne oblike ob dvigu';
	@override String get recolorPenTooltip => 'Prebarvaj črnilo';
	@override String get recolorPenSize => 'Velikost konice';
	@override String get selectModeLasso => 'Prosti laso';
	@override String get selectModeRectangle => 'Pravokotna izbira';
}

// Path: evoru.whiteboard
class _Translations$evoru$whiteboard$sl extends Translations$evoru$whiteboard$en {
	_Translations$evoru$whiteboard$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get modeInfinite => 'Neskončna';
	@override String get modeA4 => 'List A4';
	@override String get resetCenterTooltip => 'Nazaj na sredino';
	@override String get clearBoardTitle => 'Počisti tablo';
	@override String get clearBoardConfirm => 'Ali res želite izbrisati vse poteze z neskončne table?';
	@override String get clearBoardConfirmA4 => 'Ali res želite izbrisati vso vsebino lista A4?';
	@override String get clearBoardAction => 'Počisti';
	@override String get saveAsNoteTitle => 'Shrani kot beležko';
	@override String get nothingToSave => 'Ni vsebine za shranjevanje';
	@override String get noteNameLabel => 'Ime beležke';
	@override String get clearAfterSave => 'Počisti tablo po shranjevanju';
	@override String get saveAction => 'Shrani';
	@override String savedAsSnack({required Object name}) => 'Shranjeno kot "${name}"';
	@override String get defaultNotePrefix => 'Tabla';
}

// Path: evoru.exportPdf
class _Translations$evoru$exportPdf$sl extends Translations$evoru$exportPdf$en {
	_Translations$evoru$exportPdf$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Izvozi v PDF';
	@override String get titleImages => 'Izvozi kot slike';
	@override String pageCount({required Object n}) => 'Ta dokument ima ${n} strani.';
	@override String get mergeAllInOnePdf => 'Združi vse strani v en PDF';
	@override String get mergeSelectedInOnePdf => 'Združi izbrane strani v en PDF';
	@override String get fileNameLabel => 'Ime datoteke';
	@override String get selectPagesHint => 'Tapnite strani, ki jih želite izvoziti:';
	@override String get pagesHint => 'Strani (npr. 1, 3, 5-8)';
	@override String currentPageOnly({required Object n}) => 'Samo str. ${n}';
	@override String get exportButton => 'Izvozi';
}

// Path: evoru.cover
class _Translations$evoru$cover$sl extends Translations$evoru$cover$en {
	_Translations$evoru$cover$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Prilagodi platnico';
	@override String get colorLabel => 'Barva platnice:';
	@override String get pickPhoto => 'Izberi fotografijo';
	@override String get removePhoto => 'Odstrani fotografijo';
	@override String get closeButton => 'Zapri';
	@override String get notebookBadge => 'ZVEZEK';
}

// Path: evoru.penTuning
class _Translations$evoru$penTuning$sl extends Translations$evoru$penTuning$en {
	_Translations$evoru$penTuning$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get title => 'Nastavitve poteze';
	@override String get stabilization => 'Stabilizacija';
	@override String get pressureSensitivity => 'Občutljivost na pritisk';
	@override String get taper => 'Zoženi konci';
	@override String get reset => 'Ponastavi';
}

// Path: sentry.consent.description
class _Translations$sentry$consent$description$sl extends Translations$sentry$consent$description$en {
	_Translations$sentry$consent$description$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get question => 'Ali želiš samodejno poročati o nepričakovanih napakah? To mi pomaga hitreje prepoznati in odpraviti težave.';
	@override String get scope => 'Poročila lahko vsebujejo informacije o napaki in tvoji napravi. Potrudil sem se, da bi filtriral osebne podatke, vendar lahko nekateri ostanejo.';
	@override String get currentlyOff => 'Če podaš soglasje, bo poročanje o napakah omogočeno po ponovnem zagonu aplikacije.';
	@override String get currentlyOn => 'Če prekličeš soglasje, prosim, ponovno zaženi aplikacijo, da onemogočiš poročanje o napakah.';
	@override TextSpan learnMoreInPrivacyPolicy({required InlineSpanBuilder link}) => TextSpan(children: [
		const TextSpan(text: 'Preberi več v '),
		link('politiki zasebnosti'),
		const TextSpan(text: '.'),
	]);
}

// Path: sentry.consent.answers
class _Translations$sentry$consent$answers$sl extends Translations$sentry$consent$answers$en {
	_Translations$sentry$consent$answers$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get yes => 'Da';
	@override String get no => 'Ne';
	@override String get later => 'Vprašaj me kasneje';
}

// Path: settings.prefDescriptions.hideFingerDrawing
class _Translations$settings$prefDescriptions$hideFingerDrawing$sl extends Translations$settings$prefDescriptions$hideFingerDrawing$en {
	_Translations$settings$prefDescriptions$hideFingerDrawing$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get shown => 'Preprečuje nenameren preklop';
	@override String get fixedOn => 'Risanje s prstom je fiksno omogočeno';
	@override String get fixedOff => 'Risanje s prstom je fiksno onemogočeno';
}

// Path: settings.prefDescriptions.sentry
class _Translations$settings$prefDescriptions$sentry$sl extends Translations$settings$prefDescriptions$sentry$en {
	_Translations$settings$prefDescriptions$sentry$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get active => 'Aktivno';
	@override String get inactive => 'Neaktivno';
	@override String get activeUntilRestart => 'Aktivno do ponovnega zagona aplikacije';
	@override String get inactiveUntilRestart => 'Neaktivno do ponovnega zagona aplikacije';
}

// Path: login.ncLoginStep.loginFlow
class _Translations$login$ncLoginStep$loginFlow$sl extends Translations$login$ncLoginStep$loginFlow$en {
	_Translations$login$ncLoginStep$loginFlow$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get pleaseAuthorize => 'Prosim, pooblasti Saber za dostop do tvojega Nextcloud računa';
	@override String get followPrompts => 'Prosim, sledi navodilom v vmesniku Nextcloud';
	@override String get browserDidntOpen => 'Prijavna stran se ni odprla? Klikni tukaj';
}

// Path: login.encLoginStep.encFaq.0
class _Translations$login$encLoginStep$encFaq$0$sl extends Translations$login$encLoginStep$encFaq$0$en {
	_Translations$login$encLoginStep$encFaq$0$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get q => 'Kaj je geslo za šifriranje? Zakaj uporabljati dve gesli?';
	@override String get a => 'Nextcloud geslo se uporablja za dostop do oblaka. Geslo za šifriranje "premeša" tvoje podatke, preden sploh dosežejo oblak.\nTudi če nekdo pridobi dostop do tvojega Nextcloud računa, tvoji zapiski ostanejo varni in šifrirani z ločenim geslom. To ti zagotavlja drugo raven varnosti za zaščito tvojih podatkov.\nNihče ne more dostopati do tvojih zapiskov na strežniku brez tvojega gesla za šifriranje, vendar to tudi pomeni, da če pozabiš geslo za šifriranje, boš izgubil dostop do svojih podatkov.';
}

// Path: login.encLoginStep.encFaq.1
class _Translations$login$encLoginStep$encFaq$1$sl extends Translations$login$encLoginStep$encFaq$1$en {
	_Translations$login$encLoginStep$encFaq$1$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get q => 'Še nisem nastavil gesla za šifriranje. Kje ga dobim?';
	@override String get a => 'Izberi novo geslo za šifriranje in ga vnesi zgoraj.\nSaber bo iz tega gesla samodejno ustvaril tvoje šifrirne ključe.';
}

// Path: login.encLoginStep.encFaq.2
class _Translations$login$encLoginStep$encFaq$2$sl extends Translations$login$encLoginStep$encFaq$2$en {
	_Translations$login$encLoginStep$encFaq$2$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get q => 'Ali lahko uporabim isto geslo kot za moj Nextcloud račun?';
	@override String get a => 'Da, vendar imej v mislih, da bi bilo skrbniku strežnika ali komu drugemu lažje dostopati do tvojih zapiskov, če pridobijo dostop do tvojega Nextcloud računa.';
}

// Path: editor.menu.boxFits
class _Translations$editor$menu$boxFits$sl extends Translations$editor$menu$boxFits$en {
	_Translations$editor$menu$boxFits$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get fill => 'Raztegni';
	@override String get cover => 'Prekrij';
	@override String get contain => 'Vsebuj';
}

// Path: editor.menu.bgPatterns
class _Translations$editor$menu$bgPatterns$sl extends Translations$editor$menu$bgPatterns$en {
	_Translations$editor$menu$bgPatterns$sl._(TranslationsSl root) : this._root = root, super.internal(root);

	final TranslationsSl _root; // ignore: unused_field

	// Translations
	@override String get none => 'Prazno';
	@override String get college => 'Visokošolski';
	@override String get collegeRtl => 'Visokošolski (Obratno)';
	@override String get lined => 'Črtasto';
	@override String get grid => 'Mreža';
	@override String get dots => 'Pike';
	@override String get staffs => 'Črtovje';
	@override String get tablature => 'Tablatura';
	@override String get cornell => 'Cornell';
}
