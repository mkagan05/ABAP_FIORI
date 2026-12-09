*&---------------------------------------------------------------------*
*& DocHub rapor abonelikleri. SM36: her saat başı (docs/kurulum.md).
*& Abonelik günü/saati sistem saat diliminde (sy-zonlo) eşleşir; rapor
*& kullanıcının yetkisi ve saat dilimiyle hesaplanır, SU01 dilinde gönderilir.
*& ZDH_CONFIG APP_URL rota öncesine kadar tam adres, ör.
*& https://fiori.sirket.local/sap/bc/ui2/flp#DocHub-manage&/
*&---------------------------------------------------------------------*
REPORT zdh_rpt_job.

PARAMETERS p_test TYPE abap_bool AS CHECKBOX DEFAULT abap_false.

CLASS lcl_job DEFINITION FINAL.
  PUBLIC SECTION.
    CLASS-METHODS run IMPORTING iv_test TYPE abap_bool.
  PRIVATE SECTION.
    CLASS-METHODS mail_for
      IMPORTING is_sub    TYPE zdh_rpt_sub
                iv_link   TYPE string
      RETURNING VALUE(rs) TYPE zcl_dh_mail=>ty_mail.
ENDCLASS.

CLASS lcl_job IMPLEMENTATION.
  METHOD run.
    DATA lv_now TYPE timestamp.
    DATA lv_date TYPE d.
    DATA lv_time TYPE t.
    DATA lv_base TYPE d VALUE '20240101'.   " Pazartesi
    GET TIME STAMP FIELD lv_now.
    CONVERT TIME STAMP lv_now TIME ZONE sy-zonlo INTO DATE lv_date TIME lv_time.
    DATA(lv_weekday) = ( lv_date - lv_base ) MOD 7 + 1.
    DATA(lv_url) = zcl_dh_config=>get_instance( )->get_value( 'APP_URL' ).

    LOOP AT zcl_dh_mail=>due( iv_weekday = lv_weekday iv_hour = CONV i( lv_time(2) ) ) INTO DATA(ls_sub).
      DATA(ls_mail) = mail_for( is_sub = ls_sub iv_link = |{ lv_url }reports?r={ ls_sub-report }| ).
      IF iv_test = abap_true.
        WRITE: / ls_sub-uname, ls_mail-subject.
        CONTINUE.
      ENDIF.
      TRY.
          zcl_dh_mail=>send( is_mail = ls_mail iv_to_uname = ls_sub-uname ).
          WRITE: / ls_sub-uname, ls_mail-subject.
        CATCH zcx_dh INTO DATA(lx_error).
          " Adresi olmayan kullanıcı ya da gönderim hatası: iş günlüğüne yazılır, diğerleri sürer.
          MESSAGE lx_error TYPE 'I'.
      ENDTRY.
    ENDLOOP.
    COMMIT WORK.
  ENDMETHOD.

  METHOD mail_for.
    DATA lv_langu TYPE sylangu.
    DATA lv_tzone TYPE tznzone.
    SELECT SINGLE langu FROM usr01 WHERE bname = @is_sub-uname INTO @lv_langu.
    IF lv_langu IS INITIAL.
      lv_langu = 'E'.
    ENDIF.
    SELECT SINGLE tzone FROM usr02 WHERE bname = @is_sub-uname INTO @lv_tzone.
    IF lv_tzone IS INITIAL.
      lv_tzone = sy-zonlo.
    ENDIF.
    AUTHORITY-CHECK OBJECT 'ZDH_APP' FOR USER is_sub-uname ID 'ACTVT' FIELD '02'.
    DATA(lo_report) = NEW zcl_dh_report( iv_uname = is_sub-uname
                                         iv_tzone = lv_tzone
                                         iv_admin = xsdbool( sy-subrc = 0 ) ).
    DATA(ls_filter) = zcl_dh_mail=>sub_filter( is_sub-filter ).
    CASE is_sub-report.
      WHEN 'VOLUME'.
        rs = zcl_dh_mail=>build_report_mail( is_sub = is_sub it_data = lo_report->volume( ls_filter )
                                             iv_link = iv_link iv_langu = lv_langu ).
      WHEN 'REPO'.
        rs = zcl_dh_mail=>build_report_mail( is_sub = is_sub it_data = lo_report->repo_usage( ls_filter )
                                             iv_link = iv_link iv_langu = lv_langu ).
      WHEN 'SECTOR'.
        rs = zcl_dh_mail=>build_report_mail( is_sub = is_sub it_data = lo_report->sector( ls_filter )
                                             iv_link = iv_link iv_langu = lv_langu ).
      WHEN 'UNIT'.
        rs = zcl_dh_mail=>build_report_mail( is_sub = is_sub it_data = lo_report->unit( ls_filter )
                                             iv_link = iv_link iv_langu = lv_langu ).
      WHEN 'ACTIVITY'.
        rs = zcl_dh_mail=>build_report_mail( is_sub = is_sub it_data = lo_report->activity_users( ls_filter )
                                             iv_link = iv_link iv_langu = lv_langu ).
      WHEN 'QUALITY'.
        rs = zcl_dh_mail=>build_report_mail( is_sub = is_sub it_data = lo_report->quality( ls_filter )
                                             iv_link = iv_link iv_langu = lv_langu ).
      WHEN 'RETENTION'.
        rs = zcl_dh_mail=>build_report_mail( is_sub = is_sub it_data = lo_report->retention( ls_filter )
                                             iv_link = iv_link iv_langu = lv_langu ).
      WHEN 'SECURITY'.
        rs = zcl_dh_mail=>build_report_mail( is_sub = is_sub it_data = lo_report->security( ls_filter )
                                             iv_link = iv_link iv_langu = lv_langu ).
    ENDCASE.
  ENDMETHOD.
ENDCLASS.

START-OF-SELECTION.
  lcl_job=>run( p_test ).
