import 'package:saber/i18n/strings.g.dart';

/// Compile-safe localized strings added for Evoru features and QA fixes
/// covering every locale in [AppLocale.values] without requiring
/// `dart run slang` regeneration.
abstract final class EvoruExtraStrings {
  static AppLocale get _locale => LocaleSettings.currentLocale;

  static String get trashRetentionTitle => switch (_locale) {
    AppLocale.en => 'Trash retention',
    AppLocale.ar => 'الاحتفاظ بسلة المهملات',
    AppLocale.ca => 'Retenció de la paperera',
    AppLocale.cs => 'Uchovávání v koši',
    AppLocale.de => 'Papierkorb-Aufbewahrung',
    AppLocale.eo => 'Konservado en rubujo',
    AppLocale.es => 'Retención de la papelera',
    AppLocale.eu => 'Zakarrontziko atxikipena',
    AppLocale.fa => 'نگهداری در سطل زباله',
    AppLocale.fr => 'Rétention de la corbeille',
    AppLocale.he => 'שמירת פריטים באשפה',
    AppLocale.hu => 'Kuka megőrzési ideje',
    AppLocale.id => 'Penyimpanan sampah',
    AppLocale.it => 'Conservazione del cestino',
    AppLocale.ja => 'ゴミ箱の保持期間',
    AppLocale.ko => '휴지통 보관 기간',
    AppLocale.nl => 'Prullenbak-bewaartijd',
    AppLocale.pl => 'Przechowywanie w koszu',
    AppLocale.pt => 'Retenção do lixo',
    AppLocale.ptBr => 'Retenção da lixeira',
    AppLocale.ru => 'Хранение в корзине',
    AppLocale.sl => 'Hramba v košu',
    AppLocale.th => 'ระยะเวลาเก็บในถังขยะ',
    AppLocale.tr => 'Çöp kutusu saklama süresi',
    AppLocale.uk => 'Зберігання в кошику',
    AppLocale.vi => 'Thời gian giữ trong thùng rác',
    AppLocale.zhHansCn => '回收站保留时间',
    AppLocale.zhHantTw => '垃圾桶保留時間',
  };

  static String trashRetentionSubtitle(int days) {
    if (days <= 0) {
      return switch (_locale) {
        AppLocale.en => 'Items in trash are never automatically deleted',
        AppLocale.ar => 'لا يتم حذف العناصر في سلة المهملات تلقائياً أبداً',
        AppLocale.ca =>
          'Els elements de la paperera no s\'eliminen mai automàticament',
        AppLocale.cs => 'Položky v koši se nikdy automaticky nesmažou',
        AppLocale.de => 'Elemente im Papierkorb werden nie automatisch gelöscht',
        AppLocale.eo => 'Eroj en la rubujo neniam estas aŭtomate forigitaj',
        AppLocale.es =>
          'Los elementos en la papelera nunca se borran automáticamente',
        AppLocale.eu =>
          'Zakarrontziko elementuak ez dira inoiz automatikoki ezabatzen',
        AppLocale.fa => 'موارد موجود در سطل زباله هرگز به‌طور خودکار حذف نمی‌شوند',
        AppLocale.fr =>
          'Les éléments de la corbeille ne sont jamais supprimés automatiquement',
        AppLocale.he => 'פריטים באשפה לעולם אינם נמחקים אוטומטית',
        AppLocale.hu => 'A kukában lévő elemek soha nem törlődnek automatikusan',
        AppLocale.id => 'Item di sampah tidak pernah dihapus otomatis',
        AppLocale.it =>
          'Gli elementi nel cestino non vengono mai eliminati automaticamente',
        AppLocale.ja => 'ゴミ箱の項目は自動削除されません',
        AppLocale.ko => '휴지통의 항목은 자동으로 삭제되지 않습니다',
        AppLocale.nl => 'Items in de prullenbak worden nooit automatisch verwijderd',
        AppLocale.pl => 'Elementy w koszu nigdy nie są automatycznie usuwane',
        AppLocale.pt =>
          'Os itens no lixo nunca são eliminados automaticamente',
        AppLocale.ptBr =>
          'Os itens na lixeira nunca são excluídos automaticamente',
        AppLocale.ru => 'Элементы в корзине никогда не удаляются автоматически',
        AppLocale.sl => 'Elementi v košu se nikoli samodejno ne izbrišejo',
        AppLocale.th => 'รายการในถังขยะจะไม่ถูกลบโดยอัตโนมัติ',
        AppLocale.tr => 'Çöp kutusundaki öğeler asla otomatik silinmez',
        AppLocale.uk => 'Елементи в кошику ніколи не видаляються автоматично',
        AppLocale.vi => 'Các mục trong thùng rác không bao giờ bị xóa tự động',
        AppLocale.zhHansCn => '回收站中的项目永远不会自动删除',
        AppLocale.zhHantTw => '垃圾桶中的項目永遠不會自動刪除',
      };
    }
    return switch (_locale) {
      AppLocale.en => 'Permanently delete after $days days',
      AppLocale.ar => 'الحذف نهائياً بعد $days يوماً',
      AppLocale.ca => 'Suprimeix definitivament després de $days dies',
      AppLocale.cs => 'Trvale smazat po $days dnech',
      AppLocale.de => 'Nach $days Tagen endgültig löschen',
      AppLocale.eo => 'Konstante forigi post $days tagoj',
      AppLocale.es => 'Borrar definitivamente después de $days días',
      AppLocale.eu => 'Ezabatu betiko $days egun igaro ondoren',
      AppLocale.fa => 'حذف دائمی پس از $days روز',
      AppLocale.fr => 'Supprimer définitivement après $days jours',
      AppLocale.he => 'מחיקה לצמיתות לאחר $days ימים',
      AppLocale.hu => 'Végleges törlés $days nap után',
      AppLocale.id => 'Hapus permanen setelah $days hari',
      AppLocale.it => 'Elimina definitivamente dopo $days giorni',
      AppLocale.ja => '$days日後に完全削除',
      AppLocale.ko => '$days일 후 영구 삭제',
      AppLocale.nl => 'Definitief verwijderen na $days dagen',
      AppLocale.pl => 'Usuń trwale po $days dniach',
      AppLocale.pt => 'Eliminar permanentemente após $days dias',
      AppLocale.ptBr => 'Excluir permanentemente após $days dias',
      AppLocale.ru => 'Удалять навсегда через $days дн.',
      AppLocale.sl => 'Trajno izbriši po $days dneh',
      AppLocale.th => 'ลบถาวรหลังจาก $days วัน',
      AppLocale.tr => '$days gün sonra kalıcı olarak sil',
      AppLocale.uk => 'Видаляти назавжди через $days дн.',
      AppLocale.vi => 'Xóa vĩnh viễn sau $days ngày',
      AppLocale.zhHansCn => '$days 天后永久删除',
      AppLocale.zhHantTw => '$days 天後永久刪除',
    };
  }

  static String trashRetentionOption(int days) {
    if (days <= 0) {
      return switch (_locale) {
        AppLocale.en => 'Never',
        AppLocale.ar => 'أبداً',
        AppLocale.ca => 'Mai',
        AppLocale.cs => 'Nikdy',
        AppLocale.de => 'Nie',
        AppLocale.eo => 'Neniam',
        AppLocale.es => 'Nunca',
        AppLocale.eu => 'Inoiz ez',
        AppLocale.fa => 'هرگز',
        AppLocale.fr => 'Jamais',
        AppLocale.he => 'לעולם לא',
        AppLocale.hu => 'Soha',
        AppLocale.id => 'Tidak pernah',
        AppLocale.it => 'Mai',
        AppLocale.ja => 'なし',
        AppLocale.ko => '안 함',
        AppLocale.nl => 'Nooit',
        AppLocale.pl => 'Nigdy',
        AppLocale.pt => 'Nunca',
        AppLocale.ptBr => 'Nunca',
        AppLocale.ru => 'Никогда',
        AppLocale.sl => 'Nikoli',
        AppLocale.th => 'ไม่เลย',
        AppLocale.tr => 'Asla',
        AppLocale.uk => 'Ніколи',
        AppLocale.vi => 'Không bao giờ',
        AppLocale.zhHansCn => '从不',
        AppLocale.zhHantTw => '永不',
      };
    }
    return switch (_locale) {
      AppLocale.en => '${days}d',
      AppLocale.ar => '$days ي',
      AppLocale.ca => '${days}d',
      AppLocale.cs => '$days d',
      AppLocale.de => '$days T.',
      AppLocale.eo => '${days}t',
      AppLocale.es => '${days}d',
      AppLocale.eu => '${days}e',
      AppLocale.fa => '$days روز',
      AppLocale.fr => '${days}j',
      AppLocale.he => '$days י׳',
      AppLocale.hu => '$days n',
      AppLocale.id => '${days}h',
      AppLocale.it => '${days}g',
      AppLocale.ja => '$days日',
      AppLocale.ko => '$days일',
      AppLocale.nl => '${days}d',
      AppLocale.pl => '$days d',
      AppLocale.pt => '${days}d',
      AppLocale.ptBr => '${days}d',
      AppLocale.ru => '$days д',
      AppLocale.sl => '$days d',
      AppLocale.th => '$days วัน',
      AppLocale.tr => '${days}g',
      AppLocale.uk => '$days д',
      AppLocale.vi => '${days}n',
      AppLocale.zhHansCn => '$days天',
      AppLocale.zhHantTw => '$days天',
    };
  }

  static String trashBanner(int days) {
    if (days <= 0) {
      return switch (_locale) {
        AppLocale.en => 'Automatic deletion from trash is disabled.',
        AppLocale.ar => 'تم تعطيل الحذف التلقائي من سلة المهملات.',
        AppLocale.ca =>
          'L\'eliminació automàtica de la paperera està desactivada.',
        AppLocale.cs => 'Automatické mazání z koše je vypnuto.',
        AppLocale.de => 'Automatisches Löschen aus dem Papierkorb ist deaktiviert.',
        AppLocale.eo => 'Aŭtomata forigo el la rubujo estas malŝaltita.',
        AppLocale.es =>
          'La eliminación automática de la papelera está desactivada.',
        AppLocale.eu => 'Zakarrontziko ezabatze automatikoa desgaituta dago.',
        AppLocale.fa => 'حذف خودکار از سطل زباله غیرفعال است.',
        AppLocale.fr =>
          'La suppression automatique de la corbeille est désactivée.',
        AppLocale.he => 'המחיקה האוטומטית מהאשפה מושבתת.',
        AppLocale.hu => 'Az automatikus törlés a kukából ki van kapcsolva.',
        AppLocale.id => 'Penghapusan otomatis dari sampah dinonaktifkan.',
        AppLocale.it => 'L\'eliminazione automatica dal cestino è disattivata.',
        AppLocale.ja => 'ゴミ箱の自動削除は無効です。',
        AppLocale.ko => '휴지통 자동 삭제가 비활성화되어 있습니다.',
        AppLocale.nl => 'Automatisch verwijderen uit de prullenbak is uitgeschakeld.',
        AppLocale.pl => 'Automatyczne usuwanie z kosza jest wyłączone.',
        AppLocale.pt => 'A eliminação automática do lixo está desativada.',
        AppLocale.ptBr => 'A exclusão automática da lixeira está desativada.',
        AppLocale.ru => 'Автоматическое удаление из корзины отключено.',
        AppLocale.sl => 'Samodejno brisanje iz koša je onemogočeno.',
        AppLocale.th => 'ปิดการลบอัตโนมัติจากถังขยะแล้ว',
        AppLocale.tr => 'Çöp kutusundan otomatik silme devre dışı.',
        AppLocale.uk => 'Автоматичне видалення з кошика вимкнено.',
        AppLocale.vi => 'Tính năng tự động xóa khỏi thùng rác đã tắt.',
        AppLocale.zhHansCn => '已禁用回收站自动删除。',
        AppLocale.zhHantTw => '已停用垃圾桶自動刪除。',
      };
    }
    return switch (_locale) {
      AppLocale.en =>
        'Deleted notes and folders are kept for $days days before being permanently removed.',
      AppLocale.ar =>
        'يتم الاحتفاظ بالملاحظات والمجلدات المحذوفة لمدة $days يوماً قبل إزالتها نهائياً.',
      AppLocale.ca =>
        'Les notes i carpetes suprimides es conserven $days dies abans d\'eliminar-se definitivament.',
      AppLocale.cs =>
        'Smazané poznámky a složky se uchovávají $days dní před trvalým odstraněním.',
      AppLocale.de =>
        'Gelöschte Notizen und Ordner werden $days Tage aufbewahrt, bevor sie endgültig entfernt werden.',
      AppLocale.eo =>
        'Forigitaj notoj kaj dosierujoj estas konservataj dum $days tagoj antaŭ konstanta forigo.',
      AppLocale.es =>
        'Las notas y carpetas eliminadas se conservan $days días antes de borrarse automáticamente.',
      AppLocale.eu =>
        'Ezabatutako oharrak eta karpetak $days egunez gordetzen dira betiko ezabatu aurretik.',
      AppLocale.fa =>
        'یادداشت‌ها و پوشه‌های حذف‌شده پیش از حذف دائمی به مدت $days روز نگهداری می‌شوند.',
      AppLocale.fr =>
        'Les notes et dossiers supprimés sont conservés $days jours avant suppression définitive.',
      AppLocale.he =>
        'פתקים ותיקיות שנמחקו נשמרים למשך $days ימים לפני מחיקה אוטומטית לצמיתות.',
      AppLocale.hu =>
        'A törölt jegyzetek és mappák $days napig maradnak itt végleges törlés előtt.',
      AppLocale.id =>
        'Catatan dan folder yang dihapus disimpan selama $days hari sebelum dihapus permanen.',
      AppLocale.it =>
        'Le note e le cartelle eliminate vengono conservate per $days giorni prima della rimozione definitiva.',
      AppLocale.ja => '削除されたノートとフォルダは$days日間保持された後、完全に削除されます。',
      AppLocale.ko => '삭제된 노트와 폴더는 영구 삭제되기 전 $days일 동안 보관됩니다.',
      AppLocale.nl =>
        'Verwijderde notities en mappen worden $days dagen bewaard voordat ze definitief worden verwijderd.',
      AppLocale.pl =>
        'Usunięte notatki i foldery są przechowywane przez $days dni przed trwałym usunięciem.',
      AppLocale.pt =>
        'As notas e pastas eliminadas são mantidas durante $days dias antes de serem removidas permanentemente.',
      AppLocale.ptBr =>
        'Notas e pastas excluídas são mantidas por $days dias antes da remoção permanente.',
      AppLocale.ru =>
        'Удалённые заметки и папки хранятся $days дн., после чего удаляются навсегда.',
      AppLocale.sl =>
        'Izbrisani zapiski in mape se hranijo $days dni pred trajnim izbrisom.',
      AppLocale.th => 'โน้ตและโฟลเดอร์ที่ลบจะถูกเก็บไว้ $days วันก่อนถูกลบถาวร',
      AppLocale.tr =>
        'Silinen notlar ve klasörler kalıcı olarak kaldırılmadan önce $days gün saklanır.',
      AppLocale.uk =>
        'Видалені нотатки та папки зберігаються $days дн. перед остаточним видаленням.',
      AppLocale.vi =>
        'Ghi chú và thư mục đã xóa được giữ $days ngày trước khi xóa vĩnh viễn.',
      AppLocale.zhHansCn => '已删除的笔记和文件夹将在永久移除前保留 $days 天。',
      AppLocale.zhHantTw => '已刪除的筆記和資料夾將在永久移除前保留 $days 天。',
    };
  }

  static String get trashNeverExpires => switch (_locale) {
    AppLocale.en => 'Never expires',
    AppLocale.ar => 'لا تنتهي صلاحيته',
    AppLocale.ca => 'No caduca mai',
    AppLocale.cs => 'Nikdy nevyprší',
    AppLocale.de => 'Läuft nie ab',
    AppLocale.eo => 'Neniam eksvalidiĝas',
    AppLocale.es => 'No expira',
    AppLocale.eu => 'Ez da iraungitzen',
    AppLocale.fa => 'هرگز منقضی نمی‌شود',
    AppLocale.fr => 'N\'expire jamais',
    AppLocale.he => 'ללא תפוגה',
    AppLocale.hu => 'Soha nem jár le',
    AppLocale.id => 'Tidak pernah kedaluwarsa',
    AppLocale.it => 'Non scade mai',
    AppLocale.ja => '無期限',
    AppLocale.ko => '만료 안 됨',
    AppLocale.nl => 'Verloopt nooit',
    AppLocale.pl => 'Nigdy nie wygasa',
    AppLocale.pt => 'Nunca expira',
    AppLocale.ptBr => 'Nunca expira',
    AppLocale.ru => 'Бессрочно',
    AppLocale.sl => 'Nikoli ne poteče',
    AppLocale.th => 'ไม่มีวันหมดอายุ',
    AppLocale.tr => 'Süresi dolmaz',
    AppLocale.uk => 'Безстроково',
    AppLocale.vi => 'Không hết hạn',
    AppLocale.zhHansCn => '永不过期',
    AppLocale.zhHantTw => '永不過期',
  };

  static String trashFolderNotesCount(int count) {
    if (count == 0) {
      return switch (_locale) {
        AppLocale.en => 'Empty folder',
        AppLocale.ar => 'مجلد فارغ',
        AppLocale.ca => 'Carpeta buida',
        AppLocale.cs => 'Prázdná složka',
        AppLocale.de => 'Leerer Ordner',
        AppLocale.eo => 'Malplena dosierujo',
        AppLocale.es => 'Carpeta vacía',
        AppLocale.eu => 'Karpeta hutsa',
        AppLocale.fa => 'پوشه خالی',
        AppLocale.fr => 'Dossier vide',
        AppLocale.he => 'תיקייה ריקה',
        AppLocale.hu => 'Üres mappa',
        AppLocale.id => 'Folder kosong',
        AppLocale.it => 'Cartella vuota',
        AppLocale.ja => '空のフォルダ',
        AppLocale.ko => '빈 폴더',
        AppLocale.nl => 'Lege map',
        AppLocale.pl => 'Pusty folder',
        AppLocale.pt => 'Pasta vazia',
        AppLocale.ptBr => 'Pasta vazia',
        AppLocale.ru => 'Пустая папка',
        AppLocale.sl => 'Prazna mapa',
        AppLocale.th => 'โฟลเดอร์ว่าง',
        AppLocale.tr => 'Boş klasör',
        AppLocale.uk => 'Порожня папка',
        AppLocale.vi => 'Thư mục trống',
        AppLocale.zhHansCn => '空文件夹',
        AppLocale.zhHantTw => '空資料夾',
      };
    }
    if (count == 1) {
      return switch (_locale) {
        AppLocale.en => '1 note',
        AppLocale.ar => 'ملاحظة واحدة',
        AppLocale.ca => '1 nota',
        AppLocale.cs => '1 poznámka',
        AppLocale.de => '1 Notiz',
        AppLocale.eo => '1 noto',
        AppLocale.es => '1 nota',
        AppLocale.eu => 'Ohar 1',
        AppLocale.fa => '۱ یادداشت',
        AppLocale.fr => '1 note',
        AppLocale.he => 'פתק אחד',
        AppLocale.hu => '1 jegyzet',
        AppLocale.id => '1 catatan',
        AppLocale.it => '1 nota',
        AppLocale.ja => '1件のノート',
        AppLocale.ko => '노트 1개',
        AppLocale.nl => '1 notitie',
        AppLocale.pl => '1 notatka',
        AppLocale.pt => '1 nota',
        AppLocale.ptBr => '1 nota',
        AppLocale.ru => '1 заметка',
        AppLocale.sl => '1 zapisek',
        AppLocale.th => '1 โน้ต',
        AppLocale.tr => '1 not',
        AppLocale.uk => '1 нотатка',
        AppLocale.vi => '1 ghi chú',
        AppLocale.zhHansCn => '1 篇笔记',
        AppLocale.zhHantTw => '1 篇筆記',
      };
    }
    return switch (_locale) {
      AppLocale.en => '$count notes',
      AppLocale.ar => '$count ملاحظات',
      AppLocale.ca => '$count notes',
      AppLocale.cs => '$count poznámek',
      AppLocale.de => '$count Notizen',
      AppLocale.eo => '$count notoj',
      AppLocale.es => '$count notas',
      AppLocale.eu => '$count ohar',
      AppLocale.fa => '$count یادداشت',
      AppLocale.fr => '$count notes',
      AppLocale.he => '$count פתקים',
      AppLocale.hu => '$count jegyzet',
      AppLocale.id => '$count catatan',
      AppLocale.it => '$count note',
      AppLocale.ja => '$count件のノート',
      AppLocale.ko => '노트 $count개',
      AppLocale.nl => '$count notities',
      AppLocale.pl => '$count notatek',
      AppLocale.pt => '$count notas',
      AppLocale.ptBr => '$count notas',
      AppLocale.ru => '$count заметок',
      AppLocale.sl => '$count zapiskov',
      AppLocale.th => '$count โน้ต',
      AppLocale.tr => '$count not',
      AppLocale.uk => '$count нотаток',
      AppLocale.vi => '$count ghi chú',
      AppLocale.zhHansCn => '$count 篇笔记',
      AppLocale.zhHantTw => '$count 篇筆記',
    };
  }

  static String get exportMenuTitle => switch (_locale) {
    AppLocale.en => 'Export',
    AppLocale.ar => 'تصدير',
    AppLocale.ca => 'Exporta',
    AppLocale.cs => 'Exportovat',
    AppLocale.de => 'Exportieren',
    AppLocale.eo => 'Eksporti',
    AppLocale.es => 'Exportar',
    AppLocale.eu => 'Esportatu',
    AppLocale.fa => 'خروجی گرفتن',
    AppLocale.fr => 'Exporter',
    AppLocale.he => 'ייצוא',
    AppLocale.hu => 'Exportálás',
    AppLocale.id => 'Ekspor',
    AppLocale.it => 'Esporta',
    AppLocale.ja => 'エクスポート',
    AppLocale.ko => '내보내기',
    AppLocale.nl => 'Exporteren',
    AppLocale.pl => 'Eksportuj',
    AppLocale.pt => 'Exportar',
    AppLocale.ptBr => 'Exportar',
    AppLocale.ru => 'Экспорт',
    AppLocale.sl => 'Izvozi',
    AppLocale.th => 'ส่งออก',
    AppLocale.tr => 'Dışa aktar',
    AppLocale.uk => 'Експорт',
    AppLocale.vi => 'Xuất',
    AppLocale.zhHansCn => '导出',
    AppLocale.zhHantTw => '匯出',
  };

  static String get mergeSelectedInOneImage => switch (_locale) {
    AppLocale.en => 'Combine pages into one PNG image',
    AppLocale.ar => 'دمج الصفحات في صورة PNG واحدة',
    AppLocale.ca => 'Combina les pàgines en una sola imatge PNG',
    AppLocale.cs => 'Spojit stránky do jednoho obrázku PNG',
    AppLocale.de => 'Seiten zu einem PNG-Bild zusammenfügen',
    AppLocale.eo => 'Kunigi paĝojn en unu PNG-bildon',
    AppLocale.es => 'Unir páginas en una sola imagen PNG',
    AppLocale.eu => 'Batu orrialdeak PNG irudi bakarrean',
    AppLocale.fa => 'ادغام صفحه‌ها در یک تصویر PNG',
    AppLocale.fr => 'Fusionner les pages en une seule image PNG',
    AppLocale.he => 'אחד עמודים לתמונת PNG אחת',
    AppLocale.hu => 'Oldalak egyesítése egy PNG-képbe',
    AppLocale.id => 'Gabungkan halaman ke satu gambar PNG',
    AppLocale.it => 'Unisci le pagine in una sola immagine PNG',
    AppLocale.ja => 'ページを1枚のPNG画像に結合',
    AppLocale.ko => '페이지를 하나의 PNG 이미지로 합치기',
    AppLocale.nl => 'Pagina\'s samenvoegen tot één PNG-afbeelding',
    AppLocale.pl => 'Połącz strony w jeden obraz PNG',
    AppLocale.pt => 'Juntar páginas numa única imagem PNG',
    AppLocale.ptBr => 'Unir páginas em uma única imagem PNG',
    AppLocale.ru => 'Объединить страницы в одно PNG-изображение',
    AppLocale.sl => 'Združi strani v eno sliko PNG',
    AppLocale.th => 'รวมหน้าเป็นภาพ PNG เดียว',
    AppLocale.tr => 'Sayfaları tek bir PNG görselinde birleştir',
    AppLocale.uk => 'Об\'єднати сторінки в одне PNG-зображення',
    AppLocale.vi => 'Gộp các trang thành một ảnh PNG',
    AppLocale.zhHansCn => '将页面合并为一张 PNG 图片',
    AppLocale.zhHantTw => '將頁面合併為一張 PNG 圖片',
  };

  static String pngExportSaved(int count) {
    if (count <= 1) {
      return switch (_locale) {
        AppLocale.en => 'PNG saved to Gallery (Evoru)',
        AppLocale.ar => 'تم حفظ PNG في المعرض (Evoru)',
        AppLocale.ca => 'PNG desat a la Galeria (Evoru)',
        AppLocale.cs => 'PNG uloženo do Galerie (Evoru)',
        AppLocale.de => 'PNG in der Galerie gespeichert (Evoru)',
        AppLocale.eo => 'PNG konservita en Galerio (Evoru)',
        AppLocale.es => 'PNG guardado en Galería (Evoru)',
        AppLocale.eu => 'PNG Galerian gordeta (Evoru)',
        AppLocale.fa => 'تصویر PNG در گالری (Evoru) ذخیره شد',
        AppLocale.fr => 'PNG enregistré dans la Galerie (Evoru)',
        AppLocale.he => 'תמונת PNG נשמרה בגלריה (Evoru)',
        AppLocale.hu => 'PNG mentve a Galériába (Evoru)',
        AppLocale.id => 'PNG disimpan ke Galeri (Evoru)',
        AppLocale.it => 'PNG salvato nella Galleria (Evoru)',
        AppLocale.ja => 'PNGをギャラリーに保存しました (Evoru)',
        AppLocale.ko => 'PNG가 갤러리에 저장되었습니다 (Evoru)',
        AppLocale.nl => 'PNG opgeslagen in Galerij (Evoru)',
        AppLocale.pl => 'Zapisano PNG w Galerii (Evoru)',
        AppLocale.pt => 'PNG guardado na Galeria (Evoru)',
        AppLocale.ptBr => 'PNG salvo na Galeria (Evoru)',
        AppLocale.ru => 'PNG сохранён в Галерею (Evoru)',
        AppLocale.sl => 'PNG shranjen v Galerijo (Evoru)',
        AppLocale.th => 'บันทึก PNG ไปยังแกลเลอรีแล้ว (Evoru)',
        AppLocale.tr => 'PNG Galeriye kaydedildi (Evoru)',
        AppLocale.uk => 'PNG збережено в Галерею (Evoru)',
        AppLocale.vi => 'Đã lưu PNG vào Thư viện (Evoru)',
        AppLocale.zhHansCn => 'PNG 已保存到相册 (Evoru)',
        AppLocale.zhHantTw => 'PNG 已儲存至相簿 (Evoru)',
      };
    }
    return switch (_locale) {
      AppLocale.en => '$count PNG images saved to Gallery (Evoru)',
      AppLocale.ar => 'تم حفظ $count صور PNG في المعرض (Evoru)',
      AppLocale.ca => '$count imatges PNG desades a la Galeria (Evoru)',
      AppLocale.cs => '$count obrázků PNG uloženo do Galerie (Evoru)',
      AppLocale.de => '$count PNG-Bilder in der Galerie gespeichert (Evoru)',
      AppLocale.eo => '$count PNG-bildoj konservitaj en Galerio (Evoru)',
      AppLocale.es => '$count imágenes PNG guardadas en Galería (Evoru)',
      AppLocale.eu => '$count PNG irudi Galerian gordeta (Evoru)',
      AppLocale.fa => '$count تصویر PNG در گالری (Evoru) ذخیره شد',
      AppLocale.fr => '$count images PNG enregistrées dans la Galerie (Evoru)',
      AppLocale.he => '$count תמונות PNG נשמרו בגלריה (Evoru)',
      AppLocale.hu => '$count PNG-kép mentve a Galériába (Evoru)',
      AppLocale.id => '$count gambar PNG disimpan ke Galeri (Evoru)',
      AppLocale.it => '$count immagini PNG salvate nella Galleria (Evoru)',
      AppLocale.ja => '$count枚のPNG画像をギャラリーに保存しました (Evoru)',
      AppLocale.ko => 'PNG 이미지 $count개가 갤러리에 저장되었습니다 (Evoru)',
      AppLocale.nl => '$count PNG-afbeeldingen opgeslagen in Galerij (Evoru)',
      AppLocale.pl => 'Zapisano $count obrazów PNG w Galerii (Evoru)',
      AppLocale.pt => '$count imagens PNG guardadas na Galeria (Evoru)',
      AppLocale.ptBr => '$count imagens PNG salvas na Galeria (Evoru)',
      AppLocale.ru => '$count PNG сохранено в Галерею (Evoru)',
      AppLocale.sl => '$count slik PNG shranjenih v Galerijo (Evoru)',
      AppLocale.th => 'บันทึกภาพ PNG $count ภาพไปยังแกลเลอรีแล้ว (Evoru)',
      AppLocale.tr => '$count PNG görseli Galeriye kaydedildi (Evoru)',
      AppLocale.uk => '$count PNG збережено в Галерею (Evoru)',
      AppLocale.vi => 'Đã lưu $count ảnh PNG vào Thư viện (Evoru)',
      AppLocale.zhHansCn => '已保存 $count 张 PNG 图片到相册 (Evoru)',
      AppLocale.zhHantTw => '已儲存 $count 張 PNG 圖片至相簿 (Evoru)',
    };
  }

  static String pngExportPartial(int saved, int failed) => switch (_locale) {
    AppLocale.en => '$saved PNGs exported ($failed failed)',
    AppLocale.ar => 'تم تصدير $saved صور PNG (فشل $failed)',
    AppLocale.ca => '$saved PNG exportats ($failed amb error)',
    AppLocale.cs => 'Exportováno $saved PNG ($failed selhalo)',
    AppLocale.de => '$saved PNGs exportiert ($failed fehlgeschlagen)',
    AppLocale.eo => '$saved PNG eksportitaj ($failed malsukcesis)',
    AppLocale.es => '$saved PNG exportados ($failed con error)',
    AppLocale.eu => '$saved PNG esportatuta ($failed huts egin du)',
    AppLocale.fa => '$saved تصویر PNG خروجی گرفته شد ($failed ناموفق)',
    AppLocale.fr => '$saved PNG exportés ($failed en échec)',
    AppLocale.he => '$saved קובצי PNG יוצאו ($failed נכשלו)',
    AppLocale.hu => '$saved PNG exportálva ($failed sikertelen)',
    AppLocale.id => '$saved PNG diekspor ($failed gagal)',
    AppLocale.it => '$saved PNG esportati ($failed non riusciti)',
    AppLocale.ja => '$saved枚のPNGをエクスポートしました ($failed件失敗)',
    AppLocale.ko => 'PNG $saved개 내보냄 ($failed개 실패)',
    AppLocale.nl => '$saved PNG\'s geëxporteerd ($failed mislukt)',
    AppLocale.pl => 'Wyeksportowano $saved PNG ($failed nieudanych)',
    AppLocale.pt => '$saved PNG exportados ($failed falharam)',
    AppLocale.ptBr => '$saved PNGs exportados ($failed falharam)',
    AppLocale.ru => 'Экспортировано $saved PNG (ошибок: $failed)',
    AppLocale.sl => 'Izvoženih $saved PNG ($failed neuspešnih)',
    AppLocale.th => 'ส่งออก PNG แล้ว $saved ภาพ (ล้มเหลว $failed)',
    AppLocale.tr => '$saved PNG dışa aktarıldı ($failed başarısız)',
    AppLocale.uk => 'Експортовано $saved PNG (помилок: $failed)',
    AppLocale.vi => 'Đã xuất $saved PNG ($failed lỗi)',
    AppLocale.zhHansCn => '已导出 $saved 张 PNG（$failed 张失败）',
    AppLocale.zhHantTw => '已匯出 $saved 張 PNG（$failed 張失敗）',
  };

  static String get pngExportFailed => switch (_locale) {
    AppLocale.en => 'Failed to export PNG image',
    AppLocale.ar => 'فشل تصدير صورة PNG',
    AppLocale.ca => 'No s\'ha pogut exportar la imatge PNG',
    AppLocale.cs => 'Export obrázku PNG se nezdařil',
    AppLocale.de => 'PNG-Bild konnte nicht exportiert werden',
    AppLocale.eo => 'Malsukcesis eksporti PNG-bildon',
    AppLocale.es => 'No se pudo exportar la imagen PNG',
    AppLocale.eu => 'Ezin izan da PNG irudia esportatu',
    AppLocale.fa => 'خروجی گرفتن تصویر PNG ناموفق بود',
    AppLocale.fr => 'Impossible d\'exporter l\'image PNG',
    AppLocale.he => 'ייצוא תמונת ה-PNG נכשל',
    AppLocale.hu => 'A PNG-kép exportálása sikertelen',
    AppLocale.id => 'Gagal mengekspor gambar PNG',
    AppLocale.it => 'Impossibile esportare l\'immagine PNG',
    AppLocale.ja => 'PNG画像のエクスポートに失敗しました',
    AppLocale.ko => 'PNG 이미지 내보내기에 실패했습니다',
    AppLocale.nl => 'Exporteren van PNG-afbeelding mislukt',
    AppLocale.pl => 'Nie udało się wyeksportować obrazu PNG',
    AppLocale.pt => 'Não foi possível exportar a imagem PNG',
    AppLocale.ptBr => 'Falha ao exportar a imagem PNG',
    AppLocale.ru => 'Не удалось экспортировать PNG-изображение',
    AppLocale.sl => 'Izvoz slike PNG ni uspel',
    AppLocale.th => 'ส่งออกภาพ PNG ไม่สำเร็จ',
    AppLocale.tr => 'PNG görseli dışa aktarılamadı',
    AppLocale.uk => 'Не вдалося експортувати PNG-зображення',
    AppLocale.vi => 'Không thể xuất ảnh PNG',
    AppLocale.zhHansCn => '导出 PNG 图片失败',
    AppLocale.zhHantTw => '匯出 PNG 圖片失敗',
  };

  static String get imageLock => switch (_locale) {
    AppLocale.en => 'Lock',
    AppLocale.ar => 'قفل',
    AppLocale.ca => 'Bloqueja',
    AppLocale.cs => 'Zamknout',
    AppLocale.de => 'Sperren',
    AppLocale.eo => 'Ŝlosi',
    AppLocale.es => 'Bloquear',
    AppLocale.eu => 'Blokeatu',
    AppLocale.fa => 'قفل کردن',
    AppLocale.fr => 'Verrouiller',
    AppLocale.he => 'נעילה',
    AppLocale.hu => 'Zárolás',
    AppLocale.id => 'Kunci',
    AppLocale.it => 'Blocca',
    AppLocale.ja => 'ロック',
    AppLocale.ko => '잠금',
    AppLocale.nl => 'Vergrendelen',
    AppLocale.pl => 'Zablokuj',
    AppLocale.pt => 'Bloquear',
    AppLocale.ptBr => 'Bloquear',
    AppLocale.ru => 'Заблокировать',
    AppLocale.sl => 'Zakleni',
    AppLocale.th => 'ล็อก',
    AppLocale.tr => 'Kilitle',
    AppLocale.uk => 'Заблокувати',
    AppLocale.vi => 'Khóa',
    AppLocale.zhHansCn => '锁定',
    AppLocale.zhHantTw => '鎖定',
  };

  static String get imageUnlock => switch (_locale) {
    AppLocale.en => 'Unlock',
    AppLocale.ar => 'إلغاء القفل',
    AppLocale.ca => 'Desbloqueja',
    AppLocale.cs => 'Odemknout',
    AppLocale.de => 'Entsperren',
    AppLocale.eo => 'Malŝlosi',
    AppLocale.es => 'Desbloquear',
    AppLocale.eu => 'Desblokeatu',
    AppLocale.fa => 'باز کردن قفل',
    AppLocale.fr => 'Déverrouiller',
    AppLocale.he => 'ביטול נעילה',
    AppLocale.hu => 'Feloldás',
    AppLocale.id => 'Buka kunci',
    AppLocale.it => 'Sblocca',
    AppLocale.ja => 'ロック解除',
    AppLocale.ko => '잠금 해제',
    AppLocale.nl => 'Ontgrendelen',
    AppLocale.pl => 'Odblokuj',
    AppLocale.pt => 'Desbloquear',
    AppLocale.ptBr => 'Desbloquear',
    AppLocale.ru => 'Разблокировать',
    AppLocale.sl => 'Odkleni',
    AppLocale.th => 'ปลดล็อก',
    AppLocale.tr => 'Kilidi aç',
    AppLocale.uk => 'Розблокувати',
    AppLocale.vi => 'Mở khóa',
    AppLocale.zhHansCn => '解锁',
    AppLocale.zhHantTw => '解鎖',
  };

  static String get saveFailedExiting => switch (_locale) {
    AppLocale.en => 'Could not save right now; leaving note safely',
    AppLocale.ar => 'تعذر الحفظ الآن؛ جاري الخروج من الملاحظة بأمان',
    AppLocale.ca => 'No s\'ha pogut desar ara; sortint de la nota',
    AppLocale.cs => 'Nyní nelze uložit; bezpečně opouštím poznámku',
    AppLocale.de => 'Speichern derzeit nicht möglich; Notiz wird sicher verlassen',
    AppLocale.eo => 'Ne eblis konservi nun; sekure forlasante noton',
    AppLocale.es => 'No se pudo guardar; saliendo sin bloquear la nota',
    AppLocale.eu => 'Ezin izan da gorde orain; oharretik segurtasunez irteten',
    AppLocale.fa => 'ذخیره اکنون ممکن نشد؛ خروج ایمن از یادداشت',
    AppLocale.fr => 'Impossible d\'enregistrer maintenant ; sortie en sécurité',
    AppLocale.he => 'השמירה נכשלה; יוצא מהפתק',
    AppLocale.hu => 'Most nem sikerült menteni; biztonságos kilépés a jegyzetből',
    AppLocale.id => 'Tidak dapat menyimpan saat ini; keluar dengan aman',
    AppLocale.it => 'Impossibile salvare ora; uscita sicura dalla nota',
    AppLocale.ja => '現在保存できませんでした。安全にノートを閉じます',
    AppLocale.ko => '지금 저장할 수 없어 노트를 안전하게 종료합니다',
    AppLocale.nl => 'Kan nu niet opslaan; notitie veilig verlaten',
    AppLocale.pl => 'Nie można teraz zapisać; bezpieczne wychodzenie z notatki',
    AppLocale.pt => 'Não foi possível guardar agora; a sair em segurança',
    AppLocale.ptBr => 'Não foi possível salvar agora; saindo com segurança',
    AppLocale.ru => 'Не удалось сохранить сейчас; безопасный выход из заметки',
    AppLocale.sl => 'Trenutno ni mogoče shraniti; varen izhod iz zapiska',
    AppLocale.th => 'ไม่สามารถบันทึกได้ในขณะนี้ กำลังออกจากโน้ตอย่างปลอดภัย',
    AppLocale.tr => 'Şu anda kaydedilemedi; nottan güvenle çıkılıyor',
    AppLocale.uk => 'Не вдалося зберегти зараз; безпечний вихід із нотатки',
    AppLocale.vi => 'Không thể lưu lúc này; đang thoát ghi chú an toàn',
    AppLocale.zhHansCn => '当前无法保存；正在安全退出笔记',
    AppLocale.zhHantTw => '目前無法儲存；正在安全離開筆記',
  };

  static String get alwaysShowImageLockTitle => switch (_locale) {
    AppLocale.en => 'Always show image lock icon',
    AppLocale.ar => 'إظهار أيقونة قفل الصورة دائماً',
    AppLocale.ca => 'Mostra sempre la icona de bloqueig d\'imatge',
    AppLocale.cs => 'Vždy zobrazovat ikonu zámku obrázku',
    AppLocale.de => 'Bildsperr-Symbol immer anzeigen',
    AppLocale.eo => 'Ĉiam montri bildo-ŝlosan ikonon',
    AppLocale.es => 'Mostrar siempre el candado en imágenes bloqueadas',
    AppLocale.eu => 'Erakutsi beti irudi blokeatuaren giltzarrapoa',
    AppLocale.fa => 'نمایش همیشگی آیکون قفل تصویر',
    AppLocale.fr => 'Toujours afficher le cadenas des images verrouillées',
    AppLocale.he => 'הצג תמיד את סמל הנעילה על תמונות נעולות',
    AppLocale.hu => 'Képzárolás ikon mindig látható',
    AppLocale.id => 'Selalu tampilkan ikon kunci gambar',
    AppLocale.it => 'Mostra sempre il lucchetto sulle immagini bloccate',
    AppLocale.ja => 'ロックされた画像の鍵アイコンを常に表示',
    AppLocale.ko => '잠긴 이미지의 잠금 아이콘 항상 표시',
    AppLocale.nl => 'Slotpictogram op vergrendelde afbeeldingen altijd tonen',
    AppLocale.pl => 'Zawsze pokazuj ikonę kłódki na zablokowanych obrazach',
    AppLocale.pt => 'Mostrar sempre o cadeado em imagens bloqueadas',
    AppLocale.ptBr => 'Mostrar sempre o cadeado em imagens bloqueadas',
    AppLocale.ru => 'Всегда показывать значок замка на заблокированных изображениях',
    AppLocale.sl => 'Vedno prikaži ikono ključavnice na zaklenjenih slikah',
    AppLocale.th => 'แสดงไอคอนล็อกบนรูปภาพที่ล็อกไว้เสมอ',
    AppLocale.tr => 'Kilitli görsellerde kilit simgesini her zaman göster',
    AppLocale.uk => 'Завжди показувати значок замка на заблокованих зображеннях',
    AppLocale.vi => 'Luôn hiển thị biểu tượng khóa trên ảnh đã khóa',
    AppLocale.zhHansCn => '始终显示已锁定图片的锁图标',
    AppLocale.zhHantTw => '始終顯示已鎖定圖片的鎖定圖示',
  };

  static String get alwaysShowImageLockSubtitle => switch (_locale) {
    AppLocale.en =>
      'Show the unlock badge on locked images with any tool so you can unlock in one tap',
    AppLocale.ar =>
      'عرض شارة إلغاء القفل على الصور المقفلة مع أي أداة لفتحها بنقرة واحدة',
    AppLocale.ca =>
      'Mostra el botó de desbloqueig amb qualsevol eina per desbloquejar amb un sol toc',
    AppLocale.cs =>
      'Zobrazí odznak odemknutí s jakýmkoli nástrojem pro odemknutí jedním klepnutím',
    AppLocale.de =>
      'Entsperr-Symbol bei jedem Werkzeug anzeigen, um mit einem Tippen zu entsperren',
    AppLocale.eo =>
      'Montri la malŝlosan butonon kun ajna ilo por malŝlosi per unu tuŝo',
    AppLocale.es =>
      'Muestra el botón de candado sin cambiar a Selección para desbloquear con un toque',
    AppLocale.eu =>
      'Erakutsi desblokeatzeko botoia edozein tresnarekin ukitu bakarrean desblokeatzeko',
    AppLocale.fa =>
      'نمایش دکمه باز کردن قفل با هر ابزاری برای باز کردن با یک لمس',
    AppLocale.fr =>
      'Affiche le cadenas quel que soit l\'outil actif pour déverrouiller en un toucher',
    AppLocale.he =>
      'מציג את כפתור הנעילה בכל כלי כדי לאפשר ביטול נעילה בהקשה אחת',
    AppLocale.hu =>
      'Bármely eszköznél megjeleníti a lakatot az egyérintéses feloldáshoz',
    AppLocale.id =>
      'Tampilkan tombol buka kunci dengan alat apa pun agar bisa dibuka dengan satu ketukan',
    AppLocale.it =>
      'Mostra il pulsante di sblocco con qualsiasi strumento per sbloccare con un tocco',
    AppLocale.ja => '選択ツールに切り替えず、どのツールでもワンタップでロック解除できます',
    AppLocale.ko => '선택 도구로 전환하지 않고 어떤 도구에서도 한 번 탭해 잠금을 해제합니다',
    AppLocale.nl =>
      'Toon het slotje bij elk hulpmiddel om met één tik te ontgrendelen',
    AppLocale.pl =>
      'Pokazuje przycisk odblokowania przy każdym narzędziu, aby odblokować jednym dotknięciem',
    AppLocale.pt =>
      'Mostra o botão de desbloqueio com qualquer ferramenta para desbloquear num toque',
    AppLocale.ptBr =>
      'Mostra o botão de desbloqueio com qualquer ferramenta para desbloquear com um toque',
    AppLocale.ru =>
      'Показывать кнопку замка при любом инструменте, чтобы разблокировать в одно касание',
    AppLocale.sl =>
      'Prikaže gumb za odklepanje pri katerem koli orodju za odklep z enim dotikom',
    AppLocale.th =>
      'แสดงปุ่มปลดล็อกในทุกเครื่องมือเพื่อให้ปลดล็อกได้ด้วยการแตะครั้งเดียว',
    AppLocale.tr =>
      'Tek dokunuşla kilidi açmak için her araçta kilit simgesini gösterir',
    AppLocale.uk =>
      'Показувати кнопку замка з будь-яким інструментом для розблокування одним дотиком',
    AppLocale.vi =>
      'Hiển thị nút mở khóa với mọi công cụ để mở khóa chỉ bằng một chạm',
    AppLocale.zhHansCn => '使用任意工具时都显示解锁按钮，一键即可解锁',
    AppLocale.zhHantTw => '使用任何工具時都顯示解鎖按鈕，點一下即可解鎖',
  };

  static String get copy => switch (_locale) {
    AppLocale.en => 'Copy',
    AppLocale.ar => 'نسخ',
    AppLocale.ca => 'Copia',
    AppLocale.cs => 'Kopírovat',
    AppLocale.de => 'Kopieren',
    AppLocale.eo => 'Kopii',
    AppLocale.es => 'Copiar',
    AppLocale.eu => 'Kopiatu',
    AppLocale.fa => 'کپی',
    AppLocale.fr => 'Copier',
    AppLocale.he => 'העתקה',
    AppLocale.hu => 'Másolás',
    AppLocale.id => 'Salin',
    AppLocale.it => 'Copia',
    AppLocale.ja => 'コピー',
    AppLocale.ko => '복사',
    AppLocale.nl => 'Kopiëren',
    AppLocale.pl => 'Kopiuj',
    AppLocale.pt => 'Copiar',
    AppLocale.ptBr => 'Copiar',
    AppLocale.ru => 'Копировать',
    AppLocale.sl => 'Kopiraj',
    AppLocale.th => 'คัดลอก',
    AppLocale.tr => 'Kopyala',
    AppLocale.uk => 'Копіювати',
    AppLocale.vi => 'Sao chép',
    AppLocale.zhHansCn => '复制',
    AppLocale.zhHantTw => '複製',
  };

  static String get paste => switch (_locale) {
    AppLocale.en => 'Paste',
    AppLocale.ar => 'لصق',
    AppLocale.ca => 'Enganxa',
    AppLocale.cs => 'Vložit',
    AppLocale.de => 'Einfügen',
    AppLocale.eo => 'Alglui',
    AppLocale.es => 'Pegar',
    AppLocale.eu => 'Itsatsi',
    AppLocale.fa => 'چسباندن',
    AppLocale.fr => 'Coller',
    AppLocale.he => 'הדבקה',
    AppLocale.hu => 'Beillesztés',
    AppLocale.id => 'Tempel',
    AppLocale.it => 'Incolla',
    AppLocale.ja => '貼り付け',
    AppLocale.ko => '붙여넣기',
    AppLocale.nl => 'Plakken',
    AppLocale.pl => 'Wklej',
    AppLocale.pt => 'Colar',
    AppLocale.ptBr => 'Colar',
    AppLocale.ru => 'Вставить',
    AppLocale.sl => 'Prilepi',
    AppLocale.th => 'วาง',
    AppLocale.tr => 'Yapıştır',
    AppLocale.uk => 'Вставити',
    AppLocale.vi => 'Dán',
    AppLocale.zhHansCn => '粘贴',
    AppLocale.zhHantTw => '貼上',
  };

  static String get copiedToClipboard => switch (_locale) {
    AppLocale.en => 'Copied to clipboard',
    AppLocale.ar => 'تم النسخ إلى الحافظة',
    AppLocale.ca => 'Copiat al porta-retalls',
    AppLocale.cs => 'Zkopírováno do schránky',
    AppLocale.de => 'In die Zwischenablage kopiert',
    AppLocale.eo => 'Kopiita al la tondejo',
    AppLocale.es => 'Copiado al portapapeles',
    AppLocale.eu => 'Arbelera kopiatuta',
    AppLocale.fa => 'در کلیپ‌بورد کپی شد',
    AppLocale.fr => 'Copié dans le presse-papiers',
    AppLocale.he => 'הועתק ללוח',
    AppLocale.hu => 'Vágólapra másolva',
    AppLocale.id => 'Disalin ke papan klip',
    AppLocale.it => 'Copiato negli appunti',
    AppLocale.ja => 'クリップボードにコピーしました',
    AppLocale.ko => '클립보드에 복사되었습니다',
    AppLocale.nl => 'Gekopieerd naar klembord',
    AppLocale.pl => 'Skopiowano do schowka',
    AppLocale.pt => 'Copiado para a área de transferência',
    AppLocale.ptBr => 'Copiado para a área de transferência',
    AppLocale.ru => 'Скопировано в буфер обмена',
    AppLocale.sl => 'Kopirano v odložišče',
    AppLocale.th => 'คัดลอกไปยังคลิปบอร์ดแล้ว',
    AppLocale.tr => 'Panoya kopyalandı',
    AppLocale.uk => 'Скопійовано до буфера обміну',
    AppLocale.vi => 'Đã sao chép vào khay nhớ tạm',
    AppLocale.zhHansCn => '已复制到剪贴板',
    AppLocale.zhHantTw => '已複製到剪貼簿',
  };

  static String get clipboardTooLarge => switch (_locale) {
    AppLocale.en => 'Selection is too large to copy into memory',
    AppLocale.ar => 'التحديد كبير جداً للنسخ إلى الذاكرة',
    AppLocale.ca => 'La selecció és massa gran per copiar-la',
    AppLocale.cs => 'Výběr je příliš velký pro zkopírování do paměti',
    AppLocale.de => 'Die Auswahl ist zu groß zum Kopieren',
    AppLocale.eo => 'La elekto estas tro granda por kopii',
    AppLocale.es => 'La selección es demasiado grande para copiar',
    AppLocale.eu => 'Hautapena handiegia da kopiatzeko',
    AppLocale.fa => 'موارد انتخاب‌شده برای کپی بیش از حد بزرگ است',
    AppLocale.fr => 'La sélection est trop volumineuse pour être copiée',
    AppLocale.he => 'הבחירה גדולה מדי להעתקה לזיכרון',
    AppLocale.hu => 'A kijelölés túl nagy a másoláshoz',
    AppLocale.id => 'Pilihan terlalu besar untuk disalin ke memori',
    AppLocale.it => 'La selezione è troppo grande per essere copiata',
    AppLocale.ja => '選択範囲が大きすぎるためコピーできません',
    AppLocale.ko => '선택 항목이 너무 커서 복사할 수 없습니다',
    AppLocale.nl => 'Selectie is te groot om te kopiëren',
    AppLocale.pl => 'Zaznaczenie jest zbyt duże, aby je skopiować',
    AppLocale.pt => 'A seleção é demasiado grande para copiar',
    AppLocale.ptBr => 'A seleção é grande demais para copiar',
    AppLocale.ru => 'Выделение слишком велико для копирования',
    AppLocale.sl => 'Izbira je prevelika za kopiranje',
    AppLocale.th => 'สิ่งที่เลือกมีขนาดใหญ่เกินกว่าจะคัดลอก',
    AppLocale.tr => 'Seçim belleğe kopyalamak için çok büyük',
    AppLocale.uk => 'Виділення занадто велике для копіювання',
    AppLocale.vi => 'Vùng chọn quá lớn để sao chép',
    AppLocale.zhHansCn => '所选内容过大，无法复制到内存',
    AppLocale.zhHantTw => '選取範圍過大，無法複製到記憶體',
  };

  static String get clipboardSkippedImagesWhiteboard => switch (_locale) {
    AppLocale.en => 'Images were skipped on Infinite Whiteboard',
    AppLocale.ar => 'تم تخطي الصور في السبورة اللانهائية',
    AppLocale.ca => 'S\'han omès les imatges a la pissarra infinita',
    AppLocale.cs => 'Obrázky byly na nekonečné tabuli přeskočeny',
    AppLocale.de => 'Bilder wurden auf dem endlosen Whiteboard übersprungen',
    AppLocale.eo => 'Bildoj estis preterpasitaj en la senfina tabulo',
    AppLocale.es => 'Se omitieron las imágenes en la pizarra infinita',
    AppLocale.eu => 'Irudiak alde batera utzi dira arbel infinituan',
    AppLocale.fa => 'تصاویر در تخته بی‌نهایت نادیده گرفته شدند',
    AppLocale.fr => 'Les images ont été ignorées sur le tableau infini',
    AppLocale.he => 'דילגנו על תמונות בלוח האינסופי',
    AppLocale.hu => 'A képek kimaradtak a végtelen táblán',
    AppLocale.id => 'Gambar dilewati di Papan Tulis Tanpa Batas',
    AppLocale.it => 'Le immagini sono state omesse sulla lavagna infinita',
    AppLocale.ja => '無限ホワイトボードでは画像はスキップされました',
    AppLocale.ko => '무한 화이트보드에서는 이미지가 건너뛰어졌습니다',
    AppLocale.nl => 'Afbeeldingen zijn overgeslagen op het oneindige whiteboard',
    AppLocale.pl => 'Pominięto obrazy na nieskończonej tablicy',
    AppLocale.pt => 'As imagens foram ignoradas no quadro infinito',
    AppLocale.ptBr => 'As imagens foram ignoradas no quadro infinito',
    AppLocale.ru => 'Изображения пропущены на бесконечной доске',
    AppLocale.sl => 'Slike so bile na neskončni tabli preskočene',
    AppLocale.th => 'ข้ามรูปภาพบนไวท์บอร์ดแบบไม่จำกัด',
    AppLocale.tr => 'Sonsuz Beyaz Tahtada görseller atlandı',
    AppLocale.uk => 'Зображення пропущено на нескінченній дошці',
    AppLocale.vi => 'Đã bỏ qua hình ảnh trên Bảng trắng vô hạn',
    AppLocale.zhHansCn => '无限白板上已跳过图片',
    AppLocale.zhHantTw => '無限白板上已略過圖片',
  };

  static String get sdocxEncryptedError => switch (_locale) {
    AppLocale.en =>
      'This Samsung Notes file is locked or encrypted and cannot be imported.',
    AppLocale.ar =>
      'ملف Samsung Notes هذا مقفل أو مشفر ولا يمكن استيراده.',
    AppLocale.ca =>
      'Aquest fitxer de Samsung Notes està bloquejat o xifrat i no es pot importar.',
    AppLocale.cs =>
      'Tento soubor Samsung Notes je uzamčen nebo zašifrován a nelze jej importovat.',
    AppLocale.de =>
      'Diese Samsung Notes-Datei ist gesperrt oder verschlüsselt und kann nicht importiert werden.',
    AppLocale.eo =>
      'Ĉi tiu Samsung Notes-dosiero estas ŝlosita aŭ ĉifrita kaj ne povas esti importita.',
    AppLocale.es =>
      'Este archivo de Samsung Notes está protegido con contraseña o cifrado y no se puede importar.',
    AppLocale.eu =>
      'Samsung Notes fitxategi hau blokeatuta edo zifratuta dago eta ezin da inportatu.',
    AppLocale.fa =>
      'این فایل Samsung Notes قفل یا رمزگذاری شده است و قابل وارد کردن نیست.',
    AppLocale.fr =>
      'Ce fichier Samsung Notes est verrouillé ou chiffré et ne peut pas être importé.',
    AppLocale.he =>
      'קובץ Samsung Notes זה נעול או מוצפן ולא ניתן לייבא אותו.',
    AppLocale.hu =>
      'Ez a Samsung Notes fájl zárolva vagy titkosítva van, és nem importálható.',
    AppLocale.id =>
      'File Samsung Notes ini terkunci atau terenkripsi dan tidak dapat diimpor.',
    AppLocale.it =>
      'Questo file Samsung Notes è bloccato o crittografato e non può essere importato.',
    AppLocale.ja =>
      'このSamsung Notesファイルはロックまたは暗号化されているためインポートできません。',
    AppLocale.ko =>
      '이 Samsung Notes 파일은 잠겨 있거나 암호화되어 있어 가져올 수 없습니다.',
    AppLocale.nl =>
      'Dit Samsung Notes-bestand is vergrendeld of versleuteld en kan niet worden geïmporteerd.',
    AppLocale.pl =>
      'Ten plik Samsung Notes jest zablokowany lub zaszyfrowany i nie można go zaimportować.',
    AppLocale.pt =>
      'Este ficheiro Samsung Notes está bloqueado ou encriptado e não pode ser importado.',
    AppLocale.ptBr =>
      'Este arquivo do Samsung Notes está bloqueado ou criptografado e não pode ser importado.',
    AppLocale.ru =>
      'Этот файл Samsung Notes заблокирован или зашифрован и не может быть импортирован.',
    AppLocale.sl =>
      'Ta datoteka Samsung Notes je zaklenjena ali šifrirana in je ni mogoče uvoziti.',
    AppLocale.th =>
      'ไฟล์ Samsung Notes นี้ถูกล็อกหรือเข้ารหัสไว้ จึงไม่สามารถนำเข้าได้',
    AppLocale.tr =>
      'Bu Samsung Notes dosyası kilitli veya şifreli olduğu için içe aktarılamıyor.',
    AppLocale.uk =>
      'Цей файл Samsung Notes заблоковано або зашифровано, його неможливо імпортувати.',
    AppLocale.vi =>
      'Tệp Samsung Notes này bị khóa hoặc mã hóa và không thể nhập.',
    AppLocale.zhHansCn => '此 Samsung Notes 文件已锁定或加密，无法导入。',
    AppLocale.zhHantTw => '此 Samsung Notes 檔案已鎖定或加密，無法匯入。',
  };

  static String get sdocxNotValidError => switch (_locale) {
    AppLocale.en => 'This file is not a valid Samsung Notes (.sdocx) file.',
    AppLocale.ar => 'هذا الملف ليس ملف Samsung Notes (.sdocx) صالحاً.',
    AppLocale.ca =>
      'Aquest fitxer no és un fitxer de Samsung Notes (.sdocx) vàlid.',
    AppLocale.cs => 'Tento soubor není platným souborem Samsung Notes (.sdocx).',
    AppLocale.de =>
      'Diese Datei ist keine gültige Samsung Notes-Datei (.sdocx).',
    AppLocale.eo => 'Ĉi tiu dosiero ne estas valida Samsung Notes (.sdocx).',
    AppLocale.es =>
      'Este archivo no es un archivo válido de Samsung Notes (.sdocx).',
    AppLocale.eu =>
      'Fitxategi hau ez da baliozko Samsung Notes (.sdocx) fitxategia.',
    AppLocale.fa => 'این فایل یک فایل معتبر Samsung Notes (.sdocx) نیست.',
    AppLocale.fr =>
      'Ce fichier n\'est pas un fichier Samsung Notes (.sdocx) valide.',
    AppLocale.he => 'קובץ זה אינו קובץ Samsung Notes (.sdocx) תקין.',
    AppLocale.hu => 'Ez nem érvényes Samsung Notes (.sdocx) fájl.',
    AppLocale.id => 'File ini bukan file Samsung Notes (.sdocx) yang valid.',
    AppLocale.it =>
      'Questo file non è un file Samsung Notes (.sdocx) valido.',
    AppLocale.ja => '有効なSamsung Notes (.sdocx) ファイルではありません。',
    AppLocale.ko => '유효한 Samsung Notes (.sdocx) 파일이 아닙니다.',
    AppLocale.nl => 'Dit is geen geldig Samsung Notes-bestand (.sdocx).',
    AppLocale.pl => 'Ten plik nie jest prawidłowym plikiem Samsung Notes (.sdocx).',
    AppLocale.pt =>
      'Este ficheiro não é um ficheiro Samsung Notes (.sdocx) válido.',
    AppLocale.ptBr =>
      'Este arquivo não é um arquivo Samsung Notes (.sdocx) válido.',
    AppLocale.ru => 'Этот файл не является корректным файлом Samsung Notes (.sdocx).',
    AppLocale.sl => 'Ta datoteka ni veljavna datoteka Samsung Notes (.sdocx).',
    AppLocale.th => 'ไฟล์นี้ไม่ใช่ไฟล์ Samsung Notes (.sdocx) ที่ถูกต้อง',
    AppLocale.tr => 'Bu dosya geçerli bir Samsung Notes (.sdocx) dosyası değil.',
    AppLocale.uk => 'Цей файл не є дійсним файлом Samsung Notes (.sdocx).',
    AppLocale.vi => 'Đây không phải là tệp Samsung Notes (.sdocx) hợp lệ.',
    AppLocale.zhHansCn => '此文件不是有效的 Samsung Notes (.sdocx) 文件。',
    AppLocale.zhHantTw => '此檔案不是有效的 Samsung Notes (.sdocx) 檔案。',
  };

  static String get sdocxCorruptedError => switch (_locale) {
    AppLocale.en =>
      'Could not read this Samsung Notes file. It may be corrupted or unsupported.',
    AppLocale.ar =>
      'تعذرت قراءة ملف Samsung Notes هذا. قد يكون تالفاً أو غير مدعوم.',
    AppLocale.ca =>
      'No s\'ha pogut llegir aquest fitxer de Samsung Notes. Pot estar malmès o no ser compatible.',
    AppLocale.cs =>
      'Tento soubor Samsung Notes se nepodařilo přečíst. Může být poškozený nebo nepodporovaný.',
    AppLocale.de =>
      'Diese Samsung Notes-Datei konnte nicht gelesen werden. Sie ist möglicherweise beschädigt oder wird nicht unterstützt.',
    AppLocale.eo =>
      'Ne eblis legi ĉi tiun Samsung Notes-dosieron. Ĝi eble estas difektita aŭ nesubtenata.',
    AppLocale.es =>
      'No se pudo leer este archivo de Samsung Notes. Puede estar dañado o no ser compatible.',
    AppLocale.eu =>
      'Ezin izan da Samsung Notes fitxategi hau irakurri. Hondatuta edo onartu gabe egon daiteke.',
    AppLocale.fa =>
      'خواندن این فایل Samsung Notes ممکن نشد. ممکن است خراب یا پشتیبانی‌نشده باشد.',
    AppLocale.fr =>
      'Impossible de lire ce fichier Samsung Notes. Il est peut-être corrompu ou non pris en charge.',
    AppLocale.he =>
      'לא ניתן לקרוא את קובץ Samsung Notes זה. ייתכן שהוא פגום או שאינו נתמך.',
    AppLocale.hu =>
      'Nem sikerült beolvasni ezt a Samsung Notes fájlt. Lehet, hogy sérült vagy nem támogatott.',
    AppLocale.id =>
      'Tidak dapat membaca file Samsung Notes ini. File mungkin rusak atau tidak didukung.',
    AppLocale.it =>
      'Impossibile leggere questo file Samsung Notes. Potrebbe essere danneggiato o non supportato.',
    AppLocale.ja =>
      'このSamsung Notesファイルを読み込めませんでした。破損しているか非対応の形式です。',
    AppLocale.ko =>
      '이 Samsung Notes 파일을 읽을 수 없습니다. 손상되었거나 지원되지 않는 형식일 수 있습니다.',
    AppLocale.nl =>
      'Kan dit Samsung Notes-bestand niet lezen. Het is mogelijk beschadigd of niet ondersteund.',
    AppLocale.pl =>
      'Nie udało się odczytać pliku Samsung Notes. Może być uszkodzony lub nieobsługiwany.',
    AppLocale.pt =>
      'Não foi possível ler este ficheiro Samsung Notes. Pode estar corrompido ou não ser suportado.',
    AppLocale.ptBr =>
      'Não foi possível ler este arquivo do Samsung Notes. Ele pode estar corrompido ou não ser compatível.',
    AppLocale.ru =>
      'Не удалось прочитать этот файл Samsung Notes. Возможно, он повреждён или не поддерживается.',
    AppLocale.sl =>
      'Te datoteke Samsung Notes ni bilo mogoče prebrati. Morda je poškodovana ali ni podprta.',
    AppLocale.th =>
      'ไม่สามารถอ่านไฟล์ Samsung Notes นี้ได้ ไฟล์อาจเสียหายหรือไม่รองรับ',
    AppLocale.tr =>
      'Bu Samsung Notes dosyası okunamadı. Bozuk veya desteklenmeyen bir biçimde olabilir.',
    AppLocale.uk =>
      'Не вдалося прочитати цей файл Samsung Notes. Можливо, він пошкоджений або не підтримується.',
    AppLocale.vi =>
      'Không thể đọc tệp Samsung Notes này. Tệp có thể bị hỏng hoặc không được hỗ trợ.',
    AppLocale.zhHansCn => '无法读取此 Samsung Notes 文件。它可能已损坏或不受支持。',
    AppLocale.zhHantTw => '無法讀取此 Samsung Notes 檔案。它可能已損毀或不支援。',
  };

  static String get sdocxEmptyError => switch (_locale) {
    AppLocale.en => 'This Samsung Notes file does not contain any pages.',
    AppLocale.ar => 'لا يحتوي ملف Samsung Notes هذا على أي صفحات.',
    AppLocale.ca => 'Aquest fitxer de Samsung Notes no conté cap pàgina.',
    AppLocale.cs => 'Tento soubor Samsung Notes neobsahuje žádné stránky.',
    AppLocale.de => 'Diese Samsung Notes-Datei enthält keine Seiten.',
    AppLocale.eo => 'Ĉi tiu Samsung Notes-dosiero ne enhavas paĝojn.',
    AppLocale.es => 'Este archivo de Samsung Notes no contiene páginas.',
    AppLocale.eu => 'Samsung Notes fitxategi honek ez du orririk.',
    AppLocale.fa => 'این فایل Samsung Notes هیچ صفحه‌ای ندارد.',
    AppLocale.fr => 'Ce fichier Samsung Notes ne contient aucune page.',
    AppLocale.he => 'קובץ Samsung Notes זה אינו מכיל עמודים.',
    AppLocale.hu => 'Ez a Samsung Notes fájl nem tartalmaz oldalakat.',
    AppLocale.id => 'File Samsung Notes ini tidak berisi halaman apa pun.',
    AppLocale.it => 'Questo file Samsung Notes non contiene alcuna pagina.',
    AppLocale.ja => 'このSamsung Notesファイルにはページが含まれていません。',
    AppLocale.ko => '이 Samsung Notes 파일에 페이지가 없습니다.',
    AppLocale.nl => 'Dit Samsung Notes-bestand bevat geen pagina\'s.',
    AppLocale.pl => 'Ten plik Samsung Notes nie zawiera żadnych stron.',
    AppLocale.pt => 'Este ficheiro Samsung Notes não contém páginas.',
    AppLocale.ptBr => 'Este arquivo do Samsung Notes não contém páginas.',
    AppLocale.ru => 'Этот файл Samsung Notes не содержит страниц.',
    AppLocale.sl => 'Ta datoteka Samsung Notes ne vsebuje nobene strani.',
    AppLocale.th => 'ไฟล์ Samsung Notes นี้ไม่มีหน้าใดๆ',
    AppLocale.tr => 'Bu Samsung Notes dosyasında hiç sayfa bulunmuyor.',
    AppLocale.uk => 'Цей файл Samsung Notes не містить сторінок.',
    AppLocale.vi => 'Tệp Samsung Notes này không chứa trang nào.',
    AppLocale.zhHansCn => '此 Samsung Notes 文件不包含任何页面。',
    AppLocale.zhHantTw => '此 Samsung Notes 檔案不包含任何頁面。',
  };
}
