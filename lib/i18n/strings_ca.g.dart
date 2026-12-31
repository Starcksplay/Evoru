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
class TranslationsCa extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsCa({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ca,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver);

	/// Metadata for the translations of <ca>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final TranslationsCa _root = this; // ignore: unused_field

	@override 
	TranslationsCa $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsCa(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$common$ca common = _Translations$common$ca._(_root);
	@override late final _Translations$home$ca home = _Translations$home$ca._(_root);
	@override late final _Translations$sentry$ca sentry = _Translations$sentry$ca._(_root);
	@override late final _Translations$settings$ca settings = _Translations$settings$ca._(_root);
	@override late final _Translations$logs$ca logs = _Translations$logs$ca._(_root);
	@override late final _Translations$login$ca login = _Translations$login$ca._(_root);
	@override late final _Translations$profile$ca profile = _Translations$profile$ca._(_root);
	@override late final _Translations$appInfo$ca appInfo = _Translations$appInfo$ca._(_root);
	@override late final _Translations$update$ca update = _Translations$update$ca._(_root);
	@override late final _Translations$editor$ca editor = _Translations$editor$ca._(_root);
	@override late final _Translations$evoru$ca evoru = _Translations$evoru$ca._(_root);
}

// Path: common
class _Translations$common$ca extends Translations$common$en {
	_Translations$common$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get done => 'Fet';
	@override String get continueBtn => 'Continua';
	@override String get cancel => 'Cancel·la';
}

// Path: home
class _Translations$home$ca extends Translations$home$en {
	_Translations$home$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override late final _Translations$home$tabs$ca tabs = _Translations$home$tabs$ca._(_root);
	@override late final _Translations$home$titles$ca titles = _Translations$home$titles$ca._(_root);
	@override late final _Translations$home$tooltips$ca tooltips = _Translations$home$tooltips$ca._(_root);
	@override late final _Translations$home$create$ca create = _Translations$home$create$ca._(_root);
	@override String get welcome => 'Benvingut/d@ a Evoru';
	@override String get invalidFormat => 'L\'arxiu seleccionat no és compatible. Seleccioneu un arxiu en format sbn, sbn2, sba o PDF';
	@override String get noFiles => 'Cap arxiu trobat';
	@override String get noPreviewAvailable => 'Previsualització no disponible';
	@override String get createNewNote => 'Prem + per a crear una nota nova';
	@override String get backFolder => 'Torna a la carpeta anterior';
	@override late final _Translations$home$newFolder$ca newFolder = _Translations$home$newFolder$ca._(_root);
	@override late final _Translations$home$renameNote$ca renameNote = _Translations$home$renameNote$ca._(_root);
	@override late final _Translations$home$moveNote$ca moveNote = _Translations$home$moveNote$ca._(_root);
	@override String get deleteNote => 'Esborrar nota';
	@override late final _Translations$home$deleteNoteDialog$ca deleteNoteDialog = _Translations$home$deleteNoteDialog$ca._(_root);
	@override late final _Translations$home$renameFolder$ca renameFolder = _Translations$home$renameFolder$ca._(_root);
	@override late final _Translations$home$deleteFolder$ca deleteFolder = _Translations$home$deleteFolder$ca._(_root);
	@override late final _Translations$home$sort$ca sort = _Translations$home$sort$ca._(_root);
	@override late final _Translations$home$layout$ca layout = _Translations$home$layout$ca._(_root);
}

// Path: sentry
class _Translations$sentry$ca extends Translations$sentry$en {
	_Translations$sentry$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override late final _Translations$sentry$consent$ca consent = _Translations$sentry$consent$ca._(_root);
}

// Path: settings
class _Translations$settings$ca extends Translations$settings$en {
	_Translations$settings$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override late final _Translations$settings$prefCategories$ca prefCategories = _Translations$settings$prefCategories$ca._(_root);
	@override late final _Translations$settings$prefLabels$ca prefLabels = _Translations$settings$prefLabels$ca._(_root);
	@override late final _Translations$settings$prefDescriptions$ca prefDescriptions = _Translations$settings$prefDescriptions$ca._(_root);
	@override late final _Translations$settings$themeModes$ca themeModes = _Translations$settings$themeModes$ca._(_root);
	@override late final _Translations$settings$layoutSizes$ca layoutSizes = _Translations$settings$layoutSizes$ca._(_root);
	@override late final _Translations$settings$accentColorPicker$ca accentColorPicker = _Translations$settings$accentColorPicker$ca._(_root);
	@override late final _Translations$settings$reset$ca reset = _Translations$settings$reset$ca._(_root);
	@override late final _Translations$settings$customDataDir$ca customDataDir = _Translations$settings$customDataDir$ca._(_root);
	@override List<String> get axisDirections => [
		'Sot',
		'Correcte',
		'Fons',
		'Esquerra',
	];
	@override String get systemLanguage => 'Automàtic';
	@override String get resyncEverything => 'Resincronitza tot';
	@override String get openDataDir => 'Obre la carpeta Evoru';
	@override String get autosaveDisabled => 'Né jamais';
	@override String get shapeRecognitionDisabled => 'Né jamais';
}

// Path: logs
class _Translations$logs$ca extends Translations$logs$en {
	_Translations$logs$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get logs => 'Registres';
	@override String get viewLogs => 'Visualitza diaris';
	@override String get debuggingInfo => 'Els logs contenen informació útil per depurar i desenvolupar';
	@override String get noLogs => 'No hi ha aquí!';
	@override String get useTheApp => 'Els logs apareixeran aquí mentre utilitzes l\'aplicació';
}

// Path: login
class _Translations$login$ca extends Translations$login$en {
	_Translations$login$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override late final _Translations$login$form$ca form = _Translations$login$form$ca._(_root);
	@override late final _Translations$login$status$ca status = _Translations$login$status$ca._(_root);
	@override late final _Translations$login$ncLoginStep$ca ncLoginStep = _Translations$login$ncLoginStep$ca._(_root);
	@override late final _Translations$login$encLoginStep$ca encLoginStep = _Translations$login$encLoginStep$ca._(_root);
	@override String get title => 'Inloguin';
	@override TextSpan signup({required InlineSpanBuilder linkToSignup}) => TextSpan(children: [
		const TextSpan(text: 'No tens aún? '),
		linkToSignup('Registra\'t-te ara'),
		const TextSpan(text: '.'),
	]);
	@override TextSpan notYou({required InlineSpanBuilder undoLogin}) => TextSpan(children: [
		const TextSpan(text: 'No tu? '),
		undoLogin('Elegir otra cuenta'),
		const TextSpan(text: '.'),
	]);
}

// Path: profile
class _Translations$profile$ca extends Translations$profile$en {
	_Translations$profile$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override late final _Translations$profile$quickLinks$ca quickLinks = _Translations$profile$quickLinks$ca._(_root);
	@override List<dynamic> get faq => [
		_Translations$profile$faq$0$ca._(_root),
	];
	@override String get title => 'El meu perfil';
	@override String get logout => 'Desconnectar';
	@override String quotaUsage({required Object used, required Object total, required Object percent}) => 'Estàs utilitzant ${used} de ${total} (${percent}%)';
	@override String get connectedTo => 'Connectat a';
	@override String get faqTitle => 'Preguntes freqüents';
	@override String quotaUsageUncapped({required Object used}) => 'Estàs utilitzant ${used}';
}

// Path: appInfo
class _Translations$appInfo$ca extends Translations$appInfo$en {
	_Translations$appInfo$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String licenseNotice({required Object buildYear}) => 'Saber  Copyright © 2022-${buildYear}  Adil Hanney\nAquest programa no compta amb cap garantia. És programari lliure, i estàs en el teu dret de distribuir-ho sota certes condicions.';
	@override String get debug => 'DEBUG';
	@override String get sponsorButton => 'Prem aquí per a mostrar-me el teu suport o ampliar l\'emmagatzematge';
	@override String get licenseButton => 'Prem aquí per a més informació sobre la llicència';
	@override String get privacyPolicyButton => 'Prem aquí per a consultar la política de privacitat';
}

// Path: update
class _Translations$update$ca extends Translations$update$en {
	_Translations$update$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get updateAvailable => 'Actualització disponible';
	@override String get updateAvailableDescription => 'Ja hi ha disponible una nova versió de l\'aplicació:';
	@override String get update => 'Actualitzar';
	@override String get downloadNotAvailableYet => 'Per a la teva plataforma, la descàrrega encara no està disponible.\nSiusplau, torna a intentar-ho més endavant.';
}

// Path: editor
class _Translations$editor$ca extends Translations$editor$en {
	_Translations$editor$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override late final _Translations$editor$toolbar$ca toolbar = _Translations$editor$toolbar$ca._(_root);
	@override late final _Translations$editor$pens$ca pens = _Translations$editor$pens$ca._(_root);
	@override late final _Translations$editor$penOptions$ca penOptions = _Translations$editor$penOptions$ca._(_root);
	@override late final _Translations$editor$colors$ca colors = _Translations$editor$colors$ca._(_root);
	@override late final _Translations$editor$imageOptions$ca imageOptions = _Translations$editor$imageOptions$ca._(_root);
	@override late final _Translations$editor$selectionBar$ca selectionBar = _Translations$editor$selectionBar$ca._(_root);
	@override late final _Translations$editor$menu$ca menu = _Translations$editor$menu$ca._(_root);
	@override late final _Translations$editor$photoPdfError$ca photoPdfError = _Translations$editor$photoPdfError$ca._(_root);
	@override late final _Translations$editor$readOnlyBanner$ca readOnlyBanner = _Translations$editor$readOnlyBanner$ca._(_root);
	@override late final _Translations$editor$versionTooNew$ca versionTooNew = _Translations$editor$versionTooNew$ca._(_root);
	@override late final _Translations$editor$quill$ca quill = _Translations$editor$quill$ca._(_root);
	@override late final _Translations$editor$hud$ca hud = _Translations$editor$hud$ca._(_root);
	@override String get pages => 'Folis';
	@override String get untitled => 'Sense títol';
	@override String get needsToSaveBeforeExiting => 'Desant canvis… pots tancar l\'editor quan finalitzi el procés';
}

// Path: evoru
class _Translations$evoru$ca extends Translations$evoru$en {
	_Translations$evoru$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get basedOnSaber => 'Basat en Saber (GPLv3)';
	@override late final _Translations$evoru$tutorial$ca tutorial = _Translations$evoru$tutorial$ca._(_root);
	@override late final _Translations$evoru$notebook$ca notebook = _Translations$evoru$notebook$ca._(_root);
	@override late final _Translations$evoru$trash$ca trash = _Translations$evoru$trash$ca._(_root);
	@override late final _Translations$evoru$drive$ca drive = _Translations$evoru$drive$ca._(_root);
	@override late final _Translations$evoru$settings$ca settings = _Translations$evoru$settings$ca._(_root);
	@override late final _Translations$evoru$patterns$ca patterns = _Translations$evoru$patterns$ca._(_root);
	@override late final _Translations$evoru$shapes$ca shapes = _Translations$evoru$shapes$ca._(_root);
	@override late final _Translations$evoru$editor$ca editor = _Translations$evoru$editor$ca._(_root);
	@override late final _Translations$evoru$whiteboard$ca whiteboard = _Translations$evoru$whiteboard$ca._(_root);
	@override late final _Translations$evoru$exportPdf$ca exportPdf = _Translations$evoru$exportPdf$ca._(_root);
	@override late final _Translations$evoru$cover$ca cover = _Translations$evoru$cover$ca._(_root);
	@override late final _Translations$evoru$penTuning$ca penTuning = _Translations$evoru$penTuning$ca._(_root);
}

// Path: home.tabs
class _Translations$home$tabs$ca extends Translations$home$tabs$en {
	_Translations$home$tabs$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get home => 'Inici';
	@override String get browse => 'Cerca';
	@override String get whiteboard => 'Document en Blanc';
	@override String get trash => 'Paperera';
	@override String get settings => 'Configuració';
}

// Path: home.titles
class _Translations$home$titles$ca extends Translations$home$titles$en {
	_Translations$home$titles$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get home => 'Notes recents';
	@override String get browse => 'Cerca';
	@override String get whiteboard => 'Folis en Blanc';
	@override String get settings => 'Paràmetres';
}

// Path: home.tooltips
class _Translations$home$tooltips$ca extends Translations$home$tooltips$en {
	_Translations$home$tooltips$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'Nova nota';
	@override String get exportNote => 'Exportar nota';
	@override String get showUpdateDialog => 'Mostrar diàlog de actualització';
}

// Path: home.create
class _Translations$home$create$ca extends Translations$home$create$en {
	_Translations$home$create$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'Nota Nova';
	@override String get importNote => 'Importar nota';
}

// Path: home.newFolder
class _Translations$home$newFolder$ca extends Translations$home$newFolder$en {
	_Translations$home$newFolder$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get newFolder => 'Carpeta Nova';
	@override String get folderName => 'Nom de Carpeta';
	@override String get create => 'Crear';
	@override String get folderNameEmpty => 'El "nom de carpeta" no pot ser inexistent';
	@override String get folderNameContainsSlash => 'El nom de carpeta no pot contenir cap barra (/)';
	@override String get folderNameExists => 'Carpeta ja existent';
}

// Path: home.renameNote
class _Translations$home$renameNote$ca extends Translations$home$renameNote$en {
	_Translations$home$renameNote$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get renameNote => 'Reanomenar nota';
	@override String get noteName => 'Nom de nota';
	@override String get rename => 'Reanomenar';
	@override String get noteNameEmpty => 'El nom de nota no pot romandre buit';
	@override String get noteNameExists => 'Ja existeix una nota amb aquest nom';
	@override String get noteNameForbiddenCharacters => 'El nom de la nota conté símbols no vàlids';
	@override String get noteNameReserved => 'Nom de nota reservat';
}

// Path: home.moveNote
class _Translations$home$moveNote$ca extends Translations$home$moveNote$en {
	_Translations$home$moveNote$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get moveNote => 'Moure nota';
	@override String moveNotes({required Object n}) => 'Moure ${n} notes';
	@override String moveName({required Object f}) => 'Mou ${f}';
	@override String get move => 'Moure';
	@override String renamedTo({required Object newName}) => 'La nota serà renombrada com a ${newName}';
	@override String get multipleRenamedTo => 'Les següents notes seràn reanomenades:';
	@override String numberRenamedTo({required Object n}) => '${n} notes seran reanomenades per evitar conflictes';
}

// Path: home.deleteNoteDialog
class _Translations$home$deleteNoteDialog$ca extends Translations$home$deleteNoteDialog$en {
	_Translations$home$deleteNoteDialog$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String confirmDelete({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('ca'))(n,
		one: 'Eliminar permanentment la nota seleccionada?',
		other: 'Eliminar permanentment les notes seleccionades?',
	);
	@override String deleteNotes({required Object n}) => 'Borrar ${n} notes';
	@override String deleteName({required Object f}) => 'Borrar ${f}';
	@override String get delete => 'Borrar';
}

// Path: home.renameFolder
class _Translations$home$renameFolder$ca extends Translations$home$renameFolder$en {
	_Translations$home$renameFolder$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get renameFolder => 'Reanomenar carpeta';
	@override String get folderName => 'Nom de carpeta';
	@override String get rename => 'Reanomena';
	@override String get folderNameEmpty => 'El nom de carpeta no pot romandre buit';
	@override String get folderNameContainsSlash => 'El nom de carpeta no pot contenir cap barra (/)';
	@override String get folderNameExists => 'Ja existeix una carpeta amb aquest nom';
}

// Path: home.deleteFolder
class _Translations$home$deleteFolder$ca extends Translations$home$deleteFolder$en {
	_Translations$home$deleteFolder$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get deleteFolder => 'Esborra carpeta';
	@override String deleteName({required Object f}) => 'Esborra ${f}';
	@override String get delete => 'Esborra';
	@override String get alsoDeleteContents => 'Esborra totes les notes d\'aquesta carpeta';
}

// Path: home.sort
class _Translations$home$sort$ca extends Translations$home$sort$en {
	_Translations$home$sort$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get sortBy => 'Classificar per';
	@override String get nameAToZ => 'Nom (de A a Z)';
	@override String get nameZToA => 'Nom (de la A a la Z)';
	@override String get lastModifiedNewToOld => 'Editats (Els més nous primer)';
	@override String get lastModifiedOldToNew => 'Editat (Del més antic al més recent)';
}

// Path: home.layout
class _Translations$home$layout$ca extends Translations$home$layout$en {
	_Translations$home$layout$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get layout => 'Disposició';
	@override String get masonryGrid => 'Grilla de maçoneria';
	@override String get simpleGrid => 'Grilla simple';
}

// Path: sentry.consent
class _Translations$sentry$consent$ca extends Translations$sentry$consent$en {
	_Translations$sentry$consent$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Vols ajudar a millorar Saber?';
	@override late final _Translations$sentry$consent$description$ca description = _Translations$sentry$consent$description$ca._(_root);
	@override late final _Translations$sentry$consent$answers$ca answers = _Translations$sentry$consent$answers$ca._(_root);
}

// Path: settings.prefCategories
class _Translations$settings$prefCategories$ca extends Translations$settings$prefCategories$en {
	_Translations$settings$prefCategories$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get general => 'General';
	@override String get writing => 'Escriptura';
	@override String get editor => 'Editor';
	@override String get performance => 'Performance';
	@override String get advanced => 'Avançat';
}

// Path: settings.prefLabels
class _Translations$settings$prefLabels$ca extends Translations$settings$prefLabels$en {
	_Translations$settings$prefLabels$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get locale => 'Llengua';
	@override String get layoutSize => 'Format';
	@override String get shouldCheckForUpdates => 'Comprova si hi ha actualitzacions disponibles per Evoru';
	@override String get shouldAlwaysAlertForUpdates => 'Actualitzacions més ràpides';
	@override String get allowInsecureConnections => 'Permet connexions no segures';
	@override String get appTheme => 'tema de l\'aplicació';
	@override String get platform => 'tipus de teme';
	@override String get customAccentColor => 'Color d\'accent personnalisée';
	@override String get hyperlegibleFont => 'font Atkinson Hyperlegible';
	@override String get editorToolbarAlignment => 'posició de la barra d\'herrament';
	@override String get editorToolbarShowInFullscreen => 'Mostra la barra degli strumenti in modalità schermo intero';
	@override String get editorAutoInvert => 'Inverter notes en mode obscur';
	@override String get preferGreyscale => 'Preferir colors en escala de grises';
	@override String get maxImageSize => 'Màxim mida de imatge';
	@override String get autoClearWhiteboardOnExit => 'Borrar automàticament la llista blanca';
	@override String get disableEraserAfterUse => 'Desactivar automáticamente el borrador';
	@override String get hideFingerDrawingToggle => 'Ocultar el interruptor de dibujo con el dedo';
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'Desactivar el dibujo con el dedo automáticamente';
	@override String get editorPromptRename => 'Prompt per a tu perrener les noves notes';
	@override String get recentColorsDontSavePresets => 'No guardar colores preestablecidos en colores recientes';
	@override String get recentColorsLength => 'Quines de color recents a almacenar';
	@override String get printPageIndicators => 'Imprime indicadors de pàgina';
	@override String get autosave => 'Auto-guardat';
	@override String get shapeRecognitionDelay => 'Retard de reconnaissance de forme';
	@override String get autoStraightenLines => 'Rectificar líneas automáticamente';
	@override String get customDataDir => 'Pàrador custom Saber';
	@override String get sentry => 'Informar errores';
}

// Path: settings.prefDescriptions
class _Translations$settings$prefDescriptions$ca extends Translations$settings$prefDescriptions$en {
	_Translations$settings$prefDescriptions$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override late final _Translations$settings$prefDescriptions$hideFingerDrawing$ca hideFingerDrawing = _Translations$settings$prefDescriptions$hideFingerDrawing$ca._(_root);
	@override late final _Translations$settings$prefDescriptions$sentry$ca sentry = _Translations$settings$prefDescriptions$sentry$ca._(_root);
	@override String get hyperlegibleFont => 'Increxeix la legibilitat per als usuaris amb baixa visió';
	@override String get allowInsecureConnections => '(No recomanhat) Permitir a Saber conectar a serveis amb certs autogenerades/no fiables';
	@override String get preferGreyscale => 'Per a dispositius e-ink';
	@override String get autoClearWhiteboardOnExit => 'Borra la llista blanca després de sortir de l\'aplicació';
	@override String get disableEraserAfterUse => 'Automàticament torna al bolífer després de utilitzar l\'efaçador';
	@override String get maxImageSize => 'Les images plus grandes seront compressées';
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'Desactiva el dibujo con el dedo cuando se detecta un lápiz óptico';
	@override String get editorPromptRename => 'Pots sempre poti rinominare le note in seguito';
	@override String get printPageIndicators => 'Mostra indicadors de pàgina en exports';
	@override String get autosave => 'Auto-guardat després d\'un retard curt, o mai';
	@override String get shapeRecognitionDelay => 'Quetre freqüentament actualitzar la previsualització de la forma';
	@override String get autoStraightenLines => 'Rectifica les línies llonges sense avoir a utilitzar el rotuli de forma';
	@override String get shouldAlwaysAlertForUpdates => 'Diga-me sobre as atualizações assim que estiverem disponíveis';
}

// Path: settings.themeModes
class _Translations$settings$themeModes$ca extends Translations$settings$themeModes$en {
	_Translations$settings$themeModes$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get system => 'Sistema';
	@override String get light => 'Llum';
	@override String get dark => 'Oscur';
}

// Path: settings.layoutSizes
class _Translations$settings$layoutSizes$ca extends Translations$settings$layoutSizes$en {
	_Translations$settings$layoutSizes$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get auto => 'Automàtic';
	@override String get phone => 'Telèfon';
	@override String get tablet => 'Tableta';
}

// Path: settings.accentColorPicker
class _Translations$settings$accentColorPicker$ca extends Translations$settings$accentColorPicker$en {
	_Translations$settings$accentColorPicker$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get pickAColor => 'Escoig un color';
}

// Path: settings.reset
class _Translations$settings$reset$ca extends Translations$settings$reset$en {
	_Translations$settings$reset$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Restaurar aquesta configuració?';
	@override String get button => 'Restaurar';
}

// Path: settings.customDataDir
class _Translations$settings$customDataDir$ca extends Translations$settings$customDataDir$en {
	_Translations$settings$customDataDir$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get cancel => 'Cancelar';
	@override String get select => 'Seleccionar';
	@override String get mustBeEmpty => 'La carpeta seleccionada debe estar vacía';
	@override String get mustBeDoneSyncing => 'Asegúrate de que la sincronización esté completa antes de cambiar la carpeta';
	@override String get unsupported => 'Aquesta funcició és actualment només per desenvolupadors. L\'ús d\'ella pot resultar en pèrdua de dades.';
}

// Path: login.form
class _Translations$login$form$ca extends Translations$login$form$en {
	_Translations$login$form$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override TextSpan agreeToPrivacyPolicy({required InlineSpanBuilder linkToPrivacyPolicy}) => TextSpan(children: [
		const TextSpan(text: 'Al iniciar sesión, aceptas la '),
		linkToPrivacyPolicy('Política de privacidad'),
		const TextSpan(text: '.'),
	]);
}

// Path: login.status
class _Translations$login$status$ca extends Translations$login$status$en {
	_Translations$login$status$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get loggedOut => 'Desconnectat';
	@override String get tapToLogin => 'Toca per iniciar la sessió amb Nextcloud';
	@override String hi({required Object u}) => 'Hola, ${u}!';
	@override String get almostDone => 'Pràcticament preparat per a sincronització, toca per finalitzar la connexió';
	@override String get loggedIn => 'Ingessat amb Nextcloud';
}

// Path: login.ncLoginStep
class _Translations$login$ncLoginStep$ca extends Translations$login$ncLoginStep$en {
	_Translations$login$ncLoginStep$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override late final _Translations$login$ncLoginStep$loginFlow$ca loginFlow = _Translations$login$ncLoginStep$loginFlow$ca._(_root);
	@override String get whereToStoreData => 'Escollreu on où voleu guardar els teus dades:';
	@override String get saberNcServer => 'Serveur Nextcloud de Saber';
	@override String get otherNcServer => 'Un servidor Nextcloud';
	@override String get serverUrl => 'URL del servidor';
	@override String get loginWithSaber => 'Inglesar amb Saber';
	@override String get loginWithNextcloud => 'Inglesar amb Nextcloud';
}

// Path: login.encLoginStep
class _Translations$login$encLoginStep$ca extends Translations$login$encLoginStep$en {
	_Translations$login$encLoginStep$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override List<dynamic> get encFaq => [
		_Translations$login$encLoginStep$encFaq$0$ca._(_root),
		_Translations$login$encLoginStep$encFaq$1$ca._(_root),
		_Translations$login$encLoginStep$encFaq$2$ca._(_root),
	];
	@override String get enterEncPassword => 'Per protegere i tuoi dati, inserisci la tua password di crittografia:';
	@override String get newToSaber => 'Nou en Saber? Simplement ingresa una nova contrasenya de cifratura.';
	@override String get encPassword => 'contraseña de cifrado';
	@override String get encFaqTitle => 'Preguntes freqüents';
	@override String get wrongEncPassword => 'Descodificació fallada amb la contrasenya proporcionada. Si us plau, intenteu introduir-la de nou.';
	@override String get connectionFailed => 'Vaixament va tenir lloc connectar-se al servidor. Si us plau, intenteu de nou més tard.';
}

// Path: profile.quickLinks
class _Translations$profile$quickLinks$ca extends Translations$profile$quickLinks$en {
	_Translations$profile$quickLinks$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get serverHomepage => 'pàgina d\'accés del servidor';
	@override String get deleteAccount => 'Borrar compte';
}

// Path: profile.faq.0
class _Translations$profile$faq$0$ca extends Translations$profile$faq$0$en {
	_Translations$profile$faq$0$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get q => 'Trobaré si perdré les mes notes si je me déconnecte ?';
}

// Path: editor.toolbar
class _Translations$editor$toolbar$ca extends Translations$editor$toolbar$en {
	_Translations$editor$toolbar$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get select => 'Seleccionar';
	@override String get photo => 'Imatge';
	@override String get text => 'Text';
	@override String get undo => 'Desfer';
	@override String get redo => 'Refer';
	@override String get export => 'exportar';
	@override String get exportAs => 'Exportar com a:';
	@override String get toggleColors => 'Alternar colors (Ctrl C)';
	@override String get toggleEraser => 'Alternar borrador (Ctrl E)';
	@override String get toggleFingerDrawing => 'Alternar dibuix amb el dita (Ctrl F)';
	@override String get fullscreen => 'Alternar pantalla completa (F11)';
}

// Path: editor.pens
class _Translations$editor$pens$ca extends Translations$editor$pens$en {
	_Translations$editor$pens$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get highlighter => 'Marcador';
	@override String get pencil => 'Llapis';
	@override String get fountainPen => 'Pluma estilográfica';
	@override String get ballpointPen => 'pluma';
	@override String get shapePen => 'bol de forma';
	@override String get laserPointer => 'Punter laser';
}

// Path: editor.penOptions
class _Translations$editor$penOptions$ca extends Translations$editor$penOptions$en {
	_Translations$editor$penOptions$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get size => 'Mida';
}

// Path: editor.colors
class _Translations$editor$colors$ca extends Translations$editor$colors$en {
	_Translations$editor$colors$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get colorPicker => 'Selector de color';
	@override String get dark => 'Fosc';
	@override String get light => 'Clar';
	@override String get black => 'Negre';
	@override String get darkGrey => 'Gris fosc';
	@override String get grey => 'Gris';
	@override String get lightGrey => 'Gris Clar';
	@override String get white => 'Blanc';
	@override String get red => 'Vermell';
	@override String get green => 'Verd';
	@override String get cyan => 'Cian';
	@override String get blue => 'Blau';
	@override String get yellow => 'Groc';
	@override String get purple => 'Porpra';
	@override String get pink => 'Rosa';
	@override String get orange => 'Taronja';
	@override String get pastelRed => 'Vermell Pastel';
	@override String get pastelPink => 'Rosa Pastel';
	@override String customBrightnessHue({required Object b, required Object h}) => 'Custom ${b} ${h}';
	@override String customHue({required Object h}) => 'Custom ${h}';
	@override String get pastelOrange => 'aranja pastel';
	@override String get pastelYellow => 'amarillo pastel';
	@override String get pastelGreen => 'verde pastel';
	@override String get pastelCyan => 'cian pastel';
	@override String get pastelBlue => 'blau marí';
	@override String get pastelPurple => 'lavanda pastel';
}

// Path: editor.imageOptions
class _Translations$editor$imageOptions$ca extends Translations$editor$imageOptions$en {
	_Translations$editor$imageOptions$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Opcions d\'imatge';
	@override String get download => 'Descarregar';
	@override String get setAsBackground => 'Usa-ho com a fons';
	@override String get removeAsBackground => 'Elimina-ho com a fons';
	@override String get delete => 'Esborra';
	@override String get invertible => 'Invertible';
}

// Path: editor.selectionBar
class _Translations$editor$selectionBar$ca extends Translations$editor$selectionBar$en {
	_Translations$editor$selectionBar$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get delete => 'Esborra';
	@override String get duplicate => 'Duplica';
}

// Path: editor.menu
class _Translations$editor$menu$ca extends Translations$editor$menu$en {
	_Translations$editor$menu$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get clearAllPages => 'Neteja tots els folis';
	@override String get duplicatePage => 'Duplicar foli';
	@override String get deletePage => 'Esborra foli';
	@override String get lineThickness => 'Gruix de la línia';
	@override String get lineThicknessDescription => 'Gruix de la línia del fons';
	@override String get backgroundPattern => 'Patró de fons';
	@override String get import => 'Importa';
	@override String get watchServer => 'Cerca actualitzacions disponibles al servidor';
	@override late final _Translations$editor$menu$boxFits$ca boxFits = _Translations$editor$menu$boxFits$ca._(_root);
	@override late final _Translations$editor$menu$bgPatterns$ca bgPatterns = _Translations$editor$menu$bgPatterns$ca._(_root);
	@override String clearPage({required Object page, required Object totalPages}) => 'Borrar pàgina ${page}/${totalPages}';
	@override String get insertPage => 'Insertar pàgina sota';
	@override String get lineHeight => 'altura de línea';
	@override String get lineHeightDescription => 'També controla el màxim de text per a les notes tapates.';
	@override String get backgroundImageFit => 'imatge de fons ajustat';
	@override String get watchServerReadOnly => 'L\'edició està desactivada mentre siva el servidor';
}

// Path: editor.photoPdfError
class _Translations$editor$photoPdfError$ca extends Translations$editor$photoPdfError$en {
	_Translations$editor$photoPdfError$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Error';
	@override String get message => 'No es possible afegir fitxers PDF com a imatge. Utilitza "${_root.editor.menu.import} > PDF" per això.';
}

// Path: editor.readOnlyBanner
class _Translations$editor$readOnlyBanner$ca extends Translations$editor$readOnlyBanner$en {
	_Translations$editor$readOnlyBanner$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Mode de Lectura';
	@override String get watchingServer => 'Actualmente se están buscando actualizaciones en el servidor. La edición está deshabilitada en este modo.';
	@override String get corrupted => 'Fallida la descàrre de la nota. Podria estar corrompuda o encara en descàrre.';
}

// Path: editor.versionTooNew
class _Translations$editor$versionTooNew$ca extends Translations$editor$versionTooNew$en {
	_Translations$editor$versionTooNew$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Aquesta nota va ser editada des d\'una versió més recent de Evoru';
	@override String get allowEditing => 'Habilitar edició';
	@override String get subtitle => 'L\'édition de cette note peut entraîner la perte d\'informations. Voulez-vous ignorer cela et éditer quand même ?';
}

// Path: editor.quill
class _Translations$editor$quill$ca extends Translations$editor$quill$en {
	_Translations$editor$quill$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get typeSomething => 'Escriu alguna cosa aquí…';
}

// Path: editor.hud
class _Translations$editor$hud$ca extends Translations$editor$hud$en {
	_Translations$editor$hud$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get unlockZoom => 'Desbloquejar Zoom';
	@override String get lockZoom => 'Fixar zoom';
	@override String get lockAxisAlignedPan => 'Fixar desplaçament com a horitzontal o vertical';
	@override String get unlockSingleFingerPan => 'Activar el paneo con un dedo';
	@override String get lockSingleFingerPan => 'Desactiva el paneo con un dedo';
	@override String get unlockAxisAlignedPan => 'Desbloquea el paneo a horizontal o vertical';
}

// Path: evoru.tutorial
class _Translations$evoru$tutorial$ca extends Translations$evoru$tutorial$en {
	_Translations$evoru$tutorial$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get skip => 'Omet';
	@override String get back => 'Enrere';
	@override String get next => 'Següent';
	@override String get viewTutorial => 'Veure el tutorial';
	@override String get signIn => 'Inicia sessió';
	@override String get optional => 'Opcional';
	@override String get step1Title => 'Gestos ràpids';
	@override String get step1Item1Title => 'Tocar i lliscar';
	@override String get step1Item1Body => 'Toca i llisca amb el dit per seleccionar sense canviar d\'eina.';
	@override String get step1Item2Title => 'Ratllar per esborrar';
	@override String get step1Item2Body => 'Ratlla sobre qualsevol traç per esborrar-lo a l\'instant.';
	@override String get step2Title => 'Formes intel·ligents';
	@override String get step2Item1Title => 'Quedar-se quiet';
	@override String get step2Item1Body => 'Queda\'t quiet un instant al final del traç per convertir-lo en una forma perfecta.';
	@override String get step2Item2Title => 'O fes servir el botó de formes automàtiques';
	@override String get step2Item2Body => 'Activa el botó de brillantors de la barra perquè corregeixi les formes automàticament en aixecar el llapis.';
	@override String get step3Title => 'Personalitza\'l a la teva manera';
	@override String get step3Body => 'Evoru té molts ajustos de personalització (gestos, eines, tema, interfície i més) per adaptar-lo exactament a com escrius.';
	@override String get step4Title => 'Sincronitza les teves notes';
	@override String get step4Body => 'Iniciar sessió amb Google sincronitza i fa còpia de seguretat de les teves notes entre dispositius. És totalment opcional.';
}

// Path: evoru.notebook
class _Translations$evoru$notebook$ca extends Translations$evoru$notebook$en {
	_Translations$evoru$notebook$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get addNotebook => '+ Quadern';
	@override String get addFolder => '+ Carpeta';
	@override String get newNotebookTitle => 'Quadern nou';
	@override String get newNotebookHint => 'Nom del quadern (p. ex., Física)';
	@override String get create => 'Crea';
}

// Path: evoru.trash
class _Translations$evoru$trash$ca extends Translations$evoru$trash$en {
	_Translations$evoru$trash$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Paperera';
	@override String titleWithCount({required Object n}) => 'Paperera (${n})';
	@override String get emptyAction => 'Buida la paperera';
	@override String get emptyTitle => 'La paperera és buida';
	@override String get emptySubtitle => 'Les notes suprimides es conserven durant 30 dies abans d\'eliminar-se permanentment.';
	@override String get emptyConfirmTitle => 'Buida la paperera';
	@override String get emptyConfirmBody => 'Totes les notes de la paperera local s\'eliminaran permanentment. Aquesta acció no es pot desfer.';
	@override String get emptyConfirmButton => 'Buida';
	@override String get emptiedSnack => 'S\'ha buidat la paperera';
	@override String get deleteForeverTitle => 'Suprimeix permanentment';
	@override String deleteForeverBody({required Object name}) => 'Vols suprimir "${name}" permanentment? Aquesta acció no es pot desfer.';
	@override String get deleteForeverButton => 'Suprimeix';
	@override String deletedForeverSnack({required Object name}) => 'S\'ha suprimit "${name}" permanentment';
	@override String get restoreTooltip => 'Restaura';
	@override String get deleteForeverTooltip => 'Suprimeix permanentment';
	@override String restoredSnack({required Object name}) => 'S\'ha restaurat "${name}"';
	@override String folderPrefix({required Object folder}) => 'Carpeta: ${folder}';
	@override String get rootFolderName => 'Inici';
	@override String get expiresToday => 'Caduca avui';
	@override String get daysLeftOne => 'Queda 1 dia';
	@override String daysLeftMany({required Object n}) => 'Queden ${n} dies';
	@override String get moveConfirmOne => 'La nota es mourà a la paperera i es podrà restaurar durant 30 dies.';
	@override String moveConfirmMany({required Object n}) => 'Les ${n} notes es mouran a la paperera i es podran restaurar durant 30 dies.';
	@override String movedOneSnack({required Object name}) => 'S\'ha mogut "${name}" a la paperera';
	@override String movedManySnack({required Object n}) => 'S\'han mogut ${n} notes a la paperera';
	@override String get undo => 'Desfés';
}

// Path: evoru.drive
class _Translations$evoru$drive$ca extends Translations$evoru$drive$en {
	_Translations$evoru$drive$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Còpia de seguretat a Google Drive';
	@override String get subtitle => 'Carpeta Evoru_Backup • MD5 incremental';
	@override String get sessionExpiredBanner => 'La teva sessió de Google ha caducat. Toca "Torna a connectar" per continuar fent còpies de seguretat.';
	@override String get statusExpired => 'Caducada';
	@override String get statusConnected => 'Connectat';
	@override String get signOutTooltip => 'Tanca la sessió';
	@override String get reconnectButton => 'Torna a connectar amb Google';
	@override String get backupNowButton => 'Sincronitza ara';
	@override String get restoreButton => 'Restaura des de Drive';
	@override String get signInDescription => 'Inicia sessió amb el teu compte de Google per fer còpies de seguretat dels quaderns automàticament i sense duplicats.';
	@override String get signInButton => 'Inicia sessió amb Google';
	@override String get wifiOnlySwitch => 'Fes còpies de seguretat només per Wi-Fi';
	@override String get trashOnDeleteSwitch => 'Envia també a la paperera de Drive en suprimir';
	@override String get lastBackupNever => 'Última còpia de seguretat: mai';
	@override String lastBackupAt({required Object date}) => 'Última còpia de seguretat: ${date}';
	@override String get msgMobileOnly => 'La còpia de seguretat a Google Drive només està disponible a Android/iOS.';
	@override String get msgSigningIn => 'S\'està iniciant la sessió amb Google...';
	@override String get msgConnectedFallback => 'Google Drive connectat';
	@override String msgConnectedAs({required Object email}) => 'Connectat com a ${email}';
	@override String msgSignInError({required Object error}) => 'Error en iniciar sessió: ${error}';
	@override String get msgSigningOut => 'S\'està tancant la sessió...';
	@override String get msgSignedOut => 'Sessió tancada';
	@override String get msgBackupInProgress => 'Ja hi ha una còpia de seguretat en curs.';
	@override String get msgOperationInProgress => 'Ja hi ha una operació en curs.';
	@override String get msgWaitingWifi => 'Esperant connexió Wi-Fi.';
	@override String get msgNoInternet => 'Sense connexió a internet.';
	@override String get msgWifiOnlyEnabled => 'El mode "Només Wi-Fi" està activat. Connecta\'t a una xarxa Wi-Fi.';
	@override String get msgPreparingBackup => 'Sincronitzant...';
	@override String get msgSessionExpiredRetry => 'La sessió de Google ha caducat. Torna a iniciar sessió.';
	@override String get msgSignInFirst => 'Inicia sessió amb Google primer.';
	@override String msgCheckingProgress({required Object current, required Object total}) => 'Comprovant ${current}/${total}...';
	@override String msgBackupSummary({required Object uploaded, required Object skipped}) => '${uploaded} pujats, ${skipped} sense canvis';
	@override String msgBackupSummaryErrors({required Object uploaded, required Object skipped, required Object failed}) => '${uploaded} pujats, ${skipped} sense canvis (${failed} amb error)';
	@override String get msgBackupConnectionError => 'Error de connexió en fer la còpia de seguretat a Drive.';
	@override String get msgSearchingBackup => 'Cercant còpia de seguretat a Drive...';
	@override String msgRestoringProgress({required Object current, required Object total}) => 'Restaurant ${current}/${total}...';
	@override String msgRestoreSummary({required Object downloaded, required Object skipped}) => '${downloaded} restaurats, ${skipped} al dia';
	@override String msgRestoreSummaryErrors({required Object downloaded, required Object skipped, required Object failed}) => '${downloaded} restaurats, ${skipped} al dia (${failed} amb error)';
	@override String get msgRestoreConnectionError => 'Error de connexió en restaurar des de Drive.';
}

// Path: evoru.settings
class _Translations$evoru$settings$ca extends Translations$evoru$settings$en {
	_Translations$evoru$settings$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get pureDarkTitle => 'Mode fosc pur (AMOLED)';
	@override String get pureDarkSubtitle => 'Fes servir fons negre pur (#000000) en mode fosc';
	@override String get accentBlue => 'Blau Evoru';
	@override String get accentCyan => 'Cian';
	@override String get accentGold => 'Or';
	@override String get toolsSection => 'Eines d\'Evoru';
	@override String get shapeAssistantTitle => 'Assistent de formes';
	@override String get shapeAssistantSubtitle => 'Converteix els traços mantinguts en formes editables';
	@override String get microGesturesTitle => 'Gestos ràpids';
	@override String get microGesturesSubtitle => 'Gargoteja o ratlla sobre els traços per esborrar-los a l\'instant';
	@override String get scribbleSensitivityTitle => 'Sensibilitat del gargot';
	@override String get scribbleSensitivitySensitive => 'Sensible';
	@override String get scribbleSensitivityNormal => 'Normal';
	@override String get scribbleSensitivityStrict => 'Estricta';
	@override String get stylusOnlyTitle => 'Mode només llapis en obrir';
	@override String get stylusOnlySubtitle => 'Desactiva el dibuix amb el dit en obrir una nota (rebuig del palmell)';
	@override String get rememberLastPageTitle => 'Recorda l\'última pàgina';
	@override String get rememberLastPageSubtitle => 'Torna automàticament a l\'última pàgina i posició de desplaçament de cada quadern';
	@override String get openLastNoteTitle => 'Obre l\'últim quadern en iniciar';
	@override String get openLastNoteSubtitle => 'Reprèn automàticament on ho vas deixar';
	@override String get showTopSyncButtonTitle => 'Botó de sincronització superior';
	@override String get showTopSyncButtonSubtitle => 'Mostra el botó de sincronització de Google Drive a la barra superior';
	@override String get experimentalSection => 'Experimental';
	@override String get experimentalPenTuningTitle => 'Ajustos de traç (Experimental)';
	@override String get experimentalPenTuningSubtitle => 'Habilita estabilització adaptativa, sensibilitat a la pressió i punta afilada al menú del llapis';
	@override String get defaultTemplateTitle => 'Plantilla predeterminada';
	@override String get defaultTemplateSubtitle => 'Patró de paper automàtic per als quaderns nous';
	@override String get patternNone => 'En blanc';
	@override String get patternLined => 'Ratllat';
	@override String get patternGrid => 'Quadriculat';
	@override String get patternDots => 'Puntejat';
	@override String get lineSpacingTitle => 'Interlineat';
	@override String get lineSpacingSubtitle => 'Espaiat predeterminat per als quaderns nous';
	@override String get customizeToolbarTitle => 'Personalitza la barra d\'eines';
	@override String get customizeToolbarSubtitle => 'Mostra o amaga eines secundàries (bolígraf, marcador, goma, llaç i desfer/refer es mantenen sempre actius)';
	@override String get toolPencil => 'Llapis de grafit';
	@override String get toolLaser => 'Punter làser';
	@override String get toolPhoto => 'Insereix una imatge';
	@override String get toolText => 'Text';
	@override String get toolFullscreen => 'Pantalla completa';
	@override String get paperColorTitle => 'Color de paper predeterminat';
	@override String get paperColorSubtitle => 'To de fons per als quaderns nous';
	@override String get paperColorWhite => 'Blanc';
	@override String get paperColorCream => 'Crema';
	@override String get paperColorWarmYellow => 'Bloc groc';
	@override String get paperColorSoftGray => 'Gris suau';
	@override String get paperColorIceBlue => 'Blau gel';
	@override String get patternIntensityTitle => 'Contrast de les línies del patró';
	@override String get patternIntensitySubtitle => 'Visibilitat de les línies i els punts de fons';
	@override String get intensitySoft => 'Suau';
	@override String get intensityNormal => 'Normal';
	@override String get intensityBold => 'Marcat';
	@override String get lineThicknessTitle => 'Gruix de línia predeterminat';
	@override String get receiveBetaUpdatesTitle => 'Rebre versions Beta (Desenvolupadors)';
	@override String get receiveBetaUpdatesSubtitle => 'Permet baixar versions preliminars de prova abans del llançament estable';
	@override String get checkForUpdatesTitle => 'Cerca actualitzacions';
	@override String checkForUpdatesSubtitle({required Object version, required Object channel}) => 'Versió v${version} • Canal: ${channel}';
	@override String get updateChannelStable => 'Estable';
	@override String get updateChannelBeta => 'Beta';
	@override String get checkingForUpdates => 'S\'estan cercant actualitzacions...';
	@override String upToDate({required Object version}) => 'Ja tens l\'última versió (v${version})';
	@override String get updateCheckError => 'No s\'han pogut cercar actualitzacions. Comprova la connexió a internet.';
	@override String get updateAvailableTitle => 'Actualització disponible';
	@override String updateSizeLabel({required Object size}) => 'Mida: ${size} MB';
	@override String get updateDownloadAndInstall => 'Baixa i instal·la';
	@override String get updateDownloading => 'S\'està baixant l\'actualització...';
	@override String updateDownloadProgress({required Object downloaded, required Object total, required Object percent}) => '${downloaded} / ${total} MB (${percent}%)';
	@override String get updateDownloadCancelled => 'Baixada cancel·lada';
	@override String updateDownloadError({required Object error}) => 'Error en la baixada: ${error}';
	@override String get updatePermissionNeeded => 'Activa «Permet des d\'aquesta font» a la configuració d\'Android i torna a tocar Instal·la.';
	@override String get updateOpenSettings => 'Obre la configuració';
	@override String get updateInstallNow => 'Instal·la';
	@override String get updateCancel => 'Cancel·la';
	@override String get updateClose => 'Tanca';
	@override String get updateLater => 'Més tard';
	@override String get notifyUpdatesTitle => 'Notifica noves actualitzacions';
	@override String get notifyUpdatesSubtitle => 'Comprova periòdicament en segon pla i avisa quan hi hagi una nova versió';
	@override String get updateMissingBetaApkWarning => 'Avís: aquesta versió no inclou un APK Beta. Si instal·les la versió Estable, desapareixerà la secció Experimental fins que tornis a instal·lar una Beta.';
	@override String get lenovoStylusButtonTitle => 'Botó del Lenovo Tab Pen Plus';
	@override String get lenovoStylusButtonSubtitle => 'Mantingues premut per a la goma temporal, doble clic per al llaç';
	@override String get fingerTapDragLassoTitle => 'Gest de llaç amb el dit: toca + arrossega';
	@override String get fingerTapDragLassoSubtitle => 'Toca un cop i tot seguit toca i arrossega amb un dit per al llaç instantani';
	@override String get canonicalArrowMoldTitle => 'Motlle automàtic de fletxes';
	@override String get canonicalArrowMoldSubtitle => 'En connectar el pal i la punta, substitueix el cap per una punta de fletxa simètrica estàndard. Desactivat: manté la mida i l’angle exactes del «<» que has dibuixat';
	@override String get squareLineCapsTitle => 'Puntes quadrades en línies i formes';
	@override String get squareLineCapsSubtitle => 'Utilitza extrems i cantonades quadrades de 90° en noves línies, formes i taules';
	@override String get laserFadeTitle => 'Temps del làser';
	@override String get laserFadeSubtitle => 'Quant de temps es manté el traç làser abans de començar a desaparèixer';
	@override String get recolorPenAutoOpenColorBarTitle => 'Obre els colors automàticament amb el pinzell de canvi de color';
	@override String get recolorPenAutoOpenColorBarSubtitle => 'Si està desactivat, activa el pinzell sense obrir la paleta per triar el color des del botó de colors';
	@override String get whiteboardScreenConstantInkTitle => 'Mida de tinta adaptativa a la pissarra infinita';
	@override String get whiteboardScreenConstantInkSubtitle => 'Manté els nous traços amb un gruix visualment constant a la pantalla independentment del zoom';
}

// Path: evoru.patterns
class _Translations$evoru$patterns$ca extends Translations$evoru$patterns$en {
	_Translations$evoru$patterns$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get graph => 'Graella tècnica';
	@override String get isometric => 'Isomètric';
	@override String get twoColumns => 'Dues columnes';
	@override String get checklist => 'Llista de verificació';
	@override String get planner => 'Planificador setmanal';
}

// Path: evoru.shapes
class _Translations$evoru$shapes$ca extends Translations$evoru$shapes$en {
	_Translations$evoru$shapes$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get line => 'Línia';
	@override String get arrow => 'Fletxa';
	@override String get rectangle => 'Rectangle';
	@override String get circle => 'Cercle';
	@override String get triangle => 'Triangle';
	@override String get rhombus => 'Rombe';
}

// Path: evoru.editor
class _Translations$evoru$editor$ca extends Translations$evoru$editor$en {
	_Translations$evoru$editor$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get loadingNote => 'Carregant nota...';
	@override String get tableChip => 'Taula';
	@override String get insertTableTitle => 'Insereix taula';
	@override String get rowsLabel => 'Files:';
	@override String get columnsLabel => 'Columnes:';
	@override String get insertButton => 'Insereix';
	@override String get eraserStroke => 'Traç';
	@override String get eraserPrecise => 'Precís';
	@override String get resizeTooltip => 'Redimensiona';
	@override String get hideToolbarTooltip => 'Amaga la barra';
	@override String get showToolbarLabel => 'Eines';
	@override String get autoShapeOnLiftTooltip => 'Autoformes en aixecar';
	@override String get recolorPenTooltip => 'Canvia el color de la tinta';
	@override String get recolorPenSize => 'Mida de la punta';
	@override String get selectModeLasso => 'Llaç lliure';
	@override String get selectModeRectangle => 'Selecció rectangular';
}

// Path: evoru.whiteboard
class _Translations$evoru$whiteboard$ca extends Translations$evoru$whiteboard$en {
	_Translations$evoru$whiteboard$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get modeInfinite => 'Infinita';
	@override String get modeA4 => 'Full A4';
	@override String get resetCenterTooltip => 'Torna al centre';
	@override String get clearBoardTitle => 'Neteja la pissarra';
	@override String get clearBoardConfirm => 'Segur que vols esborrar tots els traços de la pissarra infinita?';
	@override String get clearBoardConfirmA4 => 'Segur que vols esborrar tot el contingut del full A4?';
	@override String get clearBoardAction => 'Neteja';
	@override String get saveAsNoteTitle => 'Desa com a nota';
	@override String get nothingToSave => 'No hi ha res per desar';
	@override String get noteNameLabel => 'Nom de la nota';
	@override String get clearAfterSave => 'Neteja la pissarra després de desar';
	@override String get saveAction => 'Desa';
	@override String savedAsSnack({required Object name}) => 'Desada com a "${name}"';
	@override String get defaultNotePrefix => 'Pissarra';
}

// Path: evoru.exportPdf
class _Translations$evoru$exportPdf$ca extends Translations$evoru$exportPdf$en {
	_Translations$evoru$exportPdf$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Exporta a PDF';
	@override String get titleImages => 'Exporta com a imatges';
	@override String pageCount({required Object n}) => 'Aquest document té ${n} pàgines.';
	@override String get mergeAllInOnePdf => 'Uneix totes les pàgines en un sol PDF';
	@override String get mergeSelectedInOnePdf => 'Uneix les pàgines seleccionades en un sol PDF';
	@override String get fileNameLabel => 'Nom del fitxer';
	@override String get selectPagesHint => 'Toca les pàgines que vols exportar:';
	@override String get pagesHint => 'Pàgines (ex: 1, 3, 5-8)';
	@override String currentPageOnly({required Object n}) => 'Només pàg. ${n}';
	@override String get exportButton => 'Exporta';
}

// Path: evoru.cover
class _Translations$evoru$cover$ca extends Translations$evoru$cover$en {
	_Translations$evoru$cover$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Personalitza la portada';
	@override String get colorLabel => 'Color de tapa:';
	@override String get pickPhoto => 'Tria foto';
	@override String get removePhoto => 'Treu foto';
	@override String get closeButton => 'Tanca';
	@override String get notebookBadge => 'QUADERN';
}

// Path: evoru.penTuning
class _Translations$evoru$penTuning$ca extends Translations$evoru$penTuning$en {
	_Translations$evoru$penTuning$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ajustos de traç';
	@override String get stabilization => 'Estabilització';
	@override String get pressureSensitivity => 'Sensibilitat a la pressió';
	@override String get taper => 'Punta afilada';
	@override String get reset => 'Restableix';
}

// Path: sentry.consent.description
class _Translations$sentry$consent$description$ca extends Translations$sentry$consent$description$en {
	_Translations$sentry$consent$description$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get currentlyOff => 'Si acceptesu, els informes d\'errors s\'activaran un cop reiniciada l\'app';
	@override TextSpan learnMoreInPrivacyPolicy({required InlineSpanBuilder link}) => TextSpan(children: [
		const TextSpan(text: 'Més informació a '),
		link('privacy policy'),
		const TextSpan(text: '.'),
	]);
	@override String get question => 'T\'agria que raporti errors inesperades mà automaticament? Això m\'ajuda a identificar i a classar problemes més ràpid.';
	@override String get scope => 'Els informes podem contenir informació sobre l\'error i el teu dispositiu. He fet cada esforç per filtrar els dades personals, però algunes poden quedar.';
	@override String get currentlyOn => 'Si revoca el consentimiento, por favor reinicia la aplicación para deshabilitar la notificación de errores.';
}

// Path: sentry.consent.answers
class _Translations$sentry$consent$answers$ca extends Translations$sentry$consent$answers$en {
	_Translations$sentry$consent$answers$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get yes => 'Sí';
	@override String get no => 'No';
	@override String get later => 'Demana-m\'ho en un altre moment';
}

// Path: settings.prefDescriptions.hideFingerDrawing
class _Translations$settings$prefDescriptions$hideFingerDrawing$ca extends Translations$settings$prefDescriptions$hideFingerDrawing$en {
	_Translations$settings$prefDescriptions$hideFingerDrawing$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get shown => 'Prevén el cambio accidental';
	@override String get fixedOn => 'El dibujado del dedo está fijado como habilitado';
	@override String get fixedOff => 'El dibujado del dedo está fijado como deshabilitado';
}

// Path: settings.prefDescriptions.sentry
class _Translations$settings$prefDescriptions$sentry$ca extends Translations$settings$prefDescriptions$sentry$en {
	_Translations$settings$prefDescriptions$sentry$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get active => 'Actiu';
	@override String get inactive => 'Inactiu';
	@override String get activeUntilRestart => 'Actiu fins a que reinicies l\'aplicació';
	@override String get inactiveUntilRestart => 'Inactiu fins que reinicies l\'aplicació';
}

// Path: login.ncLoginStep.loginFlow
class _Translations$login$ncLoginStep$loginFlow$ca extends Translations$login$ncLoginStep$loginFlow$en {
	_Translations$login$ncLoginStep$loginFlow$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get pleaseAuthorize => 'Permeta a Saber accedir a la teva compte de Nextcloud';
	@override String get followPrompts => 'Si us plauseguda les instruccions a l\'interfície de Nextcloud';
	@override String get browserDidntOpen => 'La pàgina de connexió no s\'ha obert? Clic aquí';
}

// Path: login.encLoginStep.encFaq.0
class _Translations$login$encLoginStep$encFaq$0$ca extends Translations$login$encLoginStep$encFaq$0$en {
	_Translations$login$encLoginStep$encFaq$0$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get q => 'Què és una contrasenya de cifratge? Per què utilitzar dues contrasenyes?';
	@override String get a => 'La contrasenya de Nextcloud es la que se utiliza para acceder a la nube. La contrasenya de cifrado "scrambles" tus datos antes de que lleguen a la nube.\nIncluso si alguien obtiene acceso a tu cuenta de Nextcloud, tus notas seguirán a salvo y cifradas con una contraseña separada. Esto te proporciona una segunda capa de seguridad para proteger tus datos.\nNadie puede acceder a tus notas en el servidor sin tu contraseña de cifrado, pero esto también significa que si olvidas tu contraseña de cifrado, perderás el acceso a tus datos.';
}

// Path: login.encLoginStep.encFaq.1
class _Translations$login$encLoginStep$encFaq$1$ca extends Translations$login$encLoginStep$encFaq$1$en {
	_Translations$login$encLoginStep$encFaq$1$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get q => 'No he menet altrepass de cifratge fins ara. On l\'obtenc?';
	@override String get a => 'Escoll un nou contrasen de cifratge i introduïu-lo a la sota.\nSaber generarà les teves clau de cifratge automàticament a partir d\'aquest contrasen.';
}

// Path: login.encLoginStep.encFaq.2
class _Translations$login$encLoginStep$encFaq$2$ca extends Translations$login$encLoginStep$encFaq$2$en {
	_Translations$login$encLoginStep$encFaq$2$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get q => 'Pucso el mate de la teva compte de Nextcloud?';
	@override String get a => 'Sí, pero ten en cuenta que sería más fácil para el administrador del servidor o alguien más acceder a tus notas si obtienen acceso a tu cuenta de Nextcloud.';
}

// Path: editor.menu.boxFits
class _Translations$editor$menu$boxFits$ca extends Translations$editor$menu$boxFits$en {
	_Translations$editor$menu$boxFits$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get fill => 'Estirar';
	@override String get cover => 'Tapa';
	@override String get contain => 'Conténhir';
}

// Path: editor.menu.bgPatterns
class _Translations$editor$menu$bgPatterns$ca extends Translations$editor$menu$bgPatterns$en {
	_Translations$editor$menu$bgPatterns$ca._(TranslationsCa root) : this._root = root, super.internal(root);

	final TranslationsCa _root; // ignore: unused_field

	// Translations
	@override String get grid => 'Graella';
	@override String get dots => 'Punts';
	@override String get none => 'Blanc';
	@override String get college => 'regla de college';
	@override String get collegeRtl => 'Regla de colegio (Inversa)';
	@override String get lined => 'Línea';
	@override String get staffs => 'Personal</td>';
	@override String get tablature => 'Tablatura';
	@override String get cornell => 'Cornell';
}
