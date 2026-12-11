"! Denetim ve KVKK erişim günlüğü. Yalnız INSERT; COMMIT yapmaz
"! (RAP kaydetme fazında çağrılabilir).
CLASS zcl_dh_audit DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS log
      IMPORTING iv_obj_type TYPE csequence
                iv_obj_id   TYPE zdh_uuid
                iv_action   TYPE csequence
                iv_detail   TYPE string OPTIONAL.
    CLASS-METHODS log_access
      IMPORTING iv_doc_id TYPE zdh_uuid
                iv_ver_no TYPE i
                iv_action TYPE csequence.
    "! KVKK erişim satırını ayrı bir veritabanı bağlantısında yazar ve hemen kaydeder.
    "! Okuma isteklerinde (önizleme, indirme, görüntüleme) çağıranın işlemi geri alınsa ya da
    "! hiç COMMIT edilmese de satır kalır. Yalnız OData okuma yolundan çağrılır.
    CLASS-METHODS log_access_committed
      IMPORTING iv_doc_id TYPE zdh_uuid
                iv_ver_no TYPE i
                iv_action TYPE csequence.
    "! Denetim satırını ayrı bağlantıda yazar ve hemen kaydeder (okuma yolunda, ör. erişim reddi).
    CLASS-METHODS log_committed
      IMPORTING iv_obj_type TYPE csequence
                iv_obj_id   TYPE zdh_uuid
                iv_action   TYPE csequence
                iv_detail   TYPE string OPTIONAL.
    "! Plan M7b Ruling 3: bundan sonraki satırların kanalı ve istemci IP'si (ICF işleyicileri 'A' verir).
    CLASS-METHODS set_channel
      IMPORTING iv_channel TYPE char1
                iv_ip      TYPE csequence OPTIONAL.
    CLASS-METHODS clear_channel.
    "! Birim testleri: KVKK satırını ana bağlantıya yazar (OSQL test ortamı ikizini görsün).
    CLASS-METHODS set_access_log_inline_for_test
      IMPORTING iv_inline TYPE abap_bool.
  PRIVATE SECTION.
    CLASS-DATA gv_inline TYPE abap_bool.
    CLASS-DATA gv_channel TYPE char1.
    CLASS-DATA gv_ip TYPE c LENGTH 45.
    "! Kanal: set_channel ile verilen; yoksa arka planda 'B', değilse 'F' (OData). IP verilmediyse
    "! oturumun terminal adresi (TH_USER_INFO; HTTP oturumunda boş olabilir, sistemde doğrulanır).
    CLASS-METHODS context
      EXPORTING ev_channel TYPE char1
                ev_ip      TYPE csequence.
    CONSTANTS gc_log_connection TYPE string VALUE `R/3*ZDH_ACCESS_LOG`.
    CLASS-METHODS new_id RETURNING VALUE(rv_id) TYPE zdh_uuid.
ENDCLASS.

CLASS zcl_dh_audit IMPLEMENTATION.
  METHOD log.
    DATA ls_row TYPE zdh_audit.
    ls_row-log_id   = new_id( ).
    GET TIME STAMP FIELD ls_row-ts.
    ls_row-uname    = sy-uname.
    ls_row-obj_type = iv_obj_type.
    ls_row-obj_id   = iv_obj_id.
    ls_row-action   = iv_action.
    ls_row-detail   = iv_detail.
    context( IMPORTING ev_channel = ls_row-channel ev_ip = ls_row-ip ).
    INSERT zdh_audit FROM @ls_row.
  ENDMETHOD.

  METHOD log_access.
    DATA ls_row TYPE zdh_access_log.
    ls_row-log_id = new_id( ).
    GET TIME STAMP FIELD ls_row-ts.
    ls_row-uname  = sy-uname.
    ls_row-doc_id = iv_doc_id.
    ls_row-ver_no = iv_ver_no.
    ls_row-action = iv_action.
    context( IMPORTING ev_channel = ls_row-channel ev_ip = ls_row-ip ).
    INSERT zdh_access_log FROM @ls_row.
  ENDMETHOD.

  METHOD log_access_committed.
    DATA ls_row TYPE zdh_access_log.
    ls_row-log_id = new_id( ).
    GET TIME STAMP FIELD ls_row-ts.
    ls_row-uname  = sy-uname.
    ls_row-doc_id = iv_doc_id.
    ls_row-ver_no = iv_ver_no.
    ls_row-action = iv_action.
    context( IMPORTING ev_channel = ls_row-channel ev_ip = ls_row-ip ).
    IF gv_inline = abap_true.
      INSERT zdh_access_log FROM @ls_row.
      RETURN.
    ENDIF.
    INSERT zdh_access_log CONNECTION (gc_log_connection) FROM @ls_row.
    COMMIT CONNECTION (gc_log_connection).
  ENDMETHOD.

  METHOD log_committed.
    DATA ls_row TYPE zdh_audit.
    ls_row-log_id   = new_id( ).
    GET TIME STAMP FIELD ls_row-ts.
    ls_row-uname    = sy-uname.
    ls_row-obj_type = iv_obj_type.
    ls_row-obj_id   = iv_obj_id.
    ls_row-action   = iv_action.
    ls_row-detail   = iv_detail.
    context( IMPORTING ev_channel = ls_row-channel ev_ip = ls_row-ip ).
    IF gv_inline = abap_true.
      INSERT zdh_audit FROM @ls_row.
      RETURN.
    ENDIF.
    INSERT zdh_audit CONNECTION (gc_log_connection) FROM @ls_row.
    COMMIT CONNECTION (gc_log_connection).
  ENDMETHOD.

  METHOD set_channel.
    gv_channel = iv_channel.
    gv_ip = iv_ip.
  ENDMETHOD.

  METHOD clear_channel.
    CLEAR: gv_channel, gv_ip.
  ENDMETHOD.

  METHOD context.
    DATA lv_addr TYPE c LENGTH 45.
    ev_channel = COND #( WHEN gv_channel IS NOT INITIAL THEN gv_channel
                         WHEN sy-batch = abap_true THEN 'B'
                         ELSE 'F' ).
    IF gv_ip IS NOT INITIAL.
      ev_ip = gv_ip.
      RETURN.
    ENDIF.
    CALL FUNCTION 'TH_USER_INFO'
      IMPORTING
        addrstr = lv_addr.
    ev_ip = lv_addr.
  ENDMETHOD.

  METHOD set_access_log_inline_for_test.
    gv_inline = iv_inline.
  ENDMETHOD.

  METHOD new_id.
    TRY.
        rv_id = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        CLEAR rv_id.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
