"! <p class="shorttext synchronized">DocHub report subscription mail</p>
"! Rapor aboneliği: zamanı gelen abonelikler, HTML e-posta gövdesi ve gönderim (CL_BCS).
"! Metinler ZDH ileti sınıfından alıcının dilinde okunur; değerler HTML'e kaçışlanır.
CLASS zcl_dh_mail DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS c_max_rows TYPE i VALUE 20.
    TYPES: BEGIN OF ty_mail,
             subject TYPE string,
             body    TYPE string,
           END OF ty_mail.
    TYPES tt_sub TYPE STANDARD TABLE OF zdh_rpt_sub WITH EMPTY KEY.

    "! Etkin ve gün (1 = Pazartesi) / saat eşleşen abonelikler.
    CLASS-METHODS due
      IMPORTING iv_weekday TYPE i
                iv_hour    TYPE i
      RETURNING VALUE(rt)  TYPE tt_sub.
    "! Abonelik süzgeci "SECTOR=..;REPO=..;TYPE=..;FROM=..;TO=.." → rapor süzgeci.
    CLASS-METHODS sub_filter
      IMPORTING iv_filter TYPE string
      RETURNING VALUE(rs) TYPE zcl_dh_report=>ty_filter.
    "! Rapor adı (ZDH 061–068), bilinmeyen kodda kodun kendisi.
    CLASS-METHODS report_title
      IMPORTING iv_report TYPE zdh_rpt_code
                iv_langu  TYPE sylangu
      RETURNING VALUE(rv) TYPE string.
    "! Konu ve HTML gövde: başlık, ilk 20 satırlık tablo (sütun adları bileşen adları), bağlantı.
    CLASS-METHODS build_report_mail
      IMPORTING is_sub    TYPE zdh_rpt_sub
                it_data   TYPE ANY TABLE
                iv_link   TYPE string
                iv_langu  TYPE sylangu DEFAULT sy-langu
      RETURNING VALUE(rs) TYPE ty_mail.
    "! SU01 e-posta adresine gönderir; adres yoksa ZDH/069 ile zcx_dh.
    CLASS-METHODS send
      IMPORTING is_mail     TYPE ty_mail
                iv_to_uname TYPE syuname
      RAISING   zcx_dh.
    "! Dış adrese gönderir (paylaşım, tek kullanımlık kod); adres biçimi çağıranın denetimidir.
    CLASS-METHODS send_address
      IMPORTING is_mail  TYPE ty_mail
                iv_email TYPE csequence
      RAISING   zcx_dh.
    "! ZDH ileti metni alıcının dilinde (yoksa İngilizce), &1/&2 doldurulmuş.
    CLASS-METHODS text
      IMPORTING iv_msgno  TYPE symsgno
                iv_langu  TYPE sylangu
                iv_v1     TYPE simple OPTIONAL
                iv_v2     TYPE simple OPTIONAL
      RETURNING VALUE(rv) TYPE string.
    "! HTML metin kaçışı.
    CLASS-METHODS html
      IMPORTING iv_value  TYPE any
      RETURNING VALUE(rv) TYPE string.
    "! ZDH_CONFIG MAIL_SENDER doluysa gönderen adresi odur (iş ve servis kullanıcılarının SU01 adresi gerekmez);
    "! boşsa SAPconnect çalışan kullanıcının adresini kullanır.
    CLASS-METHODS apply_sender
      IMPORTING io_request TYPE REF TO cl_bcs
      RAISING   cx_bcs.
ENDCLASS.

CLASS zcl_dh_mail IMPLEMENTATION.
  METHOD due.
    SELECT * FROM zdh_rpt_sub
      WHERE active = @abap_true AND weekday = @iv_weekday AND send_hour = @iv_hour
      ORDER BY uname, report
      INTO TABLE @rt.
  ENDMETHOD.

  METHOD sub_filter.
    SPLIT iv_filter AT ';' INTO TABLE DATA(lt_parts).
    LOOP AT lt_parts INTO DATA(lv_part).
      SPLIT lv_part AT '=' INTO DATA(lv_key) DATA(lv_value).
      CASE to_upper( condense( lv_key ) ).
        WHEN 'SECTOR'.
          " Edm.Guid tireli gelir (005056a0-…); tireler atılmazsa ilk tirede kesilir.
          rs-sector_id = to_upper( replace( val = lv_value sub = `-` with = `` occ = 0 ) ).
        WHEN 'REPO'.
          rs-repo_id = lv_value.
        WHEN 'TYPE'.
          rs-doctype = lv_value.
        WHEN 'FROM'.
          rs-from_month = lv_value.
        WHEN 'TO'.
          rs-to_month = lv_value.
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.

  METHOD text.
    " Alıcının dili, yoksa İngilizce.
    SELECT SINGLE text FROM t100
      WHERE sprsl = @iv_langu AND arbgb = 'ZDH' AND msgnr = @iv_msgno
      INTO @rv.
    IF sy-subrc <> 0.
      SELECT SINGLE text FROM t100
        WHERE sprsl = 'E' AND arbgb = 'ZDH' AND msgnr = @iv_msgno
        INTO @rv.
    ENDIF.
    rv = replace( val = rv sub = '&1' with = condense( CONV string( iv_v1 ) ) ).
    rv = replace( val = rv sub = '&2' with = condense( CONV string( iv_v2 ) ) ).
  ENDMETHOD.

  METHOD report_title.
    DATA(lv_msgno) = SWITCH symsgno( iv_report
      WHEN 'VOLUME'    THEN '061'
      WHEN 'REPO'      THEN '062'
      WHEN 'SECTOR'    THEN '063'
      WHEN 'UNIT'      THEN '064'
      WHEN 'ACTIVITY'  THEN '065'
      WHEN 'QUALITY'   THEN '066'
      WHEN 'RETENTION' THEN '067'
      WHEN 'SECURITY'  THEN '068' ).
    IF lv_msgno IS INITIAL.
      rv = iv_report.
    ELSE.
      rv = text( iv_msgno = lv_msgno iv_langu = iv_langu ).
    ENDIF.
  ENDMETHOD.

  METHOD html.
    rv = escape( val = condense( CONV string( iv_value ) ) format = cl_abap_format=>e_html_text ).
  ENDMETHOD.

  METHOD build_report_mail.
    DATA lo_line TYPE REF TO cl_abap_structdescr.
    DATA lv_row TYPE string.
    DATA lv_shown TYPE i.
    FIELD-SYMBOLS <ls_row> TYPE any.
    FIELD-SYMBOLS <lv_cell> TYPE any.

    DATA(lv_title) = report_title( iv_report = is_sub-report iv_langu = iv_langu ).
    rs-subject = text( iv_msgno = '060' iv_langu = iv_langu iv_v1 = lv_title ).

    rs-body = |<html><body style="font-family:Arial,sans-serif;font-size:13px">|
           && |<h2 style="font-size:16px">{ html( lv_title ) }</h2>|
           && |<table border="1" cellpadding="4" style="border-collapse:collapse">|.
    LOOP AT it_data ASSIGNING <ls_row>.
      IF lo_line IS INITIAL.
        lo_line ?= cl_abap_typedescr=>describe_by_data( <ls_row> ).
        lv_row = `<tr>`.
        LOOP AT lo_line->components INTO DATA(ls_comp).
          lv_row = |{ lv_row }<th>{ html( ls_comp-name ) }</th>|.
        ENDLOOP.
        rs-body = |{ rs-body }{ lv_row }</tr>|.
      ENDIF.
      lv_shown += 1.
      IF lv_shown > c_max_rows.
        lv_shown = c_max_rows.
        EXIT.
      ENDIF.
      lv_row = `<tr>`.
      DO lines( lo_line->components ) TIMES.
        ASSIGN COMPONENT sy-index OF STRUCTURE <ls_row> TO <lv_cell>.
        lv_row = |{ lv_row }<td>{ html( <lv_cell> ) }</td>|.
      ENDDO.
      rs-body = |{ rs-body }{ lv_row }</tr>|.
    ENDLOOP.
    rs-body = |{ rs-body }</table>|.
    IF lines( it_data ) > c_max_rows.
      rs-body = |{ rs-body }<p>{ html( text( iv_msgno = '071' iv_langu = iv_langu
                                              iv_v1 = c_max_rows iv_v2 = lines( it_data ) ) ) }</p>|.
    ENDIF.
    rs-body = |{ rs-body }<p><a href="{ escape( val = iv_link format = cl_abap_format=>e_html_attr ) }">|
           && |{ html( text( iv_msgno = '070' iv_langu = iv_langu ) ) }</a></p></body></html>|.
  ENDMETHOD.

  METHOD send.
    DATA lv_email TYPE ad_smtpadr.
    SELECT SINGLE a~smtp_addr FROM usr21 AS u
      INNER JOIN adr6 AS a ON a~addrnumber = u~addrnumber AND a~persnumber = u~persnumber
      WHERE u~bname = @iv_to_uname
      INTO @lv_email.
    IF lv_email IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '069' iv_v1 = iv_to_uname ).
    ENDIF.
    " Plan M7b Ruling 2: gönderim çağrı günlüğüne (konu, süre, sonuç).
    DATA(lv_start) = zcl_dh_int_log=>start( ).
    TRY.
        DATA(lo_request) = cl_bcs=>create_persistent( ).
        lo_request->set_document( cl_document_bcs=>create_document(
          i_type    = 'HTM'
          i_subject = CONV so_obj_des( is_mail-subject )
          i_text    = cl_document_bcs=>string_to_soli( is_mail-body ) ) ).
        lo_request->add_recipient( cl_cam_address_bcs=>create_internet_address( lv_email ) ).
        apply_sender( lo_request ).
        lo_request->set_send_immediately( abap_true ).
        lo_request->send( ).
        zcl_dh_int_log=>add( iv_code = 'MAIL' iv_op = |{ is_mail-subject } · { iv_to_uname }|
                             iv_ms = zcl_dh_int_log=>elapsed( lv_start ) iv_result = 'S' ).
      CATCH cx_bcs INTO DATA(lx_bcs).
        zcl_dh_int_log=>add( iv_code = 'MAIL' iv_op = |{ is_mail-subject } · { iv_to_uname }|
                             iv_ms = zcl_dh_int_log=>elapsed( lv_start ) iv_result = 'E' iv_msg = lx_bcs->get_text( ) ).
        RAISE EXCEPTION TYPE zcx_dh EXPORTING previous = lx_bcs.
    ENDTRY.
  ENDMETHOD.

  METHOD send_address.
    DATA(lv_start) = zcl_dh_int_log=>start( ).
    TRY.
        DATA(lo_request) = cl_bcs=>create_persistent( ).
        lo_request->set_document( cl_document_bcs=>create_document(
          i_type    = 'HTM'
          i_subject = CONV so_obj_des( is_mail-subject )
          i_text    = cl_document_bcs=>string_to_soli( is_mail-body ) ) ).
        lo_request->add_recipient( cl_cam_address_bcs=>create_internet_address( CONV ad_smtpadr( iv_email ) ) ).
        apply_sender( lo_request ).
        lo_request->set_send_immediately( abap_true ).
        lo_request->send( ).
        " Dış adres günlüğe yazılmaz (kişisel veri); yalnız konu.
        zcl_dh_int_log=>add( iv_code = 'MAIL' iv_op = |{ is_mail-subject }|
                             iv_ms = zcl_dh_int_log=>elapsed( lv_start ) iv_result = 'S' ).
      CATCH cx_bcs INTO DATA(lx_bcs).
        zcl_dh_int_log=>add( iv_code = 'MAIL' iv_op = |{ is_mail-subject }|
                             iv_ms = zcl_dh_int_log=>elapsed( lv_start ) iv_result = 'E' iv_msg = lx_bcs->get_text( ) ).
        RAISE EXCEPTION TYPE zcx_dh EXPORTING previous = lx_bcs.
    ENDTRY.
  ENDMETHOD.
  METHOD apply_sender.
    DATA(lv_sender) = condense( CONV string( zcl_dh_config=>get_instance( )->get_value( 'MAIL_SENDER' ) ) ).
    IF lv_sender IS INITIAL.
      RETURN.
    ENDIF.
    io_request->set_sender( cl_cam_address_bcs=>create_internet_address( CONV ad_smtpadr( lv_sender ) ) ).
  ENDMETHOD.

ENDCLASS.
