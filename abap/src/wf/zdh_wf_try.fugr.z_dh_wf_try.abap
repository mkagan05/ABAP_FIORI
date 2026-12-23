FUNCTION z_dh_wf_try.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IV_FLOW) TYPE  ZDH_WF_ID
*"     VALUE(IV_VER) TYPE  INT4
*"     VALUE(IV_STEP) TYPE  ZDH_WF_STEP_ID
*"     VALUE(IV_VARS) TYPE  STRING OPTIONAL
*"  EXPORTING
*"     VALUE(EV_RESULT) TYPE  STRING
*"----------------------------------------------------------------------
  " Tasarımcıda SAP/kod adımını deneme (ZCL_DH_WF_TRY_Q, DESTINATION 'NONE' ile ayrı oturum).
  " Yönetici denetimi ZCL_DH_WF_TRY_Q=>EXECUTE'tadır (fonksiyon doğrudan RFC ile de çağrılabilir).
  " Hiç COMMIT yok (adımın commit ayarı yok sayılır); her yolda ROLLBACK WORK. Kendi içinde COMMIT eden
  " fonksiyonun değişiklikleri kalır. Kısa döküm oturumu kapatır (veritabanı geri alınır), çağıran
  " SYSTEM_FAILURE alır.
  DATA lt_lines TYPE zcl_dh_wf_try_q=>tt_line.
  TRY.
      lt_lines = zcl_dh_wf_try_q=>execute( iv_flow = iv_flow
                                           iv_ver  = iv_ver
                                           iv_step = iv_step
                                           iv_vars = iv_vars ).
    CATCH cx_root INTO DATA(lx_root).
      lt_lines = VALUE #( ( kind     = 'E'
                            msg_type = 'E'
                            value    = zcx_dh=>create(
                              iv_msgno = '189'
                              iv_v1    = cl_abap_typedescr=>describe_by_object_ref( lx_root )->get_relative_name( ) )->get_text( ) ) ).
  ENDTRY.
  " RFC dönüşü örtük veritabanı COMMIT'i yapar: önce geri al.
  ROLLBACK WORK.                                         "#EC CI_ROLLBACK
  ev_result = zcl_dh_wf_try_q=>to_json( lt_lines ).
ENDFUNCTION.
