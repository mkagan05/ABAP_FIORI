"! Paylaşım BO (plan M3 Task 6): bağlantı adresi yalnız oluşturma sonucunda döner; iptal yalnız
"! oluşturan ya da yönetici; onay bekleyen paylaşım onayla etkinleşir.
CLASS ltcl_share_bo DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_org   TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_doc   TYPE zdh_uuid VALUE '000000000000000000000000000000D0',
               c_other TYPE zdh_uuid VALUE '0000000000000000000000000000BB01',
               c_pend  TYPE zdh_uuid VALUE '0000000000000000000000000000BB02',
               c_base  TYPE string VALUE `https://dochub.example.uz/sap/bc/zdh_share`.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS share_row
      IMPORTING iv_id     TYPE zdh_uuid
                iv_by     TYPE syuname
                iv_status TYPE zdh_share_status.
    METHODS share_create_link_returns_url FOR TESTING.
    METHODS share_revoke_only_creator FOR TESTING.
    METHODS share_approve_flow FOR TESTING.
ENDCLASS.

CLASS ltcl_share_bo IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_SHARE' ) ( 'ZR_DH_SHARE' ) ( 'ZDH_SHARE_OPEN' ) ( 'ZDH_DOC_GRANT' ) ( 'ZDH_NOTIF' )
      ( 'ZDH_DOC' ) ( 'ZDH_CONFIG' ) ( 'ZDH_ORG' ) ( 'ZI_DH_USERSCOPE' ) ( 'ZDH_AUDIT' )
      ( 'ZI_DH_DOCVISIBLE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_doc org_id = c_org title = 'Genel belge' doctype = 'ZFI_INV' status = 'A'
                        conf_level = '0' cur_ver = 1 ) ).
    lt_org = VALUE #( ( org_id = c_org kind = 'U' code = 'U1' manager = 'MGR' ) ).
    lt_scope = VALUE #( uname = sy-uname orgid = c_org doctype = '*' conflevel = '4'
                        ( action = 'RD' ) ( action = 'SH' ) ).
    lt_cfg = VALUE #( ( conf_key = 'SHARE_BASE_URL' conf_value = c_base ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_scope ).
    go_env->insert_test_data( lt_cfg ).
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    lt_vis = VALUE #( ( docid = c_doc uname = sy-uname ) ).
    go_env->insert_test_data( lt_vis ).
    zcl_dh_auth=>set_admin_double( abap_false ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD share_row.
    DATA lt_share TYPE STANDARD TABLE OF zdh_share WITH EMPTY KEY.
    DATA lt_rap TYPE STANDARD TABLE OF zr_dh_share WITH EMPTY KEY.
    lt_share = VALUE #( ( share_id = iv_id target_kind = 'D' target_id = c_doc kind = 'I' recipient = 'BOB'
                          perm = 'V' status = iv_status created_by = iv_by expires_at = '20991231000000' ) ).
    lt_rap = VALUE #( ( shareid = iv_id targetkind = 'D' targetid = c_doc kind = 'I' recipient = 'BOB'
                        perm = 'V' status = iv_status createdby = iv_by expiresat = '20991231000000' ) ).
    go_env->insert_test_data( lt_share ).
    go_env->insert_test_data( lt_rap ).
  ENDMETHOD.

  METHOD share_create_link_returns_url.
    DATA lv_expires TYPE timestampl.
    GET TIME STAMP FIELD lv_expires.
    lv_expires = cl_abap_tstmp=>add( tstmp = lv_expires secs = 86400 ).
    MODIFY ENTITIES OF zr_dh_share ENTITY Share
      EXECUTE createShare FROM VALUE #( ( %cid = 'S' %param = VALUE #( DocId = c_doc Kind = 'L' Perm = 'V'
                                                                        ExpiresAt = lv_expires MaxViews = 5 ) ) )
      RESULT DATA(lt_result) FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_result ) exp = 1 ).
    DATA(lv_url) = lt_result[ 1 ]-%param-Url.
    cl_abap_unit_assert=>assert_true( xsdbool( lv_url CS c_base ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_share FAILED ls_failed.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    " Saklanan yalnız özet: adresteki jeton tabloda geçmez.
    SELECT SINGLE token_hash FROM zdh_share WHERE target_id = @c_doc INTO @DATA(lv_hash).
    cl_abap_unit_assert=>assert_not_initial( lv_hash ).
    cl_abap_unit_assert=>assert_false( xsdbool( lv_url CS CONV string( lv_hash ) ) ).
  ENDMETHOD.

  METHOD share_revoke_only_creator.
    share_row( iv_id = c_other iv_by = 'OTHER' iv_status = 'A' ).
    MODIFY ENTITIES OF zr_dh_share ENTITY Share
      EXECUTE revoke FROM VALUE #( ( ShareId = c_other ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-share ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-share[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '100' ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    MODIFY ENTITIES OF zr_dh_share ENTITY Share
      EXECUTE revoke FROM VALUE #( ( ShareId = c_other ) )
      FAILED ls_failed.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    COMMIT ENTITIES RESPONSE OF zr_dh_share FAILED ls_failed.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    SELECT SINGLE status FROM zdh_share WHERE share_id = @c_other INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'X' ).
  ENDMETHOD.

  METHOD share_approve_flow.
    share_row( iv_id = c_pend iv_by = 'OTHER' iv_status = 'P' ).
    MODIFY ENTITIES OF zr_dh_share ENTITY Share
      EXECUTE approve FROM VALUE #( ( ShareId = c_pend ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-share[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '108' ).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-share ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    MODIFY ENTITIES OF zr_dh_share ENTITY Share
      EXECUTE approve FROM VALUE #( ( ShareId = c_pend ) )
      FAILED ls_failed.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    COMMIT ENTITIES RESPONSE OF zr_dh_share FAILED ls_failed.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    SELECT SINGLE status, decided_by FROM zdh_share WHERE share_id = @c_pend INTO @DATA(ls_row).
    cl_abap_unit_assert=>assert_equals( act = ls_row-status exp = 'A' ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-decided_by exp = sy-uname ).
    SELECT SINGLE kind FROM zdh_notif WHERE uname = 'OTHER' INTO @DATA(lv_kind).
    cl_abap_unit_assert=>assert_equals( act = lv_kind exp = 'SHARE_APPR' ).
  ENDMETHOD.
ENDCLASS.
