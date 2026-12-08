import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import doma, dtel, msag, clas_xml  # noqa: E402

C = "core"
MESSAGES = [
    ("001", "File is empty", "Dosya boş", "Файл пуст"),
    ("002", "File extension not allowed: &1", "Dosya uzantısına izin verilmiyor: &1", "Расширение файла не разрешено: &1"),
    ("003", "File exceeds the limit of &1 MB", "Dosya &1 MB sınırını aşıyor", "Файл превышает лимит &1 МБ"),
    ("010", "Required index missing: &1", "Zorunlu indeks eksik: &1", "Отсутствует обязательный индекс: &1"),
    ("011", "Invalid value for field &1: &2", "&1 alanı için geçersiz değer: &2", "Недопустимое значение поля &1: &2"),
    ("012", "Field &1 exceeds &2 characters", "&1 alanı &2 karakteri aşıyor", "Поле &1 превышает &2 символов"),
    ("013", "Value &1 is not in the value list", "&1 değeri seçim listesinde yok", "Значения &1 нет в списке значений"),
    ("020", "No repository defined for document type &1", "Belge türü &1 için depo tanımlı değil", "Для типа документа &1 не задано хранилище"),
    ("021", "Storage error: &1", "Saklama yeri hatası: &1", "Ошибка хранилища: &1"),
    ("022", "Database storage cannot be used in a production system", "Üretim sisteminde veritabanı saklama seçilemez", "Хранение в базе данных нельзя использовать в продуктивной системе"),
    ("030", "Same content already exists: &1", "Aynı içerik zaten var: &1", "Такое же содержимое уже существует: &1"),
    ("031", "Same index key already exists: &1", "Aynı indeks anahtarı zaten var: &1", "Такой же ключ индекса уже существует: &1"),
    ("032", "A similar document exists that you cannot access", "Erişiminiz olmayan benzer bir belge var", "Существует похожий документ, к которому у вас нет доступа"),
    ("033", "A reason is required to save a duplicate", "Mükerrer kayıt için gerekçe zorunlu", "Для сохранения дубликата требуется обоснование"),
    ("034", "Version number must be &1", "Sürüm numarası &1 olmalı", "Номер версии должен быть &1"),
    ("040", "You are not authorized for this action", "Bu işlem için yetkiniz yok", "У вас нет полномочий для этого действия"),
    ("041", "Folder is not empty", "Klasör boş değil", "Папка не пуста"),
    ("042", "Cycle in organization tree at &1", "Organizasyon ağacında döngü: &1", "Цикл в оргструктуре: &1"),
    ("043", "A folder cannot be moved into its own subfolder", "Klasör kendi alt klasörüne taşınamaz", "Папку нельзя переместить в её собственную подпапку"),
    ("044", "Value list &1 does not exist", "&1 seçim listesi tanımlı değil", "Список значений &1 не существует"),
    ("050", "Only documents in the recycle bin can be restored", "Yalnız çöp kutusundaki belge geri alınabilir", "Восстановить можно только документы из корзины"),
]

OBJECTS = [
    (C, doma("ZDH_LANG", "DocHub language (ISO)", "CHAR", 2, lowercase=True,
             values=[("en", "English"), ("tr", "Turkish"), ("ru", "Russian"), ("uz", "Uzbek (Latin)")])),
    (C, doma("ZDH_ACTION", "DocHub authorization action", "CHAR", 2,
             values=[("RD", "Display"), ("UP", "Upload"), ("CH", "Change"), ("DL", "Delete")])),
    (C, doma("ZDH_STORAGE_KIND", "DocHub storage kind", "CHAR", 2,
             values=[("CS", "SAP Content Server"), ("DB", "Database (development only)")])),
    (C, doma("ZDH_CONF_LEVEL", "DocHub confidentiality level", "NUMC", 1,
             values=[("0", "Public"), ("1", "Internal"), ("2", "Confidential"), ("3", "Secret"), ("4", "Top secret")])),
    (C, dtel("ZDH_UUID", "DocHub UUID", domain="SYSUUID_X16")),
    (C, dtel("ZDH_DOCTYPE", "DocHub document type", dtype="CHAR", length=20)),
    (C, dtel("ZDH_LANG", "DocHub language", domain="ZDH_LANG")),
    (C, dtel("ZDH_ACTION", "DocHub action", domain="ZDH_ACTION")),
    (C, dtel("ZDH_STORAGE_KIND", "DocHub storage kind", domain="ZDH_STORAGE_KIND")),
    (C, dtel("ZDH_CONF_LEVEL", "DocHub confidentiality level", domain="ZDH_CONF_LEVEL")),
    (C, dtel("ZDH_REPO_ID", "Content repository ID", dtype="CHAR", length=2)),
    (C, dtel("ZDH_TECHNAME", "DocHub technical name", dtype="CHAR", length=30)),
    (C, dtel("ZDH_TEXT", "DocHub text", dtype="CHAR", length=80)),
    (C, dtel("ZDH_SHA256", "SHA-256 content hash", dtype="CHAR", length=64)),
    (C, msag("ZDH", "DocHub messages", MESSAGES)),
    (C, clas_xml("ZCX_DH", "DocHub exception", category="40")),
]
