"! Evrak kuralları (plan M5 Ruling 2, 4): cevap süresi, durum geçişleri, zorunlu alanlar.
CLASS zcl_dh_reg DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! Boş kural → initial; W3/W10 iş günü (kayıt gününden sonraki ilk iş günü 1. gün), D30 takvim günü.
    CLASS-METHODS due_date
      IMPORTING iv_from   TYPE d
                iv_rule   TYPE zdh_reg_due_rule
      RETURNING VALUE(rv) TYPE d.
    "! Eylemler: register route reply answered send close.
    "! @raising zcx_dh | 140 bu durumda yapılamaz (&1 kaynak durum, &2 eylem)
    CLASS-METHODS check_transition
      IMPORTING iv_dir      TYPE zdh_reg_dir
                iv_from     TYPE zdh_reg_status
                iv_action   TYPE string
      RETURNING VALUE(rv_to) TYPE zdh_reg_status
      RAISING   zcx_dh.
    "! @raising zcx_dh | 137 zorunlu alan boş (&1 alan adı)
    CLASS-METHODS check_required
      IMPORTING is_reg TYPE zdh_reg
      RAISING   zcx_dh.
    "! Yalnız birim testleri için; boş referans gerçek takvime döner.
    CLASS-METHODS set_calendar_double IMPORTING io TYPE REF TO zif_dh_calendar.

    TYPES: BEGIN OF ty_kpi_row,
             dir      TYPE zdh_reg_dir,
             reg_date TYPE d,
             status   TYPE zdh_reg_status,
             due_date TYPE d,
           END OF ty_kpi_row,
           tt_kpi_row TYPE STANDARD TABLE OF ty_kpi_row WITH EMPTY KEY,
           BEGIN OF ty_kpi,
             today_in            TYPE i,
             yesterday_in        TYPE i,
             waiting             TYPE i,
             due_this_week       TYPE i,
             overdue             TYPE i,
             oldest_overdue_days TYPE i,
             month_out           TYPE i,
             pending_out         TYPE i,
           END OF ty_kpi.
    CONSTANTS gc_folder_key TYPE zdh_config-conf_key VALUE 'REG_FOLDER'.

    "! Evrakın dosyalarının belge türü (Ruling 5).
    CLASS-METHODS doctype
      IMPORTING iv_dir    TYPE zdh_reg_dir
      RETURNING VALUE(rv) TYPE zdh_doctype.
    "! Oluşturma: zorunlu alanlar (137) ve birimde UP (040).
    CLASS-METHODS check_create
      IMPORTING is_reg TYPE zdh_reg
      RAISING   zcx_dh.
    "! Eylem öncesi denetim (etkileşimde): 139 yok, 040 yetki (Ruling 6), 140 geçiş, gönderme 141/142.
    "! Eylemler: register route reply send close delete file attach.
    CLASS-METHODS check_action
      IMPORTING iv_reg       TYPE zdh_uuid
                iv_action    TYPE string
      RETURNING VALUE(rs_reg) TYPE zdh_reg
      RAISING   zcx_dh.
    "! Birimde eylem izni ve evrakın gizlilik seviyesine yeten yetki (ZI_DH_UserScope).
    CLASS-METHODS can_act
      IMPORTING iv_action TYPE zdh_action
                is_reg    TYPE zdh_reg
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Rollerde REG satırı yoksa doğru (eski davranış); varsa rollerin birleşimi (Ruling 5).
    CLASS-METHODS reg_code_ok
      IMPORTING iv_code   TYPE csequence
      RETURNING VALUE(rv) TYPE abap_bool.
    "! @raising zcx_dh | 144 klasör yok
    CLASS-METHODS check_folder
      IMPORTING iv_folder TYPE zdh_uuid
      RAISING   zcx_dh.
    "! @raising zcx_dh | 040 belge görülemiyor; 143 tür uymuyor ya da başka evraka bağlı
    CLASS-METHODS check_attach
      IMPORTING iv_reg TYPE zdh_uuid
                iv_doc TYPE zdh_uuid
      RAISING   zcx_dh.
    "! Kayıt aşaması: numara, tarih, cevap süresi, sorumlu, yıl/ay klasörü, günlük, bildirim.
    CLASS-METHODS apply_register
      IMPORTING iv_reg   TYPE zdh_uuid
                iv_now   TYPE timestampl
                iv_today TYPE d
      RAISING   zcx_dh.
    "! Sorumlu boşsa birim yöneticisi.
    CLASS-METHODS apply_route
      IMPORTING iv_reg  TYPE zdh_uuid
                iv_org  TYPE zdh_uuid
                iv_resp TYPE syuname
                iv_note TYPE csequence
                iv_now  TYPE timestampl
      RAISING   zcx_dh.
    "! Gelen evraka giden taslak (iv_new kimliğiyle) ve gelen W (Ruling 9).
    CLASS-METHODS apply_reply
      IMPORTING iv_reg TYPE zdh_uuid
                iv_new TYPE zdh_uuid
                iv_now TYPE timestampl
      RAISING   zcx_dh.
    CLASS-METHODS apply_send
      IMPORTING iv_reg TYPE zdh_uuid
                iv_now TYPE timestampl
      RAISING   zcx_dh.
    CLASS-METHODS apply_close
      IMPORTING iv_reg  TYPE zdh_uuid
                iv_note TYPE csequence
                iv_now  TYPE timestampl
      RAISING   zcx_dh.
    CLASS-METHODS apply_file
      IMPORTING iv_reg    TYPE zdh_uuid
                iv_folder TYPE zdh_uuid
                iv_now    TYPE timestampl.
    CLASS-METHODS apply_attach
      IMPORTING iv_reg  TYPE zdh_uuid
                iv_doc  TYPE zdh_uuid
                iv_main TYPE abap_bool
                iv_now  TYPE timestampl.
    "! Kök altında yıl (kod YYYY) ve ay (kod MM, dört dilde ay adı) klasörü; yoksa açılır.
    CLASS-METHODS month_folder
      IMPORTING iv_root   TYPE zdh_uuid
                iv_date   TYPE d
      RETURNING VALUE(rv) TYPE zdh_uuid.
    "! KPI kartları (Ruling 12); satırlar çağıranın gördükleri.
    CLASS-METHODS kpi
      IMPORTING it_rows   TYPE tt_kpi_row
                iv_today  TYPE d
      RETURNING VALUE(rs) TYPE ty_kpi.
  PRIVATE SECTION.
    CLASS-DATA go_calendar TYPE REF TO zif_dh_calendar.
    CLASS-METHODS calendar RETURNING VALUE(ro) TYPE REF TO zif_dh_calendar.
    CLASS-METHODS read
      IMPORTING iv_reg    TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE zdh_reg
      RAISING   zcx_dh.
    CLASS-METHODS log
      IMPORTING iv_reg   TYPE zdh_uuid
                iv_event TYPE zdh_reg_event
                iv_now   TYPE timestampl
                iv_org   TYPE zdh_uuid OPTIONAL
                iv_resp  TYPE syuname OPTIONAL
                iv_note  TYPE csequence OPTIONAL.
    CLASS-METHODS set_status
      IMPORTING iv_reg    TYPE zdh_uuid
                iv_status TYPE zdh_reg_status
                iv_now    TYPE timestampl.
    CLASS-METHODS manager
      IMPORTING iv_org    TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE syuname.
    CLASS-METHODS notify
      IMPORTING is_reg TYPE zdh_reg.
    "! Bağlı belgelerin dizinine evrak no, cevap süresi ve ilgi sayısı (Ruling 5).
    CLASS-METHODS index_docs IMPORTING is_reg TYPE zdh_reg.
    CLASS-METHODS put_docs
      IMPORTING iv_reg    TYPE zdh_uuid
                iv_folder TYPE zdh_uuid.
    CLASS-METHODS child_folder
      IMPORTING iv_parent TYPE zdh_uuid
                iv_code   TYPE string
                it_texts  TYPE string_table
      RETURNING VALUE(rv) TYPE zdh_uuid.
    CLASS-METHODS uuid RETURNING VALUE(rv) TYPE zdh_uuid.
ENDCLASS.

CLASS zcl_dh_reg IMPLEMENTATION.
  METHOD set_calendar_double.
    go_calendar = io.
  ENDMETHOD.

  METHOD calendar.
    IF go_calendar IS NOT BOUND.
      go_calendar = NEW zcl_dh_calendar( ).
    ENDIF.
    ro = go_calendar.
  ENDMETHOD.

  METHOD due_date.
    CASE iv_rule.
      WHEN 'D30'.
        rv = iv_from + 30.
      WHEN 'W3' OR 'W10'.
        DATA(lv_need) = COND i( WHEN iv_rule = 'W3' THEN 3 ELSE 10 ).
        DATA(lo_cal) = calendar( ).
        rv = iv_from.
        DATA(lv_count) = 0.
        " 60 günlük üst sınır: tanımsız ya da bozuk takvimde döngü bitmeden kalmaz.
        DO 60 TIMES.
          rv = rv + 1.
          IF lo_cal->is_workday( rv ) = abap_true.
            lv_count = lv_count + 1.
            IF lv_count = lv_need.
              RETURN.
            ENDIF.
          ENDIF.
        ENDDO.
      WHEN OTHERS.
        CLEAR rv.
    ENDCASE.
  ENDMETHOD.

  METHOD check_transition.
    rv_to = COND #(
      WHEN iv_dir = 'I' AND iv_action = `register` AND iv_from = 'D' THEN 'H'
      WHEN iv_dir = 'I' AND iv_action = `route` AND ( iv_from = 'H' OR iv_from = 'W' ) THEN 'H'
      WHEN iv_dir = 'I' AND iv_action = `reply` AND ( iv_from = 'H' OR iv_from = 'W' ) THEN 'W'
      WHEN iv_dir = 'I' AND iv_action = `answered` AND ( iv_from = 'H' OR iv_from = 'W' ) THEN 'A'
      WHEN iv_dir = 'I' AND iv_action = `close` AND ( iv_from = 'H' OR iv_from = 'W' OR iv_from = 'A' ) THEN 'C'
      WHEN iv_dir = 'O' AND iv_action = `register` AND iv_from = 'D' THEN 'P'
      WHEN iv_dir = 'O' AND iv_action = `send` AND iv_from = 'P' THEN 'S' ).
    IF rv_to IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '140' iv_v1 = iv_from iv_v2 = iv_action ).
    ENDIF.
  ENDMETHOD.

  METHOD check_required.
    DATA(lv_field) = COND string(
      WHEN is_reg-party IS INITIAL THEN `PARTY`
      WHEN is_reg-subject IS INITIAL THEN `SUBJECT`
      WHEN is_reg-org_id IS INITIAL THEN `ORG_ID`
      WHEN is_reg-dir = 'I' AND is_reg-rtype IS INITIAL THEN `RTYPE`
      WHEN is_reg-dir = 'I' AND is_reg-channel IS INITIAL THEN `CHANNEL` ).
    IF lv_field IS NOT INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '137' iv_v1 = lv_field ).
    ENDIF.
  ENDMETHOD.
  METHOD doctype.
    rv = COND #( WHEN iv_dir = 'O' THEN 'ZEV_OUT' ELSE 'ZEV_IN' ).
  ENDMETHOD.

  METHOD check_create.
    check_required( is_reg ).
    IF zcl_dh_auth=>get( )->can( iv_action = 'UP' iv_doctype = doctype( is_reg-dir ) iv_org_id = is_reg-org_id )
       = abap_false
       OR reg_code_ok( COND #( WHEN is_reg-dir = 'O' THEN `O` ELSE `I` ) ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
    ENDIF.
    " İlgi evrakı istemciden gelir: gönderimde o evrak "Cevaplandı" olur ve numarası görünür. Yeni ya da
    " değişen ilgi için çağıranın o evrakta yetkisi olmalı (kaydı açan, sorumlusu ya da CH kapsamı).
    IF is_reg-ref_id IS NOT INITIAL.
      SELECT SINGLE ref_id FROM zdh_reg WHERE reg_id = @is_reg-reg_id INTO @DATA(lv_ref_saved).
      IF lv_ref_saved <> is_reg-ref_id.
        SELECT SINGLE * FROM zdh_reg WHERE reg_id = @is_reg-ref_id INTO @DATA(ls_ref).
        IF sy-subrc <> 0 OR ( ls_ref-created_by <> sy-uname AND ls_ref-resp <> sy-uname
                              AND can_act( iv_action = 'CH' is_reg = ls_ref ) = abap_false ).
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
        ENDIF.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD read.
    SELECT SINGLE * FROM zdh_reg WHERE reg_id = @iv_reg INTO @rs.
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '139' ).
    ENDIF.
  ENDMETHOD.

  METHOD can_act.
    SELECT SINGLE @abap_true FROM zi_dh_userscope
      WHERE uname = @sy-uname
        AND action = @iv_action
        AND orgid = @is_reg-org_id
        AND ( doctype = @( doctype( is_reg-dir ) ) OR doctype = '*' )
        AND conflevel >= @is_reg-conf_level
      INTO @rv.
    " C3: rolünde evrak izni satırı olan kişi G olmadan gizli (2+) evrakı görmez; eylem de yapamaz.
    IF rv = abap_true AND is_reg-conf_level >= '2'.
      SELECT SINGLE seeconf FROM zi_dh_userregapp WHERE uname = @sy-uname INTO @DATA(lv_conf).
      IF sy-subrc = 0 AND lv_conf <> 1.
        rv = abap_false.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD reg_code_ok.
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    rv = xsdbool( lo_auth->has_area( 'REG' ) = abap_false
                  OR lo_auth->app_allowed( iv_area = 'REG' iv_code = iv_code ) = abap_true ).
  ENDMETHOD.

  METHOD check_action.
    rs_reg = read( iv_reg ).
    " Dosya eklemek yüklemedir (kayıt memuru yalnız UP taşır); gizlilik seviyesi her eylemde aranır.
    DATA(lv_auth) = SWITCH zdh_action( iv_action WHEN `register` OR `attach` THEN 'UP'
                                                 WHEN `delete` THEN 'DL'
                                                 ELSE 'CH' ).
    DATA(lv_ok) = can_act( iv_action = lv_auth is_reg = rs_reg ).
    " Havale edilen kişi kendi evrakında birim izni olmadan da havale, cevap, kapatma, dosyalama yapar.
    IF lv_ok = abap_false AND rs_reg-resp = sy-uname AND lv_auth = 'CH'.
      lv_ok = abap_true.
    ENDIF.
    " Cevap birimde giden evrak taslağı açar; yükleme izni yoksa taslak tamamlanamazdı.
    IF lv_ok = abap_true AND iv_action = `reply`.
      lv_ok = can_act( iv_action = 'UP' is_reg = VALUE #( dir = 'O' org_id = rs_reg-org_id ) ).
    ENDIF.
    " Rol evrak izinleri (Ruling 5): havale H, silme (iptal) X; satırı olmayan rolde eski davranış.
    IF lv_ok = abap_true AND iv_action = `route`.
      lv_ok = reg_code_ok( `H` ).
    ELSEIF lv_ok = abap_true AND iv_action = `delete`.
      lv_ok = reg_code_ok( `X` ).
    ENDIF.
    IF lv_ok = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
    ENDIF.
    IF iv_action = `register`.
      zcl_dh_number=>check_format( COND #( WHEN rs_reg-dir = 'O' THEN zcl_dh_number=>gc_object-reg_out
                                           ELSE zcl_dh_number=>gc_object-reg_in ) ).
    ENDIF.
    CASE iv_action.
      WHEN `register` OR `route` OR `reply` OR `send` OR `close`.
        check_transition( iv_dir = rs_reg-dir iv_from = rs_reg-status iv_action = iv_action ).
      WHEN `delete`.
        IF rs_reg-status <> 'D'.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '140' iv_v1 = rs_reg-status iv_v2 = iv_action ).
        ENDIF.
    ENDCASE.
    IF iv_action = `send`.
      SELECT inst~status FROM zdh_wf_inst AS inst
        INNER JOIN zdh_reg_doc AS link ON link~doc_id = inst~doc_id
        WHERE link~reg_id = @iv_reg
        INTO TABLE @DATA(lt_flow).
      IF line_exists( lt_flow[ status = 'R' ] ).
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '141' ).
      ELSEIF line_exists( lt_flow[ status = 'J' ] ).
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '142' ).
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD check_folder.
    SELECT SINGLE @abap_true FROM zdh_folder WHERE folder_id = @iv_folder INTO @DATA(lv_found).
    IF lv_found = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '144' ).
    ENDIF.
  ENDMETHOD.

  METHOD check_attach.
    DATA(ls_reg) = read( iv_reg ).
    IF zcl_dh_auth=>get( )->can_read( iv_doc ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
    ENDIF.
    SELECT SINGLE doctype FROM zdh_doc WHERE doc_id = @iv_doc INTO @DATA(lv_type).
    IF lv_type <> doctype( ls_reg-dir ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '143' iv_v1 = lv_type ).
    ENDIF.
    SELECT SINGLE reg_id FROM zdh_reg_doc WHERE doc_id = @iv_doc AND reg_id <> @iv_reg INTO @DATA(lv_other).
    IF sy-subrc = 0.
      SELECT SINGLE reg_no FROM zdh_reg WHERE reg_id = @lv_other INTO @DATA(lv_other_no).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '143' iv_v1 = lv_other_no ).
    ENDIF.
  ENDMETHOD.

  METHOD apply_register.
    DATA(ls_reg) = read( iv_reg ).
    ls_reg-status = check_transition( iv_dir = ls_reg-dir iv_from = ls_reg-status iv_action = `register` ).
    ls_reg-reg_no = zcl_dh_number=>next( iv_object = COND #( WHEN ls_reg-dir = 'O' THEN zcl_dh_number=>gc_object-reg_out
                                                               ELSE zcl_dh_number=>gc_object-reg_in )
                                         iv_date   = iv_today ).
    ls_reg-reg_date = iv_today.
    IF ls_reg-dir = 'I'.
      ls_reg-due_date = due_date( iv_from = iv_today iv_rule = ls_reg-due_rule ).
      IF ls_reg-resp IS INITIAL.
        ls_reg-resp = manager( ls_reg-org_id ).
      ENDIF.
    ELSE.
      CLEAR ls_reg-due_date.
    ENDIF.
    DATA(lv_root) = CONV zdh_uuid( condense( zcl_dh_config=>get_instance( )->get_value( gc_folder_key ) ) ).
    IF lv_root IS NOT INITIAL AND ls_reg-folder_id IS INITIAL.
      ls_reg-folder_id = month_folder( iv_root = lv_root iv_date = iv_today ).
    ENDIF.
    ls_reg-changed_by = sy-uname.
    ls_reg-changed_at = iv_now.
    UPDATE zdh_reg FROM @ls_reg.
    IF ls_reg-folder_id IS NOT INITIAL.
      put_docs( iv_reg = iv_reg iv_folder = ls_reg-folder_id ).
    ENDIF.
    index_docs( ls_reg ).
    log( iv_reg = iv_reg iv_event = 'R' iv_now = iv_now iv_org = ls_reg-org_id ).
    IF ls_reg-dir = 'I'.
      log( iv_reg = iv_reg iv_event = 'H' iv_now = iv_now iv_org = ls_reg-org_id iv_resp = ls_reg-resp ).
      notify( ls_reg ).
    ENDIF.
  ENDMETHOD.

  METHOD apply_route.
    DATA(ls_reg) = read( iv_reg ).
    ls_reg-status = check_transition( iv_dir = ls_reg-dir iv_from = ls_reg-status iv_action = `route` ).
    ls_reg-org_id = COND #( WHEN iv_org IS NOT INITIAL THEN iv_org ELSE ls_reg-org_id ).
    " Sorumlu verilmediyse birimin yöneticisi; yönetici de yoksa eski sorumlu kalır (kayıt sahipsiz kalmasın).
    DATA(lv_manager) = manager( ls_reg-org_id ).
    ls_reg-resp = COND #( WHEN iv_resp IS NOT INITIAL THEN iv_resp
                          WHEN lv_manager IS NOT INITIAL THEN lv_manager
                          ELSE ls_reg-resp ).
    ls_reg-changed_by = sy-uname.
    ls_reg-changed_at = iv_now.
    UPDATE zdh_reg FROM @ls_reg.
    log( iv_reg = iv_reg iv_event = 'H' iv_now = iv_now iv_org = ls_reg-org_id iv_resp = ls_reg-resp
         iv_note = iv_note ).
    IF ls_reg-resp IS NOT INITIAL.
      notify( ls_reg ).
    ENDIF.
  ENDMETHOD.

  METHOD apply_reply.
    DATA(ls_in) = read( iv_reg ).
    DATA(lv_to) = check_transition( iv_dir = ls_in-dir iv_from = ls_in-status iv_action = `reply` ).
    INSERT zdh_reg FROM @( VALUE #( reg_id     = iv_new
                                    dir        = 'O'
                                    status     = 'D'
                                    party      = ls_in-party
                                    subject    = |Ynt: { ls_in-subject }|
                                    org_id     = ls_in-org_id
                                    conf_level = ls_in-conf_level
                                    ref_id     = ls_in-reg_id
                                    created_by = sy-uname
                                    created_at = iv_now ) ).
    set_status( iv_reg = iv_reg iv_status = lv_to iv_now = iv_now ).
    log( iv_reg = iv_reg iv_event = 'Y' iv_now = iv_now ).
  ENDMETHOD.

  METHOD apply_send.
    DATA(ls_out) = read( iv_reg ).
    DATA(lv_to) = check_transition( iv_dir = ls_out-dir iv_from = ls_out-status iv_action = `send` ).
    set_status( iv_reg = iv_reg iv_status = lv_to iv_now = iv_now ).
    log( iv_reg = iv_reg iv_event = 'S' iv_now = iv_now ).
    IF ls_out-ref_id IS NOT INITIAL.
      TRY.
          DATA(ls_in) = read( ls_out-ref_id ).
          DATA(lv_in_to) = check_transition( iv_dir = ls_in-dir iv_from = ls_in-status iv_action = `answered` ).
          set_status( iv_reg = ls_in-reg_id iv_status = lv_in_to iv_now = iv_now ).
          log( iv_reg = ls_in-reg_id iv_event = 'A' iv_now = iv_now iv_note = ls_out-reg_no ).
        CATCH zcx_dh ##NO_HANDLER.
          " İlgi evrak kapatılmış ya da silinmişse giden yine gönderilir; ilgiye dokunulmaz.
      ENDTRY.
    ENDIF.
  ENDMETHOD.

  METHOD apply_close.
    DATA(ls_reg) = read( iv_reg ).
    DATA(lv_to) = check_transition( iv_dir = ls_reg-dir iv_from = ls_reg-status iv_action = `close` ).
    set_status( iv_reg = iv_reg iv_status = lv_to iv_now = iv_now ).
    log( iv_reg = iv_reg iv_event = 'C' iv_now = iv_now iv_note = iv_note ).
  ENDMETHOD.

  METHOD apply_file.
    put_docs( iv_reg = iv_reg iv_folder = iv_folder ).
    log( iv_reg = iv_reg iv_event = 'F' iv_now = iv_now ).
  ENDMETHOD.

  METHOD apply_attach.
    IF iv_main = abap_true.
      UPDATE zdh_reg_doc SET is_main = @abap_false WHERE reg_id = @iv_reg.
    ENDIF.
    MODIFY zdh_reg_doc FROM @( VALUE #( reg_id = iv_reg doc_id = iv_doc is_main = iv_main ) ).
    SELECT SINGLE * FROM zdh_reg WHERE reg_id = @iv_reg INTO @DATA(ls_reg).
    IF ls_reg-folder_id IS NOT INITIAL.
      put_docs( iv_reg = iv_reg iv_folder = ls_reg-folder_id ).
    ENDIF.
    IF ls_reg-reg_no IS NOT INITIAL.
      index_docs( ls_reg ).
    ENDIF.
    log( iv_reg = iv_reg iv_event = 'T' iv_now = iv_now ).
  ENDMETHOD.

  METHOD index_docs.
    DATA lt_idx TYPE STANDARD TABLE OF zdh_index WITH EMPTY KEY.
    DATA lv_ref TYPE zdh_reg-reg_no.
    IF is_reg-ref_id IS NOT INITIAL.
      SELECT SINGLE reg_no FROM zdh_reg WHERE reg_id = @is_reg-ref_id INTO @lv_ref.
    ENDIF.
    SELECT doc_id FROM zdh_reg_doc WHERE reg_id = @is_reg-reg_id INTO TABLE @DATA(lt_docs).
    LOOP AT lt_docs INTO DATA(ls_doc).
      APPEND VALUE #( doc_id = ls_doc-doc_id fieldname = 'REGNO' value_c = is_reg-reg_no
                      value_s = zcl_dh_index_validator=>normalize_for_search( CONV #( is_reg-reg_no ) ) ) TO lt_idx.
      IF is_reg-dir = 'I' AND is_reg-due_date IS NOT INITIAL.
        APPEND VALUE #( doc_id = ls_doc-doc_id fieldname = 'DUE' value_d = is_reg-due_date ) TO lt_idx.
      ENDIF.
      IF is_reg-dir = 'O' AND lv_ref IS NOT INITIAL.
        APPEND VALUE #( doc_id = ls_doc-doc_id fieldname = 'REFNO' value_c = lv_ref
                        value_s = zcl_dh_index_validator=>normalize_for_search( CONV #( lv_ref ) ) ) TO lt_idx.
      ENDIF.
    ENDLOOP.
    IF lt_idx IS NOT INITIAL.
      MODIFY zdh_index FROM TABLE @lt_idx.
    ENDIF.
  ENDMETHOD.

  METHOD put_docs.
    SELECT doc_id FROM zdh_reg_doc WHERE reg_id = @iv_reg INTO TABLE @DATA(lt_docs).
    LOOP AT lt_docs INTO DATA(ls_doc).
      INSERT zdh_folder_doc FROM @( VALUE #( folder_id = iv_folder doc_id = ls_doc-doc_id ) ). " Yalnız anahtar alanlı tablo: MODIFY yok; varsa sy-subrc = 4.
    ENDLOOP.
  ENDMETHOD.

  METHOD month_folder.
    DATA(lv_year) = child_folder( iv_parent = iv_root iv_code = CONV string( iv_date(4) )
                                  it_texts  = VALUE #( ( CONV string( iv_date(4) ) ) ) ).
    DATA(lv_month) = CONV i( iv_date+4(2) ).
    DATA(lt_tr) = VALUE string_table( ( `Ocak` ) ( `Şubat` ) ( `Mart` ) ( `Nisan` ) ( `Mayıs` ) ( `Haziran` )
                                      ( `Temmuz` ) ( `Ağustos` ) ( `Eylül` ) ( `Ekim` ) ( `Kasım` ) ( `Aralık` ) ).
    DATA(lt_en) = VALUE string_table( ( `January` ) ( `February` ) ( `March` ) ( `April` ) ( `May` ) ( `June` )
                                      ( `July` ) ( `August` ) ( `September` ) ( `October` ) ( `November` )
                                      ( `December` ) ).
    DATA(lt_ru) = VALUE string_table( ( `Январь` ) ( `Февраль` ) ( `Март` ) ( `Апрель` ) ( `Май` ) ( `Июнь` )
                                      ( `Июль` ) ( `Август` ) ( `Сентябрь` ) ( `Октябрь` ) ( `Ноябрь` )
                                      ( `Декабрь` ) ).
    DATA(lt_uz) = VALUE string_table( ( `Yanvar` ) ( `Fevral` ) ( `Mart` ) ( `Aprel` ) ( `May` ) ( `Iyun` )
                                      ( `Iyul` ) ( `Avgust` ) ( `Sentabr` ) ( `Oktabr` ) ( `Noyabr` ) ( `Dekabr` ) ).
    rv = child_folder( iv_parent = lv_year iv_code = CONV string( iv_date+4(2) )
                       it_texts  = VALUE #( ( lt_tr[ lv_month ] ) ( lt_en[ lv_month ] ) ( lt_ru[ lv_month ] )
                                            ( lt_uz[ lv_month ] ) ) ).
  ENDMETHOD.

  METHOD child_folder.
    SELECT SINGLE folder_id FROM zdh_folder WHERE parent_id = @iv_parent AND code = @iv_code INTO @rv.
    IF sy-subrc = 0.
      RETURN.
    ENDIF.
    rv = uuid( ).
    INSERT zdh_folder FROM @( VALUE #( folder_id = rv parent_id = iv_parent code = iv_code ) ).
    " Tek metin verilirse dört dilde aynı (yıl); dört metin tr, en, ru, uz sırasıyla.
    DATA(lt_langs) = VALUE string_table( ( `tr` ) ( `en` ) ( `ru` ) ( `uz` ) ).
    LOOP AT lt_langs INTO DATA(lv_lang).
      DATA(lv_text) = COND string( WHEN lines( it_texts ) >= sy-tabix THEN it_texts[ sy-tabix ]
                                   ELSE it_texts[ 1 ] ).
      INSERT zdh_foldert FROM @( VALUE #( folder_id = rv lang = lv_lang text = lv_text ) ).
    ENDLOOP.
    " Yeni klasör üst klasörün erişimini devralır.
    zcl_dh_folder_acl_calc=>rebuild( ).
  ENDMETHOD.

  METHOD log.
    SELECT MAX( log_no ) FROM zdh_reg_log WHERE reg_id = @iv_reg INTO @DATA(lv_last).
    INSERT zdh_reg_log FROM @( VALUE #( reg_id = iv_reg log_no = lv_last + 1 ts = iv_now event = iv_event
                                        uname = sy-uname org_id = iv_org resp = iv_resp note = iv_note ) ).
  ENDMETHOD.

  METHOD set_status.
    UPDATE zdh_reg SET status = @iv_status, changed_by = @sy-uname, changed_at = @iv_now WHERE reg_id = @iv_reg.
  ENDMETHOD.

  METHOD manager.
    SELECT SINGLE manager FROM zdh_org WHERE org_id = @iv_org INTO @rv.
  ENDMETHOD.

  METHOD notify.
    zcl_dh_notif=>add( iv_user   = is_reg-resp
                       iv_kind   = 'REG'
                       it_params = VALUE #( ( CONV string( is_reg-reg_no ) ) ( CONV string( is_reg-subject ) ) )
                       iv_link   = |registry?id={ is_reg-reg_id }| ).
  ENDMETHOD.

  METHOD uuid.
    TRY.
        rv = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        CLEAR rv.
    ENDTRY.
  ENDMETHOD.

  METHOD kpi.
    " Hafta Pazartesi–Pazar; 2026-12-07 bir Pazartesi.
    DATA(lv_sunday) = iv_today + 6 - ( iv_today - CONV d( '20261207' ) ) MOD 7.
    DATA(lv_oldest) = iv_today.
    LOOP AT it_rows INTO DATA(ls_row) WHERE status <> 'D'.
      IF ls_row-dir = 'I'.
        IF ls_row-reg_date = iv_today.
          rs-today_in = rs-today_in + 1.
        ELSEIF ls_row-reg_date = CONV d( iv_today - 1 ).
          rs-yesterday_in = rs-yesterday_in + 1.
        ENDIF.
        IF ( ls_row-status = 'H' OR ls_row-status = 'W' ) AND ls_row-due_date IS NOT INITIAL.
          rs-waiting = rs-waiting + 1.
          IF ls_row-due_date < iv_today.
            rs-overdue = rs-overdue + 1.
            IF ls_row-due_date < lv_oldest.
              lv_oldest = ls_row-due_date.
            ENDIF.
          ELSEIF ls_row-due_date <= lv_sunday.
            rs-due_this_week = rs-due_this_week + 1.
          ENDIF.
        ENDIF.
      ELSEIF ls_row-reg_date(6) = iv_today(6).
        rs-month_out = rs-month_out + 1.
        IF ls_row-status = 'P'.
          rs-pending_out = rs-pending_out + 1.
        ENDIF.
      ENDIF.
    ENDLOOP.
    rs-oldest_overdue_days = iv_today - lv_oldest.
  ENDMETHOD.
ENDCLASS.
