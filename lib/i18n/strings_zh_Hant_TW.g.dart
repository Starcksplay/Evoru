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
class TranslationsZhHantTw extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsZhHantTw({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.zhHantTw,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver);

	/// Metadata for the translations of <zh-Hant-TW>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final TranslationsZhHantTw _root = this; // ignore: unused_field

	@override 
	TranslationsZhHantTw $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsZhHantTw(meta: meta ?? this.$meta);

	// Translations
	@override late final Translations$common$zh_Hant_TW common = Translations$common$zh_Hant_TW.internal(_root);
	@override late final Translations$home$zh_Hant_TW home = Translations$home$zh_Hant_TW.internal(_root);
	@override late final Translations$sentry$zh_Hant_TW sentry = Translations$sentry$zh_Hant_TW.internal(_root);
	@override late final Translations$settings$zh_Hant_TW settings = Translations$settings$zh_Hant_TW.internal(_root);
	@override late final Translations$logs$zh_Hant_TW logs = Translations$logs$zh_Hant_TW.internal(_root);
	@override late final Translations$login$zh_Hant_TW login = Translations$login$zh_Hant_TW.internal(_root);
	@override late final Translations$profile$zh_Hant_TW profile = Translations$profile$zh_Hant_TW.internal(_root);
	@override late final Translations$appInfo$zh_Hant_TW appInfo = Translations$appInfo$zh_Hant_TW.internal(_root);
	@override late final Translations$update$zh_Hant_TW update = Translations$update$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$zh_Hant_TW editor = Translations$editor$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$zh_Hant_TW evoru = Translations$evoru$zh_Hant_TW.internal(_root);
}

// Path: common
class Translations$common$zh_Hant_TW extends Translations$common$en {
	Translations$common$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get done => '完成';
	@override String get continueBtn => '繼續';
	@override String get cancel => '取消';
}

// Path: home
class Translations$home$zh_Hant_TW extends Translations$home$en {
	Translations$home$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override late final Translations$home$tabs$zh_Hant_TW tabs = Translations$home$tabs$zh_Hant_TW.internal(_root);
	@override late final Translations$home$titles$zh_Hant_TW titles = Translations$home$titles$zh_Hant_TW.internal(_root);
	@override late final Translations$home$tooltips$zh_Hant_TW tooltips = Translations$home$tooltips$zh_Hant_TW.internal(_root);
	@override late final Translations$home$create$zh_Hant_TW create = Translations$home$create$zh_Hant_TW.internal(_root);
	@override String get welcome => '歡迎使用 Evoru';
	@override String get invalidFormat => '不支援您選取的檔案，請選擇 .sbn、.sbn2、.sba 或 .pdf 檔案。';
	@override String get noFiles => '未找到檔案';
	@override String get noPreviewAvailable => '無可用的預覽';
	@override String get createNewNote => '點擊 + 按鈕新增筆記';
	@override String get backFolder => '返回上一個資料夾';
	@override late final Translations$home$newFolder$zh_Hant_TW newFolder = Translations$home$newFolder$zh_Hant_TW.internal(_root);
	@override late final Translations$home$renameNote$zh_Hant_TW renameNote = Translations$home$renameNote$zh_Hant_TW.internal(_root);
	@override late final Translations$home$moveNote$zh_Hant_TW moveNote = Translations$home$moveNote$zh_Hant_TW.internal(_root);
	@override String get deleteNote => '刪除筆記';
	@override late final Translations$home$deleteNoteDialog$zh_Hant_TW deleteNoteDialog = Translations$home$deleteNoteDialog$zh_Hant_TW.internal(_root);
	@override late final Translations$home$renameFolder$zh_Hant_TW renameFolder = Translations$home$renameFolder$zh_Hant_TW.internal(_root);
	@override late final Translations$home$deleteFolder$zh_Hant_TW deleteFolder = Translations$home$deleteFolder$zh_Hant_TW.internal(_root);
	@override late final Translations$home$sort$zh_Hant_TW sort = Translations$home$sort$zh_Hant_TW.internal(_root);
	@override late final Translations$home$layout$zh_Hant_TW layout = Translations$home$layout$zh_Hant_TW.internal(_root);
}

// Path: sentry
class Translations$sentry$zh_Hant_TW extends Translations$sentry$en {
	Translations$sentry$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override late final Translations$sentry$consent$zh_Hant_TW consent = Translations$sentry$consent$zh_Hant_TW.internal(_root);
}

// Path: settings
class Translations$settings$zh_Hant_TW extends Translations$settings$en {
	Translations$settings$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override late final Translations$settings$prefCategories$zh_Hant_TW prefCategories = Translations$settings$prefCategories$zh_Hant_TW.internal(_root);
	@override late final Translations$settings$prefLabels$zh_Hant_TW prefLabels = Translations$settings$prefLabels$zh_Hant_TW.internal(_root);
	@override late final Translations$settings$prefDescriptions$zh_Hant_TW prefDescriptions = Translations$settings$prefDescriptions$zh_Hant_TW.internal(_root);
	@override late final Translations$settings$themeModes$zh_Hant_TW themeModes = Translations$settings$themeModes$zh_Hant_TW.internal(_root);
	@override late final Translations$settings$layoutSizes$zh_Hant_TW layoutSizes = Translations$settings$layoutSizes$zh_Hant_TW.internal(_root);
	@override late final Translations$settings$accentColorPicker$zh_Hant_TW accentColorPicker = Translations$settings$accentColorPicker$zh_Hant_TW.internal(_root);
	@override String get systemLanguage => '自動';
	@override List<String> get axisDirections => [
		'置頂',
		'靠右',
		'置底',
		'靠左',
	];
	@override late final Translations$settings$reset$zh_Hant_TW reset = Translations$settings$reset$zh_Hant_TW.internal(_root);
	@override String get resyncEverything => '全部重新同步';
	@override String get openDataDir => '開啟 Evoru 資料夾';
	@override late final Translations$settings$customDataDir$zh_Hant_TW customDataDir = Translations$settings$customDataDir$zh_Hant_TW.internal(_root);
	@override String get autosaveDisabled => '永不';
	@override String get shapeRecognitionDisabled => '永不';
}

// Path: logs
class Translations$logs$zh_Hant_TW extends Translations$logs$en {
	Translations$logs$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get logs => '紀錄檔';
	@override String get viewLogs => '檢視紀錄檔';
	@override String get debuggingInfo => '紀錄檔包含對除錯與開發有用的資訊';
	@override String get noLogs => '此處沒有紀錄檔！';
	@override String get useTheApp => '當您使用此應用程式時，紀錄檔將顯示於此處';
}

// Path: login
class Translations$login$zh_Hant_TW extends Translations$login$en {
	Translations$login$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '登入';
	@override late final Translations$login$form$zh_Hant_TW form = Translations$login$form$zh_Hant_TW.internal(_root);
	@override TextSpan signup({required InlineSpanBuilder linkToSignup}) => TextSpan(children: [
		const TextSpan(text: '還沒有帳號？ '),
		linkToSignup('立即註冊'),
		const TextSpan(text: '！'),
	]);
	@override TextSpan notYou({required InlineSpanBuilder undoLogin}) => TextSpan(children: [
		const TextSpan(text: '不是你？ '),
		undoLogin('選擇另一個帳號'),
		const TextSpan(text: '。'),
	]);
	@override late final Translations$login$status$zh_Hant_TW status = Translations$login$status$zh_Hant_TW.internal(_root);
	@override late final Translations$login$ncLoginStep$zh_Hant_TW ncLoginStep = Translations$login$ncLoginStep$zh_Hant_TW.internal(_root);
	@override late final Translations$login$encLoginStep$zh_Hant_TW encLoginStep = Translations$login$encLoginStep$zh_Hant_TW.internal(_root);
}

// Path: profile
class Translations$profile$zh_Hant_TW extends Translations$profile$en {
	Translations$profile$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '我的個人檔案';
	@override String get logout => '登出';
	@override String quotaUsage({required Object used, required Object total, required Object percent}) => '您已使用 ${used}，共 ${total} (${percent}%)';
	@override String quotaUsageUncapped({required Object used}) => '您已使用 ${used}';
	@override String get connectedTo => '連線到';
	@override late final Translations$profile$quickLinks$zh_Hant_TW quickLinks = Translations$profile$quickLinks$zh_Hant_TW.internal(_root);
	@override String get faqTitle => '常見問題';
	@override List<dynamic> get faq => [
		Translations$profile$faq$0$zh_Hant_TW.internal(_root),
		Translations$profile$faq$1$zh_Hant_TW.internal(_root),
		Translations$profile$faq$2$zh_Hant_TW.internal(_root),
		Translations$profile$faq$3$zh_Hant_TW.internal(_root),
	];
}

// Path: appInfo
class Translations$appInfo$zh_Hant_TW extends Translations$appInfo$en {
	Translations$appInfo$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String licenseNotice({required Object buildYear}) => 'Saber  版權所有 © 2022-${buildYear}  Adil Hanney\n本程式不提供任何形式的保證。這是一款自由軟體，您可在特定條件下自由轉散發。';
	@override String get debug => 'DEBUG';
	@override String get sponsorButton => '點擊此處贊助我或購買更多儲存空間';
	@override String get licenseButton => '點擊此處檢視更多授權條款資訊';
	@override String get privacyPolicyButton => '點擊此處檢視隱私權政策';
}

// Path: update
class Translations$update$zh_Hant_TW extends Translations$update$en {
	Translations$update$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get updateAvailable => '可用更新';
	@override String get updateAvailableDescription => '新版本的應用程式已推出：';
	@override String get update => '更新';
	@override String get downloadNotAvailableYet => '您的平台尚無法下載。請稍後再回來檢視。';
}

// Path: editor
class Translations$editor$zh_Hant_TW extends Translations$editor$en {
	Translations$editor$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override late final Translations$editor$toolbar$zh_Hant_TW toolbar = Translations$editor$toolbar$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$pens$zh_Hant_TW pens = Translations$editor$pens$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$penOptions$zh_Hant_TW penOptions = Translations$editor$penOptions$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$colors$zh_Hant_TW colors = Translations$editor$colors$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$imageOptions$zh_Hant_TW imageOptions = Translations$editor$imageOptions$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$selectionBar$zh_Hant_TW selectionBar = Translations$editor$selectionBar$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$menu$zh_Hant_TW menu = Translations$editor$menu$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$photoPdfError$zh_Hant_TW photoPdfError = Translations$editor$photoPdfError$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$readOnlyBanner$zh_Hant_TW readOnlyBanner = Translations$editor$readOnlyBanner$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$versionTooNew$zh_Hant_TW versionTooNew = Translations$editor$versionTooNew$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$quill$zh_Hant_TW quill = Translations$editor$quill$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$hud$zh_Hant_TW hud = Translations$editor$hud$zh_Hant_TW.internal(_root);
	@override String get pages => '頁面';
	@override String get untitled => '無標題';
	@override String get needsToSaveBeforeExiting => '正在儲存您的變更⋯⋯完成後，您可以安全地結束編輯器';
}

// Path: evoru
class Translations$evoru$zh_Hant_TW extends Translations$evoru$en {
	Translations$evoru$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get basedOnSaber => '基於 Saber (GPLv3)';
	@override late final Translations$evoru$tutorial$zh_Hant_TW tutorial = Translations$evoru$tutorial$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$notebook$zh_Hant_TW notebook = Translations$evoru$notebook$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$trash$zh_Hant_TW trash = Translations$evoru$trash$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$drive$zh_Hant_TW drive = Translations$evoru$drive$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$settings$zh_Hant_TW settings = Translations$evoru$settings$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$patterns$zh_Hant_TW patterns = Translations$evoru$patterns$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$shapes$zh_Hant_TW shapes = Translations$evoru$shapes$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$editor$zh_Hant_TW editor = Translations$evoru$editor$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$whiteboard$zh_Hant_TW whiteboard = Translations$evoru$whiteboard$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$exportPdf$zh_Hant_TW exportPdf = Translations$evoru$exportPdf$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$cover$zh_Hant_TW cover = Translations$evoru$cover$zh_Hant_TW.internal(_root);
	@override late final Translations$evoru$penTuning$zh_Hant_TW penTuning = Translations$evoru$penTuning$zh_Hant_TW.internal(_root);
}

// Path: home.tabs
class Translations$home$tabs$zh_Hant_TW extends Translations$home$tabs$en {
	Translations$home$tabs$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get home => '首頁';
	@override String get browse => '全部筆記';
	@override String get whiteboard => '白板';
	@override String get trash => '垃圾桶';
	@override String get settings => '設定';
}

// Path: home.titles
class Translations$home$titles$zh_Hant_TW extends Translations$home$titles$en {
	Translations$home$titles$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get home => '最近筆記';
	@override String get browse => '瀏覽';
	@override String get whiteboard => '白板';
	@override String get settings => '設定';
}

// Path: home.tooltips
class Translations$home$tooltips$zh_Hant_TW extends Translations$home$tooltips$en {
	Translations$home$tooltips$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get newNote => '新增筆記';
	@override String get showUpdateDialog => '顯示更新對話框';
	@override String get exportNote => '匯出筆記';
}

// Path: home.create
class Translations$home$create$zh_Hant_TW extends Translations$home$create$en {
	Translations$home$create$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get newNote => '新增筆記';
	@override String get importNote => '匯入筆記';
}

// Path: home.newFolder
class Translations$home$newFolder$zh_Hant_TW extends Translations$home$newFolder$en {
	Translations$home$newFolder$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get newFolder => '新建資料夾';
	@override String get folderName => '資料夾名稱';
	@override String get create => '建立';
	@override String get folderNameEmpty => '資料夾名稱不可為空';
	@override String get folderNameContainsSlash => '資料夾名稱不能包含斜線';
	@override String get folderNameExists => '資料夾已經存在';
}

// Path: home.renameNote
class Translations$home$renameNote$zh_Hant_TW extends Translations$home$renameNote$en {
	Translations$home$renameNote$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get renameNote => '重新命名筆記';
	@override String get noteName => '筆記名稱';
	@override String get rename => '重新命名';
	@override String get noteNameEmpty => '筆記名稱不可為空';
	@override String get noteNameExists => '同名筆記已經存在';
	@override String get noteNameForbiddenCharacters => '筆記名稱包含禁止使用的字元';
	@override String get noteNameReserved => '筆記名稱為系統保留字';
}

// Path: home.moveNote
class Translations$home$moveNote$zh_Hant_TW extends Translations$home$moveNote$en {
	Translations$home$moveNote$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get moveNote => '移動筆記';
	@override String moveNotes({required Object n}) => '移動 ${n} 份筆記';
	@override String moveName({required Object f}) => '移動 ${f}';
	@override String get move => '移動';
	@override String renamedTo({required Object newName}) => '筆記將重新命名為 ${newName}';
	@override String get multipleRenamedTo => '以下筆記將被重新命名：';
	@override String numberRenamedTo({required Object n}) => '將重新命名 ${n} 份筆記以避免衝突';
}

// Path: home.deleteNoteDialog
class Translations$home$deleteNoteDialog$zh_Hant_TW extends Translations$home$deleteNoteDialog$en {
	Translations$home$deleteNoteDialog$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String deleteNotes({required Object n}) => '刪除 ${n} 份筆記';
	@override String deleteName({required Object f}) => '刪除 ${f}';
	@override String confirmDelete({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('zh'))(n,
		one: '永久刪除選定的筆記？',
		other: '永久刪除選定的筆記？',
	);
	@override String get delete => '刪除';
}

// Path: home.renameFolder
class Translations$home$renameFolder$zh_Hant_TW extends Translations$home$renameFolder$en {
	Translations$home$renameFolder$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get renameFolder => '重新命名資料夾';
	@override String get folderName => '資料夾名稱';
	@override String get rename => '重新命名';
	@override String get folderNameEmpty => '資烙夾名稱不能為空';
	@override String get folderNameContainsSlash => '資料夾名稱不能包含斜線';
	@override String get folderNameExists => '已存在同名的資料夾';
}

// Path: home.deleteFolder
class Translations$home$deleteFolder$zh_Hant_TW extends Translations$home$deleteFolder$en {
	Translations$home$deleteFolder$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get deleteFolder => '刪除資料夾';
	@override String deleteName({required Object f}) => '刪除 ${f}';
	@override String get delete => '刪除';
	@override String get alsoDeleteContents => '同時刪除該文件夾內的所有筆記';
}

// Path: home.sort
class Translations$home$sort$zh_Hant_TW extends Translations$home$sort$en {
	Translations$home$sort$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get sortBy => '排序方式';
	@override String get nameAToZ => '名稱 (A-Z)';
	@override String get nameZToA => '名稱 (Z-A)';
	@override String get lastModifiedNewToOld => '編輯時間（最新優先）';
	@override String get lastModifiedOldToNew => '編輯時間（最舊優先）';
}

// Path: home.layout
class Translations$home$layout$zh_Hant_TW extends Translations$home$layout$en {
	Translations$home$layout$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get layout => '版面配置';
	@override String get masonryGrid => '瀑布流排版';
	@override String get simpleGrid => '簡單網格';
}

// Path: sentry.consent
class Translations$sentry$consent$zh_Hant_TW extends Translations$sentry$consent$en {
	Translations$sentry$consent$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '協助改善 Saber？';
	@override late final Translations$sentry$consent$description$zh_Hant_TW description = Translations$sentry$consent$description$zh_Hant_TW.internal(_root);
	@override late final Translations$sentry$consent$answers$zh_Hant_TW answers = Translations$sentry$consent$answers$zh_Hant_TW.internal(_root);
}

// Path: settings.prefCategories
class Translations$settings$prefCategories$zh_Hant_TW extends Translations$settings$prefCategories$en {
	Translations$settings$prefCategories$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get general => '一般';
	@override String get writing => '書寫';
	@override String get editor => '編輯器';
	@override String get performance => '效能';
	@override String get advanced => '進階';
}

// Path: settings.prefLabels
class Translations$settings$prefLabels$zh_Hant_TW extends Translations$settings$prefLabels$en {
	Translations$settings$prefLabels$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get locale => '應用程式語言';
	@override String get appTheme => '應用程式主題';
	@override String get platform => '主題類型';
	@override String get layoutSize => '佈局大小';
	@override String get customAccentColor => '自訂主題色';
	@override String get hyperlegibleFont => 'Atkinson Hyperlegible 字型';
	@override String get shouldCheckForUpdates => '自動檢查 Evoru 更新';
	@override String get shouldAlwaysAlertForUpdates => '更快的更新';
	@override String get allowInsecureConnections => '允許不安全連線';
	@override String get editorToolbarAlignment => '編輯器工具列的對齊方式';
	@override String get editorToolbarShowInFullscreen => '在全螢幕模式中顯示編輯器工具列';
	@override String get editorAutoInvert => '在深色模式下使用反轉色筆記背景';
	@override String get preferGreyscale => '使用灰階顏色';
	@override String get maxImageSize => '最大圖片尺寸';
	@override String get autoClearWhiteboardOnExit => '自動清除白板';
	@override String get disableEraserAfterUse => '自動停用橡皮擦';
	@override String get hideFingerDrawingToggle => '隱藏手指繪圖切換開關';
	@override String get autoDisableFingerDrawingWhenStylusDetected => '自動停用手指繪圖';
	@override String get editorPromptRename => '提醒您重新命名新筆記';
	@override String get recentColorsDontSavePresets => '不要在最近的顏色中儲存預設顏色';
	@override String get recentColorsLength => '要儲存多少種最近的顏色';
	@override String get printPageIndicators => '列印頁碼';
	@override String get autosave => '自動儲存';
	@override String get shapeRecognitionDelay => '形狀辨識延遲';
	@override String get autoStraightenLines => '自動拉直線條';
	@override String get customDataDir => '自訂 Evoru 資料夾';
	@override String get sentry => '錯誤回報';
}

// Path: settings.prefDescriptions
class Translations$settings$prefDescriptions$zh_Hant_TW extends Translations$settings$prefDescriptions$en {
	Translations$settings$prefDescriptions$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get hyperlegibleFont => 'Atkinson Hyperlegible 字型為低視力讀者提高易讀性';
	@override String get allowInsecureConnections => '（不推薦）允許 Saber 連線到有自行簽署/不受信任憑證的伺服器';
	@override String get preferGreyscale => '用於電子紙螢幕';
	@override String get autoClearWhiteboardOnExit => '在您結束應用程式後清除白板';
	@override String get disableEraserAfterUse => '使用橡皮擦後自動切換回筆';
	@override String get maxImageSize => '大於此大小的圖片將被壓縮';
	@override late final Translations$settings$prefDescriptions$hideFingerDrawing$zh_Hant_TW hideFingerDrawing = Translations$settings$prefDescriptions$hideFingerDrawing$zh_Hant_TW.internal(_root);
	@override String get autoDisableFingerDrawingWhenStylusDetected => '偵測到觸控筆時自動停用手指繪圖';
	@override String get editorPromptRename => '您以後隨時可以重新命名筆記';
	@override String get printPageIndicators => '在匯出中顯示頁碼';
	@override String get autosave => '在短暫延遲後自動儲存，或永不儲存';
	@override String get shapeRecognitionDelay => '多久更新一次形狀預覽';
	@override String get autoStraightenLines => '不需要使用造型筆即可拉直線條';
	@override String get shouldAlwaysAlertForUpdates => '一旦有更新請告訴我';
	@override late final Translations$settings$prefDescriptions$sentry$zh_Hant_TW sentry = Translations$settings$prefDescriptions$sentry$zh_Hant_TW.internal(_root);
}

// Path: settings.themeModes
class Translations$settings$themeModes$zh_Hant_TW extends Translations$settings$themeModes$en {
	Translations$settings$themeModes$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get system => '系統';
	@override String get light => '淺色';
	@override String get dark => '深色';
}

// Path: settings.layoutSizes
class Translations$settings$layoutSizes$zh_Hant_TW extends Translations$settings$layoutSizes$en {
	Translations$settings$layoutSizes$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get auto => '自動';
	@override String get phone => '手機';
	@override String get tablet => '平板';
}

// Path: settings.accentColorPicker
class Translations$settings$accentColorPicker$zh_Hant_TW extends Translations$settings$accentColorPicker$en {
	Translations$settings$accentColorPicker$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get pickAColor => '選取顏色';
}

// Path: settings.reset
class Translations$settings$reset$zh_Hant_TW extends Translations$settings$reset$en {
	Translations$settings$reset$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '重設此設定？';
	@override String get button => '重設';
}

// Path: settings.customDataDir
class Translations$settings$customDataDir$zh_Hant_TW extends Translations$settings$customDataDir$en {
	Translations$settings$customDataDir$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get cancel => '取消';
	@override String get select => '選取';
	@override String get mustBeEmpty => '選取的資料夾必須是空的';
	@override String get mustBeDoneSyncing => '變更資料夾之前確保同步已完成';
	@override String get unsupported => '此功能目前僅適用於開發者，使用它可能會導致資料遺失。';
}

// Path: login.form
class Translations$login$form$zh_Hant_TW extends Translations$login$form$en {
	Translations$login$form$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override TextSpan agreeToPrivacyPolicy({required InlineSpanBuilder linkToPrivacyPolicy}) => TextSpan(children: [
		const TextSpan(text: '登入即表示您同意 '),
		linkToPrivacyPolicy('隱私權政策'),
		const TextSpan(text: '。'),
	]);
}

// Path: login.status
class Translations$login$status$zh_Hant_TW extends Translations$login$status$en {
	Translations$login$status$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get loggedOut => '已登出';
	@override String get tapToLogin => '點擊以使用 Nextcloud 登入';
	@override String hi({required Object u}) => '嗨，${u}!';
	@override String get almostDone => '即將同步，點擊即可完成登入';
	@override String get loggedIn => '已使用 Nextcloud 登入';
}

// Path: login.ncLoginStep
class Translations$login$ncLoginStep$zh_Hant_TW extends Translations$login$ncLoginStep$en {
	Translations$login$ncLoginStep$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get whereToStoreData => '選擇您要儲存資料的位置：';
	@override String get saberNcServer => 'Saber 的 Nextcloud 伺服器';
	@override String get otherNcServer => '其他 Nextcloud 伺服器';
	@override String get serverUrl => '伺服器網址';
	@override String get loginWithSaber => '使用 Saber 登入';
	@override String get loginWithNextcloud => '使用 Nextcloud 登入';
	@override late final Translations$login$ncLoginStep$loginFlow$zh_Hant_TW loginFlow = Translations$login$ncLoginStep$loginFlow$zh_Hant_TW.internal(_root);
}

// Path: login.encLoginStep
class Translations$login$encLoginStep$zh_Hant_TW extends Translations$login$encLoginStep$en {
	Translations$login$encLoginStep$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get enterEncPassword => '為了保護您的資料，請輸入您的加密密碼：';
	@override String get newToSaber => '第一次使用 Saber？只需輸入新的加密密碼即可。';
	@override String get encPassword => '加密密碼';
	@override String get encFaqTitle => '常見問題';
	@override String get wrongEncPassword => '使用提供的密碼解密失敗。請嘗試再次輸入。';
	@override String get connectionFailed => '連線伺服器時出現問題。請稍後再試。';
	@override List<dynamic> get encFaq => [
		Translations$login$encLoginStep$encFaq$0$zh_Hant_TW.internal(_root),
		Translations$login$encLoginStep$encFaq$1$zh_Hant_TW.internal(_root),
		Translations$login$encLoginStep$encFaq$2$zh_Hant_TW.internal(_root),
	];
}

// Path: profile.quickLinks
class Translations$profile$quickLinks$zh_Hant_TW extends Translations$profile$quickLinks$en {
	Translations$profile$quickLinks$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get serverHomepage => '伺服器首頁';
	@override String get deleteAccount => '刪除帳號';
}

// Path: profile.faq.0
class Translations$profile$faq$0$zh_Hant_TW extends Translations$profile$faq$0$en {
	Translations$profile$faq$0$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get q => '如果我登出了，我的筆記會不會不見？';
	@override String get a => '您的筆記將同時儲存在您的裝置與伺服器上。直到您重新登入，它們才會被同步到伺服器上。在登出前，請確保同步工作已經完成，這樣您就不會遺失任何資料（在主畫面上可以看到同步進度）。';
}

// Path: profile.faq.1
class Translations$profile$faq$1$zh_Hant_TW extends Translations$profile$faq$1$en {
	Translations$profile$faq$1$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get q => '如何變更我的 Nextcloud 密碼？';
	@override String get a => '進入您的伺服器網站並登入，然後進入「設定」→「安全」→「變更密碼」。更改密碼後，您必須登出並重新登入 Saber。';
}

// Path: profile.faq.2
class Translations$profile$faq$2$zh_Hant_TW extends Translations$profile$faq$2$en {
	Translations$profile$faq$2$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get q => '如何變更我的加密密碼？';
	@override String get a => '0. 確定同步處理已完成（請參閱主畫面上的同步處理進度）。\n1. 登出 Saber，在登出前確保同步已經完成，這樣您就不會丟失任何資料（在主畫面上可以看到同步進度）。\n2. 進入您的伺服器網站並登入，刪除「Saber」資料夾，這將從伺服器上刪除您所有的筆記。\n3. 重新登入 Saber，您可以在登入時選擇一個新的加密密碼。\n4. 也不要忘記在您的其他裝置上登出並重新登入 Saber。';
}

// Path: profile.faq.3
class Translations$profile$faq$3$zh_Hant_TW extends Translations$profile$faq$3$en {
	Translations$profile$faq$3$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get q => '如何刪除我的帳號？';
	@override String get a => '點選上面的「${_root.profile.quickLinks.deleteAccount}」按鈕，如果需要請登入。\n如果您使用的是官方 Saber 伺服器，您的帳戶將在一週的寬限期後被刪除，您可以在此期間用電子郵件聯絡我：adilhanney@disroot.org，以取消刪除。\n如果您使用的是第三方伺服器，則可能沒有刪除帳號的選項，您需要檢視伺服器的隱私權政策以了解更多資訊。';
}

// Path: editor.toolbar
class Translations$editor$toolbar$zh_Hant_TW extends Translations$editor$toolbar$en {
	Translations$editor$toolbar$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get toggleColors => '切換顏色 (Ctrl C)';
	@override String get select => '選取';
	@override String get toggleEraser => '切換橡皮擦 (Ctrl E)';
	@override String get photo => '影像';
	@override String get text => '文字';
	@override String get toggleFingerDrawing => '切換手指繪製 (Ctrl F)';
	@override String get undo => '復原';
	@override String get redo => '重做';
	@override String get export => '匯出 (Ctrl Shift S)';
	@override String get exportAs => '匯出為：';
	@override String get fullscreen => '切換全螢幕 (F11)';
}

// Path: editor.pens
class Translations$editor$pens$zh_Hant_TW extends Translations$editor$pens$en {
	Translations$editor$pens$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get fountainPen => '鋼筆';
	@override String get ballpointPen => '原子筆';
	@override String get highlighter => '螢光筆';
	@override String get pencil => '鉛筆';
	@override String get shapePen => '造型筆';
	@override String get laserPointer => '雷射筆';
}

// Path: editor.penOptions
class Translations$editor$penOptions$zh_Hant_TW extends Translations$editor$penOptions$en {
	Translations$editor$penOptions$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get size => '粗細';
}

// Path: editor.colors
class Translations$editor$colors$zh_Hant_TW extends Translations$editor$colors$en {
	Translations$editor$colors$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get colorPicker => '顏色選擇器';
	@override String customBrightnessHue({required Object b, required Object h}) => '自訂的 ${b} ${h}';
	@override String customHue({required Object h}) => '自訂的 ${h}';
	@override String get dark => '深色';
	@override String get light => '淺色';
	@override String get black => '黑色';
	@override String get darkGrey => '深灰色';
	@override String get grey => '灰色';
	@override String get lightGrey => '淺灰色';
	@override String get white => '白色';
	@override String get red => '紅色';
	@override String get green => '綠色';
	@override String get cyan => '青色';
	@override String get blue => '藍色';
	@override String get yellow => '黃色';
	@override String get purple => '紫色';
	@override String get pink => '粉紅色';
	@override String get orange => '橙色';
	@override String get pastelRed => '淡紅色';
	@override String get pastelOrange => '淡橙色';
	@override String get pastelYellow => '淡黃色';
	@override String get pastelGreen => '淡綠色';
	@override String get pastelCyan => '淡青色';
	@override String get pastelBlue => '淡藍色';
	@override String get pastelPurple => '淡紫色';
	@override String get pastelPink => '淡粉色';
}

// Path: editor.imageOptions
class Translations$editor$imageOptions$zh_Hant_TW extends Translations$editor$imageOptions$en {
	Translations$editor$imageOptions$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '影像選項';
	@override String get invertible => '反轉顏色';
	@override String get download => '下載';
	@override String get setAsBackground => '設為背景';
	@override String get removeAsBackground => '移除作為背景';
	@override String get delete => '刪除';
}

// Path: editor.selectionBar
class Translations$editor$selectionBar$zh_Hant_TW extends Translations$editor$selectionBar$en {
	Translations$editor$selectionBar$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get delete => '刪除';
	@override String get duplicate => '再製';
}

// Path: editor.menu
class Translations$editor$menu$zh_Hant_TW extends Translations$editor$menu$en {
	Translations$editor$menu$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String clearPage({required Object page, required Object totalPages}) => '清除頁面 ${page}/${totalPages}';
	@override String get clearAllPages => '清除所有頁面';
	@override String get insertPage => '插入以下頁面';
	@override String get duplicatePage => '再製頁面';
	@override String get deletePage => '刪除頁面';
	@override String get lineHeight => '行高';
	@override String get lineHeightDescription => '同時控制輸入筆記的文字大小';
	@override String get lineThickness => '線條粗細';
	@override String get lineThicknessDescription => '背景線條粗細';
	@override String get backgroundImageFit => '背景影像調整';
	@override String get backgroundPattern => '背景圖案';
	@override String get import => '匯入';
	@override String get watchServer => '監視伺服器的更新';
	@override String get watchServerReadOnly => '監視伺服器時無法進行編輯';
	@override late final Translations$editor$menu$boxFits$zh_Hant_TW boxFits = Translations$editor$menu$boxFits$zh_Hant_TW.internal(_root);
	@override late final Translations$editor$menu$bgPatterns$zh_Hant_TW bgPatterns = Translations$editor$menu$bgPatterns$zh_Hant_TW.internal(_root);
}

// Path: editor.photoPdfError
class Translations$editor$photoPdfError$zh_Hant_TW extends Translations$editor$photoPdfError$en {
	Translations$editor$photoPdfError$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '錯誤';
	@override String get message => '無法將 PDF 檔案作為圖片新增。請使用「${_root.editor.menu.import} > PDF」來執行此操作。';
}

// Path: editor.readOnlyBanner
class Translations$editor$readOnlyBanner$zh_Hant_TW extends Translations$editor$readOnlyBanner$en {
	Translations$editor$readOnlyBanner$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '唯讀模式';
	@override String get watchingServer => '目前正在監控伺服器上的更新，在此模式下已停用編輯功能。';
	@override String get corrupted => '無法載入筆記，檔案可能已損壞或仍在下載中。';
}

// Path: editor.versionTooNew
class Translations$editor$versionTooNew$zh_Hant_TW extends Translations$editor$versionTooNew$en {
	Translations$editor$versionTooNew$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '這篇筆記是使用較新版本的 Evoru 編輯的';
	@override String get subtitle => '編輯此筆記可能會導致某些資訊遺失。您要忽略並編輯它嗎？';
	@override String get allowEditing => '允許編輯';
}

// Path: editor.quill
class Translations$editor$quill$zh_Hant_TW extends Translations$editor$quill$en {
	Translations$editor$quill$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get typeSomething => '請在此輸入內容⋯⋯';
}

// Path: editor.hud
class Translations$editor$hud$zh_Hant_TW extends Translations$editor$hud$en {
	Translations$editor$hud$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get unlockZoom => '解鎖縮放';
	@override String get lockZoom => '鎖定縮放';
	@override String get unlockSingleFingerPan => '啟用單指平移';
	@override String get lockSingleFingerPan => '停用單指平移';
	@override String get unlockAxisAlignedPan => '解鎖水平或垂直平移';
	@override String get lockAxisAlignedPan => '鎖定水平或垂直平移';
}

// Path: evoru.tutorial
class Translations$evoru$tutorial$zh_Hant_TW extends Translations$evoru$tutorial$en {
	Translations$evoru$tutorial$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get skip => '略過';
	@override String get back => '返回';
	@override String get next => '下一步';
	@override String get viewTutorial => '查看教學';
	@override String get signIn => '登入';
	@override String get optional => '選用';
	@override String get step1Title => '快速手勢';
	@override String get step1Item1Title => '點按並滑動';
	@override String get step1Item1Body => '用手指點按並滑動，無需切換工具即可選取。';
	@override String get step1Item2Title => '劃掉以擦除';
	@override String get step1Item2Body => '在任意筆劃上劃一下，即可立即擦除。';
	@override String get step2Title => '智慧形狀';
	@override String get step2Item1Title => '保持不動';
	@override String get step2Item1Body => '在筆劃末尾停留片刻，即可將其變成完美的形狀。';
	@override String get step2Item2Title => '或使用自動形狀按鈕';
	@override String get step2Item2Body => '開啟工具列上的閃亮按鈕，抬筆時即可自動修正形狀。';
	@override String get step3Title => '依你的方式自訂';
	@override String get step3Body => 'Evoru 有許多個人化設定（手勢、工具、主題、介面等），可完全貼合你的書寫方式。';
	@override String get step4Title => '同步你的筆記';
	@override String get step4Body => '使用 Google 登入可在裝置間同步並備份你的筆記。完全選用。';
}

// Path: evoru.notebook
class Translations$evoru$notebook$zh_Hant_TW extends Translations$evoru$notebook$en {
	Translations$evoru$notebook$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get addNotebook => '+ 筆記本';
	@override String get addFolder => '+ 資料夾';
	@override String get newNotebookTitle => '新增筆記本';
	@override String get newNotebookHint => '筆記本名稱（例如：物理）';
	@override String get create => '建立';
}

// Path: evoru.trash
class Translations$evoru$trash$zh_Hant_TW extends Translations$evoru$trash$en {
	Translations$evoru$trash$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '垃圾桶';
	@override String titleWithCount({required Object n}) => '垃圾桶 (${n})';
	@override String get emptyAction => '清空垃圾桶';
	@override String get emptyTitle => '垃圾桶是空的';
	@override String get emptySubtitle => '已刪除的筆記將保留 30 天，之後便會永久移除。';
	@override String get emptyConfirmTitle => '清空垃圾桶';
	@override String get emptyConfirmBody => '本機垃圾桶中的所有筆記都將被永久刪除。此操作無法復原。';
	@override String get emptyConfirmButton => '清空';
	@override String get emptiedSnack => '已清空垃圾桶';
	@override String get deleteForeverTitle => '永久刪除';
	@override String deleteForeverBody({required Object name}) => '確定要永久刪除「${name}」嗎？此操作無法復原。';
	@override String get deleteForeverButton => '刪除';
	@override String deletedForeverSnack({required Object name}) => '已永久刪除「${name}」';
	@override String get restoreTooltip => '還原';
	@override String get deleteForeverTooltip => '永久刪除';
	@override String restoredSnack({required Object name}) => '已還原「${name}」';
	@override String folderPrefix({required Object folder}) => '資料夾：${folder}';
	@override String get rootFolderName => '首頁';
	@override String get expiresToday => '今天到期';
	@override String get daysLeftOne => '剩餘 1 天';
	@override String daysLeftMany({required Object n}) => '剩餘 ${n} 天';
	@override String get moveConfirmOne => '該筆記將移至垃圾桶，並可在 30 天內還原。';
	@override String moveConfirmMany({required Object n}) => '這 ${n} 則筆記將移至垃圾桶，並可在 30 天內還原。';
	@override String movedOneSnack({required Object name}) => '已將「${name}」移至垃圾桶';
	@override String movedManySnack({required Object n}) => '已將 ${n} 則筆記移至垃圾桶';
	@override String get undo => '復原';
}

// Path: evoru.drive
class Translations$evoru$drive$zh_Hant_TW extends Translations$evoru$drive$en {
	Translations$evoru$drive$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => 'Google Drive 備份';
	@override String get subtitle => 'Evoru_Backup 資料夾 • 增量 MD5';
	@override String get sessionExpiredBanner => '您的 Google 工作階段已過期。請輕觸「重新連線」以繼續備份。';
	@override String get statusExpired => '已過期';
	@override String get statusConnected => '已連線';
	@override String get signOutTooltip => '登出';
	@override String get reconnectButton => '使用 Google 重新連線';
	@override String get backupNowButton => '立即同步';
	@override String get restoreButton => '從 Drive 還原';
	@override String get signInDescription => '登入您的 Google 帳戶，即可自動備份您的筆記本且不會產生重複檔案。';
	@override String get signInButton => '使用 Google 登入';
	@override String get wifiOnlySwitch => '僅透過 Wi-Fi 備份';
	@override String get trashOnDeleteSwitch => '刪除時同時移至 Drive 垃圾桶';
	@override String get lastBackupNever => '上次備份：從未';
	@override String lastBackupAt({required Object date}) => '上次備份：${date}';
	@override String get msgMobileOnly => 'Google Drive 備份僅適用於 Android/iOS。';
	@override String get msgSigningIn => '正在使用 Google 登入...';
	@override String get msgConnectedFallback => '已連線至 Google Drive';
	@override String msgConnectedAs({required Object email}) => '已連線為 ${email}';
	@override String msgSignInError({required Object error}) => '登入錯誤：${error}';
	@override String get msgSigningOut => '正在登出...';
	@override String get msgSignedOut => '已登出';
	@override String get msgBackupInProgress => '目前已有備份正在進行中。';
	@override String get msgOperationInProgress => '目前已有操作正在進行中。';
	@override String get msgWaitingWifi => '正在等待 Wi-Fi 連線。';
	@override String get msgNoInternet => '沒有網際網路連線。';
	@override String get msgWifiOnlyEnabled => '已啟用「僅限 Wi-Fi」模式。請連線至 Wi-Fi。';
	@override String get msgPreparingBackup => '正在同步...';
	@override String get msgSessionExpiredRetry => 'Google 工作階段已過期。請重新登入。';
	@override String get msgSignInFirst => '請先使用 Google 登入。';
	@override String msgCheckingProgress({required Object current, required Object total}) => '正在檢查 ${current}/${total}...';
	@override String msgBackupSummary({required Object uploaded, required Object skipped}) => '已上傳 ${uploaded} 項，未變更 ${skipped} 項';
	@override String msgBackupSummaryErrors({required Object uploaded, required Object skipped, required Object failed}) => '已上傳 ${uploaded} 項，未變更 ${skipped} 項（${failed} 項失敗）';
	@override String get msgBackupConnectionError => '備份至 Drive 時發生連線錯誤。';
	@override String get msgSearchingBackup => '正在 Drive 中搜尋備份...';
	@override String msgRestoringProgress({required Object current, required Object total}) => '正在還原 ${current}/${total}...';
	@override String msgRestoreSummary({required Object downloaded, required Object skipped}) => '已還原 ${downloaded} 項，已是最新 ${skipped} 項';
	@override String msgRestoreSummaryErrors({required Object downloaded, required Object skipped, required Object failed}) => '已還原 ${downloaded} 項，已是最新 ${skipped} 項（${failed} 項失敗）';
	@override String get msgRestoreConnectionError => '從 Drive 還原時發生連線錯誤。';
}

// Path: evoru.settings
class Translations$evoru$settings$zh_Hant_TW extends Translations$evoru$settings$en {
	Translations$evoru$settings$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get pureDarkTitle => '純黑深色模式 (AMOLED)';
	@override String get pureDarkSubtitle => '在深色模式下使用純黑 (#000000) 背景';
	@override String get accentBlue => 'Evoru 藍';
	@override String get accentCyan => '青色';
	@override String get accentGold => '金色';
	@override String get toolsSection => 'Evoru 工具';
	@override String get shapeAssistantTitle => '圖形輔助';
	@override String get shapeAssistantSubtitle => '將按住的筆畫轉換為可編輯的圖形';
	@override String get microGesturesTitle => '快速手勢';
	@override String get microGesturesSubtitle => '在筆畫上塗抹或劃擦即可立即擦除';
	@override String get scribbleSensitivityTitle => '塗抹擦除靈敏度';
	@override String get scribbleSensitivitySensitive => '靈敏';
	@override String get scribbleSensitivityNormal => '正常';
	@override String get scribbleSensitivityStrict => '嚴格';
	@override String get stylusOnlyTitle => '開啟時僅限觸控筆模式';
	@override String get stylusOnlySubtitle => '開啟筆記時停用手指書寫（防手掌誤觸）';
	@override String get rememberLastPageTitle => '記住上次瀏覽頁面';
	@override String get rememberLastPageSubtitle => '自動返回每個筆記本上次瀏覽的頁面與捲動位置';
	@override String get openLastNoteTitle => '啟動時開啟上次的筆記本';
	@override String get openLastNoteSubtitle => '自動從上次離開的位置繼續';
	@override String get showTopSyncButtonTitle => '頂部同步按鈕';
	@override String get showTopSyncButtonSubtitle => '在頂部列顯示 Google Drive 快速同步按鈕';
	@override String get experimentalSection => '實驗性功能';
	@override String get experimentalPenTuningTitle => '筆跡微調（實驗性）';
	@override String get experimentalPenTuningSubtitle => '在畫筆選單中啟用自適應防抖、壓感靈敏度與筆鋒收尖';
	@override String get defaultTemplateTitle => '預設範本';
	@override String get defaultTemplateSubtitle => '新增筆記本的自動紙張底紋';
	@override String get patternNone => '空白';
	@override String get patternLined => '橫線';
	@override String get patternGrid => '方格';
	@override String get patternDots => '點陣';
	@override String get lineSpacingTitle => '行距';
	@override String get lineSpacingSubtitle => '新增筆記本的預設間距';
	@override String get customizeToolbarTitle => '自訂工具列';
	@override String get customizeToolbarSubtitle => '顯示或隱藏次要工具（鋼筆、螢光筆、橡皮擦、套索、復原／重做始終保持啟用）';
	@override String get toolPencil => '石墨鉛筆';
	@override String get toolLaser => '雷射筆';
	@override String get toolPhoto => '插入圖片';
	@override String get toolText => '文字';
	@override String get toolFullscreen => '全螢幕';
	@override String get paperColorTitle => '預設紙張顏色';
	@override String get paperColorSubtitle => '新增筆記本的背景色調';
	@override String get paperColorWhite => '白色';
	@override String get paperColorCream => '米白';
	@override String get paperColorWarmYellow => '淡黃便條紙';
	@override String get paperColorSoftGray => '柔和灰';
	@override String get paperColorIceBlue => '冰藍';
	@override String get patternIntensityTitle => '底紋線條對比度';
	@override String get patternIntensitySubtitle => '背景線條與圓點的可見度';
	@override String get intensitySoft => '柔和';
	@override String get intensityNormal => '正常';
	@override String get intensityBold => '清晰';
	@override String get lineThicknessTitle => '預設線條粗細';
	@override String get receiveBetaUpdatesTitle => '接收 Beta 版本（開發者）';
	@override String get receiveBetaUpdatesSubtitle => '允許在穩定版發布前下載預先發布的測試版';
	@override String get checkForUpdatesTitle => '檢查更新';
	@override String checkForUpdatesSubtitle({required Object version, required Object channel}) => '版本 v${version} • 頻道：${channel}';
	@override String get updateChannelStable => '穩定版';
	@override String get updateChannelBeta => 'Beta';
	@override String get checkingForUpdates => '正在檢查更新...';
	@override String upToDate({required Object version}) => '目前已是最新版本 (v${version})';
	@override String get updateCheckError => '無法檢查更新，請確認網路連線。';
	@override String get updateAvailableTitle => '有可用更新';
	@override String updateSizeLabel({required Object size}) => '大小：${size} MB';
	@override String get updateDownloadAndInstall => '下載並安裝';
	@override String get updateDownloading => '正在下載更新...';
	@override String updateDownloadProgress({required Object downloaded, required Object total, required Object percent}) => '${downloaded} / ${total} MB (${percent}%)';
	@override String get updateDownloadCancelled => '已取消下載';
	@override String updateDownloadError({required Object error}) => '下載失敗：${error}';
	@override String get updatePermissionNeeded => '請在 Android 設定中開啟「允許來自此來源的應用程式」，再點選安裝。';
	@override String get updateOpenSettings => '開啟設定';
	@override String get updateInstallNow => '安裝';
	@override String get updateCancel => '取消';
	@override String get updateClose => '關閉';
	@override String get updateLater => '稍後';
	@override String get notifyUpdatesTitle => '新版本更新通知';
	@override String get notifyUpdatesSubtitle => '在背景定期檢查並在有新版本時通知';
	@override String get updateMissingBetaApkWarning => '注意：此版本不包含 Beta APK。安裝穩定版將會移除「實驗性功能」區塊，直到重新安裝 Beta 版為止。';
	@override String get lenovoStylusButtonTitle => 'Lenovo Tab Pen Plus 按鍵';
	@override String get lenovoStylusButtonSubtitle => '長按啟用暫時橡皮擦，連按兩下啟用套索';
	@override String get fingerTapDragLassoTitle => '單指套索手勢：點一下 + 拖曳';
	@override String get fingerTapDragLassoSubtitle => '先點一下，接著單指點住並拖曳即可立即啟用套索';
	@override String get canonicalArrowMoldTitle => '自動箭頭範本';
	@override String get canonicalArrowMoldSubtitle => '連接箭桿和箭頭時，將頭部替換為標準對稱箭頭。關閉：保留所畫「<」的確切大小和角度';
	@override String get squareLineCapsTitle => '線條與圖形使用直角端點';
	@override String get squareLineCapsSubtitle => '在新繪製的線條、圖形與表格上使用俐落的 90° 方形端點與轉角';
	@override String get laserFadeTitle => '雷射停留時間';
	@override String get laserFadeSubtitle => '雷射線條在開始消失前停留多久';
	@override String get recolorPenAutoOpenColorBarTitle => '使用改色筆刷時自動開啟顏色列';
	@override String get recolorPenAutoOpenColorBarSubtitle => '關閉時僅啟用筆刷而不開啟調色盤，可透過顏色按鈕選擇顏色';
	@override String get whiteboardScreenConstantInkTitle => '無限白板自適應筆跡粗細';
	@override String get whiteboardScreenConstantInkSubtitle => '無論縮放倍率為何，讓新筆畫在畫面上保持一致的視覺粗細';
}

// Path: evoru.patterns
class Translations$evoru$patterns$zh_Hant_TW extends Translations$evoru$patterns$en {
	Translations$evoru$patterns$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get graph => '工程網格';
	@override String get isometric => '等距網格';
	@override String get twoColumns => '雙欄';
	@override String get checklist => '清單';
	@override String get planner => '每週計畫';
}

// Path: evoru.shapes
class Translations$evoru$shapes$zh_Hant_TW extends Translations$evoru$shapes$en {
	Translations$evoru$shapes$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get line => '直線';
	@override String get arrow => '箭頭';
	@override String get rectangle => '矩形';
	@override String get circle => '圓形';
	@override String get triangle => '三角形';
	@override String get rhombus => '菱形';
}

// Path: evoru.editor
class Translations$evoru$editor$zh_Hant_TW extends Translations$evoru$editor$en {
	Translations$evoru$editor$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get loadingNote => '正在載入筆記...';
	@override String get tableChip => '表格';
	@override String get insertTableTitle => '插入表格';
	@override String get rowsLabel => '列數：';
	@override String get columnsLabel => '欄數：';
	@override String get insertButton => '插入';
	@override String get eraserStroke => '整筆';
	@override String get eraserPrecise => '精確';
	@override String get resizeTooltip => '調整大小';
	@override String get hideToolbarTooltip => '隱藏工具列';
	@override String get showToolbarLabel => '工具';
	@override String get autoShapeOnLiftTooltip => '抬筆自動成形';
	@override String get recolorPenTooltip => '更改墨水顏色';
	@override String get recolorPenSize => '筆尖大小';
	@override String get selectModeLasso => '自由套索';
	@override String get selectModeRectangle => '矩形選取';
}

// Path: evoru.whiteboard
class Translations$evoru$whiteboard$zh_Hant_TW extends Translations$evoru$whiteboard$en {
	Translations$evoru$whiteboard$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get modeInfinite => '無限畫布';
	@override String get modeA4 => 'A4 紙張';
	@override String get resetCenterTooltip => '回到中心';
	@override String get clearBoardTitle => '清空白板';
	@override String get clearBoardConfirm => '確定要清除無限白板上的所有筆畫嗎？';
	@override String get clearBoardConfirmA4 => '確定要清除 A4 紙上的所有內容嗎？';
	@override String get clearBoardAction => '清空';
	@override String get saveAsNoteTitle => '另存為筆記';
	@override String get nothingToSave => '沒有可儲存的內容';
	@override String get noteNameLabel => '筆記名稱';
	@override String get clearAfterSave => '儲存後清空白板';
	@override String get saveAction => '儲存';
	@override String savedAsSnack({required Object name}) => '已儲存為「${name}」';
	@override String get defaultNotePrefix => '白板';
}

// Path: evoru.exportPdf
class Translations$evoru$exportPdf$zh_Hant_TW extends Translations$evoru$exportPdf$en {
	Translations$evoru$exportPdf$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '匯出為 PDF';
	@override String get titleImages => '匯出為圖片';
	@override String pageCount({required Object n}) => '此文件共有 ${n} 頁。';
	@override String get mergeAllInOnePdf => '將所有頁面合併為單一 PDF';
	@override String get mergeSelectedInOnePdf => '將所選頁面合併為單一 PDF';
	@override String get fileNameLabel => '檔案名稱';
	@override String get selectPagesHint => '點選要匯出的頁面：';
	@override String get pagesHint => '頁碼（例如：1, 3, 5-8）';
	@override String currentPageOnly({required Object n}) => '僅第 ${n} 頁';
	@override String get exportButton => '匯出';
}

// Path: evoru.cover
class Translations$evoru$cover$zh_Hant_TW extends Translations$evoru$cover$en {
	Translations$evoru$cover$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '自訂封面';
	@override String get colorLabel => '封面顏色：';
	@override String get pickPhoto => '選擇圖片';
	@override String get removePhoto => '移除圖片';
	@override String get closeButton => '關閉';
	@override String get notebookBadge => '筆記本';
}

// Path: evoru.penTuning
class Translations$evoru$penTuning$zh_Hant_TW extends Translations$evoru$penTuning$en {
	Translations$evoru$penTuning$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get title => '筆跡設定';
	@override String get stabilization => '防抖穩定';
	@override String get pressureSensitivity => '壓感靈敏度';
	@override String get taper => '筆鋒收尖';
	@override String get reset => '重設';
}

// Path: sentry.consent.description
class Translations$sentry$consent$description$zh_Hant_TW extends Translations$sentry$consent$description$en {
	Translations$sentry$consent$description$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get question => '您想自動回報意外錯誤嗎？這可以協助我更快地辨識與解決問題。';
	@override String get scope => '報告可能包含有關錯誤與您的裝置資訊。我已經盡一切努力過濾了個人資料，但有些可能仍會保留。';
	@override String get currentlyOff => '若您同意，則重新啟動應用程式後將啟用錯誤回報。';
	@override String get currentlyOn => '如果您撤銷同意，請重新啟動該應用程式以停用錯誤回報。';
	@override TextSpan learnMoreInPrivacyPolicy({required InlineSpanBuilder link}) => TextSpan(children: [
		const TextSpan(text: '在 '),
		link('privacy policy'),
		const TextSpan(text: ' 中取得更多資訊。'),
	]);
}

// Path: sentry.consent.answers
class Translations$sentry$consent$answers$zh_Hant_TW extends Translations$sentry$consent$answers$en {
	Translations$sentry$consent$answers$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get yes => '同意';
	@override String get no => '不同意';
	@override String get later => '稍後再說';
}

// Path: settings.prefDescriptions.hideFingerDrawing
class Translations$settings$prefDescriptions$hideFingerDrawing$zh_Hant_TW extends Translations$settings$prefDescriptions$hideFingerDrawing$en {
	Translations$settings$prefDescriptions$hideFingerDrawing$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get shown => '防止意外切換';
	@override String get fixedOn => '手指繪圖固定為啟用';
	@override String get fixedOff => '手指繪圖固定為停用';
}

// Path: settings.prefDescriptions.sentry
class Translations$settings$prefDescriptions$sentry$zh_Hant_TW extends Translations$settings$prefDescriptions$sentry$en {
	Translations$settings$prefDescriptions$sentry$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get active => '啟用';
	@override String get inactive => '停用';
	@override String get activeUntilRestart => '啟用直到您重新啟動應用程式';
	@override String get inactiveUntilRestart => '停用直到您重新啟動應用程式';
}

// Path: login.ncLoginStep.loginFlow
class Translations$login$ncLoginStep$loginFlow$zh_Hant_TW extends Translations$login$ncLoginStep$loginFlow$en {
	Translations$login$ncLoginStep$loginFlow$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get pleaseAuthorize => '請授權 Saber 存取您的 Nextcloud 帳號';
	@override String get followPrompts => '請依照 Nextcloud 介面的提示進行操作';
	@override String get browserDidntOpen => '登入頁面打不開？點擊這裡';
}

// Path: login.encLoginStep.encFaq.0
class Translations$login$encLoginStep$encFaq$0$zh_Hant_TW extends Translations$login$encLoginStep$encFaq$0$en {
	Translations$login$encLoginStep$encFaq$0$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get q => '什麼是加密密碼？為什麼要使用兩個密碼？';
	@override String get a => 'Nextcloud 密碼用於存取雲端。加密密碼會在資料到達雲端之前加密您的資料。\n即使有其他人存取您的 Nextcloud 帳號，您的筆記也將保持安全並使用單獨的密碼進行加密。這為您提供了第二層安全保護來保護您的資料。\n如果沒有加密密碼，任何人都無法存取伺服器上的筆記，但這也意味著如果您忘記加密密碼，您將無法存取您的資料。';
}

// Path: login.encLoginStep.encFaq.1
class Translations$login$encLoginStep$encFaq$1$zh_Hant_TW extends Translations$login$encLoginStep$encFaq$1$en {
	Translations$login$encLoginStep$encFaq$1$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get q => '我還沒設定加密密碼。該去哪裡取得呢？';
	@override String get a => '選擇一個新的加密密碼並在上方輸入。\nSaber 將自動根據該密碼產生您的加密金鑰。';
}

// Path: login.encLoginStep.encFaq.2
class Translations$login$encLoginStep$encFaq$2$zh_Hant_TW extends Translations$login$encLoginStep$encFaq$2$en {
	Translations$login$encLoginStep$encFaq$2$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get q => '我可以使用與 Nextcloud 帳號相同的密碼嗎？';
	@override String get a => '可以，但請記住如果伺服器管理員或其他人獲得了您的 Nextcloud 帳號的存取權限，他們將更容易存取您的筆記。';
}

// Path: editor.menu.boxFits
class Translations$editor$menu$boxFits$zh_Hant_TW extends Translations$editor$menu$boxFits$en {
	Translations$editor$menu$boxFits$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get fill => '拉伸';
	@override String get cover => '覆蓋';
	@override String get contain => '包含';
}

// Path: editor.menu.bgPatterns
class Translations$editor$menu$bgPatterns$zh_Hant_TW extends Translations$editor$menu$bgPatterns$en {
	Translations$editor$menu$bgPatterns$zh_Hant_TW.internal(TranslationsZhHantTw root) : this._root = root, super.internal(root);

	final TranslationsZhHantTw _root; // ignore: unused_field

	// Translations
	@override String get none => '空白';
	@override String get college => 'College-ruled';
	@override String get collegeRtl => 'College-ruled（反向）';
	@override String get lined => '橫線';
	@override String get grid => '網格';
	@override String get dots => '點';
	@override String get staffs => '五線譜';
	@override String get tablature => '指法譜';
	@override String get cornell => '康乃爾';
}
