"! <p class="shorttext synchronized">DocHub integration call log</p>
"! Plan M7b Ruling 2: Content Server, e-posta, OM eşitleme ve bağlantı testlerinin çağrı günlüğü.
"! Satır ayrı veritabanı bağlantısında yazılır ve hemen kaydedilir: çağıranın işlemi hata yüzünden
"! geri alınsa da günlük kalır (Entegrasyonlar ve Depolar ekranı hataları buradan gösterir).
CLASS zcl_dh_int_log DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS add
      IMPORTING iv_code   TYPE csequence
                iv_op     TYPE csequence
                iv_ms     TYPE i
                iv_result TYPE char1
                iv_msg    TYPE csequence OPTIONAL
                iv_server TYPE csequence OPTIONAL.
    "! Süre ölçümü başlangıcı (mikrosaniye sayacı).
    CLASS-METHODS start RETURNING VALUE(rv) TYPE i.
    "! start( )'tan bu yana geçen milisaniye.
    CLASS-METHODS elapsed IMPORTING iv_start TYPE i RETURNING VALUE(rv) TYPE i.
    "! Birim testleri: satırı ana bağlantıya yazar (OSQL test ortamı ikizini görsün).
    CLASS-METHODS set_inline_for_test IMPORTING iv_inline TYPE abap_bool.
  PRIVATE SECTION.
    CONSTANTS gc_connection TYPE string VALUE `R/3*ZDH_INT_LOG`.
    CLASS-DATA gv_inline TYPE abap_bool.
ENDCLASS.

CLASS zcl_dh_int_log IMPLEMENTATION.
  METHOD add.
    DATA ls_row TYPE zdh_int_log.
    TRY.
        ls_row-log_id = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        RETURN.
    ENDTRY.
    GET TIME STAMP FIELD ls_row-ts.
    ls_row-code      = iv_code.
    ls_row-op        = iv_op.
    ls_row-ms        = iv_ms.
    ls_row-log_result = iv_result.
    ls_row-msg       = iv_msg.
    ls_row-server_id = iv_server.
    IF gv_inline = abap_true.
      INSERT zdh_int_log FROM @ls_row.
      RETURN.
    ENDIF.
    INSERT zdh_int_log CONNECTION (gc_connection) FROM @ls_row.
    COMMIT CONNECTION (gc_connection).
  ENDMETHOD.

  METHOD start.
    GET RUN TIME FIELD rv.
  ENDMETHOD.

  METHOD elapsed.
    DATA lv_now TYPE i.
    GET RUN TIME FIELD lv_now.
    rv = ( lv_now - iv_start ) / 1000.
  ENDMETHOD.

  METHOD set_inline_for_test.
    gv_inline = iv_inline.
  ENDMETHOD.
ENDCLASS.
