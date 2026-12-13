*&---------------------------------------------------------------------*
*& DocHub indeks yenileme işi (plan M7c Ruling 5). SM36: her gece 01:00 (docs/kurulum.md §20).
*& İndeks arama değerlerini (VALUE_S) yeniden hesaplar; P_TYPE boşsa tüm belge türleri.
*&---------------------------------------------------------------------*
REPORT zdh_index_job.

PARAMETERS p_type TYPE zdh_doctype.

START-OF-SELECTION.
  " Paket paket okunur ve her paketten sonra kaydedilir (büyük ZDH_INDEX belleğe tek seferde alınmaz).
  DATA(gv_count) = zcl_dh_index_rebuild=>run( iv_doctype = p_type iv_commit = abap_true ).
  COMMIT WORK.
  WRITE: / 'INDEX_REBUILD', gv_count.
