"! İş günü takvimi (evrak cevap süresi, plan M5 Ruling 4). Testte dublörle değiştirilir.
INTERFACE zif_dh_calendar PUBLIC.
  METHODS is_workday
    IMPORTING iv_date TYPE d
    RETURNING VALUE(rv) TYPE abap_bool.
ENDINTERFACE.
