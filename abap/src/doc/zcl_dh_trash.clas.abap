"! <p class="shorttext synchronized">DocHub recycle bin</p>
"! Plan M7b Ruling 5, 8: çöp kutusu listesi (kişinin görebildiği; yönetici hepsini), kalan gün
"! (TRASH_DAYS − çöpe atıldığından beri geçen gün, en az 0), kalıcı silme isteği ve süresi dolan
"! belgelerin yöneticilere bildirimi. Kendiliğinden silmez: imha yöneticinin purge eylemiyle.
CLASS zcl_dh_trash DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_row,
             doc_id     TYPE zdh_uuid,
             title      TYPE zdh_doc-title,
             doctype    TYPE zdh_doctype,
             trashed_by TYPE syuname,
             trashed_at TYPE timestampl,
             days_left  TYPE i,
           END OF ty_row,
           tt_row   TYPE STANDARD TABLE OF ty_row WITH NON-UNIQUE KEY doc_id,
           tt_uname TYPE STANDARD TABLE OF syuname WITH EMPTY KEY.
    CLASS-METHODS list
      IMPORTING iv_uname  TYPE syuname DEFAULT sy-uname
                iv_today  TYPE d DEFAULT sy-datum
      RETURNING VALUE(rt) TYPE tt_row.
    "! Yönetici olmayan kişinin kalıcı silme isteği: yöneticilere PURGE_REQ, denetimde PURGE_REQ.
    "! RAP eylemi içinden çağrılır: satırlar ayrı bağlantıda yazılıp hemen kaydedilir.
    CLASS-METHODS request_purge
      IMPORTING iv_doc_id TYPE zdh_uuid
                iv_user   TYPE syuname DEFAULT sy-uname.
    "! Günlük iş (ZDH_TRASH_JOB): süresi bugün ya da önce dolan belgeler için yöneticilere TRASH_DUE.
    "! @parameter rv_count | süresi dolan belge sayısı
    CLASS-METHODS notify_due
      IMPORTING iv_today        TYPE d DEFAULT sy-datum
      RETURNING VALUE(rv_count) TYPE i.
    "! ZDH_APP 02 yetkili DocHub kişileri (ZDH_USER).
    CLASS-METHODS admins RETURNING VALUE(rt) TYPE tt_uname.
    CLASS-METHODS days_left
      IMPORTING iv_trashed_at TYPE timestampl
                iv_days       TYPE i
                iv_today      TYPE d
      RETURNING VALUE(rv)     TYPE i.
    CLASS-METHODS set_test_seams
      IMPORTING it_admins TYPE tt_uname
                iv_inline TYPE abap_bool.
  PRIVATE SECTION.
    CONSTANTS gc_connection TYPE string VALUE `R/3*ZDH_NOTIF`.
    CLASS-DATA gt_admins_double TYPE tt_uname.
    CLASS-DATA gv_inline TYPE abap_bool.
    CLASS-METHODS notify
      IMPORTING it_users     TYPE tt_uname
                iv_kind      TYPE zdh_notif_kind
                it_params    TYPE string_table
                iv_link      TYPE csequence
                iv_committed TYPE abap_bool.
ENDCLASS.

CLASS zcl_dh_trash IMPLEMENTATION.
  METHOD days_left.
    CONVERT TIME STAMP iv_trashed_at TIME ZONE 'UTC' INTO DATE DATA(lv_date).
    rv = nmax( val1 = iv_days - ( iv_today - lv_date ) val2 = 0 ).
  ENDMETHOD.

  METHOD list.
    DATA(lv_days) = zcl_dh_config=>get_instance( )->get_trash_days( ).
    IF zcl_dh_auth=>get( iv_uname )->is_admin( ) = abap_true.
      SELECT doc_id, title, doctype, changed_by, trashed_at FROM zdh_doc
        WHERE status = 'T' OR status = 'X'
        ORDER BY trashed_at DESCENDING
        INTO TABLE @DATA(lt_docs).
    ELSE.
      SELECT d~doc_id, d~title, d~doctype, d~changed_by, d~trashed_at FROM zdh_doc AS d
        INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
        WHERE ( d~status = 'T' OR d~status = 'X' ) AND v~uname = @iv_uname
        ORDER BY d~trashed_at DESCENDING
        INTO TABLE @lt_docs.
    ENDIF.
    rt = VALUE #( FOR d IN lt_docs ( doc_id     = d-doc_id
                                     title      = d-title
                                     doctype    = d-doctype
                                     trashed_by = d-changed_by
                                     trashed_at = d-trashed_at
                                     days_left  = days_left( iv_trashed_at = d-trashed_at iv_days = lv_days
                                                             iv_today = iv_today ) ) ).
  ENDMETHOD.

  METHOD request_purge.
    SELECT SINGLE title FROM zdh_doc WHERE doc_id = @iv_doc_id INTO @DATA(lv_title).
    notify( it_users = admins( ) iv_kind = 'PURGE_REQ'
            it_params = VALUE #( ( CONV string( iv_user ) ) ( CONV string( lv_title ) ) )
            iv_link = `trash` iv_committed = abap_true ).
    zcl_dh_audit=>log_committed( iv_obj_type = 'DOC' iv_obj_id = iv_doc_id iv_action = 'PURGE_REQ' ).
  ENDMETHOD.

  METHOD notify_due.
    DATA(lv_days) = zcl_dh_config=>get_instance( )->get_trash_days( ).
    DATA(lt_admins) = admins( ).
    " Hukuki kilit altındaki belge imha için bildirilmez (M8 Task 1).
    SELECT doc_id, title, trashed_at FROM zdh_doc WHERE ( status = 'T' OR status = 'X' ) AND hold = @abap_false
      INTO TABLE @DATA(lt_docs).
    LOOP AT lt_docs INTO DATA(ls_doc).
      " Yalnız süresi bugün dolan belge: önceki günlerde dolanlar her gün yeniden bildirilmez.
      " Bugün 0 ve dün 1 ise süre bugün doldu (iş bir gün çalışmazsa o günün belgeleri bildirilmez).
      IF days_left( iv_trashed_at = ls_doc-trashed_at iv_days = lv_days iv_today = iv_today ) > 0
         OR days_left( iv_trashed_at = ls_doc-trashed_at iv_days = lv_days iv_today = CONV d( iv_today - 1 ) ) = 0.
        CONTINUE.
      ENDIF.
      rv_count = rv_count + 1.
      notify( it_users = lt_admins iv_kind = 'TRASH_DUE' it_params = VALUE #( ( CONV string( ls_doc-title ) ) )
              iv_link = `trash` iv_committed = abap_false ).
    ENDLOOP.
  ENDMETHOD.

  METHOD admins.
    IF gt_admins_double IS NOT INITIAL.
      rt = gt_admins_double.
      RETURN.
    ENDIF.
    SELECT uname FROM zdh_user ORDER BY uname INTO TABLE @DATA(lt_users).
    LOOP AT lt_users INTO DATA(ls_user).
      AUTHORITY-CHECK OBJECT 'ZDH_APP' FOR USER ls_user-uname ID 'ACTVT' FIELD '02'.
      IF sy-subrc = 0.
        APPEND ls_user-uname TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD notify.
    DATA lt_rows TYPE STANDARD TABLE OF zdh_notif WITH EMPTY KEY.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    DATA(lv_params) = /ui2/cl_json=>serialize( data = it_params ).
    LOOP AT it_users INTO DATA(lv_user).
      TRY.
          APPEND VALUE #( notif_id = cl_system_uuid=>create_uuid_x16_static( ) uname = lv_user kind = iv_kind
                          params = lv_params link = iv_link created_at = lv_now is_read = abap_false ) TO lt_rows.
        CATCH cx_uuid_error.
          CONTINUE.
      ENDTRY.
    ENDLOOP.
    IF lt_rows IS INITIAL.
      RETURN.
    ENDIF.
    IF iv_committed = abap_true AND gv_inline = abap_false.
      INSERT zdh_notif CONNECTION (gc_connection) FROM TABLE @lt_rows.
      COMMIT CONNECTION (gc_connection).
    ELSE.
      INSERT zdh_notif FROM TABLE @lt_rows.
    ENDIF.
  ENDMETHOD.

  METHOD set_test_seams.
    gt_admins_double = it_admins.
    gv_inline = iv_inline.
    zcl_dh_audit=>set_access_log_inline_for_test( iv_inline ).
  ENDMETHOD.
ENDCLASS.
