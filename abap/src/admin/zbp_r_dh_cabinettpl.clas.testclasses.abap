CLASS ltcl_cabtpl DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! Etkin şablon K1 oluşturur ve kaydeder; iv_levels kadar geçerli düzeyle.
    METHODS create_tpl
      IMPORTING iv_levels TYPE i
      RETURNING VALUE(rv) TYPE sysuuid_x16.
    METHODS publish_with_issue_fails FOR TESTING.
    METHODS publish_sets_published_at FOR TESTING.
    METHODS copy_keeps_levels FOR TESTING.
ENDCLASS.

CLASS ltcl_cabtpl IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_CAB_TPL' ) ( 'ZDH_CAB_LVL' ) ( 'ZDH_CAB_TPLT' ) ( 'ZDH_DTYPE' ) ( 'ZDH_FOLDER' ) ( 'ZDH_AUDIT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_true ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD create_tpl.
    MODIFY ENTITIES OF zr_dh_cabinettpl
      ENTITY CabinetTpl
        CREATE FIELDS ( Code ) WITH VALUE #( ( %cid = 'T' Code = 'K1' ) )
        CREATE BY \_CabinetLevel FIELDS ( Seq LvlName NamePattern Meta )
          WITH VALUE #( ( %cid_ref = 'T' %target = VALUE #( FOR i = 1 UNTIL i > iv_levels
                          ( %cid = |L{ i }| Seq = i LvlName = |Düzey { i }| NamePattern = `{Ad}` Meta = `Ad` ) ) ) )
        CREATE BY \_CabinetTplTx FIELDS ( Lang Text Descr )
          WITH VALUE #( ( %cid_ref = 'T' %target = VALUE #( ( %cid = 'X' Lang = 'tr' Text = 'Sözleşme dosyası'
                                                              Descr = 'Şirket › İl' ) ) ) )
      MAPPED DATA(ls_mapped).
    COMMIT ENTITIES.
    rv = ls_mapped-cabinettpl[ 1 ]-TplId.
  ENDMETHOD.

  METHOD publish_with_issue_fails.
    DATA(lv_id) = create_tpl( 0 ).
    MODIFY ENTITIES OF zr_dh_cabinettpl
      ENTITY CabinetTpl EXECUTE publish FROM VALUE #( ( TplId = lv_id ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-cabinettpl ).
    cl_abap_unit_assert=>assert_equals(
      act = CAST if_t100_message( ls_reported-cabinettpl[ 1 ]-%msg )->t100key-msgno exp = '160' ).
  ENDMETHOD.

  METHOD publish_sets_published_at.
    DATA(lv_id) = create_tpl( 2 ).
    MODIFY ENTITIES OF zr_dh_cabinettpl
      ENTITY CabinetTpl EXECUTE publish FROM VALUE #( ( TplId = lv_id ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    COMMIT ENTITIES.
    SELECT SINGLE published_at, published_by FROM zdh_cab_tpl WHERE tpl_id = @lv_id INTO @DATA(ls_tpl).
    cl_abap_unit_assert=>assert_not_initial( ls_tpl-published_at ).
    cl_abap_unit_assert=>assert_equals( act = ls_tpl-published_by exp = sy-uname ).
  ENDMETHOD.

  METHOD copy_keeps_levels.
    DATA(lv_id) = create_tpl( 2 ).
    MODIFY ENTITIES OF zr_dh_cabinettpl
      ENTITY CabinetTpl EXECUTE copy FROM VALUE #( ( %cid = 'C' TplId = lv_id ) )
      MAPPED DATA(ls_mapped) FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    COMMIT ENTITIES.
    DATA(lv_new) = ls_mapped-cabinettpl[ 1 ]-TplId.
    SELECT SINGLE code, published_at FROM zdh_cab_tpl WHERE tpl_id = @lv_new INTO @DATA(ls_tpl).
    cl_abap_unit_assert=>assert_equals( act = ls_tpl-code exp = 'K1_K' ).
    cl_abap_unit_assert=>assert_initial( ls_tpl-published_at ).
    SELECT COUNT(*) FROM zdh_cab_lvl WHERE tpl_id = @lv_new INTO @DATA(lv_levels).
    cl_abap_unit_assert=>assert_equals( act = lv_levels exp = 2 ).
    SELECT SINGLE text FROM zdh_cab_tplt WHERE tpl_id = @lv_new AND lang = 'tr' INTO @DATA(lv_text).
    cl_abap_unit_assert=>assert_equals( act = lv_text exp = 'Sözleşme dosyası (kopya)' ).
  ENDMETHOD.
ENDCLASS.
