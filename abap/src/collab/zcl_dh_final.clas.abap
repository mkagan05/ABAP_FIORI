"! Nihai sürüm işi (plan M4 Ruling 10; rapor ZDH_FINAL_JOB, 5 dakikada bir).
"! Akışın nihai adımı ZDH_FINAL_REQ'e W satırı bırakır ve bekler. İş her istekte: güncel sürümü okur,
"! açık değişiklik varsa durur (132); Office dosyasını OnlyOffice ile PDF/A'ya çevirir (kurulum yoksa
"! dosya olduğu gibi kopyalanır, denetime FINAL_NOCONV), kilitli nihai sürüm yazar (v1.0, v2.0 …),
"! belgeyi kilitler (FINAL_LOCK) ve akışı sürdürür. Belge tarayıcıda düzenleniyorsa sonraki tura kalır.
CLASS zcl_dh_final DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_result,
             inst_id TYPE zdh_uuid,
             doc_id  TYPE zdh_uuid,
             "! D yazıldı, X hata (msg), W bu turda bekletildi (düzenleniyor ya da deneme)
             status  TYPE char1,
             ver_no  TYPE i,
             msg     TYPE string,
           END OF ty_result,
           tt_result TYPE STANDARD TABLE OF ty_result WITH EMPTY KEY.

    "! iv_test: yalnız listeler, hiçbir şey yazmaz. iv_commit: her istek kendi LUW'unda (rapor);
    "! hatada o isteğin yazdıkları geri alınır ve istek X olur. Birim testleri iv_commit'siz çağırır.
    CLASS-METHODS run
      IMPORTING iv_now    TYPE timestampl
                iv_test   TYPE abap_bool DEFAULT abap_false
                iv_commit TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rt) TYPE tt_result.
  PRIVATE SECTION.
    CLASS-METHODS process
      IMPORTING is_req    TYPE zdh_final_req
                iv_now    TYPE timestampl
      RETURNING VALUE(rv) TYPE i
      RAISING   zcx_dh.
ENDCLASS.

CLASS zcl_dh_final IMPLEMENTATION.
  METHOD run.
    SELECT * FROM zdh_final_req WHERE status = 'W' ORDER BY req_at, inst_id INTO TABLE @DATA(lt_req).
    LOOP AT lt_req INTO DATA(ls_req).
      DATA(ls_res) = VALUE ty_result( inst_id = ls_req-inst_id doc_id = ls_req-doc_id status = 'W' ).
      IF iv_test = abap_true.
        ls_res-msg = `test`.
      ELSEIF zcl_dh_version=>is_editing( iv_doc = ls_req-doc_id iv_now = iv_now ) = abap_true.
        MESSAGE ID 'ZDH' TYPE 'S' NUMBER '128' INTO ls_res-msg.
      ELSE.
        TRY.
            ls_res-ver_no = process( is_req = ls_req iv_now = iv_now ).
            ls_res-status = 'D'.
            SELECT SINGLE ver_label FROM zdh_doc_ver WHERE doc_id = @ls_req-doc_id AND ver_no = @ls_res-ver_no
              INTO @DATA(lv_label).
            ls_res-msg = lv_label.
          CATCH zcx_dh INTO DATA(lx).
            ls_res-status = 'X'.
            ls_res-msg = lx->get_text( ).
            IF iv_commit = abap_true.
              ROLLBACK WORK.
            ENDIF.
        ENDTRY.
        DATA(lv_msg) = CONV zdh_final_req-msg( ls_res-msg ).
        UPDATE zdh_final_req SET status = @ls_res-status, msg = @lv_msg WHERE inst_id = @ls_req-inst_id.
        IF iv_commit = abap_true.
          COMMIT WORK.
        ENDIF.
      ENDIF.
      APPEND ls_res TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD process.
    SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @is_req-doc_id INTO @DATA(lv_cur).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '133' iv_v1 = `doc` ).
    ENDIF.
    SELECT SINGLE file_name FROM zdh_doc_ver WHERE doc_id = @is_req-doc_id AND ver_no = @lv_cur
      INTO @DATA(lv_file).
    DATA(lv_content) = zcl_dh_version=>content( iv_doc = is_req-doc_id iv_ver = lv_cur ).
    DATA(lv_kind) = zcl_dh_version=>file_kind( lv_file ).
    " İstekten sonra yeni sürüm gelmiş olabilir: açık değişiklik yeniden sayılır.
    IF lv_kind = 'DOCX'.
      DATA(lv_pending) = zcl_dh_docx=>count( lv_content ).
      IF lv_pending > 0.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '132' iv_v1 = |{ lv_pending }| ).
      ENDIF.
    ENDIF.
    DATA(lv_name) = CONV string( lv_file ).
    IF ( lv_kind = 'DOCX' OR lv_kind = 'XLSX' OR lv_kind = 'PPTX' ) AND zcl_dh_oo=>configured( ) = abap_true.
      lv_content = zcl_dh_oo=>convert_pdf( iv_doc = is_req-doc_id iv_ver = lv_cur iv_now = iv_now ).
      lv_name = replace( val = lv_name pcre = `\.[^.]*$` with = `` ) && `.pdf`.
    ELSE.
      zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = is_req-doc_id iv_action = 'FINAL_NOCONV'
                         iv_detail = |{ lv_kind } { lv_file }| ).
    ENDIF.
    rv = zcl_dh_version=>write( iv_doc       = is_req-doc_id
                                iv_file_name = lv_name
                                iv_content   = lv_content
                                iv_user      = sy-uname
                                iv_now       = iv_now
                                iv_note      = `Nihai sürüm`
                                iv_label     = zcl_dh_version=>final_label( is_req-doc_id )
                                iv_locked    = abap_true ).
    " Kilitli belgede teslim alma anlamsız: bırakılır (geri yükleme zaten 129).
    UPDATE zdh_doc SET final_lock = @abap_true, co_by = @space, co_at = 0 WHERE doc_id = @is_req-doc_id.
    " Belgeye bağlı taslak ya da revizyondaki kontrollü doküman bugünün tarihiyle yürürlüğe girer (M6 Ruling 6).
    zcl_dh_qdm=>on_final( iv_doc = is_req-doc_id iv_today = sy-datlo iv_now = iv_now ).
    zcl_dh_wf_engine=>resume( is_req-inst_id ).
  ENDMETHOD.
ENDCLASS.
