///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsEn = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  );

	/// Metadata for the translations of <en>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations
	late final Translations$common$en common = Translations$common$en.internal(_root);
	late final Translations$home$en home = Translations$home$en.internal(_root);
	late final Translations$sentry$en sentry = Translations$sentry$en.internal(_root);
	late final Translations$settings$en settings = Translations$settings$en.internal(_root);
	late final Translations$logs$en logs = Translations$logs$en.internal(_root);
	late final Translations$login$en login = Translations$login$en.internal(_root);
	late final Translations$profile$en profile = Translations$profile$en.internal(_root);
	late final Translations$appInfo$en appInfo = Translations$appInfo$en.internal(_root);
	late final Translations$update$en update = Translations$update$en.internal(_root);
	late final Translations$editor$en editor = Translations$editor$en.internal(_root);
	late final Translations$evoru$en evoru = Translations$evoru$en.internal(_root);
}

// Path: common
class Translations$common$en {
	Translations$common$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Done'
	String get done => 'Done';

	/// en: 'Continue'
	String get continueBtn => 'Continue';

	/// en: 'Cancel'
	String get cancel => 'Cancel';
}

// Path: home
class Translations$home$en {
	Translations$home$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations
	late final Translations$home$tabs$en tabs = Translations$home$tabs$en.internal(_root);
	late final Translations$home$titles$en titles = Translations$home$titles$en.internal(_root);
	late final Translations$home$tooltips$en tooltips = Translations$home$tooltips$en.internal(_root);
	late final Translations$home$create$en create = Translations$home$create$en.internal(_root);

	/// en: 'Welcome to Evoru'
	String get welcome => 'Welcome to Evoru';

	/// en: 'The file you selected is not supported. Please select an sbn, sbn2, sba, or pdf file.'
	String get invalidFormat => 'The file you selected is not supported. Please select an sbn, sbn2, sba, or pdf file.';

	/// en: 'No files found'
	String get noFiles => 'No files found';

	/// en: 'No preview available'
	String get noPreviewAvailable => 'No preview available';

	/// en: 'Tap the + button to create a new note'
	String get createNewNote => 'Tap the + button to create a new note';

	/// en: 'Go back to the previous folder'
	String get backFolder => 'Go back to the previous folder';

	late final Translations$home$newFolder$en newFolder = Translations$home$newFolder$en.internal(_root);
	late final Translations$home$renameNote$en renameNote = Translations$home$renameNote$en.internal(_root);
	late final Translations$home$moveNote$en moveNote = Translations$home$moveNote$en.internal(_root);

	/// en: 'Delete note'
	String get deleteNote => 'Delete note';

	late final Translations$home$deleteNoteDialog$en deleteNoteDialog = Translations$home$deleteNoteDialog$en.internal(_root);
	late final Translations$home$renameFolder$en renameFolder = Translations$home$renameFolder$en.internal(_root);
	late final Translations$home$deleteFolder$en deleteFolder = Translations$home$deleteFolder$en.internal(_root);
	late final Translations$home$sort$en sort = Translations$home$sort$en.internal(_root);
	late final Translations$home$layout$en layout = Translations$home$layout$en.internal(_root);
}

// Path: sentry
class Translations$sentry$en {
	Translations$sentry$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations
	late final Translations$sentry$consent$en consent = Translations$sentry$consent$en.internal(_root);
}

// Path: settings
class Translations$settings$en {
	Translations$settings$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations
	late final Translations$settings$prefCategories$en prefCategories = Translations$settings$prefCategories$en.internal(_root);
	late final Translations$settings$prefLabels$en prefLabels = Translations$settings$prefLabels$en.internal(_root);
	late final Translations$settings$prefDescriptions$en prefDescriptions = Translations$settings$prefDescriptions$en.internal(_root);
	late final Translations$settings$themeModes$en themeModes = Translations$settings$themeModes$en.internal(_root);
	late final Translations$settings$layoutSizes$en layoutSizes = Translations$settings$layoutSizes$en.internal(_root);
	late final Translations$settings$accentColorPicker$en accentColorPicker = Translations$settings$accentColorPicker$en.internal(_root);

	/// en: 'Auto'
	String get systemLanguage => 'Auto';

	List<String> get axisDirections => [
		'Top',
		'Right',
		'Bottom',
		'Left',
	];
	late final Translations$settings$reset$en reset = Translations$settings$reset$en.internal(_root);

	/// en: 'Resync everything'
	String get resyncEverything => 'Resync everything';

	/// en: 'Open Evoru folder'
	String get openDataDir => 'Open Evoru folder';

	late final Translations$settings$customDataDir$en customDataDir = Translations$settings$customDataDir$en.internal(_root);

	/// en: 'Never'
	String get autosaveDisabled => 'Never';

	/// en: 'Never'
	String get shapeRecognitionDisabled => 'Never';
}

// Path: logs
class Translations$logs$en {
	Translations$logs$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Logs'
	String get logs => 'Logs';

	/// en: 'View logs'
	String get viewLogs => 'View logs';

	/// en: 'Logs contain information useful for debugging and development'
	String get debuggingInfo => 'Logs contain information useful for debugging and development';

	/// en: 'No logs here!'
	String get noLogs => 'No logs here!';

	/// en: 'Logs will appear here as you use the app'
	String get useTheApp => 'Logs will appear here as you use the app';
}

// Path: login
class Translations$login$en {
	Translations$login$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Login'
	String get title => 'Login';

	late final Translations$login$form$en form = Translations$login$form$en.internal(_root);

	/// en: 'Don't have an account yet? ${linkToSignup(Sign up now)}!'
	TextSpan signup({required InlineSpanBuilder linkToSignup}) => TextSpan(children: [
		const TextSpan(text: 'Don\'t have an account yet? '),
		linkToSignup('Sign up now'),
		const TextSpan(text: '!'),
	]);

	/// en: 'Not you? ${undoLogin(Choose another account)}.'
	TextSpan notYou({required InlineSpanBuilder undoLogin}) => TextSpan(children: [
		const TextSpan(text: 'Not you? '),
		undoLogin('Choose another account'),
		const TextSpan(text: '.'),
	]);

	late final Translations$login$status$en status = Translations$login$status$en.internal(_root);
	late final Translations$login$ncLoginStep$en ncLoginStep = Translations$login$ncLoginStep$en.internal(_root);
	late final Translations$login$encLoginStep$en encLoginStep = Translations$login$encLoginStep$en.internal(_root);
}

// Path: profile
class Translations$profile$en {
	Translations$profile$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'My profile'
	String get title => 'My profile';

	/// en: 'Log out'
	String get logout => 'Log out';

	/// en: 'You're using $used of $total ($percent%)'
	String quotaUsage({required Object used, required Object total, required Object percent}) => 'You\'re using ${used} of ${total} (${percent}%)';

	/// en: 'You're using $used'
	String quotaUsageUncapped({required Object used}) => 'You\'re using ${used}';

	/// en: 'Connected to'
	String get connectedTo => 'Connected to';

	late final Translations$profile$quickLinks$en quickLinks = Translations$profile$quickLinks$en.internal(_root);

	/// en: 'Frequently asked questions'
	String get faqTitle => 'Frequently asked questions';

	List<dynamic> get faq => [
		Translations$profile$faq$0$en.internal(_root),
		Translations$profile$faq$1$en.internal(_root),
		Translations$profile$faq$2$en.internal(_root),
		Translations$profile$faq$3$en.internal(_root),
	];
}

// Path: appInfo
class Translations$appInfo$en {
	Translations$appInfo$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Evoru — Based on Saber (GPLv3) • Copyright © 2022-$buildYear Adil Hanney This program comes with absolutely no warranty. This is free software, and you are welcome to redistribute it under certain conditions.'
	String licenseNotice({required Object buildYear}) => 'Evoru — Based on Saber (GPLv3) • Copyright © 2022-${buildYear} Adil Hanney\nThis program comes with absolutely no warranty. This is free software, and you are welcome to redistribute it under certain conditions.';

	/// en: 'DEBUG'
	String get debug => 'DEBUG';

	/// en: 'Tap here to sponsor me or buy more storage'
	String get sponsorButton => 'Tap here to sponsor me or buy more storage';

	/// en: 'Tap here to view more license information'
	String get licenseButton => 'Tap here to view more license information';

	/// en: 'Tap here to view the privacy policy'
	String get privacyPolicyButton => 'Tap here to view the privacy policy';
}

// Path: update
class Translations$update$en {
	Translations$update$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Update available'
	String get updateAvailable => 'Update available';

	/// en: 'A new version of the app is available:'
	String get updateAvailableDescription => 'A new version of the app is available:';

	/// en: 'Update'
	String get update => 'Update';

	/// en: 'The download isn't available yet for your platform. Please check back shortly.'
	String get downloadNotAvailableYet => 'The download isn\'t available yet for your platform. Please check back shortly.';
}

// Path: editor
class Translations$editor$en {
	Translations$editor$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations
	late final Translations$editor$toolbar$en toolbar = Translations$editor$toolbar$en.internal(_root);
	late final Translations$editor$pens$en pens = Translations$editor$pens$en.internal(_root);
	late final Translations$editor$penOptions$en penOptions = Translations$editor$penOptions$en.internal(_root);
	late final Translations$editor$colors$en colors = Translations$editor$colors$en.internal(_root);
	late final Translations$editor$imageOptions$en imageOptions = Translations$editor$imageOptions$en.internal(_root);
	late final Translations$editor$selectionBar$en selectionBar = Translations$editor$selectionBar$en.internal(_root);
	late final Translations$editor$menu$en menu = Translations$editor$menu$en.internal(_root);
	late final Translations$editor$photoPdfError$en photoPdfError = Translations$editor$photoPdfError$en.internal(_root);
	late final Translations$editor$readOnlyBanner$en readOnlyBanner = Translations$editor$readOnlyBanner$en.internal(_root);
	late final Translations$editor$versionTooNew$en versionTooNew = Translations$editor$versionTooNew$en.internal(_root);
	late final Translations$editor$quill$en quill = Translations$editor$quill$en.internal(_root);
	late final Translations$editor$hud$en hud = Translations$editor$hud$en.internal(_root);

	/// en: 'Pages'
	String get pages => 'Pages';

	/// en: 'Untitled'
	String get untitled => 'Untitled';

	/// en: 'Saving your changes… You can safely exit the editor when it's done'
	String get needsToSaveBeforeExiting => 'Saving your changes… You can safely exit the editor when it\'s done';
}

// Path: evoru
class Translations$evoru$en {
	Translations$evoru$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Based on Saber (GPLv3)'
	String get basedOnSaber => 'Based on Saber (GPLv3)';

	late final Translations$evoru$tutorial$en tutorial = Translations$evoru$tutorial$en.internal(_root);
	late final Translations$evoru$notebook$en notebook = Translations$evoru$notebook$en.internal(_root);
	late final Translations$evoru$trash$en trash = Translations$evoru$trash$en.internal(_root);
	late final Translations$evoru$drive$en drive = Translations$evoru$drive$en.internal(_root);
	late final Translations$evoru$settings$en settings = Translations$evoru$settings$en.internal(_root);
	late final Translations$evoru$patterns$en patterns = Translations$evoru$patterns$en.internal(_root);
	late final Translations$evoru$shapes$en shapes = Translations$evoru$shapes$en.internal(_root);
	late final Translations$evoru$editor$en editor = Translations$evoru$editor$en.internal(_root);
	late final Translations$evoru$whiteboard$en whiteboard = Translations$evoru$whiteboard$en.internal(_root);
	late final Translations$evoru$exportPdf$en exportPdf = Translations$evoru$exportPdf$en.internal(_root);
	late final Translations$evoru$cover$en cover = Translations$evoru$cover$en.internal(_root);
	late final Translations$evoru$penTuning$en penTuning = Translations$evoru$penTuning$en.internal(_root);
}

// Path: home.tabs
class Translations$home$tabs$en {
	Translations$home$tabs$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Home'
	String get home => 'Home';

	/// en: 'Browse'
	String get browse => 'Browse';

	/// en: 'Whiteboard'
	String get whiteboard => 'Whiteboard';

	/// en: 'Trash'
	String get trash => 'Trash';

	/// en: 'Settings'
	String get settings => 'Settings';
}

// Path: home.titles
class Translations$home$titles$en {
	Translations$home$titles$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Recent notes'
	String get home => 'Recent notes';

	/// en: 'Browse'
	String get browse => 'Browse';

	/// en: 'Whiteboard'
	String get whiteboard => 'Whiteboard';

	/// en: 'Settings'
	String get settings => 'Settings';
}

// Path: home.tooltips
class Translations$home$tooltips$en {
	Translations$home$tooltips$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'New note'
	String get newNote => 'New note';

	/// en: 'Show update dialog'
	String get showUpdateDialog => 'Show update dialog';

	/// en: 'Export note'
	String get exportNote => 'Export note';
}

// Path: home.create
class Translations$home$create$en {
	Translations$home$create$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'New note'
	String get newNote => 'New note';

	/// en: 'Import note'
	String get importNote => 'Import note';
}

// Path: home.newFolder
class Translations$home$newFolder$en {
	Translations$home$newFolder$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'New folder'
	String get newFolder => 'New folder';

	/// en: 'Folder name'
	String get folderName => 'Folder name';

	/// en: 'Create'
	String get create => 'Create';

	/// en: 'Folder name can't be empty'
	String get folderNameEmpty => 'Folder name can\'t be empty';

	/// en: 'Folder name can't contain a slash'
	String get folderNameContainsSlash => 'Folder name can\'t contain a slash';

	/// en: 'Folder already exists'
	String get folderNameExists => 'Folder already exists';
}

// Path: home.renameNote
class Translations$home$renameNote$en {
	Translations$home$renameNote$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Rename note'
	String get renameNote => 'Rename note';

	/// en: 'Note name'
	String get noteName => 'Note name';

	/// en: 'Rename'
	String get rename => 'Rename';

	/// en: 'Note name can't be empty'
	String get noteNameEmpty => 'Note name can\'t be empty';

	/// en: 'A note with this name already exists'
	String get noteNameExists => 'A note with this name already exists';

	/// en: 'Note name contains forbidden characters'
	String get noteNameForbiddenCharacters => 'Note name contains forbidden characters';

	/// en: 'Note name reserved'
	String get noteNameReserved => 'Note name reserved';
}

// Path: home.moveNote
class Translations$home$moveNote$en {
	Translations$home$moveNote$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Move note'
	String get moveNote => 'Move note';

	/// en: 'Move $n notes'
	String moveNotes({required Object n}) => 'Move ${n} notes';

	/// en: 'Move $f'
	String moveName({required Object f}) => 'Move ${f}';

	/// en: 'Move'
	String get move => 'Move';

	/// en: 'Note will be renamed to $newName'
	String renamedTo({required Object newName}) => 'Note will be renamed to ${newName}';

	/// en: 'The following notes will be renamed:'
	String get multipleRenamedTo => 'The following notes will be renamed:';

	/// en: '$n notes will be renamed to avoid conflicts'
	String numberRenamedTo({required Object n}) => '${n} notes will be renamed to avoid conflicts';
}

// Path: home.deleteNoteDialog
class Translations$home$deleteNoteDialog$en {
	Translations$home$deleteNoteDialog$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Delete $n notes'
	String deleteNotes({required Object n}) => 'Delete ${n} notes';

	/// en: 'Delete $f'
	String deleteName({required Object f}) => 'Delete ${f}';

	/// en: '(one) {Permanently delete the selected note?} (other) {Permanently delete the selected notes?}'
	String confirmDelete({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Permanently delete the selected note?',
		other: 'Permanently delete the selected notes?',
	);

	/// en: 'Delete'
	String get delete => 'Delete';
}

// Path: home.renameFolder
class Translations$home$renameFolder$en {
	Translations$home$renameFolder$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Rename folder'
	String get renameFolder => 'Rename folder';

	/// en: 'Folder name'
	String get folderName => 'Folder name';

	/// en: 'Rename'
	String get rename => 'Rename';

	/// en: 'Folder name can't be empty'
	String get folderNameEmpty => 'Folder name can\'t be empty';

	/// en: 'Folder name can't contain a slash'
	String get folderNameContainsSlash => 'Folder name can\'t contain a slash';

	/// en: 'A folder with this name already exists'
	String get folderNameExists => 'A folder with this name already exists';
}

// Path: home.deleteFolder
class Translations$home$deleteFolder$en {
	Translations$home$deleteFolder$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Delete folder'
	String get deleteFolder => 'Delete folder';

	/// en: 'Delete $f'
	String deleteName({required Object f}) => 'Delete ${f}';

	/// en: 'Delete'
	String get delete => 'Delete';

	/// en: 'Also delete all notes inside this folder'
	String get alsoDeleteContents => 'Also delete all notes inside this folder';
}

// Path: home.sort
class Translations$home$sort$en {
	Translations$home$sort$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Sort by'
	String get sortBy => 'Sort by';

	/// en: 'Name (A-Z)'
	String get nameAToZ => 'Name (A-Z)';

	/// en: 'Name (Z-A)'
	String get nameZToA => 'Name (Z-A)';

	/// en: 'Edited (Newest first)'
	String get lastModifiedNewToOld => 'Edited (Newest first)';

	/// en: 'Edited (Oldest first)'
	String get lastModifiedOldToNew => 'Edited (Oldest first)';
}

// Path: home.layout
class Translations$home$layout$en {
	Translations$home$layout$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Layout'
	String get layout => 'Layout';

	/// en: 'Masonry grid'
	String get masonryGrid => 'Masonry grid';

	/// en: 'Simple grid'
	String get simpleGrid => 'Simple grid';
}

// Path: sentry.consent
class Translations$sentry$consent$en {
	Translations$sentry$consent$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Help improve Evoru?'
	String get title => 'Help improve Evoru?';

	late final Translations$sentry$consent$description$en description = Translations$sentry$consent$description$en.internal(_root);
	late final Translations$sentry$consent$answers$en answers = Translations$sentry$consent$answers$en.internal(_root);
}

// Path: settings.prefCategories
class Translations$settings$prefCategories$en {
	Translations$settings$prefCategories$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'General'
	String get general => 'General';

	/// en: 'Writing'
	String get writing => 'Writing';

	/// en: 'Editor'
	String get editor => 'Editor';

	/// en: 'Performance'
	String get performance => 'Performance';

	/// en: 'Advanced'
	String get advanced => 'Advanced';
}

// Path: settings.prefLabels
class Translations$settings$prefLabels$en {
	Translations$settings$prefLabels$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Language'
	String get locale => 'Language';

	/// en: 'App theme'
	String get appTheme => 'App theme';

	/// en: 'Theme type'
	String get platform => 'Theme type';

	/// en: 'Layout type'
	String get layoutSize => 'Layout type';

	/// en: 'Custom accent color'
	String get customAccentColor => 'Custom accent color';

	/// en: 'Atkinson Hyperlegible font'
	String get hyperlegibleFont => 'Atkinson Hyperlegible font';

	/// en: 'Check for Evoru updates'
	String get shouldCheckForUpdates => 'Check for Evoru updates';

	/// en: 'Faster updates'
	String get shouldAlwaysAlertForUpdates => 'Faster updates';

	/// en: 'Allow insecure connections'
	String get allowInsecureConnections => 'Allow insecure connections';

	/// en: 'Toolbar position'
	String get editorToolbarAlignment => 'Toolbar position';

	/// en: 'Show the toolbar in fullscreen mode'
	String get editorToolbarShowInFullscreen => 'Show the toolbar in fullscreen mode';

	/// en: 'Invert notes in dark mode'
	String get editorAutoInvert => 'Invert notes in dark mode';

	/// en: 'Prefer greyscale colors'
	String get preferGreyscale => 'Prefer greyscale colors';

	/// en: 'Maximum image size'
	String get maxImageSize => 'Maximum image size';

	/// en: 'Auto-clear the whiteboard'
	String get autoClearWhiteboardOnExit => 'Auto-clear the whiteboard';

	/// en: 'Auto-disable the eraser'
	String get disableEraserAfterUse => 'Auto-disable the eraser';

	/// en: 'Hide the finger drawing toggle'
	String get hideFingerDrawingToggle => 'Hide the finger drawing toggle';

	/// en: 'Auto-disable finger drawing'
	String get autoDisableFingerDrawingWhenStylusDetected => 'Auto-disable finger drawing';

	/// en: 'Prompt you to rename new notes'
	String get editorPromptRename => 'Prompt you to rename new notes';

	/// en: 'Don't save preset colors in recent colors'
	String get recentColorsDontSavePresets => 'Don\'t save preset colors in recent colors';

	/// en: 'How many recent colors to store'
	String get recentColorsLength => 'How many recent colors to store';

	/// en: 'Print page indicators'
	String get printPageIndicators => 'Print page indicators';

	/// en: 'Auto-save'
	String get autosave => 'Auto-save';

	/// en: 'Shape recognition delay'
	String get shapeRecognitionDelay => 'Shape recognition delay';

	/// en: 'Auto straighten lines'
	String get autoStraightenLines => 'Auto straighten lines';

	/// en: 'Custom Evoru folder'
	String get customDataDir => 'Custom Evoru folder';

	/// en: 'Error reporting'
	String get sentry => 'Error reporting';
}

// Path: settings.prefDescriptions
class Translations$settings$prefDescriptions$en {
	Translations$settings$prefDescriptions$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Increases legibility for users with low vision'
	String get hyperlegibleFont => 'Increases legibility for users with low vision';

	/// en: '(Not recommended) Allow Evoru to connect to servers with self-signed/untrusted certificates'
	String get allowInsecureConnections => '(Not recommended) Allow Evoru to connect to servers with self-signed/untrusted certificates';

	/// en: 'For e-ink displays'
	String get preferGreyscale => 'For e-ink displays';

	/// en: 'Clears the whiteboard after you exit the app'
	String get autoClearWhiteboardOnExit => 'Clears the whiteboard after you exit the app';

	/// en: 'Automatically switches back to the pen after using the eraser'
	String get disableEraserAfterUse => 'Automatically switches back to the pen after using the eraser';

	/// en: 'Larger images will be compressed'
	String get maxImageSize => 'Larger images will be compressed';

	late final Translations$settings$prefDescriptions$hideFingerDrawing$en hideFingerDrawing = Translations$settings$prefDescriptions$hideFingerDrawing$en.internal(_root);

	/// en: 'Turn off finger drawing when a stylus is detected'
	String get autoDisableFingerDrawingWhenStylusDetected => 'Turn off finger drawing when a stylus is detected';

	/// en: 'You can always rename notes later'
	String get editorPromptRename => 'You can always rename notes later';

	/// en: 'Show page indicators in exports'
	String get printPageIndicators => 'Show page indicators in exports';

	/// en: 'Auto-save after a short delay, or never'
	String get autosave => 'Auto-save after a short delay, or never';

	/// en: 'How often to update the shape preview'
	String get shapeRecognitionDelay => 'How often to update the shape preview';

	/// en: 'Straightens long lines without having to use the shape pen'
	String get autoStraightenLines => 'Straightens long lines without having to use the shape pen';

	/// en: 'Tell me about updates as soon as they're available'
	String get shouldAlwaysAlertForUpdates => 'Tell me about updates as soon as they\'re available';

	late final Translations$settings$prefDescriptions$sentry$en sentry = Translations$settings$prefDescriptions$sentry$en.internal(_root);
}

// Path: settings.themeModes
class Translations$settings$themeModes$en {
	Translations$settings$themeModes$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'System'
	String get system => 'System';

	/// en: 'Light'
	String get light => 'Light';

	/// en: 'Dark'
	String get dark => 'Dark';
}

// Path: settings.layoutSizes
class Translations$settings$layoutSizes$en {
	Translations$settings$layoutSizes$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Auto'
	String get auto => 'Auto';

	/// en: 'Phone'
	String get phone => 'Phone';

	/// en: 'Tablet'
	String get tablet => 'Tablet';
}

// Path: settings.accentColorPicker
class Translations$settings$accentColorPicker$en {
	Translations$settings$accentColorPicker$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Pick a color'
	String get pickAColor => 'Pick a color';
}

// Path: settings.reset
class Translations$settings$reset$en {
	Translations$settings$reset$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Reset this setting?'
	String get title => 'Reset this setting?';

	/// en: 'Reset'
	String get button => 'Reset';
}

// Path: settings.customDataDir
class Translations$settings$customDataDir$en {
	Translations$settings$customDataDir$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Cancel'
	String get cancel => 'Cancel';

	/// en: 'Select'
	String get select => 'Select';

	/// en: 'Selected folder must be empty'
	String get mustBeEmpty => 'Selected folder must be empty';

	/// en: 'Make sure syncing is complete before changing the folder'
	String get mustBeDoneSyncing => 'Make sure syncing is complete before changing the folder';

	/// en: 'This feature is currently only for developers. Using it will likely result in data loss.'
	String get unsupported => 'This feature is currently only for developers. Using it will likely result in data loss.';
}

// Path: login.form
class Translations$login$form$en {
	Translations$login$form$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'By logging in, you agree to the ${linkToPrivacyPolicy(Privacy Policy)}.'
	TextSpan agreeToPrivacyPolicy({required InlineSpanBuilder linkToPrivacyPolicy}) => TextSpan(children: [
		const TextSpan(text: 'By logging in, you agree to the '),
		linkToPrivacyPolicy('Privacy Policy'),
		const TextSpan(text: '.'),
	]);
}

// Path: login.status
class Translations$login$status$en {
	Translations$login$status$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Logged out'
	String get loggedOut => 'Logged out';

	/// en: 'Tap to log in with Nextcloud'
	String get tapToLogin => 'Tap to log in with Nextcloud';

	/// en: 'Hi, $u!'
	String hi({required Object u}) => 'Hi, ${u}!';

	/// en: 'Almost ready for syncing, tap to finish logging in'
	String get almostDone => 'Almost ready for syncing, tap to finish logging in';

	/// en: 'Logged in with Nextcloud'
	String get loggedIn => 'Logged in with Nextcloud';
}

// Path: login.ncLoginStep
class Translations$login$ncLoginStep$en {
	Translations$login$ncLoginStep$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Choose where you want to store your data:'
	String get whereToStoreData => 'Choose where you want to store your data:';

	/// en: 'Saber's Nextcloud server'
	String get saberNcServer => 'Saber\'s Nextcloud server';

	/// en: 'Other Nextcloud server'
	String get otherNcServer => 'Other Nextcloud server';

	/// en: 'Server URL'
	String get serverUrl => 'Server URL';

	/// en: 'Login with Saber'
	String get loginWithSaber => 'Login with Saber';

	/// en: 'Login with Nextcloud'
	String get loginWithNextcloud => 'Login with Nextcloud';

	late final Translations$login$ncLoginStep$loginFlow$en loginFlow = Translations$login$ncLoginStep$loginFlow$en.internal(_root);
}

// Path: login.encLoginStep
class Translations$login$encLoginStep$en {
	Translations$login$encLoginStep$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'To protect your data, please enter your encryption password:'
	String get enterEncPassword => 'To protect your data, please enter your encryption password:';

	/// en: 'New to Saber? Just enter a new encryption password.'
	String get newToSaber => 'New to Saber? Just enter a new encryption password.';

	/// en: 'Encryption password'
	String get encPassword => 'Encryption password';

	/// en: 'Frequently asked questions'
	String get encFaqTitle => 'Frequently asked questions';

	/// en: 'Decryption failed with the provided password. Please try entering it again.'
	String get wrongEncPassword => 'Decryption failed with the provided password. Please try entering it again.';

	/// en: 'Something went wrong connecting to the server. Please try again later.'
	String get connectionFailed => 'Something went wrong connecting to the server. Please try again later.';

	List<dynamic> get encFaq => [
		Translations$login$encLoginStep$encFaq$0$en.internal(_root),
		Translations$login$encLoginStep$encFaq$1$en.internal(_root),
		Translations$login$encLoginStep$encFaq$2$en.internal(_root),
	];
}

// Path: profile.quickLinks
class Translations$profile$quickLinks$en {
	Translations$profile$quickLinks$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Server homepage'
	String get serverHomepage => 'Server homepage';

	/// en: 'Delete account'
	String get deleteAccount => 'Delete account';
}

// Path: profile.faq.0
class Translations$profile$faq$0$en {
	Translations$profile$faq$0$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Will I lose my notes if I log out?'
	String get q => 'Will I lose my notes if I log out?';

	/// en: 'No. Your notes will remain both on your device and on the server. They won't be synced with the server until you log back in. Make sure syncing is complete before logging out so you don't lose any data (see the sync progress on the home screen).'
	String get a => 'No. Your notes will remain both on your device and on the server. They won\'t be synced with the server until you log back in. Make sure syncing is complete before logging out so you don\'t lose any data (see the sync progress on the home screen).';
}

// Path: profile.faq.1
class Translations$profile$faq$1$en {
	Translations$profile$faq$1$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'How do I change my Nextcloud password?'
	String get q => 'How do I change my Nextcloud password?';

	/// en: 'Go to your server website and log in. Then go to Settings > Security > Change password. You'll need to log out and log back in to Saber after changing your password.'
	String get a => 'Go to your server website and log in. Then go to Settings > Security > Change password. You\'ll need to log out and log back in to Saber after changing your password.';
}

// Path: profile.faq.2
class Translations$profile$faq$2$en {
	Translations$profile$faq$2$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'How do I change my encryption password?'
	String get q => 'How do I change my encryption password?';

	/// en: '0. Make sure syncing is complete (see the sync progress on the home screen). 1. Log out of Saber. 2. Go to your server website and delete your 'Saber' folder. This will delete all your notes from the server. 3. Log back in to Saber. You can choose a new encryption password when logging in. 4. Don't forget to log out and log back in to Saber on your other devices too.'
	String get a => '0. Make sure syncing is complete (see the sync progress on the home screen).\n1. Log out of Saber.\n2. Go to your server website and delete your \'Saber\' folder. This will delete all your notes from the server.\n3. Log back in to Saber. You can choose a new encryption password when logging in.\n4. Don\'t forget to log out and log back in to Saber on your other devices too.';
}

// Path: profile.faq.3
class Translations$profile$faq$3$en {
	Translations$profile$faq$3$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'How can I delete my account?'
	String get q => 'How can I delete my account?';

	/// en: 'Tap on the "Delete account" button above, and login if needed. If you are using the official Saber server, your account will be deleted after a 1 week grace period. You can contact me at adilhanney@disroot.org during this period to cancel the deletion. If you are using a third party server, there might not be an option to delete your account: you'll need to consult the server's privacy policy for more information.'
	String get a => 'Tap on the "${_root.profile.quickLinks.deleteAccount}" button above, and login if needed.\nIf you are using the official Saber server, your account will be deleted after a 1 week grace period. You can contact me at adilhanney@disroot.org during this period to cancel the deletion.\nIf you are using a third party server, there might not be an option to delete your account: you\'ll need to consult the server\'s privacy policy for more information.';
}

// Path: editor.toolbar
class Translations$editor$toolbar$en {
	Translations$editor$toolbar$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Toggle colors (Ctrl C)'
	String get toggleColors => 'Toggle colors (Ctrl C)';

	/// en: 'Select'
	String get select => 'Select';

	/// en: 'Toggle eraser (Ctrl E)'
	String get toggleEraser => 'Toggle eraser (Ctrl E)';

	/// en: 'Images'
	String get photo => 'Images';

	/// en: 'Text'
	String get text => 'Text';

	/// en: 'Toggle finger drawing (Ctrl F)'
	String get toggleFingerDrawing => 'Toggle finger drawing (Ctrl F)';

	/// en: 'Undo'
	String get undo => 'Undo';

	/// en: 'Redo'
	String get redo => 'Redo';

	/// en: 'Export (Ctrl Shift S)'
	String get export => 'Export (Ctrl Shift S)';

	/// en: 'Export as:'
	String get exportAs => 'Export as:';

	/// en: 'Toggle fullscreen (F11)'
	String get fullscreen => 'Toggle fullscreen (F11)';
}

// Path: editor.pens
class Translations$editor$pens$en {
	Translations$editor$pens$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Fountain pen'
	String get fountainPen => 'Fountain pen';

	/// en: 'Ballpoint pen'
	String get ballpointPen => 'Ballpoint pen';

	/// en: 'Highlighter'
	String get highlighter => 'Highlighter';

	/// en: 'Pencil'
	String get pencil => 'Pencil';

	/// en: 'Shape pen'
	String get shapePen => 'Shape pen';

	/// en: 'Laser pointer'
	String get laserPointer => 'Laser pointer';
}

// Path: editor.penOptions
class Translations$editor$penOptions$en {
	Translations$editor$penOptions$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Size'
	String get size => 'Size';
}

// Path: editor.colors
class Translations$editor$colors$en {
	Translations$editor$colors$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Color picker'
	String get colorPicker => 'Color picker';

	/// en: 'Custom $b $h'
	String customBrightnessHue({required Object b, required Object h}) => 'Custom ${b} ${h}';

	/// en: 'Custom $h'
	String customHue({required Object h}) => 'Custom ${h}';

	/// en: 'dark'
	String get dark => 'dark';

	/// en: 'light'
	String get light => 'light';

	/// en: 'Black'
	String get black => 'Black';

	/// en: 'Dark grey'
	String get darkGrey => 'Dark grey';

	/// en: 'Grey'
	String get grey => 'Grey';

	/// en: 'Light grey'
	String get lightGrey => 'Light grey';

	/// en: 'White'
	String get white => 'White';

	/// en: 'Red'
	String get red => 'Red';

	/// en: 'Green'
	String get green => 'Green';

	/// en: 'Cyan'
	String get cyan => 'Cyan';

	/// en: 'Blue'
	String get blue => 'Blue';

	/// en: 'Yellow'
	String get yellow => 'Yellow';

	/// en: 'Purple'
	String get purple => 'Purple';

	/// en: 'Pink'
	String get pink => 'Pink';

	/// en: 'Orange'
	String get orange => 'Orange';

	/// en: 'Pastel red'
	String get pastelRed => 'Pastel red';

	/// en: 'Pastel orange'
	String get pastelOrange => 'Pastel orange';

	/// en: 'Pastel yellow'
	String get pastelYellow => 'Pastel yellow';

	/// en: 'Pastel green'
	String get pastelGreen => 'Pastel green';

	/// en: 'Pastel cyan'
	String get pastelCyan => 'Pastel cyan';

	/// en: 'Pastel blue'
	String get pastelBlue => 'Pastel blue';

	/// en: 'Pastel purple'
	String get pastelPurple => 'Pastel purple';

	/// en: 'Pastel pink'
	String get pastelPink => 'Pastel pink';
}

// Path: editor.imageOptions
class Translations$editor$imageOptions$en {
	Translations$editor$imageOptions$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Image options'
	String get title => 'Image options';

	/// en: 'Invertible'
	String get invertible => 'Invertible';

	/// en: 'Download'
	String get download => 'Download';

	/// en: 'Set as background'
	String get setAsBackground => 'Set as background';

	/// en: 'Remove as background'
	String get removeAsBackground => 'Remove as background';

	/// en: 'Delete'
	String get delete => 'Delete';
}

// Path: editor.selectionBar
class Translations$editor$selectionBar$en {
	Translations$editor$selectionBar$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Delete'
	String get delete => 'Delete';

	/// en: 'Duplicate'
	String get duplicate => 'Duplicate';
}

// Path: editor.menu
class Translations$editor$menu$en {
	Translations$editor$menu$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Clear page $page/$totalPages'
	String clearPage({required Object page, required Object totalPages}) => 'Clear page ${page}/${totalPages}';

	/// en: 'Clear all pages'
	String get clearAllPages => 'Clear all pages';

	/// en: 'Insert page below'
	String get insertPage => 'Insert page below';

	/// en: 'Duplicate page'
	String get duplicatePage => 'Duplicate page';

	/// en: 'Delete page'
	String get deletePage => 'Delete page';

	/// en: 'Line height'
	String get lineHeight => 'Line height';

	/// en: 'Also controls the text size for typed notes'
	String get lineHeightDescription => 'Also controls the text size for typed notes';

	/// en: 'Line thickness'
	String get lineThickness => 'Line thickness';

	/// en: 'Background line thickness'
	String get lineThicknessDescription => 'Background line thickness';

	/// en: 'Background image fit'
	String get backgroundImageFit => 'Background image fit';

	/// en: 'Background pattern'
	String get backgroundPattern => 'Background pattern';

	/// en: 'Import'
	String get import => 'Import';

	/// en: 'Watch for updates on the server'
	String get watchServer => 'Watch for updates on the server';

	/// en: 'Editing is disabled while watching the server'
	String get watchServerReadOnly => 'Editing is disabled while watching the server';

	late final Translations$editor$menu$boxFits$en boxFits = Translations$editor$menu$boxFits$en.internal(_root);
	late final Translations$editor$menu$bgPatterns$en bgPatterns = Translations$editor$menu$bgPatterns$en.internal(_root);
}

// Path: editor.photoPdfError
class Translations$editor$photoPdfError$en {
	Translations$editor$photoPdfError$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Error'
	String get title => 'Error';

	/// en: 'PDF files cannot be added as image. Use "Import > PDF" for that.'
	String get message => 'PDF files cannot be added as image. Use "${_root.editor.menu.import} > PDF" for that.';
}

// Path: editor.readOnlyBanner
class Translations$editor$readOnlyBanner$en {
	Translations$editor$readOnlyBanner$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Read-only mode'
	String get title => 'Read-only mode';

	/// en: 'You are currently watching for updates on the server. Editing is disabled in this mode.'
	String get watchingServer => 'You are currently watching for updates on the server. Editing is disabled in this mode.';

	/// en: 'Failed to load note. It may be corrupted or still being downloaded.'
	String get corrupted => 'Failed to load note. It may be corrupted or still being downloaded.';
}

// Path: editor.versionTooNew
class Translations$editor$versionTooNew$en {
	Translations$editor$versionTooNew$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'This note was edited using a newer version of Evoru'
	String get title => 'This note was edited using a newer version of Evoru';

	/// en: 'Editing this note may result in some information being lost. Do you want to ignore this and edit it anyway?'
	String get subtitle => 'Editing this note may result in some information being lost. Do you want to ignore this and edit it anyway?';

	/// en: 'Allow editing'
	String get allowEditing => 'Allow editing';
}

// Path: editor.quill
class Translations$editor$quill$en {
	Translations$editor$quill$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Type something here…'
	String get typeSomething => 'Type something here…';
}

// Path: editor.hud
class Translations$editor$hud$en {
	Translations$editor$hud$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Unlock zoom'
	String get unlockZoom => 'Unlock zoom';

	/// en: 'Lock zoom'
	String get lockZoom => 'Lock zoom';

	/// en: 'Enable single-finger panning'
	String get unlockSingleFingerPan => 'Enable single-finger panning';

	/// en: 'Disable single-finger panning'
	String get lockSingleFingerPan => 'Disable single-finger panning';

	/// en: 'Unlock panning to horizontal or vertical'
	String get unlockAxisAlignedPan => 'Unlock panning to horizontal or vertical';

	/// en: 'Lock panning to horizontal or vertical'
	String get lockAxisAlignedPan => 'Lock panning to horizontal or vertical';
}

// Path: evoru.tutorial
class Translations$evoru$tutorial$en {
	Translations$evoru$tutorial$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Skip'
	String get skip => 'Skip';

	/// en: 'Back'
	String get back => 'Back';

	/// en: 'Next'
	String get next => 'Next';

	/// en: 'View tutorial'
	String get viewTutorial => 'View tutorial';

	/// en: 'Sign in'
	String get signIn => 'Sign in';

	/// en: 'Optional'
	String get optional => 'Optional';

	/// en: 'Quick gestures'
	String get step1Title => 'Quick gestures';

	/// en: 'Tap and slide'
	String get step1Item1Title => 'Tap and slide';

	/// en: 'Tap and slide with your finger to select without switching tools.'
	String get step1Item1Body => 'Tap and slide with your finger to select without switching tools.';

	/// en: 'Scratch to erase'
	String get step1Item2Title => 'Scratch to erase';

	/// en: 'Scratch over any stroke to erase it instantly.'
	String get step1Item2Body => 'Scratch over any stroke to erase it instantly.';

	/// en: 'Smart shapes'
	String get step2Title => 'Smart shapes';

	/// en: 'Hold still'
	String get step2Item1Title => 'Hold still';

	/// en: 'Stay still for a moment at the end of the stroke to turn it into a perfect shape.'
	String get step2Item1Body => 'Stay still for a moment at the end of the stroke to turn it into a perfect shape.';

	/// en: 'Or use the Auto-shapes button'
	String get step2Item2Title => 'Or use the Auto-shapes button';

	/// en: 'Turn on the sparkles button in the toolbar so shapes are corrected automatically when you lift the pen.'
	String get step2Item2Body => 'Turn on the sparkles button in the toolbar so shapes are corrected automatically when you lift the pen.';

	/// en: 'Make it yours'
	String get step3Title => 'Make it yours';

	/// en: 'Evoru has many customization settings (gestures, tools, theme, interface, and more) to adapt it exactly to how you write.'
	String get step3Body => 'Evoru has many customization settings (gestures, tools, theme, interface, and more) to adapt it exactly to how you write.';

	/// en: 'Sync your notes'
	String get step4Title => 'Sync your notes';

	/// en: 'Signing in with Google syncs and backs up your notes across devices. It is completely optional.'
	String get step4Body => 'Signing in with Google syncs and backs up your notes across devices. It is completely optional.';
}

// Path: evoru.notebook
class Translations$evoru$notebook$en {
	Translations$evoru$notebook$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: '+ Notebook'
	String get addNotebook => '+ Notebook';

	/// en: '+ Folder'
	String get addFolder => '+ Folder';

	/// en: 'New notebook'
	String get newNotebookTitle => 'New notebook';

	/// en: 'Notebook name (e.g. Physics)'
	String get newNotebookHint => 'Notebook name (e.g. Physics)';

	/// en: 'Create'
	String get create => 'Create';
}

// Path: evoru.trash
class Translations$evoru$trash$en {
	Translations$evoru$trash$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Trash'
	String get title => 'Trash';

	/// en: 'Trash ($n)'
	String titleWithCount({required Object n}) => 'Trash (${n})';

	/// en: 'Empty trash'
	String get emptyAction => 'Empty trash';

	/// en: 'Trash is empty'
	String get emptyTitle => 'Trash is empty';

	/// en: 'Deleted notes are kept for 30 days before being permanently removed.'
	String get emptySubtitle => 'Deleted notes are kept for 30 days before being permanently removed.';

	/// en: 'Empty trash'
	String get emptyConfirmTitle => 'Empty trash';

	/// en: 'All notes in the local trash will be permanently deleted. This action cannot be undone.'
	String get emptyConfirmBody => 'All notes in the local trash will be permanently deleted. This action cannot be undone.';

	/// en: 'Empty'
	String get emptyConfirmButton => 'Empty';

	/// en: 'Trash emptied'
	String get emptiedSnack => 'Trash emptied';

	/// en: 'Delete permanently'
	String get deleteForeverTitle => 'Delete permanently';

	/// en: 'Permanently delete "$name"? This action cannot be undone.'
	String deleteForeverBody({required Object name}) => 'Permanently delete "${name}"? This action cannot be undone.';

	/// en: 'Delete'
	String get deleteForeverButton => 'Delete';

	/// en: '"$name" permanently deleted'
	String deletedForeverSnack({required Object name}) => '"${name}" permanently deleted';

	/// en: 'Restore'
	String get restoreTooltip => 'Restore';

	/// en: 'Delete permanently'
	String get deleteForeverTooltip => 'Delete permanently';

	/// en: '"$name" restored'
	String restoredSnack({required Object name}) => '"${name}" restored';

	/// en: 'Folder: $folder'
	String folderPrefix({required Object folder}) => 'Folder: ${folder}';

	/// en: 'Home'
	String get rootFolderName => 'Home';

	/// en: 'Expires today'
	String get expiresToday => 'Expires today';

	/// en: '1 day left'
	String get daysLeftOne => '1 day left';

	/// en: '$n days left'
	String daysLeftMany({required Object n}) => '${n} days left';

	/// en: 'The note will be moved to Trash and can be restored for 30 days.'
	String get moveConfirmOne => 'The note will be moved to Trash and can be restored for 30 days.';

	/// en: 'The $n notes will be moved to Trash and can be restored for 30 days.'
	String moveConfirmMany({required Object n}) => 'The ${n} notes will be moved to Trash and can be restored for 30 days.';

	/// en: '"$name" moved to Trash'
	String movedOneSnack({required Object name}) => '"${name}" moved to Trash';

	/// en: '$n notes moved to Trash'
	String movedManySnack({required Object n}) => '${n} notes moved to Trash';

	/// en: 'Undo'
	String get undo => 'Undo';
}

// Path: evoru.drive
class Translations$evoru$drive$en {
	Translations$evoru$drive$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Google Drive backup'
	String get title => 'Google Drive backup';

	/// en: 'Evoru_Backup folder • Incremental MD5'
	String get subtitle => 'Evoru_Backup folder • Incremental MD5';

	/// en: 'Your Google session expired. Tap "Reconnect" to continue backing up.'
	String get sessionExpiredBanner => 'Your Google session expired. Tap "Reconnect" to continue backing up.';

	/// en: 'Expired'
	String get statusExpired => 'Expired';

	/// en: 'Connected'
	String get statusConnected => 'Connected';

	/// en: 'Sign out'
	String get signOutTooltip => 'Sign out';

	/// en: 'Reconnect with Google'
	String get reconnectButton => 'Reconnect with Google';

	/// en: 'Sync now'
	String get backupNowButton => 'Sync now';

	/// en: 'Restore from Drive'
	String get restoreButton => 'Restore from Drive';

	/// en: 'Sign in with your Google account to back up your notebooks automatically without duplicates.'
	String get signInDescription => 'Sign in with your Google account to back up your notebooks automatically without duplicates.';

	/// en: 'Sign in with Google'
	String get signInButton => 'Sign in with Google';

	/// en: 'Back up on Wi-Fi only'
	String get wifiOnlySwitch => 'Back up on Wi-Fi only';

	/// en: 'Also send to Drive trash when deleting'
	String get trashOnDeleteSwitch => 'Also send to Drive trash when deleting';

	/// en: 'Last backup: never'
	String get lastBackupNever => 'Last backup: never';

	/// en: 'Last backup: $date'
	String lastBackupAt({required Object date}) => 'Last backup: ${date}';

	/// en: 'Google Drive backup is only available on Android/iOS.'
	String get msgMobileOnly => 'Google Drive backup is only available on Android/iOS.';

	/// en: 'Signing in with Google...'
	String get msgSigningIn => 'Signing in with Google...';

	/// en: 'Google Drive connected'
	String get msgConnectedFallback => 'Google Drive connected';

	/// en: 'Connected as $email'
	String msgConnectedAs({required Object email}) => 'Connected as ${email}';

	/// en: 'Sign-in error: $error'
	String msgSignInError({required Object error}) => 'Sign-in error: ${error}';

	/// en: 'Signing out...'
	String get msgSigningOut => 'Signing out...';

	/// en: 'Signed out'
	String get msgSignedOut => 'Signed out';

	/// en: 'A backup is already in progress.'
	String get msgBackupInProgress => 'A backup is already in progress.';

	/// en: 'An operation is already in progress.'
	String get msgOperationInProgress => 'An operation is already in progress.';

	/// en: 'Waiting for Wi-Fi connection.'
	String get msgWaitingWifi => 'Waiting for Wi-Fi connection.';

	/// en: 'No internet connection.'
	String get msgNoInternet => 'No internet connection.';

	/// en: '"Wi-Fi only" mode is enabled. Connect to Wi-Fi.'
	String get msgWifiOnlyEnabled => '"Wi-Fi only" mode is enabled. Connect to Wi-Fi.';

	/// en: 'Syncing...'
	String get msgPreparingBackup => 'Syncing...';

	/// en: 'Google session expired. Please sign in again.'
	String get msgSessionExpiredRetry => 'Google session expired. Please sign in again.';

	/// en: 'Please sign in with Google first.'
	String get msgSignInFirst => 'Please sign in with Google first.';

	/// en: 'Checking $current/$total...'
	String msgCheckingProgress({required Object current, required Object total}) => 'Checking ${current}/${total}...';

	/// en: '$uploaded uploaded, $skipped unchanged'
	String msgBackupSummary({required Object uploaded, required Object skipped}) => '${uploaded} uploaded, ${skipped} unchanged';

	/// en: '$uploaded uploaded, $skipped unchanged ($failed failed)'
	String msgBackupSummaryErrors({required Object uploaded, required Object skipped, required Object failed}) => '${uploaded} uploaded, ${skipped} unchanged (${failed} failed)';

	/// en: 'Connection error while backing up to Drive.'
	String get msgBackupConnectionError => 'Connection error while backing up to Drive.';

	/// en: 'Searching backup in Drive...'
	String get msgSearchingBackup => 'Searching backup in Drive...';

	/// en: 'Restoring $current/$total...'
	String msgRestoringProgress({required Object current, required Object total}) => 'Restoring ${current}/${total}...';

	/// en: '$downloaded restored, $skipped up to date'
	String msgRestoreSummary({required Object downloaded, required Object skipped}) => '${downloaded} restored, ${skipped} up to date';

	/// en: '$downloaded restored, $skipped up to date ($failed failed)'
	String msgRestoreSummaryErrors({required Object downloaded, required Object skipped, required Object failed}) => '${downloaded} restored, ${skipped} up to date (${failed} failed)';

	/// en: 'Connection error while restoring from Drive.'
	String get msgRestoreConnectionError => 'Connection error while restoring from Drive.';
}

// Path: evoru.settings
class Translations$evoru$settings$en {
	Translations$evoru$settings$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Pure dark mode (AMOLED)'
	String get pureDarkTitle => 'Pure dark mode (AMOLED)';

	/// en: 'Use pure black (#000000) background in dark mode'
	String get pureDarkSubtitle => 'Use pure black (#000000) background in dark mode';

	/// en: 'Evoru Blue'
	String get accentBlue => 'Evoru Blue';

	/// en: 'Cyan'
	String get accentCyan => 'Cyan';

	/// en: 'Gold'
	String get accentGold => 'Gold';

	/// en: 'Evoru Tools'
	String get toolsSection => 'Evoru Tools';

	/// en: 'Shape assistant'
	String get shapeAssistantTitle => 'Shape assistant';

	/// en: 'Convert held strokes into editable shapes'
	String get shapeAssistantSubtitle => 'Convert held strokes into editable shapes';

	/// en: 'Quick gestures'
	String get microGesturesTitle => 'Quick gestures';

	/// en: 'Scribble or scratch over strokes to erase instantly'
	String get microGesturesSubtitle => 'Scribble or scratch over strokes to erase instantly';

	/// en: 'Scribble sensitivity'
	String get scribbleSensitivityTitle => 'Scribble sensitivity';

	/// en: 'Sensitive'
	String get scribbleSensitivitySensitive => 'Sensitive';

	/// en: 'Normal'
	String get scribbleSensitivityNormal => 'Normal';

	/// en: 'Strict'
	String get scribbleSensitivityStrict => 'Strict';

	/// en: 'Stylus-only mode on open'
	String get stylusOnlyTitle => 'Stylus-only mode on open';

	/// en: 'Disable finger drawing when opening a note (palm rejection)'
	String get stylusOnlySubtitle => 'Disable finger drawing when opening a note (palm rejection)';

	/// en: 'Remember last page'
	String get rememberLastPageTitle => 'Remember last page';

	/// en: 'Automatically return to the last page and scroll position in each notebook'
	String get rememberLastPageSubtitle => 'Automatically return to the last page and scroll position in each notebook';

	/// en: 'Open last notebook on startup'
	String get openLastNoteTitle => 'Open last notebook on startup';

	/// en: 'Automatically resume where you left off'
	String get openLastNoteSubtitle => 'Automatically resume where you left off';

	/// en: 'Top sync button'
	String get showTopSyncButtonTitle => 'Top sync button';

	/// en: 'Show the Google Drive quick sync button in the top bar'
	String get showTopSyncButtonSubtitle => 'Show the Google Drive quick sync button in the top bar';

	/// en: 'Experimental'
	String get experimentalSection => 'Experimental';

	/// en: 'Stroke tuning (Experimental)'
	String get experimentalPenTuningTitle => 'Stroke tuning (Experimental)';

	/// en: 'Enable adaptive stabilization, pressure sensitivity, and tapered tips in the pen menu'
	String get experimentalPenTuningSubtitle => 'Enable adaptive stabilization, pressure sensitivity, and tapered tips in the pen menu';

	/// en: 'Receive Beta versions (Developers)'
	String get receiveBetaUpdatesTitle => 'Receive Beta versions (Developers)';

	/// en: 'Allows downloading pre-release test builds before the stable release'
	String get receiveBetaUpdatesSubtitle => 'Allows downloading pre-release test builds before the stable release';

	/// en: 'Check for updates'
	String get checkForUpdatesTitle => 'Check for updates';

	/// en: 'Version v$version • Channel: $channel'
	String checkForUpdatesSubtitle({required Object version, required Object channel}) => 'Version v${version} • Channel: ${channel}';

	/// en: 'Stable'
	String get updateChannelStable => 'Stable';

	/// en: 'Beta'
	String get updateChannelBeta => 'Beta';

	/// en: 'Checking for updates...'
	String get checkingForUpdates => 'Checking for updates...';

	/// en: 'You already have the latest version (v$version)'
	String upToDate({required Object version}) => 'You already have the latest version (v${version})';

	/// en: 'Could not check for updates. Check your internet connection.'
	String get updateCheckError => 'Could not check for updates. Check your internet connection.';

	/// en: 'Update available'
	String get updateAvailableTitle => 'Update available';

	/// en: 'Size: $size MB'
	String updateSizeLabel({required Object size}) => 'Size: ${size} MB';

	/// en: 'Download & install'
	String get updateDownloadAndInstall => 'Download & install';

	/// en: 'Downloading update...'
	String get updateDownloading => 'Downloading update...';

	/// en: '$downloaded / $total MB ($percent%)'
	String updateDownloadProgress({required Object downloaded, required Object total, required Object percent}) => '${downloaded} / ${total} MB (${percent}%)';

	/// en: 'Download cancelled'
	String get updateDownloadCancelled => 'Download cancelled';

	/// en: 'Download failed: $error'
	String updateDownloadError({required Object error}) => 'Download failed: ${error}';

	/// en: 'Enable 'Allow from this source' in Android settings, then tap Install again.'
	String get updatePermissionNeeded => 'Enable \'Allow from this source\' in Android settings, then tap Install again.';

	/// en: 'Open settings'
	String get updateOpenSettings => 'Open settings';

	/// en: 'Install'
	String get updateInstallNow => 'Install';

	/// en: 'Cancel'
	String get updateCancel => 'Cancel';

	/// en: 'Close'
	String get updateClose => 'Close';

	/// en: 'Later'
	String get updateLater => 'Later';

	/// en: 'Notify about new updates'
	String get notifyUpdatesTitle => 'Notify about new updates';

	/// en: 'Check periodically in the background and alert when a new version is available'
	String get notifyUpdatesSubtitle => 'Check periodically in the background and alert when a new version is available';

	/// en: 'Warning: this release does not include a Beta APK. Installing the Stable build will remove the Experimental section until you install a Beta build again.'
	String get updateMissingBetaApkWarning => 'Warning: this release does not include a Beta APK. Installing the Stable build will remove the Experimental section until you install a Beta build again.';

	/// en: 'Default template'
	String get defaultTemplateTitle => 'Default template';

	/// en: 'Automatic paper pattern for new notebooks'
	String get defaultTemplateSubtitle => 'Automatic paper pattern for new notebooks';

	/// en: 'Blank'
	String get patternNone => 'Blank';

	/// en: 'Lined'
	String get patternLined => 'Lined';

	/// en: 'Grid'
	String get patternGrid => 'Grid';

	/// en: 'Dotted'
	String get patternDots => 'Dotted';

	/// en: 'Line spacing'
	String get lineSpacingTitle => 'Line spacing';

	/// en: 'Default spacing for new notebooks'
	String get lineSpacingSubtitle => 'Default spacing for new notebooks';

	/// en: 'Customize toolbar'
	String get customizeToolbarTitle => 'Customize toolbar';

	/// en: 'Show or hide secondary tools (pen, highlighter, eraser, lasso, undo/redo stay always active)'
	String get customizeToolbarSubtitle => 'Show or hide secondary tools (pen, highlighter, eraser, lasso, undo/redo stay always active)';

	/// en: 'Graphite pencil'
	String get toolPencil => 'Graphite pencil';

	/// en: 'Laser pointer'
	String get toolLaser => 'Laser pointer';

	/// en: 'Insert image'
	String get toolPhoto => 'Insert image';

	/// en: 'Text'
	String get toolText => 'Text';

	/// en: 'Fullscreen'
	String get toolFullscreen => 'Fullscreen';

	/// en: 'Default paper color'
	String get paperColorTitle => 'Default paper color';

	/// en: 'Background tint for new notebooks'
	String get paperColorSubtitle => 'Background tint for new notebooks';

	/// en: 'White'
	String get paperColorWhite => 'White';

	/// en: 'Cream'
	String get paperColorCream => 'Cream';

	/// en: 'Legal pad'
	String get paperColorWarmYellow => 'Legal pad';

	/// en: 'Soft gray'
	String get paperColorSoftGray => 'Soft gray';

	/// en: 'Ice blue'
	String get paperColorIceBlue => 'Ice blue';

	/// en: 'Pattern line contrast'
	String get patternIntensityTitle => 'Pattern line contrast';

	/// en: 'Visibility of background lines and dots'
	String get patternIntensitySubtitle => 'Visibility of background lines and dots';

	/// en: 'Soft'
	String get intensitySoft => 'Soft';

	/// en: 'Normal'
	String get intensityNormal => 'Normal';

	/// en: 'Bold'
	String get intensityBold => 'Bold';

	/// en: 'Default line thickness'
	String get lineThicknessTitle => 'Default line thickness';

	/// en: 'Lenovo Tab Pen Plus button'
	String get lenovoStylusButtonTitle => 'Lenovo Tab Pen Plus button';

	/// en: 'Hold button for temporary eraser, double-click for lasso'
	String get lenovoStylusButtonSubtitle => 'Hold button for temporary eraser, double-click for lasso';

	/// en: 'Finger lasso gesture: tap + drag'
	String get fingerTapDragLassoTitle => 'Finger lasso gesture: tap + drag';

	/// en: 'Tap once, then tap and drag with one finger for instant lasso'
	String get fingerTapDragLassoSubtitle => 'Tap once, then tap and drag with one finger for instant lasso';

	/// en: 'Mirror shape handles (arrows and parabolas)'
	String get mirrorShapeHandlesTitle => 'Mirror shape handles (arrows and parabolas)';

	/// en: 'Dragging one arrow wing tip or parabola side moves the other side too. Off: each handle moves on its own'
	String get mirrorShapeHandlesSubtitle => 'Dragging one arrow wing tip or parabola side moves the other side too. Off: each handle moves on its own';

	/// en: 'Automatic arrow mold'
	String get canonicalArrowMoldTitle => 'Automatic arrow mold';

	/// en: 'When connecting shaft and tip, replaces the head with a standard symmetric arrowhead. Off: keeps the exact size and angle of the '<' you drew'
	String get canonicalArrowMoldSubtitle => 'When connecting shaft and tip, replaces the head with a standard symmetric arrowhead. Off: keeps the exact size and angle of the \'<\' you drew';

	/// en: 'Square caps on lines and shapes'
	String get squareLineCapsTitle => 'Square caps on lines and shapes';

	/// en: 'Use crisp 90° square ends and corners on newly drawn lines, shapes, and tables'
	String get squareLineCapsSubtitle => 'Use crisp 90° square ends and corners on newly drawn lines, shapes, and tables';

	/// en: 'Laser fade time'
	String get laserFadeTitle => 'Laser fade time';

	/// en: 'How long the laser stroke stays before it starts disappearing'
	String get laserFadeSubtitle => 'How long the laser stroke stays before it starts disappearing';

	/// en: 'Auto-open colors when using recolor brush'
	String get recolorPenAutoOpenColorBarTitle => 'Auto-open colors when using recolor brush';

	/// en: 'When disabled, activates the brush without opening the palette so you can pick colors from the color button'
	String get recolorPenAutoOpenColorBarSubtitle => 'When disabled, activates the brush without opening the palette so you can pick colors from the color button';

	/// en: 'Adaptive ink size in infinite whiteboard'
	String get whiteboardScreenConstantInkTitle => 'Adaptive ink size in infinite whiteboard';

	/// en: 'Keeps new strokes visually constant on screen regardless of zoom level'
	String get whiteboardScreenConstantInkSubtitle => 'Keeps new strokes visually constant on screen regardless of zoom level';
}

// Path: evoru.patterns
class Translations$evoru$patterns$en {
	Translations$evoru$patterns$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Engineering grid'
	String get graph => 'Engineering grid';

	/// en: 'Isometric'
	String get isometric => 'Isometric';

	/// en: 'Two columns'
	String get twoColumns => 'Two columns';

	/// en: 'Checklist'
	String get checklist => 'Checklist';

	/// en: 'Weekly planner'
	String get planner => 'Weekly planner';
}

// Path: evoru.shapes
class Translations$evoru$shapes$en {
	Translations$evoru$shapes$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Line'
	String get line => 'Line';

	/// en: 'Arrow'
	String get arrow => 'Arrow';

	/// en: 'Rectangle'
	String get rectangle => 'Rectangle';

	/// en: 'Circle'
	String get circle => 'Circle';

	/// en: 'Triangle'
	String get triangle => 'Triangle';

	/// en: 'Rhombus'
	String get rhombus => 'Rhombus';
}

// Path: evoru.editor
class Translations$evoru$editor$en {
	Translations$evoru$editor$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Loading note...'
	String get loadingNote => 'Loading note...';

	/// en: 'Table'
	String get tableChip => 'Table';

	/// en: 'Insert table'
	String get insertTableTitle => 'Insert table';

	/// en: 'Rows:'
	String get rowsLabel => 'Rows:';

	/// en: 'Columns:'
	String get columnsLabel => 'Columns:';

	/// en: 'Insert'
	String get insertButton => 'Insert';

	/// en: 'Stroke'
	String get eraserStroke => 'Stroke';

	/// en: 'Precise'
	String get eraserPrecise => 'Precise';

	/// en: 'Resize'
	String get resizeTooltip => 'Resize';

	/// en: 'Hide toolbar'
	String get hideToolbarTooltip => 'Hide toolbar';

	/// en: 'Tools'
	String get showToolbarLabel => 'Tools';

	/// en: 'Auto-shapes on lift'
	String get autoShapeOnLiftTooltip => 'Auto-shapes on lift';

	/// en: 'Recolor ink'
	String get recolorPenTooltip => 'Recolor ink';

	/// en: 'Tip size'
	String get recolorPenSize => 'Tip size';

	/// en: 'Free lasso'
	String get selectModeLasso => 'Free lasso';

	/// en: 'Rectangular selection'
	String get selectModeRectangle => 'Rectangular selection';
}

// Path: evoru.whiteboard
class Translations$evoru$whiteboard$en {
	Translations$evoru$whiteboard$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Infinite'
	String get modeInfinite => 'Infinite';

	/// en: 'A4 Sheet'
	String get modeA4 => 'A4 Sheet';

	/// en: 'Return to center'
	String get resetCenterTooltip => 'Return to center';

	/// en: 'Clear whiteboard'
	String get clearBoardTitle => 'Clear whiteboard';

	/// en: 'Are you sure you want to clear all strokes from the infinite whiteboard?'
	String get clearBoardConfirm => 'Are you sure you want to clear all strokes from the infinite whiteboard?';

	/// en: 'Are you sure you want to clear everything from the A4 sheet?'
	String get clearBoardConfirmA4 => 'Are you sure you want to clear everything from the A4 sheet?';

	/// en: 'Clear'
	String get clearBoardAction => 'Clear';

	/// en: 'Save as note'
	String get saveAsNoteTitle => 'Save as note';

	/// en: 'Nothing to save'
	String get nothingToSave => 'Nothing to save';

	/// en: 'Note name'
	String get noteNameLabel => 'Note name';

	/// en: 'Clear whiteboard after saving'
	String get clearAfterSave => 'Clear whiteboard after saving';

	/// en: 'Save'
	String get saveAction => 'Save';

	/// en: 'Saved as "$name"'
	String savedAsSnack({required Object name}) => 'Saved as "${name}"';

	/// en: 'Whiteboard'
	String get defaultNotePrefix => 'Whiteboard';
}

// Path: evoru.exportPdf
class Translations$evoru$exportPdf$en {
	Translations$evoru$exportPdf$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Export to PDF'
	String get title => 'Export to PDF';

	/// en: 'Export as images'
	String get titleImages => 'Export as images';

	/// en: 'This document has $n pages.'
	String pageCount({required Object n}) => 'This document has ${n} pages.';

	/// en: 'Merge all pages into one PDF'
	String get mergeAllInOnePdf => 'Merge all pages into one PDF';

	/// en: 'Merge selected pages into one PDF'
	String get mergeSelectedInOnePdf => 'Merge selected pages into one PDF';

	/// en: 'File name'
	String get fileNameLabel => 'File name';

	/// en: 'Tap the pages you want to export:'
	String get selectPagesHint => 'Tap the pages you want to export:';

	/// en: 'Pages (e.g. 1, 3, 5-8)'
	String get pagesHint => 'Pages (e.g. 1, 3, 5-8)';

	/// en: 'Page $n only'
	String currentPageOnly({required Object n}) => 'Page ${n} only';

	/// en: 'Export'
	String get exportButton => 'Export';
}

// Path: evoru.cover
class Translations$evoru$cover$en {
	Translations$evoru$cover$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Customize cover'
	String get title => 'Customize cover';

	/// en: 'Cover color:'
	String get colorLabel => 'Cover color:';

	/// en: 'Choose photo'
	String get pickPhoto => 'Choose photo';

	/// en: 'Remove photo'
	String get removePhoto => 'Remove photo';

	/// en: 'Close'
	String get closeButton => 'Close';

	/// en: 'NOTEBOOK'
	String get notebookBadge => 'NOTEBOOK';
}

// Path: evoru.penTuning
class Translations$evoru$penTuning$en {
	Translations$evoru$penTuning$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Stroke settings'
	String get title => 'Stroke settings';

	/// en: 'Stabilization'
	String get stabilization => 'Stabilization';

	/// en: 'Pressure sensitivity'
	String get pressureSensitivity => 'Pressure sensitivity';

	/// en: 'Tapered tips'
	String get taper => 'Tapered tips';

	/// en: 'Reset'
	String get reset => 'Reset';
}

// Path: sentry.consent.description
class Translations$sentry$consent$description$en {
	Translations$sentry$consent$description$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Would you like to automatically report unexpected errors? This helps me identify and fix issues faster.'
	String get question => 'Would you like to automatically report unexpected errors? This helps me identify and fix issues faster.';

	/// en: 'The reports may contain information about the error and your device. I've made every effort to filter out personal data but some may remain.'
	String get scope => 'The reports may contain information about the error and your device. I\'ve made every effort to filter out personal data but some may remain.';

	/// en: 'If you grant consent, error reporting will be enabled after you restart the app.'
	String get currentlyOff => 'If you grant consent, error reporting will be enabled after you restart the app.';

	/// en: 'If you revoke consent, please restart the app to disable error reporting.'
	String get currentlyOn => 'If you revoke consent, please restart the app to disable error reporting.';

	/// en: 'Learn more in the ${link(privacy policy)}.'
	TextSpan learnMoreInPrivacyPolicy({required InlineSpanBuilder link}) => TextSpan(children: [
		const TextSpan(text: 'Learn more in the '),
		link('privacy policy'),
		const TextSpan(text: '.'),
	]);
}

// Path: sentry.consent.answers
class Translations$sentry$consent$answers$en {
	Translations$sentry$consent$answers$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Yes'
	String get yes => 'Yes';

	/// en: 'No'
	String get no => 'No';

	/// en: 'Ask me later'
	String get later => 'Ask me later';
}

// Path: settings.prefDescriptions.hideFingerDrawing
class Translations$settings$prefDescriptions$hideFingerDrawing$en {
	Translations$settings$prefDescriptions$hideFingerDrawing$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Prevents accidental toggling'
	String get shown => 'Prevents accidental toggling';

	/// en: 'Finger drawing is fixed as enabled'
	String get fixedOn => 'Finger drawing is fixed as enabled';

	/// en: 'Finger drawing is fixed as disabled'
	String get fixedOff => 'Finger drawing is fixed as disabled';
}

// Path: settings.prefDescriptions.sentry
class Translations$settings$prefDescriptions$sentry$en {
	Translations$settings$prefDescriptions$sentry$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Active'
	String get active => 'Active';

	/// en: 'Inactive'
	String get inactive => 'Inactive';

	/// en: 'Active until you restart the app'
	String get activeUntilRestart => 'Active until you restart the app';

	/// en: 'Inactive until you restart the app'
	String get inactiveUntilRestart => 'Inactive until you restart the app';
}

// Path: login.ncLoginStep.loginFlow
class Translations$login$ncLoginStep$loginFlow$en {
	Translations$login$ncLoginStep$loginFlow$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Please authorize Saber to access your Nextcloud account'
	String get pleaseAuthorize => 'Please authorize Saber to access your Nextcloud account';

	/// en: 'Please follow the prompts in the Nextcloud interface'
	String get followPrompts => 'Please follow the prompts in the Nextcloud interface';

	/// en: 'Login page didn't open? Click here'
	String get browserDidntOpen => 'Login page didn\'t open? Click here';
}

// Path: login.encLoginStep.encFaq.0
class Translations$login$encLoginStep$encFaq$0$en {
	Translations$login$encLoginStep$encFaq$0$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'What is an encryption password? Why use two passwords?'
	String get q => 'What is an encryption password? Why use two passwords?';

	/// en: 'The Nextcloud password is used to access the cloud. The encryption password "scrambles" your data before it ever reaches the cloud. Even if someone gains access to your Nextcloud account, your notes will remain safe and encrypted with a separate password. This provides you a second layer of security to protect your data. No-one can access your notes on the server without your encryption password, but this also means that if you forget your encryption password, you will lose access to your data.'
	String get a => 'The Nextcloud password is used to access the cloud. The encryption password "scrambles" your data before it ever reaches the cloud.\nEven if someone gains access to your Nextcloud account, your notes will remain safe and encrypted with a separate password. This provides you a second layer of security to protect your data.\nNo-one can access your notes on the server without your encryption password, but this also means that if you forget your encryption password, you will lose access to your data.';
}

// Path: login.encLoginStep.encFaq.1
class Translations$login$encLoginStep$encFaq$1$en {
	Translations$login$encLoginStep$encFaq$1$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'I haven't set an encryption password yet. Where do I get it?'
	String get q => 'I haven\'t set an encryption password yet. Where do I get it?';

	/// en: 'Choose a new encryption password and enter it above. Saber will generate your encryption keys from this password automatically.'
	String get a => 'Choose a new encryption password and enter it above.\nSaber will generate your encryption keys from this password automatically.';
}

// Path: login.encLoginStep.encFaq.2
class Translations$login$encLoginStep$encFaq$2$en {
	Translations$login$encLoginStep$encFaq$2$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Can I use the same password as my Nextcloud account?'
	String get q => 'Can I use the same password as my Nextcloud account?';

	/// en: 'Yes, but keep in mind that it would be easier for the server administrator or someone else to access your notes if they gain access to your Nextcloud account.'
	String get a => 'Yes, but keep in mind that it would be easier for the server administrator or someone else to access your notes if they gain access to your Nextcloud account.';
}

// Path: editor.menu.boxFits
class Translations$editor$menu$boxFits$en {
	Translations$editor$menu$boxFits$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Stretch'
	String get fill => 'Stretch';

	/// en: 'Cover'
	String get cover => 'Cover';

	/// en: 'Contain'
	String get contain => 'Contain';
}

// Path: editor.menu.bgPatterns
class Translations$editor$menu$bgPatterns$en {
	Translations$editor$menu$bgPatterns$en.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// en: 'Blank'
	String get none => 'Blank';

	/// en: 'College-ruled'
	String get college => 'College-ruled';

	/// en: 'College-ruled (Reverse)'
	String get collegeRtl => 'College-ruled (Reverse)';

	/// en: 'Lined'
	String get lined => 'Lined';

	/// en: 'Grid'
	String get grid => 'Grid';

	/// en: 'Dots'
	String get dots => 'Dots';

	/// en: 'Staffs'
	String get staffs => 'Staffs';

	/// en: 'Tablature'
	String get tablature => 'Tablature';

	/// en: 'Cornell'
	String get cornell => 'Cornell';
}
