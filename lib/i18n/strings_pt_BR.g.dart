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
import 'strings_pt.g.dart';

// Path: <root>
class TranslationsPtBr extends TranslationsPt with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsPtBr({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.ptBr,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver);

	/// Metadata for the translations of <pt-BR>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final TranslationsPtBr _root = this; // ignore: unused_field

	@override 
	TranslationsPtBr $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsPtBr(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$common$pt_BR common = _Translations$common$pt_BR._(_root);
	@override late final _Translations$home$pt_BR home = _Translations$home$pt_BR._(_root);
	@override late final _Translations$sentry$pt_BR sentry = _Translations$sentry$pt_BR._(_root);
	@override late final _Translations$settings$pt_BR settings = _Translations$settings$pt_BR._(_root);
	@override late final _Translations$logs$pt_BR logs = _Translations$logs$pt_BR._(_root);
	@override late final _Translations$login$pt_BR login = _Translations$login$pt_BR._(_root);
	@override late final _Translations$profile$pt_BR profile = _Translations$profile$pt_BR._(_root);
	@override late final _Translations$appInfo$pt_BR appInfo = _Translations$appInfo$pt_BR._(_root);
	@override late final _Translations$update$pt_BR update = _Translations$update$pt_BR._(_root);
	@override late final _Translations$editor$pt_BR editor = _Translations$editor$pt_BR._(_root);
	@override late final _Translations$evoru$pt_BR evoru = _Translations$evoru$pt_BR._(_root);
}

// Path: common
class _Translations$common$pt_BR extends Translations$common$pt {
	_Translations$common$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get done => 'Feito';
	@override String get continueBtn => 'Continue';
	@override String get cancel => 'Cancelar';
}

// Path: home
class _Translations$home$pt_BR extends Translations$home$pt {
	_Translations$home$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$home$tabs$pt_BR tabs = _Translations$home$tabs$pt_BR._(_root);
	@override late final _Translations$home$titles$pt_BR titles = _Translations$home$titles$pt_BR._(_root);
	@override late final _Translations$home$tooltips$pt_BR tooltips = _Translations$home$tooltips$pt_BR._(_root);
	@override late final _Translations$home$create$pt_BR create = _Translations$home$create$pt_BR._(_root);
	@override String get welcome => 'Bem-vindo(a) ao Evoru';
	@override String get invalidFormat => 'O arquivo que você selecionou não é suportado. Por favor selecione um arquivo .sbn, .sbn2, .sba ou .pdf.';
	@override String get noFiles => 'Nenhum arquivo encontrado';
	@override String get noPreviewAvailable => 'Nenhuma prévia disponível';
	@override String get createNewNote => 'Toque no botão + para criar uma nova nota';
	@override String get backFolder => 'Retornar para a pasta anterior';
	@override late final _Translations$home$newFolder$pt_BR newFolder = _Translations$home$newFolder$pt_BR._(_root);
	@override late final _Translations$home$renameNote$pt_BR renameNote = _Translations$home$renameNote$pt_BR._(_root);
	@override late final _Translations$home$moveNote$pt_BR moveNote = _Translations$home$moveNote$pt_BR._(_root);
	@override String get deleteNote => 'Apagar nota';
	@override late final _Translations$home$deleteNoteDialog$pt_BR deleteNoteDialog = _Translations$home$deleteNoteDialog$pt_BR._(_root);
	@override late final _Translations$home$renameFolder$pt_BR renameFolder = _Translations$home$renameFolder$pt_BR._(_root);
	@override late final _Translations$home$deleteFolder$pt_BR deleteFolder = _Translations$home$deleteFolder$pt_BR._(_root);
	@override late final _Translations$home$sort$pt_BR sort = _Translations$home$sort$pt_BR._(_root);
	@override late final _Translations$home$layout$pt_BR layout = _Translations$home$layout$pt_BR._(_root);
}

// Path: sentry
class _Translations$sentry$pt_BR extends Translations$sentry$pt {
	_Translations$sentry$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$sentry$consent$pt_BR consent = _Translations$sentry$consent$pt_BR._(_root);
}

// Path: settings
class _Translations$settings$pt_BR extends Translations$settings$pt {
	_Translations$settings$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$settings$prefCategories$pt_BR prefCategories = _Translations$settings$prefCategories$pt_BR._(_root);
	@override late final _Translations$settings$prefLabels$pt_BR prefLabels = _Translations$settings$prefLabels$pt_BR._(_root);
	@override late final _Translations$settings$prefDescriptions$pt_BR prefDescriptions = _Translations$settings$prefDescriptions$pt_BR._(_root);
	@override late final _Translations$settings$themeModes$pt_BR themeModes = _Translations$settings$themeModes$pt_BR._(_root);
	@override late final _Translations$settings$layoutSizes$pt_BR layoutSizes = _Translations$settings$layoutSizes$pt_BR._(_root);
	@override late final _Translations$settings$accentColorPicker$pt_BR accentColorPicker = _Translations$settings$accentColorPicker$pt_BR._(_root);
	@override String get systemLanguage => 'Idioma do sistema';
	@override List<String> get axisDirections => [
		'Em cima',
		'Direita',
		'Embaixo',
		'Esquerda',
	];
	@override late final _Translations$settings$reset$pt_BR reset = _Translations$settings$reset$pt_BR._(_root);
	@override late final _Translations$settings$customDataDir$pt_BR customDataDir = _Translations$settings$customDataDir$pt_BR._(_root);
	@override String get autosaveDisabled => 'Nunca';
	@override String get shapeRecognitionDisabled => 'Nunca';
	@override String get openDataDir => 'Abra a pasta Evoru';
	@override String get resyncEverything => 'Resync tudo';
}

// Path: logs
class _Translations$logs$pt_BR extends Translations$logs$pt {
	_Translations$logs$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get logs => 'Registros';
	@override String get useTheApp => 'Os logs aparecerão aqui enquanto você usa o aplicativo';
	@override String get viewLogs => 'Ver logs';
	@override String get debuggingInfo => 'Os logs contêm informações úteis para depuração e desenvolvimento';
	@override String get noLogs => 'Nenhum registro aqui!';
}

// Path: login
class _Translations$login$pt_BR extends Translations$login$pt {
	_Translations$login$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Login';
	@override late final _Translations$login$form$pt_BR form = _Translations$login$form$pt_BR._(_root);
	@override TextSpan signup({required InlineSpanBuilder linkToSignup}) => TextSpan(children: [
		const TextSpan(text: 'Ainda não tem uma conta? '),
		linkToSignup('Registre-se agora'),
		const TextSpan(text: '!'),
	]);
	@override late final _Translations$login$status$pt_BR status = _Translations$login$status$pt_BR._(_root);
	@override late final _Translations$login$ncLoginStep$pt_BR ncLoginStep = _Translations$login$ncLoginStep$pt_BR._(_root);
	@override late final _Translations$login$encLoginStep$pt_BR encLoginStep = _Translations$login$encLoginStep$pt_BR._(_root);
	@override TextSpan notYou({required InlineSpanBuilder undoLogin}) => TextSpan(children: [
		undoLogin('Você não'),
	]);
}

// Path: profile
class _Translations$profile$pt_BR extends Translations$profile$pt {
	_Translations$profile$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Meu perfil';
	@override String get logout => 'Sair';
	@override late final _Translations$profile$quickLinks$pt_BR quickLinks = _Translations$profile$quickLinks$pt_BR._(_root);
	@override List<dynamic> get faq => [
		_Translations$profile$faq$0$pt_BR._(_root),
		_Translations$profile$faq$1$pt_BR._(_root),
		_Translations$profile$faq$2$pt_BR._(_root),
		_Translations$profile$faq$3$pt_BR._(_root),
	];
	@override String quotaUsage({required Object used, required Object total, required Object percent}) => 'Você está usando ${used} de ${total} (${percent}%)';
	@override String get connectedTo => 'Conectado a';
	@override String get faqTitle => 'Perguntas frequentes';
	@override String quotaUsageUncapped({required Object used}) => 'Você está usando ${used}';
}

// Path: appInfo
class _Translations$appInfo$pt_BR extends Translations$appInfo$pt {
	_Translations$appInfo$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String licenseNotice({required Object buildYear}) => 'Saber  Copyright © 2022-${buildYear}  Adil Hanney\nEste programa vem sem absolutamente nenhuma garantia. Este é um software livre e você pode redistribuí-lo sob certas condições.';
	@override String get debug => 'DEBUG';
	@override String get sponsorButton => 'Toque aqui para me patrocinar ou comprar mais armazenamento';
	@override String get licenseButton => 'Toque aqui para ver mais informações de licença';
	@override String get privacyPolicyButton => 'Toque aqui para ver a política de privacidade';
}

// Path: update
class _Translations$update$pt_BR extends Translations$update$pt {
	_Translations$update$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get updateAvailable => 'Atualização disponível';
	@override String get updateAvailableDescription => 'Uma nova versão do aplicativo está disponível, com estas mudanças:';
	@override String get update => 'Atualizar';
	@override String get downloadNotAvailableYet => 'O download ainda não está disponível para sua plataforma. Verifique novamente em breve.';
}

// Path: editor
class _Translations$editor$pt_BR extends Translations$editor$pt {
	_Translations$editor$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override late final _Translations$editor$toolbar$pt_BR toolbar = _Translations$editor$toolbar$pt_BR._(_root);
	@override late final _Translations$editor$pens$pt_BR pens = _Translations$editor$pens$pt_BR._(_root);
	@override late final _Translations$editor$penOptions$pt_BR penOptions = _Translations$editor$penOptions$pt_BR._(_root);
	@override late final _Translations$editor$colors$pt_BR colors = _Translations$editor$colors$pt_BR._(_root);
	@override late final _Translations$editor$imageOptions$pt_BR imageOptions = _Translations$editor$imageOptions$pt_BR._(_root);
	@override late final _Translations$editor$selectionBar$pt_BR selectionBar = _Translations$editor$selectionBar$pt_BR._(_root);
	@override late final _Translations$editor$menu$pt_BR menu = _Translations$editor$menu$pt_BR._(_root);
	@override late final _Translations$editor$photoPdfError$pt_BR photoPdfError = _Translations$editor$photoPdfError$pt_BR._(_root);
	@override late final _Translations$editor$readOnlyBanner$pt_BR readOnlyBanner = _Translations$editor$readOnlyBanner$pt_BR._(_root);
	@override late final _Translations$editor$versionTooNew$pt_BR versionTooNew = _Translations$editor$versionTooNew$pt_BR._(_root);
	@override late final _Translations$editor$quill$pt_BR quill = _Translations$editor$quill$pt_BR._(_root);
	@override late final _Translations$editor$hud$pt_BR hud = _Translations$editor$hud$pt_BR._(_root);
	@override String get pages => 'Páginas';
	@override String get untitled => 'Sem título';
	@override String get needsToSaveBeforeExiting => 'Salvando as suas alterações… Você pode sair do editor com segurança quando isto terminar';
}

// Path: evoru
class _Translations$evoru$pt_BR extends Translations$evoru$pt {
	_Translations$evoru$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get basedOnSaber => 'Baseado no Saber (GPLv3)';
	@override late final _Translations$evoru$tutorial$pt_BR tutorial = _Translations$evoru$tutorial$pt_BR._(_root);
	@override late final _Translations$evoru$notebook$pt_BR notebook = _Translations$evoru$notebook$pt_BR._(_root);
	@override late final _Translations$evoru$trash$pt_BR trash = _Translations$evoru$trash$pt_BR._(_root);
	@override late final _Translations$evoru$drive$pt_BR drive = _Translations$evoru$drive$pt_BR._(_root);
	@override late final _Translations$evoru$settings$pt_BR settings = _Translations$evoru$settings$pt_BR._(_root);
	@override late final _Translations$evoru$patterns$pt_BR patterns = _Translations$evoru$patterns$pt_BR._(_root);
	@override late final _Translations$evoru$shapes$pt_BR shapes = _Translations$evoru$shapes$pt_BR._(_root);
	@override late final _Translations$evoru$editor$pt_BR editor = _Translations$evoru$editor$pt_BR._(_root);
	@override late final _Translations$evoru$whiteboard$pt_BR whiteboard = _Translations$evoru$whiteboard$pt_BR._(_root);
	@override late final _Translations$evoru$exportPdf$pt_BR exportPdf = _Translations$evoru$exportPdf$pt_BR._(_root);
	@override late final _Translations$evoru$cover$pt_BR cover = _Translations$evoru$cover$pt_BR._(_root);
	@override late final _Translations$evoru$penTuning$pt_BR penTuning = _Translations$evoru$penTuning$pt_BR._(_root);
}

// Path: home.tabs
class _Translations$home$tabs$pt_BR extends Translations$home$tabs$pt {
	_Translations$home$tabs$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get home => 'Início';
	@override String get browse => 'Explorar';
	@override String get whiteboard => 'Quadro branco';
	@override String get trash => 'Lixeira';
	@override String get settings => 'Configurações';
}

// Path: home.titles
class _Translations$home$titles$pt_BR extends Translations$home$titles$pt {
	_Translations$home$titles$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get home => 'Notas recentes';
	@override String get browse => 'Navegar';
	@override String get whiteboard => 'Quadro branco';
	@override String get settings => 'Configurações';
}

// Path: home.tooltips
class _Translations$home$tooltips$pt_BR extends Translations$home$tooltips$pt {
	_Translations$home$tooltips$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'Nova nota';
	@override String get showUpdateDialog => 'Mostrar caixa de diálogo de atualização';
	@override String get exportNote => 'Exportar nota';
}

// Path: home.create
class _Translations$home$create$pt_BR extends Translations$home$create$pt {
	_Translations$home$create$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'Nova nota';
	@override String get importNote => 'Importar nota';
}

// Path: home.newFolder
class _Translations$home$newFolder$pt_BR extends Translations$home$newFolder$pt {
	_Translations$home$newFolder$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get newFolder => 'Nova pasta';
	@override String get folderName => 'Nome da pasta';
	@override String get create => 'Criar';
	@override String get folderNameEmpty => 'O nome da pasta não pode estar vazio';
	@override String get folderNameContainsSlash => 'O nome da pasta não pode conter uma barra';
	@override String get folderNameExists => 'A pasta já existe';
}

// Path: home.renameNote
class _Translations$home$renameNote$pt_BR extends Translations$home$renameNote$pt {
	_Translations$home$renameNote$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get renameNote => 'Renomear nota';
	@override String get noteName => 'Nome da nota';
	@override String get rename => 'Renomear';
	@override String get noteNameEmpty => 'O nome da nota não pode estar vazio';
	@override String get noteNameExists => 'Já existe uma nota com este nome';
	@override String get noteNameForbiddenCharacters => 'Nome da nota contem caracteres proibidos';
	@override String get noteNameReserved => 'Nome da nota reservado';
}

// Path: home.moveNote
class _Translations$home$moveNote$pt_BR extends Translations$home$moveNote$pt {
	_Translations$home$moveNote$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get moveNote => 'Mover a nota';
	@override String moveNotes({required Object n}) => 'Mova ${n} notas';
	@override String moveName({required Object f}) => 'Mover ${f}';
	@override String get move => 'Mover';
	@override String renamedTo({required Object newName}) => 'A nota será renomeada para ${newName}';
	@override String get multipleRenamedTo => 'As notas a seguir serão renomeadas:';
	@override String numberRenamedTo({required Object n}) => '${n} notas serão renomeadas para evitar conflitos';
}

// Path: home.deleteNoteDialog
class _Translations$home$deleteNoteDialog$pt_BR extends Translations$home$deleteNoteDialog$pt {
	_Translations$home$deleteNoteDialog$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String deleteNotes({required Object n}) => 'Deletar ${n} notas';
	@override String deleteName({required Object f}) => 'Deletar ${f}';
	@override String confirmDelete({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('pt'))(n,
		one: 'Deletar a nota selecionada permanentemente?',
	);
	@override String get delete => 'Deletar';
}

// Path: home.renameFolder
class _Translations$home$renameFolder$pt_BR extends Translations$home$renameFolder$pt {
	_Translations$home$renameFolder$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get renameFolder => 'Renomear pasta';
	@override String get folderName => 'Nome da pasta';
	@override String get rename => 'Renomear';
	@override String get folderNameEmpty => 'O nome da pasta não pode estar vazio';
	@override String get folderNameContainsSlash => 'O nome da pasta não pode conter uma barra';
	@override String get folderNameExists => 'Já existe uma pasta com este nome';
}

// Path: home.deleteFolder
class _Translations$home$deleteFolder$pt_BR extends Translations$home$deleteFolder$pt {
	_Translations$home$deleteFolder$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get deleteFolder => 'Apagar pasta';
	@override String deleteName({required Object f}) => 'Apagar ${f}';
	@override String get delete => 'Apagar';
	@override String get alsoDeleteContents => 'Apagar também todas as notas dentro desta pasta';
}

// Path: home.sort
class _Translations$home$sort$pt_BR extends Translations$home$sort$en {
	_Translations$home$sort$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get sortBy => 'Ordenar por';
	@override String get nameAToZ => 'Nome (A-Z)';
	@override String get nameZToA => 'Nome (Z-A)';
	@override String get lastModifiedNewToOld => 'Editado (Mais recente primeiro)';
	@override String get lastModifiedOldToNew => 'Editado (Mais antigo)';
}

// Path: home.layout
class _Translations$home$layout$pt_BR extends Translations$home$layout$en {
	_Translations$home$layout$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get layout => 'Layout';
	@override String get simpleGrid => 'Grid simples';
	@override String get masonryGrid => 'Grade de alvenaria';
}

// Path: sentry.consent
class _Translations$sentry$consent$pt_BR extends Translations$sentry$consent$pt {
	_Translations$sentry$consent$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ajudar a melhorar Saber?';
	@override late final _Translations$sentry$consent$description$pt_BR description = _Translations$sentry$consent$description$pt_BR._(_root);
	@override late final _Translations$sentry$consent$answers$pt_BR answers = _Translations$sentry$consent$answers$pt_BR._(_root);
}

// Path: settings.prefCategories
class _Translations$settings$prefCategories$pt_BR extends Translations$settings$prefCategories$pt {
	_Translations$settings$prefCategories$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get general => 'Geral';
	@override String get writing => 'Escrita';
	@override String get editor => 'editor';
	@override String get performance => 'Performance';
	@override String get advanced => 'Avançado';
}

// Path: settings.prefLabels
class _Translations$settings$prefLabels$pt_BR extends Translations$settings$prefLabels$pt {
	_Translations$settings$prefLabels$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get locale => 'Idioma do aplicativo';
	@override String get appTheme => 'Tema do aplicativo';
	@override String get platform => 'Tipo do tema';
	@override String get layoutSize => 'Tipo de leiaute';
	@override String get customAccentColor => 'Cor de destaque personalizada';
	@override String get hyperlegibleFont => 'Fonte hiperlegível';
	@override String get shouldCheckForUpdates => 'Verificar automaticamente as atualizações do Evoru';
	@override String get shouldAlwaysAlertForUpdates => 'Atualizações mais rápidas';
	@override String get allowInsecureConnections => 'Permitir conexões inseguras';
	@override String get editorToolbarAlignment => 'Alinhamento da barra de ferramentas do editor';
	@override String get editorToolbarShowInFullscreen => 'Mostrar a barra de ferramentas do editor no modo de tela cheia';
	@override String get editorAutoInvert => 'Inverter as notas no modo escuro';
	@override String get preferGreyscale => 'Preferir as cores em escala de cinza';
	@override String get maxImageSize => 'Tamanho máximo da imagem';
	@override String get autoClearWhiteboardOnExit => 'Limpar o quadro branco depois de sair do aplicativo';
	@override String get disableEraserAfterUse => 'Desativar automaticamente a borracha';
	@override String get hideFingerDrawingToggle => 'Ocultar o botão de desenho com o dedo';
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'Auto-disabilitar desenho com os dedos';
	@override String get editorPromptRename => 'Solicitar que você renomeie novas notas';
	@override String get recentColorsDontSavePresets => 'Não salvar as cores predefinidas nas cores recentes';
	@override String get recentColorsLength => 'Quantas cores recentes guardar';
	@override String get printPageIndicators => 'Imprimir os indicadores de página';
	@override String get autosave => 'Auto-salvar';
	@override String get shapeRecognitionDelay => 'Atraso no reconhecimento de formatos';
	@override String get autoStraightenLines => 'Auto alinhamento de linhas';
	@override String get customDataDir => 'Pasta Evoru personalizada';
	@override String get sentry => 'Reportar erro';
}

// Path: settings.prefDescriptions
class _Translations$settings$prefDescriptions$pt_BR extends Translations$settings$prefDescriptions$pt {
	_Translations$settings$prefDescriptions$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get hyperlegibleFont => 'Atkinson Hyperlegible aumenta a legibilidade para leitores com baixa visão';
	@override String get allowInsecureConnections => '(Não recomendado) Permitir que o Saber se conecte a servidores com certificados autoassinados/não-confiáveis';
	@override String get preferGreyscale => 'Para telas e-ink';
	@override String get autoClearWhiteboardOnExit => 'Ainda será sincronizado com seus outros dispositivos';
	@override String get disableEraserAfterUse => 'Voltar automaticamente para a caneta depois de usar a borracha';
	@override String get maxImageSize => 'Imagens maiores que isso serão compactadas';
	@override late final _Translations$settings$prefDescriptions$hideFingerDrawing$pt_BR hideFingerDrawing = _Translations$settings$prefDescriptions$hideFingerDrawing$pt_BR._(_root);
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'Desativar desenho à mão quando uma stylus for detectada';
	@override String get editorPromptRename => 'Você pode sempre renomear as notas mais tarde';
	@override String get printPageIndicators => 'Mostrar os indicadores de página nas exportações';
	@override String get autosave => 'Salvar automaticamente após um curto intervalo, ou nunca';
	@override String get shapeRecognitionDelay => 'Com que frequência atualizar a pré-visualização da forma';
	@override String get autoStraightenLines => 'Endireita linhas longas sem precisar usar a caneta de formas';
	@override String get shouldAlwaysAlertForUpdates => 'Conte-me sobre atualizações assim que elas estiverem disponíveis';
	@override late final _Translations$settings$prefDescriptions$sentry$pt_BR sentry = _Translations$settings$prefDescriptions$sentry$pt_BR._(_root);
}

// Path: settings.themeModes
class _Translations$settings$themeModes$pt_BR extends Translations$settings$themeModes$pt {
	_Translations$settings$themeModes$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get system => 'Sistema';
	@override String get light => 'Claro';
	@override String get dark => 'Escuro';
}

// Path: settings.layoutSizes
class _Translations$settings$layoutSizes$pt_BR extends Translations$settings$layoutSizes$pt {
	_Translations$settings$layoutSizes$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get auto => 'Automático';
	@override String get phone => 'Celular';
	@override String get tablet => 'Tablet';
}

// Path: settings.accentColorPicker
class _Translations$settings$accentColorPicker$pt_BR extends Translations$settings$accentColorPicker$pt {
	_Translations$settings$accentColorPicker$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get pickAColor => 'Selecionar uma cor';
}

// Path: settings.reset
class _Translations$settings$reset$pt_BR extends Translations$settings$reset$pt {
	_Translations$settings$reset$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Redefinir esta configuração?';
	@override String get button => 'Redefinir';
}

// Path: settings.customDataDir
class _Translations$settings$customDataDir$pt_BR extends Translations$settings$customDataDir$pt {
	_Translations$settings$customDataDir$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get cancel => 'Cancelar';
	@override String get mustBeDoneSyncing => 'Certifique-se de que a sincronização esteja concluída antes de alterar a pasta.';
	@override String get unsupported => 'Este recurso atualmente é apenas para desenvolvedores. Usá-lo provavelmente resultará em perda de dados.';
	@override String get select => 'Selecione';
	@override String get mustBeEmpty => 'O diretório selecionado deve estar vazio';
}

// Path: login.form
class _Translations$login$form$pt_BR extends Translations$login$form$pt {
	_Translations$login$form$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override TextSpan agreeToPrivacyPolicy({required InlineSpanBuilder linkToPrivacyPolicy}) => TextSpan(children: [
		const TextSpan(text: 'Ao fazer login, você concorda com a '),
		linkToPrivacyPolicy('Política de Privacidade'),
		const TextSpan(text: '.'),
	]);
}

// Path: login.status
class _Translations$login$status$pt_BR extends Translations$login$status$pt {
	_Translations$login$status$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get loggedOut => 'Desconectado';
	@override String get tapToLogin => 'Toque para fazer login com o Nextcloud';
	@override String get loggedIn => 'Logado com o Nextcloud';
	@override String hi({required Object u}) => 'Olá, ${u}!';
	@override String get almostDone => 'Quase pronto para sincronização, toque para finalizar o login';
}

// Path: login.ncLoginStep
class _Translations$login$ncLoginStep$pt_BR extends Translations$login$ncLoginStep$pt {
	_Translations$login$ncLoginStep$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get saberNcServer => 'Servidor Nextcloud de Saber';
	@override String get serverUrl => 'URL do servidor';
	@override late final _Translations$login$ncLoginStep$loginFlow$pt_BR loginFlow = _Translations$login$ncLoginStep$loginFlow$pt_BR._(_root);
	@override String get whereToStoreData => 'Escolha onde deseja armazenar seus dados:';
	@override String get otherNcServer => 'Outro servidor Nextcloud';
	@override String get loginWithSaber => 'Faça login com Saber';
	@override String get loginWithNextcloud => 'Faça login com Nextcloud';
}

// Path: login.encLoginStep
class _Translations$login$encLoginStep$pt_BR extends Translations$login$encLoginStep$pt {
	_Translations$login$encLoginStep$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get encFaqTitle => 'Perguntas frequentes';
	@override String get enterEncPassword => 'Para proteger seus dados, digite sua senha de criptografia:';
	@override String get newToSaber => 'Novo no Saber';
	@override String get encPassword => 'Senha de criptografia';
	@override String get wrongEncPassword => 'A descriptografia falhou com a senha fornecida. Por favor, tente inseri-lo novamente.';
	@override String get connectionFailed => 'Algo deu errado ao conectar-se ao servidor. Por favor, tente novamente mais tarde.';
	@override List<dynamic> get encFaq => [
		_Translations$login$encLoginStep$encFaq$0$pt_BR._(_root),
		_Translations$login$encLoginStep$encFaq$1$pt_BR._(_root),
		_Translations$login$encLoginStep$encFaq$2$pt_BR._(_root),
	];
}

// Path: profile.quickLinks
class _Translations$profile$quickLinks$pt_BR extends Translations$profile$quickLinks$pt {
	_Translations$profile$quickLinks$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get serverHomepage => 'Página inicial do servidor';
	@override String get deleteAccount => 'Apagar conta';
}

// Path: profile.faq.0
class _Translations$profile$faq$0$pt_BR extends Translations$profile$faq$0$en {
	_Translations$profile$faq$0$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get q => 'Eu perderei as minhas notas se eu sair da minha conta?';
	@override String get a => 'Não. As suas notas permanecerão tanto no seu dispositivo quanto no servidor. Elas não serão sincronizadas com o servidor até você fazer login novamente. Tenha certeza de que a sincronização foi finalizada antes de sair, de modo que você não perca nenhum dado (veja o progresso da sincronização na tela inicial).';
}

// Path: profile.faq.1
class _Translations$profile$faq$1$pt_BR extends Translations$profile$faq$1$en {
	_Translations$profile$faq$1$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get q => 'Como eu mudo a minha senha do Nextcloud?';
	@override String get a => 'Vá para o website do seu servidor e faça login. Então vá para Configurações > Segurança > Mudar senha. Você precisará sair da conta e fazer login novamente no Saber depois de mudar a sua senha.';
}

// Path: profile.faq.2
class _Translations$profile$faq$2$pt_BR extends Translations$profile$faq$2$en {
	_Translations$profile$faq$2$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get q => 'Como eu mudo a minha senha de criptografia?';
	@override String get a => '1. Saia da sua conta do Saber. Tenha certeza de que a sincronização foi finalizada antes de sair, de modo que você não perca nenhum dado (veja o progresso da sincronização na tela inicial).\n2. Vá para o website do seu servidor e apague a sua pasta do Saber. Isso apagará todas as suas notas do servidor.\n3. Faça login na sua conta do Saber. Você pode escolher uma nova senha de criptografia quando fizer login.\n4. Não se esqueça de sair e fazer login novamente no Saber em seus outros dispositivos também.';
}

// Path: profile.faq.3
class _Translations$profile$faq$3$pt_BR extends Translations$profile$faq$3$en {
	_Translations$profile$faq$3$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get q => 'Como eu posso apagar a minha conta?';
	@override String get a => 'Toque no "${_root.profile.quickLinks.deleteAccount}" botão acima, e faça login se necessário.\nSe você estiver usando o servidor oficial do Saber, a sua conta será apagada depois de um período de carência de uma semana. Você pode entrar em contato comigo em adilhanney@disroot.org durante esse período para cancelar a exclusão.\nSe você estiver usando um servidor de terceiros, pode ser que não haja uma opção de apagar a sua conta: você precisará consultar a política de privacidade do servidor para mais informações.';
}

// Path: editor.toolbar
class _Translations$editor$toolbar$pt_BR extends Translations$editor$toolbar$pt {
	_Translations$editor$toolbar$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get toggleColors => 'Paleta de cores (Ctrl C)';
	@override String get select => 'Selecionar';
	@override String get toggleEraser => 'Borracha (Ctrl E)';
	@override String get photo => 'Imagens';
	@override String get text => 'Texto';
	@override String get toggleFingerDrawing => 'Desenhar com o dedo (Ctrl F)';
	@override String get undo => 'Desfazer';
	@override String get redo => 'Refazer';
	@override String get export => 'Exportar (Ctrl Shift S)';
	@override String get exportAs => 'Exportar como:';
	@override String get fullscreen => 'Tela cheia (F11)';
}

// Path: editor.pens
class _Translations$editor$pens$pt_BR extends Translations$editor$pens$pt {
	_Translations$editor$pens$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get fountainPen => 'Caneta tinteiro';
	@override String get ballpointPen => 'Caneta esferográfica';
	@override String get highlighter => 'Marcador';
	@override String get laserPointer => 'Apontador laser';
	@override String get pencil => 'Lápis';
	@override String get shapePen => 'Caneta de forma';
}

// Path: editor.penOptions
class _Translations$editor$penOptions$pt_BR extends Translations$editor$penOptions$pt {
	_Translations$editor$penOptions$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get size => 'Tamanho';
}

// Path: editor.colors
class _Translations$editor$colors$pt_BR extends Translations$editor$colors$pt {
	_Translations$editor$colors$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get colorPicker => 'Seletor de cores';
	@override String get black => 'Preto';
	@override String get darkGrey => 'Cinza escuro';
	@override String get grey => 'Cinza';
	@override String get lightGrey => 'Cinza claro';
	@override String get white => 'Branco';
	@override String get red => 'Vermelho';
	@override String get green => 'Verde';
	@override String get blue => 'Azul';
	@override String get yellow => 'Amarelo';
	@override String get purple => 'Roxo';
	@override String get orange => 'Laranja';
	@override String get pastelRed => 'Vermelho pastel';
	@override String get pastelOrange => 'Laranja pastel';
	@override String get pastelYellow => 'Amarelo pastel';
	@override String get pastelGreen => 'Verde pastel';
	@override String get pastelCyan => 'Ciano pastel';
	@override String get pastelBlue => 'Azul pastel';
	@override String get pastelPurple => 'Roxo pastel';
	@override String get pastelPink => 'Rosa pastel';
	@override String customBrightnessHue({required Object b, required Object h}) => 'Personalizado ${b} ${h}';
	@override String customHue({required Object h}) => '${h} personalizado';
	@override String get dark => 'escuro';
	@override String get light => 'luz';
	@override String get cyan => 'Ciano';
	@override String get pink => 'Rosa';
}

// Path: editor.imageOptions
class _Translations$editor$imageOptions$pt_BR extends Translations$editor$imageOptions$pt {
	_Translations$editor$imageOptions$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Opções de imagem';
	@override String get invertible => 'Invertível';
	@override String get download => 'Download';
	@override String get setAsBackground => 'Definir como plano de fundo';
	@override String get removeAsBackground => 'Remover como plano de fundo';
	@override String get delete => 'Excluir';
}

// Path: editor.selectionBar
class _Translations$editor$selectionBar$pt_BR extends Translations$editor$selectionBar$pt {
	_Translations$editor$selectionBar$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get delete => 'Excluir';
	@override String get duplicate => 'Duplicação';
}

// Path: editor.menu
class _Translations$editor$menu$pt_BR extends Translations$editor$menu$pt {
	_Translations$editor$menu$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String clearPage({required Object page, required Object totalPages}) => 'Limpar a página ${page}/${totalPages}';
	@override String get clearAllPages => 'Limpar todas as páginas';
	@override String get insertPage => 'Inserir página abaixo';
	@override String get duplicatePage => 'Duplicar página';
	@override String get deletePage => 'Apagar página';
	@override String get lineHeight => 'Altura da linha';
	@override String get backgroundImageFit => 'Ajustar a imagem de plano de fundo';
	@override String get backgroundPattern => 'Padrão de plano de fundo';
	@override String get import => 'Importar';
	@override late final _Translations$editor$menu$boxFits$pt_BR boxFits = _Translations$editor$menu$boxFits$pt_BR._(_root);
	@override late final _Translations$editor$menu$bgPatterns$pt_BR bgPatterns = _Translations$editor$menu$bgPatterns$pt_BR._(_root);
	@override String get lineThickness => 'Espessura da linha';
	@override String get lineThicknessDescription => 'Espessura da linha de fundo';
	@override String get watchServer => 'Fique atento às atualizações no servidor';
	@override String get watchServerReadOnly => 'A edição está desativada enquanto observa o servidor';
	@override String get lineHeightDescription => 'Também controla o tamanho do texto para notas digitadas';
}

// Path: editor.photoPdfError
class _Translations$editor$photoPdfError$pt_BR extends Translations$editor$photoPdfError$en {
	_Translations$editor$photoPdfError$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Erro';
	@override String get message => 'Arquivos PDF não podem ser adicionados como imagem. Use "${_root.editor.menu.import} > PDF" para isso.';
}

// Path: editor.readOnlyBanner
class _Translations$editor$readOnlyBanner$pt_BR extends Translations$editor$readOnlyBanner$pt {
	_Translations$editor$readOnlyBanner$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Modo somente leitura';
	@override String get corrupted => 'Falha ao carregar a nota. Ele pode estar corrompido ou ainda sendo baixado.';
	@override String get watchingServer => 'No momento, você está aguardando atualizações no servidor. A edição está desabilitada neste modo.';
}

// Path: editor.versionTooNew
class _Translations$editor$versionTooNew$pt_BR extends Translations$editor$versionTooNew$pt {
	_Translations$editor$versionTooNew$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Esta nota foi editada usando uma versão mais recente do Evoru';
	@override String get subtitle => 'A edição desta nota pode resultar na perda de algumas informações. Deseja ignorar isso e editá-la mesmo assim?';
	@override String get allowEditing => 'Permitir edição';
}

// Path: editor.quill
class _Translations$editor$quill$pt_BR extends Translations$editor$quill$pt {
	_Translations$editor$quill$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get typeSomething => 'Digite algo aqui…';
}

// Path: editor.hud
class _Translations$editor$hud$pt_BR extends Translations$editor$hud$pt {
	_Translations$editor$hud$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get unlockZoom => 'Desbloquear zoom';
	@override String get lockZoom => 'Bloquear zoom';
	@override String get unlockSingleFingerPan => 'Ativar rolagem com um dedo';
	@override String get lockSingleFingerPan => 'Desativar rolagem com um dedo';
	@override String get unlockAxisAlignedPan => 'Desbloqueie a rolagem para horizontal ou vertical';
	@override String get lockAxisAlignedPan => 'Bloqueie a rolagem para horizontal ou vertical';
}

// Path: evoru.tutorial
class _Translations$evoru$tutorial$pt_BR extends Translations$evoru$tutorial$pt {
	_Translations$evoru$tutorial$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get skip => 'Pular';
	@override String get back => 'Voltar';
	@override String get next => 'Avançar';
	@override String get viewTutorial => 'Ver tutorial';
	@override String get signIn => 'Entrar';
	@override String get optional => 'Opcional';
	@override String get step1Title => 'Gestos rápidos';
	@override String get step1Item1Title => 'Tocar e deslizar';
	@override String get step1Item1Body => 'Toque e deslize com o dedo para selecionar sem trocar de ferramenta.';
	@override String get step1Item2Title => 'Riscar para apagar';
	@override String get step1Item2Body => 'Risque sobre qualquer traço para apagá-lo na hora.';
	@override String get step2Title => 'Formas inteligentes';
	@override String get step2Item1Title => 'Segurar parado';
	@override String get step2Item1Body => 'Fique parado por um instante no fim do traço para transformá-lo em uma forma perfeita.';
	@override String get step2Item2Title => 'Ou use o botão de Auto-formas';
	@override String get step2Item2Body => 'Ative o botão de brilhinhos na barra para corrigir as formas automaticamente ao soltar a caneta.';
	@override String get step3Title => 'Personalize do seu jeito';
	@override String get step3Body => 'O Evoru tem muitos ajustes de personalização (gestos, ferramentas, tema, interface e mais) para se adaptar exatamente ao seu jeito de escrever.';
	@override String get step4Title => 'Sincronize suas anotações';
	@override String get step4Body => 'Entrar com o Google sincroniza e faz backup das suas anotações entre dispositivos. É totalmente opcional.';
}

// Path: evoru.notebook
class _Translations$evoru$notebook$pt_BR extends Translations$evoru$notebook$pt {
	_Translations$evoru$notebook$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get addNotebook => '+ Caderno';
	@override String get addFolder => '+ Pasta';
	@override String get newNotebookTitle => 'Novo caderno';
	@override String get newNotebookHint => 'Nome do caderno (ex. Física)';
	@override String get create => 'Criar';
}

// Path: evoru.trash
class _Translations$evoru$trash$pt_BR extends Translations$evoru$trash$pt {
	_Translations$evoru$trash$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Lixeira';
	@override String titleWithCount({required Object n}) => 'Lixeira (${n})';
	@override String get emptyAction => 'Esvaziar lixeira';
	@override String get emptyTitle => 'A lixeira está vazia';
	@override String get emptySubtitle => 'As notas excluídas são mantidas por 30 dias antes de serem removidas permanentemente.';
	@override String get emptyConfirmTitle => 'Esvaziar lixeira';
	@override String get emptyConfirmBody => 'Todas as notas na lixeira local serão excluídas permanentemente. Essa ação não pode ser desfeita.';
	@override String get emptyConfirmButton => 'Esvaziar';
	@override String get emptiedSnack => 'Lixeira esvaziada';
	@override String get deleteForeverTitle => 'Excluir permanentemente';
	@override String deleteForeverBody({required Object name}) => 'Excluir "${name}" permanentemente? Essa ação não pode ser desfeita.';
	@override String get deleteForeverButton => 'Excluir';
	@override String deletedForeverSnack({required Object name}) => '"${name}" excluída permanentemente';
	@override String get restoreTooltip => 'Restaurar';
	@override String get deleteForeverTooltip => 'Excluir permanentemente';
	@override String restoredSnack({required Object name}) => '"${name}" restaurada';
	@override String folderPrefix({required Object folder}) => 'Pasta: ${folder}';
	@override String get rootFolderName => 'Início';
	@override String get expiresToday => 'Expira hoje';
	@override String get daysLeftOne => 'Resta 1 dia';
	@override String daysLeftMany({required Object n}) => '${n} dias restantes';
	@override String get moveConfirmOne => 'A nota será movida para a Lixeira e poderá ser restaurada por 30 dias.';
	@override String moveConfirmMany({required Object n}) => 'As ${n} notas serão movidas para a Lixeira e poderão ser restauradas por 30 dias.';
	@override String movedOneSnack({required Object name}) => '"${name}" movida para a Lixeira';
	@override String movedManySnack({required Object n}) => '${n} notas movidas para a Lixeira';
	@override String get undo => 'Desfazer';
}

// Path: evoru.drive
class _Translations$evoru$drive$pt_BR extends Translations$evoru$drive$pt {
	_Translations$evoru$drive$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Backup no Google Drive';
	@override String get subtitle => 'Pasta Evoru_Backup • MD5 incremental';
	@override String get sessionExpiredBanner => 'Sua sessão do Google expirou. Toque em "Reconectar" para continuar fazendo backup.';
	@override String get statusExpired => 'Expirada';
	@override String get statusConnected => 'Conectado';
	@override String get signOutTooltip => 'Sair';
	@override String get reconnectButton => 'Reconectar com o Google';
	@override String get backupNowButton => 'Sincronizar agora';
	@override String get restoreButton => 'Restaurar do Drive';
	@override String get signInDescription => 'Entre com sua conta do Google para fazer backup dos seus cadernos automaticamente sem duplicatas.';
	@override String get signInButton => 'Entrar com o Google';
	@override String get wifiOnlySwitch => 'Fazer backup somente por Wi-Fi';
	@override String get trashOnDeleteSwitch => 'Também enviar para a lixeira do Drive ao excluir';
	@override String get lastBackupNever => 'Último backup: nunca';
	@override String lastBackupAt({required Object date}) => 'Último backup: ${date}';
	@override String get msgMobileOnly => 'O backup no Google Drive está disponível apenas no Android/iOS.';
	@override String get msgSigningIn => 'Entrando com o Google...';
	@override String get msgConnectedFallback => 'Google Drive conectado';
	@override String msgConnectedAs({required Object email}) => 'Conectado como ${email}';
	@override String msgSignInError({required Object error}) => 'Erro ao entrar: ${error}';
	@override String get msgSigningOut => 'Saindo...';
	@override String get msgSignedOut => 'Desconectado';
	@override String get msgBackupInProgress => 'Um backup já está em andamento.';
	@override String get msgOperationInProgress => 'Uma operação já está em andamento.';
	@override String get msgWaitingWifi => 'Aguardando conexão Wi-Fi.';
	@override String get msgNoInternet => 'Sem conexão com a internet.';
	@override String get msgWifiOnlyEnabled => 'O modo "Somente Wi-Fi" está ativado. Conecte-se ao Wi-Fi.';
	@override String get msgPreparingBackup => 'Sincronizando...';
	@override String get msgSessionExpiredRetry => 'A sessão do Google expirou. Entre novamente.';
	@override String get msgSignInFirst => 'Entre com o Google primeiro.';
	@override String msgCheckingProgress({required Object current, required Object total}) => 'Verificando ${current}/${total}...';
	@override String msgBackupSummary({required Object uploaded, required Object skipped}) => '${uploaded} enviadas, ${skipped} inalteradas';
	@override String msgBackupSummaryErrors({required Object uploaded, required Object skipped, required Object failed}) => '${uploaded} enviadas, ${skipped} inalteradas (${failed} falharam)';
	@override String get msgBackupConnectionError => 'Erro de conexão ao fazer backup para o Drive.';
	@override String get msgSearchingBackup => 'Procurando backup no Drive...';
	@override String msgRestoringProgress({required Object current, required Object total}) => 'Restaurando ${current}/${total}...';
	@override String msgRestoreSummary({required Object downloaded, required Object skipped}) => '${downloaded} restauradas, ${skipped} atualizadas';
	@override String msgRestoreSummaryErrors({required Object downloaded, required Object skipped, required Object failed}) => '${downloaded} restauradas, ${skipped} atualizadas (${failed} falharam)';
	@override String get msgRestoreConnectionError => 'Erro de conexão ao restaurar do Drive.';
}

// Path: evoru.settings
class _Translations$evoru$settings$pt_BR extends Translations$evoru$settings$pt {
	_Translations$evoru$settings$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get pureDarkTitle => 'Modo escuro puro (AMOLED)';
	@override String get pureDarkSubtitle => 'Usar fundo preto puro (#000000) no modo escuro';
	@override String get accentBlue => 'Azul Evoru';
	@override String get accentCyan => 'Ciano';
	@override String get accentGold => 'Dourado';
	@override String get toolsSection => 'Ferramentas Evoru';
	@override String get shapeAssistantTitle => 'Assistente de formas';
	@override String get shapeAssistantSubtitle => 'Converter traços segurados em formas editáveis';
	@override String get microGesturesTitle => 'Gestos rápidos';
	@override String get microGesturesSubtitle => 'Rabiscar ou riscar sobre os traços para apagar instantaneamente';
	@override String get scribbleSensitivityTitle => 'Sensibilidade do rabisco';
	@override String get scribbleSensitivitySensitive => 'Sensível';
	@override String get scribbleSensitivityNormal => 'Normal';
	@override String get scribbleSensitivityStrict => 'Rigorosa';
	@override String get stylusOnlyTitle => 'Modo somente caneta ao abrir';
	@override String get stylusOnlySubtitle => 'Desativar o desenho com o dedo ao abrir uma nota (rejeição de palma)';
	@override String get rememberLastPageTitle => 'Lembrar última página';
	@override String get rememberLastPageSubtitle => 'Voltar automaticamente para a última página e posição de rolagem em cada caderno';
	@override String get openLastNoteTitle => 'Abrir último caderno ao iniciar';
	@override String get openLastNoteSubtitle => 'Retomar automaticamente de onde você parou';
	@override String get showTopSyncButtonTitle => 'Botão de sincronização superior';
	@override String get showTopSyncButtonSubtitle => 'Mostrar o botão rápido do Google Drive na barra superior';
	@override String get experimentalSection => 'Experimental';
	@override String get experimentalPenTuningTitle => 'Ajustes de traço (Experimental)';
	@override String get experimentalPenTuningSubtitle => 'Ativar estabilização adaptativa, sensibilidade à pressão e pontas afiladas no menu da caneta';
	@override String get defaultTemplateTitle => 'Modelo padrão';
	@override String get defaultTemplateSubtitle => 'Padrão de papel automático para novos cadernos';
	@override String get patternNone => 'Em branco';
	@override String get patternLined => 'Pautado';
	@override String get patternGrid => 'Quadriculado';
	@override String get patternDots => 'Pontilhado';
	@override String get lineSpacingTitle => 'Espaçamento entre linhas';
	@override String get lineSpacingSubtitle => 'Espaçamento padrão para novos cadernos';
	@override String get customizeToolbarTitle => 'Personalizar barra de ferramentas';
	@override String get customizeToolbarSubtitle => 'Mostrar ou ocultar ferramentas secundárias (caneta, marca-texto, borracha, laço, desfazer/refazer permanecem sempre ativos)';
	@override String get toolPencil => 'Lápis grafite';
	@override String get toolLaser => 'Ponteiro laser';
	@override String get toolPhoto => 'Inserir imagem';
	@override String get toolText => 'Texto';
	@override String get toolFullscreen => 'Tela cheia';
	@override String get paperColorTitle => 'Cor de papel padrão';
	@override String get paperColorSubtitle => 'Tonalidade de fundo para novos cadernos';
	@override String get paperColorWhite => 'Branco';
	@override String get paperColorCream => 'Creme';
	@override String get paperColorWarmYellow => 'Bloco amarelo';
	@override String get paperColorSoftGray => 'Cinza suave';
	@override String get paperColorIceBlue => 'Azul gelo';
	@override String get patternIntensityTitle => 'Contraste das linhas do padrão';
	@override String get patternIntensitySubtitle => 'Visibilidade das linhas e pontos de fundo';
	@override String get intensitySoft => 'Suave';
	@override String get intensityNormal => 'Normal';
	@override String get intensityBold => 'Forte';
	@override String get lineThicknessTitle => 'Espessura de linha padrão';
	@override String get receiveBetaUpdatesTitle => 'Receber versões Beta (Desenvolvedores)';
	@override String get receiveBetaUpdatesSubtitle => 'Permite baixar versões preliminares de teste antes do lançamento estável';
	@override String get checkForUpdatesTitle => 'Verificar atualizações';
	@override String checkForUpdatesSubtitle({required Object version, required Object channel}) => 'Versão v${version} • Canal: ${channel}';
	@override String get updateChannelStable => 'Estável';
	@override String get updateChannelBeta => 'Beta';
	@override String get checkingForUpdates => 'Verificando atualizações...';
	@override String upToDate({required Object version}) => 'Você já tem a versão mais recente (v${version})';
	@override String get updateCheckError => 'Não foi possível verificar atualizações. Confira sua conexão com a internet.';
	@override String get updateAvailableTitle => 'Atualização disponível';
	@override String updateSizeLabel({required Object size}) => 'Tamanho: ${size} MB';
	@override String get updateDownloadAndInstall => 'Baixar e instalar';
	@override String get updateDownloading => 'Baixando atualização...';
	@override String updateDownloadProgress({required Object downloaded, required Object total, required Object percent}) => '${downloaded} / ${total} MB (${percent}%)';
	@override String get updateDownloadCancelled => 'Download cancelado';
	@override String updateDownloadError({required Object error}) => 'Falha no download: ${error}';
	@override String get updatePermissionNeeded => 'Ative «Permitir desta fonte» nas configurações do Android e toque em Instalar novamente.';
	@override String get updateOpenSettings => 'Abrir configurações';
	@override String get updateInstallNow => 'Instalar';
	@override String get updateCancel => 'Cancelar';
	@override String get updateClose => 'Fechar';
	@override String get updateLater => 'Mais tarde';
	@override String get notifyUpdatesTitle => 'Notificar novas atualizações';
	@override String get notifyUpdatesSubtitle => 'Verificar periodicamente em segundo plano e avisar quando houver uma nova versão';
	@override String get updateMissingBetaApkWarning => 'Aviso: esta versão não inclui um APK Beta. Instalar a versão Estável removerá a seção Experimental até você instalar uma versão Beta novamente.';
	@override String get lenovoStylusButtonTitle => 'Botão da Lenovo Tab Pen Plus';
	@override String get lenovoStylusButtonSubtitle => 'Segure para borracha temporária, clique duplo para laço';
	@override String get fingerTapDragLassoTitle => 'Gesto de laço com o dedo: tocar + arrastar';
	@override String get fingerTapDragLassoSubtitle => 'Toque uma vez e em seguida toque e arraste com um dedo para ativar o laço instantâneo';
	@override String get canonicalArrowMoldTitle => 'Molde automático de setas';
	@override String get canonicalArrowMoldSubtitle => 'Ao conectar a haste e a ponta, substitui a cabeça por uma ponta de seta simétrica padrão. Desligado: mantém o tamanho e o ângulo exatos do «<» desenhado';
	@override String get squareLineCapsTitle => 'Pontas quadradas em linhas e formas';
	@override String get squareLineCapsSubtitle => 'Usar pontas e cantos retos de 90° em novas linhas, formas e tabelas';
	@override String get laserFadeTitle => 'Tempo do laser';
	@override String get laserFadeSubtitle => 'Quanto tempo o traço do laser fica antes de começar a desaparecer';
	@override String get recolorPenAutoOpenColorBarTitle => 'Abrir cores automaticamente ao usar o pincel de recolorir';
	@override String get recolorPenAutoOpenColorBarSubtitle => 'Quando desativado, ativa o pincel sem abrir a paleta para escolher a cor pelo botão de cores';
	@override String get whiteboardScreenConstantInkTitle => 'Espessura adaptativa ao zoom no quadro infinito';
	@override String get whiteboardScreenConstantInkSubtitle => 'Mantém os novos traços com espessura visual constante na tela independentemente do zoom';
}

// Path: evoru.patterns
class _Translations$evoru$patterns$pt_BR extends Translations$evoru$patterns$pt {
	_Translations$evoru$patterns$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get graph => 'Papel milimetrado';
	@override String get isometric => 'Isométrico';
	@override String get twoColumns => 'Duas colunas';
	@override String get checklist => 'Lista de tarefas';
	@override String get planner => 'Planejador semanal';
}

// Path: evoru.shapes
class _Translations$evoru$shapes$pt_BR extends Translations$evoru$shapes$pt {
	_Translations$evoru$shapes$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get line => 'Linha';
	@override String get arrow => 'Seta';
	@override String get rectangle => 'Retângulo';
	@override String get circle => 'Círculo';
	@override String get triangle => 'Triângulo';
	@override String get rhombus => 'Losango';
}

// Path: evoru.editor
class _Translations$evoru$editor$pt_BR extends Translations$evoru$editor$pt {
	_Translations$evoru$editor$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get loadingNote => 'Carregando nota...';
	@override String get tableChip => 'Tabela';
	@override String get insertTableTitle => 'Inserir tabela';
	@override String get rowsLabel => 'Linhas:';
	@override String get columnsLabel => 'Colunas:';
	@override String get insertButton => 'Inserir';
	@override String get eraserStroke => 'Traço';
	@override String get eraserPrecise => 'Preciso';
	@override String get resizeTooltip => 'Redimensionar';
	@override String get hideToolbarTooltip => 'Ocultar barra';
	@override String get showToolbarLabel => 'Ferramentas';
	@override String get autoShapeOnLiftTooltip => 'Auto-formas ao soltar';
	@override String get recolorPenTooltip => 'Mudar cor da tinta';
	@override String get recolorPenSize => 'Tamanho da ponta';
	@override String get selectModeLasso => 'Laço livre';
	@override String get selectModeRectangle => 'Seleção retangular';
}

// Path: evoru.whiteboard
class _Translations$evoru$whiteboard$pt_BR extends Translations$evoru$whiteboard$pt {
	_Translations$evoru$whiteboard$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get modeInfinite => 'Infinito';
	@override String get modeA4 => 'Folha A4';
	@override String get resetCenterTooltip => 'Voltar ao centro';
	@override String get clearBoardTitle => 'Limpar quadro';
	@override String get clearBoardConfirm => 'Tem certeza de que deseja apagar todos os traços do quadro infinito?';
	@override String get clearBoardConfirmA4 => 'Tem certeza de que deseja apagar todo o conteúdo da folha A4?';
	@override String get clearBoardAction => 'Limpar';
	@override String get saveAsNoteTitle => 'Salvar como nota';
	@override String get nothingToSave => 'Não há nada para salvar';
	@override String get noteNameLabel => 'Nome da nota';
	@override String get clearAfterSave => 'Limpar quadro após salvar';
	@override String get saveAction => 'Salvar';
	@override String savedAsSnack({required Object name}) => 'Salva como "${name}"';
	@override String get defaultNotePrefix => 'Quadro';
}

// Path: evoru.exportPdf
class _Translations$evoru$exportPdf$pt_BR extends Translations$evoru$exportPdf$pt {
	_Translations$evoru$exportPdf$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Exportar para PDF';
	@override String get titleImages => 'Exportar como imagens';
	@override String pageCount({required Object n}) => 'Este documento tem ${n} páginas.';
	@override String get mergeAllInOnePdf => 'Unir todas as páginas em um único PDF';
	@override String get mergeSelectedInOnePdf => 'Unir páginas selecionadas em um único PDF';
	@override String get fileNameLabel => 'Nome do arquivo';
	@override String get selectPagesHint => 'Toque nas páginas que deseja exportar:';
	@override String get pagesHint => 'Páginas (ex: 1, 3, 5-8)';
	@override String currentPageOnly({required Object n}) => 'Apenas pág. ${n}';
	@override String get exportButton => 'Exportar';
}

// Path: evoru.cover
class _Translations$evoru$cover$pt_BR extends Translations$evoru$cover$pt {
	_Translations$evoru$cover$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Personalizar capa';
	@override String get colorLabel => 'Cor da capa:';
	@override String get pickPhoto => 'Escolher foto';
	@override String get removePhoto => 'Remover foto';
	@override String get closeButton => 'Fechar';
	@override String get notebookBadge => 'CADERNO';
}

// Path: evoru.penTuning
class _Translations$evoru$penTuning$pt_BR extends Translations$evoru$penTuning$pt {
	_Translations$evoru$penTuning$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get title => 'Ajustes do traço';
	@override String get stabilization => 'Estabilização';
	@override String get pressureSensitivity => 'Sensibilidade à pressão';
	@override String get taper => 'Pontas afiladas';
	@override String get reset => 'Redefinir';
}

// Path: sentry.consent.description
class _Translations$sentry$consent$description$pt_BR extends Translations$sentry$consent$description$pt {
	_Translations$sentry$consent$description$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get question => 'Você gostaria de reportar automaticamente erros inesperados? Isso me ajuda a identificar e corrigir erros mais rápido.';
	@override String get scope => 'Os reportes podem conter informações sobre os erros e o seu dispositivo. Eu tentei o máximo possível remover todas as informações pessoais, mas algumas talvez continuem.';
	@override String get currentlyOff => 'Se você dar consentimento, os reportes de erro serão ativados após a reinicialização do app.';
	@override String get currentlyOn => 'Se você revogar o consentimento, por favor reinicie o app para desativar os reportes de erro.';
	@override TextSpan learnMoreInPrivacyPolicy({required InlineSpanBuilder link}) => TextSpan(children: [
		const TextSpan(text: 'Veja mais em: '),
		link('privacy policy'),
		const TextSpan(text: '.'),
	]);
}

// Path: sentry.consent.answers
class _Translations$sentry$consent$answers$pt_BR extends Translations$sentry$consent$answers$pt {
	_Translations$sentry$consent$answers$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get yes => 'Sim';
	@override String get no => 'Não';
	@override String get later => 'Me pergunte depois';
}

// Path: settings.prefDescriptions.hideFingerDrawing
class _Translations$settings$prefDescriptions$hideFingerDrawing$pt_BR extends Translations$settings$prefDescriptions$hideFingerDrawing$pt {
	_Translations$settings$prefDescriptions$hideFingerDrawing$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get shown => 'Evitar alternância acidental';
	@override String get fixedOn => 'O desenho com o dedo está ativado';
	@override String get fixedOff => 'O desenho com o dedo está desativado';
}

// Path: settings.prefDescriptions.sentry
class _Translations$settings$prefDescriptions$sentry$pt_BR extends Translations$settings$prefDescriptions$sentry$pt {
	_Translations$settings$prefDescriptions$sentry$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get active => 'Ativo';
	@override String get inactive => 'Inativo';
	@override String get activeUntilRestart => 'Ativo até você reiniciar o aplicativo';
	@override String get inactiveUntilRestart => 'Inativo até você reiniciar o aplicativo';
}

// Path: login.ncLoginStep.loginFlow
class _Translations$login$ncLoginStep$loginFlow$pt_BR extends Translations$login$ncLoginStep$loginFlow$pt {
	_Translations$login$ncLoginStep$loginFlow$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get pleaseAuthorize => 'Autorize o Saber a acessar sua conta Nextcloud';
	@override String get followPrompts => 'Por favor, siga as instruções no seu navegador.';
	@override String get browserDidntOpen => 'O navegador não abriu';
}

// Path: login.encLoginStep.encFaq.0
class _Translations$login$encLoginStep$encFaq$0$pt_BR extends Translations$login$encLoginStep$encFaq$0$en {
	_Translations$login$encLoginStep$encFaq$0$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get q => 'O que é uma senha de criptografia?';
	@override String get a => 'A senha de criptografia é usada para criptografar os seus dados antes de eles serem enviados ao servidor. Você a escolhe quando faz login pela primeira vez no Saber, e ela não está relacionada à sua conta/senha do Nextcloud.\nNinguém pode acessar as suas notas no servidor sem a sua senha de criptografia. Isso também significa que, se você esquecer a sua senha de criptografia, perderá o acesso aos seus dados.';
}

// Path: login.encLoginStep.encFaq.1
class _Translations$login$encLoginStep$encFaq$1$pt_BR extends Translations$login$encLoginStep$encFaq$1$en {
	_Translations$login$encLoginStep$encFaq$1$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get q => 'Por que usar duas senhas?';
	@override String get a => 'A senha do Nextcloud é usada para acessar a nuvem. A senha de criptografia "embaralha" os seus dados antes que eles cheguem à nuvem.\nMesmo que alguém obtenha acesso à sua conta do Nextcloud, as suas notas permanecerão seguras e criptografadas com uma senha separada. Isso fornece uma segunda camada de segurança para proteger os seus dados.';
}

// Path: login.encLoginStep.encFaq.2
class _Translations$login$encLoginStep$encFaq$2$pt_BR extends Translations$login$encLoginStep$encFaq$2$en {
	_Translations$login$encLoginStep$encFaq$2$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get q => 'Posso usar a mesma senha para ambos?';
	@override String get a => 'Sim, mas isso é menos seguro. Como a sua senha do Nextcloud é enviada ao servidor, alguém com acesso ao servidor poderá descriptografar as suas notas. Use a mesma senha apenas se você confiar no proprietário do servidor. ';
}

// Path: editor.menu.boxFits
class _Translations$editor$menu$boxFits$pt_BR extends Translations$editor$menu$boxFits$pt {
	_Translations$editor$menu$boxFits$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get fill => 'Esticar';
	@override String get cover => 'Cobrir';
	@override String get contain => 'Conter';
}

// Path: editor.menu.bgPatterns
class _Translations$editor$menu$bgPatterns$pt_BR extends Translations$editor$menu$bgPatterns$pt {
	_Translations$editor$menu$bgPatterns$pt_BR._(TranslationsPtBr root) : this._root = root, super.internal(root);

	final TranslationsPtBr _root; // ignore: unused_field

	// Translations
	@override String get none => 'Em branco';
	@override String get college => 'Pautado com margem';
	@override String get collegeRtl => 'Pautado com margem (Invertido)';
	@override String get lined => 'Pautado';
	@override String get grid => 'Grade';
	@override String get dots => 'Pontos';
	@override String get staffs => 'Pentagrama';
	@override String get tablature => 'Tablatura';
	@override String get cornell => 'Cornell';
}
