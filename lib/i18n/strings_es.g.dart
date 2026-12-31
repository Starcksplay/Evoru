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
class TranslationsEs extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsEs({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.es,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver);

	/// Metadata for the translations of <es>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final TranslationsEs _root = this; // ignore: unused_field

	@override 
	TranslationsEs $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsEs(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$common$es common = _Translations$common$es._(_root);
	@override late final _Translations$home$es home = _Translations$home$es._(_root);
	@override late final _Translations$sentry$es sentry = _Translations$sentry$es._(_root);
	@override late final _Translations$settings$es settings = _Translations$settings$es._(_root);
	@override late final _Translations$logs$es logs = _Translations$logs$es._(_root);
	@override late final _Translations$login$es login = _Translations$login$es._(_root);
	@override late final _Translations$profile$es profile = _Translations$profile$es._(_root);
	@override late final _Translations$appInfo$es appInfo = _Translations$appInfo$es._(_root);
	@override late final _Translations$update$es update = _Translations$update$es._(_root);
	@override late final _Translations$editor$es editor = _Translations$editor$es._(_root);
	@override late final _Translations$evoru$es evoru = _Translations$evoru$es._(_root);
}

// Path: common
class _Translations$common$es extends Translations$common$en {
	_Translations$common$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get done => 'Hecho';
	@override String get continueBtn => 'Continuar';
	@override String get cancel => 'Cancelar';
}

// Path: home
class _Translations$home$es extends Translations$home$en {
	_Translations$home$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override late final _Translations$home$tabs$es tabs = _Translations$home$tabs$es._(_root);
	@override late final _Translations$home$titles$es titles = _Translations$home$titles$es._(_root);
	@override late final _Translations$home$tooltips$es tooltips = _Translations$home$tooltips$es._(_root);
	@override late final _Translations$home$create$es create = _Translations$home$create$es._(_root);
	@override String get welcome => 'Te damos la bienvenida a Evoru';
	@override String get invalidFormat => 'El archivo que seleccionaste no es válido. Por favor, selecciona un archivo .sbn, .sbn2, .sba or .pdf.';
	@override String get noFiles => 'No se ha encontrado ninguna nota';
	@override String get noPreviewAvailable => 'Vista previa no disponible';
	@override String get createNewNote => 'Presiona el botón + para crear una nueva nota';
	@override String get backFolder => 'Volver a la carpeta anterior';
	@override late final _Translations$home$newFolder$es newFolder = _Translations$home$newFolder$es._(_root);
	@override late final _Translations$home$renameNote$es renameNote = _Translations$home$renameNote$es._(_root);
	@override late final _Translations$home$moveNote$es moveNote = _Translations$home$moveNote$es._(_root);
	@override String get deleteNote => 'Eliminar nota';
	@override late final _Translations$home$deleteNoteDialog$es deleteNoteDialog = _Translations$home$deleteNoteDialog$es._(_root);
	@override late final _Translations$home$renameFolder$es renameFolder = _Translations$home$renameFolder$es._(_root);
	@override late final _Translations$home$deleteFolder$es deleteFolder = _Translations$home$deleteFolder$es._(_root);
	@override late final _Translations$home$sort$es sort = _Translations$home$sort$es._(_root);
	@override late final _Translations$home$layout$es layout = _Translations$home$layout$es._(_root);
}

// Path: sentry
class _Translations$sentry$es extends Translations$sentry$en {
	_Translations$sentry$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override late final _Translations$sentry$consent$es consent = _Translations$sentry$consent$es._(_root);
}

// Path: settings
class _Translations$settings$es extends Translations$settings$en {
	_Translations$settings$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override late final _Translations$settings$prefCategories$es prefCategories = _Translations$settings$prefCategories$es._(_root);
	@override late final _Translations$settings$prefLabels$es prefLabels = _Translations$settings$prefLabels$es._(_root);
	@override late final _Translations$settings$prefDescriptions$es prefDescriptions = _Translations$settings$prefDescriptions$es._(_root);
	@override late final _Translations$settings$themeModes$es themeModes = _Translations$settings$themeModes$es._(_root);
	@override late final _Translations$settings$layoutSizes$es layoutSizes = _Translations$settings$layoutSizes$es._(_root);
	@override late final _Translations$settings$accentColorPicker$es accentColorPicker = _Translations$settings$accentColorPicker$es._(_root);
	@override String get systemLanguage => 'Idioma del sistema';
	@override List<String> get axisDirections => [
		'Arriba',
		'Derecha',
		'Abajo',
		'Izquierda',
	];
	@override late final _Translations$settings$reset$es reset = _Translations$settings$reset$es._(_root);
	@override late final _Translations$settings$customDataDir$es customDataDir = _Translations$settings$customDataDir$es._(_root);
	@override String get autosaveDisabled => 'Nunca';
	@override String get shapeRecognitionDisabled => 'Nunca';
	@override String get openDataDir => 'Abrir carpeta de Evoru';
	@override String get resyncEverything => 'Resync todo';
}

// Path: logs
class _Translations$logs$es extends Translations$logs$en {
	_Translations$logs$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get useTheApp => 'Los registros aparecerán aquí mientras usa la aplicación';
	@override String get logs => 'Registros';
	@override String get viewLogs => 'Ver registros';
	@override String get debuggingInfo => 'Los registros contienen información útil para la depuración y el desarrollo.';
	@override String get noLogs => '¡Aquí no hay registros!';
}

// Path: login
class _Translations$login$es extends Translations$login$en {
	_Translations$login$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Iniciar sesión';
	@override late final _Translations$login$form$es form = _Translations$login$form$es._(_root);
	@override TextSpan signup({required InlineSpanBuilder linkToSignup}) => TextSpan(children: [
		const TextSpan(text: '¿Aún no tienes una cuenta? ¡'),
		linkToSignup('Regístrate ahora'),
		const TextSpan(text: '!'),
	]);
	@override late final _Translations$login$status$es status = _Translations$login$status$es._(_root);
	@override late final _Translations$login$ncLoginStep$es ncLoginStep = _Translations$login$ncLoginStep$es._(_root);
	@override late final _Translations$login$encLoginStep$es encLoginStep = _Translations$login$encLoginStep$es._(_root);
	@override TextSpan notYou({required InlineSpanBuilder undoLogin}) => TextSpan(children: [
		undoLogin('No tú'),
	]);
}

// Path: profile
class _Translations$profile$es extends Translations$profile$en {
	_Translations$profile$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Mi perfil';
	@override String get logout => 'Cerrar sesión';
	@override late final _Translations$profile$quickLinks$es quickLinks = _Translations$profile$quickLinks$es._(_root);
	@override List<dynamic> get faq => [
		_Translations$profile$faq$0$es._(_root),
		_Translations$profile$faq$1$es._(_root),
		_Translations$profile$faq$2$es._(_root),
		_Translations$profile$faq$3$es._(_root),
	];
	@override String quotaUsage({required Object used, required Object total, required Object percent}) => 'Estás usando ${used} de ${total} (${percent}%)';
	@override String get connectedTo => 'Conectado a';
	@override String get faqTitle => 'Preguntas frecuentes';
	@override String quotaUsageUncapped({required Object used}) => 'Estás usando ${used}';
}

// Path: appInfo
class _Translations$appInfo$es extends Translations$appInfo$en {
	_Translations$appInfo$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String licenseNotice({required Object buildYear}) => 'Evoru — Basado en Saber (GPLv3) • Copyright © 2022-${buildYear} Adil Hanney\nEste programa no tiene ninguna garantía. Es un software libre, y se puede redistribuir bajo ciertas condiciones.';
	@override String get debug => 'DEBUG';
	@override String get sponsorButton => 'Toca aquí para patrocinarme o comprar más almacenamiento';
	@override String get licenseButton => 'Toca aquí para ver más información sobre la licencia';
	@override String get privacyPolicyButton => 'Toca aquí para ver nuestra política de privacidad';
}

// Path: update
class _Translations$update$es extends Translations$update$en {
	_Translations$update$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get updateAvailable => 'Actualización disponible';
	@override String get updateAvailableDescription => 'Hay una nueva versión de la aplicación disponible. Novedades en esta versión:';
	@override String get update => 'Actualizar';
	@override String get downloadNotAvailableYet => 'La descarga aún no está disponible para su plataforma. Vuelve a consultar en breve.';
}

// Path: editor
class _Translations$editor$es extends Translations$editor$en {
	_Translations$editor$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override late final _Translations$editor$toolbar$es toolbar = _Translations$editor$toolbar$es._(_root);
	@override late final _Translations$editor$pens$es pens = _Translations$editor$pens$es._(_root);
	@override late final _Translations$editor$penOptions$es penOptions = _Translations$editor$penOptions$es._(_root);
	@override late final _Translations$editor$colors$es colors = _Translations$editor$colors$es._(_root);
	@override late final _Translations$editor$imageOptions$es imageOptions = _Translations$editor$imageOptions$es._(_root);
	@override late final _Translations$editor$selectionBar$es selectionBar = _Translations$editor$selectionBar$es._(_root);
	@override late final _Translations$editor$menu$es menu = _Translations$editor$menu$es._(_root);
	@override late final _Translations$editor$photoPdfError$es photoPdfError = _Translations$editor$photoPdfError$es._(_root);
	@override late final _Translations$editor$readOnlyBanner$es readOnlyBanner = _Translations$editor$readOnlyBanner$es._(_root);
	@override late final _Translations$editor$versionTooNew$es versionTooNew = _Translations$editor$versionTooNew$es._(_root);
	@override late final _Translations$editor$quill$es quill = _Translations$editor$quill$es._(_root);
	@override late final _Translations$editor$hud$es hud = _Translations$editor$hud$es._(_root);
	@override String get pages => 'Páginas';
	@override String get untitled => 'Sin título';
	@override String get needsToSaveBeforeExiting => 'Guardando los cambios… Puedes salir del editor de forma segura cuando se haya guardado todo';
}

// Path: evoru
class _Translations$evoru$es extends Translations$evoru$en {
	_Translations$evoru$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get basedOnSaber => 'Basado en Saber (GPLv3)';
	@override late final _Translations$evoru$tutorial$es tutorial = _Translations$evoru$tutorial$es._(_root);
	@override late final _Translations$evoru$notebook$es notebook = _Translations$evoru$notebook$es._(_root);
	@override late final _Translations$evoru$trash$es trash = _Translations$evoru$trash$es._(_root);
	@override late final _Translations$evoru$drive$es drive = _Translations$evoru$drive$es._(_root);
	@override late final _Translations$evoru$settings$es settings = _Translations$evoru$settings$es._(_root);
	@override late final _Translations$evoru$patterns$es patterns = _Translations$evoru$patterns$es._(_root);
	@override late final _Translations$evoru$shapes$es shapes = _Translations$evoru$shapes$es._(_root);
	@override late final _Translations$evoru$editor$es editor = _Translations$evoru$editor$es._(_root);
	@override late final _Translations$evoru$whiteboard$es whiteboard = _Translations$evoru$whiteboard$es._(_root);
	@override late final _Translations$evoru$exportPdf$es exportPdf = _Translations$evoru$exportPdf$es._(_root);
	@override late final _Translations$evoru$cover$es cover = _Translations$evoru$cover$es._(_root);
	@override late final _Translations$evoru$penTuning$es penTuning = _Translations$evoru$penTuning$es._(_root);
}

// Path: home.tabs
class _Translations$home$tabs$es extends Translations$home$tabs$en {
	_Translations$home$tabs$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get home => 'Inicio';
	@override String get browse => 'Carpetas';
	@override String get whiteboard => 'Pizarra';
	@override String get trash => 'Papelera';
	@override String get settings => 'Configuración';
}

// Path: home.titles
class _Translations$home$titles$es extends Translations$home$titles$en {
	_Translations$home$titles$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get home => 'Notas recientes';
	@override String get browse => 'Carpetas';
	@override String get whiteboard => 'Pizarra';
	@override String get settings => 'Configuración';
}

// Path: home.tooltips
class _Translations$home$tooltips$es extends Translations$home$tooltips$en {
	_Translations$home$tooltips$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'Crear nota';
	@override String get showUpdateDialog => 'Mostrar cuadro de diálogo de actualizaciónes';
	@override String get exportNote => 'Exportar nota';
}

// Path: home.create
class _Translations$home$create$es extends Translations$home$create$en {
	_Translations$home$create$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'Nueva nota';
	@override String get importNote => 'Importar nota';
}

// Path: home.newFolder
class _Translations$home$newFolder$es extends Translations$home$newFolder$en {
	_Translations$home$newFolder$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get newFolder => 'Nueva carpeta';
	@override String get folderName => 'Nombre de la carpeta';
	@override String get create => 'Crear';
	@override String get folderNameEmpty => 'El nombre de la carpeta no puede estar vacío';
	@override String get folderNameContainsSlash => 'El nombre de la carpeta no puede contener una barra vertical';
	@override String get folderNameExists => 'Ya existe una carpeta con este nombre';
}

// Path: home.renameNote
class _Translations$home$renameNote$es extends Translations$home$renameNote$en {
	_Translations$home$renameNote$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get renameNote => 'Renombrar nota';
	@override String get noteName => 'Nombre de la nota';
	@override String get rename => 'Renombrar';
	@override String get noteNameEmpty => 'El nombre de la nota no puede estar vacío';
	@override String get noteNameExists => 'Ya existe una nota con este nombre';
	@override String get noteNameForbiddenCharacters => 'El nombre contiene caracteres no permitidos';
	@override String get noteNameReserved => 'Nombre reservado';
}

// Path: home.moveNote
class _Translations$home$moveNote$es extends Translations$home$moveNote$en {
	_Translations$home$moveNote$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get moveNote => 'Mover nota';
	@override String moveNotes({required Object n}) => 'Mover ${n} notas';
	@override String moveName({required Object f}) => 'Mover ${f}';
	@override String get move => 'Mover';
	@override String renamedTo({required Object newName}) => 'Se renombrará la nota a ${newName}';
	@override String get multipleRenamedTo => 'Renombrar las siguientes notas:';
	@override String numberRenamedTo({required Object n}) => '${n} notas serán renombradas para evitar conflictos';
}

// Path: home.deleteNoteDialog
class _Translations$home$deleteNoteDialog$es extends Translations$home$deleteNoteDialog$en {
	_Translations$home$deleteNoteDialog$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String deleteNotes({required Object n}) => 'Eliminar ${n} notas';
	@override String deleteName({required Object f}) => 'Eliminar ${f}';
	@override String confirmDelete({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('es'))(n,
		one: 'Eliminar permanentemente la nota seleccionada?',
		other: '¿Desea eliminar la nota seleccionada de forma permanente?',
	);
	@override String get delete => 'Eliminar';
}

// Path: home.renameFolder
class _Translations$home$renameFolder$es extends Translations$home$renameFolder$en {
	_Translations$home$renameFolder$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get renameFolder => 'Renombrar carpeta';
	@override String get folderName => 'Nombre de la carpeta';
	@override String get rename => 'Renombrar';
	@override String get folderNameEmpty => 'El nombre de la carpeta no puede estar vacío';
	@override String get folderNameContainsSlash => 'El nombre de la carpeta no puede contener una barra (/)';
	@override String get folderNameExists => 'Ya existe una carpeta con este nombre';
}

// Path: home.deleteFolder
class _Translations$home$deleteFolder$es extends Translations$home$deleteFolder$en {
	_Translations$home$deleteFolder$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get deleteFolder => 'Eliminar carpeta';
	@override String deleteName({required Object f}) => 'Eliminar ${f}';
	@override String get delete => 'Eliminar';
	@override String get alsoDeleteContents => 'Eliminar también las notas guardadas dentro de la carpeta';
}

// Path: home.sort
class _Translations$home$sort$es extends Translations$home$sort$en {
	_Translations$home$sort$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get sortBy => 'Ordenar por';
	@override String get nameAToZ => 'Nombre (A-Z)';
	@override String get nameZToA => 'Nombre (Z-A)';
	@override String get lastModifiedNewToOld => 'Editado (Nuevos primero)';
	@override String get lastModifiedOldToNew => 'Editado (Antiguos primero)';
}

// Path: home.layout
class _Translations$home$layout$es extends Translations$home$layout$en {
	_Translations$home$layout$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get simpleGrid => 'Cuadricula simple';
	@override String get layout => 'Diseño de página';
	@override String get masonryGrid => 'Cuadrícula de mampostería';
}

// Path: sentry.consent
class _Translations$sentry$consent$es extends Translations$sentry$consent$en {
	_Translations$sentry$consent$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => '¿Quieres mejorar Evoru?';
	@override late final _Translations$sentry$consent$description$es description = _Translations$sentry$consent$description$es._(_root);
	@override late final _Translations$sentry$consent$answers$es answers = _Translations$sentry$consent$answers$es._(_root);
}

// Path: settings.prefCategories
class _Translations$settings$prefCategories$es extends Translations$settings$prefCategories$en {
	_Translations$settings$prefCategories$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get general => 'General';
	@override String get writing => 'Escritura';
	@override String get editor => 'Editor';
	@override String get performance => 'Desempeño';
	@override String get advanced => 'Avanzado';
}

// Path: settings.prefLabels
class _Translations$settings$prefLabels$es extends Translations$settings$prefLabels$en {
	_Translations$settings$prefLabels$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get locale => 'Idioma de la aplicación';
	@override String get appTheme => 'Tema de la aplicación';
	@override String get platform => 'Tipo de tema';
	@override String get layoutSize => 'Tipo de disposición';
	@override String get customAccentColor => 'Color de acento personalizado';
	@override String get hyperlegibleFont => 'Fuente hiperlegible';
	@override String get shouldCheckForUpdates => 'Buscar actualizaciones de Evoru automáticamente';
	@override String get shouldAlwaysAlertForUpdates => 'Actualizaciones más rápidas';
	@override String get allowInsecureConnections => 'Permitir conexiones inseguras';
	@override String get editorToolbarAlignment => 'Alineación de la barra de herramientas del editor';
	@override String get editorToolbarShowInFullscreen => 'Mostrar la barra de herramientas del editor en el modo de pantalla completa';
	@override String get editorAutoInvert => 'Invertir notas en el modo oscuro';
	@override String get preferGreyscale => 'Preferir colores en escala de grises';
	@override String get maxImageSize => 'Tamaño máximo de la imagen';
	@override String get autoClearWhiteboardOnExit => 'Borrar la pizarra después de salir de la aplicación';
	@override String get disableEraserAfterUse => 'Desactivar automáticamente la goma de borrar';
	@override String get hideFingerDrawingToggle => 'Ocultar la opción para activar/desactivar la escritura con el dedo';
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'Desactivar dibujo con el dedo automáticamente';
	@override String get editorPromptRename => 'Solicitarte cambiar el nombre de nuevas notas';
	@override String get recentColorsDontSavePresets => 'No guardar colores preestablecidos en los colores recientes';
	@override String get recentColorsLength => 'Número de colores recientes a almacenar';
	@override String get printPageIndicators => 'Indicadores de página de impresión';
	@override String get autosave => 'Guardado automático';
	@override String get shapeRecognitionDelay => 'Retraso en el reconocimiento de formas';
	@override String get autoStraightenLines => 'Enderezar líneas automáticamente';
	@override String get customDataDir => 'Carpeta personalizada de Evoru';
	@override String get sentry => 'Informes de errores';
}

// Path: settings.prefDescriptions
class _Translations$settings$prefDescriptions$es extends Translations$settings$prefDescriptions$en {
	_Translations$settings$prefDescriptions$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get hyperlegibleFont => 'Atkinson Hyperlegible aumenta la legibilidad para lectores con poca visión';
	@override String get allowInsecureConnections => '(No recomendado) Autorizar a Evoru a conectarse a servidores con certificados autofirmados o no fiables';
	@override String get preferGreyscale => 'Para pantallas con tinta electrónica';
	@override String get autoClearWhiteboardOnExit => 'Aún se sincronizará con tus otros dispositivos';
	@override String get disableEraserAfterUse => 'Volver automáticamente al bolígrafo tras usar la goma';
	@override String get maxImageSize => 'Las imágenes más grandes que este valor serán comprimidas';
	@override late final _Translations$settings$prefDescriptions$hideFingerDrawing$es hideFingerDrawing = _Translations$settings$prefDescriptions$hideFingerDrawing$es._(_root);
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'Desactivar dibujar con el dedo cuando hay un bolígrafo detectado';
	@override String get editorPromptRename => 'Siempre puedes cambiar el nombre de las notas más tarde';
	@override String get printPageIndicators => 'Mostrar indicadores de página en las exportaciones';
	@override String get autosave => 'Guardado automático con una pequeña demora, o nunca';
	@override String get shapeRecognitionDelay => 'Cuán a menudo se actualiza la previsualización de forma';
	@override String get autoStraightenLines => 'Enderezar líneas largas sin utilizar el bolígrafo de formas';
	@override String get shouldAlwaysAlertForUpdates => 'Avísame sobre actualizaciones tan pronto como estén disponibles';
	@override late final _Translations$settings$prefDescriptions$sentry$es sentry = _Translations$settings$prefDescriptions$sentry$es._(_root);
}

// Path: settings.themeModes
class _Translations$settings$themeModes$es extends Translations$settings$themeModes$en {
	_Translations$settings$themeModes$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get system => 'Sistema';
	@override String get light => 'Claro';
	@override String get dark => 'Oscuro';
}

// Path: settings.layoutSizes
class _Translations$settings$layoutSizes$es extends Translations$settings$layoutSizes$en {
	_Translations$settings$layoutSizes$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get auto => 'Auto';
	@override String get phone => 'Teléfono';
	@override String get tablet => 'Tablet';
}

// Path: settings.accentColorPicker
class _Translations$settings$accentColorPicker$es extends Translations$settings$accentColorPicker$en {
	_Translations$settings$accentColorPicker$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get pickAColor => 'Elegir un color';
}

// Path: settings.reset
class _Translations$settings$reset$es extends Translations$settings$reset$en {
	_Translations$settings$reset$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => '¿Quieres restablecer esta configuración?';
	@override String get button => 'Restablecer';
}

// Path: settings.customDataDir
class _Translations$settings$customDataDir$es extends Translations$settings$customDataDir$en {
	_Translations$settings$customDataDir$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get unsupported => 'Esta característica es actualmente solo para desarrolladores. Usarlo probablemente dará como resultado la pérdida de datos.';
	@override String get cancel => 'Cancelar';
	@override String get select => 'Seleccionar';
	@override String get mustBeEmpty => 'El directorio seleccionado debe estar vacío.';
	@override String get mustBeDoneSyncing => 'Asegúrese de que la sincronización esté completa antes de cambiar el directorio';
}

// Path: login.form
class _Translations$login$form$es extends Translations$login$form$en {
	_Translations$login$form$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override TextSpan agreeToPrivacyPolicy({required InlineSpanBuilder linkToPrivacyPolicy}) => TextSpan(children: [
		const TextSpan(text: 'Al iniciar sesión, aceptas nuestra '),
		linkToPrivacyPolicy('Política de privacidad'),
		const TextSpan(text: '.'),
	]);
}

// Path: login.status
class _Translations$login$status$es extends Translations$login$status$en {
	_Translations$login$status$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get loggedOut => 'Desconectado';
	@override String get tapToLogin => 'Toca para iniciar sesión con Nextcloud';
	@override String get loggedIn => 'Sesión iniciada con Nextcloud';
	@override String hi({required Object u}) => 'Hola ${u}!';
	@override String get almostDone => 'Casi listo para sincronizar, toca para finalizar el inicio de sesión';
}

// Path: login.ncLoginStep
class _Translations$login$ncLoginStep$es extends Translations$login$ncLoginStep$en {
	_Translations$login$ncLoginStep$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override late final _Translations$login$ncLoginStep$loginFlow$es loginFlow = _Translations$login$ncLoginStep$loginFlow$es._(_root);
	@override String get whereToStoreData => 'Elige dónde quieres almacenar tus datos:';
	@override String get saberNcServer => 'Servidor Nextcloud de Saber';
	@override String get otherNcServer => 'Otro servidor Nextcloud';
	@override String get serverUrl => 'URL del servidor';
	@override String get loginWithSaber => 'Iniciar sesión con Saber';
	@override String get loginWithNextcloud => 'Iniciar sesión con Nextcloud';
}

// Path: login.encLoginStep
class _Translations$login$encLoginStep$es extends Translations$login$encLoginStep$en {
	_Translations$login$encLoginStep$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get enterEncPassword => 'Para proteger sus datos, ingrese su contraseña de cifrado:';
	@override String get newToSaber => 'Nuevo en Saber';
	@override String get encPassword => 'Contraseña de cifrado';
	@override String get encFaqTitle => 'Preguntas frecuentes';
	@override String get wrongEncPassword => 'El descifrado falló con la contraseña proporcionada. Intente ingresarlo nuevamente.';
	@override String get connectionFailed => 'Algo salió mal al conectarse al servidor. Por favor, inténtelo de nuevo más tarde.';
	@override List<dynamic> get encFaq => [
		_Translations$login$encLoginStep$encFaq$0$es._(_root),
		_Translations$login$encLoginStep$encFaq$1$es._(_root),
		_Translations$login$encLoginStep$encFaq$2$es._(_root),
	];
}

// Path: profile.quickLinks
class _Translations$profile$quickLinks$es extends Translations$profile$quickLinks$en {
	_Translations$profile$quickLinks$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get serverHomepage => 'Página de inicio del servidor';
	@override String get deleteAccount => 'Eliminar cuenta';
}

// Path: profile.faq.0
class _Translations$profile$faq$0$es extends Translations$profile$faq$0$en {
	_Translations$profile$faq$0$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get q => '¿Pierdo mis notas si cierro sesión?';
	@override String get a => 'No. Tus notas permanecerán tanto en tu dispositivo como en el servidor. Solo no se sincronizarán con el servidor hasta que vuelvas a iniciar sesión. Asegúrate de que la sincronización se completó antes de cerrar la sesión para asegurarte de que no pierdes nada (puedes ver el progreso en la pantalla de inicio).';
}

// Path: profile.faq.1
class _Translations$profile$faq$1$es extends Translations$profile$faq$1$en {
	_Translations$profile$faq$1$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get q => '¿Cómo puedo cambiar mi contraseña de Nextcloud?';
	@override String get a => 'Accede a la web de tu servidor e inicia sesión. Luego, accede a Ajustes > Seguridad > Cambiar contraseña. Necesitarás cerrar la sesión e iniciarla de nuevo en Saber tras cambiar la contraseña.';
}

// Path: profile.faq.2
class _Translations$profile$faq$2$es extends Translations$profile$faq$2$en {
	_Translations$profile$faq$2$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get q => '¿Cómo cambio mi contraseña de cifrado?';
	@override String get a => '1. Cierra la sesión en Saber. Asegúrate de que la sincronización se completó antes de cerrar la sesión para asegurarte de que no pierdes nada (puedes ver el progreso en la pantalla de inicio).\n2. Accede a la web de tu servidor y elimina la carpeta \'Saber\'. Esto eliminará todas las notas del servidor.\n3. Inicia sesión de nuevo en Saber. Puedes elegir una nueva contraseña de cifrado al iniciar la sesión.\n4. No te olvides de cerrar e iniciar la sesión de Saber de nuevo en el resto de tus dispositivos.';
}

// Path: profile.faq.3
class _Translations$profile$faq$3$es extends Translations$profile$faq$3$en {
	_Translations$profile$faq$3$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get q => '¿Cómo puedo eliminar mi cuenta?';
	@override String get a => 'Pincha en el botón "${_root.profile.quickLinks.deleteAccount}", e inicia sesión si es necesario.\nSi estás usando el servidor oficial de Saber, tu cuenta se eliminará después de un periodo de una semana. Puedes contactar conmigo en la dirección adilhanney@disroot.org durante este tiempo para cancelar la eliminación.\nSi estás usando un servidor de terceros, puede ser que la opción de eliminar no exista: necesitas consultar la política de privacidad del servidor para más información.';
}

// Path: editor.toolbar
class _Translations$editor$toolbar$es extends Translations$editor$toolbar$en {
	_Translations$editor$toolbar$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get toggleColors => 'Paleta de colores (Ctrl C)';
	@override String get select => 'Seleccionar';
	@override String get toggleEraser => 'Borrar (Ctrl E)';
	@override String get photo => 'Foto';
	@override String get text => 'Texto';
	@override String get toggleFingerDrawing => 'Dibujar con el dedo (Ctrl F)';
	@override String get undo => 'Deshacer';
	@override String get redo => 'Rehacer';
	@override String get export => 'Exportar (Ctrl Shift S)';
	@override String get exportAs => 'Exportar cómo:';
	@override String get fullscreen => 'Pantalla completa (F11)';
}

// Path: editor.pens
class _Translations$editor$pens$es extends Translations$editor$pens$en {
	_Translations$editor$pens$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get ballpointPen => 'Bolígrafo';
	@override String get highlighter => 'Resaltador';
	@override String get shapePen => 'Bolígrafo con formas';
	@override String get laserPointer => 'Puntero láser';
	@override String get fountainPen => 'Estilográfica';
	@override String get pencil => 'Lápiz';
}

// Path: editor.penOptions
class _Translations$editor$penOptions$es extends Translations$editor$penOptions$en {
	_Translations$editor$penOptions$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get size => 'Tamaño';
}

// Path: editor.colors
class _Translations$editor$colors$es extends Translations$editor$colors$en {
	_Translations$editor$colors$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get colorPicker => 'Selector de color';
	@override String customHue({required Object h}) => '${h} personalizado';
	@override String get dark => 'oscuro';
	@override String get light => 'claro';
	@override String get black => 'Negro';
	@override String get darkGrey => 'Gris oscuro';
	@override String get grey => 'Gris';
	@override String get lightGrey => 'Gris claro';
	@override String get white => 'Blanco';
	@override String get red => 'Rojo';
	@override String get green => 'Verde';
	@override String get cyan => 'Cyan';
	@override String get blue => 'Azul';
	@override String get yellow => 'Amarillo';
	@override String get purple => 'Morado';
	@override String get pink => 'Rosa';
	@override String get orange => 'Naranja';
	@override String get pastelRed => 'Rojo pastel';
	@override String get pastelOrange => 'Naranja pastel';
	@override String get pastelYellow => 'Amarillo pastel';
	@override String get pastelGreen => 'Verde pastel';
	@override String get pastelCyan => 'Azul cyan pastel';
	@override String get pastelBlue => 'Azul pastel';
	@override String get pastelPurple => 'Morado pastel';
	@override String get pastelPink => 'Rosa pastel';
	@override String customBrightnessHue({required Object h, required Object b}) => '${h} ${b} personalizado';
}

// Path: editor.imageOptions
class _Translations$editor$imageOptions$es extends Translations$editor$imageOptions$en {
	_Translations$editor$imageOptions$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Opciones de imagen';
	@override String get invertible => 'Invertible';
	@override String get download => 'Descargar';
	@override String get setAsBackground => 'Usar como fondo';
	@override String get removeAsBackground => 'Eliminar como fondo';
	@override String get delete => 'Eliminar';
}

// Path: editor.selectionBar
class _Translations$editor$selectionBar$es extends Translations$editor$selectionBar$en {
	_Translations$editor$selectionBar$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get delete => 'Eliminar';
	@override String get duplicate => 'Duplicar';
}

// Path: editor.menu
class _Translations$editor$menu$es extends Translations$editor$menu$en {
	_Translations$editor$menu$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String clearPage({required Object page, required Object totalPages}) => 'Eliminar páginas ${page}/${totalPages}';
	@override String get clearAllPages => 'Borrar todas las páginas';
	@override String get insertPage => 'Insertar página debajo';
	@override String get duplicatePage => 'Duplicar página';
	@override String get deletePage => 'Eliminar página';
	@override String get lineHeight => 'Altura de la línea';
	@override String get backgroundImageFit => 'Ajuste de la imagen de fondo';
	@override String get backgroundPattern => 'Patrón de fondo';
	@override String get import => 'Importar';
	@override late final _Translations$editor$menu$boxFits$es boxFits = _Translations$editor$menu$boxFits$es._(_root);
	@override late final _Translations$editor$menu$bgPatterns$es bgPatterns = _Translations$editor$menu$bgPatterns$es._(_root);
	@override String get lineThickness => 'Espesor de línea';
	@override String get lineThicknessDescription => 'Grosor de la línea de fondo';
	@override String get watchServer => 'Esté atento a las actualizaciones en el servidor.';
	@override String get watchServerReadOnly => 'La edición está deshabilitada mientras se mira el servidor.';
	@override String get lineHeightDescription => 'También controla el tamaño del texto de las notas escritas.';
}

// Path: editor.photoPdfError
class _Translations$editor$photoPdfError$es extends Translations$editor$photoPdfError$en {
	_Translations$editor$photoPdfError$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Error';
	@override String get message => 'No se pueden añadir archivos PDF como imagen. Usa "${_root.editor.menu.import} > PDF" para eso.';
}

// Path: editor.readOnlyBanner
class _Translations$editor$readOnlyBanner$es extends Translations$editor$readOnlyBanner$en {
	_Translations$editor$readOnlyBanner$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Modo de solo lectura';
	@override String get watchingServer => 'Actualmente estás buscando actualizaciones en el servidor. La edición está deshabilitada en este modo.';
	@override String get corrupted => 'No se pudo cargar la nota. Es posible que esté dañado o que aún se esté descargando.';
}

// Path: editor.versionTooNew
class _Translations$editor$versionTooNew$es extends Translations$editor$versionTooNew$en {
	_Translations$editor$versionTooNew$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Esta nota fue editada usando una versión más reciente de Evoru';
	@override String get subtitle => 'La edición de esta nota puede resultar en la pérdida de cierta información. ¿Quieres ignorar esto y editarlo de todos modos?';
	@override String get allowEditing => 'Editar';
}

// Path: editor.quill
class _Translations$editor$quill$es extends Translations$editor$quill$en {
	_Translations$editor$quill$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get typeSomething => 'Escribe algo aquí…';
}

// Path: editor.hud
class _Translations$editor$hud$es extends Translations$editor$hud$en {
	_Translations$editor$hud$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get unlockZoom => 'Desbloquear zoom';
	@override String get lockZoom => 'Bloquear zoom';
	@override String get unlockSingleFingerPan => 'Habilitar la panorámica con un solo dedo';
	@override String get lockSingleFingerPan => 'Deshabilitar la panorámica con un solo dedo';
	@override String get unlockAxisAlignedPan => 'Desbloquear el desplazamiento a horizontal o vertical';
	@override String get lockAxisAlignedPan => 'Bloquear el desplazamiento a horizontal o vertical';
}

// Path: evoru.tutorial
class _Translations$evoru$tutorial$es extends Translations$evoru$tutorial$en {
	_Translations$evoru$tutorial$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get skip => 'Saltar';
	@override String get back => 'Atrás';
	@override String get next => 'Siguiente';
	@override String get viewTutorial => 'Ver tutorial';
	@override String get signIn => 'Iniciar sesión';
	@override String get optional => 'Opcional';
	@override String get step1Title => 'Gestos rápidos';
	@override String get step1Item1Title => 'Tocar y deslizar';
	@override String get step1Item1Body => 'Tocá y deslizá con el dedo para seleccionar sin cambiar de herramienta.';
	@override String get step1Item2Title => 'Tachar para borrar';
	@override String get step1Item2Body => 'Tachá encima de cualquier trazo para borrarlo al instante.';
	@override String get step2Title => 'Formas inteligentes';
	@override String get step2Item1Title => 'Mantener apoyado';
	@override String get step2Item1Body => 'Quedate quieto un instante al final del trazo para convertirlo en una forma perfecta.';
	@override String get step2Item2Title => 'O usá el botón de Auto-formas';
	@override String get step2Item2Body => 'Prendé el botón de brillitos en la barra para que corrija las formas automáticamente al soltar el lápiz.';
	@override String get step3Title => 'Personalizalo a tu manera';
	@override String get step3Body => 'Evoru tiene muchos ajustes de personalización (gestos, herramientas, tema, interfaz y más) para adaptarlo exactamente a cómo escribís.';
	@override String get step4Title => 'Sincronizá tus apuntes';
	@override String get step4Body => 'Iniciar sesión con Google sincroniza y respalda tus apuntes entre dispositivos. Es totalmente opcional.';
}

// Path: evoru.notebook
class _Translations$evoru$notebook$es extends Translations$evoru$notebook$en {
	_Translations$evoru$notebook$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get addNotebook => '+ Cuaderno';
	@override String get addFolder => '+ Carpeta';
	@override String get newNotebookTitle => 'Nuevo cuaderno';
	@override String get newNotebookHint => 'Nombre del cuaderno (ej: Física)';
	@override String get create => 'Crear';
}

// Path: evoru.trash
class _Translations$evoru$trash$es extends Translations$evoru$trash$en {
	_Translations$evoru$trash$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Papelera';
	@override String titleWithCount({required Object n}) => 'Papelera (${n})';
	@override String get emptyAction => 'Vaciar papelera';
	@override String get emptyTitle => 'La papelera está vacía';
	@override String get emptySubtitle => 'Las notas eliminadas se conservan 30 días antes de borrarse automáticamente.';
	@override String get emptyConfirmTitle => 'Vaciar papelera';
	@override String get emptyConfirmBody => 'Se eliminarán definitivamente todas las notas de la papelera local. Esta acción no se puede deshacer.';
	@override String get emptyConfirmButton => 'Vaciar';
	@override String get emptiedSnack => 'Papelera vaciada';
	@override String get deleteForeverTitle => 'Borrar definitivamente';
	@override String deleteForeverBody({required Object name}) => '¿Eliminar "${name}" de forma permanente? Esta acción no se puede deshacer.';
	@override String get deleteForeverButton => 'Borrar';
	@override String deletedForeverSnack({required Object name}) => '"${name}" eliminada definitivamente';
	@override String get restoreTooltip => 'Restaurar';
	@override String get deleteForeverTooltip => 'Borrar definitivamente';
	@override String restoredSnack({required Object name}) => '"${name}" restaurada';
	@override String folderPrefix({required Object folder}) => 'Carpeta: ${folder}';
	@override String get rootFolderName => 'Inicio';
	@override String get expiresToday => 'Expira hoy';
	@override String get daysLeftOne => 'Queda 1 día';
	@override String daysLeftMany({required Object n}) => 'Quedan ${n} días';
	@override String get moveConfirmOne => 'La nota se moverá a la papelera y podrás restaurarla durante 30 días.';
	@override String moveConfirmMany({required Object n}) => 'Las ${n} notas se moverán a la papelera y podrás restaurarlas durante 30 días.';
	@override String movedOneSnack({required Object name}) => '"${name}" movida a la papelera';
	@override String movedManySnack({required Object n}) => '${n} notas movidas a la papelera';
	@override String get undo => 'Deshacer';
}

// Path: evoru.drive
class _Translations$evoru$drive$es extends Translations$evoru$drive$en {
	_Translations$evoru$drive$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Copia de seguridad con Google Drive';
	@override String get subtitle => 'Carpeta Evoru_Backup • Incremental por MD5';
	@override String get sessionExpiredBanner => 'La sesión de Google venció. Tocá "Reconectar" para seguir respaldando.';
	@override String get statusExpired => 'Vencida';
	@override String get statusConnected => 'Conectado';
	@override String get signOutTooltip => 'Cerrar sesión';
	@override String get reconnectButton => 'Reconectar con Google';
	@override String get backupNowButton => 'Sincronizar ahora';
	@override String get restoreButton => 'Restaurar desde Drive';
	@override String get signInDescription => 'Iniciá sesión con tu cuenta de Google para respaldar tus cuadernos automáticamente sin duplicados.';
	@override String get signInButton => 'Iniciar sesión con Google';
	@override String get wifiOnlySwitch => 'Respaldar solo con Wi-Fi';
	@override String get trashOnDeleteSwitch => 'Enviar también a la papelera de Drive al borrar';
	@override String get lastBackupNever => 'Último respaldo: nunca';
	@override String lastBackupAt({required Object date}) => 'Último respaldo: ${date}';
	@override String get msgMobileOnly => 'Solo disponible en Android/iOS.';
	@override String get msgSigningIn => 'Iniciando sesión con Google...';
	@override String get msgConnectedFallback => 'Google Drive conectado';
	@override String msgConnectedAs({required Object email}) => 'Conectado como ${email}';
	@override String msgSignInError({required Object error}) => 'Error al iniciar sesión: ${error}';
	@override String get msgSigningOut => 'Cerrando sesión...';
	@override String get msgSignedOut => 'Sesión cerrada';
	@override String get msgBackupInProgress => 'Ya hay un respaldo en progreso.';
	@override String get msgOperationInProgress => 'Ya hay una operación en progreso.';
	@override String get msgWaitingWifi => 'Esperando conexión Wi-Fi.';
	@override String get msgNoInternet => 'Sin conexión a internet.';
	@override String get msgWifiOnlyEnabled => 'Modo "Solo con Wi-Fi" activado. Conectate a Wi-Fi.';
	@override String get msgPreparingBackup => 'Sincronizando...';
	@override String get msgSessionExpiredRetry => 'Sesión de Google vencida. Volvé a iniciar sesión.';
	@override String get msgSignInFirst => 'Iniciá sesión con Google primero.';
	@override String msgCheckingProgress({required Object current, required Object total}) => 'Revisando ${current}/${total}...';
	@override String msgBackupSummary({required Object uploaded, required Object skipped}) => '${uploaded} subidos, ${skipped} sin cambios';
	@override String msgBackupSummaryErrors({required Object uploaded, required Object skipped, required Object failed}) => '${uploaded} subidos, ${skipped} sin cambios (${failed} con error)';
	@override String get msgBackupConnectionError => 'Error de conexión al respaldar en Drive.';
	@override String get msgSearchingBackup => 'Buscando respaldo en Drive...';
	@override String msgRestoringProgress({required Object current, required Object total}) => 'Restaurando ${current}/${total}...';
	@override String msgRestoreSummary({required Object downloaded, required Object skipped}) => '${downloaded} restaurados, ${skipped} ya al día';
	@override String msgRestoreSummaryErrors({required Object downloaded, required Object skipped, required Object failed}) => '${downloaded} restaurados, ${skipped} ya al día (${failed} con error)';
	@override String get msgRestoreConnectionError => 'Error de conexión al restaurar desde Drive.';
}

// Path: evoru.settings
class _Translations$evoru$settings$es extends Translations$evoru$settings$en {
	_Translations$evoru$settings$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get pureDarkTitle => 'Modo oscuro puro (AMOLED)';
	@override String get pureDarkSubtitle => 'Usa fondo negro puro (#000000) en modo oscuro';
	@override String get accentBlue => 'Azul Evoru';
	@override String get accentCyan => 'Celeste';
	@override String get accentGold => 'Dorado';
	@override String get toolsSection => 'Herramientas Evoru';
	@override String get shapeAssistantTitle => 'Asistente de formas';
	@override String get shapeAssistantSubtitle => 'Convierte trazos mantenidos en formas editables';
	@override String get microGesturesTitle => 'Gestos rápidos';
	@override String get microGesturesSubtitle => 'Garabatear o tachar para borrar trazos al instante';
	@override String get scribbleSensitivityTitle => 'Sensibilidad del tachón';
	@override String get scribbleSensitivitySensitive => 'Sensible';
	@override String get scribbleSensitivityNormal => 'Normal';
	@override String get scribbleSensitivityStrict => 'Estricto';
	@override String get stylusOnlyTitle => 'Modo solo lápiz al abrir';
	@override String get stylusOnlySubtitle => 'Desactiva el dibujo con dedo al abrir una nota (rechazo de palma)';
	@override String get rememberLastPageTitle => 'Recordar última página';
	@override String get rememberLastPageSubtitle => 'Vuelve automáticamente a la página y posición donde quedaste en cada cuaderno';
	@override String get openLastNoteTitle => 'Abrir último cuaderno al iniciar';
	@override String get openLastNoteSubtitle => 'Retoma automáticamente donde dejaste la vez pasada';
	@override String get showTopSyncButtonTitle => 'Botón de sincronización superior';
	@override String get showTopSyncButtonSubtitle => 'Mostrar el botón rápido de Google Drive en la barra superior';
	@override String get experimentalSection => 'Experimental';
	@override String get experimentalPenTuningTitle => 'Ajustes de trazo (Experimental)';
	@override String get experimentalPenTuningSubtitle => 'Habilitar estabilización adaptativa, sensibilidad a la presión y punta afilada en el menú del lápiz';
	@override String get receiveBetaUpdatesTitle => 'Recibir versiones Beta (Desarrolladores)';
	@override String get receiveBetaUpdatesSubtitle => 'Permite descargar versiones preliminares de prueba antes del lanzamiento estable';
	@override String get checkForUpdatesTitle => 'Buscar actualizaciones';
	@override String checkForUpdatesSubtitle({required Object version, required Object channel}) => 'Versión v${version} • Canal: ${channel}';
	@override String get updateChannelStable => 'Estable';
	@override String get updateChannelBeta => 'Beta';
	@override String get checkingForUpdates => 'Buscando actualizaciones...';
	@override String upToDate({required Object version}) => 'Ya tenés la última versión (v${version})';
	@override String get updateCheckError => 'No se pudo buscar actualizaciones. Verificá tu conexión a internet.';
	@override String get updateAvailableTitle => 'Actualización disponible';
	@override String updateSizeLabel({required Object size}) => 'Tamaño: ${size} MB';
	@override String get updateDownloadAndInstall => 'Descargar e instalar';
	@override String get updateDownloading => 'Descargando actualización...';
	@override String updateDownloadProgress({required Object downloaded, required Object total, required Object percent}) => '${downloaded} / ${total} MB (${percent}%)';
	@override String get updateDownloadCancelled => 'Descarga cancelada';
	@override String updateDownloadError({required Object error}) => 'Error al descargar: ${error}';
	@override String get updatePermissionNeeded => 'Activá «Permitir desde esta fuente» en Ajustes de Android y tocá Instalar.';
	@override String get updateOpenSettings => 'Abrir ajustes';
	@override String get updateInstallNow => 'Instalar';
	@override String get updateCancel => 'Cancelar';
	@override String get updateClose => 'Cerrar';
	@override String get updateLater => 'Más tarde';
	@override String get notifyUpdatesTitle => 'Notificar nuevas actualizaciones';
	@override String get notifyUpdatesSubtitle => 'Comprueba periódicamente en segundo plano y avisa cuando haya una versión nueva';
	@override String get updateMissingBetaApkWarning => 'Aviso: esta versión no incluye un APK Beta. Si instalás la build Estable, vas a perder la sección Experimental hasta volver a instalar una build Beta.';
	@override String get defaultTemplateTitle => 'Plantilla por defecto';
	@override String get defaultTemplateSubtitle => 'Patrón automático para cuadernos nuevos';
	@override String get patternNone => 'Liso';
	@override String get patternLined => 'Rayado';
	@override String get patternGrid => 'Cuadriculado';
	@override String get patternDots => 'Punteado';
	@override String get lineSpacingTitle => 'Espaciado de renglones';
	@override String get lineSpacingSubtitle => 'Separación predeterminada en cuadernos nuevos';
	@override String get customizeToolbarTitle => 'Personalizar barra de herramientas';
	@override String get customizeToolbarSubtitle => 'Mostrar u ocultar herramientas secundarias (lápiz, resaltador, goma, lazo y deshacer/rehacer quedan siempre activos)';
	@override String get toolPencil => 'Lápiz grafito';
	@override String get toolLaser => 'Puntero láser';
	@override String get toolPhoto => 'Insertar imagen';
	@override String get toolText => 'Texto';
	@override String get toolFullscreen => 'Pantalla completa';
	@override String get paperColorTitle => 'Color de hoja predeterminado';
	@override String get paperColorSubtitle => 'Tono de papel para cuadernos nuevos';
	@override String get paperColorWhite => 'Blanco';
	@override String get paperColorCream => 'Crema';
	@override String get paperColorWarmYellow => 'Libreta';
	@override String get paperColorSoftGray => 'Gris suave';
	@override String get paperColorIceBlue => 'Azul hielo';
	@override String get patternIntensityTitle => 'Intensidad del patrón';
	@override String get patternIntensitySubtitle => 'Contraste de las líneas y puntos del fondo';
	@override String get intensitySoft => 'Suave';
	@override String get intensityNormal => 'Normal';
	@override String get intensityBold => 'Marcado';
	@override String get lineThicknessTitle => 'Grosor de línea predeterminado';
	@override String get lenovoStylusButtonTitle => 'Botón del Lenovo Tab Pen Plus';
	@override String get lenovoStylusButtonSubtitle => 'Mantener apretado para goma temporal, doble click para lazo';
	@override String get fingerTapDragLassoTitle => 'Gesto de lazo con dedo: toque + arrastrar';
	@override String get fingerTapDragLassoSubtitle => 'Tocá una vez y enseguida tocá y arrastrá con un dedo para activar el lazo temporal';
	@override String get mirrorShapeHandlesTitle => 'Mover handles en espejo (flechas y parábolas)';
	@override String get mirrorShapeHandlesSubtitle => 'Al estirar una punta de la flecha o un costado de la parábola, el otro lado se mueve igual. Apagado: cada handle se mueve solo';
	@override String get canonicalArrowMoldTitle => 'Molde automático en flechas';
	@override String get canonicalArrowMoldSubtitle => 'Al conectar palo y punta, reemplaza la cabeza por una flecha simétrica estándar. Apagado: mantiene el tamaño y ángulo real de tu «<» conectado al palo';
	@override String get squareLineCapsTitle => 'Puntas cuadradas en líneas y formas';
	@override String get squareLineCapsSubtitle => 'Usa puntas cuadradas y esquinas limpias a 90° en nuevas líneas, formas y tablas';
	@override String get laserFadeTitle => 'Tiempo del láser';
	@override String get laserFadeSubtitle => 'Cuánto tiempo queda el trazo del láser antes de empezar a desaparecer';
	@override String get recolorPenAutoOpenColorBarTitle => 'Abrir colores automáticamente al usar el pincel cambiador';
	@override String get recolorPenAutoOpenColorBarSubtitle => 'Si está desactivado, seleccionás el pincel sin abrir la paleta y cambiás el color desde el botón de colores';
	@override String get whiteboardScreenConstantInkTitle => 'Grosor adaptativo al zoom en pizarra infinita';
	@override String get whiteboardScreenConstantInkSubtitle => 'Mantiene los trazos nuevos con un grosor constante en pantalla sin importar el zoom';
}

// Path: evoru.patterns
class _Translations$evoru$patterns$es extends Translations$evoru$patterns$en {
	_Translations$evoru$patterns$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get graph => 'Milimetrado';
	@override String get isometric => 'Isométrico';
	@override String get twoColumns => 'Dos columnas';
	@override String get checklist => 'Lista de tareas';
	@override String get planner => 'Planificador';
}

// Path: evoru.shapes
class _Translations$evoru$shapes$es extends Translations$evoru$shapes$en {
	_Translations$evoru$shapes$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get line => 'Línea';
	@override String get arrow => 'Flecha';
	@override String get rectangle => 'Rectángulo';
	@override String get circle => 'Círculo';
	@override String get triangle => 'Triángulo';
	@override String get rhombus => 'Rombo';
}

// Path: evoru.editor
class _Translations$evoru$editor$es extends Translations$evoru$editor$en {
	_Translations$evoru$editor$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get loadingNote => 'Cargando nota...';
	@override String get tableChip => 'Tabla';
	@override String get insertTableTitle => 'Insertar tabla';
	@override String get rowsLabel => 'Filas:';
	@override String get columnsLabel => 'Columnas:';
	@override String get insertButton => 'Insertar';
	@override String get eraserStroke => 'Trazo';
	@override String get eraserPrecise => 'Preciso';
	@override String get resizeTooltip => 'Redimensionar';
	@override String get hideToolbarTooltip => 'Ocultar barra';
	@override String get showToolbarLabel => 'Herramientas';
	@override String get autoShapeOnLiftTooltip => 'Auto-formas al soltar';
	@override String get recolorPenTooltip => 'Cambiar color de tinta';
	@override String get recolorPenSize => 'Tamaño';
	@override String get selectModeLasso => 'Lazo libre';
	@override String get selectModeRectangle => 'Selección rectangular';
}

// Path: evoru.whiteboard
class _Translations$evoru$whiteboard$es extends Translations$evoru$whiteboard$en {
	_Translations$evoru$whiteboard$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get modeInfinite => 'Infinita';
	@override String get modeA4 => 'Hoja A4';
	@override String get resetCenterTooltip => 'Volver al centro';
	@override String get clearBoardTitle => 'Limpiar pizarra';
	@override String get clearBoardConfirm => '¿Seguro que querés borrar todos los trazos de la pizarra infinita?';
	@override String get clearBoardConfirmA4 => '¿Seguro que querés borrar todo el contenido de la hoja A4?';
	@override String get clearBoardAction => 'Limpiar';
	@override String get saveAsNoteTitle => 'Guardar como nota';
	@override String get nothingToSave => 'No hay nada para guardar';
	@override String get noteNameLabel => 'Nombre de la nota';
	@override String get clearAfterSave => 'Limpiar pizarra después de guardar';
	@override String get saveAction => 'Guardar';
	@override String savedAsSnack({required Object name}) => 'Guardada como "${name}"';
	@override String get defaultNotePrefix => 'Pizarra';
}

// Path: evoru.exportPdf
class _Translations$evoru$exportPdf$es extends Translations$evoru$exportPdf$en {
	_Translations$evoru$exportPdf$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Exportar a PDF';
	@override String get titleImages => 'Exportar como imágenes';
	@override String pageCount({required Object n}) => 'Este documento tiene ${n} páginas.';
	@override String get mergeAllInOnePdf => 'Unir todas las páginas en un PDF';
	@override String get mergeSelectedInOnePdf => 'Unir las páginas elegidas en un mismo PDF';
	@override String get fileNameLabel => 'Nombre del archivo';
	@override String get selectPagesHint => 'Tocá las páginas que querés exportar:';
	@override String get pagesHint => 'Páginas (ej: 1, 3, 5-8)';
	@override String currentPageOnly({required Object n}) => 'Solo pág. ${n}';
	@override String get exportButton => 'Exportar';
}

// Path: evoru.cover
class _Translations$evoru$cover$es extends Translations$evoru$cover$en {
	_Translations$evoru$cover$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Personalizar portada';
	@override String get colorLabel => 'Color de tapa:';
	@override String get pickPhoto => 'Elegir foto';
	@override String get removePhoto => 'Quitar foto';
	@override String get closeButton => 'Cerrar';
	@override String get notebookBadge => 'CUADERNO';
}

// Path: evoru.penTuning
class _Translations$evoru$penTuning$es extends Translations$evoru$penTuning$en {
	_Translations$evoru$penTuning$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ajustes de trazo';
	@override String get stabilization => 'Estabilización';
	@override String get pressureSensitivity => 'Sensibilidad a la presión';
	@override String get taper => 'Punta afilada';
	@override String get reset => 'Restablecer';
}

// Path: sentry.consent.description
class _Translations$sentry$consent$description$es extends Translations$sentry$consent$description$en {
	_Translations$sentry$consent$description$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get question => '¿Quieres enviar informes de errores de forma automática? Esto permite identificar y corregir fallos más rápido.';
	@override String get scope => 'Los reportes pueden contener información acerca del error y su dispositivo. Me he esforzado por filtrar la información personal, pero es posible que queden restos.';
	@override String get currentlyOff => 'Si aceptas, los informes de error se activarán al reiniciar la app.';
	@override String get currentlyOn => 'En caso de retirar su consentimiento, reinicie la aplicación para desactivar el reporte de errores.';
	@override TextSpan learnMoreInPrivacyPolicy({required InlineSpanBuilder link}) => TextSpan(children: [
		const TextSpan(text: 'Aprende más en '),
		link('privacy policy'),
		const TextSpan(text: '.'),
	]);
}

// Path: sentry.consent.answers
class _Translations$sentry$consent$answers$es extends Translations$sentry$consent$answers$en {
	_Translations$sentry$consent$answers$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get yes => 'Si';
	@override String get no => 'No';
	@override String get later => 'Perguntar después';
}

// Path: settings.prefDescriptions.hideFingerDrawing
class _Translations$settings$prefDescriptions$hideFingerDrawing$es extends Translations$settings$prefDescriptions$hideFingerDrawing$en {
	_Translations$settings$prefDescriptions$hideFingerDrawing$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get shown => 'Evita cambios accidentales';
	@override String get fixedOn => 'Dibujar o escribir con el dedo está activado';
	@override String get fixedOff => 'Dibujar o escribir con el dedo está desactivado';
}

// Path: settings.prefDescriptions.sentry
class _Translations$settings$prefDescriptions$sentry$es extends Translations$settings$prefDescriptions$sentry$en {
	_Translations$settings$prefDescriptions$sentry$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get active => 'Activo';
	@override String get inactive => 'Inactivo';
	@override String get activeUntilRestart => 'Activo hasta el reinicio de la aplicación';
	@override String get inactiveUntilRestart => 'Inactivo hasta que reinicie la aplicación';
}

// Path: login.ncLoginStep.loginFlow
class _Translations$login$ncLoginStep$loginFlow$es extends Translations$login$ncLoginStep$loginFlow$en {
	_Translations$login$ncLoginStep$loginFlow$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get pleaseAuthorize => 'Autorice a Saber a acceder a su cuenta de Nextcloud';
	@override String get followPrompts => 'Siga las indicaciones en su navegador.';
	@override String get browserDidntOpen => 'El navegador no se abrió';
}

// Path: login.encLoginStep.encFaq.0
class _Translations$login$encLoginStep$encFaq$0$es extends Translations$login$encLoginStep$encFaq$0$en {
	_Translations$login$encLoginStep$encFaq$0$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get q => '¿Qué es la contraseña de cifrado?';
	@override String get a => 'La contraseña de cifrado se utiliza para cifrar tus datos antes de enviarlos al servidor. La eliges cuando inicias sesión por primera vez en Saber, y no está relacionada con tu cuenta/contraseña de Nextcloud.\nNadie puede acceder a tus notas en el servidor sin tu contraseña de cifrado. Esto significa que si olvidas tu contraseña de cifrado, perderás el acceso a tus datos.';
}

// Path: login.encLoginStep.encFaq.1
class _Translations$login$encLoginStep$encFaq$1$es extends Translations$login$encLoginStep$encFaq$1$en {
	_Translations$login$encLoginStep$encFaq$1$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get q => '¿Por qué usar dos contraseñas?';
	@override String get a => 'La contraseña de Nextcloud se utiliza para acceder a la nube. La contraseña de encriptación "codifica" tus datos antes de que lleguen a la nube.\nIncluso si alguien obtiene acceso a tu cuenta de Nextcloud, tus notas permanecerán seguras y encriptadas con una contraseña separada. Esto te proporciona una segunda capa de seguridad para proteger tus datos.';
}

// Path: login.encLoginStep.encFaq.2
class _Translations$login$encLoginStep$encFaq$2$es extends Translations$login$encLoginStep$encFaq$2$en {
	_Translations$login$encLoginStep$encFaq$2$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get q => '¿Puedo usar la misma contraseña para ambos?';
	@override String get a => 'Sí, pero hacer esto es menos seguro. Dado que tu contraseña de Nextcloud se envía al servidor, alguien con acceso al servidor podría descifrar tus notas. Solo usa la misma contraseña si confías en el propietario del servidor.';
}

// Path: editor.menu.boxFits
class _Translations$editor$menu$boxFits$es extends Translations$editor$menu$boxFits$en {
	_Translations$editor$menu$boxFits$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get fill => 'Llenar';
	@override String get cover => 'Cubrir';
	@override String get contain => 'Contener';
}

// Path: editor.menu.bgPatterns
class _Translations$editor$menu$bgPatterns$es extends Translations$editor$menu$bgPatterns$en {
	_Translations$editor$menu$bgPatterns$es._(TranslationsEs root) : this._root = root, super.internal(root);

	final TranslationsEs _root; // ignore: unused_field

	// Translations
	@override String get none => 'En blanco';
	@override String get college => 'Rayado universitario';
	@override String get collegeRtl => 'Rayado universitario (inverso)';
	@override String get lined => 'Rayado';
	@override String get grid => 'Cuadrículado';
	@override String get dots => 'Punteado';
	@override String get staffs => 'Pentagrama';
	@override String get tablature => 'Tablatura';
	@override String get cornell => 'Método Cornell';
}
