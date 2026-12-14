"! <p class="shorttext synchronized">DocHub inbound e-mail exit (SO50)</p>
"! Plan M8 Task 6 (tasarım §4): SO50'de DocHub adresine bağlanan çıkış. BCS belgesinden alıcıları, göndereni, konuyu,
"! ekleri ve gövdeyi okuyup ZCL_DH_MAIL_STORE=>receive'e verir; belge oluşturmaz (SAPconnect sistem kullanıcısıyla
"! çalışır, belge yetkisi kişiye göredir). Testsiz ince sarmalayıcı: kurallar ZCL_DH_MAIL_STORE'da testlidir.
"! Hiçbir POP/IMAP hesabı ya da parola kullanılmaz; posta SAP'nin SMTP alımıyla gelir.
CLASS zcl_dh_mail_inbound DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_inbound_exit_bcs.
  PRIVATE SECTION.
    "! Gövde ya da ek metni: HTM satırları bitişik, diğerleri satır sonuyla.
    CLASS-METHODS text_of
      IMPORTING it_text   TYPE soli_tab
                iv_html   TYPE abap_bool
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.

CLASS zcl_dh_mail_inbound IMPLEMENTATION.
  METHOD if_inbound_exit_bcs~create_instance.
    ro_ref = NEW zcl_dh_mail_inbound( ).
  ENDMETHOD.

  METHOD text_of.
    IF iv_html = abap_true.
      CONCATENATE LINES OF it_text INTO rv RESPECTING BLANKS.
    ELSE.
      rv = concat_lines_of( table = it_text sep = cl_abap_char_utilities=>newline ).
    ENDIF.
  ENDMETHOD.

  METHOD if_inbound_exit_bcs~process_inbound.
    DATA lt_recipients TYPE string_table.
    DATA lt_att TYPE zcl_dh_mail_store=>ty_atts.
    DATA lv_body TYPE string.
    DATA lv_body_type TYPE string.
    " Kural yoksa başka çıkışlar da işleyebilsin.
    e_retcode = if_inbound_exit_bcs=>gc_continue.
    TRY.
        LOOP AT io_sreq->get_recipients( ) INTO DATA(ls_re).
          TRY.
              APPEND CAST if_sender_bcs( ls_re-recipient )->address_string( ) TO lt_recipients.
            CATCH cx_sy_move_cast_error.
              CONTINUE.
          ENDTRY.
        ENDLOOP.
        DATA(lv_from) = io_sreq->get_sender( )->address_string( ).
        DATA(lo_doc) = io_sreq->get_document( ).
        DATA(lv_subject) = CONV string( lo_doc->get_subject( ) ).
        DO lo_doc->get_body_part_count( ) TIMES.
          DATA(ls_attr) = lo_doc->get_body_part_attributes( sy-index ).
          DATA(ls_cont) = lo_doc->get_body_part_content( sy-index ).
          DATA(lv_type) = to_upper( CONV string( ls_attr-doc_type ) ).
          IF sy-index = 1.
            " Birinci parça gövdedir.
            lv_body_type = lv_type.
            IF ls_cont-cont_text IS NOT INITIAL.
              lv_body = text_of( it_text = ls_cont-cont_text iv_html = xsdbool( lv_type = `HTM` ) ).
            ELSEIF ls_cont-cont_hex IS NOT INITIAL.
              lv_body = cl_abap_conv_codepage=>create_in( )->convert(
                cl_bcs_convert=>solix_to_xstring( it_solix = ls_cont-cont_hex iv_size = CONV i( ls_attr-doc_size ) ) ).
            ENDIF.
            CONTINUE.
          ENDIF.
          DATA(lv_name) = CONV string( ls_attr-filename ).
          IF lv_name IS INITIAL.
            lv_name = |{ ls_attr-subject }.{ to_lower( lv_type ) }|.
          ENDIF.
          DATA(lv_content) = COND xstring(
            WHEN ls_cont-cont_hex IS NOT INITIAL
            THEN cl_bcs_convert=>solix_to_xstring( it_solix = ls_cont-cont_hex iv_size = CONV i( ls_attr-doc_size ) )
            ELSE cl_abap_conv_codepage=>create_out( )->convert(
                   text_of( it_text = ls_cont-cont_text iv_html = xsdbool( lv_type = `HTM` ) ) ) ).
          APPEND VALUE #( file_name = lv_name mime = zcl_dh_file_rules=>mime_for( lv_name ) content = lv_content )
            TO lt_att.
        ENDDO.
        DATA(lv_mail) = zcl_dh_mail_store=>receive( it_recipients = lt_recipients iv_from = lv_from
                                                    iv_subject = lv_subject it_att = lt_att iv_body = lv_body
                                                    iv_body_type = lv_body_type ).
        IF lv_mail IS NOT INITIAL.
          e_retcode = if_inbound_exit_bcs=>gc_terminate.
        ENDIF.
      CATCH cx_root INTO DATA(lx).
        zcl_dh_int_log=>add( iv_code = 'MAILIN' iv_op = `SO50` iv_ms = 0 iv_result = 'E' iv_msg = lx->get_text( ) ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
