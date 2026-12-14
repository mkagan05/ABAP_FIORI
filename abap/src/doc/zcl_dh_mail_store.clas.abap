"! <p class="shorttext synchronized">DocHub e-mail intake queue</p>
"! Plan M8 Task 6 (tasarım §4): SO50 çıkışı (ZCL_DH_MAIL_INBOUND) postayı belgeye çevirmez, kuyruğa yazar; belgeyi
"! yetkili kullanıcı Belge yükle ekranında oluşturur. İçe aktarıldı / yok sayıldı geçişleri burada denetlenir,
"! satırı RAP eylemi günceller (ZBP_R_DH_MAILIN).
CLASS zcl_dh_mail_store DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_att,
             file_name TYPE string,
             mime      TYPE string,
             content   TYPE xstring,
           END OF ty_att,
           ty_atts TYPE STANDARD TABLE OF ty_att WITH EMPTY KEY,
           BEGIN OF ty_done,
             status  TYPE zdh_mail_in-status,
             done_by TYPE syuname,
             done_at TYPE timestampl,
             doc_ids TYPE string,
           END OF ty_done.

    "! Alıcılardan (To ve CC, sırayla) ilk etkin kuralla eşleşen; büyük/küçük harf ve görünen ad önemsiz.
    CLASS-METHODS match_rule
      IMPORTING it_recipients  TYPE string_table
      RETURNING VALUE(rs_rule) TYPE zdh_mail_rule.
    "! Eşleşen kural varsa kuyruğa yazar; yoksa posta yok sayılır, günlüğe MAILIN · W.
    CLASS-METHODS receive
      IMPORTING it_recipients TYPE string_table
                iv_from       TYPE csequence
                iv_subject    TYPE csequence
                it_att        TYPE ty_atts
                iv_body       TYPE string
                iv_body_type  TYPE csequence
      RETURNING VALUE(rv_mail) TYPE zdh_uuid.
    "! Kuyruk satırı ve ekleri. Genel dosya kurallarına (kuralın belge türüne göre) uymayan ek atlanır (MAILIN · W).
    "! Kullanılabilir ek yoksa gövde "<konu>.html" (iv_body_type HTM) ya da ".txt" olarak tek ek olur.
    CLASS-METHODS store
      IMPORTING is_rule        TYPE zdh_mail_rule
                iv_from        TYPE csequence
                iv_subject     TYPE csequence
                it_att         TYPE ty_atts
                iv_body        TYPE string
                iv_body_type   TYPE csequence
      RETURNING VALUE(rv_mail) TYPE zdh_uuid.
    "! Yeni postayı içe aktarıldı yapar. @raising zcx_dh | 175 posta yeni değil ya da yok
    CLASS-METHODS mark_imported
      IMPORTING iv_mail    TYPE zdh_uuid
                iv_doc_ids TYPE string
      RETURNING VALUE(rs)  TYPE ty_done
      RAISING   zcx_dh.
    "! Yeni postayı yok sayar. @raising zcx_dh | 175 posta yeni değil ya da yok
    CLASS-METHODS discard
      IMPORTING iv_mail   TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE ty_done
      RAISING   zcx_dh.
  PRIVATE SECTION.
    CLASS-METHODS address
      IMPORTING iv_text   TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS assert_new
      IMPORTING iv_mail TYPE zdh_uuid
      RAISING   zcx_dh.
    CLASS-METHODS file_name
      IMPORTING iv_subject TYPE csequence
                iv_ext     TYPE string
      RETURNING VALUE(rv)  TYPE string.
ENDCLASS.

CLASS zcl_dh_mail_store IMPLEMENTATION.
  METHOD address.
    " "Ad <a@b>" → a@b; küçük harf, boşluksuz.
    rv = iv_text.
    FIND REGEX `<([^>]+)>` IN iv_text SUBMATCHES DATA(lv_inner).
    IF sy-subrc = 0.
      rv = lv_inner.
    ENDIF.
    rv = to_lower( condense( val = rv del = ` ` ) ).
  ENDMETHOD.

  METHOD match_rule.
    SELECT * FROM zdh_mail_rule WHERE active = @abap_true ORDER BY rule_id INTO TABLE @DATA(lt_rules).
    LOOP AT it_recipients INTO DATA(lv_recipient).
      DATA(lv_addr) = address( lv_recipient ).
      LOOP AT lt_rules INTO DATA(ls_rule).
        IF to_lower( condense( val = CONV string( ls_rule-address ) del = ` ` ) ) = lv_addr.
          rs_rule = ls_rule.
          RETURN.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD receive.
    DATA(lv_start) = zcl_dh_int_log=>start( ).
    DATA(ls_rule) = match_rule( it_recipients ).
    IF ls_rule IS INITIAL.
      zcl_dh_int_log=>add( iv_code = 'MAILIN' iv_op = |{ iv_from } · { iv_subject }|
                           iv_ms = zcl_dh_int_log=>elapsed( lv_start ) iv_result = 'W'
                           iv_msg = concat_lines_of( table = it_recipients sep = `, ` ) ).
      RETURN.
    ENDIF.
    rv_mail = store( is_rule = ls_rule iv_from = iv_from iv_subject = iv_subject it_att = it_att iv_body = iv_body
                     iv_body_type = iv_body_type ).
  ENDMETHOD.

  METHOD file_name.
    DATA(lv_base) = replace( val = condense( CONV string( iv_subject ) ) regex = `[\\/:*?"<>|]` with = `-` occ = 0 ).
    IF lv_base IS INITIAL.
      lv_base = `e-posta`.
    ENDIF.
    rv = |{ substring( val = lv_base len = nmin( val1 = strlen( lv_base ) val2 = 200 ) ) }.{ iv_ext }|.
  ENDMETHOD.

  METHOD store.
    DATA ls_mail TYPE zdh_mail_in.
    DATA lt_att TYPE STANDARD TABLE OF zdh_mail_att WITH EMPTY KEY.
    DATA(lv_start) = zcl_dh_int_log=>start( ).
    TRY.
        ls_mail-mail_id = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        RETURN.
    ENDTRY.
    ls_mail-rule_id   = is_rule-rule_id.
    ls_mail-from_addr = iv_from.
    ls_mail-subject   = iv_subject.
    ls_mail-status    = 'N'.
    GET TIME STAMP FIELD ls_mail-received_at.

    LOOP AT it_att INTO DATA(ls_in).
      TRY.
          zcl_dh_file_rules=>check( iv_file_name = ls_in-file_name iv_size = xstrlen( ls_in-content )
                                    iv_doctype = is_rule-doctype ).
          APPEND VALUE #( mail_id = ls_mail-mail_id att_no = lines( lt_att ) + 1 file_name = ls_in-file_name
                          mime = ls_in-mime file_size = xstrlen( ls_in-content ) content = ls_in-content ) TO lt_att.
        CATCH zcx_dh INTO DATA(lx_rule).
          zcl_dh_int_log=>add( iv_code = 'MAILIN' iv_op = |{ iv_from } · { ls_in-file_name }|
                               iv_ms = zcl_dh_int_log=>elapsed( lv_start ) iv_result = 'W' iv_msg = lx_rule->get_text( ) ).
      ENDTRY.
    ENDLOOP.

    " Kullanılabilir ek yoksa gövde tek ek olur (biçim kuralı türün izin listesine bırakılır: kurulum belgesi).
    IF lt_att IS INITIAL AND iv_body IS NOT INITIAL.
      DATA(lv_html) = xsdbool( to_upper( iv_body_type ) = `HTM` OR to_upper( iv_body_type ) = `HTML` ).
      DATA(lv_body) = cl_abap_conv_codepage=>create_out( )->convert( iv_body ).
      APPEND VALUE #( mail_id = ls_mail-mail_id att_no = 1
                      file_name = file_name( iv_subject = iv_subject iv_ext = COND #( WHEN lv_html = abap_true
                                                                                     THEN `html` ELSE `txt` ) )
                      mime = COND #( WHEN lv_html = abap_true THEN `text/html` ELSE `text/plain` )
                      file_size = xstrlen( lv_body ) content = lv_body ) TO lt_att.
    ENDIF.

    INSERT zdh_mail_in FROM @ls_mail.
    IF lt_att IS NOT INITIAL.
      INSERT zdh_mail_att FROM TABLE @lt_att.
    ENDIF.
    rv_mail = ls_mail-mail_id.
    zcl_dh_int_log=>add( iv_code = 'MAILIN' iv_op = |{ iv_from } · { iv_subject }|
                         iv_ms = zcl_dh_int_log=>elapsed( lv_start ) iv_result = 'S'
                         iv_msg = |{ lines( lt_att ) } / { lines( it_att ) }| ).
  ENDMETHOD.

  METHOD assert_new.
    SELECT SINGLE status FROM zdh_mail_in WHERE mail_id = @iv_mail INTO @DATA(lv_status).
    IF sy-subrc <> 0 OR lv_status <> 'N'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '175' ).
    ENDIF.
  ENDMETHOD.

  METHOD mark_imported.
    assert_new( iv_mail ).
    rs-status  = 'I'.
    rs-done_by = sy-uname.
    rs-doc_ids = iv_doc_ids.
    GET TIME STAMP FIELD rs-done_at.
  ENDMETHOD.

  METHOD discard.
    assert_new( iv_mail ).
    rs-status  = 'X'.
    rs-done_by = sy-uname.
    GET TIME STAMP FIELD rs-done_at.
  ENDMETHOD.
ENDCLASS.
