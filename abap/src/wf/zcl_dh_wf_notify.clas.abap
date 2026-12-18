"! <p class="shorttext synchronized">DocHub flow notification mails</p>
"! Motor bildirimlerinin e-posta uygulaması (plan M2 Task 7). Metinler alıcının SU01 dilinde,
"! bağlantılar ZDH_CONFIG APP_URL + rota. Gönderim hatası akışı durdurmaz: iş günlüğüne yazılır.
CLASS zcl_dh_wf_notify DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_notify.
    CONSTANTS: BEGIN OF gc_kind,
                 new      TYPE char1 VALUE 'N',
                 late     TYPE char1 VALUE 'L',
                 reminder TYPE char1 VALUE 'R',
               END OF gc_kind.
    CLASS-METHODS create RETURNING VALUE(ro) TYPE REF TO zif_dh_wf_notify.
    "! Görev e-postası: konu adım adı (N 087, L 088, R 091), gövde belge ve son tarih, Görevlerim bağlantısı.
    CLASS-METHODS task_mail
      IMPORTING is_task   TYPE zdh_wf_task
                iv_kind   TYPE char1
                iv_langu  TYPE sylangu
      RETURNING VALUE(rs) TYPE zcl_dh_mail=>ty_mail.
    "! Bildirim adımı: konu "adım adı: belge başlığı", Akış izleme bağlantısı.
    CLASS-METHODS step_mail_text
      IMPORTING is_inst   TYPE zdh_wf_inst
                is_step   TYPE zdh_wf_step
                iv_langu  TYPE sylangu
      RETURNING VALUE(rs) TYPE zcl_dh_mail=>ty_mail.
  PRIVATE SECTION.
    CLASS-METHODS langu_of
      IMPORTING iv_uname  TYPE syuname
      RETURNING VALUE(rv) TYPE sylangu.
    CLASS-METHODS deliver
      IMPORTING is_mail TYPE zcl_dh_mail=>ty_mail
                iv_to   TYPE syuname
                iv_inst TYPE zdh_uuid.
    CLASS-METHODS link
      IMPORTING iv_route  TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS page
      IMPORTING iv_title  TYPE string
                it_lines  TYPE string_table
                iv_link   TYPE string
                iv_langu  TYPE sylangu
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS doc_title
      IMPORTING iv_doc    TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE string.
    "! Belge türünde e-posta susturulmuş mu (M7c): iv_kind N → MUTE_ASSIGN, L → MUTE_SLA.
    CLASS-METHODS muted
      IMPORTING iv_inst   TYPE zdh_uuid
                iv_kind   TYPE char1
      RETURNING VALUE(rv) TYPE abap_bool.
ENDCLASS.

CLASS zcl_dh_wf_notify IMPLEMENTATION.
  METHOD create.
    ro = NEW zcl_dh_wf_notify( ).
  ENDMETHOD.

  METHOD task_mail.
    DATA lt_lines TYPE string_table.
    SELECT SINGLE * FROM zdh_wf_inst WHERE inst_id = @is_task-inst_id INTO @DATA(ls_inst).
    SELECT SINGLE name FROM zdh_wf_step
      WHERE flow_id = @ls_inst-flow_id AND ver = @ls_inst-ver AND step_id = @is_task-step_id
      INTO @DATA(lv_step).
    DATA(lv_name) = COND string( WHEN lv_step IS INITIAL THEN CONV string( is_task-step_id )
                                 ELSE condense( CONV string( lv_step ) ) ).
    DATA(lv_msgno) = SWITCH symsgno( iv_kind WHEN gc_kind-late THEN '088'
                                             WHEN gc_kind-reminder THEN '091'
                                             ELSE '087' ).
    rs-subject = zcl_dh_mail=>text( iv_msgno = lv_msgno iv_langu = iv_langu iv_v1 = lv_name ).
    APPEND zcl_dh_mail=>text( iv_msgno = '092' iv_langu = iv_langu iv_v1 = doc_title( ls_inst-doc_id ) ) TO lt_lines.
    IF is_task-due_at IS NOT INITIAL.
      DATA(lv_due) = CONV timestamp( is_task-due_at ).
      APPEND zcl_dh_mail=>text( iv_msgno = '093' iv_langu = iv_langu
                                iv_v1 = |{ lv_due TIMESTAMP = ISO TIMEZONE = sy-zonlo }| ) TO lt_lines.
    ENDIF.
    rs-body = page( iv_title = rs-subject
                    it_lines = lt_lines
                    iv_link  = link( |tasks?t={ zcl_dh_wf_graph=>guid_text( is_task-task_id ) }| )
                    iv_langu = iv_langu ).
  ENDMETHOD.

  METHOD step_mail_text.
    DATA(lv_title) = doc_title( is_inst-doc_id ).
    DATA(lv_name) = COND string( WHEN is_step-name IS INITIAL THEN CONV string( is_step-step_id )
                                 ELSE condense( CONV string( is_step-name ) ) ).
    rs-subject = |{ lv_name }: { lv_title }|.
    rs-body = page( iv_title = rs-subject
                    it_lines = VALUE #( ( zcl_dh_mail=>text( iv_msgno = '092' iv_langu = iv_langu iv_v1 = lv_title ) ) )
                    iv_link  = link( |flows?i={ zcl_dh_wf_graph=>guid_text( is_inst-inst_id ) }| )
                    iv_langu = iv_langu ).
  ENDMETHOD.

  METHOD doc_title.
    SELECT SINGLE title FROM zdh_doc WHERE doc_id = @iv_doc INTO @DATA(lv_title).
    rv = condense( CONV string( lv_title ) ).
  ENDMETHOD.

  METHOD link.
    rv = zcl_dh_config=>get_instance( )->get_value( 'APP_URL' ) && iv_route.
  ENDMETHOD.

  METHOD page.
    rv = |<html><body style="font-family:Arial,sans-serif;font-size:13px">|
      && |<h2 style="font-size:16px">{ zcl_dh_mail=>html( iv_title ) }</h2>|.
    LOOP AT it_lines INTO DATA(lv_line).
      rv = |{ rv }<p>{ zcl_dh_mail=>html( lv_line ) }</p>|.
    ENDLOOP.
    rv = |{ rv }<p><a href="{ escape( val = iv_link format = cl_abap_format=>e_html_attr ) }">|
      && |{ zcl_dh_mail=>html( zcl_dh_mail=>text( iv_msgno = '070' iv_langu = iv_langu ) ) }</a></p></body></html>|.
  ENDMETHOD.

  METHOD langu_of.
    SELECT SINGLE langu FROM usr01 WHERE bname = @iv_uname INTO @rv.
    IF rv IS INITIAL.
      rv = 'E'.
    ENDIF.
  ENDMETHOD.

  METHOD deliver.
    TRY.
        zcl_dh_mail=>send( is_mail = is_mail iv_to_uname = iv_to ).
      CATCH zcx_dh INTO DATA(lx_error).
        " Adresi olmayan kullanıcı ya da gönderim hatası akışı durdurmaz. RAP kaydetme aşamasında MESSAGE
        " yasak: hata akış örneğine bağlı denetim kaydına yazılır.
        zcl_dh_audit=>log( iv_obj_type = 'WF' iv_obj_id = iv_inst iv_action = 'MAIL_ERR'
                           iv_detail = |{ iv_to }: { lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD muted.
    SELECT SINGLE t~mute_assign, t~mute_sla
      FROM zdh_wf_inst AS i
        INNER JOIN zdh_doc AS d ON d~doc_id = i~doc_id
        INNER JOIN zdh_dtype AS t ON t~doctype = d~doctype
      WHERE i~inst_id = @iv_inst
      INTO @DATA(ls_flags).
    rv = COND #( WHEN iv_kind = gc_kind-new THEN ls_flags-mute_assign
                 WHEN iv_kind = gc_kind-late THEN ls_flags-mute_sla
                 ELSE abap_false ).
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_opened.
    " Bugün vekâlet varsa işi vekil yapar: e-posta ona gider.
    DATA(lv_to) = zcl_dh_wf_assign=>substitute( iv_uname = is_task-assignee iv_date = sy-datum ).
    IF muted( iv_inst = is_task-inst_id iv_kind = gc_kind-new ) = abap_false.
      deliver( is_mail = task_mail( is_task = is_task iv_kind = gc_kind-new iv_langu = langu_of( lv_to ) )
               iv_to   = lv_to
               iv_inst = is_task-inst_id ).
    ENDIF.
    " Zil (plan M3 Ruling 8): metin istemcide kurulur — adım adı, belge başlığı.
    SELECT SINGLE * FROM zdh_wf_inst WHERE inst_id = @is_task-inst_id INTO @DATA(ls_inst).
    SELECT SINGLE name FROM zdh_wf_step
      WHERE flow_id = @ls_inst-flow_id AND ver = @ls_inst-ver AND step_id = @is_task-step_id
      INTO @DATA(lv_step).
    zcl_dh_notif=>add( iv_user   = lv_to
                       iv_kind   = 'TASK'
                       it_params = VALUE #( ( COND #( WHEN lv_step IS INITIAL THEN CONV string( is_task-step_id )
                                                       ELSE condense( CONV string( lv_step ) ) ) )
                                            ( doc_title( ls_inst-doc_id ) ) )
                       iv_link   = |tasks?t={ zcl_dh_wf_graph=>guid_text( is_task-task_id ) }| ).
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_overdue.
    IF muted( iv_inst = is_task-inst_id iv_kind = gc_kind-late ) = abap_true.
      RETURN.
    ENDIF.
    deliver( is_mail = task_mail( is_task = is_task iv_kind = gc_kind-late iv_langu = langu_of( iv_to ) )
             iv_to   = iv_to
             iv_inst = is_task-inst_id ).
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_reminder.
    DATA(lv_to) = zcl_dh_wf_assign=>substitute( iv_uname = is_task-assignee iv_date = sy-datum ).
    deliver( is_mail = task_mail( is_task = is_task iv_kind = gc_kind-reminder iv_langu = langu_of( lv_to ) )
             iv_to   = lv_to
             iv_inst = is_task-inst_id ).
  ENDMETHOD.

  METHOD zif_dh_wf_notify~step_mail.
    " Alıcı: adımın kişisi, yoksa akışı başlatan.
    DATA(lv_to) = COND syuname( WHEN is_step-uname IS NOT INITIAL THEN is_step-uname ELSE is_inst-started_by ).
    IF lv_to IS INITIAL.
      RETURN.
    ENDIF.
    deliver( is_mail = step_mail_text( is_inst = is_inst is_step = is_step iv_langu = langu_of( lv_to ) )
             iv_to   = lv_to
             iv_inst = is_inst-inst_id ).
  ENDMETHOD.
ENDCLASS.
