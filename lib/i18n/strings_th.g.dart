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
class TranslationsTh extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsTh({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.th,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver);

	/// Metadata for the translations of <th>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	late final TranslationsTh _root = this; // ignore: unused_field

	@override 
	TranslationsTh $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsTh(meta: meta ?? this.$meta);

	// Translations
	@override late final _Translations$common$th common = _Translations$common$th._(_root);
	@override late final _Translations$home$th home = _Translations$home$th._(_root);
	@override late final _Translations$sentry$th sentry = _Translations$sentry$th._(_root);
	@override late final _Translations$settings$th settings = _Translations$settings$th._(_root);
	@override late final _Translations$logs$th logs = _Translations$logs$th._(_root);
	@override late final _Translations$login$th login = _Translations$login$th._(_root);
	@override late final _Translations$profile$th profile = _Translations$profile$th._(_root);
	@override late final _Translations$appInfo$th appInfo = _Translations$appInfo$th._(_root);
	@override late final _Translations$update$th update = _Translations$update$th._(_root);
	@override late final _Translations$editor$th editor = _Translations$editor$th._(_root);
	@override late final _Translations$evoru$th evoru = _Translations$evoru$th._(_root);
}

// Path: common
class _Translations$common$th extends Translations$common$en {
	_Translations$common$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get done => 'เสร็จ';
	@override String get continueBtn => 'ดำเนินการต่อ';
	@override String get cancel => 'ยกเลิก';
}

// Path: home
class _Translations$home$th extends Translations$home$en {
	_Translations$home$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override late final _Translations$home$tabs$th tabs = _Translations$home$tabs$th._(_root);
	@override late final _Translations$home$titles$th titles = _Translations$home$titles$th._(_root);
	@override late final _Translations$home$tooltips$th tooltips = _Translations$home$tooltips$th._(_root);
	@override late final _Translations$home$create$th create = _Translations$home$create$th._(_root);
	@override String get welcome => 'ยินดีต้อนรับสู่เซเบอร์';
	@override String get invalidFormat => 'ไฟล์ที่คุณเลือกไม่รองรับ โปรดเลือกไฟล์ประเภท sbn, sbn2, sba หรือ pdf แทน';
	@override String get noFiles => 'ไม่พบไฟล์';
	@override String get noPreviewAvailable => 'ไม่มีภาพตัวอย่าง';
	@override String get createNewNote => 'แตะปุ่ม + เพื่อสร้างบันทึกใหม่';
	@override String get backFolder => 'กลับไปยังโฟลเดอร์ก่อนหน้า';
	@override late final _Translations$home$newFolder$th newFolder = _Translations$home$newFolder$th._(_root);
	@override late final _Translations$home$renameNote$th renameNote = _Translations$home$renameNote$th._(_root);
	@override late final _Translations$home$moveNote$th moveNote = _Translations$home$moveNote$th._(_root);
	@override String get deleteNote => 'ลบบันทึก';
	@override late final _Translations$home$deleteNoteDialog$th deleteNoteDialog = _Translations$home$deleteNoteDialog$th._(_root);
	@override late final _Translations$home$renameFolder$th renameFolder = _Translations$home$renameFolder$th._(_root);
	@override late final _Translations$home$deleteFolder$th deleteFolder = _Translations$home$deleteFolder$th._(_root);
	@override late final _Translations$home$sort$th sort = _Translations$home$sort$th._(_root);
	@override late final _Translations$home$layout$th layout = _Translations$home$layout$th._(_root);
}

// Path: sentry
class _Translations$sentry$th extends Translations$sentry$en {
	_Translations$sentry$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override late final _Translations$sentry$consent$th consent = _Translations$sentry$consent$th._(_root);
}

// Path: settings
class _Translations$settings$th extends Translations$settings$en {
	_Translations$settings$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override late final _Translations$settings$prefCategories$th prefCategories = _Translations$settings$prefCategories$th._(_root);
	@override late final _Translations$settings$prefLabels$th prefLabels = _Translations$settings$prefLabels$th._(_root);
	@override late final _Translations$settings$prefDescriptions$th prefDescriptions = _Translations$settings$prefDescriptions$th._(_root);
	@override late final _Translations$settings$themeModes$th themeModes = _Translations$settings$themeModes$th._(_root);
	@override late final _Translations$settings$layoutSizes$th layoutSizes = _Translations$settings$layoutSizes$th._(_root);
	@override late final _Translations$settings$accentColorPicker$th accentColorPicker = _Translations$settings$accentColorPicker$th._(_root);
	@override String get systemLanguage => 'อัตโนมัติ';
	@override List<String> get axisDirections => [
		'บน',
		'ขวา',
		'ล่าง',
		'ซ้าย',
	];
	@override late final _Translations$settings$reset$th reset = _Translations$settings$reset$th._(_root);
	@override String get resyncEverything => 'ซิงค์ทุกอย่างใหม่';
	@override String get openDataDir => 'เปิดโฟลเดอร์ Evoru';
	@override late final _Translations$settings$customDataDir$th customDataDir = _Translations$settings$customDataDir$th._(_root);
	@override String get autosaveDisabled => 'เคย';
	@override String get shapeRecognitionDisabled => 'เคย';
}

// Path: logs
class _Translations$logs$th extends Translations$logs$en {
	_Translations$logs$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get logs => 'บันทึก';
	@override String get viewLogs => 'ดูบันทึก';
	@override String get debuggingInfo => 'ไฟล์บันทึกข้อมูลมีข้อมูลที่เป็นประโยชน์สำหรับการแก้ไขข้อผิดพลาดและพัฒนา';
	@override String get noLogs => 'ไม่มีบันทึกข้อมูลใดๆ ที่นี่!';
	@override String get useTheApp => 'บันทึกการใช้งานแอปจะปรากฏที่นี่ขณะที่คุณใช้งาน';
}

// Path: login
class _Translations$login$th extends Translations$login$en {
	_Translations$login$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'เข้าสู่ระบบ';
	@override late final _Translations$login$form$th form = _Translations$login$form$th._(_root);
	@override TextSpan signup({required InlineSpanBuilder linkToSignup}) => TextSpan(children: [
		const TextSpan(text: 'ยังไม่มีบัญชีใช่ไหม? '),
		linkToSignup('สมัครตอนนี้'),
		const TextSpan(text: '!'),
	]);
	@override TextSpan notYou({required InlineSpanBuilder undoLogin}) => TextSpan(children: [
		const TextSpan(text: 'ไม่ใช่คุณใช่ไหม? '),
		undoLogin('เลือกบัญชีอื่น'),
	]);
	@override late final _Translations$login$status$th status = _Translations$login$status$th._(_root);
	@override late final _Translations$login$ncLoginStep$th ncLoginStep = _Translations$login$ncLoginStep$th._(_root);
	@override late final _Translations$login$encLoginStep$th encLoginStep = _Translations$login$encLoginStep$th._(_root);
}

// Path: profile
class _Translations$profile$th extends Translations$profile$en {
	_Translations$profile$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'โปรไฟล์ของฉัน';
	@override String get logout => 'ออกจากระบบ';
	@override String quotaUsage({required Object used, required Object total, required Object percent}) => 'คุณกำลังใช้ ${used} จาก ${total} (${percent}%)';
	@override String get connectedTo => 'เชื่อมต่อไปยัง';
	@override late final _Translations$profile$quickLinks$th quickLinks = _Translations$profile$quickLinks$th._(_root);
	@override String get faqTitle => 'คำถามที่พบบ่อย';
	@override List<dynamic> get faq => [
		_Translations$profile$faq$0$th._(_root),
		_Translations$profile$faq$1$th._(_root),
		_Translations$profile$faq$2$th._(_root),
		_Translations$profile$faq$3$th._(_root),
	];
	@override String quotaUsageUncapped({required Object used}) => 'คุณกำลังใช้ ${used}';
}

// Path: appInfo
class _Translations$appInfo$th extends Translations$appInfo$en {
	_Translations$appInfo$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String licenseNotice({required Object buildYear}) => 'สงวนลิขสิทธิ์ Saber © 2022-${buildYear} Adil Hanney\nโปรแกรมนี้ไม่มีการรับประกันใดๆ ทั้งสิ้น นี่คือซอฟต์แวร์ฟรี และคุณสามารถแจกจ่ายต่อได้ภายใต้เงื่อนไขบางประการ';
	@override String get debug => 'แก้ไขข้อผิดพลาด';
	@override String get sponsorButton => 'คลิกที่นี่เพื่อสนับสนุนฉัน หรือซื้อพื้นที่จัดเก็บเพิ่มเติม';
	@override String get licenseButton => 'คลิกที่นี่เพื่อดูข้อมูลใบอนุญาตเพิ่มเติม';
	@override String get privacyPolicyButton => 'แตะที่นี่เพื่อดูนโยบายความเป็นส่วนตัว';
}

// Path: update
class _Translations$update$th extends Translations$update$en {
	_Translations$update$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get updateAvailable => 'มีอัปเดตแล้ว';
	@override String get updateAvailableDescription => 'แอปเวอร์ชันใหม่พร้อมใช้งานแล้ว:';
	@override String get update => 'อัปเดต';
	@override String get downloadNotAvailableYet => 'ไฟล์ดาวน์โหลดยังไม่พร้อมให้บริการสำหรับแพลตฟอร์มของคุณ โปรดตรวจสอบอีกครั้งในภายหลัง';
}

// Path: editor
class _Translations$editor$th extends Translations$editor$en {
	_Translations$editor$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override late final _Translations$editor$toolbar$th toolbar = _Translations$editor$toolbar$th._(_root);
	@override late final _Translations$editor$pens$th pens = _Translations$editor$pens$th._(_root);
	@override late final _Translations$editor$penOptions$th penOptions = _Translations$editor$penOptions$th._(_root);
	@override late final _Translations$editor$colors$th colors = _Translations$editor$colors$th._(_root);
	@override late final _Translations$editor$imageOptions$th imageOptions = _Translations$editor$imageOptions$th._(_root);
	@override late final _Translations$editor$selectionBar$th selectionBar = _Translations$editor$selectionBar$th._(_root);
	@override late final _Translations$editor$menu$th menu = _Translations$editor$menu$th._(_root);
	@override late final _Translations$editor$photoPdfError$th photoPdfError = _Translations$editor$photoPdfError$th._(_root);
	@override late final _Translations$editor$readOnlyBanner$th readOnlyBanner = _Translations$editor$readOnlyBanner$th._(_root);
	@override late final _Translations$editor$versionTooNew$th versionTooNew = _Translations$editor$versionTooNew$th._(_root);
	@override late final _Translations$editor$quill$th quill = _Translations$editor$quill$th._(_root);
	@override late final _Translations$editor$hud$th hud = _Translations$editor$hud$th._(_root);
	@override String get pages => 'หน้า';
	@override String get untitled => 'ไม่มีชื่อ';
	@override String get needsToSaveBeforeExiting => 'กำลังบันทึกการเปลี่ยนแปลง… คุณสามารถออกจากโปรแกรมแก้ไขได้อย่างปลอดภัยเมื่อเสร็จสิ้น';
}

// Path: evoru
class _Translations$evoru$th extends Translations$evoru$en {
	_Translations$evoru$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get basedOnSaber => 'พัฒนาต่อยอดจาก Saber (GPLv3)';
	@override late final _Translations$evoru$tutorial$th tutorial = _Translations$evoru$tutorial$th._(_root);
	@override late final _Translations$evoru$notebook$th notebook = _Translations$evoru$notebook$th._(_root);
	@override late final _Translations$evoru$trash$th trash = _Translations$evoru$trash$th._(_root);
	@override late final _Translations$evoru$drive$th drive = _Translations$evoru$drive$th._(_root);
	@override late final _Translations$evoru$settings$th settings = _Translations$evoru$settings$th._(_root);
	@override late final _Translations$evoru$patterns$th patterns = _Translations$evoru$patterns$th._(_root);
	@override late final _Translations$evoru$shapes$th shapes = _Translations$evoru$shapes$th._(_root);
	@override late final _Translations$evoru$editor$th editor = _Translations$evoru$editor$th._(_root);
	@override late final _Translations$evoru$whiteboard$th whiteboard = _Translations$evoru$whiteboard$th._(_root);
	@override late final _Translations$evoru$exportPdf$th exportPdf = _Translations$evoru$exportPdf$th._(_root);
	@override late final _Translations$evoru$cover$th cover = _Translations$evoru$cover$th._(_root);
	@override late final _Translations$evoru$penTuning$th penTuning = _Translations$evoru$penTuning$th._(_root);
}

// Path: home.tabs
class _Translations$home$tabs$th extends Translations$home$tabs$en {
	_Translations$home$tabs$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get home => 'หน้าแรก';
	@override String get browse => 'เรียกดู';
	@override String get whiteboard => 'ไวท์บอร์ด';
	@override String get trash => 'ถังขยะ';
	@override String get settings => 'ตั้งค่า';
}

// Path: home.titles
class _Translations$home$titles$th extends Translations$home$titles$en {
	_Translations$home$titles$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get home => 'บันทึกล่าสุด';
	@override String get browse => 'เรียกดู';
	@override String get whiteboard => 'ไวท์บอร์ด';
	@override String get settings => 'ตั้งค่า';
}

// Path: home.tooltips
class _Translations$home$tooltips$th extends Translations$home$tooltips$en {
	_Translations$home$tooltips$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'บันทึกใหม่';
	@override String get showUpdateDialog => 'แสดงหน้าต่างอัปเดต';
	@override String get exportNote => 'หมายเหตุส่งออก';
}

// Path: home.create
class _Translations$home$create$th extends Translations$home$create$en {
	_Translations$home$create$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get newNote => 'บันทึกใหม่';
	@override String get importNote => 'นำเข้าบันทึก';
}

// Path: home.newFolder
class _Translations$home$newFolder$th extends Translations$home$newFolder$en {
	_Translations$home$newFolder$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get newFolder => 'โฟลเดอร์ใหม่';
	@override String get folderName => 'ชื่อโฟลเดอร์';
	@override String get create => 'สร้าง';
	@override String get folderNameEmpty => 'ชื่อโฟลเดอร์ต้องไม่ว่างเปล่า';
	@override String get folderNameContainsSlash => 'ชื่อโฟลเดอร์ต้องไม่มีเครื่องหมายทับ (/)';
	@override String get folderNameExists => 'โฟลเดอร์มีอยู่แล้ว';
}

// Path: home.renameNote
class _Translations$home$renameNote$th extends Translations$home$renameNote$en {
	_Translations$home$renameNote$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get renameNote => 'เปลี่ยนชื่อบันทึก';
	@override String get noteName => 'ชื่อบันทึก';
	@override String get rename => 'เปลี่ยนชื่อ';
	@override String get noteNameEmpty => 'ชื่อหมายเหตุต้องไม่ว่างเปล่า';
	@override String get noteNameExists => 'มีบันทึกชื่อนี้อยู่แล้ว';
	@override String get noteNameForbiddenCharacters => 'ชื่อบันทึกมีอักขระต้องห้าม';
	@override String get noteNameReserved => 'ชื่อถูกสงวนไว้';
}

// Path: home.moveNote
class _Translations$home$moveNote$th extends Translations$home$moveNote$en {
	_Translations$home$moveNote$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get moveNote => 'ย้ายบันทึก';
	@override String moveNotes({required Object n}) => 'ย้ายบันทึก ${n}';
	@override String moveName({required Object f}) => 'ย้าย ${f}';
	@override String get move => 'ย้าย';
	@override String renamedTo({required Object newName}) => 'บันทึกจะถูกเปลี่ยนชื่อเป็น ${newName}';
	@override String get multipleRenamedTo => 'บันทึกต่อไปนี้จะถูกเปลี่ยนชื่อ:';
	@override String numberRenamedTo({required Object n}) => 'มีการเปลี่ยนชื่อเอกสารจำนวน ${n} เพื่อหลีกเลี่ยงความขัดแย้ง';
}

// Path: home.deleteNoteDialog
class _Translations$home$deleteNoteDialog$th extends Translations$home$deleteNoteDialog$en {
	_Translations$home$deleteNoteDialog$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String confirmDelete({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('th'))(n,
		one: 'ลบโน้ตที่เลือกอย่างถาวร?',
		other: 'ลบโน้ตที่เลือกอย่างถาวร?',
	);
	@override String deleteNotes({required Object n}) => 'ลบโน้ต ${n}';
	@override String deleteName({required Object f}) => 'Xóa ${f}';
	@override String get delete => 'ลบ';
}

// Path: home.renameFolder
class _Translations$home$renameFolder$th extends Translations$home$renameFolder$en {
	_Translations$home$renameFolder$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get renameFolder => 'เปลี่ยนชื่อโฟลเดอร์';
	@override String get folderName => 'ชื่อโฟลเดอร์';
	@override String get rename => 'เปลี่ยนชื่อ';
	@override String get folderNameEmpty => 'ชื่อโฟลเดอร์ต้องไม่ว่างเปล่า';
	@override String get folderNameContainsSlash => 'ชื่อโฟลเดอร์ต้องไม่มีเครื่องหมายทับ (/)';
	@override String get folderNameExists => 'มีโฟลเดอร์ชื่อนี้อยู่แล้ว';
}

// Path: home.deleteFolder
class _Translations$home$deleteFolder$th extends Translations$home$deleteFolder$en {
	_Translations$home$deleteFolder$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get deleteFolder => 'ลบโฟลเดอร์';
	@override String deleteName({required Object f}) => 'ลบ ${f}';
	@override String get delete => 'ลบ';
	@override String get alsoDeleteContents => 'ลบบันทึกทั้งหมดที่อยู่ในโฟลเดอร์นี้ด้วย';
}

// Path: home.sort
class _Translations$home$sort$th extends Translations$home$sort$en {
	_Translations$home$sort$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get sortBy => 'เรียงตาม';
	@override String get nameAToZ => 'ชื่อ (ก-ฮ)';
	@override String get nameZToA => 'ชื่อ (ก-ฮ)';
	@override String get lastModifiedNewToOld => 'แก้ไข (ใหม่สุดก่อน)';
	@override String get lastModifiedOldToNew => 'แก้ไข (เก่าสุดก่อน)';
}

// Path: home.layout
class _Translations$home$layout$th extends Translations$home$layout$en {
	_Translations$home$layout$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get layout => 'เลย์เอาต์';
	@override String get masonryGrid => 'ตารางแบบก่ออิฐ';
	@override String get simpleGrid => 'ตารางง่ายๆ';
}

// Path: sentry.consent
class _Translations$sentry$consent$th extends Translations$sentry$consent$en {
	_Translations$sentry$consent$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'ช่วยปรับปรุง Saber ได้ไหม?';
	@override late final _Translations$sentry$consent$description$th description = _Translations$sentry$consent$description$th._(_root);
	@override late final _Translations$sentry$consent$answers$th answers = _Translations$sentry$consent$answers$th._(_root);
}

// Path: settings.prefCategories
class _Translations$settings$prefCategories$th extends Translations$settings$prefCategories$en {
	_Translations$settings$prefCategories$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get general => 'ทั่วไป';
	@override String get writing => 'กำลังเขียน';
	@override String get editor => 'ผู้เรียบเรียง';
	@override String get performance => 'ประสิทธิภาพ';
	@override String get advanced => 'ขั้นสูง';
}

// Path: settings.prefLabels
class _Translations$settings$prefLabels$th extends Translations$settings$prefLabels$en {
	_Translations$settings$prefLabels$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get locale => 'ภาษา';
	@override String get appTheme => 'ธีมแอป';
	@override String get platform => 'ประเภทธีม';
	@override String get layoutSize => 'ประเภทเค้าโครง';
	@override String get customAccentColor => 'กำหนดสีเน้นเอง';
	@override String get hyperlegibleFont => 'แบบอักษร Atkinson Hyperlegible';
	@override String get shouldCheckForUpdates => 'ตรวจสอบอัปเดต Evoru';
	@override String get shouldAlwaysAlertForUpdates => 'อัปเดตเร็วขึ้น';
	@override String get allowInsecureConnections => 'อนุญาตเชื่อมต่อที่ไม่ปลอดภัย';
	@override String get editorToolbarAlignment => 'ตำแหน่งแถบเครื่องมือ';
	@override String get editorToolbarShowInFullscreen => 'แสดงแถบเครื่องมือในโหมดเต็มหน้าจอ';
	@override String get editorAutoInvert => 'กลับด้านโน้ตในโหมดมืด';
	@override String get preferGreyscale => 'ชอบสีเทามากกว่า';
	@override String get maxImageSize => 'ขนาดภาพสูงสุด';
	@override String get autoClearWhiteboardOnExit => 'ล้างกระดานไวท์บอร์ดอัตโนมัติ';
	@override String get disableEraserAfterUse => 'ปิดใช้งานยางลบโดยอัตโนมัติ';
	@override String get hideFingerDrawingToggle => 'ซ่อนตัวเลือกวาดด้วยนิ้ว';
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'ปิดใช้งานวาดด้วยนิ้วโดยอัตโนมัติ';
	@override String get editorPromptRename => 'แจ้งเตือนให้คุณเปลี่ยนชื่อบันทึกใหม่';
	@override String get recentColorsDontSavePresets => 'อย่าบันทึกสีที่ตั้งไว้ล่วงหน้าในสีที่ใช้ล่าสุด';
	@override String get recentColorsLength => 'จัดเก็บสีใหม่ล่าสุดกี่สี';
	@override String get printPageIndicators => 'ตัวชี้การพิมพ์';
	@override String get autosave => 'บันทึกอัตโนมัติ';
	@override String get shapeRecognitionDelay => 'ล่าช้าในการจดจำรูปร่าง';
	@override String get autoStraightenLines => 'ปรับเส้นให้ตรงอัตโนมัติ';
	@override String get customDataDir => 'กำหนดโฟลเดอร์เอง';
	@override String get sentry => 'รายงานข้อผิดพลาด';
}

// Path: settings.prefDescriptions
class _Translations$settings$prefDescriptions$th extends Translations$settings$prefDescriptions$en {
	_Translations$settings$prefDescriptions$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get hyperlegibleFont => 'เพิ่มความชัดเจนในการอ่านสำหรับผู้ใช้ที่มีสายตาเลือนราง';
	@override String get allowInsecureConnections => '(ไม่แนะนำ) อนุญาตให้ Saber เชื่อมต่อกับเซิร์ฟเวอร์ที่มีใบรับรองด้วยตนเอง/ไม่น่าเชื่อถือ';
	@override String get preferGreyscale => 'สำหรับแสดงผลอี-อิงค์';
	@override String get autoClearWhiteboardOnExit => 'ล้างกระดานไวท์บอร์ดหลังจากที่คุณออกจากแอป';
	@override String get disableEraserAfterUse => 'สลับกลับไปใช้ปากกาโดยอัตโนมัติหลังจากใช้ยางลบเสร็จ';
	@override String get maxImageSize => 'บีบอัดรูปภาพขนาดใหญ่';
	@override late final _Translations$settings$prefDescriptions$hideFingerDrawing$th hideFingerDrawing = _Translations$settings$prefDescriptions$hideFingerDrawing$th._(_root);
	@override String get autoDisableFingerDrawingWhenStylusDetected => 'ปิดการใช้งานวาดด้วยนิ้วเมื่อตรวจพบสไตลัส';
	@override String get editorPromptRename => 'คุณสามารถเปลี่ยนชื่อบันทึกได้ในภายหลังเสมอ';
	@override String get printPageIndicators => 'แสดงตัวชี้หน้าในไฟล์ส่งออก';
	@override String get autosave => 'บันทึกอัตโนมัติหลังจากหน่วงเวลาเล็กน้อย หรือไม่บันทึกเลยก็ได้';
	@override String get shapeRecognitionDelay => 'อัปเดตตัวอย่างรูปร่างบ่อยแค่ไหน';
	@override String get autoStraightenLines => 'ยืดเส้นยาวให้ตรงโดยไม่ต้องใช้ปากกาเขียนรูปทรง';
	@override String get shouldAlwaysAlertForUpdates => 'แจ้งข้อมูลอัปเดตให้ฉันทราบทันทีที่มีข้อมูลเพิ่มเติม';
	@override late final _Translations$settings$prefDescriptions$sentry$th sentry = _Translations$settings$prefDescriptions$sentry$th._(_root);
}

// Path: settings.themeModes
class _Translations$settings$themeModes$th extends Translations$settings$themeModes$en {
	_Translations$settings$themeModes$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get system => 'ระบบ';
	@override String get light => 'สว่าง';
	@override String get dark => 'มืด';
}

// Path: settings.layoutSizes
class _Translations$settings$layoutSizes$th extends Translations$settings$layoutSizes$en {
	_Translations$settings$layoutSizes$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get auto => 'อัตโนมัติ';
	@override String get phone => 'โทรศัพท์';
	@override String get tablet => 'แท็บเล็ต';
}

// Path: settings.accentColorPicker
class _Translations$settings$accentColorPicker$th extends Translations$settings$accentColorPicker$en {
	_Translations$settings$accentColorPicker$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get pickAColor => 'เลือกสี';
}

// Path: settings.reset
class _Translations$settings$reset$th extends Translations$settings$reset$en {
	_Translations$settings$reset$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'รีเซ็ตตั้งค่านี้หรือไม่?';
	@override String get button => 'รีเซ็ต';
}

// Path: settings.customDataDir
class _Translations$settings$customDataDir$th extends Translations$settings$customDataDir$en {
	_Translations$settings$customDataDir$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get cancel => 'ยกเลิก';
	@override String get select => 'เลือก';
	@override String get mustBeEmpty => 'โฟลเดอร์ที่เลือกต้องว่างเปล่า';
	@override String get mustBeDoneSyncing => 'ตรวจสอบให้แน่ใจว่าซิงค์เสร็จสมบูรณ์ก่อนที่จะเปลี่ยนโฟลเดอร์';
	@override String get unsupported => 'ฟีเจอร์นี้ใช้งานได้เฉพาะนักพัฒนาเท่านั้น การใช้งานอาจทำให้ข้อมูลสูญหายได้';
}

// Path: login.form
class _Translations$login$form$th extends Translations$login$form$en {
	_Translations$login$form$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override TextSpan agreeToPrivacyPolicy({required InlineSpanBuilder linkToPrivacyPolicy}) => TextSpan(children: [
		const TextSpan(text: 'เมื่อเข้าสู่ระบบ คุณยอมรับ '),
		linkToPrivacyPolicy('ข้อตกลงและเงื่อนไขของนโยบายความเป็นส่วนตัว '),
		const TextSpan(text: '.'),
	]);
}

// Path: login.status
class _Translations$login$status$th extends Translations$login$status$en {
	_Translations$login$status$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get loggedOut => 'ออกจากระบบแล้ว';
	@override String get tapToLogin => 'แตะเพื่อเข้าสู่ระบบด้วย Nextcloud';
	@override String hi({required Object u}) => 'สวัสดี ${u}!';
	@override String get almostDone => 'พร้อมสำหรับการซิงค์แล้ว แตะเพื่อเข้าสู่ระบบให้เสร็จสมบูรณ์';
	@override String get loggedIn => 'เข้าสู่ระบบด้วย Nextcloud';
}

// Path: login.ncLoginStep
class _Translations$login$ncLoginStep$th extends Translations$login$ncLoginStep$en {
	_Translations$login$ncLoginStep$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get whereToStoreData => 'เลือกตำแหน่งที่ต้องการจัดเก็บข้อมูล:';
	@override String get saberNcServer => 'เซิร์ฟเวอร์ Nextcloud ของ Saber';
	@override String get otherNcServer => 'เซิร์ฟเวอร์ Nextcloud อื่นๆ';
	@override String get serverUrl => 'URL เซิร์ฟเวอร์';
	@override String get loginWithSaber => 'เข้าสู่ระบบด้วย Saber';
	@override String get loginWithNextcloud => 'เข้าสู่ระบบด้วย Nextcloud';
	@override late final _Translations$login$ncLoginStep$loginFlow$th loginFlow = _Translations$login$ncLoginStep$loginFlow$th._(_root);
}

// Path: login.encLoginStep
class _Translations$login$encLoginStep$th extends Translations$login$encLoginStep$en {
	_Translations$login$encLoginStep$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get enterEncPassword => 'เพื่อปกป้องข้อมูลของคุณ โปรดป้อนรหัสผ่านเข้ารหัสของคุณ:';
	@override String get newToSaber => 'เพิ่งเคยใช้ Saber ใช่ไหม? เพียงแค่ป้อนรหัสผ่านเข้ารหัสใหม่';
	@override String get encPassword => 'เข้ารหัส รหัสผ่าน';
	@override String get encFaqTitle => 'คำถามที่พบบ่อย';
	@override String get wrongEncPassword => 'ถอดรหัสล้มเหลวด้วยรหัสผ่านที่ให้มา โปรดลองป้อนรหัสผ่านอีกครั้ง';
	@override String get connectionFailed => 'เกิดข้อผิดพลาดเชื่อมต่อกับเซิร์ฟเวอร์ โปรดลองใหม่อีกครั้งในภายหลัง';
	@override List<dynamic> get encFaq => [
		_Translations$login$encLoginStep$encFaq$0$th._(_root),
		_Translations$login$encLoginStep$encFaq$1$th._(_root),
		_Translations$login$encLoginStep$encFaq$2$th._(_root),
	];
}

// Path: profile.quickLinks
class _Translations$profile$quickLinks$th extends Translations$profile$quickLinks$en {
	_Translations$profile$quickLinks$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get serverHomepage => 'หน้าแรกของเซิร์ฟเวอร์';
	@override String get deleteAccount => 'ลบบัญชี';
}

// Path: profile.faq.0
class _Translations$profile$faq$0$th extends Translations$profile$faq$0$en {
	_Translations$profile$faq$0$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get q => 'ถ้าฉันออกจากระบบ ฉันจะเสียบันทึกของฉันไปไหม?';
	@override String get a => 'ไม่ ข้อมูลของคุณจะยังคงอยู่ทั้งในอุปกรณ์ของคุณและบนเซิร์ฟเวอร์ ข้อมูลจะไม่ถูกซิงค์กับเซิร์ฟเวอร์จนกว่าคุณจะเข้าสู่ระบบอีกครั้ง โปรดตรวจสอบให้แน่ใจว่าการซิงค์เสร็จสมบูรณ์ก่อนออกจากระบบ เพื่อป้องกันการสูญเสียข้อมูล (ดูความคืบหน้าการซิงค์บนหน้าจอหลัก)';
}

// Path: profile.faq.1
class _Translations$profile$faq$1$th extends Translations$profile$faq$1$en {
	_Translations$profile$faq$1$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get q => 'ฉันจะเปลี่ยนรหัสผ่าน Nextcloud ของฉันได้อย่างไร?';
	@override String get a => 'เข้าไปที่เว็บไซต์เซิร์ฟเวอร์ของคุณแล้วล็อกอิน จากนั้นไปที่ การตั้งค่า > ความปลอดภัย > เปลี่ยนรหัสผ่าน คุณจะต้องล็อกเอาต์แล้วล็อกอินกลับเข้าไปใน Saber อีกครั้งหลังจากเปลี่ยนรหัสผ่านเสร็จแล้ว';
}

// Path: profile.faq.2
class _Translations$profile$faq$2$th extends Translations$profile$faq$2$en {
	_Translations$profile$faq$2$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get q => 'ฉันจะเปลี่ยนรหัสผ่านเข้ารหัสได้อย่างไร?';
	@override String get a => '0. ตรวจสอบให้แน่ใจว่าการซิงค์เสร็จสมบูรณ์แล้ว (ดูความคืบหน้าการซิงค์บนหน้าจอหลัก)\n1. ออกจากระบบ Saber\n2. ไปที่เว็บไซต์เซิร์ฟเวอร์ของคุณและลบโฟลเดอร์ \'Saber\' การทำเช่นนี้จะลบโน้ตทั้งหมดของคุณออกจากเซิร์ฟเวอร์\n3. เข้าสู่ระบบ Saber อีกครั้ง คุณสามารถเลือกรหัสผ่านการเข้ารหัสใหม่ได้เมื่อเข้าสู่ระบบ\n4. อย่าลืมออกจากระบบและเข้าสู่ระบบ Saber บนอุปกรณ์อื่นๆ ของคุณ';
}

// Path: profile.faq.3
class _Translations$profile$faq$3$th extends Translations$profile$faq$3$en {
	_Translations$profile$faq$3$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get q => 'ฉันจะลบบัญชีของฉันได้อย่างไร?';
	@override String get a => 'แตะที่ปุ่ม "${_root.profile.quickLinks.deleteAccount}" ด้านบน แล้วล็อกอินหากจำเป็น\nหากคุณใช้เซิร์ฟเวอร์ Saber อย่างเป็นทางการ บัญชีของคุณจะถูกลบหลังจาก 1 สัปดาห์ คุณสามารถติดต่อได้ที่ adilhanney@disroot.org ในช่วงเวลานี้เพื่อยกเลิกการลบ\nหากคุณใช้เซิร์ฟเวอร์ของบุคคลที่สาม อาจไม่มีตัวเลือกในการลบบัญชีของคุณ คุณจะต้องตรวจสอบนโยบายความเป็นส่วนตัวของเซิร์ฟเวอร์เพื่อดูข้อมูลเพิ่มเติม';
}

// Path: editor.toolbar
class _Translations$editor$toolbar$th extends Translations$editor$toolbar$en {
	_Translations$editor$toolbar$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get toggleColors => 'สลับสี (Ctrl C)';
	@override String get select => 'เลือก';
	@override String get toggleEraser => 'สลับใช้งานยางลบ (Ctrl E)';
	@override String get photo => 'รูปภาพ';
	@override String get text => 'ข้อความ';
	@override String get toggleFingerDrawing => 'สลับวาดภาพด้วยนิ้ว (Ctrl F)';
	@override String get undo => 'เลิกทำ';
	@override String get redo => 'ทำซ้ำ';
	@override String get export => 'ส่งออก (Ctrl Shift S)';
	@override String get exportAs => 'ส่งออกเป็น:';
	@override String get fullscreen => 'สลับโหมดเต็มหน้าจอ (F11)';
}

// Path: editor.pens
class _Translations$editor$pens$th extends Translations$editor$pens$en {
	_Translations$editor$pens$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get fountainPen => 'ปากกาหมึกซึม';
	@override String get ballpointPen => 'ปากกาลูกลื่น';
	@override String get highlighter => 'ปากกาไฮไลท์';
	@override String get pencil => 'ดินสอ';
	@override String get shapePen => 'ปากการูปทรงต่างๆ';
	@override String get laserPointer => 'เลเซอร์พอยเตอร์';
}

// Path: editor.penOptions
class _Translations$editor$penOptions$th extends Translations$editor$penOptions$en {
	_Translations$editor$penOptions$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get size => 'ขนาด';
}

// Path: editor.colors
class _Translations$editor$colors$th extends Translations$editor$colors$en {
	_Translations$editor$colors$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get colorPicker => 'ตัวเลือกสี';
	@override String customBrightnessHue({required Object b, required Object h}) => 'กำหนดเอง ${b} ${h}';
	@override String customHue({required Object h}) => 'กำหนดเอง ${h}';
	@override String get dark => 'มืด';
	@override String get light => 'สว่าง';
	@override String get black => 'สีดำ';
	@override String get darkGrey => 'สีเทาเข้ม';
	@override String get grey => 'สีเทา';
	@override String get lightGrey => 'สีเทาอ่อน';
	@override String get white => 'สีขาว';
	@override String get red => 'สีแดง';
	@override String get green => 'สีเขียว';
	@override String get cyan => 'สีฟ้าอมเขียว';
	@override String get blue => 'สีน้ำเงิน';
	@override String get yellow => 'สีเหลือง';
	@override String get purple => 'สีม่วง';
	@override String get pink => 'สีชมพู';
	@override String get orange => 'สีส้ม';
	@override String get pastelRed => 'สีแดงพาสเทล';
	@override String get pastelOrange => 'สีส้มพาสเทล';
	@override String get pastelYellow => 'สีเหลืองพาสเทล';
	@override String get pastelGreen => 'สีเขียวพาสเทล';
	@override String get pastelCyan => 'สีฟ้าพาสเทล';
	@override String get pastelBlue => 'สีฟ้าพาสเทล';
	@override String get pastelPurple => 'สีม่วงพาสเทล';
	@override String get pastelPink => 'สีชมพูพาสเทล';
}

// Path: editor.imageOptions
class _Translations$editor$imageOptions$th extends Translations$editor$imageOptions$en {
	_Translations$editor$imageOptions$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'ตัวเลือกรูปภาพ';
	@override String get invertible => 'กลับด้านได้';
	@override String get download => 'ดาวน์โหลด';
	@override String get setAsBackground => 'ตั้งเป็นภาพพื้นหลัง';
	@override String get removeAsBackground => 'ลบออกจากพื้นหลัง';
	@override String get delete => 'ลบ';
}

// Path: editor.selectionBar
class _Translations$editor$selectionBar$th extends Translations$editor$selectionBar$en {
	_Translations$editor$selectionBar$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get delete => 'ลบ';
	@override String get duplicate => 'ทำซ้ำ';
}

// Path: editor.menu
class _Translations$editor$menu$th extends Translations$editor$menu$en {
	_Translations$editor$menu$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String clearPage({required Object page, required Object totalPages}) => 'เคลียร์ ${page}/${totalPages}';
	@override String get clearAllPages => 'เคลียร์ข้อมูลทุกหน้า';
	@override String get insertPage => 'แทรกหน้าด้านล่าง';
	@override String get duplicatePage => 'ทำซ้ำหน้า';
	@override String get deletePage => 'ลบหน้า';
	@override String get lineHeight => 'ความสูงเส้น';
	@override String get lineHeightDescription => 'นอกจากนี้ควบคุมขนาดตัวอักษรสำหรับบันทึกที่พิมพ์ด้วย';
	@override String get lineThickness => 'ความหนาเส้น';
	@override String get lineThicknessDescription => 'ความหนาเส้นพื้นหลัง';
	@override String get backgroundImageFit => 'ภาพพื้นหลังพอดี';
	@override String get backgroundPattern => 'ลวดลายพื้นหลัง';
	@override String get import => 'นำเข้า';
	@override String get watchServer => 'คอยตรวจสอบการอัปเดตบนเซิร์ฟเวอร์';
	@override String get watchServerReadOnly => 'การแก้ไขจะถูกปิดใช้งานในขณะที่กำลังเฝ้าดูเซิร์ฟเวอร์';
	@override late final _Translations$editor$menu$boxFits$th boxFits = _Translations$editor$menu$boxFits$th._(_root);
	@override late final _Translations$editor$menu$bgPatterns$th bgPatterns = _Translations$editor$menu$bgPatterns$th._(_root);
}

// Path: editor.photoPdfError
class _Translations$editor$photoPdfError$th extends Translations$editor$photoPdfError$en {
	_Translations$editor$photoPdfError$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'ข้อผิดพลาด';
	@override String get message => 'ไม่สามารถเพิ่มไฟล์ PDF เป็นรูปภาพได้ ให้ใช้ "${_root.editor.menu.import} > PDF" สำหรับการดำเนินการนั้น';
}

// Path: editor.readOnlyBanner
class _Translations$editor$readOnlyBanner$th extends Translations$editor$readOnlyBanner$en {
	_Translations$editor$readOnlyBanner$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'โหมดอ่านอย่างเดียว';
	@override String get corrupted => 'โหลดบันทึกไม่สำเร็จ อาจเสียหายหรือยังคงถูกดาวน์โหลดอยู่';
	@override String get watchingServer => 'คุณกำลังรับชมการอัปเดตบนเซิร์ฟเวอร์ การแก้ไขถูกปิดใช้งานในโหมดนี้';
}

// Path: editor.versionTooNew
class _Translations$editor$versionTooNew$th extends Translations$editor$versionTooNew$en {
	_Translations$editor$versionTooNew$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'บันทึกนี้ได้รับการแก้ไขโดยใช้ Evoru เวอร์ชันใหม่กว่า';
	@override String get subtitle => 'การแก้ไขบันทึกนี้อาจทำให้ข้อมูลบางส่วนสูญหาย คุณต้องการเพิกเฉยต่อคำเตือนนี้และแก้ไขต่อไปหรือไม่?';
	@override String get allowEditing => 'อนุญาตให้แก้ไข';
}

// Path: editor.quill
class _Translations$editor$quill$th extends Translations$editor$quill$en {
	_Translations$editor$quill$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get typeSomething => 'พิมพ์ข้อความตรงนี้…';
}

// Path: editor.hud
class _Translations$editor$hud$th extends Translations$editor$hud$en {
	_Translations$editor$hud$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get unlockZoom => 'ปลดล็อกการซูม';
	@override String get lockZoom => 'ล็อคการซูม';
	@override String get unlockSingleFingerPan => 'เปิดใช้งานการเลื่อนด้วยนิ้วเดียว';
	@override String get lockSingleFingerPan => 'ปิดใช้งานการเลื่อนด้วยนิ้วเดียว';
	@override String get unlockAxisAlignedPan => 'ปลดล็อกการแพนกล้องเป็นแนวนอนหรือแนวตั้ง';
	@override String get lockAxisAlignedPan => 'ล็อกการแพนกล้องให้เป็นแนวนอนหรือแนวตั้ง';
}

// Path: evoru.tutorial
class _Translations$evoru$tutorial$th extends Translations$evoru$tutorial$en {
	_Translations$evoru$tutorial$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get skip => 'ข้าม';
	@override String get back => 'ย้อนกลับ';
	@override String get next => 'ถัดไป';
	@override String get viewTutorial => 'ดูบทแนะนำ';
	@override String get signIn => 'เข้าสู่ระบบ';
	@override String get optional => 'ไม่บังคับ';
	@override String get step1Title => 'ท่าทางด่วน';
	@override String get step1Item1Title => 'แตะแล้วปัด';
	@override String get step1Item1Body => 'แตะและปัดด้วยนิ้วเพื่อเลือกโดยไม่ต้องเปลี่ยนเครื่องมือ';
	@override String get step1Item2Title => 'ขีดฆ่าเพื่อลบ';
	@override String get step1Item2Body => 'ขีดทับเส้นใดก็ได้เพื่อลบออกทันที';
	@override String get step2Title => 'รูปทรงอัจฉริยะ';
	@override String get step2Item1Title => 'ค้างไว้เฉย ๆ';
	@override String get step2Item1Body => 'หยุดนิ่งชั่วขณะเมื่อสิ้นสุดเส้นเพื่อเปลี่ยนให้เป็นรูปทรงที่สมบูรณ์แบบ';
	@override String get step2Item2Title => 'หรือใช้ปุ่มรูปทรงอัตโนมัติ';
	@override String get step2Item2Body => 'เปิดปุ่มประกายในแถบเพื่อให้รูปทรงถูกแก้ไขอัตโนมัติเมื่อยกปากกา';
	@override String get step3Title => 'ปรับแต่งตามสไตล์ของคุณ';
	@override String get step3Body => 'Evoru มีการตั้งค่าปรับแต่งมากมาย (ท่าทาง เครื่องมือ ธีม อินเทอร์เฟซ และอื่น ๆ) เพื่อให้เหมาะกับวิธีเขียนของคุณพอดี';
	@override String get step4Title => 'ซิงค์โน้ตของคุณ';
	@override String get step4Body => 'การเข้าสู่ระบบด้วย Google จะซิงค์และสำรองโน้ตของคุณระหว่างอุปกรณ์ เป็นตัวเลือกที่ไม่บังคับเลย';
}

// Path: evoru.notebook
class _Translations$evoru$notebook$th extends Translations$evoru$notebook$en {
	_Translations$evoru$notebook$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get addNotebook => '+ สมุดบันทึก';
	@override String get addFolder => '+ โฟลเดอร์';
	@override String get newNotebookTitle => 'สมุดบันทึกใหม่';
	@override String get newNotebookHint => 'ชื่อสมุดบันทึก (เช่น ฟิสิกส์)';
	@override String get create => 'สร้าง';
}

// Path: evoru.trash
class _Translations$evoru$trash$th extends Translations$evoru$trash$en {
	_Translations$evoru$trash$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'ถังขยะ';
	@override String titleWithCount({required Object n}) => 'ถังขยะ (${n})';
	@override String get emptyAction => 'ล้างถังขยะ';
	@override String get emptyTitle => 'ถังขยะว่างเปล่า';
	@override String get emptySubtitle => 'บันทึกที่ลบจะถูกเก็บไว้ 30 วันก่อนที่จะถูกลบอย่างถาวร';
	@override String get emptyConfirmTitle => 'ล้างถังขยะ';
	@override String get emptyConfirmBody => 'บันทึกทั้งหมดในถังขยะบนเครื่องจะถูกลบอย่างถาวร การดำเนินการนี้ไม่สามารถย้อนกลับได้';
	@override String get emptyConfirmButton => 'ล้าง';
	@override String get emptiedSnack => 'ล้างถังขยะแล้ว';
	@override String get deleteForeverTitle => 'ลบอย่างถาวร';
	@override String deleteForeverBody({required Object name}) => 'ลบ "${name}" อย่างถาวรหรือไม่? การดำเนินการนี้ไม่สามารถย้อนกลับได้';
	@override String get deleteForeverButton => 'ลบ';
	@override String deletedForeverSnack({required Object name}) => 'ลบ "${name}" อย่างถาวรแล้ว';
	@override String get restoreTooltip => 'กู้คืน';
	@override String get deleteForeverTooltip => 'ลบอย่างถาวร';
	@override String restoredSnack({required Object name}) => 'กู้คืน "${name}" แล้ว';
	@override String folderPrefix({required Object folder}) => 'โฟลเดอร์: ${folder}';
	@override String get rootFolderName => 'หน้าแรก';
	@override String get expiresToday => 'หมดอายุวันนี้';
	@override String get daysLeftOne => 'เหลืออีก 1 วัน';
	@override String daysLeftMany({required Object n}) => 'เหลืออีก ${n} วัน';
	@override String get moveConfirmOne => 'บันทึกจะถูกย้ายไปยังถังขยะและสามารถกู้คืนได้ภายใน 30 วัน';
	@override String moveConfirmMany({required Object n}) => 'บันทึก ${n} รายการจะถูกย้ายไปยังถังขยะและสามารถกู้คืนได้ภายใน 30 วัน';
	@override String movedOneSnack({required Object name}) => 'ย้าย "${name}" ไปยังถังขยะแล้ว';
	@override String movedManySnack({required Object n}) => 'ย้ายบันทึก ${n} รายการไปยังถังขยะแล้ว';
	@override String get undo => 'เลิกทำ';
}

// Path: evoru.drive
class _Translations$evoru$drive$th extends Translations$evoru$drive$en {
	_Translations$evoru$drive$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'การสำรองข้อมูล Google Drive';
	@override String get subtitle => 'โฟลเดอร์ Evoru_Backup • MD5 แบบส่วนเพิ่ม';
	@override String get sessionExpiredBanner => 'เซสชัน Google ของคุณหมดอายุแล้ว แตะ "เชื่อมต่อใหม่" เพื่อสำรองข้อมูลต่อ';
	@override String get statusExpired => 'หมดอายุ';
	@override String get statusConnected => 'เชื่อมต่อแล้ว';
	@override String get signOutTooltip => 'ออกจากระบบ';
	@override String get reconnectButton => 'เชื่อมต่อ Google ใหม่';
	@override String get backupNowButton => 'ซิงค์ตอนนี้';
	@override String get restoreButton => 'กู้คืนจาก Drive';
	@override String get signInDescription => 'ลงชื่อเข้าใช้ด้วยบัญชี Google ของคุณเพื่อสำรองข้อมูลสมุดบันทึกโดยอัตโนมัติแบบไม่ซ้ำซ้อน';
	@override String get signInButton => 'ลงชื่อเข้าใช้ด้วย Google';
	@override String get wifiOnlySwitch => 'สำรองข้อมูลเฉพาะเมื่อเชื่อมต่อ Wi-Fi';
	@override String get trashOnDeleteSwitch => 'ส่งไปยังถังขยะของ Drive ด้วยเมื่อลบ';
	@override String get lastBackupNever => 'สำรองข้อมูลล่าสุด: ไม่เคย';
	@override String lastBackupAt({required Object date}) => 'สำรองข้อมูลล่าสุด: ${date}';
	@override String get msgMobileOnly => 'การสำรองข้อมูล Google Drive ใช้ได้เฉพาะบน Android/iOS เท่านั้น';
	@override String get msgSigningIn => 'กำลังลงชื่อเข้าใช้ด้วย Google...';
	@override String get msgConnectedFallback => 'เชื่อมต่อ Google Drive แล้ว';
	@override String msgConnectedAs({required Object email}) => 'เชื่อมต่อในชื่อ ${email}';
	@override String msgSignInError({required Object error}) => 'ข้อผิดพลาดในการลงชื่อเข้าใช้: ${error}';
	@override String get msgSigningOut => 'กำลังออกจากระบบ...';
	@override String get msgSignedOut => 'ออกจากระบบแล้ว';
	@override String get msgBackupInProgress => 'กำลังสำรองข้อมูลอยู่แล้ว';
	@override String get msgOperationInProgress => 'มีการดำเนินการอื่นกำลังทำงานอยู่แล้ว';
	@override String get msgWaitingWifi => 'กำลังรอการเชื่อมต่อ Wi-Fi';
	@override String get msgNoInternet => 'ไม่มีการเชื่อมต่ออินเทอร์เน็ต';
	@override String get msgWifiOnlyEnabled => 'เปิดใช้โหมด "Wi-Fi เท่านั้น" อยู่ กรุณาเชื่อมต่อ Wi-Fi';
	@override String get msgPreparingBackup => 'กำลังซิงค์...';
	@override String get msgSessionExpiredRetry => 'เซสชัน Google หมดอายุ กรุณาลงชื่อเข้าใช้อีกครั้ง';
	@override String get msgSignInFirst => 'กรุณาลงชื่อเข้าใช้ด้วย Google ก่อน';
	@override String msgCheckingProgress({required Object current, required Object total}) => 'กำลังตรวจสอบ ${current}/${total}...';
	@override String msgBackupSummary({required Object uploaded, required Object skipped}) => 'อัปโหลดแล้ว ${uploaded}, ไม่เปลี่ยนแปลง ${skipped}';
	@override String msgBackupSummaryErrors({required Object uploaded, required Object skipped, required Object failed}) => 'อัปโหลดแล้ว ${uploaded}, ไม่เปลี่ยนแปลง ${skipped} (ล้มเหลว ${failed})';
	@override String get msgBackupConnectionError => 'เกิดข้อผิดพลาดในการเชื่อมต่อขณะสำรองข้อมูลไปยัง Drive';
	@override String get msgSearchingBackup => 'กำลังค้นหาข้อมูลสำรองใน Drive...';
	@override String msgRestoringProgress({required Object current, required Object total}) => 'กำลังกู้คืน ${current}/${total}...';
	@override String msgRestoreSummary({required Object downloaded, required Object skipped}) => 'กู้คืนแล้ว ${downloaded}, เป็นปัจจุบันอยู่แล้ว ${skipped}';
	@override String msgRestoreSummaryErrors({required Object downloaded, required Object skipped, required Object failed}) => 'กู้คืนแล้ว ${downloaded}, เป็นปัจจุบันอยู่แล้ว ${skipped} (ล้มเหลว ${failed})';
	@override String get msgRestoreConnectionError => 'เกิดข้อผิดพลาดในการเชื่อมต่อขณะกู้คืนจาก Drive';
}

// Path: evoru.settings
class _Translations$evoru$settings$th extends Translations$evoru$settings$en {
	_Translations$evoru$settings$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get pureDarkTitle => 'โหมดมืดสนิท (AMOLED)';
	@override String get pureDarkSubtitle => 'ใช้พื้นหลังสีดำสนิท (#000000) ในโหมดมืด';
	@override String get accentBlue => 'Evoru Blue';
	@override String get accentCyan => 'ฟ้าอมเขียว';
	@override String get accentGold => 'ทอง';
	@override String get toolsSection => 'เครื่องมือ Evoru';
	@override String get shapeAssistantTitle => 'ผู้ช่วยวาดรูปทรง';
	@override String get shapeAssistantSubtitle => 'แปลงเส้นที่วาดค้างไว้ให้เป็นรูปทรงที่แก้ไขได้';
	@override String get microGesturesTitle => 'ท่าทางด่วน';
	@override String get microGesturesSubtitle => 'ขีดเขียนทับหรือขีดฆ่าเส้นเพื่อลบทันที';
	@override String get scribbleSensitivityTitle => 'ความไวในการขีดฆ่า';
	@override String get scribbleSensitivitySensitive => 'ไว';
	@override String get scribbleSensitivityNormal => 'ปกติ';
	@override String get scribbleSensitivityStrict => 'เข้มงวด';
	@override String get stylusOnlyTitle => 'โหมดเฉพาะสไตลัสเมื่อเปิด';
	@override String get stylusOnlySubtitle => 'ปิดการวาดด้วยนิ้วเมื่อเปิดบันทึก (ป้องกันการวางฝ่ามือ)';
	@override String get rememberLastPageTitle => 'จดจำหน้าล่าสุด';
	@override String get rememberLastPageSubtitle => 'กลับไปยังหน้าล่าสุดและตำแหน่งการเลื่อนในแต่ละสมุดบันทึกโดยอัตโนมัติ';
	@override String get openLastNoteTitle => 'เปิดสมุดบันทึกล่าสุดเมื่อเริ่มแอป';
	@override String get openLastNoteSubtitle => 'กลับมาทำต่อจากจุดเดิมโดยอัตโนมัติ';
	@override String get showTopSyncButtonTitle => 'ปุ่มซิงค์ด้านบน';
	@override String get showTopSyncButtonSubtitle => 'แสดงปุ่มซิงค์ด่วน Google Drive ที่แถบด้านบน';
	@override String get experimentalSection => 'ทดลองใช้';
	@override String get experimentalPenTuningTitle => 'ปรับแต่งเส้น (ทดลองใช้)';
	@override String get experimentalPenTuningSubtitle => 'เปิดใช้การลดการสั่น ความไวแรงกด และปลายเรียวในเมนูปากกา';
	@override String get defaultTemplateTitle => 'เทมเพลตเริ่มต้น';
	@override String get defaultTemplateSubtitle => 'รูปแบบกระดาษอัตโนมัติสำหรับสมุดบันทึกใหม่';
	@override String get patternNone => 'กระดาษเปล่า';
	@override String get patternLined => 'มีเส้นบรรทัด';
	@override String get patternGrid => 'ตาราง';
	@override String get patternDots => 'จุดไข่ปลา';
	@override String get lineSpacingTitle => 'ระยะห่างบรรทัด';
	@override String get lineSpacingSubtitle => 'ระยะห่างเริ่มต้นสำหรับสมุดบันทึกใหม่';
	@override String get customizeToolbarTitle => 'ปรับแต่งแถบเครื่องมือ';
	@override String get customizeToolbarSubtitle => 'แสดงหรือซ่อนเครื่องมือรอง (ปากกา ปากกาเน้นข้อความ ยางลบ บ่วงบาศ และเลิกทำ/ทำซ้ำ จะเปิดใช้งานเสมอ)';
	@override String get toolPencil => 'ดินสอแกรไฟต์';
	@override String get toolLaser => 'เลเซอร์พอยเตอร์';
	@override String get toolPhoto => 'แทรกรูปภาพ';
	@override String get toolText => 'ข้อความ';
	@override String get toolFullscreen => 'เต็มหน้าจอ';
	@override String get paperColorTitle => 'สีกระดาษเริ่มต้น';
	@override String get paperColorSubtitle => 'โทนสีพื้นหลังสำหรับสมุดบันทึกใหม่';
	@override String get paperColorWhite => 'ขาว';
	@override String get paperColorCream => 'ครีม';
	@override String get paperColorWarmYellow => 'กระดาษโน้ตสีเหลือง';
	@override String get paperColorSoftGray => 'เทาอ่อน';
	@override String get paperColorIceBlue => 'ฟ้าไอซ์บลู';
	@override String get patternIntensityTitle => 'ความเข้มของเส้นลายกระดาษ';
	@override String get patternIntensitySubtitle => 'ความชัดเจนของเส้นและจุดพื้นหลัง';
	@override String get intensitySoft => 'อ่อน';
	@override String get intensityNormal => 'ปกติ';
	@override String get intensityBold => 'เข้ม';
	@override String get lineThicknessTitle => 'ความหนาเส้นเริ่มต้น';
	@override String get receiveBetaUpdatesTitle => 'รับเวอร์ชัน Beta (นักพัฒนา)';
	@override String get receiveBetaUpdatesSubtitle => 'อนุญาตให้ดาวน์โหลดบิลด์ทดสอบก่อนเปิดตัวเวอร์ชันเสถียร';
	@override String get checkForUpdatesTitle => 'ตรวจสอบการอัปเดต';
	@override String checkForUpdatesSubtitle({required Object version, required Object channel}) => 'เวอร์ชัน v${version} • ช่องทาง: ${channel}';
	@override String get updateChannelStable => 'เสถียร';
	@override String get updateChannelBeta => 'Beta';
	@override String get checkingForUpdates => 'กำลังตรวจสอบการอัปเดต...';
	@override String upToDate({required Object version}) => 'คุณใช้เวอร์ชันล่าสุดอยู่แล้ว (v${version})';
	@override String get updateCheckError => 'ไม่สามารถตรวจสอบการอัปเดตได้ โปรดตรวจสอบการเชื่อมต่ออินเทอร์เน็ต';
	@override String get updateAvailableTitle => 'มีอัปเดตใหม่';
	@override String updateSizeLabel({required Object size}) => 'ขนาด: ${size} MB';
	@override String get updateDownloadAndInstall => 'ดาวน์โหลดและติดตั้ง';
	@override String get updateDownloading => 'กำลังดาวน์โหลดอัปเดต...';
	@override String updateDownloadProgress({required Object downloaded, required Object total, required Object percent}) => '${downloaded} / ${total} MB (${percent}%)';
	@override String get updateDownloadCancelled => 'ยกเลิกการดาวน์โหลดแล้ว';
	@override String updateDownloadError({required Object error}) => 'ดาวน์โหลดล้มเหลว: ${error}';
	@override String get updatePermissionNeeded => 'เปิดใช้ \'อนุญาตจากแหล่งที่มานี้\' ในการตั้งค่า Android แล้วแตะติดตั้งอีกครั้ง';
	@override String get updateOpenSettings => 'เปิดการตั้งค่า';
	@override String get updateInstallNow => 'ติดตั้ง';
	@override String get updateCancel => 'ยกเลิก';
	@override String get updateClose => 'ปิด';
	@override String get updateLater => 'ภายหลัง';
	@override String get notifyUpdatesTitle => 'แจ้งเตือนอัปเดตใหม่';
	@override String get notifyUpdatesSubtitle => 'ตรวจสอบเป็นระยะในพื้นหลังและแจ้งเตือนเมื่อมีเวอร์ชันใหม่';
	@override String get updateMissingBetaApkWarning => 'คำเตือน: รีลีสนี้ไม่มีไฟล์ APK รุ่น Beta การติดตั้งรุ่นเสถียรจะลบหมวดทดลองออกจนกว่าจะติดตั้งรุ่น Beta อีกครั้ง';
	@override String get lenovoStylusButtonTitle => 'ปุ่มปากกา Lenovo Tab Pen Plus';
	@override String get lenovoStylusButtonSubtitle => 'กดค้างเพื่อใช้ยางลบชั่วคราว กดสองครั้งเพื่อใช้บ่วงบาศ';
	@override String get fingerTapDragLassoTitle => 'ท่าทางบ่วงบาศด้วยนิ้ว: แตะ + ลาก';
	@override String get fingerTapDragLassoSubtitle => 'แตะหนึ่งครั้ง แล้วแตะค้างพร้อมลากด้วยนิ้วเดียวเพื่อใช้บ่วงบาศทันที';
	@override String get canonicalArrowMoldTitle => 'แม่แบบลูกศรอัตโนมัติ';
	@override String get canonicalArrowMoldSubtitle => 'เมื่อเชื่อมก้านและปลาย จะแทนที่หัวด้วยหัวลูกศรสมมาตรมาตรฐาน ปิด: คงขนาดและมุมที่แท้จริงของ «<» ที่วาดไว้';
	@override String get squareLineCapsTitle => 'ปลายเหลี่ยมบนเส้นและรูปทรง';
	@override String get squareLineCapsSubtitle => 'ใช้ปลายและมุมฉาก 90° ที่คมชัดสำหรับเส้น รูปทรง และตารางที่วาดใหม่';
	@override String get laserFadeTitle => 'เวลาแสดงเลเซอร์';
	@override String get laserFadeSubtitle => 'เส้นเลเซอร์อยู่ได้นานแค่ไหนก่อนเริ่มหายไป';
	@override String get recolorPenAutoOpenColorBarTitle => 'เปิดแถบสีอัตโนมัติเมื่อใช้แปรงเปลี่ยนสี';
	@override String get recolorPenAutoOpenColorBarSubtitle => 'เมื่อปิดไว้ จะเปิดใช้แปรงโดยไม่เปิดจานสี และเลือกสีได้จากปุ่มสี';
	@override String get whiteboardScreenConstantInkTitle => 'ขนาดหมึกปรับตามซูมในไวท์บอร์ดไร้ขีดจำกัด';
	@override String get whiteboardScreenConstantInkSubtitle => 'รักษาความหนาของเส้นใหม่บนหน้าจอให้คงที่ไม่ว่าจะซูมระดับใด';
}

// Path: evoru.patterns
class _Translations$evoru$patterns$th extends Translations$evoru$patterns$en {
	_Translations$evoru$patterns$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get graph => 'ตารางกราฟวิศวกรรม';
	@override String get isometric => 'ไอโซเมตริก';
	@override String get twoColumns => 'สองคอลัมน์';
	@override String get checklist => 'รายการตรวจสอบ';
	@override String get planner => 'ตารางวางแผนรายสัปดาห์';
}

// Path: evoru.shapes
class _Translations$evoru$shapes$th extends Translations$evoru$shapes$en {
	_Translations$evoru$shapes$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get line => 'เส้นตรง';
	@override String get arrow => 'ลูกศร';
	@override String get rectangle => 'สี่เหลี่ยมผืนผ้า';
	@override String get circle => 'วงกลม';
	@override String get triangle => 'สามเหลี่ยม';
	@override String get rhombus => 'สี่เหลี่ยมขนมเปียกปูน';
}

// Path: evoru.editor
class _Translations$evoru$editor$th extends Translations$evoru$editor$en {
	_Translations$evoru$editor$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get loadingNote => 'กำลังโหลดบันทึก...';
	@override String get tableChip => 'ตาราง';
	@override String get insertTableTitle => 'แทรกตาราง';
	@override String get rowsLabel => 'แถว:';
	@override String get columnsLabel => 'คอลัมน์:';
	@override String get insertButton => 'แทรก';
	@override String get eraserStroke => 'เส้น';
	@override String get eraserPrecise => 'แม่นยำ';
	@override String get resizeTooltip => 'ปรับขนาด';
	@override String get hideToolbarTooltip => 'ซ่อนแถบเครื่องมือ';
	@override String get showToolbarLabel => 'เครื่องมือ';
	@override String get autoShapeOnLiftTooltip => 'แปลงรูปทรงอัตโนมัติเมื่อยกปากกา';
	@override String get recolorPenTooltip => 'เปลี่ยนสีหมึก';
	@override String get recolorPenSize => 'ขนาดหัวปากกา';
	@override String get selectModeLasso => 'บ่วงอิสระ';
	@override String get selectModeRectangle => 'การเลือกแบบสี่เหลี่ยมผืนผ้า';
}

// Path: evoru.whiteboard
class _Translations$evoru$whiteboard$th extends Translations$evoru$whiteboard$en {
	_Translations$evoru$whiteboard$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get modeInfinite => 'ไร้ขีดจำกัด';
	@override String get modeA4 => 'กระดาษ A4';
	@override String get resetCenterTooltip => 'กลับสู่กึ่งกลาง';
	@override String get clearBoardTitle => 'ล้างไวท์บอร์ด';
	@override String get clearBoardConfirm => 'คุณแน่ใจหรือไม่ว่าต้องการลบเส้นทั้งหมดในไวท์บอร์ดไร้ขีดจำกัด?';
	@override String get clearBoardConfirmA4 => 'คุณแน่ใจหรือไม่ว่าต้องการลบเนื้อหาทั้งหมดในแผ่น A4?';
	@override String get clearBoardAction => 'ล้าง';
	@override String get saveAsNoteTitle => 'บันทึกเป็นโน้ต';
	@override String get nothingToSave => 'ไม่มีเนื้อหาให้บันทึก';
	@override String get noteNameLabel => 'ชื่อโน้ต';
	@override String get clearAfterSave => 'ล้างไวท์บอร์ดหลังบันทึก';
	@override String get saveAction => 'บันทึก';
	@override String savedAsSnack({required Object name}) => 'บันทึกเป็น "${name}" แล้ว';
	@override String get defaultNotePrefix => 'ไวท์บอร์ด';
}

// Path: evoru.exportPdf
class _Translations$evoru$exportPdf$th extends Translations$evoru$exportPdf$en {
	_Translations$evoru$exportPdf$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'ส่งออกเป็น PDF';
	@override String get titleImages => 'ส่งออกเป็นรูปภาพ';
	@override String pageCount({required Object n}) => 'เอกสารนี้มี ${n} หน้า';
	@override String get mergeAllInOnePdf => 'รวมทุกหน้าเป็นไฟล์ PDF เดียว';
	@override String get mergeSelectedInOnePdf => 'รวมหน้าที่เลือกเป็นไฟล์ PDF เดียว';
	@override String get fileNameLabel => 'ชื่อไฟล์';
	@override String get selectPagesHint => 'แตะหน้าที่ต้องการส่งออก:';
	@override String get pagesHint => 'หน้า (เช่น 1, 3, 5-8)';
	@override String currentPageOnly({required Object n}) => 'เฉพาะหน้า ${n}';
	@override String get exportButton => 'ส่งออก';
}

// Path: evoru.cover
class _Translations$evoru$cover$th extends Translations$evoru$cover$en {
	_Translations$evoru$cover$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'ปรับแต่งปก';
	@override String get colorLabel => 'สีปก:';
	@override String get pickPhoto => 'เลือกรูปภาพ';
	@override String get removePhoto => 'ลบรูปภาพ';
	@override String get closeButton => 'ปิด';
	@override String get notebookBadge => 'สมุดโน้ต';
}

// Path: evoru.penTuning
class _Translations$evoru$penTuning$th extends Translations$evoru$penTuning$en {
	_Translations$evoru$penTuning$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get title => 'ตั้งค่าเส้น';
	@override String get stabilization => 'ลดการสั่น';
	@override String get pressureSensitivity => 'ความไวแรงกด';
	@override String get taper => 'ปลายเรียว';
	@override String get reset => 'รีเซ็ต';
}

// Path: sentry.consent.description
class _Translations$sentry$consent$description$th extends Translations$sentry$consent$description$en {
	_Translations$sentry$consent$description$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get question => 'ต้องการให้รายงานข้อผิดพลาดที่ไม่คาดคิดโดยอัตโนมัติหรือไม่? วิธีนี้ช่วยให้ฉันระบุและแก้ไขปัญหาได้เร็วขึ้น';
	@override String get scope => 'รายงานอาจมีข้อมูลเกี่ยวกับข้อผิดพลาดและอุปกรณ์ของคุณ เราพยายามอย่างเต็มที่ในการกรองข้อมูลส่วนบุคคลออก แต่ข้อมูลบางส่วนอาจยังคงหลงเหลืออยู่';
	@override String get currentlyOff => 'หากคุณอนุญาต ระบบจะเปิดใช้งานรายงานข้อผิดพลาดหลังจากที่คุณเปิดโปรแกรมใหม่';
	@override String get currentlyOn => 'หากคุณเพิกถอนความยินยอม โปรดรีสตาร์ทแอปเพื่อปิดใช้งานรายงานข้อผิดพลาด';
	@override TextSpan learnMoreInPrivacyPolicy({required InlineSpanBuilder link}) => TextSpan(children: [
		const TextSpan(text: 'เรียนรู้เพิ่มเติมได้ในนโยบายความเป็นส่วนตัว '),
		link('privacy policy'),
	]);
}

// Path: sentry.consent.answers
class _Translations$sentry$consent$answers$th extends Translations$sentry$consent$answers$en {
	_Translations$sentry$consent$answers$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get yes => 'ใช่';
	@override String get no => 'ไม่';
	@override String get later => 'ถามในภายหลัง';
}

// Path: settings.prefDescriptions.hideFingerDrawing
class _Translations$settings$prefDescriptions$hideFingerDrawing$th extends Translations$settings$prefDescriptions$hideFingerDrawing$en {
	_Translations$settings$prefDescriptions$hideFingerDrawing$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get shown => 'ป้องกันสลับโดยไม่ตั้งใจ';
	@override String get fixedOn => 'วาดด้วยนิ้วถูกตั้งค่าเปิดใช้งาน';
	@override String get fixedOff => 'วาดด้วยนิ้วถูกตั้งค่าเป็นปิดใช้งาน';
}

// Path: settings.prefDescriptions.sentry
class _Translations$settings$prefDescriptions$sentry$th extends Translations$settings$prefDescriptions$sentry$en {
	_Translations$settings$prefDescriptions$sentry$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get active => 'ใช้งาน';
	@override String get inactive => 'ไม่ใช้งาน';
	@override String get activeUntilRestart => 'ใช้งานได้จนกว่าคุณจะรีสตาร์ทแอป';
	@override String get inactiveUntilRestart => 'ไม่ทำงานจนกว่าคุณจะรีสตาร์ทแอป';
}

// Path: login.ncLoginStep.loginFlow
class _Translations$login$ncLoginStep$loginFlow$th extends Translations$login$ncLoginStep$loginFlow$en {
	_Translations$login$ncLoginStep$loginFlow$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get pleaseAuthorize => 'โปรดอนุญาตให้ Saber เข้าถึงบัญชี Nextcloud ของคุณ';
	@override String get followPrompts => 'โปรดทำตามคำแนะนำในหน้าจอ Nextcloud';
	@override String get browserDidntOpen => 'หน้าเข้าสู่ระบบไม่เปิดใช่ไหม? คลิกที่นี่';
}

// Path: login.encLoginStep.encFaq.0
class _Translations$login$encLoginStep$encFaq$0$th extends Translations$login$encLoginStep$encFaq$0$en {
	_Translations$login$encLoginStep$encFaq$0$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get q => 'รหัสผ่านสำหรับเข้ารหัสคืออะไร? ทำไมต้องใช้รหัสผ่านสองชุด?';
	@override String get a => 'รหัสผ่าน Nextcloud ใช้สำหรับเข้าถึงระบบคลาวด์ รหัสผ่านจะ "เข้ารหัส" ข้อมูลของคุณก่อนที่จะส่งไปยังระบบคลาวด์ แม้ว่าจะมีผู้อื่นเข้าถึงบัญชี Nextcloud ของคุณได้\nบันทึกของคุณจะยังปลอดภัยและได้รับการเข้ารหัสด้วยรหัสผ่านแยกต่างหาก ซึ่งเป็นการเพิ่มความปลอดภัยอีกชั้นเพื่อปกป้องข้อมูลของคุณ\nไม่มีใครสามารถเข้าถึงบันทึกของคุณบนเซิร์ฟเวอร์ได้หากไม่มีรหัสผ่านเข้ารหัส หมายความว่าหากคุณลืมรหัสผ่านการเข้ารหัส คุณจะเสียสิทธิ์ในการเข้าถึงข้อมูลของคุณเช่นกัน';
}

// Path: login.encLoginStep.encFaq.1
class _Translations$login$encLoginStep$encFaq$1$th extends Translations$login$encLoginStep$encFaq$1$en {
	_Translations$login$encLoginStep$encFaq$1$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get q => 'ฉันยังไม่ได้ตั้งรหัสผ่านสำหรับการเข้ารหัส ฉันจะหารหัสผ่านได้จากที่ไหน?';
	@override String get a => 'เลือกรหัสผ่านเข้ารหัสใหม่และป้อนลงในช่องด้านบน Saber\nจะสร้างคีย์เข้ารหัสของคุณจากรหัสผ่านนี้โดยอัตโนมัติ';
}

// Path: login.encLoginStep.encFaq.2
class _Translations$login$encLoginStep$encFaq$2$th extends Translations$login$encLoginStep$encFaq$2$en {
	_Translations$login$encLoginStep$encFaq$2$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get q => 'ฉันสามารถใช้รหัสผ่านเดียวกับบัญชี Nextcloud ของฉันได้หรือไม่?';
	@override String get a => 'ใช่ แต่โปรดจำไว้ว่า หากผู้ดูแลระบบเซิร์ฟเวอร์หรือบุคคลอื่นสามารถเข้าถึงบันทึกของคุณได้ง่ายขึ้น พวกเขาก็อาจเข้าถึงบัญชี Nextcloud ของคุณได้';
}

// Path: editor.menu.boxFits
class _Translations$editor$menu$boxFits$th extends Translations$editor$menu$boxFits$en {
	_Translations$editor$menu$boxFits$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get fill => 'ยืด';
	@override String get cover => 'ปิดบัง';
	@override String get contain => 'บรรจุ';
}

// Path: editor.menu.bgPatterns
class _Translations$editor$menu$bgPatterns$th extends Translations$editor$menu$bgPatterns$en {
	_Translations$editor$menu$bgPatterns$th._(TranslationsTh root) : this._root = root, super.internal(root);

	final TranslationsTh _root; // ignore: unused_field

	// Translations
	@override String get none => 'ว่างเปล่า';
	@override String get college => 'เส้นบรรทัด';
	@override String get collegeRtl => 'เส้นบรรทัด (ด้านหลัง)';
	@override String get lined => 'เส้น';
	@override String get grid => 'ตาราง';
	@override String get dots => 'จุด';
	@override String get staffs => 'พนักงาน';
	@override String get tablature => 'แท็บลาเจอร์';
	@override String get cornell => 'คอร์เนลล์';
}
